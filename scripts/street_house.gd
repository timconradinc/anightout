extends Node2D
## A two-storey house along the street, seen from outside only, with a climbable trellis up to
## the daughter's window ledge. Upstairs the daughter (left window) switches her light on and
## off; her dad (right window) sleeps in the dark and puts his light on when he gets up.

const T := preload("res://scripts/tuning.gd")
const Lights := preload("res://scripts/lights.gd")
const M := T.PX_PER_M
const OUT := Color(0.18, 0.14, 0.18)
const FACADES := [Color(0.95, 0.72, 0.58), Color(0.72, 0.85, 0.78), Color(0.85, 0.78, 0.95)]
const ROOFS := [Color(0.62, 0.28, 0.24), Color(0.36, 0.40, 0.50), Color(0.55, 0.30, 0.30)]
const FLOOR_H := 2.6
const WALL_TOP := 5.4
const ROOF_TOP := 6.7
const WIN_H0 := 3.4
const WIN_H1 := 4.6

var x0 := 0.0
var x1 := 0.0
var style := 0
var family := false

# family house parts (metres)
var girl_win := Vector2.ZERO      # x range of the daughter's window
var dad_win := Vector2.ZERO       # x range of the dad's window
var trellis := Vector2.ZERO       # x range of the trellis
var ledge := Vector2.ZERO         # x range of the window ledge you can stand on
var ledge_body: StaticBody2D

# people inside (x in metres, on the upper floor)
var girl_x := 0.0
var girl_dir := 1.0
var girl_pause := 0.0
var girl_hold := 0.0
var girl_target := -1.0
var girl_phase := 0.0
var dad_x := 0.0
var dad_dir := -1.0
var dad_pause := 0.0
var dad_hold := 0.0
var dad_target := -1.0
var dad_phase := 0.0
var rng := RandomNumberGenerator.new()

# Lights: the daughter switches hers on and off; dad sleeps in the dark and puts his light on
# when he gets up. He gets angry fast if he sees you, and calms down slowly.
var girl_light := true
var girl_light_timer := 0.0
var dad_awake := false
var dad_timer := 0.0
var dad_anger := 0.0
var dad_armed := true             # ready to add trouble when fully angry
var light_hold := 0.0             # self-test: keep the current lights as they are
var player_near := false          # window lights (and the people) only show when you're near
var girl_away := 0.0              # > 0: she has stepped away from the window
var girl_away_check := 8.0
var dad_sight := 4.0              # how far this dad sees (random 10-30% less than DAD_SIGHT_M)
var girl_lamp: PointLight2D
var dad_lamp: PointLight2D


func setup(spec: Array) -> void:
	x0 = float(spec[0])
	x1 = float(spec[1])
	style = int(spec[2])
	family = bool(spec[3])


func p(x: float, h: float) -> Vector2:
	return Vector2(x * M, T.GROUND_Y - h * M)


func prect(ax: float, h0: float, bx: float, h1: float) -> Rect2:
	return Rect2(p(ax, h1), Vector2((bx - ax) * M, (h1 - h0) * M))


func _ready() -> void:
	z_index = -2
	rng.randomize()                   # lights, timings and dad differ every game
	dad_sight = T.DAD_SIGHT_M * rng.randf_range(T.DAD_SIGHT_MIN_F, T.DAD_SIGHT_MAX_F)
	if family:
		trellis = Vector2(x0 + 1.6, x0 + 2.4)          # right under the daughter's window
		girl_win = Vector2(x0 + 1.3, x0 + 2.7)
		dad_win = Vector2(x1 - 2.4, x1 - 1.0)
		ledge = Vector2(girl_win.x - 0.2, girl_win.y + 0.2)
		girl_x = girl_win.x + 0.4
		dad_x = (dad_win.x + dad_win.y) / 2.0 + 0.8
		# The ledge under the daughter's window: stand on it from above
		ledge_body = StaticBody2D.new()
		ledge_body.add_to_group("ledges")
		ledge_body.collision_layer = 2
		ledge_body.collision_mask = 0
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		var r := prect(ledge.x, T.LEDGE_H - 0.12, ledge.y, T.LEDGE_H)
		rect.size = r.size
		cs.shape = rect
		cs.position = r.get_center()
		cs.one_way_collision = true
		ledge_body.add_child(cs)
		add_child(ledge_body)
		# warm light in each upstairs window (switched on and off)
		var lamps: Array = []
		for w in [girl_win, dad_win]:
			var wr := prect(w.x, WIN_H0, w.y, WIN_H1)
			var l := Lights.room_light(wr.size + Vector2(30, 30), Color(1.0, 0.85, 0.6), 0.9)
			l.position = wr.get_center()
			add_child(l)
			lamps.append(l)
		girl_lamp = lamps[0]
		dad_lamp = lamps[1]
		girl_light = rng.randf() < 0.7
		girl_light_timer = rng.randf_range(4.0, 14.0)
		dad_awake = rng.randf() < 0.4
		dad_timer = rng.randf_range(4.0, 14.0)
		_apply_lights()


func _apply_lights() -> void:
	if girl_lamp:
		girl_lamp.visible = girl_light and player_near
		dad_lamp.visible = dad_awake and player_near


func _roll_sight() -> void:
	dad_sight = T.DAD_SIGHT_M * rng.randf_range(T.DAD_SIGHT_MIN_F, T.DAD_SIGHT_MAX_F)


func set_player_near(on: bool) -> void:
	if on != player_near:
		player_near = on
		_apply_lights()
		queue_redraw()


## Trellis climbing area in pixels (x range, from the ledge down to the street).
func climb_rect_px() -> Rect2:
	return prect(trellis.x, 0.0, trellis.y, T.LEDGE_H)


func girl_window_center() -> float:
	return (girl_win.x + girl_win.y) / 2.0


func dad_window_center() -> float:
	return (dad_win.x + dad_win.y) / 2.0


## She can only be seen (and talked to) with her light on.
func girl_in_view() -> bool:
	return family and girl_light and girl_x > girl_win.x + 0.1 and girl_x < girl_win.y - 0.1


func dad_in_view() -> bool:
	return family and dad_awake and dad_x > dad_win.x + 0.1 and dad_x < dad_win.y - 0.1


## Bring the daughter to her window (light on) and keep her there for a while.
func girl_come_to_window(seconds: float) -> void:
	set_girl_light(true, maxf(light_hold, seconds + 5.0))
	girl_target = girl_window_center()
	girl_hold = seconds


## Step away from the window (out of view) for a while, then come back.
func girl_go_away(seconds: float) -> void:
	girl_away = seconds
	girl_target = -1.0
	girl_hold = 0.0


## "Walking away" for good: her light goes off for a while.
func girl_walk_away() -> void:
	girl_hold = 0.0
	girl_target = -1.0
	set_girl_light(false, 5.0)


func set_girl_light(on: bool, hold: float = 0.0) -> void:
	girl_light = on
	light_hold = maxf(light_hold, hold)
	_apply_lights()


## Dad gets up (light on) and comes to his window.
func dad_come_to_window(seconds: float) -> void:
	dad_wake(seconds + 10.0)
	dad_target = dad_window_center()
	dad_hold = seconds


func dad_wake(hold: float = 0.0) -> void:
	dad_awake = true
	_roll_sight()
	light_hold = maxf(light_hold, hold)
	_apply_lights()


## Dad goes back to bed: light off, he doesn't see anything.
func dad_to_bed(hold: float = 0.0) -> void:
	dad_awake = false
	dad_target = -1.0
	light_hold = maxf(light_hold, hold)
	_apply_lights()


func dad_stay_away() -> void:
	dad_to_bed(60.0)


func _process(delta: float) -> void:
	if not family:
		return
	# Lights going on and off
	if light_hold > 0.0:
		light_hold -= delta
	else:
		girl_light_timer -= delta
		if girl_light_timer <= 0.0:
			girl_light = not girl_light
			girl_light_timer = rng.randf_range(T.GIRL_LIGHT_ON_MIN_S, T.GIRL_LIGHT_ON_MAX_S) if girl_light \
				else rng.randf_range(T.GIRL_LIGHT_OFF_MIN_S, T.GIRL_LIGHT_OFF_MAX_S)
		dad_timer -= delta
		if dad_timer <= 0.0 and dad_anger < 0.3:
			dad_awake = not dad_awake
			if dad_awake:
				_roll_sight()
			dad_timer = rng.randf_range(T.DAD_AWAKE_MIN_S, T.DAD_AWAKE_MAX_S) if dad_awake \
				else rng.randf_range(T.DAD_SLEEP_MIN_S, T.DAD_SLEEP_MAX_S)
		_apply_lights()
	# Now and then she steps away from her window (out of view) and comes back
	if girl_light and light_hold <= 0.0 and girl_away <= 0.0 and girl_target < 0.0:
		girl_away_check -= delta
		if girl_away_check <= 0.0:
			girl_away_check = rng.randf_range(T.GIRL_AWAY_EVERY_MIN_S, T.GIRL_AWAY_EVERY_MAX_S)
			if rng.randf() < T.GIRL_AWAY_CHANCE:
				girl_go_away(rng.randf_range(T.GIRL_AWAY_MIN_S, T.GIRL_AWAY_MAX_S))
	if girl_light and girl_away > 0.0:
		girl_away -= delta
		var away_x := x0 + 0.5
		if absf(girl_x - away_x) > 0.01:
			girl_dir = signf(away_x - girl_x)
			girl_x = move_toward(girl_x, away_x, T.FAMILY_SPEED_M * delta)
			girl_phase += delta * 4.0
		if girl_away <= 0.0:
			girl_target = girl_window_center()      # back to the window
			girl_hold = 0.5
	# Daughter paces within her lit window, pausing often
	elif girl_light:
		var g := _walk(girl_x, girl_dir, girl_pause, girl_hold, girl_target, girl_win.x + 0.2, girl_win.y - 0.2, T.FAMILY_SPEED_M, delta)
		girl_x = g[0]; girl_dir = g[1]; girl_pause = g[2]; girl_hold = g[3]; girl_target = g[4]
		if g[5]:
			girl_phase += delta * 4.0
	# Dad moves (slowly) only when he's up
	if dad_awake:
		var d := _walk(dad_x, dad_dir, dad_pause, dad_hold, dad_target, x0 + 0.5, x1 - 0.5, T.DAD_SPEED_M, delta)   # across the whole floor
		dad_x = d[0]; dad_dir = d[1]; dad_pause = d[2]; dad_hold = d[3]; dad_target = d[4]
		if d[5]:
			dad_phase += delta * 3.0
	queue_redraw()


## One pacing step. Returns [x, dir, pause, hold, target, moving].
func _walk(x: float, dir: float, pause: float, hold: float, target: float, lo: float, hi: float, spd: float, delta: float) -> Array:
	var speed := spd * delta
	if target >= 0.0:
		if absf(target - x) <= speed:
			x = target
			target = -1.0
			pause = maxf(hold, 0.5)
			hold = 0.0
		else:
			dir = signf(target - x)
			x += dir * speed
			return [x, dir, pause, hold, target, true]
	if pause > 0.0:
		pause -= delta
		return [x, dir, pause, hold, target, false]
	x += dir * speed
	if x >= hi:
		x = hi
		dir = -1.0
		pause = rng.randf_range(1.0, 3.0)
	elif x <= lo:
		x = lo
		dir = 1.0
		pause = rng.randf_range(1.0, 3.0)
	elif rng.randf() < delta * 0.25:
		pause = rng.randf_range(1.5, 4.0)
	return [x, dir, pause, hold, target, true]


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var wall: Color = FACADES[style % FACADES.size()]
	var roof: Color = ROOFS[style % ROOFS.size()]
	var trim := wall.lightened(0.35)
	# Roof
	var rp := PackedVector2Array([p(x0 - 0.4, WALL_TOP), p((x0 + x1) / 2.0, ROOF_TOP), p(x1 + 0.4, WALL_TOP)])
	draw_colored_polygon(rp, roof)
	draw_polyline(PackedVector2Array([rp[0], rp[1], rp[2], rp[0]]), OUT, 2.5, true)
	draw_rect(prect(x1 - 1.8, WALL_TOP + 0.3, x1 - 1.3, ROOF_TOP), roof.darkened(0.2))   # chimney
	# Window interiors (behind the wall), with the people inside
	var upper := [Vector2(x0 + 1.3, x0 + 2.7), Vector2(x1 - 2.4, x1 - 1.0)]
	if family:
		upper = [girl_win, dad_win]
	var lit := [girl_light and player_near, dad_awake and player_near] if family else [style == 0, false]
	for i in upper.size():
		var w: Vector2 = upper[i]
		draw_rect(prect(w.x, WIN_H0, w.y, WIN_H1), Color(1.0, 0.86, 0.60) if lit[i] else Color(0.10, 0.11, 0.22))
	if family:
		if girl_light and player_near:
			_draw_person(girl_x, girl_dir, girl_phase, true)
		if dad_awake and player_near:
			_draw_person(dad_x, dad_dir, dad_phase, false)
	# Wall (with holes for the two upstairs windows)
	draw_rect(prect(x0, 0.0, x1, WIN_H0), wall)
	draw_rect(prect(x0, WIN_H1, x1, WALL_TOP), wall)
	draw_rect(prect(x0, WIN_H0, upper[0].x, WIN_H1), wall)
	draw_rect(prect(upper[0].y, WIN_H0, upper[1].x, WIN_H1), wall)
	draw_rect(prect(upper[1].y, WIN_H0, x1, WIN_H1), wall)
	draw_rect(prect(x0, FLOOR_H - 0.1, x1, FLOOR_H + 0.05), trim)          # floor band
	draw_rect(prect(x0, WALL_TOP - 0.2, x1, WALL_TOP), trim)              # cornice
	# Upstairs window frames, shutters
	for w in upper:
		draw_rect(prect(w.x, WIN_H0, w.y, WIN_H1), OUT, false, 3.0)
		var mx: float = (w.x + w.y) / 2.0
		draw_line(p(mx, WIN_H0), p(mx, WIN_H1), Color(0.95, 0.95, 0.9, 0.7), 2.0)
		draw_rect(prect(w.x - 0.35, WIN_H0, w.x - 0.05, WIN_H1), Color(0.25, 0.42, 0.35))
		draw_rect(prect(w.y + 0.05, WIN_H0, w.y + 0.35, WIN_H1), Color(0.25, 0.42, 0.35))
	# Ground floor: door and two windows (glass only)
	var door_x := (x0 + x1) / 2.0 + 0.4
	draw_rect(prect(door_x - 0.5, 0.0, door_x + 0.5, 2.2), Color(0.35, 0.22, 0.16))
	draw_rect(prect(door_x - 0.5, 0.0, door_x + 0.5, 2.2), OUT, false, 2.0)
	draw_circle(p(door_x + 0.3, 1.05), 3.0, Color(0.9, 0.75, 0.3))
	for gx in [x0 + 0.25 if family else x0 + 1.0, x1 - 2.2]:
		draw_rect(prect(gx, 0.9, gx + 1.2, 2.0), Color(0.12, 0.14, 0.28))
		draw_rect(prect(gx, 0.9, gx + 1.2, 2.0), OUT, false, 2.0)
	draw_rect(prect(x0, 0.0, x1, WALL_TOP), OUT, false, 2.5)
	if family:
		_draw_trellis()


func _draw_trellis() -> void:
	var wood := Color(0.55, 0.40, 0.25)
	var leaf := Color(0.25, 0.55, 0.30)
	var r := prect(trellis.x, 0.0, trellis.y, T.LEDGE_H)
	draw_rect(r, Color(0.0, 0.0, 0.0, 0.0))
	# diagonal lattice
	var step := 0.35
	var h := 0.0
	while h < T.LEDGE_H:
		draw_line(p(trellis.x, h), p(trellis.y, minf(h + 0.8, T.LEDGE_H)), wood, 3.0)
		draw_line(p(trellis.y, h), p(trellis.x, minf(h + 0.8, T.LEDGE_H)), wood, 3.0)
		h += step
	draw_line(p(trellis.x, 0), p(trellis.x, T.LEDGE_H), wood.darkened(0.2), 4.0)
	draw_line(p(trellis.y, 0), p(trellis.y, T.LEDGE_H), wood.darkened(0.2), 4.0)
	# climbing vine leaves
	var lr := RandomNumberGenerator.new()
	lr.seed = 5
	for i in 40:
		var lx := lr.randf_range(trellis.x, trellis.y)
		var lh := lr.randf_range(0.2, T.LEDGE_H)
		draw_circle(p(lx, lh), lr.randf_range(3.0, 6.0), leaf.lightened(lr.randf_range(-0.1, 0.15)))
	# the ledge (window sill) you can stand on
	draw_rect(prect(ledge.x, T.LEDGE_H - 0.12, ledge.y, T.LEDGE_H), Color(0.85, 0.82, 0.75))
	draw_rect(prect(ledge.x, T.LEDGE_H - 0.12, ledge.y, T.LEDGE_H), OUT, false, 2.0)


func _draw_person(x: float, dir: float, phase: float, is_girl: bool) -> void:
	var s := 1.55 * M / 140.0 if is_girl else 1.8 * M / 140.0
	var base := p(x, FLOOR_H)
	var ink := Color(0.08, 0.07, 0.10)
	var w := 4.5 * s
	var a := sin(phase) * 0.3
	var hip := base + Vector2(0, -60) * s
	var sh := base + Vector2(0, -98) * s
	var head := base + Vector2(0, -121) * s
	for k in [1.0, -1.0]:
		var knee := hip + Vector2(sin(a * k) * 31.0, 31.0) * s
		draw_polyline(PackedVector2Array([hip, knee, knee + Vector2(sin(a * k) * 10.0, 31.0) * s]), ink, w, true)
	if is_girl:
		var dress := PackedVector2Array([sh + Vector2(-8, 2) * s, sh + Vector2(8, 2) * s, hip + Vector2(20, 22) * s, hip + Vector2(-20, 22) * s])
		draw_colored_polygon(dress, Color(0.95, 0.45, 0.65))
	else:
		draw_rect(Rect2(sh + Vector2(-10, -2) * s, Vector2(20, 42) * s), Color(0.45, 0.35, 0.25))   # cardigan
	draw_line(sh, hip, ink, w, true)
	for k in [1.0, -1.0]:
		var el := sh + Vector2(10.0 * k, 18.0) * s
		draw_polyline(PackedVector2Array([sh, el, el + Vector2(4.0 * k, 18.0) * s]), ink, w, true)
	if is_girl:
		# long hair with a ponytail behind
		draw_circle(head + Vector2(-14.0 * dir, 4) * s, 9.0 * s, Color(0.45, 0.25, 0.12))
		draw_rect(Rect2(head + Vector2(-17.0 * dir - 4, 4) * s, Vector2(8, 22) * s), Color(0.45, 0.25, 0.12))
	draw_circle(head, 15.0 * s, Color(1, 1, 1))
	draw_arc(head, 15.0 * s, 0, TAU, 28, ink, w, true)
	draw_circle(head + Vector2(6.0 * dir, -1) * s, 2.2 * s, ink)
	if is_girl:
		draw_arc(head, 15.0 * s, PI + 0.3, TAU - 0.3, 14, Color(0.45, 0.25, 0.12), 7.0 * s, true)
		draw_arc(head + Vector2(6.0 * dir, 6) * s, 4.0 * s, 0.3, PI - 0.3, 8, ink, 1.6, true)
	else:
		# dad: glasses and a moustache, thinning hair; red-faced with angry brows when cross
		if dad_anger > 0.3:
			draw_circle(head, 13.0 * s, Color(1.0, 0.35, 0.30, clampf(dad_anger, 0.3, 0.8)))
			draw_line(head + Vector2(2.0 * dir, -8) * s, head + Vector2(12.0 * dir, -5) * s, ink, 2.5 * s)
		draw_arc(head + Vector2(7.0 * dir, -1) * s, 4.5 * s, 0, TAU, 12, ink, 1.6, true)
		draw_line(head + Vector2(2.0 * dir, 6) * s, head + Vector2(12.0 * dir, 6) * s, Color(0.3, 0.2, 0.15), 3.0 * s)
		draw_arc(head, 15.0 * s, PI + 1.0, TAU - 1.0, 8, Color(0.4, 0.38, 0.36), 4.0 * s, true)
