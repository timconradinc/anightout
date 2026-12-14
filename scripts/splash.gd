extends CanvasLayer
## Title screen: the goal, how to play (touch and keyboard) and a big PLAY button.
## Lays itself out for portrait phones and landscape screens. Any key, a tap or PLAY starts.

signal started

const T := preload("res://scripts/tuning.gd")

var bg: ColorRect
var box: VBoxContainer
var play: Button
var texts: Array = []             # [Label, base font size]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	bg = ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.12, 0.95)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	box = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	add_child(box)
	_text(64, Color(1.0, 0.88, 0.45), "A Night Out")
	_text(26, Color(0.95, 0.95, 0.90),
		"The goal of this game is to drink, talk with the girls at their windows, and make it through the night without being detected.")
	_text(21, Color(0.80, 0.88, 1.0),
		"Grandma checks your bed - she must find you asleep in it - the police patrol the street, and the dads watch their daughters. Be asleep in your bed when the sun comes up.")
	play = Button.new()
	play.text = "PLAY"
	play.focus_mode = Control.FOCUS_NONE
	play.add_theme_font_size_override("font_size", 48)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.20, 0.60, 0.30)
	sb.set_corner_radius_all(18)
	sb.border_color = Color(0.85, 1.0, 0.85)
	sb.set_border_width_all(3)
	play.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color(0.26, 0.72, 0.36)
	play.add_theme_stylebox_override("hover", sbh)
	play.add_theme_stylebox_override("pressed", sbh)
	play.add_theme_color_override("font_color", Color(1, 1, 1))
	play.pressed.connect(_start)
	var row := CenterContainer.new()
	row.add_child(play)
	box.add_child(row)
	_text(21, Color(0.95, 0.95, 0.90),
		"Left thumb moves. Tap the wheel with your right thumb. Tap RUN to toggle, hold JUMP to climb or down to descend. Drink by a bottle, talk at a window and hold PEE behind a bush. Tap SLEEP at home and WAKE to get up.")
	_text(18, Color(0.75, 0.80, 0.92),
		"A/D walk • W jump/climb • S descend/crouch • Arrow keys work like WASD • Space jump • Shift run • C/Ctrl crouch • X drink • T talk • Hold P to pee • Q sleep/wake • R restart")
	_text(16, Color(0.70, 0.74, 0.88), "Made with Godot and Claude")
	if preload("res://scripts/touch_controls.gd").has_touch_screen():
		texts[1][0].text = "Sneak out, collect drinks and talk at windows. Avoid the police and watchful dads."
		texts[2][0].text = "Be asleep when Grandma checks and before sunrise."
		texts[3][0].text = "Move with your left thumb. Tap RUN to toggle. Hold JUMP to climb, down to descend. Hold DRINK near bottles, TALK at windows or PEE behind a bush. Tap SLEEP at home."
		texts[4][0].hide()
		for i in [1, 2, 3]:
			texts[i][1] = 32
	layout(Vector2(T.SCREEN_W, T.SCREEN_H))


func _text(size: int, col: Color, txt: String) -> void:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.08, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	box.add_child(l)
	texts.append([l, size])


## Fit the title screen to a screen of size `view` (portrait or landscape).
func layout(view: Vector2) -> void:
	var portrait := view.y > view.x
	bg.size = view
	var margin := view.x * (0.07 if portrait else 0.12)
	box.position = Vector2(margin, 0)
	box.size = Vector2(view.x - 2.0 * margin, view.y)
	var k := clampf(view.y / 1120.0, 1.1, 1.35) if portrait else 1.0
	for t in texts:
		var l: Label = t[0]
		l.custom_minimum_size = Vector2(view.x - 2.0 * margin, 0)
		l.size = Vector2(view.x - 2.0 * margin, 0)   # wrap at this width even while hidden
		l.add_theme_font_size_override("font_size", int(t[1] * k))
	play.custom_minimum_size = Vector2(minf(view.x * 0.6, 460.0), 120.0 if portrait else 96.0)
	if not texts[4][0].visible:
		play.custom_minimum_size.y = 128.0
	play.add_theme_font_size_override("font_size", 56 if portrait else 46)
	box.add_theme_constant_override("separation", 24 if portrait else 14)
	call_deferred("_fit", view)


func _process(_delta: float) -> void:
	if visible and absf(box.size.y - box.get_combined_minimum_size().y) > 1.0:
		_fit(bg.size)


## Shrink the column to its text (wrapped labels can leave it far too tall) and centre it.
func _fit(view: Vector2) -> void:
	var w := box.size.x
	box.size = Vector2(w, box.get_combined_minimum_size().y)
	box.position.y = maxf((view.y - box.size.y) / 2.0, 0.0)


func show_splash(pause := true) -> void:
	visible = true
	_fit(bg.size)
	# let the game draw its first frames (map, gauges) before freezing it behind the title
	await get_tree().process_frame
	await get_tree().process_frame
	if visible:
		get_tree().paused = pause


func _start() -> void:
	if not visible or get_viewport().get_visible_rect().size.aspect() < 1.0:
		return
	visible = false
	get_tree().paused = false
	started.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or get_viewport().get_visible_rect().size.aspect() < 1.0:
		return
	if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventJoypadButton and event.pressed):
		get_viewport().set_input_as_handled()
		_start()
