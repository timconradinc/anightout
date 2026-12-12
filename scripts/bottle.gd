extends Node2D
## A beer bottle standing on the ground. Stand next to it and press X to drink it.
## Bottles come in different sizes and are only partly full: how drunk one makes you is
## size x fullness (a full standard bottle = one "beer").

const T := preload("res://scripts/tuning.gd")
const Lights := preload("res://scripts/lights.gd")
const M := T.PX_PER_M

var drunk := false
var size := 1.0                   # x a standard bottle
var fullness := 1.0               # 0..1
var rng := RandomNumberGenerator.new()
var glow: PointLight2D


func _ready() -> void:
	z_index = 4
	rng.randomize()                   # sizes and fullness differ every game
	_randomize()
	# a faint amber glow so bottles can be found in the dark
	glow = Lights.round_light(0.4 * M, Color(1.0, 0.75, 0.35), T.BOTTLE_GLOW_ENERGY)
	glow.position = Vector2(0, -0.15 * M)
	add_child(glow)


func _randomize() -> void:
	size = rng.randf_range(T.BOTTLE_SIZE_MIN, T.BOTTLE_SIZE_MAX)
	fullness = rng.randf_range(T.BOTTLE_FULL_MIN, T.BOTTLE_FULL_MAX)
	queue_redraw()


## How much this bottle adds to the yellow (drunk) gauge.
func drink_amount() -> float:
	return size * fullness / T.BEERS_TO_FILL


func take() -> void:
	drunk = true
	visible = false


func respawn() -> void:
	drunk = false
	visible = true
	_randomize()                  # a new bottle: new size, new fullness


func _draw() -> void:
	var glass := Color(0.30, 0.17, 0.07)
	var beer := Color(0.85, 0.55, 0.15)
	var hi := Color(0.95, 0.75, 0.45)
	var w := 0.11 * M * size
	var body_h := 0.2 * M * size
	var neck_h := 0.1 * M * size
	# empty glass
	draw_rect(Rect2(-w / 2.0, -body_h, w, body_h), glass)
	draw_colored_polygon(PackedVector2Array([Vector2(-w / 2.0, -body_h), Vector2(w / 2.0, -body_h),
		Vector2(w * 0.18, -body_h - 0.03 * M * size), Vector2(-w * 0.18, -body_h - 0.03 * M * size)]), glass)
	draw_rect(Rect2(-w * 0.18, -body_h - neck_h, w * 0.36, neck_h), glass)
	# the beer inside, up to how full it is
	var level := body_h * fullness
	draw_rect(Rect2(-w / 2.0 + 1, -level, w - 2, level), beer)
	draw_line(Vector2(-w / 2.0 + 1, -level), Vector2(w / 2.0 - 1, -level), Color(1.0, 0.95, 0.75), 1.5)
	# label and cap
	draw_rect(Rect2(-w / 2.0, -body_h * 0.62, w, body_h * 0.28), Color(0.95, 0.88, 0.60, 0.85))
	draw_rect(Rect2(-w * 0.24, -body_h - neck_h - 3, w * 0.48, 3), Color(0.85, 0.75, 0.30))
	draw_line(Vector2(-w * 0.28, -body_h * 0.9), Vector2(-w * 0.28, -body_h * 0.2), hi, 1.2)
	draw_rect(Rect2(-w / 2.0, -body_h - neck_h - 3, w, body_h + neck_h + 3), Color(0.10, 0.05, 0.03), false, 1.0)
