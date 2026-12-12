# Run from app with godot --headless --script build_tools/test_replay.gd
extends SceneTree

func _initialize() -> void:
	call_deferred("_check_replays")


func _check_replays() -> void:
	change_scene_to_file("res://main.tscn")
	for outcome in ["caught", "sunrise_loss", "sunrise_win"]:
		for i in 6:
			await process_frame
		var game = current_scene
		game.splash._start()
		game.touch.set_active(true)
		game.apply_layout(Vector2(720, 1280) if outcome != "sunrise_loss" else Vector2(1280, 720))
		game.apply_settings({"WALK_SPEED_M": 5.0})
		var speed: float = game.player.walk_speed
		game.touch._toggle_run()
		game.caught = outcome == "caught"
		game.won = not game.caught
		game.stayed_out = outcome == "sunrise_win"
		await process_frame
		await process_frame
		var button = game.touch.action_btn
		var label = game.hud.caught_label if game.caught else game.hud.day_label
		if button.action != "restart" or not label.visible or not label.text.contains("Tap PLAY AGAIN"):
			push_error("Missing replay control after " + outcome)
			quit(1)
			return
		var pos: Vector2 = button.position
		game._touch(pos, true)
		Input.flush_buffered_events()
		for i in 5:
			await process_frame
		if current_scene == null or current_scene == game or not current_scene.splash.visible:
			push_error("Tap failed to restart after " + outcome)
			quit(1)
			return
		current_scene._touch(pos, false)
		Input.flush_buffered_events()
		if current_scene.touch.run_on or Input.is_action_pressed("run") or current_scene.player.walk_speed != speed:
			push_error("Run or settings incorrect after " + outcome)
			quit(1)
			return
		print("PASS replay after ", outcome)
	quit()
