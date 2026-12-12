extends CanvasLayer
## P (or Esc) pauses and un-pauses the game. Keeps running while everything else is frozen.

var label: Label
var test_mode := false            # self-test: un-pause by itself after a moment
var test_watch: Node2D = null
var test_done := false
var test_still := false
var _t := 0.0
var _pos := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.05, 0.45)
	dim.size = Vector2(1280, 720)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	label = Label.new()
	label.position = Vector2(0, 300)
	label.size = Vector2(1280, 120)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = "PAUSED\nPress P to carry on"
	label.add_theme_font_size_override("font_size", 44)
	label.add_theme_color_override("font_color", Color(0.96, 0.95, 0.88))
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.14, 0.9))
	label.add_theme_constant_override("outline_size", 8)
	add_child(label)
	visible = false


func toggle() -> void:
	var tree := get_tree()
	tree.paused = not tree.paused
	visible = tree.paused
	if tree.paused:
		_t = 0.0
		if test_watch:
			_pos = test_watch.global_position


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("pause"):
		toggle()
	if get_tree().paused and Input.is_action_just_pressed("restart"):
		get_tree().paused = false
		get_tree().reload_current_scene()
		return
	if test_mode and get_tree().paused:
		_t += delta
		if _t > 0.3:
			test_still = test_watch == null or test_watch.global_position == _pos
			test_done = true
			toggle()
