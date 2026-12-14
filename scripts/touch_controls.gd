extends CanvasLayer
## Direction under the left thumb, six fixed action targets around a run toggle.

const RING := ["jump", "interact", "sleep_q", "crouch", "pee", "drink"]
const LABELS := {"jump":"JUMP", "interact":"TALK", "sleep_q":"SLEEP", "crouch":"CROUCH", "pee":"PEE", "drink":"DRINK", "run":"RUN", "restart":"PLAY AGAIN"}
const NEARBY := {"talk":"interact", "sleep":"sleep_q", "wake":"sleep_q", "pee":"pee", "drink":"drink"}

var buttons: Array[TouchScreenButton] = []
var wheel := {}
var pending := {}
var run_btn: TouchScreenButton
var replay: TouchScreenButton
var context := ""
var run_on := false
var active := false
var radius := 55.0
var rotate_prompt := CanvasLayer.new()
var prompt := Label.new()


static func has_touch_screen() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("('ontouchstart' in window) || navigator.maxTouchPoints > 0", true))
	return OS.has_feature("mobile")


func _ready() -> void:
	layer = 15
	for action in ["move_left", "move_right", "jump", "sleep"]:
		var button := _make_button(action, action)
		button.passby_press = true
		buttons.append(button)
	for action in RING:
		wheel[action] = _make_button(action, action)
		if action in ["drink", "interact"]:
			wheel[action].pressed.connect(_arm.bind(action))
	run_btn = _make_button("", "run")
	run_btn.pressed.connect(_toggle_run)
	replay = _make_button("restart", "restart")
	replay.hide()
	rotate_prompt.layer = 50
	rotate_prompt.process_mode = Node.PROCESS_MODE_ALWAYS
	rotate_prompt.hide()
	add_child(rotate_prompt)
	var curtain := ColorRect.new()
	curtain.color = Color("0b1024")
	rotate_prompt.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt.add_theme_color_override("font_color", Color("ffe080"))
	prompt.text = "A Night Out\n\nTurn your phone sideways\nto play"
	set_active(has_touch_screen())


func _make_button(action: String, kind: String) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.action = action
	b.set_meta("kind", kind)
	b.pressed.connect(b.queue_redraw)
	b.released.connect(b.queue_redraw)
	b.draw.connect(_draw_button.bind(b))
	add_child(b)
	return b


func _arm(action: String) -> void:
	pending[action] = true


func wants_action(action: String) -> bool:
	return Input.is_action_just_pressed(action) or (pending.get(action, false) and wheel[action].is_pressed())


func button_for(action: String) -> TouchScreenButton:
	if wheel.has(action):
		return wheel[action]
	for b in buttons:
		if b.action == action:
			return b
	return null


func set_active(on: bool) -> void:
	active = on
	visible = active


func _input(event: InputEvent) -> void:
	if not active and event is InputEventScreenTouch and event.pressed:
		set_active(true)


func _exit_tree() -> void:
	if run_on:
		Input.action_release("run")


func _toggle_run() -> void:
	run_on = not run_on
	if run_on:
		Input.action_press("run")
	else:
		Input.action_release("run")
	run_btn.queue_redraw()


func set_context(c: String) -> void:
	if c == context:
		return
	context = c
	replay.visible = c == "restart"
	for button in buttons + wheel.values() + [run_btn]:
		button.visible = not replay.visible and not rotate_prompt.visible
		button.queue_redraw()


func layout(view: Vector2, upright: bool) -> void:
	rotate_prompt.visible = upright
	prompt.add_theme_font_size_override("font_size", int(view.x / 16))
	replay.visible = not upright and context == "restart"
	for button in buttons + wheel.values() + [run_btn]:
		button.visible = not upright and context != "restart"
	if upright:
		if run_on:
			_toggle_run()
		return
	radius = minf(view.y * 0.083, view.x * 0.05)
	if has_touch_screen() and OS.has_feature("web"):
		var height := float(JavaScriptBridge.eval("window.innerHeight", true))
		if height > 0:
			radius = maxf(radius, minf(minf(view.y * 0.098, view.x * 0.052), 24.0 * view.y / height))
	var gap := radius * 2.12
	var hub := view - Vector2(gap + radius * 1.42, gap + radius * 1.48)
	var left := Vector2(gap + radius * 1.42, view.y - radius * 1.48)
	var directions := [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.ZERO]
	for i in buttons.size():
		_place(buttons[i], left + directions[i] * gap, radius)
	for i in RING.size():
		_place(wheel[RING[i]], hub + Vector2.UP.rotated(i * TAU / RING.size()) * gap, radius)
	_place(run_btn, hub, radius)
	_place(replay, hub, radius * 1.65)


func _place(button: TouchScreenButton, pos: Vector2, size: float) -> void:
	var circle := CircleShape2D.new()
	circle.radius = size
	button.shape = circle
	button.position = pos
	button.queue_redraw()


func _draw_button(b: TouchScreenButton) -> void:
	if not b.shape:
		return
	var r: float = b.shape.radius
	var kind: String = b.get_meta("kind")
	var lit := b.is_pressed() or (b == run_btn and run_on)
	var ready: bool = kind == NEARBY.get(context, "") or b == replay
	var fill := Color("135640eb") if ready else Color("101b36d9")
	var edge := Color("77efbb") if ready else Color("adbfeb")
	if lit:
		fill = Color("275d95")
		edge = Color("ffe080")
	b.draw_circle(Vector2.ZERO, r, fill, true, -1, true)
	b.draw_arc(Vector2.ZERO, r - 2, 0, TAU, 64, edge, 4 if lit or ready else 2, true)
	if b in buttons:
		var angle: float = [PI, 0.0, -PI/2, PI/2][buttons.find(b)]
		var arrow := PackedVector2Array()
		for v in [Vector2(-0.24,-0.38), Vector2(0.2,0), Vector2(-0.24,0.38)]:
			arrow.append(v.rotated(angle) * r)
		b.draw_polyline(arrow, Color.WHITE, r * 0.14, true)
		return
	var label: String = LABELS[kind]
	if kind == "sleep_q" and context == "wake":
		label = "WAKE"
	if b == run_btn and run_on:
		label = "RUN ON"
	var font := ThemeDB.fallback_font
	var fs := int(r * 0.48)
	while fs > 10 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r * 1.81:
		fs -= 1
	b.draw_string(font, Vector2(-r, fs * 0.35), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2, fs, Color.WHITE)
