extends StaticBody2D
## A wooden crate. You can walk through it, but you land on its top (one-way platform).

var size := Vector2(80, 80)


func _ready() -> void:
	add_to_group("boxes")
	collision_layer = 2
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.one_way_collision = true
	shape.one_way_collision_margin = 4.0
	add_child(shape)
	z_index = 0
	# Shadows are drawn flat on the pavement by main.gd (horizontal, not up the wall).


func top_y() -> float:
	return position.y - size.y / 2.0


func _draw() -> void:
	var r := Rect2(-size / 2.0, size)
	var wood := Color(0.50, 0.38, 0.30)
	var dark := Color(0.24, 0.17, 0.15)
	var light := Color(0.60, 0.48, 0.36)
	draw_rect(r, wood)
	var inset := minf(8.0, size.x * 0.12)
	var inner := r.grow(-inset)
	# Diagonal brace
	draw_line(inner.position + Vector2(3, 3), inner.end - Vector2(3, 3), dark, 6.0, true)
	draw_line(inner.position + Vector2(3, 3), inner.end - Vector2(3, 3), light, 2.0, true)
	draw_rect(inner, dark, false, 2.0)
	# Frame planks
	draw_rect(Rect2(r.position, Vector2(r.size.x, inset)), light.darkened(0.08))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - inset), Vector2(r.size.x, inset)), wood.darkened(0.12))
	draw_rect(r, dark, false, 3.0)
