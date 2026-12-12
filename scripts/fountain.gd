extends Node2D
## Decorative, animated two-tier stone fountain on screen 3. Water drops fly on real
## ballistic arcs (9.81 m/s^2). It has no collision: you walk past it.

const T := preload("res://scripts/tuning.gd")
const M := T.PX_PER_M
const OUT := Color(0.25, 0.22, 0.25)
const STONE := Color(0.50, 0.50, 0.58)
const STONE_DARK := Color(0.40, 0.40, 0.50)
const WATER := Color(0.45, 0.76, 0.98, 0.95)
const WATER_LIGHT := Color(0.80, 0.94, 1.0)

var anim_time := 0.0
# Jets: [start x m, start h m, vx m/s, vy m/s, lands at h m, drops]
var jets: Array = []


func _ready() -> void:
	z_index = 1
	position = Vector2(T.FOUNTAIN_X_M * M, T.GROUND_Y)
	for side in [-1.0, 1.0]:
		jets.append([0.0, 2.85, 0.55 * side, 3.2, 2.1, 20])     # top spout into the upper bowl
		jets.append([0.85 * side, 2.05, 0.45 * side, 0.2, 0.72, 14])   # overflow off the upper bowl
		jets.append([0.28 * side, 1.25, 1.6 * side, 1.4, 0.72, 16])    # fish spouts into the basin
		jets.append([2.05 * side, 0.85, -1.0 * side, 2.6, 0.72, 16])   # rim jets arcing inwards


func _process(delta: float) -> void:
	anim_time += delta
	queue_redraw()


func p(x: float, h: float) -> Vector2:
	return Vector2(x * M, -h * M)


func _flight_time(j: Array) -> float:
	# time until the drop falls back to its landing height: h0 + vy t - g t^2 / 2 = land
	var a := 0.5 * T.GRAVITY_M
	var b := -float(j[3])
	var c := float(j[4]) - float(j[1])
	return (-b + sqrt(b * b - 4.0 * a * c)) / (2.0 * a)


func _jet_point(j: Array, t: float) -> Vector2:
	return p(j[0] + j[2] * t, j[1] + j[3] * t - 0.5 * T.GRAVITY_M * t * t)


func _draw() -> void:
	var hw := T.FOUNTAIN_HALF_W_M
	# Back half of the basin water (seen from slightly above)
	_ellipse(p(0, 0.72), hw * M - 8.0, 0.28 * M, WATER)
	for k in 3:
		var r := fmod(anim_time * 0.5 + k / 3.0, 1.0)
		_ellipse_line(p(0, 0.72), (0.5 + r * 1.4) * M, (0.06 + r * 0.16) * M, Color(1, 1, 1, 0.6 * (1.0 - r)))

	# Pedestal and upper bowl
	draw_rect(Rect2(p(-0.28, 1.95), Vector2(0.56 * M, 1.25 * M)), STONE)
	draw_rect(Rect2(p(-0.28, 1.95), Vector2(0.56 * M, 1.25 * M)), OUT, false, 2.0)
	for rh in [0.95, 1.5]:
		draw_rect(Rect2(p(-0.36, rh + 0.08), Vector2(0.72 * M, 0.08 * M)), STONE_DARK)
	# fish heads for the spouts
	for side in [-1.0, 1.0]:
		draw_circle(p(0.28 * side, 1.25), 0.1 * M, Color(0.55, 0.70, 0.62))
		draw_circle(p(0.3 * side, 1.29), 2.5, OUT)
	var bowl := PackedVector2Array([p(-0.95, 2.1), p(0.95, 2.1), p(0.35, 1.8), p(-0.35, 1.8)])
	draw_colored_polygon(bowl, STONE)
	draw_polyline(PackedVector2Array([bowl[0], bowl[1], bowl[2], bowl[3], bowl[0]]), OUT, 2.0, true)
	_ellipse(p(0, 2.1), 0.9 * M, 0.1 * M, WATER)
	_ellipse_line(p(0, 2.1), 0.95 * M, 0.12 * M, OUT)
	# Top finial and spout
	draw_rect(Rect2(p(-0.08, 2.75), Vector2(0.16 * M, 0.65 * M)), STONE_DARK)
	draw_circle(p(0, 2.78), 0.12 * M, STONE)
	draw_arc(p(0, 2.78), 0.12 * M, 0, TAU, 20, OUT, 2.0, true)

	# Water: faint stream arcs plus moving drops
	for j in jets:
		var ft := _flight_time(j)
		var pts := PackedVector2Array()
		for s in 13:
			pts.append(_jet_point(j, ft * s / 12.0))
		draw_polyline(pts, Color(WATER, 0.45), 5.0, true)
		var n: int = j[5]
		for i in n:
			var t := fmod(anim_time + ft * float(i) / n, ft)
			var d := _jet_point(j, t)
			draw_circle(d, 3.2, WATER)
			draw_circle(d + Vector2(-1, -1), 1.3, WATER_LIGHT)
		# splash where it lands
		var land := _jet_point(j, ft)
		var sp := fmod(anim_time * 2.5 + float(j[0]), 1.0)
		_ellipse_line(land, (0.05 + sp * 0.18) * M, (0.02 + sp * 0.05) * M, Color(1, 1, 1, 0.8 * (1.0 - sp)))

	# Front of the basin (covers the bottom of the water)
	var basin := PackedVector2Array([p(-hw, 0.75), p(hw, 0.75), p(hw - 0.15, 0.0), p(-hw + 0.15, 0.0)])
	draw_colored_polygon(basin, STONE)
	draw_rect(Rect2(p(-hw - 0.05, 0.8), Vector2((hw + 0.05) * 2.0 * M, 0.14 * M)), Color(0.58, 0.58, 0.66))
	for k in range(-3, 4):
		var px := k * hw / 3.5
		draw_rect(Rect2(p(px - 0.25, 0.55), Vector2(0.5 * M, 0.35 * M)), STONE_DARK, false, 2.0)
	draw_polyline(PackedVector2Array([basin[0], basin[1], basin[2], basin[3], basin[0]]), OUT, 2.5, true)
	draw_rect(Rect2(p(-hw - 0.05, 0.8), Vector2((hw + 0.05) * 2.0 * M, 0.14 * M)), OUT, false, 2.0)
	# Overflow shimmer on the rim
	var sh := fmod(anim_time * 0.7, 1.0)
	draw_line(p(-hw + sh * hw * 2.0 - 0.2, 0.84), p(-hw + sh * hw * 2.0 + 0.2, 0.84), Color(1, 1, 1, 0.7), 3.0)


func drops_in_flight() -> int:
	var n := 0
	for j in jets:
		n += int(j[5])
	return n


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _ellipse_line(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, 2.0, true)
