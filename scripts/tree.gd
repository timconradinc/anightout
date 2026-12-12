extends Node2D
## A big round bush on the pavement (it used to be a tree: now just the bushy bottom part, so
## it's an obvious hiding spot). Drawn in front of everything except lamps and policemen.
## Standing behind it hides you from the police (unless you pee); it turns a little
## see-through while you're behind it so you can still see yourself.

const T := preload("res://scripts/tuning.gd")
const M := T.PX_PER_M

var player_behind := false
var seed_value := 1


func _ready() -> void:
	z_as_relative = false
	z_index = 15


func set_player_behind(on: bool) -> void:
	if on != player_behind:
		player_behind = on
		modulate.a = 0.6 if on else 1.0


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var leaf := Color(0.22, 0.50, 0.26)
	var hw := T.BUSH_HALF_W_M
	var hh := T.BUSH_H_M
	# solid base so nothing shows through at the bottom
	draw_rect(Rect2(-hw * M, -0.45 * M, 2.0 * hw * M, 0.45 * M), leaf.darkened(0.3))
	# overlapping leafy clumps, darker at the bottom, lighter on top
	for i in 16:
		var c := Vector2(rng.randf_range(-hw + 0.3, hw - 0.3) * M, rng.randf_range(-hh + 0.35, -0.35) * M)
		var shade := -0.25 + 0.4 * (-c.y / (hh * M))
		draw_circle(c, rng.randf_range(0.32, 0.45) * M, leaf.lightened(clampf(shade, -0.25, 0.2)))
	# a few small flowers so it reads clearly as a bush
	for i in 6:
		var f := Vector2(rng.randf_range(-hw + 0.25, hw - 0.25) * M, rng.randf_range(-hh + 0.3, -0.5) * M)
		draw_circle(f, 3.0, Color(0.95, 0.85, 0.95))
