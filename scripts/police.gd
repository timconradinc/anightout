extends Node2D
## A policeman pacing the street (never inside the house). Every 1-5 seconds he picks a way to
## look, left or right, and walks that way (sometimes he just stands and looks). When he is out
## of the light he switches on a flashlight pointing the way he is looking. He stays on the
## street: he can't climb and only sees at street level (main.gd decides what he sees).

const T := preload("res://scripts/tuning.gd")
const Lights := preload("res://scripts/lights.gd")
const M := T.PX_PER_M
const INK := Color(0.08, 0.08, 0.12)
const NAVY := Color(0.12, 0.18, 0.42)
const NAVY_DARK := Color(0.07, 0.10, 0.25)
const GOLD := Color(0.95, 0.80, 0.30)

var x_min := 0.0
var x_max := 0.0
var facing := 1.0
var walking := true
var look_timer := 0.0
var look_log: Array = []          # how long each look lasted (s)
var look_clock := 0.0
var phase := 0.0
var frozen := false               # self-test: hold still
var flashlight_on := false
var alert := false                # sees the player right now
var travelled := 0.0
var turns := 0
var flashlight: PointLight2D
var beam: Node2D
var rng := RandomNumberGenerator.new()


func setup(range_m: Array, start_m: float, seed_value: int) -> void:
	x_min = float(range_m[0]) * M
	x_max = float(range_m[1]) * M
	position = Vector2(start_m * M, T.GROUND_Y)
	rng.seed = seed_value


func _ready() -> void:
	z_as_relative = false
	z_index = 16          # in front of the trees (they're at 15)
	_new_look()
	flashlight = Lights.cone_light(T.FLASHLIGHT_RANGE_M * M, T.FLASHLIGHT_HALF_ANGLE_DEG,
		Color(1.0, 0.97, 0.85), T.FLASHLIGHT_ENERGY)
	flashlight.position = Vector2(0.25 * M, -T.FLASHLIGHT_HEIGHT_M * M)
	add_child(flashlight)
	# A faint visible beam in the air
	beam = Node2D.new()
	beam.z_index = 1
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam.material = mat
	beam.draw.connect(_draw_beam)
	add_child(beam)
	set_flashlight(false)


func _new_look() -> void:
	if look_clock > 0.0:
		look_log.append(look_clock)
	look_clock = 0.0
	look_timer = rng.randf_range(T.POLICE_LOOK_MIN_S, T.POLICE_LOOK_MAX_S)
	var new_facing := -1.0 if rng.randf() < 0.5 else 1.0
	if new_facing != facing:
		turns += 1
	facing = new_facing
	walking = rng.randf() >= T.POLICE_STAND_CHANCE


func set_flashlight(on: bool) -> void:
	flashlight_on = on
	flashlight.enabled = on
	flashlight.rotation = 0.0 if facing > 0.0 else PI
	flashlight.position = Vector2(0.25 * M * facing, -T.FLASHLIGHT_HEIGHT_M * M)
	beam.visible = on
	beam.queue_redraw()


## Where the flashlight is, in metres (x along the level, h above the street).
func flashlight_point_m() -> Vector2:
	return Vector2(position.x / M + 0.25 * facing, T.FLASHLIGHT_HEIGHT_M)


func _process(delta: float) -> void:
	if not frozen:
		look_clock += delta
		look_timer -= delta
		if look_timer <= 0.0:
			_new_look()
		if walking:
			position.x += facing * T.POLICE_SPEED_M * M * delta
			travelled += T.POLICE_SPEED_M * delta
			phase += T.POLICE_SPEED_M * delta * 6.0
			if position.x >= x_max and facing > 0.0:
				position.x = x_max
				facing = -1.0
				turns += 1
			elif position.x <= x_min and facing < 0.0:
				position.x = x_min
				facing = 1.0
				turns += 1
		else:
			phase = lerpf(phase, roundf(phase / PI) * PI, minf(delta * 8.0, 1.0))
	flashlight.rotation = 0.0 if facing > 0.0 else PI
	flashlight.position = Vector2(0.25 * M * facing, -T.FLASHLIGHT_HEIGHT_M * M)
	queue_redraw()
	beam.queue_redraw()


func _limb(from: Vector2, angle: float, length: float) -> Vector2:
	return from + Vector2(sin(angle), cos(angle)) * length


func _draw_beam() -> void:
	if not flashlight_on:
		return
	var o := Vector2(0.3 * M * facing, -T.FLASHLIGHT_HEIGHT_M * M)
	var r := T.FLASHLIGHT_RANGE_M * M
	var a := deg_to_rad(T.FLASHLIGHT_HALF_ANGLE_DEG)
	var tip1 := o + Vector2(cos(a) * facing, -sin(a)) * r
	var tip2 := o + Vector2(cos(a) * facing, sin(a)) * r
	beam.draw_colored_polygon(PackedVector2Array([o, tip1, tip2]), Color(1.0, 0.95, 0.75, 0.10))
	beam.draw_colored_polygon(PackedVector2Array([o, o.lerp(tip1, 0.5), o.lerp(tip2, 0.5)]), Color(1.0, 0.95, 0.75, 0.10))


func _draw() -> void:
	var s := T.POLICE_HEIGHT_M * M / 140.0
	var f := facing
	var w := 5.0 * s + 0.6
	var a := sin(phase) * (0.35 if walking and not frozen else 0.0)
	var hip := Vector2(0, -60) * s
	var shoulder := Vector2(0, -98) * s
	var neck := Vector2(0, -106) * s
	var head := Vector2(0, -121) * s
	# Legs: dark trousers with black shoes
	for l in [[a + 0.06, -0.04], [-a - 0.06, -0.04]]:
		var knee := _limb(hip, l[0] * f, 31.0 * s)
		var foot := _limb(knee, (l[0] + l[1] - absf(a) * 0.8) * f, 31.0 * s)
		draw_polyline(PackedVector2Array([hip, knee, foot]), NAVY_DARK, w * 1.8, true)
		draw_line(foot, foot + Vector2(8.0 * f, 0) * s, INK, w * 1.4, true)
	# Uniform jacket, belt, badge
	var jacket := PackedVector2Array([shoulder + Vector2(-11, -3) * s, shoulder + Vector2(11, -3) * s,
		hip + Vector2(10, 6) * s, hip + Vector2(-10, 6) * s])
	draw_colored_polygon(jacket, NAVY)
	draw_polyline(PackedVector2Array([jacket[0], jacket[1], jacket[2], jacket[3], jacket[0]]), INK, 2.0, true)
	draw_rect(Rect2(hip + Vector2(-10, -2) * s, Vector2(20, 5) * s), INK)
	draw_rect(Rect2(hip + Vector2(-2, -2) * s, Vector2(4, 5) * s), GOLD)
	draw_circle(shoulder + Vector2(5.0 * f, 8.0) * s, 2.6 * s, GOLD)           # badge
	for bx in [0.0]:
		draw_circle(shoulder + Vector2(bx, 18) * s, 1.4 * s, GOLD)
		draw_circle(shoulder + Vector2(bx, 28) * s, 1.4 * s, GOLD)
	# Arms: front hand holds the flashlight forward, back arm swings
	var hand := shoulder + Vector2(22.0 * f, 22.0) * s
	draw_polyline(PackedVector2Array([shoulder, shoulder + Vector2(10.0 * f, 18.0) * s, hand]), NAVY, w * 1.4, true)
	draw_line(hand, hand + Vector2(9.0 * f, -1.0) * s, Color(0.25, 0.25, 0.28), 6.0 * s)    # flashlight
	draw_circle(hand + Vector2(10.0 * f, -1.0) * s, 3.0 * s, Color(1.0, 0.95, 0.7) if flashlight_on else Color(0.5, 0.5, 0.5))
	var elbow := _limb(shoulder, -a * 0.8 * f, 22.0 * s)
	draw_polyline(PackedVector2Array([shoulder, elbow, _limb(elbow, (-a * 0.8 - 0.2) * f, 20.0 * s)]), NAVY, w * 1.4, true)
	# Head and peaked police cap with badge
	draw_line(neck, shoulder, INK, w, true)
	draw_circle(head, 15.0 * s, Color(1, 1, 1))
	draw_arc(head, 15.0 * s, 0.0, TAU, 32, INK, w, true)
	draw_circle(head + Vector2(6.0 * f, 0.0) * s, 2.3 * s, INK)
	var cap := Rect2(head + Vector2(-16, -22) * s, Vector2(32, 11) * s)
	draw_rect(cap, NAVY_DARK)
	draw_rect(Rect2(head + Vector2(-17, -12) * s, Vector2(34, 4) * s), INK)
	draw_colored_polygon(PackedVector2Array([head + Vector2(6.0 * f, -9) * s, head + Vector2(24.0 * f, -6) * s,
		head + Vector2(6.0 * f, -6) * s]), INK)                                              # visor
	draw_circle(head + Vector2(0, -17) * s, 3.0 * s, GOLD)
	if alert:
		draw_string(ThemeDB.fallback_font, head + Vector2(-6, -30) * s, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0, 0.3, 0.2))
