extends Node2D
## Grandma: a stick figure with a grey bun, glasses and a dress, pacing back and forth
## in the kitchen (stopping often), sitting in her armchair to watch TV for long spells, and
## now and then climbing the stairs to check the bed. main.gd decides when she sees the player.

const T := preload("res://scripts/tuning.gd")
const M := T.PX_PER_M
const INK := Color(0.10, 0.08, 0.12)

var dir := 1.0
var pause := 0.0
var phase := 0.0
var travelled := 0.0
var x_min := T.GRANDMA_X_MIN * M
var x_max := T.GRANDMA_X_MAX * M

# Her routine: pacing (with frequent pauses), watching TV in the armchair, checking the bed
var visit_timer := 0.0         # time left in this pacing spell before her next activity
var visiting := false
var path: Array = []           # waypoints (x m, h m) still to walk
var checking := 0.0            # > 0 while standing at the bed
var checks := 0
var just_checked := false      # true for one physics step when she has looked at the bed
var watching_tv := false       # sitting in the armchair with the TV on
var sitting := false
var tv_time := 0.0
var going_to_chair := false
var next_pause := 0.0
var pause_flip := false        # turn around after this pause (only at the ends)
var pause_count := 0
var pace_time := 0.0           # seconds spent walking while pacing
var tv_sessions := 0
var routine_on := true         # self-test switches her own TV / bed-check routine off
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	z_index = 4
	position = Vector2(1.8 * M, T.GROUND_Y)
	rng.randomize()
	visit_timer = rng.randf_range(T.GRANDMA_PACE_MIN_S, T.GRANDMA_PACE_MAX_S)
	next_pause = rng.randf_range(T.GRANDMA_PAUSE_EVERY_MIN_S, T.GRANDMA_PAUSE_EVERY_MAX_S)


func height_m() -> float:
	return (T.GROUND_Y - position.y) / M


func start_visit() -> void:
	stop_tv()
	visiting = true
	pause = 0.0
	path = [Vector2(T.STAIR_BOTTOM_X, 0.0), Vector2(T.STAIR_TOP_X, T.HOUSE_FLOOR_H),
		Vector2(T.GRANDMA_BEDSIDE_X, T.HOUSE_FLOOR_H), Vector2(-1, -1),   # (-1,-1) = stop and check
		Vector2(T.STAIR_TOP_X, T.HOUSE_FLOOR_H), Vector2(T.STAIR_BOTTOM_X, 0.0),
		Vector2((T.GRANDMA_X_MIN + T.GRANDMA_X_MAX) / 2.0, 0.0)]


func start_tv(seconds: float = -1.0) -> void:
	visiting = false
	going_to_chair = true
	tv_time = seconds if seconds > 0.0 else rng.randf_range(T.GRANDMA_TV_MIN_S, T.GRANDMA_TV_MAX_S)
	pause = 0.0


func stop_tv() -> void:
	watching_tv = false
	sitting = false
	going_to_chair = false


func _physics_process(delta: float) -> void:
	just_checked = false
	if visiting:
		_walk_path(delta)
	elif going_to_chair or sitting:
		_tv(delta)
	else:
		_pace(delta)
		visit_timer -= delta
		if visit_timer <= 0.0 and pause <= 0.0 and routine_on:
			if rng.randf() < T.GRANDMA_TV_CHANCE:
				start_tv()
			else:
				start_visit()
	queue_redraw()


func _tv(delta: float) -> void:
	if going_to_chair:
		var target := T.ARMCHAIR_X * M
		var step := T.GRANDMA_SPEED_M * M * delta
		if absf(target - position.x) <= step:
			position.x = target
			going_to_chair = false
			sitting = true
			watching_tv = true
			tv_sessions += 1
			dir = 1.0                      # facing the TV
		else:
			dir = signf(target - position.x)
			position.x += dir * step
			travelled += step / M
			phase += T.GRANDMA_SPEED_M * delta * 7.0
		return
	tv_time -= delta
	if tv_time <= 0.0:
		stop_tv()
		visit_timer = rng.randf_range(T.GRANDMA_PACE_MIN_S, T.GRANDMA_PACE_MAX_S)


func _walk_path(delta: float) -> void:
	if checking > 0.0:
		checking -= delta
		phase = lerpf(phase, roundf(phase / PI) * PI, minf(delta * 8.0, 1.0))
		if checking <= 0.0:
			path.pop_front()
		return
	if path.is_empty():
		visiting = false
		visit_timer = rng.randf_range(T.GRANDMA_PACE_MIN_S, T.GRANDMA_PACE_MAX_S)
		return
	var target: Vector2 = path[0]
	if target.x < 0.0:
		# At the bed: look at it
		checking = T.GRANDMA_CHECK_TIME
		checks += 1
		just_checked = true
		pause = T.GRANDMA_CHECK_TIME
		dir = -1.0
		return
	pause = 0.0
	var here := Vector2(position.x / M, height_m())
	var to := target - here
	var step := T.GRANDMA_SPEED_M * delta
	if to.length() <= step:
		here = target
		path.pop_front()
	else:
		here += to.normalized() * step
	if absf(to.x) > 0.001:
		dir = signf(to.x)
	position = Vector2(here.x * M, T.GROUND_Y - here.y * M)
	travelled += step
	phase += T.GRANDMA_SPEED_M * delta * 7.0


func _pace(delta: float) -> void:
	if pause > 0.0:
		pause -= delta
		phase = lerpf(phase, roundf(phase / PI) * PI, minf(delta * 8.0, 1.0))
		if pause <= 0.0 and pause_flip:
			dir = -dir
		return
	var step := T.GRANDMA_SPEED_M * M * delta
	position.x += dir * step
	travelled += step / M
	phase += T.GRANDMA_SPEED_M * delta * 7.0
	pace_time += delta
	next_pause -= delta
	if position.x >= x_max and dir > 0.0:
		position.x = x_max
		_pause(T.GRANDMA_PAUSE, true)
	elif position.x <= x_min and dir < 0.0:
		position.x = x_min
		_pause(T.GRANDMA_PAUSE, true)
	elif next_pause <= 0.0:
		# she stops now and then in the middle, too
		_pause(rng.randf_range(T.GRANDMA_PAUSE_MIN_S, T.GRANDMA_PAUSE_MAX_S), rng.randf() < 0.3)


func _pause(t: float, flip: bool) -> void:
	pause = t
	pause_flip = flip
	pause_count += 1
	next_pause = rng.randf_range(T.GRANDMA_PAUSE_EVERY_MIN_S, T.GRANDMA_PAUSE_EVERY_MAX_S)


func _limb(from: Vector2, angle: float, length: float) -> Vector2:
	return from + Vector2(sin(angle), cos(angle)) * length


func _draw() -> void:
	if sitting:
		_draw_sitting()
		return
	var s := T.GRANDMA_HEIGHT_M * M / 140.0
	var f := dir
	var w := 4.5 * s + 0.6
	var hip := Vector2(0, -60) * s
	var lean := Vector2(8.0 * f, 0) * s          # a little hunched forward
	var shoulder := Vector2(0, -98) * s + lean
	var neck := Vector2(0, -106) * s + lean * 1.3
	var head := Vector2(0, -121) * s + lean * 1.6
	var head_r := 15.0 * s
	var moving := pause <= 0.0
	var a := sin(phase) * (0.3 if moving else 0.0)

	# Legs (under the dress)
	for l in [[a + 0.08, -0.05], [-a - 0.08, -0.05]]:
		var knee := _limb(hip, l[0] * f, 31.0 * s)
		var foot := _limb(knee, (l[0] + l[1] - absf(a) * 0.8) * f, 31.0 * s)
		draw_polyline(PackedVector2Array([hip, knee, foot]), INK, w, true)
		draw_line(foot, foot + Vector2(6.0 * f, 0) * s, INK, w, true)
	draw_line(neck, hip, INK, w, true)
	# Dress and apron
	var dress := PackedVector2Array([shoulder + Vector2(-10, 4) * s, shoulder + Vector2(10, 4) * s,
		hip + Vector2(24, 28) * s, hip + Vector2(-24, 28) * s])
	draw_colored_polygon(dress, Color(0.56, 0.36, 0.66))
	draw_polyline(PackedVector2Array([dress[0], dress[1], dress[2], dress[3], dress[0]]), INK, 2.0, true)
	var apron := PackedVector2Array([hip + Vector2(3 * f, -18) * s, hip + Vector2(17 * f, -18) * s,
		hip + Vector2(21 * f, 24) * s, hip + Vector2(4 * f, 24) * s])
	draw_colored_polygon(apron, Color(0.97, 0.96, 0.92))
	# Arms: one swings, one rests on her back
	var elbow := _limb(shoulder, (-a * 0.8 + 0.35) * f, 22.0 * s)
	draw_polyline(PackedVector2Array([shoulder, elbow, _limb(elbow, (-a * 0.8 + 0.9) * f, 20.0 * s)]), INK, w, true)
	var elbow2 := _limb(shoulder, -0.5 * f, 20.0 * s)
	draw_polyline(PackedVector2Array([shoulder, elbow2, hip + Vector2(-6 * f, -6) * s]), INK, w, true)
	# Head, grey hair bun, glasses
	draw_circle(head + Vector2(-13.0 * f, -9.0) * s, 9.0 * s, Color(0.80, 0.80, 0.84))
	draw_arc(head + Vector2(-13.0 * f, -9.0) * s, 9.0 * s, 0, TAU, 16, INK, 2.0, true)
	draw_circle(head, head_r, Color(1, 1, 1))
	draw_arc(head, head_r, PI + 0.2, TAU - 0.2, 16, Color(0.80, 0.80, 0.84), 7.0 * s, true)
	draw_arc(head, head_r, 0.0, TAU, 32, INK, w, true)
	var g := head + Vector2(7.0 * f, -1.0) * s
	draw_arc(g, 4.5 * s, 0, TAU, 12, INK, 1.8, true)
	draw_line(g + Vector2(-4.5 * f, 0) * s, g + Vector2(-11.0 * f, -2) * s, INK, 1.5)
	draw_circle(g, 1.6 * s, INK)
	draw_arc(head + Vector2(6.0 * f, 7.0) * s, 4.0 * s, 0.3, PI - 0.3, 8, INK, 1.8, true)   # smile


func _draw_sitting() -> void:
	## In the armchair, facing the TV on her right.
	var s := T.GRANDMA_HEIGHT_M * M / 140.0
	var w := 4.5 * s + 0.6
	var seat := -0.45 * M
	var hip := Vector2(-4, seat)
	var knee := hip + Vector2(24, 0) * s
	var foot := knee + Vector2(2, 0.45 * M / s) * s
	draw_polyline(PackedVector2Array([hip, knee, Vector2(foot.x, 0)]), INK, w, true)
	draw_polyline(PackedVector2Array([hip + Vector2(0, 3), knee + Vector2(-3, 3), Vector2(foot.x - 4, 0)]), INK, w, true)
	var shoulder := hip + Vector2(4, -38) * s
	var head := shoulder + Vector2(4, -22) * s
	var dress := PackedVector2Array([shoulder + Vector2(-9, 3) * s, shoulder + Vector2(9, 3) * s, knee + Vector2(2, 6) * s, hip + Vector2(-8, 8) * s])
	draw_colored_polygon(dress, Color(0.56, 0.36, 0.66))
	draw_line(shoulder, hip, INK, w, true)
	draw_polyline(PackedVector2Array([shoulder, shoulder + Vector2(10, 16) * s, knee + Vector2(-6, -4) * s]), INK, w, true)
	draw_circle(head + Vector2(-13.0, -9.0) * s, 9.0 * s, Color(0.80, 0.80, 0.84))
	draw_circle(head, 15.0 * s, Color(1, 1, 1))
	draw_arc(head, 15.0 * s, PI + 0.2, TAU - 0.2, 16, Color(0.80, 0.80, 0.84), 7.0 * s, true)
	draw_arc(head, 15.0 * s, 0.0, TAU, 32, INK, w, true)
	draw_arc(head + Vector2(7.0, -1.0) * s, 4.5 * s, 0, TAU, 12, INK, 1.8, true)
	draw_arc(head + Vector2(6.0, 7.0) * s, 4.0 * s, 0.3, PI - 0.3, 8, INK, 1.8, true)
