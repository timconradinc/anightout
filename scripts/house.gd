extends Node2D
## Two-storey house with no front wall, so you can see inside. A staircase runs from the
## top floor down to the ground floor; the door on the right leads out to the street.
## All measurements are metres (x along the level, h above the street) from tuning.gd.

const T := preload("res://scripts/tuning.gd")
const M := T.PX_PER_M
const OUT := Color(0.20, 0.14, 0.14)

var stairs: StaticBody2D
var player: Node = null        # set by main; its awake_amount lights the bedroom
const Lights := preload("res://scripts/lights.gd")
var kitchen_lamp: PointLight2D
var bedroom_lamp: PointLight2D
var glow: Node2D                # lamp halos (added on top)
var tv_on := false              # set by main while grandma watches
var door_open := 0.0            # 0 shut .. 1 wide open; opens as the player comes near
var tv_screen: Node2D
var tv_light: PointLight2D
var tv_t := 0.0
var _last_awake := -1.0


## Is this (feet) position upstairs in the bedroom, close enough to go to bed?
func is_in_bedroom(pos: Vector2) -> bool:
	var h := (T.GROUND_Y - pos.y) / M
	return absf(h - T.HOUSE_FLOOR_H) < 0.1 and pos.x / M < T.BED_X_MAX     # right where the bed is


func bedside_position() -> Vector2:
	return to_global(p(T.START_X_M, T.HOUSE_FLOOR_H))


func bed_head_global() -> Vector2:
	return to_global(p(0.82, T.HOUSE_FLOOR_H + 0.78))


func blanket_rect_global() -> Rect2:
	var r := prect(1.12, T.HOUSE_FLOOR_H + 0.42, 2.0, T.HOUSE_FLOOR_H + 0.74)
	r.position = to_global(r.position)
	return r


## Upstairs light brightness compared with the old fully-lit bedroom (0 = off, 0.5 = on).
func bedroom_light() -> float:
	var awake: float = player.awake_amount if player else 1.0
	return 0.5 * awake


func kitchen_lit() -> bool:
	return true


## Is a (feet) position inside a lit part of the house?
func is_lit_at(pos: Vector2) -> bool:
	var x := pos.x / M
	var h := (T.GROUND_Y - pos.y) / M
	if x < T.HOUSE_X0 - T.HOUSE_WALL or x > T.HOUSE_X1 + T.HOUSE_WALL or h > T.HOUSE_CEIL_H:
		return false
	if x > T.STAIR_TOP_X:
		return false                     # the stairs and the hall by the door are always dark
	if h < T.HOUSE_FLOOR_H - 0.1:
		return true                      # kitchen / ground floor: always lit
	return bedroom_light() > 0.25        # upstairs: lit while the light is on


func _draw_tv_screen() -> void:
	var r := prect(T.TV_X - 0.38, 0.57, T.TV_X + 0.38, 1.05)
	if not tv_on:
		tv_screen.draw_rect(r, Color(0.05, 0.06, 0.08))
		tv_screen.draw_line(r.position + Vector2(6, 6), r.position + Vector2(20, 6), Color(0.3, 0.3, 0.35), 2.0)
		return
	# on: a glowing blue screen that flickers a little
	var t := tv_t
	var flick := 0.85 + 0.15 * sin(t * 13.0) * sin(t * 4.1)
	tv_screen.draw_rect(r, Color(0.15 * flick, 0.40 * flick, 1.0 * flick))
	for i in 6:
		var y := r.position.y + r.size.y * (i + 0.5) / 6.0
		tv_screen.draw_line(Vector2(r.position.x + 2, y), Vector2(r.end.x - 2, y), Color(0.35, 0.60, 1.0, 0.35), 1.0)
	tv_screen.draw_rect(r.grow(-3), Color(0.55, 0.75, 1.0, 0.25), false, 2.0)


func _process(delta: float) -> void:
	tv_t += delta
	# The front door swings open when someone is at it and shuts again behind them
	var want := 0.0
	if player:
		var px: float = player.position.x / M
		var ph: float = (T.GROUND_Y - player.position.y) / M
		if ph < T.HOUSE_DOOR_H and absf(px - (T.HOUSE_X1 + T.HOUSE_WALL / 2.0)) < T.DOOR_OPEN_NEAR_M:
			want = 1.0
	var before := door_open
	door_open = move_toward(door_open, want, T.DOOR_SWING_SPEED * delta)
	if door_open != before:
		queue_redraw()
	tv_light.visible = tv_on
	if tv_on:
		tv_light.energy = 0.55 + 0.25 * sin(tv_t * 11.0) * sin(tv_t * 3.7)
	tv_screen.queue_redraw()
	var awake: float = player.awake_amount if player else 1.0
	if absf(awake - _last_awake) > 0.001:
		_last_awake = awake
		bedroom_lamp.energy = T.BEDROOM_LIGHT_ENERGY * awake
		bedroom_lamp.visible = awake > 0.001
		glow.queue_redraw()


func _draw_glow() -> void:
	var fh := T.HOUSE_FLOOR_H
	# Kitchen: hanging lamp, always on
	_light(p(3.65, 1.85), 210.0, Color(1.0, 0.78, 0.40), 0.55)
	_light(p(3.65, 1.85), 40.0, Color(1.0, 0.95, 0.75), 0.6)
	# Bedroom: ceiling lamp and bedside lamp, on while awake
	var awake: float = player.awake_amount if player else 1.0
	if awake > 0.001:
		_light(p(3.15, fh + 1.0), 90.0, Color(1.0, 0.82, 0.45), 0.28 * awake)
		_light(p(2.2, T.HOUSE_CEIL_H - 0.45), 60.0, Color(1.0, 0.85, 0.55), 0.3 * awake)


func _light(c: Vector2, radius: float, col: Color, strength: float) -> void:
	var rings := 28
	for i in rings:
		var r := radius * float(rings - i) / rings
		glow.draw_circle(c, r, Color(col.r, col.g, col.b, strength * 0.032))


func p(x: float, h: float) -> Vector2:
	return Vector2(x * M, T.GROUND_Y - h * M)


func prect(x0: float, h0: float, x1: float, h1: float) -> Rect2:
	return Rect2(p(x0, h1), Vector2((x1 - x0) * M, (h1 - h0) * M))


func _ready() -> void:
	z_index = 1
	var x0 := T.HOUSE_X0
	var x1 := T.HOUSE_X1
	var w := T.HOUSE_WALL
	# Solid parts
	# Top floor. Its end is bevelled to match the stairs, so walking up you step straight onto it.
	var slab := StaticBody2D.new()
	slab.collision_layer = 1
	slab.collision_mask = 0
	var run := (T.STAIR_BOTTOM_X - T.STAIR_TOP_X) / T.HOUSE_FLOOR_H * T.HOUSE_SLAB
	var slab_poly := CollisionPolygon2D.new()
	slab_poly.polygon = PackedVector2Array([
		p(x0, T.HOUSE_FLOOR_H), p(T.STAIR_TOP_X, T.HOUSE_FLOOR_H),
		p(T.STAIR_TOP_X + run, T.HOUSE_FLOOR_H - T.HOUSE_SLAB), p(x0, T.HOUSE_FLOOR_H - T.HOUSE_SLAB)])
	slab_poly.one_way_collision = true     # stand on it from above; never snags from the stairs
	slab.add_child(slab_poly)
	add_child(slab)
	_solid(prect(x0 - w, T.HOUSE_CEIL_H, x1 + w, T.HOUSE_CEIL_H + T.HOUSE_SLAB))        # ceiling
	_solid(prect(x0 - w, 0.0, x0, T.HOUSE_CEIL_H))                                      # left wall
	_solid(prect(x1, T.HOUSE_DOOR_H, x1 + w, T.HOUSE_CEIL_H))                           # right wall above door
	# Stairs: walk on them like boxes (land from above, S drops through).
	stairs = StaticBody2D.new()
	stairs.add_to_group("boxes")
	stairs.add_to_group("stairs")
	stairs.collision_layer = 2
	stairs.collision_mask = 0
	var poly := CollisionPolygon2D.new()
	poly.polygon = PackedVector2Array([
		p(T.STAIR_TOP_X - 0.05, T.HOUSE_FLOOR_H), p(T.STAIR_BOTTOM_X, 0.0),
		p(T.STAIR_BOTTOM_X, -0.3), p(T.STAIR_TOP_X - 0.05, T.HOUSE_FLOOR_H - 0.3)])
	poly.one_way_collision = true
	poly.one_way_collision_margin = 1.0
	stairs.add_child(poly)
	add_child(stairs)
	# Room lights: the kitchen is always lit; upstairs is lit (dimmer) while awake.
	var warm := Color(1.0, 0.86, 0.62)
	var kitchen_rect := prect(x0, 0.0, T.STAIR_TOP_X, T.HOUSE_FLOOR_H - T.HOUSE_SLAB)   # not the stairs
	kitchen_lamp = Lights.room_light(kitchen_rect.size, warm, T.KITCHEN_LIGHT_ENERGY)
	kitchen_lamp.position = kitchen_rect.get_center()
	add_child(kitchen_lamp)
	var bed_rect := prect(x0, T.HOUSE_FLOOR_H - T.HOUSE_SLAB, T.STAIR_TOP_X, T.HOUSE_CEIL_H)   # not the stairwell
	bedroom_lamp = Lights.room_light(bed_rect.size, warm, 0.0)
	bedroom_lamp.position = bed_rect.get_center()
	add_child(bedroom_lamp)
	# TV screen (animated while grandma watches) and its flickering blue light
	tv_screen = Node2D.new()
	tv_screen.draw.connect(_draw_tv_screen)
	add_child(tv_screen)
	tv_light = Lights.round_light(150.0, Color(0.45, 0.65, 1.0), 0.0)
	tv_light.position = p(T.TV_X - 0.3, 0.9)
	tv_light.visible = false
	add_child(tv_light)
	# Lamp halos drawn above the player
	glow = Node2D.new()
	glow.z_as_relative = false
	glow.z_index = 7
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = mat
	glow.draw.connect(_draw_glow)
	add_child(glow)


## Height (pixel y) of the stair surface at a level x, or NAN when x is not over the stairs.
func stair_surface_y(x_px: float) -> float:
	var a := T.STAIR_TOP_X * M
	var b := T.STAIR_BOTTOM_X * M
	if x_px < a or x_px > b:
		return NAN
	return lerpf(T.GROUND_Y - T.HOUSE_FLOOR_H * M, T.GROUND_Y, (x_px - a) / (b - a))


## Walking this way goes up the stairs.
func stair_uphill_dir() -> float:
	return -1.0 if T.STAIR_TOP_X < T.STAIR_BOTTOM_X else 1.0


func _solid(r: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	cs.shape = shape
	cs.position = r.get_center()
	body.add_child(cs)
	add_child(body)


func _box(r: Rect2, fill: Color, line := 2.0) -> void:
	draw_rect(r, fill)
	draw_rect(r, OUT, false, line)


func _draw() -> void:
	var x0 := T.HOUSE_X0
	var x1 := T.HOUSE_X1
	var w := T.HOUSE_WALL
	var fh := T.HOUSE_FLOOR_H
	var sl := T.HOUSE_SLAB
	var ch := T.HOUSE_CEIL_H

	# --- Roof (cut through, so we see the attic) and chimney
	var eave := ch + sl
	draw_rect(prect(6.3, eave, 6.9, 7.1), Color(0.40, 0.22, 0.24))
	draw_rect(prect(6.3, eave, 6.9, 7.1), OUT, false, 2.0)
	draw_rect(prect(6.2, 7.0, 7.0, 7.15), Color(0.32, 0.18, 0.20))
	var roof := PackedVector2Array([p(x0 - w - 0.5, eave), p((x0 + x1) / 2.0, T.HOUSE_ROOF_TOP), p(x1 + w + 0.5, eave)])
	draw_colored_polygon(roof, Color(0.46, 0.22, 0.24))
	var attic := PackedVector2Array([p(x0 + 0.3, eave), p((x0 + x1) / 2.0, T.HOUSE_ROOF_TOP - 0.35), p(x1 - 0.3, eave)])
	draw_colored_polygon(attic, Color(0.28, 0.22, 0.24))
	for i in range(1, 4):
		var hh := eave + (T.HOUSE_ROOF_TOP - 0.35 - eave) * i / 4.0
		var half := (x1 - x0 - 0.6) / 2.0 * (1.0 - float(i) / 4.0)
		var c := (x0 + x1) / 2.0
		draw_line(p(c - half, hh), p(c + half, hh), Color(0.22, 0.17, 0.20), 2.0)
	draw_polyline(PackedVector2Array([roof[0], roof[1], roof[2], roof[0]]), OUT, 3.0, true)

	# --- Back walls
	_box(prect(x0, fh, x1, ch), Color(0.78, 0.86, 0.93), 0.0)            # upstairs: pale blue
	for i in range(int((x1 - x0) / 0.4)):
		var sx := x0 + 0.2 + i * 0.4
		draw_line(p(sx, fh), p(sx, ch), Color(0.72, 0.80, 0.89), 6.0)
	_box(prect(x0, 0.0, x1, fh), Color(0.98, 0.90, 0.72), 0.0)          # downstairs: warm cream
	draw_rect(prect(x0, 0.0, x1, 0.9), Color(0.90, 0.78, 0.58))           # wainscot

	# --- Upstairs: window, bed, bedside table and lamp, pictures
	_window(2.5, 3.5, 3.7, 4.7)
	_window(5.6, 6.8, 3.7, 4.7)
	_box(prect(0.45, fh, 2.0, fh + 0.45), Color(0.55, 0.35, 0.22))       # bed frame
	_box(prect(0.45, fh, 0.6, fh + 1.1), Color(0.50, 0.31, 0.19))        # headboard
	_box(prect(0.6, fh + 0.45, 2.0, fh + 0.62), Color(0.97, 0.97, 0.95))   # mattress
	_box(prect(1.05, fh + 0.42, 2.0, fh + 0.66), Color(0.86, 0.28, 0.30))  # blanket
	_box(prect(0.62, fh + 0.6, 1.05, fh + 0.74), Color(0.97, 0.97, 0.95))   # flat pillow (no circle)
	_box(prect(2.9, fh, 3.4, fh + 0.55), Color(0.62, 0.42, 0.26))        # bedside table
	draw_line(p(3.15, fh + 0.55), p(3.15, fh + 0.9), OUT, 3.0)
	draw_colored_polygon(PackedVector2Array([p(2.98, fh + 0.9), p(3.32, fh + 0.9), p(3.24, fh + 1.15), p(3.06, fh + 1.15)]), Color(1.0, 0.85, 0.40))
	_box(prect(0.9, fh + 1.4, 1.6, fh + 1.95), Color(0.98, 0.95, 0.85))   # picture
	draw_colored_polygon(PackedVector2Array([p(0.98, fh + 1.48), p(1.25, fh + 1.85), p(1.52, fh + 1.48)]), Color(0.45, 0.70, 0.45))

	# --- Downstairs: kitchen, table and chairs, window, plant
	_window(1.0, 2.2, 1.1, 2.0)
	_box(prect(0.35, 0.0, 2.6, 0.9), Color(0.40, 0.62, 0.70))            # counter cupboards
	_box(prect(0.35, 0.9, 2.6, 0.98), Color(0.92, 0.92, 0.90))           # worktop
	for cx in [0.9, 1.6, 2.3]:
		draw_rect(prect(cx - 0.02, 0.35, cx + 0.02, 0.6), OUT)
	_box(prect(0.35, 2.05, 2.6, 2.35), Color(0.40, 0.62, 0.70))          # upper cupboard
	draw_circle(p(2.25, 1.03), 0.08 * M, Color(0.85, 0.30, 0.25))           # pot on the stove
	# Hanging kitchen lamp over the table (lit)
	draw_line(p(3.65, T.HOUSE_FLOOR_H - T.HOUSE_SLAB), p(3.65, 2.05), OUT, 2.0)
	draw_colored_polygon(PackedVector2Array([p(3.45, 1.9), p(3.85, 1.9), p(3.72, 2.08), p(3.58, 2.08)]), Color(0.95, 0.55, 0.25))
	draw_circle(p(3.65, 1.88), 0.06 * M, Color(1.0, 0.96, 0.75))
	# Bedroom ceiling lamp
	draw_line(p(2.2, T.HOUSE_CEIL_H), p(2.2, T.HOUSE_CEIL_H - 0.3), OUT, 2.0)
	draw_colored_polygon(PackedVector2Array([p(2.0, T.HOUSE_CEIL_H - 0.45), p(2.4, T.HOUSE_CEIL_H - 0.45), p(2.28, T.HOUSE_CEIL_H - 0.28), p(2.12, T.HOUSE_CEIL_H - 0.28)]), Color(0.95, 0.88, 0.70))
	# Grandma's armchair, facing the TV
	var ax := T.ARMCHAIR_X
	_box(prect(ax - 0.42, 0.0, ax + 0.32, 0.45), Color(0.62, 0.22, 0.25))   # seat
	_box(prect(ax - 0.5, 0.0, ax - 0.3, 1.15), Color(0.55, 0.18, 0.22))     # back
	_box(prect(ax - 0.42, 0.45, ax + 0.36, 0.62), Color(0.68, 0.26, 0.28))   # arm
	draw_rect(prect(ax - 0.45, -0.02, ax - 0.38, 0.06), OUT)
	draw_rect(prect(ax + 0.25, -0.02, ax + 0.32, 0.06), OUT)
	_box(prect(7.75, 0.0, 8.15, 0.4), Color(0.78, 0.42, 0.28))           # plant pot
	for a in [-0.6, 0.0, 0.6]:
		var tip := p(7.95 + a * 0.4, 1.1 - absf(a) * 0.3)
		draw_line(p(7.95, 0.4), tip, Color(0.25, 0.55, 0.28), 6.0, true)
		draw_circle(tip, 0.1 * M, Color(0.30, 0.62, 0.32))

	# --- Floors
	_box(prect(x0, -0.12, x1, 0.0), Color(0.66, 0.46, 0.28))             # ground floor boards
	_box(prect(x0, fh - sl, T.STAIR_TOP_X, fh), Color(0.66, 0.46, 0.28)) # top floor slab
	draw_rect(prect(x0, fh - 0.06, T.STAIR_TOP_X, fh), Color(0.78, 0.58, 0.38))

	# --- Staircase: wood panel underneath, steps, handrail
	var run := (T.STAIR_BOTTOM_X - T.STAIR_TOP_X) / T.STAIR_STEPS
	var rise := fh / T.STAIR_STEPS
	var under := PackedVector2Array([p(T.STAIR_TOP_X, fh - sl), p(T.STAIR_BOTTOM_X, 0.0), p(T.STAIR_TOP_X, 0.0)])
	draw_colored_polygon(under, Color(0.78, 0.60, 0.40))
	# TV on a low stand under the high end of the stairs
	var tvx := T.TV_X
	_box(prect(tvx - 0.45, 0.0, tvx + 0.45, 0.5), Color(0.45, 0.30, 0.20))
	_box(prect(tvx - 0.45, 0.5, tvx + 0.45, 1.12), Color(0.15, 0.15, 0.18))
	draw_line(p(tvx - 0.1, 1.12), p(tvx - 0.25, 1.32), OUT, 2.0)
	draw_line(p(tvx + 0.1, 1.12), p(tvx + 0.25, 1.32), OUT, 2.0)
	for i in T.STAIR_STEPS:
		var sx := T.STAIR_TOP_X + i * run
		var top := fh - (i + 0.5) * rise
		_box(prect(sx, maxf(top - rise * 1.5, 0.0), sx + run + 0.02, top), Color(0.62, 0.42, 0.25), 1.5)
		draw_rect(prect(sx, top - 0.05, sx + run + 0.04, top), Color(0.80, 0.60, 0.38))
	draw_line(p(T.STAIR_TOP_X, fh - sl), p(T.STAIR_BOTTOM_X, 0.0), OUT, 2.0, true)
	var rail_a := p(T.STAIR_TOP_X, fh + 0.95)
	var rail_b := p(T.STAIR_BOTTOM_X, 0.95)
	for i in range(0, T.STAIR_STEPS + 1, 2):
		var t := float(i) / T.STAIR_STEPS
		var base := p(T.STAIR_TOP_X + t * (T.STAIR_BOTTOM_X - T.STAIR_TOP_X), fh * (1.0 - t))
		draw_line(base, rail_a.lerp(rail_b, t), Color(0.45, 0.28, 0.16), 3.0)
	draw_line(rail_a, rail_b, Color(0.45, 0.28, 0.16), 7.0, true)
	draw_line(p(T.STAIR_BOTTOM_X, 0.0), p(T.STAIR_BOTTOM_X, 1.05), Color(0.45, 0.28, 0.16), 8.0)

	# --- Ceiling and side walls (cut edges in plaster yellow, like a doll's house)
	var wall_col := Color(0.62, 0.55, 0.45)
	_box(prect(x0 - w, ch, x1 + w, ch + sl), wall_col)
	_box(prect(x0 - w, 0.0, x0, ch), wall_col)
	_box(prect(x1, T.HOUSE_DOOR_H, x1 + w, ch), wall_col)
	_box(prect(x1 - 0.05, T.HOUSE_DOOR_H - 0.1, x1 + w + 0.05, T.HOUSE_DOOR_H), Color(0.55, 0.32, 0.18))   # lintel
	# Open front door swung out onto the street
	# shut: it fills the doorway in the wall; open: swung out onto the street
	var o := door_open
	var far_x := x1 + lerpf(w, 0.72, o)
	var door := PackedVector2Array([p(x1, 0.0), p(far_x, 0.12 * o), p(far_x, T.HOUSE_DOOR_H - 0.1 + 0.04 * o), p(x1, T.HOUSE_DOOR_H - 0.1)])
	draw_colored_polygon(door, Color(0.16, 0.30, 0.26))
	draw_polyline(PackedVector2Array([door[0], door[1], door[2], door[3], door[0]]), OUT, 2.0, true)
	draw_circle(p(x1 + lerpf(w * 0.7, 0.6, o), 1.05), 3.0, Color(0.95, 0.80, 0.30))
	# Outline of the whole cut-away
	draw_rect(prect(x0 - w, 0.0, x1 + w, ch + sl), OUT, false, 3.0)


func _window(x0: float, x1: float, h0: float, h1: float) -> void:
	_box(prect(x0 - 0.08, h0 - 0.08, x1 + 0.08, h1 + 0.08), Color(1, 1, 1))
	draw_rect(prect(x0, h0, x1, h1), Color(0.08, 0.10, 0.26))
	draw_rect(prect(x0, h0, x0 + (x1 - x0) * 0.35, h1), Color(0.12, 0.14, 0.32))
	var mx := (x0 + x1) / 2.0
	var mh := (h0 + h1) / 2.0
	for st in [[0.2, 0.75], [0.7, 0.3], [0.85, 0.85], [0.4, 0.2]]:
		draw_circle(p(x0 + (x1 - x0) * st[0], h0 + (h1 - h0) * st[1]), 1.6, Color(1, 1, 0.9))
	draw_circle(p(x0 + (x1 - x0) * 0.72, h0 + (h1 - h0) * 0.72), 6.0, Color(0.98, 0.96, 0.82))
	draw_line(p(mx, h0), p(mx, h1), Color(1, 1, 1), 4.0)
	draw_line(p(x0, mh), p(x1, mh), Color(1, 1, 1), 4.0)
	# curtains
	draw_colored_polygon(PackedVector2Array([p(x0 - 0.15, h1 + 0.1), p(x0 + 0.25, h1 + 0.1), p(x0 - 0.05, h0 - 0.1), p(x0 - 0.2, h0 - 0.1)]), Color(0.90, 0.45, 0.45))
	draw_colored_polygon(PackedVector2Array([p(x1 + 0.15, h1 + 0.1), p(x1 - 0.25, h1 + 0.1), p(x1 + 0.05, h0 - 0.1), p(x1 + 0.2, h0 - 0.1)]), Color(0.90, 0.45, 0.45))
