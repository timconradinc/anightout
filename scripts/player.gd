extends CharacterBody2D
## The stick figure. Its origin is at its feet.
## S puts it to sleep (in bed if it is in the bedroom, otherwise lying where it stands);
## W or D wakes it up. The game starts with it asleep in bed.

const T := preload("res://scripts/tuning.gd")
const BOX_LAYER := 2

var gravity := T.GRAVITY_M * T.PX_PER_M
var walk_speed := T.WALK_SPEED_M * T.PX_PER_M
var run_speed := T.RUN_SPEED_M * T.PX_PER_M
var ground_accel := T.GROUND_ACCEL_M * T.PX_PER_M
var ground_friction := T.GROUND_FRICTION_M * T.PX_PER_M
var air_accel := T.AIR_ACCEL_M * T.PX_PER_M
var max_fall := T.MAX_FALL_SPEED_M * T.PX_PER_M
var jump_velocity := -sqrt(2.0 * T.GRAVITY_M * T.JUMP_HEIGHT_M) * T.PX_PER_M
var height_px := T.PLAYER_HEIGHT_M * T.PX_PER_M


## Settings can change while the game runs: recompute the speeds that come from them.
func refresh_settings() -> void:
	gravity = T.GRAVITY_M * T.PX_PER_M
	walk_speed = T.WALK_SPEED_M * T.PX_PER_M
	run_speed = T.RUN_SPEED_M * T.PX_PER_M
	jump_velocity = -sqrt(2.0 * T.GRAVITY_M * T.JUMP_HEIGHT_M) * T.PX_PER_M
var width_px := T.PLAYER_WIDTH_M * T.PX_PER_M

var coyote_timer := 0.0
var buffer_timer := 0.0
var on_box := false
var on_stairs := false
var facing := 1.0
var walk_phase := 0.0
var jumps := 0
var ink := Color(0.07, 0.07, 0.10)
var stairs_host: Node = null   # the house: where its stairs and bed are

var sleeping := T.START_ASLEEP
var in_bed := T.START_ASLEEP
var sleep_time := 0.0
var awake_amount := 0.0 if T.START_ASLEEP else 1.0   # 0 asleep .. 1 awake, eased (room light)

# Bladder: 0 empty .. 1 full. Each beer adds 1/5.
var bladder := 0.0
var beers_drunk := 0
var collapsed := false            # full: can't stand until the gauge is 1/3 empty
var decay_timer := 0.0
var empty_timer := 0.0
var drink_timer := 0.0
var wobble_t := 0.0
var stumble_timer := 0.0
var clock := 0.0
var last_decay := 0.0
var last_empty := 0.0
var decay_log: Array = []         # seconds between "half a beer lower" steps
var empty_log: Array = []         # seconds between emptying steps while down
var rng := RandomNumberGenerator.new()

var crouching := false
var climbing := false
var climb_rects: Array = []       # trellis areas in pixels (set by main)
var climbs := 0
var climb_anim := 0.0             # metres climbed (drives the climbing animation)
var peeing := false
var knocked := 0.0                # > 0: just knocked off by an angry dad, falling to the street
var pee_spot_ok := false          # set by main: behind a bush on the street
var pee_time := 0.0               # seconds spent peeing (drives the stream animation)
var caught := false               # trouble gauge full: game over until restart
var shape: CollisionShape2D
var body_rect: RectangleShape2D
var crouch_px := T.CROUCH_HEIGHT_M * T.PX_PER_M


## Height of the top of the figure above its feet, in metres (for light and sight checks).
func top_height_m() -> float:
	if sleeping or collapsed:
		return 0.45
	return T.CROUCH_HEIGHT_M if crouching else T.PLAYER_HEIGHT_M


## The trellis area the player is at (empty Rect2 if none). Includes standing on its top.
func _climb_zone() -> Rect2:
	for r in climb_rects:
		var rr: Rect2 = r
		if position.x >= rr.position.x - 4.0 and position.x <= rr.end.x + 4.0 \
				and position.y >= rr.position.y - 8.0 and position.y <= rr.end.y + 2.0:
			return rr
	return Rect2()


## An angry dad forces you off whatever you're on (trellis, ledge, box) down to the street.
func knock_down() -> void:
	if knocked > 0.0:
		return
	_set_climbing(false)
	_set_crouch(false)
	peeing = false
	knocked = T.KNOCKDOWN_S
	set_collision_mask_value(BOX_LAYER, false)
	velocity = Vector2(0.0, 30.0)


func _set_climbing(on: bool) -> void:
	if on == climbing:
		return
	climbing = on
	if on:
		climbs += 1
		buffer_timer = 0.0
		velocity = Vector2.ZERO
	# pass through ledges while on the trellis
	for l in get_tree().get_nodes_in_group("ledges"):
		if on:
			add_collision_exception_with(l)
		else:
			remove_collision_exception_with(l)


func _set_crouch(on: bool) -> void:
	if on == crouching:
		return
	crouching = on
	var hgt := crouch_px if on else height_px
	body_rect.size = Vector2(width_px, hgt)
	shape.position = Vector2(0, -hgt / 2.0)


func _ready() -> void:
	shape = CollisionShape2D.new()
	body_rect = RectangleShape2D.new()
	body_rect.size = Vector2(width_px, height_px)
	shape.shape = body_rect
	shape.position = Vector2(0, -height_px / 2.0)
	add_child(shape)
	collision_layer = 4          # layer 3: player
	collision_mask = 1 | 2       # ground/walls and boxes/stairs
	floor_snap_length = 14.0
	floor_max_angle = deg_to_rad(T.MAX_SLOPE_DEG)
	floor_constant_speed = true
	z_index = 5
	rng.randomize()
	decay_timer = rng.randf_range(T.BLADDER_DECAY_MIN_S, T.BLADDER_DECAY_MAX_S)


# ---------------------------------------------------------------- bladder

func control_difficulty() -> float:
	## 0 = normal; rises from 1/3 full to 1 at full.
	var full := clampf(T.BEERS_TO_DRUNK / T.BEERS_TO_FILL, T.WOBBLE_START + 0.01, 1.0)   # gauge level of "fully drunk"
	return clampf((bladder - T.WOBBLE_START) / (full - T.WOBBLE_START), 0.0, 1.0)


func can_drink() -> bool:
	return not sleeping and not collapsed and drink_timer <= 0.0


func drink(amount: float = 1.0 / T.BEERS_TO_FILL) -> void:
	beers_drunk += 1
	bladder = minf(bladder + amount, 1.0)
	drink_timer = T.DRINK_TIME
	if bladder >= 0.999:
		bladder = 1.0
		collapsed = true
		empty_timer = rng.randf_range(T.COLLAPSE_EMPTY_MIN_S, T.COLLAPSE_EMPTY_MAX_S)
		last_empty = clock


func _update_bladder(delta: float) -> void:
	clock += delta
	drink_timer = maxf(drink_timer - delta, 0.0)
	if collapsed:
		empty_timer -= delta
		if empty_timer <= 0.0:
			bladder = maxf(bladder - T.COLLAPSE_EMPTY_BEERS / T.BEERS_TO_FILL, 0.0)
			empty_log.append(clock - last_empty)
			last_empty = clock
			empty_timer = rng.randf_range(T.COLLAPSE_EMPTY_MIN_S, T.COLLAPSE_EMPTY_MAX_S)
			if bladder <= T.STAND_AGAIN_AT + 0.001:
				collapsed = false
				decay_timer = rng.randf_range(T.BLADDER_DECAY_MIN_S, T.BLADDER_DECAY_MAX_S)
				last_decay = clock
		return
	decay_timer -= delta
	if decay_timer <= 0.0:
		decay_log.append(clock - last_decay)
		last_decay = clock
		decay_timer = rng.randf_range(T.BLADDER_DECAY_MIN_S, T.BLADDER_DECAY_MAX_S)
		bladder = maxf(bladder - T.BLADDER_DECAY_BEERS / T.BEERS_TO_FILL, 0.0)


# ---------------------------------------------------------------- movement

func _physics_process(delta: float) -> void:
	_update_bladder(delta)
	wobble_t += delta
	var fade := delta / T.LIGHT_FADE_TIME
	if sleeping:
		sleep_time += delta
		velocity = Vector2.ZERO
		awake_amount = move_toward(awake_amount, 0.0, fade)
		if Input.is_action_just_pressed("sleep_q") or Input.is_action_just_pressed("jump") \
				or Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("move_left"):
			wake()
		queue_redraw()
		return
	awake_amount = move_toward(awake_amount, 1.0, fade)

	if collapsed or caught:
		# Down on the ground until the gauge drops back to 2/3 (or caught by the police).
		_set_crouch(false)
		velocity.y = minf(velocity.y + gravity * delta, max_fall)
		velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
		_update_stairs_collision(0.0)
		move_and_slide()
		queue_redraw()
		return

	var raw_dir := Input.get_axis("move_left", "move_right")
	var dir := raw_dir
	var d := control_difficulty()
	if d > 0.0:
		# Harder to control: swaying, stumbling and sluggish legs.
		var sway := sin(wobble_t * 1.9) * 0.6 + sin(wobble_t * 3.3 + 1.3) * 0.4
		dir = clampf(dir + sway * T.WOBBLE_STRENGTH * d, -1.0, 1.0)
		if stumble_timer > 0.0:
			stumble_timer -= delta
			dir = -dir * 0.8 if absf(dir) > 0.1 else signf(sway) * 0.8
		elif rng.randf() < d * T.STUMBLE_RATE * delta:
			stumble_timer = 0.3
	var grounded := is_on_floor()
	if knocked > 0.0:
		knocked -= delta
		if knocked <= 0.0 or (grounded and (T.GROUND_Y - position.y) < 4.0):
			knocked = 0.0
			set_collision_mask_value(BOX_LAYER, true)
	# S / Down: in the bedroom it puts you to bed; anywhere else it crouches
	var in_bedroom: bool = stairs_host != null and stairs_host.is_in_bedroom(global_position)
	var down_crouch: bool = Input.is_action_pressed("sleep") and _climb_zone().size.x <= 0.0
	_set_crouch((Input.is_action_pressed("crouch") or down_crouch) and grounded and not climbing)

	# Trellis: W climbs up, S climbs down
	var zone := _climb_zone()
	if not climbing and zone.size.x > 0.0 and not crouching and knocked <= 0.0:
		var at_top := absf(position.y - zone.position.y) < 6.0
		if (Input.is_action_pressed("jump") and not at_top) or (at_top and Input.is_action_just_pressed("sleep")):
			_set_climbing(true)
	if climbing:
		if zone.size.x <= 0.0:
			_set_climbing(false)
		else:
			var vy := 0.0
			if Input.is_action_pressed("jump"):
				vy = -T.CLIMB_SPEED_M * T.PX_PER_M
			elif Input.is_action_pressed("sleep"):
				vy = T.CLIMB_SPEED_M * T.PX_PER_M
			velocity = Vector2(dir * 0.4 * walk_speed, vy)
			move_and_slide()
			if position.y <= zone.position.y:
				# reached the ledge: step onto it
				position.y = zone.position.y
				velocity = Vector2.ZERO
				_set_climbing(false)
			elif vy > 0.0 and position.y >= T.GROUND_Y - 1.0:
				position.y = T.GROUND_Y
				_set_climbing(false)
			walk_phase += absf(vy) / T.PX_PER_M * delta * 5.0
			climb_anim += absf(vy) / T.PX_PER_M * delta
			queue_redraw()
			return

	# Hold P behind a bush to pee: slowly lowers the yellow gauge (and the drunkenness)
	peeing = Input.is_action_pressed("pee") and pee_spot_ok and grounded and not crouching and bladder > 0.0
	if peeing:
		pee_time += delta
		bladder = maxf(bladder - T.PEE_RATE * delta, 0.0)
		velocity.x = 0.0
		velocity.y = minf(velocity.y + gravity * delta, max_fall)
		move_and_slide()
		queue_redraw()
		return

	# Q at your bed: go to sleep (grandma has to find you asleep in it)
	# At your bed, Q or crouching (S / Down / C / Ctrl / the down button) puts you to sleep
	if grounded and in_bedroom and (Input.is_action_just_pressed("sleep_q") or Input.is_action_just_pressed("sleep")
			or Input.is_action_just_pressed("crouch")):
		_set_crouch(false)
		go_to_sleep()
		return

	coyote_timer = T.COYOTE_TIME if grounded else maxf(coyote_timer - delta, 0.0)
	if Input.is_action_just_pressed("jump"):
		buffer_timer = T.JUMP_BUFFER
	else:
		buffer_timer = maxf(buffer_timer - delta, 0.0)

	velocity.y = minf(velocity.y + gravity * delta, max_fall)

	if buffer_timer > 0.0 and coyote_timer > 0.0 and not crouching:
		velocity.y = jump_velocity
		buffer_timer = 0.0
		coyote_timer = 0.0
		jumps += 1
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= T.JUMP_CUT

	var speed := run_speed if Input.is_action_pressed("run") else walk_speed
	if crouching:
		speed = T.CROUCH_SPEED_M * T.PX_PER_M
	var target := dir * speed
	var rate: float
	if grounded:
		rate = ground_accel if dir != 0.0 else ground_friction
	else:
		rate = air_accel
	rate *= lerpf(1.0, T.DRUNK_ACCEL_FACTOR, d)
	velocity.x = move_toward(velocity.x, target, rate * delta)
	if raw_dir != 0.0:
		facing = signf(raw_dir)

	var was_on_stairs := on_stairs
	_update_stairs_collision(dir)
	move_and_slide()

	# Stairs are one-way (you can walk underneath them, or jump onto them). Once you are on
	# them, walking uphill keeps your feet on the steps.
	if stairs_host and (was_on_stairs or _stairs_solid) and dir != 0.0 and signf(dir) == stairs_host.stair_uphill_dir() \
			and velocity.y >= 0.0:
		var sy: float = stairs_host.stair_surface_y(position.x)
		if not is_nan(sy) and position.y > sy and position.y - sy < 14.0:
			position.y = sy
			velocity.y = 0.0

	on_box = false
	on_stairs = false
	if is_on_floor():
		for i in get_slide_collision_count():
			var c := get_slide_collision(i)
			var other := c.get_collider()
			if c.get_normal().y < -0.5 and other is Node:
				if (other as Node).is_in_group("stairs"):
					on_stairs = true
				elif (other as Node).is_in_group("boxes"):
					on_box = true

	if is_on_floor() and absf(velocity.x) > 5.0:
		walk_phase += absf(velocity.x) / T.PX_PER_M * delta * 6.5
	elif is_on_floor():
		walk_phase = lerpf(walk_phase, roundf(walk_phase / PI) * PI, minf(delta * 10.0, 1.0))
	queue_redraw()


var _stairs_solid := true


## Walking up to the bottom of the stairs and on uphill, you climb them. Crouching (or walking
## the other way) you pass underneath them into the kitchen.
func _update_stairs_collision(dir: float) -> void:
	if stairs_host == null or stairs_host.stairs == null:
		return
	var want := true
	if is_on_floor() and not on_stairs and (T.GROUND_Y - position.y) < 4.0:
		var at_bottom := absf(position.x / T.PX_PER_M - T.STAIR_BOTTOM_X) < 0.45
		want = at_bottom and not crouching and dir != 0.0 and signf(dir) == stairs_host.stair_uphill_dir()
	elif not is_on_floor():
		var sy: float = stairs_host.stair_surface_y(position.x)
		if not is_nan(sy) and position.y > sy + 8.0:
			want = false
	if want != _stairs_solid:
		_stairs_solid = want
		if want:
			remove_collision_exception_with(stairs_host.stairs)
		else:
			add_collision_exception_with(stairs_host.stairs)


func go_to_sleep() -> void:
	sleeping = true
	sleep_time = 0.0
	velocity = Vector2.ZERO
	in_bed = stairs_host != null and stairs_host.is_in_bedroom(global_position)
	if in_bed:
		global_position = stairs_host.bedside_position()
	queue_redraw()


func wake() -> void:
	sleeping = false
	in_bed = false
	walk_phase = 0.0
	buffer_timer = 0.0
	queue_redraw()


func speed_m() -> float:
	return absf(velocity.x) / T.PX_PER_M


func head_position() -> Vector2:
	## Local position of the head (used for the zzz's).
	var s := height_px / 140.0
	if sleeping:
		if in_bed and stairs_host:
			return to_local(stairs_host.bed_head_global())
		return Vector2(-height_px * 0.42, -16.0 * s)
	return Vector2(0, -124) * s


func _limb(from: Vector2, angle: float, length: float) -> Vector2:
	return from + Vector2(sin(angle), cos(angle)) * length


func _draw() -> void:
	if sleeping:
		_draw_lying()
		return
	if collapsed:
		_draw_collapsed()
		return
	if crouching:
		_draw_crouched()
		return
	if climbing:
		_draw_climbing()
		return
	if peeing:
		_draw_peeing()
		return
	var d := control_difficulty()
	if d > 0.0:
		# lean with the sway
		draw_set_transform(Vector2.ZERO, (sin(wobble_t * 1.9) * 0.6 + sin(wobble_t * 3.3 + 1.3) * 0.4) * 0.2 * d)
	var s := height_px / 140.0
	var w := 5.0 * s + 0.6
	var hip := Vector2(0, -60) * s
	var shoulder := Vector2(0, -98) * s
	var neck := Vector2(0, -106) * s
	var head := Vector2(0, -122) * s
	var thigh := 31.0 * s
	var shin := 31.0 * s
	var arm := 23.0 * s
	var forearm := 21.0 * s
	var head_r := 16.0 * s

	var legs: Array = []
	var arms: Array = []
	if not is_on_floor():
		legs = [[0.55 * facing, -0.35 * facing], [-0.15 * facing, -0.75 * facing]]
		arms = [[2.3 * facing, 2.0 * facing], [-2.3 * facing, -2.6 * facing]]
	else:
		var sw := sin(walk_phase)
		var amp := clampf(speed_m() / T.WALK_SPEED_M, 0.0, 1.6) * 0.42
		var a := sw * amp
		var spread := 0.13 * (1.0 - clampf(amp * 3.0, 0.0, 1.0))
		legs = [
			[(a + spread) * facing, (a + spread - absf(a) * 1.2 - 0.05) * facing],
			[(-a - spread) * facing, (-a - spread - absf(a) * 1.2 - 0.05) * facing],
		]
		arms = [
			[(-a * 0.9 - 0.38) * facing, (-a * 0.9 - 0.15) * facing],
			[(a * 0.9 + 0.38) * facing, (a * 0.9 + 0.7) * facing],
		]

	for l in legs:
		var knee := _limb(hip, l[0], thigh)
		var foot := _limb(knee, l[1], shin)
		draw_polyline(PackedVector2Array([hip, knee, foot]), ink, w, true)
	draw_line(neck, hip, ink, w, true)
	for i in arms.size():
		var a2: Array = arms[i]
		if i == 1 and drink_timer > 0.0:
			# Raising a bottle to drink
			var elbow2 := shoulder + Vector2(14.0 * facing, 2.0) * s
			var hand2 := head + Vector2(12.0 * facing, 8.0) * s
			draw_polyline(PackedVector2Array([shoulder, elbow2, hand2]), ink, w, true)
			var tip := hand2 + Vector2(-6.0 * facing, -4.0) * s
			draw_line(hand2 + Vector2(8.0 * facing, 6.0) * s, tip, Color(0.45, 0.24, 0.08), 6.0 * s)
			continue
		var elbow := _limb(shoulder, a2[0], arm)
		var hand := _limb(elbow, a2[1], forearm)
		draw_polyline(PackedVector2Array([shoulder, elbow, hand]), ink, w, true)
	draw_circle(head, head_r, Color(1, 1, 1))
	draw_arc(head, head_r, 0.0, TAU, 32, ink, w, true)
	if d > 0.5:
		# woozy eyes
		draw_arc(head + Vector2(6.0 * facing, -2.0) * s, 3.0 * s, 0.0, PI, 8, ink, 2.0, true)
	else:
		draw_circle(head + Vector2(6.0 * facing, -2.0) * s, 2.4 * s, ink)
	draw_set_transform(Vector2.ZERO, 0.0)


func _draw_peeing() -> void:
	## Standing still, legs apart, a little yellow stream arcing down in front.
	var s := height_px / 140.0
	var w := 5.0 * s + 0.6
	var f := facing
	var hip := Vector2(0, -60) * s
	var shoulder := Vector2(0, -98) * s
	var neck := Vector2(0, -106) * s
	var head := Vector2(0, -122) * s
	for k in [1.0, -1.0]:
		var knee := hip + Vector2(6.0 * k, 31.0) * s
		draw_polyline(PackedVector2Array([hip, knee, Vector2(9.0 * k, 0) * s]), ink, w, true)
	draw_line(neck, hip, ink, w, true)
	var hands := hip + Vector2(8.0 * f, 2.0) * s
	draw_polyline(PackedVector2Array([shoulder, shoulder + Vector2(6.0 * f, 22.0) * s, hands]), ink, w, true)
	draw_polyline(PackedVector2Array([shoulder, shoulder + Vector2(3.0 * f, 22.0) * s, hands + Vector2(-2.0 * f, 1.0) * s]), ink, w, true)
	var pts := PackedVector2Array()
	for i in 9:
		var t := float(i) / 8.0
		pts.append(hands + Vector2(f * t * 26.0 * s, t * t * 58.0 * s + sin(pee_time * 20.0 + t * 6.0) * 1.0))
	draw_polyline(pts, Color(1.0, 0.88, 0.25, 0.85), 2.5, true)
	draw_circle(head, 16.0 * s, Color(1, 1, 1))
	draw_arc(head, 16.0 * s, 0.0, TAU, 32, ink, w, true)
	draw_arc(head + Vector2(6.0 * f, -2.0) * s, 3.0 * s, PI + 0.3, TAU - 0.3, 8, ink, 2.0, true)   # relieved eyes


func _draw_climbing() -> void:
	## Facing the trellis: hands reach up one after the other, knees lift in turn.
	var s := height_px / 140.0
	var w := 5.0 * s + 0.6
	var c := sin(walk_phase)
	var hip := Vector2(0, -60) * s
	var shoulder := Vector2(0, -98) * s
	var neck := Vector2(0, -106) * s
	var head := Vector2(0, -122) * s
	for k in [1.0, -1.0]:
		var lift := maxf(c * k, 0.0)
		var knee := hip + Vector2(9.0 * k, 26.0 - 18.0 * lift) * s
		var foot := Vector2(7.0 * k, -20.0 * lift * s)
		draw_polyline(PackedVector2Array([hip + Vector2(3.0 * k, 0), knee, foot]), ink, w, true)
		var reach := maxf(-c * k, 0.0)
		var elbow := shoulder + Vector2(15.0 * k, -8.0 - 10.0 * reach) * s
		var hand := shoulder + Vector2(11.0 * k, -32.0 - 16.0 * reach) * s
		draw_polyline(PackedVector2Array([shoulder, elbow, hand]), ink, w, true)
		draw_circle(hand, 2.5 * s, ink)
	draw_line(neck, hip, ink, w, true)
	draw_circle(head, 16.0 * s, Color(1, 1, 1))
	draw_arc(head, 16.0 * s, 0.0, TAU, 32, ink, w, true)
	# back of the head: no eye, he faces the wall


func _draw_crouched() -> void:
	## Squatting low, knees bent, leaning forward (top of head about 0.75 m up).
	var s := height_px / 140.0
	var w := 5.0 * s + 0.6
	var f := facing
	var step := sin(walk_phase) * 4.0 * s
	var hip := Vector2(-4.0 * f, -20.0)
	var neck := hip + Vector2(14.0 * f, -16.0)
	var head := neck + Vector2(8.0 * f, -10.0)
	for k in [1.0, -1.0]:
		var knee := hip + Vector2((16.0 * f) + step * k, -6.0)
		var foot := Vector2(-2.0 * f + step * k, 0.0)
		draw_polyline(PackedVector2Array([hip, knee, foot]), ink, w, true)
	draw_line(hip, neck, ink, w, true)
	var sh := hip.lerp(neck, 0.8)
	draw_polyline(PackedVector2Array([sh, sh + Vector2(12.0 * f, 8.0), sh + Vector2(20.0 * f, 2.0)]), ink, w, true)
	draw_polyline(PackedVector2Array([sh, sh + Vector2(6.0 * f, 12.0), sh + Vector2(14.0 * f, 14.0)]), ink, w, true)
	draw_circle(head, 16.0 * s, Color(1, 1, 1))
	draw_arc(head, 16.0 * s, 0.0, TAU, 32, ink, w, true)
	draw_circle(head + Vector2(6.0 * f, -2.0) * s, 2.4 * s, ink)


func _draw_collapsed() -> void:
	## Slumped on the ground, too full to stand.
	var s := height_px / 140.0
	var w := 5.0 * s + 0.6
	var f := facing
	var bob := sin(wobble_t * 2.5) * 1.5 * s
	var hip := Vector2(-6.0 * f, -12.0) * s
	var knee := hip + Vector2(22.0 * f, -20.0) * s
	var foot := hip + Vector2(40.0 * f, -1.0) * s
	var neck := hip + Vector2(14.0 * f, -46.0 + bob) * s
	var head := neck + Vector2(14.0 * f, -6.0) * s
	draw_polyline(PackedVector2Array([hip, knee, foot]), ink, w, true)
	draw_polyline(PackedVector2Array([hip, knee + Vector2(-5.0 * f, 2.0) * s, foot + Vector2(-6.0 * f, 0.0) * s]), ink, w, true)
	draw_line(hip, neck, ink, w, true)
	var sh := hip.lerp(neck, 0.8)
	draw_polyline(PackedVector2Array([sh, sh + Vector2(14.0 * f, 14.0) * s, knee + Vector2(2.0 * f, 2.0) * s]), ink, w, true)
	draw_polyline(PackedVector2Array([sh, sh + Vector2(4.0 * f, 18.0) * s, hip + Vector2(-8.0 * f, 8.0) * s]), ink, w, true)
	draw_circle(head, 16.0 * s, Color(1, 1, 1))
	draw_arc(head, 16.0 * s, 0.0, TAU, 32, ink, w, true)
	# dizzy eyes (little x's)
	var e := head + Vector2(6.0 * f, -2.0) * s
	draw_line(e + Vector2(-2.5, -2.5) * s, e + Vector2(2.5, 2.5) * s, ink, 2.0)
	draw_line(e + Vector2(-2.5, 2.5) * s, e + Vector2(2.5, -2.5) * s, ink, 2.0)


func _draw_lying() -> void:
	var s := height_px / 140.0
	var w := 5.0 * s + 0.6
	var head_r := 16.0 * s
	var head := head_position()
	var L := height_px * 0.8
	# Lying on its back, head on the left, body to the right
	var neck := head + Vector2(head_r + 2.0, 3.0)
	var hip := neck + Vector2(L * 0.38, 0)
	var knee := hip + Vector2(L * 0.2, -L * 0.07)
	var foot := hip + Vector2(L * 0.4, 0)
	var shoulder := neck + Vector2(L * 0.07, 0)
	var hand := shoulder + Vector2(L * 0.22, -2.0)
	draw_polyline(PackedVector2Array([hip, knee, foot]), ink, w, true)
	draw_polyline(PackedVector2Array([hip, knee + Vector2(4, 2), foot + Vector2(3, 0)]), ink, w, true)
	draw_line(neck, hip, ink, w, true)
	draw_line(shoulder, hand, ink, w, true)
	draw_circle(head, head_r, Color(1, 1, 1))
	draw_arc(head, head_r, 0.0, TAU, 32, ink, w, true)
	# closed eye
	draw_arc(head + Vector2(3, -3) * s, 3.5 * s, 0.2, PI - 0.2, 8, ink, 2.0, true)
	if in_bed and stairs_host:
		var r: Rect2 = stairs_host.blanket_rect_global()
		r.position = to_local(r.position)
		draw_rect(r, Color(0.86, 0.28, 0.30))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 6)), Color(0.96, 0.92, 0.88))
		draw_rect(r, Color(0.20, 0.14, 0.14), false, 2.0)


## Draw the floating zzz's onto an overlay (screen-space) canvas item, so they stay bright
## in the dark.
func draw_zzz(ci: CanvasItem) -> void:
	if not sleeping:
		return
	var font := ThemeDB.fallback_font
	var s := height_px / 140.0
	var xf := get_global_transform_with_canvas()
	var base := head_position() + Vector2(14, -20) * s
	for i in 3:
		var ph := fmod(sleep_time * 0.55 + i / 3.0, 1.0)
		var a := clampf(ph * 8.0, 0.0, 1.0) * (1.0 - ph)
		var size := int(14 + ph * 20)
		var pos := xf * (base + Vector2(ph * 34.0 + sin(ph * TAU) * 6.0, -ph * 70.0))
		ci.draw_string_outline(font, pos, "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0.05, 0.06, 0.20, a))
		ci.draw_string(font, pos, "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.85, 0.92, 1.0, a))


func zzz_count() -> int:
	return 3 if sleeping else 0
