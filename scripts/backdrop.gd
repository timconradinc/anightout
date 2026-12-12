extends Node2D
## Background layers that scroll slower than the level for depth: clouds, a far city
## skyline (towers, domes, a cathedral) and a near row of colourful cartoon European houses.

@export var kind := "near_city"   # "near_city", "far_city" or "clouds"
@export var factor := 0.4          # 0 = moves with the level, 1 = fixed to the screen

const GROUND := 620.0
const OUT := Color(0.22, 0.18, 0.24)
const FACADES := [
	Color(0.98, 0.82, 0.55), Color(0.95, 0.66, 0.55), Color(0.70, 0.86, 0.78),
	Color(0.98, 0.74, 0.78), Color(0.68, 0.80, 0.94), Color(0.96, 0.92, 0.80),
	Color(0.88, 0.75, 0.92), Color(0.99, 0.88, 0.45)]
const SHUTTERS := [Color(0.25, 0.55, 0.40), Color(0.30, 0.45, 0.70), Color(0.75, 0.30, 0.28), Color(0.45, 0.35, 0.25)]

var _items: Array = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind) + 11
	var x := -250.0
	match kind:
		"near_city":
			while x < 4400.0:
				var w := rng.randf_range(150, 250)
				_items.append({
					"x": x, "w": w, "floors": rng.randi_range(3, 5),
					"color": FACADES[rng.randi() % FACADES.size()],
					"shutter": SHUTTERS[rng.randi() % SHUTTERS.size()],
					"roof": rng.randi() % 4, "cols": maxi(2, int(w / 58.0)),
					"chimney": rng.randf() < 0.6, "awning": rng.randf() < 0.35,
				})
				x += w + rng.randf_range(-4, 14)
		"far_city":
			while x < 3200.0:
				var w := rng.randf_range(80, 170)
				var special := ""
				var roll := rng.randf()
				if roll < 0.10:
					special = "cathedral"
					w = 230
				elif roll < 0.18:
					special = "dome"
					w = 170
				elif roll < 0.28:
					special = "tower"
					w = 70
				_items.append({"x": x, "w": w, "h": rng.randf_range(260, 400), "special": special,
					"tint": rng.randf_range(-0.04, 0.04)})
				x += w + rng.randf_range(-10, 20)
		_:
			while x < 6400.0:
				_items.append({"x": x, "y": rng.randf_range(70, 220), "k": rng.randf_range(0.7, 1.3)})
				x += rng.randf_range(280, 520)


func follow(camera_center_x: float) -> void:
	# its own layer (not darkened by the night) follows the camera; this shift gives the depth
	position.x = camera_center_x * factor


func _draw() -> void:
	match kind:
		"near_city":
			for b in _items:
				_house(b)
		"far_city":
			for b in _items:
				_skyline(b)
		_:
			for c in _items:
				_cloud(Vector2(c.x, c.y), c.k)


# ---------------------------------------------------------------- near houses

## Night version of a daytime colour: darker and bluer.
func _nt(c: Color) -> Color:
	return Color(c.r * 0.36 + 0.04, c.g * 0.38 + 0.05, c.b * 0.48 + 0.12)


## Some windows have their lights on at night (stable per window).
func _lit(x: float, f: int, c: int) -> bool:
	return (hash(Vector3i(int(x), f, c)) % 100) < 38


const LIT := Color(1.0, 0.84, 0.45)
const LIT_SOFT := Color(1.0, 0.92, 0.65)
const DARK_GLASS := Color(0.10, 0.12, 0.26)


func _house(b: Dictionary) -> void:
	var x: float = b.x
	var w: float = b.w
	var floor_h := 62.0
	var body_h: float = 76.0 + floor_h * (int(b.floors) - 1)
	var top := GROUND - body_h
	var col: Color = _nt(b.color)
	var ROOF_TILE := _nt(Color(0.80, 0.38, 0.26))
	var ROOF_SLATE := _nt(Color(0.42, 0.46, 0.55))
	var body := Rect2(x, top, w, body_h)
	# Roof first (behind the facade top edge)
	var roof_top := top
	match int(b.roof):
		0:  # pointed gable with tiles
			var pts := PackedVector2Array([Vector2(x - 6, top + 2), Vector2(x + w / 2.0, top - 70), Vector2(x + w + 6, top + 2)])
			draw_colored_polygon(pts, ROOF_TILE)
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), OUT, 2.0, true)
			roof_top = top - 70
		1:  # stepped gable (facade continues up in steps)
			var steps := 3
			for i in steps:
				var inset := (w / 2.0 - 18.0) * float(i + 1) / steps
				var r := Rect2(x + inset, top - 22.0 * (i + 1), w - inset * 2.0, 23.0)
				draw_rect(r, col)
				draw_rect(r, OUT, false, 2.0)
			roof_top = top - 66
		2:  # grey slate mansard with dormers
			var pts := PackedVector2Array([Vector2(x - 4, top + 2), Vector2(x + 14, top - 50), Vector2(x + w - 14, top - 50), Vector2(x + w + 4, top + 2)])
			draw_colored_polygon(pts, ROOF_SLATE)
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), OUT, 2.0, true)
			var n := maxi(1, int(b.cols) - 1)
			for i in n:
				var dx := x + w * (i + 1) / (n + 1) - 11
				draw_rect(Rect2(dx, top - 40, 22, 28), _nt(Color(0.95, 0.95, 0.92)))
				draw_rect(Rect2(dx + 4, top - 34, 14, 20), LIT if _lit(dx, 9, i) else DARK_GLASS)
				draw_rect(Rect2(dx, top - 40, 22, 28), OUT, false, 1.5)
			roof_top = top - 50
		_:  # flat with a cornice
			draw_rect(Rect2(x - 6, top - 12, w + 12, 14), col.darkened(0.15))
			draw_rect(Rect2(x - 6, top - 12, w + 12, 14), OUT, false, 2.0)
			roof_top = top - 12
	if b.chimney:
		var cx := x + w * 0.72
		draw_rect(Rect2(cx, roof_top + 18, 16, 34), _nt(Color(0.65, 0.35, 0.28)))
		draw_rect(Rect2(cx, roof_top + 18, 16, 34), OUT, false, 1.5)
	# Facade
	draw_rect(body, col)
	draw_rect(Rect2(x, GROUND - 76, w, 76), col.darkened(0.08))
	draw_line(Vector2(x, GROUND - 76), Vector2(x + w, GROUND - 76), OUT, 1.5)
	# Windows with shutters
	var cols: int = b.cols
	var cell := w / cols
	for f in range(1, int(b.floors)):
		var wy := GROUND - 76 - floor_h * f + 14
		for c in cols:
			var wx := x + cell * c + cell / 2.0 - 11
			var on := _lit(x, f, c)
			if on:
				draw_rect(Rect2(wx - 6, wy - 6, 34, 46), Color(1.0, 0.8, 0.4, 0.12))
			draw_rect(Rect2(wx, wy, 22, 34), LIT if on else DARK_GLASS)
			draw_rect(Rect2(wx, wy, 8, 34), LIT_SOFT if on else DARK_GLASS.lightened(0.08))
			draw_rect(Rect2(wx, wy, 22, 34), OUT, false, 1.5)
			draw_rect(Rect2(wx - 9, wy, 8, 34), _nt(b.shutter))
			draw_rect(Rect2(wx + 23, wy, 8, 34), _nt(b.shutter))
			draw_rect(Rect2(wx - 3, wy + 34, 28, 4), _nt(Color(0.95, 0.95, 0.92)))
	# Ground floor: a door and a shop window
	var door_x := x + w * 0.18
	var door_col := _nt(Color(0.45, 0.28, 0.18))
	draw_rect(Rect2(door_x, GROUND - 52, 26, 52), door_col)
	draw_arc(Vector2(door_x + 13, GROUND - 52), 13, PI, TAU, 12, door_col, 13.0)
	draw_rect(Rect2(door_x, GROUND - 52, 26, 52), OUT, false, 1.5)
	var shop := Rect2(x + w * 0.45, GROUND - 56, w * 0.45, 40)
	draw_rect(shop, LIT if _lit(x, 0, 0) else DARK_GLASS)
	draw_rect(shop, OUT, false, 1.5)
	if b.awning:
		var aw := Rect2(shop.position.x - 6, shop.position.y - 16, shop.size.x + 12, 14)
		var stripes := int(aw.size.x / 12.0)
		for s in stripes:
			draw_rect(Rect2(aw.position.x + s * aw.size.x / stripes, aw.position.y, aw.size.x / stripes, aw.size.y),
				_nt(Color(0.85, 0.25, 0.25)) if s % 2 == 0 else _nt(Color(0.98, 0.97, 0.94)))
		draw_rect(aw, OUT, false, 1.5)
	draw_rect(body, OUT, false, 2.0)


# ---------------------------------------------------------------- far skyline

func _skyline(b: Dictionary) -> void:
	var base := Color(0.17, 0.19, 0.34).lightened(b.tint)
	var dark := base.darkened(0.2)
	var x: float = b.x
	var w: float = b.w
	var h: float = b.h
	match String(b.special):
		"cathedral":
			draw_rect(Rect2(x + 40, GROUND - 230, w - 80, 230), base)
			draw_colored_polygon(PackedVector2Array([Vector2(x + 40, GROUND - 230), Vector2(x + w / 2.0, GROUND - 300), Vector2(x + w - 40, GROUND - 230)]), dark)
			for tx in [x, x + w - 50]:
				draw_rect(Rect2(tx, GROUND - 380, 50, 380), base)
				draw_colored_polygon(PackedVector2Array([Vector2(tx - 4, GROUND - 380), Vector2(tx + 25, GROUND - 470), Vector2(tx + 54, GROUND - 380)]), dark)
				draw_rect(Rect2(tx + 17, GROUND - 350, 16, 30), dark)
			draw_circle(Vector2(x + w / 2.0, GROUND - 180), 26, dark)
			draw_circle(Vector2(x + w / 2.0, GROUND - 180), 16, base)
		"dome":
			draw_rect(Rect2(x, GROUND - 220, w, 220), base)
			draw_rect(Rect2(x + 30, GROUND - 270, w - 60, 50), base)
			draw_circle(Vector2(x + w / 2.0, GROUND - 270), (w - 60) / 2.0, dark)
			draw_rect(Rect2(x + w / 2.0 - 4, GROUND - 270 - (w - 60) / 2.0 - 30, 8, 30), dark)
		"tower":
			draw_rect(Rect2(x, GROUND - 420, w, 420), base)
			draw_circle(Vector2(x + w / 2.0, GROUND - 360), 22, Color(0.95, 0.95, 0.92, 0.9))
			draw_line(Vector2(x + w / 2.0, GROUND - 360), Vector2(x + w / 2.0, GROUND - 375), dark, 3.0)
			draw_line(Vector2(x + w / 2.0, GROUND - 360), Vector2(x + w / 2.0 + 10, GROUND - 360), dark, 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 6, GROUND - 420), Vector2(x + w / 2.0, GROUND - 500), Vector2(x + w + 6, GROUND - 420)]), dark)
		_:
			draw_rect(Rect2(x, GROUND - h, w, h), base)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 3, GROUND - h), Vector2(x + w / 2.0, GROUND - h - 40), Vector2(x + w + 3, GROUND - h)]), dark)
			var rows := int((h - 40) / 46.0)
			for r in rows:
				for c in int(w / 34.0):
					draw_rect(Rect2(x + 12 + c * 34, GROUND - h + 20 + r * 46, 12, 20),
						Color(0.95, 0.80, 0.45, 0.8) if _lit(x + c, r, 7) else dark)


# ---------------------------------------------------------------- clouds

func _cloud(c: Vector2, k: float) -> void:
	var col := Color(0.30, 0.32, 0.50, 0.55)
	draw_circle(c, 30 * k, col)
	draw_circle(c + Vector2(-34, 10) * k, 22 * k, col)
	draw_circle(c + Vector2(34, 8) * k, 25 * k, col)
	draw_rect(Rect2(c + Vector2(-56, 10) * k, Vector2(112, 22) * k), col)
