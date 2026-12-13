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
	for view in [Vector2(720, 1560), Vector2(720, 1280), Vector2(1280, 720), Vector2(1560, 720)]:
		game.apply_layout(view)
		for action in ["jump", "crouch"]:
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
				push_error("Multi-touch failed for " + action)
				quit(1)
				return
		print("PASS movement with jump and crouch ", view)
	quit()
