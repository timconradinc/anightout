extends SceneTree


func _initialize() -> void:
	call_deferred("_check")


func _finger(button, index: int, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = button.position
	event.pressed = pressed
	root.push_input(event, true)


func _check() -> void:
	change_scene_to_file("res://main.tscn")
	for i in 6:
		await process_frame
	var game = current_scene
	game.splash._start()
	var pad = game.touch
	pad.set_active(true)
	for view in [Vector2(1280, 720), Vector2(1560, 720)]:
		game.apply_layout(view)
		for action in ["drink", "interact", "pee", "sleep_q", "jump", "crouch"]:
			var target = null
			for button in pad.get_children():
				if button is TouchScreenButton and button.action == action and button.position.x > view.x / 2:
					target = button
			if target == null:
				push_error("Missing right thumb " + action)
				quit(1)
				return
			var move = pad.button_for("move_right")
			_finger(move, 0, true)
			_finger(target, 1, true)
			var ok := Input.is_action_pressed(action) and Input.is_action_pressed("move_right")
			_finger(target, 1, false)
			ok = ok and not Input.is_action_pressed(action) and Input.is_action_pressed("move_right")
			_finger(move, 0, false)
			if not ok or Input.is_action_pressed("move_right"):
				print("paused=", paused, " viewport=",root.get_visible_rect(), " active=", pad.visible, " target=",target.visible, " move=",move.visible)
				push_error("Multi-touch failed for " + action)
				quit(1)
				return
		print("PASS movement with all six wheel actions ", view)
	_finger(pad.run_btn, 0, true)
	_finger(pad.run_btn, 0, false)
	game.apply_layout(Vector2(720, 1560))
	if not paused or not pad.rotate_prompt.visible or Input.is_action_pressed("run"):
		push_error("Rotation must pause and clear run")
		quit(1)
		return
	game.apply_layout(Vector2(1560, 720))
	if paused or pad.rotate_prompt.visible:
		push_error("Landscape must resume")
		quit(1)
		return
	print("PASS rotation")
	# Begin holding Drink before reaching a bottle, then walk into range.
	game._place_player(8.0)
	var before: int = game.bottles_left()
	_finger(pad.button_for("drink"), 1, true)
	for i in 4:
		await physics_frame
	_finger(pad.button_for("move_right"), 0, true)
	for i in 100:
		await physics_frame
	_finger(pad.button_for("move_right"), 0, false)
	_finger(pad.button_for("drink"), 1, false)
	if game.bottles_left() != before - 1:
		push_error("Holding DRINK while walking must collect exactly one bottle")
		quit(1)
		return
	print("PASS hold DRINK while moving")
	quit()
