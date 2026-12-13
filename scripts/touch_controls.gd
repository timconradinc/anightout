extends CanvasLayer
## Touch / mouse controls.
##  Left thumb: a movement pad - left, right, up (jump / climb), down (crouch / climb down,
##              sleep at the bed) - plus a RUN toggle.
##  Right thumb: one big ACTION button that changes with what's around you:
##              DRINK (by a bottle), TALK (girl at her window), PEE (behind a bush, hold),
##              SLEEP (at your bed), WAKE (while asleep).
## Portrait: a control panel below the street. Landscape: small see-through pads in the
## corners, shown once a touch screen or a mouse click is used.

const T := preload("res://scripts/tuning.gd")

const CONTEXTS := {
	"drink": ["DRINK", "drink"],
	"talk": ["TALK", "interact"],
	"pee": ["PEE", "pee"],
	"sleep": ["SLEEP", "sleep_q"],
	"wake": ["WAKE", "sleep_q"],
	"restart": ["PLAY AGAIN", "restart"],
}

var buttons: Array = []           # the movement pad (TouchScreenButtons with actions)
var action_btn: TouchScreenButton
var run_btn: TouchScreenButton
var jump_btn: TouchScreenButton
var crouch_btn: TouchScreenButton
var panel: Control                # portrait control panel background
var context := ""
var run_on := false
var active := false               # shown?
var wanted := false               # a touch screen, or the player touched / clicked
var portrait := false
var pad_size := 92.0
var action_r := 78.0


func _ready() -> void:
	layer = 15
	panel = Control.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.draw.connect(_draw_panel)
	add_child(panel)
	for spec in [["move_left", "left"], ["move_right", "right"], ["jump", "up"], ["sleep", "down"]]:
		var b := _make_button(spec[0], spec[1])
		buttons.append(b)
	run_btn = _make_button("", "run")
	run_btn.pressed.connect(_toggle_run)
	jump_btn = _make_button("jump", "jump")
	crouch_btn = _make_button("crouch", "crouch")
	action_btn = _make_button("", "action")
	set_context("")
	layout(Vector2(T.SCREEN_W, T.SCREEN_H), false, T.SCREEN_H)
	set_active(has_touch_screen())


## A real touch screen? (Godot's own check also says yes when mouse clicks act as touches.)
static func has_touch_screen() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("('ontouchstart' in window) || navigator.maxTouchPoints > 0", true))
	return OS.has_feature("mobile")


func _make_button(action: String, kind: String) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.action = action
	b.passby_press = false
	b.set_meta("kind", kind)
	b.pressed.connect(b.queue_redraw)
	b.released.connect(b.queue_redraw)
	b.draw.connect(_draw_button.bind(b))
	add_child(b)
	return b


func button_for(action: String) -> TouchScreenButton:
	for b in buttons:
		if b.action == action:
			return b
	if action_btn.action == action:
		return action_btn
	if crouch_btn.action == action:
		return crouch_btn
	return null


func set_active(on: bool) -> void:
	wanted = on
	active = wanted or portrait
	visible = active


func _input(event: InputEvent) -> void:
	# the first touch or mouse click brings the controls up (in landscape)
	if not wanted and ((event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed)):
		set_active(true)


func _exit_tree() -> void:
	if run_on:
		Input.action_release("run")
		run_on = false


func _toggle_run() -> void:
	run_on = not run_on
	if run_on:
		Input.action_press("run")
	else:
		Input.action_release("run")
	run_btn.queue_redraw()


## Which action the big button does right now ("" = nothing to do here).
func set_context(c: String) -> void:
	if action_btn.is_pressed() or c == context:
		return                     # keep the current action while it's held (e.g. peeing)
	context = c
	action_btn.action = CONTEXTS[c][1] if CONTEXTS.has(c) else ""
	action_btn.queue_redraw()


## Place everything for a screen of size `view`. In portrait the street takes the top
## `game_h` pixels and the controls go in the panel below it.
func layout(view: Vector2, is_portrait: bool, game_h: float) -> void:
	portrait = is_portrait
	if portrait:
		var ph := view.y - game_h
		pad_size = minf(view.x * 0.16, ph * 0.26)
		action_r = pad_size * 0.86
		var cy := game_h + ph * 0.52
		_place_pad(Vector2(pad_size * 1.65 + 20.0, cy))
		action_btn.position = Vector2(view.x * 0.77, cy + pad_size * 0.6)
		panel.position = Vector2(0, game_h)
		panel.size = Vector2(view.x, ph)
	else:
		pad_size = minf(116.0, view.y * 0.15)
		action_r = pad_size * 0.75
		# Keep the top of the pad below the bedroom floor on wide phones.
		var origin := Vector2(pad_size * 0.5 + 28.0, view.y - pad_size * 0.5 - 32.0)
		var step := pad_size * 1.08
		buttons[0].position = origin
		buttons[1].position = origin + Vector2(step, 0)
		buttons[2].position = origin + Vector2(0, -step)
		buttons[3].position = origin + Vector2(step, -step)
		run_btn.position = origin + Vector2(2 * step, 0)
		action_btn.position = Vector2(view.x - pad_size * 1.35, view.y - action_r - 32.0)
		panel.position = Vector2.ZERO
		panel.size = Vector2.ZERO
	var row_y := action_btn.position.y - action_r - pad_size * 0.65
	jump_btn.position = Vector2(action_btn.position.x + pad_size * 0.56, row_y)
	crouch_btn.position = Vector2(action_btn.position.x - pad_size * 0.56, row_y)
	for b in buttons + [run_btn, jump_btn, crouch_btn]:
		var shape := RectangleShape2D.new()
		shape.size = Vector2(pad_size, pad_size)
		b.shape = shape
		b.queue_redraw()
	var circle := CircleShape2D.new()
	circle.radius = action_r
	action_btn.shape = circle
	action_btn.queue_redraw()
	panel.queue_redraw()
	set_active(wanted)


func _place_pad(c: Vector2) -> void:
	var d := pad_size * 1.05
	buttons[0].position = c + Vector2(-d, 0)
	buttons[1].position = c + Vector2(d, 0)
	buttons[2].position = c + Vector2(0, -d)
	buttons[3].position = c + Vector2(0, d)
	run_btn.position = c + Vector2(d, -d)


func _draw_panel() -> void:
	if panel.size.y <= 0.0:
		return
	var r := Rect2(Vector2.ZERO, panel.size)
	panel.draw_rect(r, Color(0.05, 0.06, 0.13))
	panel.draw_line(Vector2(0, 1), Vector2(r.size.x, 1), Color(1, 1, 1, 0.25), 2.0)
	var font := ThemeDB.fallback_font
	var fs := int(clampf(pad_size * 0.24, 20.0, 34.0))
	panel.draw_string(font, Vector2(20, 44), "MOVE", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.75, 0.80, 0.95))
	panel.draw_string(font, Vector2(r.size.x - 220, 44), "ACTION", HORIZONTAL_ALIGNMENT_RIGHT, 200, fs, Color(0.75, 0.80, 0.95))


func _draw_button(b: TouchScreenButton) -> void:
	var kind: String = b.get_meta("kind")
	var down := b.is_pressed()
	var font := ThemeDB.fallback_font
	var alpha := 0.95
	if kind == "action":
		var on := action_btn.action != ""
		var fill := Color(0.09, 0.45, 0.29, 0.92) if on else Color(0.06, 0.09, 0.19, 0.64)
		if down and on:
			fill = fill.lightened(0.24)
		b.draw_circle(Vector2.ZERO, action_r, fill)
		b.draw_arc(Vector2.ZERO, action_r, 0, TAU, 48, Color(1, 1, 1, alpha), 3.0, true)
		var label: String = CONTEXTS[context][0] if CONTEXTS.has(context) else "ACTION"
		var fs := int(action_r * (0.25 if context == "restart" else 0.34))
		b.draw_string(font, Vector2(-action_r, fs * 0.35), label, HORIZONTAL_ALIGNMENT_CENTER, action_r * 2.0, fs, Color(1, 1, 1, alpha))
		return
	var s := pad_size
	var r := Rect2(-Vector2(s, s) / 2.0, Vector2(s, s))
	var lit := down or (kind == "run" and run_on)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.43, 0.66, 0.94) if lit else Color(0.13, 0.17, 0.30, 0.96 if portrait else 0.70)
	style.set_corner_radius_all(int(s * 0.19))
	style.set_border_width_all(2)
	style.border_color = Color(0.72, 0.81, 1, 0.8)
	b.draw_style_box(style, r)
	var col := Color(1, 1, 1, alpha)
	var a := s * 0.2
	match kind:
		"left":
			b.draw_colored_polygon(PackedVector2Array([Vector2(-a, 0), Vector2(a * 0.7, -a), Vector2(a * 0.7, a)]), col)
		"right":
			b.draw_colored_polygon(PackedVector2Array([Vector2(a, 0), Vector2(-a * 0.7, -a), Vector2(-a * 0.7, a)]), col)
		"up":
			b.draw_colored_polygon(PackedVector2Array([Vector2(0, -a), Vector2(-a, a * 0.7), Vector2(a, a * 0.7)]), col)
		"down":
			b.draw_colored_polygon(PackedVector2Array([Vector2(0, a), Vector2(-a, -a * 0.7), Vector2(a, -a * 0.7)]), col)
		"run", "jump", "crouch":
			var fs := int(s * (0.20 if kind == "crouch" else 0.26))
			b.draw_string(font, Vector2(-s / 2.0, fs * 0.35), kind.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, s, fs, col)
