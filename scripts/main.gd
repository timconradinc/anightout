extends Node2D
## Builds the level (ground, walls, boxes, scenery), the player, camera and HUD.
## Also handles the --screenshot <file.png> and --self-test <file.json> options.

const T := preload("res://scripts/tuning.gd")
const PlayerScript := preload("res://scripts/player.gd")
const BoxScript := preload("res://scripts/box.gd")
const BackdropScript := preload("res://scripts/backdrop.gd")
const HudScript := preload("res://scripts/hud.gd")
const HouseScript := preload("res://scripts/house.gd")
const FountainScript := preload("res://scripts/fountain.gd")
const GrandmaScript := preload("res://scripts/grandma.gd")

var grandma: Node2D
var street_glow: Node2D
const Lights := preload("res://scripts/lights.gd")
const BottleScript := preload("res://scripts/bottle.gd")
var bottles: Array = []
var fx: Node2D
var in_light := false
var stars: Array = []

var player: CharacterBody2D
var house: Node2D
var fountain: Node2D
var camera: Camera2D
var hud: CanvasLayer
var boxes: Array = []
var backdrops: Array = []
var sky: Control

var screenshot_path := ""
var self_test_path := ""
var frame := 0
var shot_done := false
var finished := false

# Self-test state
var st_state := 0
var st_time := 0.0
var st_start_x := 0.0
var st_results: Array = []
var st_jump_start_y := 0.0
var st_min_y := 0.0
var st_jump_frames := 0
var st_inside_box2 := false
var st_climbed_box2 := false
var st_wait := 0.0
var st_stage_time := 0.0
var st_lowest := 0.0
var st_release_prev: Array = []
var st_release_next: Array = []
var st_move_done := false
var st_jumps_before := 0
var st_bladder_before := 0.0
var st_lamp_lit := false
var st_trouble_mark := 0.0
var st_once := false
var st_ctx := {}
var portrait := false
var game_h := T.SCREEN_H
var zoom := 1.0
var cam_y := T.SCREEN_H / 2.0
static var settings_loaded := -1
var settings_applied := 0
var web_poll := 0.0
const SELF_TEST_SPEED := 6
var st_rate_far := 0.0

# Police, trouble and respawning beer
const PoliceScript := preload("res://scripts/police.gd")
var police: Array = []
var trouble := 0.0
var caught := false
var night_mod: CanvasModulate
var night_elapsed := 0.0          # seconds of the 3-minute night that have passed
var night_paused := false         # self-test only
var won := false                  # daylight reached
var grandma_reset_count := 0      # times grandma found you in bed and cleared your trouble
const StreetHouseScript := preload("res://scripts/street_house.gd")
var street_houses: Array = []
var family_house: Node2D
var talking := false
var talk_house: Node2D = null
var talk_time := 0.0

var dad_trouble_total := 0.0
var ground_shadows: Node2D
const TreeScript := preload("res://scripts/tree.gd")
var trees: Array = []
var loops := 0
var lamp_layer: Node2D
const SplashScript := preload("res://scripts/splash.gd")
const TouchScript := preload("res://scripts/touch_controls.gd")
var touch: CanvasLayer
var splash: CanvasLayer
var puddle_layer: Node2D
var puddles: Array = []           # puddle size (0..1) at each bush
var pee_seen_total := 0.0
var green := 0.0                  # green bar: how well you're getting on with the daughter
var green_cut_pending := 0.0      # still to drain after a police sighting
var green_cut_cooldown := 0.0
var green_cuts := 0
var love_won := false             # (no longer used: a full green bar doesn't end the game)
var stayed_out := false           # out of grandma's house when the sun rose = you win
var shadow_segments: Array = []   # [x0 px, x1 px, strength] drawn flat on the pavement
var grandma_cooldown := 0.0
var grandma_trouble_total := 0.0
var grandma_check_found_empty := false
var bottle_timer := T.BOTTLE_RESPAWN_S
var respawned := 0
var fountain_light: PointLight2D


func _enter_tree() -> void:
	_setup_input()


func _ready() -> void:
	process_priority = -10
	process_physics_priority = -10
	# Tuning values are static. Seed them once so replays keep live edits.
	if settings_loaded < 0:
		settings_loaded = load_settings_file("res://settings.json")
	screenshot_path = _arg_value("--screenshot")
	self_test_path = _arg_value("--self-test")
	if self_test_path != "":
		# Run the scripted test faster than real time: same 1/60 s physics steps, just more of
		# them per real second, so the result is identical but it finishes in under a minute.
		Engine.physics_ticks_per_second = 60 * SELF_TEST_SPEED
		Engine.time_scale = SELF_TEST_SPEED
		Engine.max_physics_steps_per_frame = SELF_TEST_SPEED * 2
	if screenshot_path != "" or self_test_path != "":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)

	_build_sky()
	# The distant city sits on its own layer so the night darkness doesn't hide its lit windows.
	var city_layer := CanvasLayer.new()
	city_layer.layer = -5
	city_layer.follow_viewport_enabled = true     # moves and zooms with the camera
	add_child(city_layer)
	for spec in [["clouds", 0.85, -8], ["far_city", 0.7, -7], ["near_city", 0.4, -6]]:
		var b := Node2D.new()
		b.set_script(BackdropScript)
		b.kind = spec[0]
		b.factor = spec[1]
		b.z_index = spec[2]
		city_layer.add_child(b)
		backdrops.append(b)

	# Night: everything in the level is dark except where a light shines.
	var night := CanvasModulate.new()
	night_mod = night
	night.color = T.AMBIENT
	add_child(night)
	for lx in T.LAMP_POSTS_M:
		var l := Lights.round_light(T.STREET_LIGHT_RADIUS_PX, Color(1.0, 0.84, 0.55), T.STREET_LIGHT_ENERGY)
		l.position = Vector2(lx * T.PX_PER_M + 26.0, T.GROUND_Y - 120.0)
		add_child(l)
	# The fountain is always lit from above.
	fountain_light = Lights.round_light(T.FOUNTAIN_LIGHT_RADIUS_M * T.PX_PER_M + 90.0, Color(0.85, 0.92, 1.0), T.FOUNTAIN_LIGHT_ENERGY)
	fountain_light.position = Vector2(T.FOUNTAIN_X_M * T.PX_PER_M, T.GROUND_Y - 150.0)
	add_child(fountain_light)

	_build_ground_and_walls()
	for spec in T.STREET_HOUSES:
		var sh := Node2D.new()
		sh.set_script(StreetHouseScript)
		sh.setup(spec)
		add_child(sh)
		street_houses.append(sh)
	for i in T.TREES_M.size():
		var tr := Node2D.new()
		tr.set_script(TreeScript)
		tr.seed_value = 11 + i * 7
		tr.position = Vector2(float(T.TREES_M[i]) * T.PX_PER_M, T.GROUND_Y)
		add_child(tr)
		trees.append(tr)
	puddles.resize(trees.size())
	puddles.fill(0.0)
	puddle_layer = Node2D.new()
	puddle_layer.z_as_relative = false
	puddle_layer.z_index = 14
	puddle_layer.draw.connect(_draw_puddles)
	add_child(puddle_layer)
	touch = CanvasLayer.new()
	touch.set_script(TouchScript)
	add_child(touch)
	get_tree().root.size_changed.connect(_on_resize)
	call_deferred("_on_resize")
	splash = CanvasLayer.new()
	splash.set_script(SplashScript)
	add_child(splash)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("document.getElementById('restart-button')?.setAttribute('hidden','')", true)
		splash.started.connect(func(): JavaScriptBridge.eval("document.getElementById('restart-button')?.removeAttribute('hidden')", true))
	if self_test_path == "" and screenshot_path == "":
		splash.call_deferred("show_splash")
	elif _arg_value("--title") != "":
		splash.call_deferred("show_splash", false)    # screenshot of the title screen (not paused)
	else:
		splash.visible = false
	lamp_layer = Node2D.new()
	lamp_layer.z_as_relative = false
	lamp_layer.z_index = 18          # street lamps in front of everything
	lamp_layer.draw.connect(_draw_lamps)
	add_child(lamp_layer)
	ground_shadows = Node2D.new()
	ground_shadows.z_index = 1
	ground_shadows.draw.connect(_draw_ground_shadows)
	add_child(ground_shadows)
	for bx in T.BOTTLES_M:
		var bt := Node2D.new()
		bt.set_script(BottleScript)
		bt.position = Vector2(bx * T.PX_PER_M, T.GROUND_Y)
		add_child(bt)
		bottles.append(bt)
	house = Node2D.new()
	house.set_script(HouseScript)
	add_child(house)
	grandma = Node2D.new()
	grandma.set_script(GrandmaScript)
	add_child(grandma)
	street_glow = Node2D.new()
	street_glow.z_index = 3
	var glow_mat := CanvasItemMaterial.new()
	glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	street_glow.material = glow_mat
	street_glow.draw.connect(_draw_street_glow)
	add_child(street_glow)
	fountain = Node2D.new()
	fountain.set_script(FountainScript)
	add_child(fountain)
	_build_boxes()

	player = CharacterBody2D.new()
	player.set_script(PlayerScript)
	player.stairs_host = house
	# Start upstairs in the house.
	player.position = Vector2(T.START_X_M * T.PX_PER_M, T.GROUND_Y - T.START_H_M * T.PX_PER_M)
	if _arg_value("--start-x") != "":   # debug: start further along the level on the street (metres)
		var start_m := clampf(_arg_value("--start-x").to_float(), 0.5, T.LEVEL_W / T.PX_PER_M - 0.5)
		player.position = Vector2(start_m * T.PX_PER_M, T.GROUND_Y)
		player.sleeping = false
		player.in_bed = false
		player.awake_amount = 1.0
	add_child(player)
	house.player = player
	family_house = street_houses[1]       # the self-test uses the middle house
	var rects: Array = []
	for hs in street_houses:
		if hs.family:
			rects.append(hs.climb_rect_px())
	player.climb_rects = rects
	# A random number of policemen (2-5), each pacing his own share of the street
	var cops := randi_range(T.POLICE_MIN, T.POLICE_MAX)
	var street_a: float = T.POLICE_STREET_M[0]
	var part: float = (float(T.POLICE_STREET_M[1]) - street_a) / cops
	for i in cops:
		var cop := Node2D.new()
		cop.set_script(PoliceScript)
		var rng_range: Array = [street_a + part * i, street_a + part * (i + 1)]
		cop.setup(rng_range, randf_range(float(rng_range[0]), float(rng_range[1])), randi())
		add_child(cop)
		police.append(cop)

	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_right = int(T.LEVEL_W)
	camera.limit_top = -100000
	camera.limit_bottom = 100000
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = T.CAMERA_SMOOTHING
	add_child(camera)
	camera.position = Vector2(player.position.x, T.SCREEN_H / 2.0)
	camera.make_current()
	camera.reset_smoothing()

	hud = CanvasLayer.new()
	hud.set_script(HudScript)
	add_child(hud)
	# Bright overlay for the zzz's and the "X: drink" prompt (not darkened by the night)
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 5
	add_child(fx_layer)
	fx = Node2D.new()
	fx.draw.connect(_draw_fx)
	fx_layer.add_child(fx)
	queue_redraw()


# ---------------------------------------------------------------- input

func _setup_input() -> void:
	_add_action("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT])
	_add_action("jump", [KEY_W, KEY_UP, KEY_SPACE], [JOY_BUTTON_A])
	_add_action("sleep", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN])
	_add_action("drink", [KEY_X], [JOY_BUTTON_B])
	_add_action("crouch", [KEY_C, KEY_CTRL], [JOY_BUTTON_RIGHT_SHOULDER])
	_add_action("interact", [KEY_T], [JOY_BUTTON_Y])          # talk
	_add_action("pee", [KEY_P], [JOY_BUTTON_LEFT_SHOULDER])
	_add_action("sleep_q", [KEY_Q], [JOY_BUTTON_RIGHT_STICK])
	_add_action("run", [KEY_SHIFT], [JOY_BUTTON_X])
	_add_action("restart", [KEY_R], [JOY_BUTTON_START])


func _add_action(action: String, keys: Array, buttons: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for b in buttons:
		var j := InputEventJoypadButton.new()
		j.button_index = b
		InputMap.action_add_event(action, j)


# ---------------------------------------------------------------- level

func _build_sky() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -10
	add_child(layer)
	sky = Control.new()
	sky.size = Vector2(T.SCREEN_W, T.SCREEN_H)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 90:
		stars.append([Vector2(rng.randf_range(0, T.SCREEN_W), rng.randf_range(0, 430)), rng.randf_range(0.8, 2.2), rng.randf_range(0, TAU)])
	sky.draw.connect(_draw_sky)
	layer.add_child(sky)


## Out of grandma's house (on the street, a box, a ledge...)?
func is_out() -> bool:
	return player.position.x / T.PX_PER_M > T.HOUSE_X1 + T.HOUSE_WALL + 0.1


func dawn_amount() -> float:
	## 0 all night, rising to 1 at daylight over the last part of the night.
	if won and not love_won:
		return 1.0
	return clampf((night_elapsed / T.NIGHT_LENGTH_S - T.DAWN_START) / (1.0 - T.DAWN_START), 0.0, 1.0)


func _draw_sky() -> void:
	var dawn := dawn_amount()
	var top := Color(0.03, 0.04, 0.13).lerp(Color(0.35, 0.55, 0.90), dawn)
	var bottom := Color(0.16, 0.14, 0.32).lerp(Color(1.0, 0.72, 0.50), dawn)
	var vw: float = sky.size.x
	var vh: float = sky.size.y
	sky.draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(vw, 0), Vector2(vw, vh), Vector2(0, vh)]),
		PackedColorArray([top, top, bottom, bottom]))
	var sx := vw / T.SCREEN_W
	var sy := minf(vh, game_h) / T.SCREEN_H
	var t := Time.get_ticks_msec() / 1000.0
	for st in stars:
		var twinkle := 0.55 + 0.45 * sin(t * 2.0 + st[2])
		sky.draw_circle(Vector2(st[0].x * sx, st[0].y * sy), st[1], Color(1, 1, 0.92, twinkle * (1.0 - dawn)))
	# Moon with a soft halo and a few craters
	var moon := Vector2(vw * 0.62, 130)
	for i in 6:
		sky.draw_circle(moon, 46.0 + i * 14.0, Color(0.85, 0.88, 1.0, 0.035))
	sky.draw_circle(moon, 44, Color(0.98, 0.96, 0.84))
	sky.draw_circle(moon + Vector2(-14, -8), 8, Color(0.90, 0.88, 0.76))
	sky.draw_circle(moon + Vector2(12, 14), 6, Color(0.90, 0.88, 0.76))
	sky.draw_circle(moon + Vector2(16, -16), 4, Color(0.90, 0.88, 0.76))


func _draw_street_glow() -> void:
	var gy := T.GROUND_Y
	for lx in T.LAMP_POSTS_M:
		var c := Vector2(lx * T.PX_PER_M + 26, gy - 236)
		for i in 24:
			street_glow.draw_circle(c, 140.0 * (24 - i) / 24.0, Color(1.0, 0.78, 0.40, 0.014))
		street_glow.draw_colored_polygon(
			PackedVector2Array([c + Vector2(-8, 10), c + Vector2(8, 10), c + Vector2(90, 236), c + Vector2(-90, 236)]),
			Color(1.0, 0.85, 0.50, 0.06))


func _static_rect(rect: Rect2, layer_bits: int) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = layer_bits
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = rect.size
	shape.shape = r
	shape.position = rect.get_center()
	body.add_child(shape)
	add_child(body)


func _build_ground_and_walls() -> void:
	_static_rect(Rect2(-800, T.GROUND_Y, T.LEVEL_W + 1600, 400), 1)
	_static_rect(Rect2(-200, -2000, 200, 3000), 1)               # left edge
	# no wall at the far end: the street loops back to the start


func _build_boxes() -> void:
	for stack in T.STACKS:
		var cx: float = stack[0] * T.PX_PER_M
		var bottom := T.GROUND_Y
		for dims in stack[1]:
			var sz := Vector2(dims[0], dims[1]) * T.PX_PER_M
			var b := StaticBody2D.new()
			b.set_script(BoxScript)
			b.size = sz
			b.position = Vector2(cx, bottom - sz.y / 2.0)
			add_child(b)
			boxes.append(b)
			bottom -= sz.y


func _draw() -> void:
	var gy := T.GROUND_Y
	var left := -800.0
	var right := T.LEVEL_W + 800.0
	var out := Color(0.22, 0.18, 0.24)
	# Pavement slabs on top, cobblestone street below
	draw_rect(Rect2(left, gy, right - left, 400), Color(0.17, 0.17, 0.25))
	draw_rect(Rect2(left, gy, right - left, 16), Color(0.40, 0.39, 0.46))
	var sx0 := left
	while sx0 < right:
		draw_line(Vector2(sx0, gy), Vector2(sx0, gy + 16), Color(0.28, 0.27, 0.34), 2.0)
		sx0 += 48.0
	draw_rect(Rect2(left, gy + 16, right - left, 6), Color(0.30, 0.30, 0.38))
	draw_line(Vector2(left, gy), Vector2(right, gy), out, 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var row := 0
	var cy := gy + 34.0
	while cy < gy + 110.0:
		var x := left + (12.0 if row % 2 == 1 else 0.0)
		while x < right:
			var shade := rng.randf_range(-0.05, 0.05)
			var stone := Rect2(x + 2, cy - 9, 21, 16)
			draw_rect(stone, Color(0.30 + shade, 0.30 + shade, 0.38 + shade))
			draw_rect(Rect2(stone.position, Vector2(stone.size.x, 4)), Color(0.38 + shade, 0.38 + shade, 0.46 + shade))
			x += 24.0
		cy += 19.0
		row += 1
	# Screen markers: a small signpost at the start of each screen width (screen 1 is the house)
	var font := ThemeDB.fallback_font
	for i in range(1, T.SCREENS):
		var sx := i * T.SCREEN_W + 40.0
		draw_rect(Rect2(sx - 3, gy - 70, 6, 70), Color(0.42, 0.27, 0.12))
		draw_rect(Rect2(sx - 24, gy - 92, 48, 30), Color(0.70, 0.64, 0.52))
		draw_rect(Rect2(sx - 24, gy - 92, 48, 30), Color(0.42, 0.27, 0.12), false, 2.0)
		draw_string(font, Vector2(sx - 24, gy - 70), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 48, 22, Color(0.2, 0.13, 0.06))


func _draw_lamps() -> void:
	for lx in T.LAMP_POSTS_M:
		_lamp(lamp_layer, lx * T.PX_PER_M, T.GROUND_Y)


func _lamp(ci: CanvasItem, x: float, gy: float) -> void:
	var iron := Color(0.16, 0.16, 0.20)
	ci.draw_rect(Rect2(x - 9, gy - 14, 18, 14), iron)
	ci.draw_rect(Rect2(x - 3, gy - 240, 6, 230), iron)
	ci.draw_line(Vector2(x, gy - 236), Vector2(x + 26, gy - 250), iron, 4.0, true)
	var lantern := PackedVector2Array([Vector2(x + 16, gy - 250), Vector2(x + 36, gy - 250), Vector2(x + 32, gy - 222), Vector2(x + 20, gy - 222)])
	ci.draw_colored_polygon(lantern, Color(1.0, 0.90, 0.55))
	ci.draw_polyline(PackedVector2Array([lantern[0], lantern[1], lantern[2], lantern[3], lantern[0]]), iron, 3.0, true)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 13, gy - 250), Vector2(x + 26, gy - 262), Vector2(x + 39, gy - 250)]), iron)


func _draw_puddles() -> void:
	## A puddle on the pavement at each bush where someone has peed (drawn just behind the bush).
	for i in trees.size():
		var a: float = puddles[i]
		if a <= 0.01:
			continue
		var c := Vector2(trees[i].position.x, T.GROUND_Y + 7.0)
		var rx := (0.35 + 0.9 * a) * T.PX_PER_M
		var ry := 3.0 + 5.0 * a
		var pts := PackedVector2Array()
		for k in 24:
			var ang := TAU * k / 24.0
			pts.append(c + Vector2(cos(ang) * rx * (1.0 + 0.08 * sin(ang * 3.0)), sin(ang) * ry))
		puddle_layer.draw_colored_polygon(pts, Color(0.95, 0.82, 0.25, 0.55 + 0.3 * a))
		puddle_layer.draw_line(c + Vector2(-rx * 0.4, -ry * 0.3), c + Vector2(rx * 0.1, -ry * 0.3), Color(1.0, 0.97, 0.75, 0.6), 2.0)


# ---------------------------------------------------------------- loop

func _process(_delta: float) -> void:
	frame += 1
	camera.position = Vector2(player.position.x, cam_y)
	var cam_x := camera.get_screen_center_position().x
	touch.set_context(touch_context())
	if caught or won:
		hud.replay_hint = "Tap PLAY AGAIN" if touch.active else "Press R to play again"
	for b in backdrops:
		b.follow(cam_x)
	var cop_xs: Array = []
	for cop in police:
		cop_xs.append(cop.position.x)
	house.tv_on = grandma.watching_tv
	hud.update_map(player.position.x, grandma.position.x, grandma.visiting, cop_xs, grandma.watching_tv)
	_update_shadows()
	hud.set_night(night_elapsed / T.NIGHT_LENGTH_S, won and not love_won, stayed_out)
	hud.set_green(green, love_won)
	hud.update_houses(house_lights_for_map())
	night_mod.color = T.AMBIENT.lerp(Color(0.92, 0.88, 0.85), dawn_amount() * 0.85)
	for tr in trees:
		tr.set_player_behind(tree_hiding(tr))
	hud.show_sleep(player.sleeping)
	in_light = player_in_light()
	hud.set_light(in_light)
	hud.set_bladder(player.bladder, T.WOBBLE_START, player.collapsed)
	hud.set_trouble(trouble, caught)
	sky.queue_redraw()   # twinkling stars
	var web_restart := _poll_web_settings(_delta)
	fx.queue_redraw()

	if (web_restart or Input.is_action_just_pressed("restart")) and self_test_path == "":
		get_tree().reload_current_scene()
		return

	if screenshot_path != "" and frame >= 120 and not shot_done:
		shot_done = true
		_take_screenshot()


func _take_screenshot() -> void:
	await RenderingServer.frame_post_draw
	var path := _resolve(screenshot_path)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		push_warning("Screenshot: no picture available (headless?)")
	else:
		var err := img.save_png(path)
		print("Screenshot saved to %s (%s)" % [path, error_string(err)])
	get_tree().quit()


func _physics_process(delta: float) -> void:
	if self_test_path != "" and not finished:
		_self_test_step(delta)
	if Input.is_action_just_pressed("drink") and not caught:
		try_drink()
	if not caught and not won:
		trouble = maxf(trouble - T.TROUBLE_DECAY_PER_S * delta, 0.0)   # drains 1 unit every 2 s
	# Peeing is only possible behind a bush; it leaves a puddle there
	player.pee_spot_ok = hidden_by_tree() and not caught and not won
	var grew := false
	for i in trees.size():
		var before: float = puddles[i]
		if player.peeing and tree_hiding(trees[i]):
			puddles[i] = minf(puddles[i] + T.PUDDLE_GROW * delta, 1.0)
		else:
			puddles[i] = maxf(puddles[i] - T.PUDDLE_FADE * delta, 0.0)
		if absf(puddles[i] - before) > 0.0001:
			grew = true
	if grew:
		puddle_layer.queue_redraw()
	# The street loops: off the far end, back to the start of the street
	if player.position.x >= T.LEVEL_W - 4.0:
		player.position.x = T.LOOP_TO_M * T.PX_PER_M
		camera.reset_smoothing()
		loops += 1
	var pxm: float = player.position.x / T.PX_PER_M
	for hs in street_houses:
		hs.set_player_near(pxm > hs.x0 - T.HOUSE_LIGHTS_NEAR_M and pxm < hs.x1 + T.HOUSE_LIGHTS_NEAR_M)
	_update_police(delta)
	_update_grandma(delta)
	_update_family(delta)
	_update_bottles(delta)
	if not caught and not won:
		if not night_paused:
			night_elapsed = minf(night_elapsed + delta, T.NIGHT_LENGTH_S)
			if night_elapsed >= T.NIGHT_LENGTH_S:
				won = true              # daylight: the night is over
				stayed_out = player_in_bed()   # the goal: sneak back into bed before sunrise
				player.caught = true    # freeze play
	if trouble >= 1.0 and not caught and not won:
		caught = true
		player.caught = true


# ---------------------------------------------------------------- light, sight and trouble

func _player_m() -> Vector2:
	## Player feet position in metres (x along the level, h above the street).
	return Vector2(player.position.x / T.PX_PER_M, (T.GROUND_Y - player.position.y) / T.PX_PER_M)


## Is the straight line from a light (or eye) to a point blocked by a box? Boxes the point is
## inside of don't count (the figure is drawn in front of them).
func line_blocked(src: Vector2, tgt: Vector2) -> bool:
	if absf(tgt.x - src.x) < 0.001:
		return false
	var lo := minf(src.x, tgt.x)
	var hi := maxf(src.x, tgt.x)
	for b in boxes:
		var bl: float = (b.position.x - b.size.x / 2.0) / T.PX_PER_M
		var br: float = (b.position.x + b.size.x / 2.0) / T.PX_PER_M
		var top: float = (T.GROUND_Y - b.top_y()) / T.PX_PER_M
		if tgt.x >= bl and tgt.x <= br:
			continue
		if br < lo or bl > hi:
			continue
		for ex in [clampf(bl, lo, hi), clampf(br, lo, hi)]:
			var t: float = (ex - src.x) / (tgt.x - src.x)
			var lh: float = src.y + (tgt.y - src.y) * t
			if lh < top:
				return true
	return false


## Lit by a street lamp, the fountain light or a flashlight (with boxes casting shadows).
func lit_outside() -> bool:
	var pm := _player_m()
	var top := Vector2(pm.x, pm.y + player.top_height_m())
	for lx in T.LAMP_POSTS_M:
		var src := Vector2(lx + 26.0 / T.PX_PER_M, T.LAMP_HEIGHT_M)
		if absf(pm.x - src.x) <= T.LAMP_LIGHT_RADIUS_M and not line_blocked(src, top):
			return true
	var fsrc := Vector2(T.FOUNTAIN_X_M, 3.6)
	if absf(pm.x - fsrc.x) <= T.FOUNTAIN_LIGHT_RADIUS_M and not line_blocked(fsrc, top):
		return true
	for cop in police:
		if lit_by_flashlight(cop):
			return true
	return false


func lit_by_flashlight(cop: Node2D) -> bool:
	if not cop.flashlight_on:
		return false
	var pm := _player_m()
	var src: Vector2 = cop.flashlight_point_m()
	var dx := pm.x - src.x
	if dx * cop.facing <= 0.0 or absf(dx) > T.FLASHLIGHT_RANGE_M:
		return false
	# inside the beam's spread at that distance?
	var spread := tan(deg_to_rad(T.FLASHLIGHT_HALF_ANGLE_DEG)) * absf(dx)
	if pm.y > src.y + spread or pm.y + player.top_height_m() < src.y - spread:
		return false
	return not line_blocked(src, Vector2(pm.x, pm.y + player.top_height_m()))


## Under a lamp, at the fountain, in a flashlight beam, or in a lit room of the house.
func player_in_light() -> bool:
	if house.is_lit_at(player.global_position):
		return true
	return lit_outside()


## A policeman sees the player when the player is lit, on the street (his level), in front of
## him and within 1/5 of a section.
func police_sees(cop: Node2D) -> bool:
	var pm := _player_m()
	if pm.y > 0.15 or pm.x < T.HOUSE_X1 + T.HOUSE_WALL + 0.3:
		return false
	var dx: float = pm.x - cop.position.x / T.PX_PER_M
	if player.peeing:
		# very aware of anyone peeing: long range in front, and close by whichever way he looks
		return (dx * cop.facing >= 0.0 and absf(dx) <= T.PEE_SIGHT_M) or absf(dx) <= T.PEE_SIGHT_ANY_M
	if hidden_by_tree():
		return false               # hiding behind a bush: he walks by without noticing
	if dx * cop.facing < 0.0:
		return false
	# Under a lamp you're seen from further away, just like in a flashlight beam
	if lit_by_lamp() and absf(dx) <= T.POLICE_LAMP_SIGHT_M:
		return true
	if absf(dx) > T.POLICE_SIGHT_M:
		return false
	return lit_outside()


func lit_by_lamp() -> bool:
	var pm := _player_m()
	var top := Vector2(pm.x, pm.y + player.top_height_m())
	for lx in T.LAMP_POSTS_M:
		var src := Vector2(lx + 26.0 / T.PX_PER_M, T.LAMP_HEIGHT_M)
		if absf(pm.x - src.x) <= T.LAMP_LIGHT_RADIUS_M and not line_blocked(src, top):
			return true
	return false


func tree_hiding(tr: Node2D) -> bool:
	var pm := _player_m()
	return pm.y < 1.0 and absf(pm.x - tr.position.x / T.PX_PER_M) <= T.TREE_HIDE_HALF_M


func hidden_by_tree() -> bool:
	for tr in trees:
		if tree_hiding(tr):
			return true
	return false


func _update_police(delta: float) -> void:
	for cop in police:
		# Flashlight on when he is out of the light
		var cx: float = cop.position.x / T.PX_PER_M
		var in_lamp := absf(cx - T.FOUNTAIN_X_M) <= T.FOUNTAIN_LIGHT_RADIUS_M
		for lx in T.LAMP_POSTS_M:
			if absf(cx - (lx + 26.0 / T.PX_PER_M)) <= T.LAMP_LIGHT_RADIUS_M:
				in_lamp = true
		if cop.flashlight_on == in_lamp:
			cop.set_flashlight(not in_lamp)
		var sees := police_sees(cop) and not caught and not won
		# A fresh police sighting costs 1/4 of what's left on the green bar
		if sees and not cop.alert and green_cut_cooldown <= 0.0 and green > 0.0:
			green_cut_pending += green * T.GREEN_POLICE_CUT
			green_cut_cooldown = T.GREEN_CUT_COOLDOWN_S
			green_cuts += 1
		cop.alert = sees
		if sees:
			var d: float = absf(_player_m().x - cx)
			var close := 1.0 - clampf(d / T.POLICE_SIGHT_M, 0.0, 1.0)
			if player.peeing:
				add_trouble(T.POLICE_PEE_TROUBLE * delta)
				pee_seen_total += T.POLICE_PEE_TROUBLE * delta
			else:
				add_trouble(lerpf(T.POLICE_TROUBLE_FAR, T.POLICE_TROUBLE_NEAR, close) * delta)


## In bed = asleep in it (Q at the bed). Grandma has to find you sleeping.
func player_in_bed() -> bool:
	return player.sleeping and player.in_bed


## Grandma sees the player on her own level within 1/5 of a section; she also checks the bed
## when she goes upstairs. Either way, out of bed means +50% trouble.
func grandma_sees() -> bool:
	if player_in_bed() or grandma.watching_tv:
		return false             # busy with her TV programme
	var pm := _player_m()
	var gx: float = grandma.position.x / T.PX_PER_M
	var gh: float = grandma.height_m()
	if pm.x > T.HOUSE_X1 + T.HOUSE_WALL:
		return false      # she stays indoors
	return absf(pm.y - gh) < 0.6 and absf(pm.x - gx) <= T.SIGHT_RANGE_M


func _update_grandma(delta: float) -> void:
	grandma_cooldown = maxf(grandma_cooldown - delta, 0.0)
	if caught or won:
		return
	if grandma.just_checked:
		grandma_check_found_empty = not player_in_bed()
		if grandma_check_found_empty:
			_grandma_trouble()
		else:
			trouble = 0.0          # found you asleep in bed: all forgiven
			grandma_reset_count += 1
		return
	if grandma_cooldown <= 0.0 and grandma_sees():
		_grandma_trouble()


# ---------------------------------------------------------------- the family houses (all 3)

## At this house's daughter's window? Half the body up there is enough (on the trellis or ledge).
func at_window_of(hs: Node2D) -> bool:
	var pm := _player_m()
	return pm.y >= T.LEDGE_H - T.PLAYER_HEIGHT_M / 2.0 - 0.01 and pm.y <= T.LEDGE_H + 0.15 \
		and absf(pm.x - hs.girl_window_center()) < 1.0


## The house whose daughter's window you're at (or null).
func window_house() -> Node2D:
	for hs in street_houses:
		if hs.family and at_window_of(hs):
			return hs
	return null


func at_girl_window() -> bool:
	return window_house() != null


## Can this house's dad see you? He must be up (light on); he spots you at once near his
## daughter's window, or in front of his own.
func dad_sees(hs: Node2D) -> bool:
	if not hs.dad_awake:
		return false
	var pm := _player_m()
	# any part of you above his ground floor (your head counts) along the front of his house
	if pm.y + player.top_height_m() <= T.DAD_FLOOR_H:
		return false
	return absf(pm.x - hs.dad_x) <= hs.dad_sight           # centred on where he is right now


func dad_knock_rate(dist_m: float, sight_m: float = T.DAD_SIGHT_M) -> float:
	var close := 1.0 - clampf(dist_m / sight_m, 0.0, 1.0)
	return lerpf(T.DAD_KNOCK_RATE_FAR, T.DAD_KNOCK_RATE_NEAR, close)


func near_daughter() -> bool:
	for hs in street_houses:
		var pm := _player_m()
		if pm.y > 2.0 and absf(pm.x - hs.girl_window_center()) <= T.DAD_SIGHT_GIRL_M:
			return true
	return false


func _update_family(delta: float) -> void:
	green_cut_cooldown = maxf(green_cut_cooldown - delta, 0.0)
	if green_cut_pending > 0.0:
		var cut := minf(green_cut_pending, T.GREEN_CUT_SPEED * delta)
		green = maxf(green - cut, 0.0)
		green_cut_pending -= cut
	var frozen := caught or won
	# Dads: angry fast while they see you, calming down slowly. Fully angry = +25% trouble.
	for hs in street_houses:
		if not hs.family:
			continue
		if not frozen and dad_sees(hs):
			hs.dad_anger = minf(hs.dad_anger + T.DAD_ANGER_RISE * delta, 1.0)
			hs.dad_target = hs.dad_window_center()       # he comes to glare out of the window
			if hs.dad_anger >= 1.0:
				# he forces you down off whatever you're on: sooner the closer he is
				if randf() < dad_knock_rate(absf(_player_m().x - hs.dad_x), hs.dad_sight) * delta:
					player.knock_down()
				if hs.dad_armed:
					hs.dad_armed = false
					add_trouble(T.DAD_TROUBLE)
					dad_trouble_total += T.DAD_TROUBLE
		else:
			hs.dad_anger = maxf(hs.dad_anger - T.DAD_ANGER_DECAY * delta, 0.0)
			if hs.dad_anger < T.DAD_REARM_BELOW:
				hs.dad_armed = true
	if frozen:
		talking = false
		return
	# E at her window while her light is on and she's in view: talk. Both gauges drain and the
	# green bar fills until she walks out of view (or her light goes off).
	var wh := window_house()
	if not talking and Input.is_action_just_pressed("interact") and wh != null and wh.girl_in_view() \
			and not player.sleeping and not player.collapsed:
		talking = true
		talk_house = wh
		talk_time = 0.0
		wh.girl_hold = 0.0
		wh.girl_pause = maxf(wh.girl_pause, randf_range(4.0, 9.0))
	if talking:
		if talk_house == null or not talk_house.girl_in_view() or not at_window_of(talk_house):
			talking = false
		else:
			talk_time += delta
			green = minf(green + T.GREEN_RATE * delta, 1.0)   # full stays full: the night goes on
			player.bladder = maxf(player.bladder - T.TALK_BLADDER_DRAIN * delta, 0.0)
			trouble = maxf(trouble - T.TALK_TROUBLE_DRAIN * delta, 0.0)


## Map strip data: each house's span and whether the daughter's / dad's lights are on.
func house_lights_for_map() -> Array:
	var out: Array = []
	for hs in street_houses:
		out.append([hs.x0 * T.PX_PER_M / T.LEVEL_W, hs.x1 * T.PX_PER_M / T.LEVEL_W, hs.girl_light, hs.dad_awake])
	return out



# ---------------------------------------------------------------- flat ground shadows

## Shadows lie flat on the pavement behind each box, away from each light that reaches it.
func _update_shadows() -> void:
	shadow_segments.clear()
	var lights: Array = []    # [x m, height m, reach m, direction (0 = all ways)]
	for lx in T.LAMP_POSTS_M:
		lights.append([lx + 26.0 / T.PX_PER_M, T.LAMP_HEIGHT_M, T.LAMP_SHADOW_REACH_M, 0.0])
	lights.append([T.FOUNTAIN_X_M, 3.6, 3.2, 0.0])
	for cop in police:
		if cop.flashlight_on:
			var fp: Vector2 = cop.flashlight_point_m()
			lights.append([fp.x, fp.y, T.FLASHLIGHT_RANGE_M, cop.facing])
	for L in lights:
		var lx: float = L[0]
		var lh: float = L[1]
		var reach: float = L[2]
		var way: float = L[3]
		for b in boxes:
			if b.position.y + b.size.y / 2.0 < T.GROUND_Y - 1.0:
				continue          # stacked boxes: the bottom box casts the shadow
			var bl: float = (b.position.x - b.size.x / 2.0) / T.PX_PER_M
			var br: float = (b.position.x + b.size.x / 2.0) / T.PX_PER_M
			var bh: float = (T.GROUND_Y - _stack_top_px(b)) / T.PX_PER_M
			var side := 1.0 if bl > lx else (-1.0 if br < lx else 0.0)
			if side == 0.0 or (way != 0.0 and side != way):
				continue
			var near_edge := bl if side > 0.0 else br
			if absf(near_edge - lx) > reach:
				continue
			var far_edge := br if side > 0.0 else bl
			var end_x: float
			if bh >= lh - 0.01:
				end_x = lx + side * reach
			else:
				end_x = lx + (far_edge - lx) * lh / (lh - bh)
				end_x = lx + side * minf(absf(end_x - lx), reach)
			if (end_x - far_edge) * side <= 0.0:
				continue
			var strength := clampf(1.0 - absf(near_edge - lx) / reach, 0.2, 1.0)
			shadow_segments.append([minf(far_edge, end_x) * T.PX_PER_M, maxf(far_edge, end_x) * T.PX_PER_M, strength])
	ground_shadows.queue_redraw()


func _stack_top_px(bottom_box: Node2D) -> float:
	var top: float = bottom_box.top_y()
	for b in boxes:
		if absf(b.position.x - bottom_box.position.x) < 2.0 and b.top_y() < top:
			top = b.top_y()
	return top


func _draw_ground_shadows() -> void:
	var gy := T.GROUND_Y
	for sgm in shadow_segments:
		var a: float = 0.55 * float(sgm[2])
		var x0: float = sgm[0]
		var x1: float = sgm[1]
		# a dark band on the pavement, fading out into the cobbles
		ground_shadows.draw_rect(Rect2(x0, gy, x1 - x0, 16), Color(0.0, 0.0, 0.05, a))
		ground_shadows.draw_rect(Rect2(x0, gy + 16, x1 - x0, 14), Color(0.0, 0.0, 0.05, a * 0.5))


func _grandma_trouble() -> void:
	add_trouble(T.GRANDMA_TROUBLE)
	grandma_trouble_total += T.GRANDMA_TROUBLE
	grandma_cooldown = T.GRANDMA_COOLDOWN_S


func add_trouble(amount: float) -> void:
	trouble = clampf(trouble + amount, 0.0, 1.0)
	if trouble >= 1.0 and not caught and not won:
		caught = true
		player.caught = true


func _update_bottles(delta: float) -> void:
	## Drunk bottles slowly come back, one at a time, up to the original number.
	bottle_timer -= delta
	if bottle_timer > 0.0:
		return
	bottle_timer = T.BOTTLE_RESPAWN_S
	var options: Array = []
	for b in bottles:
		if b.drunk and absf(b.position.x - player.position.x) > T.BOTTLE_RESPAWN_MIN_DIST_M * T.PX_PER_M:
			options.append(b)
	if options.is_empty():
		return
	var pick: Node2D = options[randi() % options.size()]
	pick.respawn()
	respawned += 1
	hud.set_beers(player.beers_drunk, bottles_left())


func nearest_bottle() -> Node2D:
	var best: Node2D = null
	var best_d := T.BOTTLE_REACH_M * T.PX_PER_M
	for b in bottles:
		if b.drunk:
			continue
		var dx: float = absf(b.position.x - player.position.x)
		if dx <= best_d and absf(b.position.y - player.position.y) < 0.4 * T.PX_PER_M:
			best = b
			best_d = dx
	return best


func bottles_left() -> int:
	var n := 0
	for b in bottles:
		if not b.drunk:
			n += 1
	return n


func try_drink() -> bool:
	if not player.can_drink():
		return false
	var b := nearest_bottle()
	if b == null:
		return false
	b.take()
	player.drink(b.drink_amount())
	hud.set_beers(player.beers_drunk, bottles_left())
	return true


func _draw_fx() -> void:
	player.draw_zzz(fx)
	if talking:
		var base := player.get_global_transform_with_canvas() * Vector2(10, -120)
		var t := talk_time
		for i in 3:
			var ph := fmod(t * 0.6 + i / 3.0, 1.0)
			var c := base + Vector2(sin(ph * TAU + i) * 10.0 + i * 8.0, -ph * 50.0)
			var col := Color(1.0, 0.35, 0.55, 1.0 - ph)
			fx.draw_circle(c + Vector2(-3, 0), 4.0, col)
			fx.draw_circle(c + Vector2(3, 0), 4.0, col)
			fx.draw_colored_polygon(PackedVector2Array([c + Vector2(-7, 1), c + Vector2(7, 1), c + Vector2(0, 9)]), col)
	elif window_house() != null and window_house().girl_in_view() and not player.sleeping:
		var pos := player.get_global_transform_with_canvas() * Vector2(-24, -125)
		var font := ThemeDB.fallback_font
		fx.draw_string_outline(font, pos, "T: talk", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0.04, 0.05, 0.14))
		fx.draw_string(font, pos, "T: talk", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.75, 0.85))
	if player.can_drink():
		var b := nearest_bottle()
		if b:
			var pos := b.get_global_transform_with_canvas() * Vector2(-30, -125)
			var font := ThemeDB.fallback_font
			fx.draw_string_outline(font, pos, "X: drink", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0.04, 0.05, 0.14))
			fx.draw_string(font, pos, "X: drink", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.92, 0.55))


# ---------------------------------------------------------------- self-test

func _record(step: String, passed: bool, detail: String) -> void:
	for r in st_results:
		if r.step == step:
			return          # each step is recorded once
	st_results.append({"step": step, "passed": passed, "detail": detail})


func _tap(action: String) -> void:
	Input.action_press(action)
	st_release_next.append(action)


func _self_test_step(delta: float) -> void:
	st_time += delta
	st_stage_time += delta
	for a in st_release_prev:
		Input.action_release(a)
	st_release_prev = st_release_next
	st_release_next = []

	var m := T.PX_PER_M
	var box1: Node2D = boxes[0]
	var box2: Node2D = boxes[1]
	var b1_left: float = box1.position.x - box1.size.x / 2.0
	var b2_left: float = box2.position.x - box2.size.x / 2.0
	var b2_right: float = box2.position.x + box2.size.x / 2.0
	var half_w: float = player.width_px / 2.0
	var px := player.position.x
	var h := (T.GROUND_Y - player.position.y) / m
	var on_ground: bool = player.is_on_floor() and h < 0.04

	match st_state:
		0:  # the game starts at night with the figure asleep in bed, zzz's and a dark bedroom
			st_start_x = px
			grandma.visit_timer = 1.0e9   # self-test: grandma's bed check is started on cue below
			grandma.routine_on = false    # ...and she never wanders off on her own during the test
			night_paused = true           # self-test: the night clock is tested at the end
			splash._fit(splash.bg.size)
			_record("splash", splash.play != null and _splash_has_goal() and splash.box.size.y < splash.bg.size.y * 1.5,
				"a title screen explains the goal: drink, talk with the girls, make it through the night undetected (skipped in the self-test); it fits on the screen")
			_record("beers_to_drunk_setting", settings_has("BEERS_TO_DRUNK") and settings_has("BEERS_TO_FILL"),
				"settings.json holds how many beers get you fully drunk (%.0f) and fill the gauge (%d)" % [T.BEERS_TO_DRUNK, T.BEERS_TO_FILL])
			touch.set_active(true)          # test: on-screen controls on (as on a touch screen)
			var real_view := get_viewport().get_visible_rect().size
			apply_layout(Vector2(720, 1560))            # a phone held upright
			var pad_in_panel := true
			for b in touch.buttons + [touch.action_btn, touch.run_btn]:
				if b.position.y < game_h or b.position.y > 1560 or b.position.x < 0 or b.position.x > 720:
					pad_in_panel = false
			var left_ok: bool = touch.buttons[0].position.x < 360 and touch.action_btn.position.x > 360
			_record("portrait_layout", portrait and game_h > 1560 * 0.5 and zoom > 1.1 and pad_in_panel and left_ok
				and touch.panel.size.y > 600 and splash.play.custom_minimum_size.x >= 400 and splash.play.custom_minimum_size.y >= 110 and not hud.help.visible,
				"phone upright: the street fills the top %.0f%% at %.1fx, controls sit in a panel below (movement left, ACTION right), big PLAY button on the start screen" % [game_h / 1560.0 * 100.0, zoom])
			apply_layout(Vector2(1280, 720))            # a landscape screen
			var seen_m := 1280.0 / zoom / T.PX_PER_M
			_record("landscape_more_street", not portrait and seen_m > 17.5,
				"landscape: zoomed out to show %.1f m of street (was 16 m)" % seen_m)
			apply_layout(real_view)
			_record("settings_file", settings_loaded >= 40,
				"settings.json read at start: %d values (drunkenness, trouble, girls, movement, police, grandma, night)" % settings_loaded)
			_record("start_by_bed", not player.sleeping and house.is_in_bedroom(player.global_position) and absf(h - T.START_H_M) < 0.05 and player_in_light(),
				"the night starts with the figure awake by his bed in his lit room (no sleeping or waking)")
			_record("controls_line", hud.help.text == "Walk: A / D or arrows    Run: Shift    Drink: X    Talk: T    Pee: P (behind a bush)    Sleep: Q or crouch (at your bed)",
				"controls shown: walk, run, drink (X), talk (T), pee (P), sleep (Q or crouch at your bed); no jump, pause or restart")
			_record("splash_credit", _splash_has("Made with Godot and Claude"), "the title screen says 'Made with Godot and Claude'")
			_go(2)
		2:  # walk right and down the stairs
			Input.action_press("move_right")
			if st_stage_time >= 1.0 and not st_move_done:
				st_move_done = true
				var walked := (px - st_start_x) / m
				_record("move", walked > 1.4, "walked %.2f m in 1 s, now at %.2f m/s (walk speed %.1f m/s)" % [walked, player.speed_m(), T.WALK_SPEED_M])
			if on_ground and not player.on_stairs and px > (T.STAIR_BOTTOM_X + 0.5) * m:
				_record("stairs_down", true, "walked down the stairs from the top floor to the ground floor in %.1f s" % st_time)
				_record("bedroom_light", absf(house.bedroom_light() - 0.5) < 0.05 and house.bedroom_lamp.visible,
					"upstairs light on while awake at %.0f%% of its old brightness (light energy %.2f)" % [house.bedroom_light() * 100.0, house.bedroom_lamp.energy])
				_record("door_opens", house.door_open > 0.9, "grandma's front door swung open as the figure came to it")
				_record("stairs_dark", not player_in_light() and not house.is_lit_at(player.global_position),
					"the stairs and the hall by the door are always dark (red dot off at %.1f m)" % [px / m])
				Input.action_release("move_right")
				_go(3)
		3:  # crouch and walk left under the stairs into the lit kitchen where grandma paces
			if st_stage_time < 0.05:
				for cop in police:
					cop.frozen = true
				police[0].position.x = 62.0 * m
				police[1].position.x = 58.0 * m
				for k in range(2, police.size()):
					police[k].position.x = 63.5 * m
					police[k].facing = 1.0
			Input.action_press("crouch")
			Input.action_press("move_left")
			if on_ground and px < 3.8 * m:
				Input.action_release("move_left")
				var was_crouched: bool = player.crouching
				Input.action_release("crouch")
				var gx: float = grandma.position.x / m
				_record("crouch_under_stairs", was_crouched, "crouched (C) and walked under the stairs into the kitchen (%.1f m)" % [px / m])
				_record("kitchen", house.kitchen_lit(), "the kitchen is lit")
				_record("light_dot_house", player_in_light(), "red dot on in the lit kitchen")
				_record("door_closes", house.door_open < 0.05, "the front door shut again once the figure walked away from it")
				_record("grandma", grandma.travelled > 1.0 and gx >= T.GRANDMA_X_MIN - 0.01 and gx <= T.GRANDMA_X_MAX + 0.01,
					"grandma paced %.1f m back and forth in the kitchen, now at %.1f m" % [grandma.travelled, gx])
				_go(40)
			elif st_stage_time > 8.0:
				_record("crouch_under_stairs", false, "could not get into the kitchen (stuck at %.1f m, %.2f m up)" % [px / m, h])
				Input.action_release("move_left")
				Input.action_release("crouch")
				_go(40)
		40:  # grandma sees the figure out of bed on her level, within 1/5 of a section
			if grandma_trouble_total >= T.GRANDMA_TROUBLE or st_stage_time > 1.5:
				var gd: float = absf(px / m - grandma.position.x / m)
				_record("grandma_sees_out_of_bed", grandma_trouble_total >= T.GRANDMA_TROUBLE - 0.01,
					"grandma saw the figure out of bed (%.1f m away in the kitchen): trouble +%.0f%% (now %.0f%% after draining)" % [gd, T.GRANDMA_TROUBLE * 100.0, trouble * 100.0])
				trouble = 0.0
				_go(4)
		4:  # back right past the bottom of the stairs (walking under them) and stop
			Input.action_press("move_right")
			if px >= (T.STAIR_BOTTOM_X + 0.45) * m:
				Input.action_release("move_right")
				_go(5)
		5:  # walk left (not crouching): straight up the stairs onto the top floor, no jumping
			if st_stage_time < 0.05:
				st_jumps_before = player.jumps
			if st_stage_time > 0.3:
				Input.action_press("move_left")
			if player.is_on_floor() and h > T.HOUSE_FLOOR_H - 0.05 and px < (T.STAIR_TOP_X - 0.1) * m:
				Input.action_release("move_left")
				_record("stairs_up_no_jump", player.jumps == st_jumps_before,
					"walked from the street door up the stairs onto the top floor (%.2f m up at %.1f m) without jumping" % [h, px / m])
				trouble = 0.0
				_go(7)
			elif st_stage_time > 7.0:
				Input.action_release("move_left")
				_record("stairs_up_no_jump", false, "got stuck on the stairs at %.1f m, %.2f m up" % [px / m, h])
				trouble = 0.0
				_go(7)
		7:  # out of the front door to the first beer bottle; stop and drink it with X
			Input.action_press("move_right")
			if px >= bottles[0].position.x - 0.05 * m:
				Input.action_release("move_right")
				_go(70)
		70:
			if player.speed_m() < 0.05:
				st_bladder_before = player.bladder
				player.decay_timer = maxf(player.decay_timer, 1.0)   # test: no natural drop in this instant
				st_ctx["drink"] = touch_context() == "drink"
				touch.set_context(touch_context())
				_touch(touch.action_btn.position, true)          # the right-thumb ACTION button says DRINK
				_go(71)
		71:
			if st_stage_time > 0.05 and st_stage_time < 0.1:
				_touch(touch.action_btn.position, false)
			if st_stage_time > 0.2:
				trouble = 0.0
				grandma_trouble_total = 0.0
				grandma_check_found_empty = false
				grandma.start_visit()   # she goes up to check the bed while the figure is out
				var amt: float = bottles[0].drink_amount()
				_record("drink_beer", bottles[0].drunk and player.beers_drunk == 1
					and absf(player.bladder - st_bladder_before - amt) < 0.001 and bottles_left() == T.BOTTLES_M.size() - 1,
					"pressed X at a bottle (size x%.2f, %.0f%% full): yellow gauge %.0f%% -> %.0f%%, %d of %d bottles left" % [bottles[0].size, bottles[0].fullness * 100.0, st_bladder_before * 100.0, player.bladder * 100.0, bottles_left(), T.BOTTLES_M.size()])
				var sizes := {}
				var fulls := {}
				for bt in bottles:
					sizes[snappedf(bt.size, 0.05)] = true
					fulls[snappedf(bt.fullness, 0.05)] = true
				_record("bottles_varied", sizes.size() >= 6 and fulls.size() >= 6,
					"bottles come in %d different sizes and %d different fill levels; each one adds size x fullness to the drunk gauge" % [sizes.size(), fulls.size()])
				player.bladder = 1.0 / T.BEERS_TO_FILL     # a full standard bottle
				_record("one_beer_tipsy", player.control_difficulty() > 0.1,
					"after just one beer the figure is already a little unsteady (%.0f%%); fully drunk at %.0f beers (settings.json)" % [player.control_difficulty() * 100.0, T.BEERS_TO_DRUNK])
				player.bladder = 0.0   # test: sober again for the jump test
				_go(72)
		72:  # along the street (running most of the way) to the first box, then jump onto it
			Input.action_press("move_right")
			if px < b1_left - 3.5 * m:
				Input.action_press("run")
			else:
				Input.action_release("run")
			var lamp0: float = (T.LAMP_POSTS_M[0] * m + 26.0)
			if absf(px - lamp0) < 0.8 * m and player_in_light():
				st_lamp_lit = true
			if px >= b1_left - 0.4 * m and on_ground and player.speed_m() <= T.WALK_SPEED_M + 0.05:
				Input.action_release("move_right")
				Input.action_press("jump")
				st_jump_start_y = player.position.y
				st_min_y = player.position.y
				st_jump_frames = 0
				st_jumps_before = player.jumps
				_go(8)
		8:
			st_jump_frames += 1
			st_min_y = minf(st_min_y, player.position.y)
			if player.velocity.y > 0.0:
				Input.action_release("jump")
			if st_jump_frames > 6 and player.is_on_floor():
				Input.action_release("jump")
				var rose := (st_jump_start_y - st_min_y) / m
				_record("act", rose > 0.8 and player.jumps > st_jumps_before,
					"jumped %.2f m high (gravity %.2f m/s^2)" % [rose, T.GRAVITY_M])
				var landed: bool = player.on_box and absf(player.position.y - box1.top_y()) < 3.0
				_record("land_on_box", landed,
					"landed on a %.1f m box (feet at %.2f m)" % [box1.size.y / m, h])
				_go(9)
		9:  # run right: off the box and through the next box at street level, on to screen 2
			if st_stage_time > 0.4:
				Input.action_press("move_right")
				if px + half_w > b2_left and px - half_w < b2_right and player.is_on_floor():
					st_inside_box2 = true
					if player.on_box and player.position.y < T.GROUND_Y - 4.0:
						st_climbed_box2 = true
				if px >= b2_right + 0.3 * m:
					Input.action_release("move_right")
					Input.action_release("run")
					_record("walk_past_box", st_inside_box2 and not st_climbed_box2 and px > b2_right,
						"walked through a %.1f m box on the street and out the other side (inside: %s, climbed: %s)" % [box2.size.y / m, str(st_inside_box2), str(st_climbed_box2)])
					var cam_x := camera.get_screen_center_position().x
					_record("sidescroll", cam_x > T.SCREEN_W / 2.0 + 300.0,
						"camera moved to %.1f m (level is %d screens = %d m wide)" % [cam_x / m, T.SCREENS, int(T.LEVEL_W / m)])
					var hud_ok: bool = not hud.top_right_has_text() and hud.minimap.visible and hud.night_gauge.visible \
						and hud.map_police.size() == police.size() and police.size() >= T.POLICE_MIN and police.size() <= T.POLICE_MAX \
						and hud.help.visible and hud.help.text.length() > 0 \
						and not hud.sleep_label.visible
					_record("hud", hud_ok, "controls top left; top right has no text: map strip with dots for grandma and %d policemen, night gauge and the gauges" % hud.map_police.size())
					_record("light_dot_lamp", st_lamp_lit, "red dot on while passing under the street lamp at %.1f m" % T.LAMP_POSTS_M[0])
					_go(95)
		95:  # phone: touch and hold the on-screen right arrow
			if st_stage_time < 0.05:
				_place_player(26.5)
			elif st_stage_time > 0.2 and not st_once:
				st_once = true
				st_start_x = px
				_touch(touch.button_for("move_right").position, true)
			elif st_stage_time > 0.9:
				_touch(touch.button_for("move_right").position, false)
				var walked := (px - st_start_x) / m
				var acts: Array = []
				for b in touch.buttons:
					acts.append(b.action)
				var all_ok := true
				for a in ["move_left", "move_right", "jump", "sleep"]:
					if not acts.has(a):
						all_ok = false
				_record("touch_buttons", all_ok and touch.action_btn != null and touch.run_btn != null,
					"left-thumb pad (left, right, up = jump/climb, down = crouch/sleep, RUN) and a right-thumb ACTION button")
				_record("touch_walk", walked > 0.8, "holding the on-screen right arrow with a finger walked the figure %.1f m" % walked)
				st_once = false
				_go(96)
		97:  # change a setting while the game runs: walk speed doubles at once
			if st_stage_time < 0.05:
				apply_settings({"WALK_SPEED_M": 5.0})
				st_start_x = px
				Input.action_press("move_right")
			elif st_stage_time > 1.0:
				Input.action_release("move_right")
				var spd: float = player.speed_m()
				apply_settings({"WALK_SPEED_M": 2.5})
				_record("live_settings_change", spd > 4.5 and absf(T.WALK_SPEED_M - 2.5) < 0.001,
					"changed walk speed to 5 m/s while playing: the figure walked at %.1f m/s, then back to 2.5" % spd)
				_go(10)
		96:  # mouse: click and hold the same button
			if st_stage_time > 0.2 and not st_once:
				st_once = true
				st_start_x = px
				_click(touch.button_for("move_left").position, true)
			elif st_stage_time > 0.9:
				_click(touch.button_for("move_left").position, false)
				var walked2 := (st_start_x - px) / m
				_record("mouse_buttons", walked2 > 0.8, "clicking and holding the on-screen left arrow with the mouse walked the figure %.1f m back" % walked2)
				st_once = false
				_go(97)
		10:  # stop (in a dark stretch of street); S / Down here crouches instead of sleeping
			if st_stage_time < 0.05:
				_place_player(26.5)
			if st_stage_time > 0.3 and player.speed_m() < 0.05 and player.is_on_floor() and not player.on_box:
				Input.action_press("sleep")
				_go(11)
			elif st_stage_time > 3.0:
				_go(11)
		11:
			if st_stage_time > 0.4:
				_record("down_crouches_outside_bedroom", player.crouching and not player.sleeping,
					"holding S / Down out on the street crouches (sleeping only works in the bedroom)")
				Input.action_release("sleep")
				_go(12)
		12:
			if st_stage_time > 0.3:
				_record("light_dot_between_lamps", not player_in_light(),
					"red dot off in the dark between lamps at %.1f m" % [px / m])
				var ok: bool = player.decay_log.size() >= 2
				for iv in player.decay_log.slice(1):
					if iv < T.BLADDER_DECAY_MIN_S - 0.05 or iv > T.BLADDER_DECAY_MAX_S + 1.05:   # the drink test may hold one step back by up to 1 s
						ok = false
				_record("bladder_drains", ok and player.bladder < 1.0 / T.BEERS_TO_FILL + 0.001,
					"gauge dropped half a beer every %s s; now %.0f%%" % [str(player.decay_log.slice(1).map(func(v): return snappedf(v, 0.1))), player.bladder * 100.0])
				# The other bottles are along the street; drinking 3 more (as if picked up) to test tipsy walking.
				for i in 3:
					player.drink_timer = 0.0
					player.drink()
				_go(13)
		13:  # stand still with no keys pressed: from 1/3 full the figure sways and drifts
			if st_stage_time < 0.05:
				st_start_x = px
			if st_stage_time > 1.5:
				var drift := absf(px - st_start_x) / m
				_record("tipsy_controls", player.control_difficulty() > 0.0 and drift > 0.05,
					"at %.0f%% full the figure drifts %.2f m on its own with no keys pressed (control difficulty %.2f)" % [player.bladder * 100.0, drift, player.control_difficulty()])
				while not player.collapsed:
					player.drink_timer = 0.0
					player.drink()
				st_start_x = px
				_go(14)
		14:  # full: down on the ground, can't walk
			Input.action_press("move_right")
			if st_stage_time > 0.8:
				Input.action_release("move_right")
				var moved := absf(px - st_start_x) / m
				_record("full_collapse", player.collapsed and moved < 0.05 and hud.collapse_label.visible,
					"5 beers filled the gauge: the figure is down and can't walk (moved %.2f m holding D)" % moved)
				_go(15)
		15:  # the gauge empties in steps every 1-4 s until it is 1/3 empty, then it stands up
			if not player.collapsed:
				var ok2: bool = player.empty_log.size() >= 1
				for iv in player.empty_log:
					if iv < T.COLLAPSE_EMPTY_MIN_S - 0.05 or iv > T.COLLAPSE_EMPTY_MAX_S + 0.05:
						ok2 = false
				_record("stand_again", ok2 and player.bladder <= T.STAND_AGAIN_AT + 0.001,
					"gauge emptied every %s s down to %.0f%%, then the figure stood up after %.1f s" % [str(player.empty_log.map(func(v): return snappedf(v, 0.1))), player.bladder * 100.0, st_stage_time])
				_record("gauge_and_dot_drawn", hud.gauge.visible and not hud.light_dot.visible and hud.trouble_gauge.visible and hud.night_gauge.visible,
					"night gauge, yellow bladder gauge and red trouble gauge drawn; the in-the-light dot is gone")
				_go(20)
			elif st_stage_time > 30.0:
				_record("stand_again", false, "still down after 30 s (gauge %.0f%%)" % [player.bladder * 100.0])
				_go(20)
		20:  # grandma's bed check, the police patrol pattern, then set up police tests
			if grandma.checks < 1 and st_stage_time < 25.0:
				return
			_record("grandma_checks_bed", grandma.checks >= 1 and grandma_check_found_empty and grandma_trouble_total >= T.GRANDMA_TROUBLE - 0.01,
				"grandma went upstairs to check the bed (%d check), found it empty: trouble +%.0f%%" % [grandma.checks, grandma_trouble_total * 100.0])
			grandma.visit_timer = 1.0e9
			police.back().frozen = false   # the last policeman patrols the far end, away from the figure
			police.back().walking = true   # test: start him off walking (he may stop to look later)
			police.back().look_timer = 3.0
			police.back().look_clock = 0.0
			police.back().facing = -1.0      # toward the middle of his stretch
			_go(200)
		200:  # watch the second policeman patrol for a while
			if st_stage_time < 6.0:
				return
			var cop_b: Node2D = police.back()
			var ok3: bool = cop_b.look_log.size() >= 1
			for iv in cop_b.look_log:
				if iv < T.POLICE_LOOK_MIN_S - 0.05 or iv > T.POLICE_LOOK_MAX_S + 0.05:
					ok3 = false
			var bx: float = cop_b.position.x / m
			_record("police_patrol", ok3 and cop_b.travelled > 1.0 and bx >= cop_b.x_min / m - 0.01 and bx <= cop_b.x_max / m + 0.01,
				"policeman paced %.1f m on his stretch of street (%.0f-%.0f m), looking left/right for %s s at a time" % [cop_b.travelled, cop_b.x_min / m, cop_b.x_max / m, str(cop_b.look_log.map(func(v): return snappedf(v, 0.1)))])
			_record("random_police_count", police.size() >= T.POLICE_MIN and police.size() <= T.POLICE_MAX,
				"this game has %d policemen (a random 2 to 5 each game)" % police.size())
			cop_b.frozen = true
			cop_b.position.x = 58.0 * m
			player.bladder = 0.0          # sober again for the police tests
			trouble = 0.0
			green = 0.6
			green_cut_cooldown = 0.0
			_place_player(T.LAMP_POSTS_M[1] + 0.33)
			_place_cop(T.LAMP_POSTS_M[1] + 0.33 + 4.5, -1.0)
			_go(21)
		21:  # in lamp light, policeman 2.7 m away looking at the figure
			if st_stage_time < 0.15:
				st_trouble_mark = trouble
			elif st_stage_time > 0.65:
				st_rate_far = (trouble - st_trouble_mark) / 0.5
				trouble = 0.0
				_place_cop(T.LAMP_POSTS_M[1] + 0.33 + 0.8, -1.0)
				_go(22)
		22:  # ...and 0.8 m away
			if st_stage_time < 0.15:
				st_trouble_mark = trouble
			elif st_stage_time > 0.65:
				var rate_near := (trouble - st_trouble_mark) / 0.5
				_record("police_see_in_light", st_rate_far > 0.0 and rate_near > st_rate_far,
					"policeman sees the figure in lamp light from 4.5 m (range now %.1f m): trouble +%.0f%%/s at 4.5 m, +%.0f%%/s at 0.8 m (closer = faster)" % [T.POLICE_SIGHT_M, st_rate_far * 100.0, rate_near * 100.0])
				var cut_total: float = (0.6 - green) + green_cut_pending
				_record("police_sighting_cuts_green", absf(cut_total - 0.15) < 0.01 and green_cuts >= 1 and green > 0.54,
					"a police sighting takes 1/4 of the green bar (60%% -> 45%%), draining away slowly: %.0f%% so far" % [(0.6 - green) * 100.0])
				_record("flashlight_off_in_light", not police[0].flashlight_on, "his flashlight is off while he stands in the lamp light")
				trouble = 0.0
				_place_cop(T.LAMP_POSTS_M[1] + 0.33 + 6.7, -1.0)
				_go(220)
		220:  # under a lamp you're seen from further away (6.7 m: beyond his normal 5.3 m)
			if st_stage_time < 0.15:
				st_trouble_mark = trouble
			elif st_stage_time > 0.65:
				_record("police_see_under_lamp_far", trouble > st_trouble_mark,
					"standing under a lamp the policeman spots the figure from 6.7 m away (lamp-lit sight %.0f m, like a flashlight beam)" % T.POLICE_LAMP_SIGHT_M)
				trouble = 0.0
				_place_player(31.0)
				_place_cop(33.0, -1.0)
				_go(23)
		23:  # in the dark: flashlight on, beam finds the figure
			if st_stage_time < 0.15:
				st_trouble_mark = trouble
			elif st_stage_time > 0.65:
				_record("police_flashlight", police[0].flashlight_on and trouble > st_trouble_mark,
					"out of the light the policeman's flashlight is on and its beam shows the figure 2 m away (trouble +%.0f%%)" % [(trouble - st_trouble_mark) * 100.0])
				_place_cop(33.0, 1.0)
				_go(24)
		24:  # looking the other way: doesn't see
			if st_stage_time < 0.15:
				st_trouble_mark = trouble
			elif st_stage_time > 0.65:
				_record("police_look_away", trouble <= st_trouble_mark, "looking the other way he doesn't see the figure")
				trouble = 0.0
				_place_player(44.85)
				_place_cop(41.5, 1.0)
				_go(25)
		25:  # crouched right behind a 0.9 m box, in the box's shadow from the flashlight
			Input.action_press("crouch")
			if st_stage_time < 0.25:
				st_trouble_mark = trouble
			elif st_stage_time > 0.85:
				st_rate_far = trouble - st_trouble_mark   # <= 0: only draining
				Input.action_release("crouch")
				_go(26)
		26:  # ...standing up there, the beam reaches over the box
			if st_stage_time < 0.25:
				st_trouble_mark = trouble
			elif st_stage_time > 0.85:
				var seen_standing := trouble > st_trouble_mark
				_record("hide_crouched_behind_box", st_rate_far <= 0.0 and seen_standing,
					"crouched behind a 1.5 m stack of boxes the figure is in its shadow and unseen; standing up it is seen")
				trouble = 0.0
				_place_player(T.TREES_M[1])
				_place_cop(T.TREES_M[1] + 2.7, -1.0)
				_go(260)
		260:  # behind a tree (even under a lamp): the policeman looks right at it and sees nothing
			if st_stage_time < 0.15:
				st_trouble_mark = trouble
			elif st_stage_time > 0.85:
				st_rate_far = trouble - st_trouble_mark
				st_once = police[0].alert
				_place_player(T.TREES_M[1] + 1.3)
				_go(261)
		261:  # ...step out from behind it and he sees you
			if st_stage_time < 0.15:
				st_trouble_mark = trouble
			elif st_stage_time > 0.65:
				_record("tree_hides", st_rate_far <= 0.0 and not st_once and trouble > st_trouble_mark,
					"hidden behind a tree (drawn in front of everything) the policeman 2.7 m away doesn't notice; stepping out he does")
				st_once = false
				trouble = 0.0
				_place_cop(40.0, 1.0)
				_place_player(T.TREES_M[1] + 3.0)
				player.bladder = 0.6
				_go(270)
		270:  # out in the open: holding P does nothing
			Input.action_press("pee")
			if st_stage_time > 0.5:
				Input.action_release("pee")
				_record("pee_only_behind_bush", not player.peeing and player.pee_time == 0.0,
					"held P out in the open street: nothing happens (only behind a bush)")
				_place_player(T.TREES_M[1])
				st_bladder_before = player.bladder
				player.decay_timer = 10.0
				_go(271)
		271:  # behind a bush: pees, the yellow gauge drops slowly, a puddle appears
			Input.action_press("pee")
			if st_stage_time > 2.0:
				st_ctx["pee"] = touch_context() == "pee"
				var dropped: float = st_bladder_before - player.bladder
				_record("pee_behind_bush", player.peeing and dropped > 0.02 and dropped < 0.04 and puddles[1] > 0.2,
					"held F behind a bush: peeing, the yellow gauge dropped very slowly (%.1f%% in 2 s) and a puddle formed" % [dropped * 100.0])
				trouble = 0.0
				_place_cop(T.TREES_M[1] + 9.0, -1.0)
				_go(272)
		272:  # a policeman 9 m away (well beyond his usual sight) spots the peeing even behind the bush
			Input.action_press("pee")
			if st_stage_time < 0.15:
				st_trouble_mark = trouble
			elif st_stage_time > 0.65:
				_record("police_spot_peeing_far", trouble > st_trouble_mark + 0.1,
					"peeing behind a bush, a policeman 9 m away spots it anyway: trouble +%.0f%%" % [(trouble - st_trouble_mark) * 100.0])
				trouble = 0.0
				_place_cop(T.TREES_M[1] + 4.0, 1.0)
				_go(273)
		273:  # ...and one close by notices even while looking the other way
			Input.action_press("pee")
			if st_stage_time < 0.15:
				st_trouble_mark = trouble
			elif st_stage_time > 0.65:
				Input.action_release("pee")
				_record("police_spot_peeing_nearby", trouble > st_trouble_mark + 0.1,
					"a policeman 4 m away, looking the other way, still notices someone peeing")
				trouble = 0.0
				player.bladder = 0.0
				_go(274)
		274:  # set up the box test
			_place_cop(30.5, 1.0)
			var tall: Node2D = _box_at(33.8)
			player.global_position = Vector2(tall.position.x, tall.top_y())
			player.velocity = Vector2.ZERO
			_go(27)
		27:  # standing on top of the box: not on his level, he can't see up there
			if st_stage_time < 0.25:
				st_trouble_mark = trouble
			elif st_stage_time > 0.85:
				_record("police_only_see_their_level", player.on_box and trouble <= st_trouble_mark,
					"up on a box (%.2f m) the policeman can't see the figure, even in his beam" % h)
				if not bottles[14].drunk:
					bottles[14].take()   # pretend the far bottle was drunk
				st_trouble_mark = float(bottles_left())
				bottle_timer = 0.05
				_go(28)
		28:  # a drunk bottle comes back (up to the original 15)
			if st_stage_time > 0.3:
				var now_left := bottles_left()
				_record("beer_respawn", now_left == int(st_trouble_mark) + 1 and now_left <= T.BOTTLES_M.size(),
					"a drunk bottle came back: %d -> %d bottles (max %d, one every %.0f s)" % [int(st_trouble_mark), now_left, T.BOTTLES_M.size(), T.BOTTLE_RESPAWN_S])
				_record("horizontal_shadows", _shadow_check(),
					"box shadows lie flat on the pavement (%d shadow strips right now), not up the walls" % shadow_segments.size())
				_go(50)
		50:  # climb the trellis (hold W) until half the body is up at her window
			if st_stage_time < 0.05:
				_place_cop(36.0, 1.0)
				family_house.dad_stay_away()
				_record("dad_sleeps_light_off", not family_house.dad_awake and not family_house.dad_lamp.visible and not family_house.dad_in_view(),
					"dad is asleep: his window is dark and he can't see anything (he moves at %.1f m/s when up, slower than his daughter's %.1f m/s)" % [T.DAD_SPEED_M, T.FAMILY_SPEED_M])
				var tr: Rect2 = family_house.climb_rect_px()
				_place_player(tr.get_center().x / m)
				trouble = 0.0
				st_jumps_before = player.jumps
			elif st_stage_time > 0.2:
				Input.action_press("jump")
				if player.climbing and h >= T.LEDGE_H - T.PLAYER_HEIGHT_M / 2.0 + 0.05:
					Input.action_release("jump")
					_record("climb_animation", player.climbing and player.climb_anim > 1.0 and player.jumps == st_jumps_before,
						"holding W the figure climbs the trellis under her window hand over hand (%.1f m climbed)" % player.climb_anim)
					_go(51)
				elif st_stage_time > 8.0:
					Input.action_release("jump")
					_record("climb_animation", false, "could not climb the trellis (%.2f m up, climbing %s)" % [h, str(player.climbing)])
					_go(51)
		51:  # hold on half way up; wait for her to come to her window
			if st_stage_time > 0.2 and not st_once:
				st_once = true
				family_house.girl_come_to_window(8.0)
			if family_house.girl_in_view() and st_stage_time > 0.3:
				st_once = false
				st_ctx["talk"] = touch_context() == "talk"
				player.bladder = 0.1       # sober: steady on the trellis
				trouble = 0.5
				green = 0.0
				green_cut_pending = 0.0
				_tap("interact")
				_go(52)
			elif st_stage_time > 10.0:
				_record("talk_to_girl", false, "she never came into view (at %.1f m)" % family_house.girl_x)
				_go(53)
		52:  # talking: bladder and trouble both drain
			if st_stage_time > 1.5:
				_record("talk_to_girl", talking and player.climbing and player.bladder < 0.09 and trouble < 0.47 and green > 0.03,
					"half way up the trellis (%.2f m, half the body at her window) pressed E: talking; bladder 10%% -> %.0f%%, trouble 50%% -> %.0f%%, green bar 0%% -> %.1f%%" % [h, player.bladder * 100.0, trouble * 100.0, green * 100.0])
				_record("green_faster", absf(T.GREEN_RATE - 0.039) < 0.0001 and green > 0.05,
					"the green bar fills 30%% faster: %.1f%% per second while talking" % [T.GREEN_RATE * 100.0])
				green = 0.99
				_go(520)
		520:  # keep talking until the green bar is full: the game carries on
			if green >= 1.0 and st_stage_time > 0.6 or st_stage_time > 3.0:
				_record("green_full_keeps_going", green >= 1.0 and not won and not player.caught and not hud.love_label.visible,
					"the green bar filled up and the night goes on: no win yet, the figure can keep drinking (goal: be back in bed by sunrise)")
				green = 0.0
				family_house.girl_walk_away()
				_go(53)
		53:  # she walks out of view: talking stops
			if family_house.girl_in_view():
				st_wait = 0.0
			else:
				st_wait += delta
			if st_wait > 0.1 and st_stage_time > 0.3:
				st_trouble_mark = trouble
				_record("talk_ends_when_she_leaves", not talking,
					"the girl walked away from the window and the talking (and draining) stopped")
				trouble = 0.0
				family_house.girl_x = family_house.girl_window_center()
				family_house.girl_pause = 5.0
				family_house.set_girl_light(false, 10.0)
				_go(530)
			elif st_stage_time > 8.0:
				_record("talk_ends_when_she_leaves", false, "she stayed in view")
				_go(530)
		530:  # her light is off: she can't be talked to, and the map shows her window dark
			if st_stage_time > 0.1 and st_stage_time < 0.15:
				_tap("interact")
			if st_stage_time > 0.5:
				var map_dark: bool = hud.map_houses.size() == 3 and not hud.map_houses[1][2]
				_record("talk_needs_light", not talking and not family_house.girl_in_view(),
					"with her light off she can't be seen or talked to (pressed E: nothing)")
				_record("map_shows_house_lights", map_dark,
					"the map strip shows each house's lights: her window is dark on the map now")
				family_house.set_girl_light(true, 30.0)
				family_house.girl_go_away(2.0)
				_go(531)
		531:  # with her light still on, she steps away from the window now and then, and comes back
			if st_stage_time > 1.4 and not st_once:
				st_once = true
				st_wait = 1.0 if (family_house.girl_light and not family_house.girl_in_view()) else 0.0
			if st_once and family_house.girl_in_view():
				_record("girl_goes_away", st_wait > 0.5,
					"with her light on, she stepped away out of view for a while and then came back to the window")
				st_once = false
				_go(532)
			elif st_stage_time > 10.0:
				_record("girl_goes_away", false, "she didn't come back to the window")
				st_once = false
				_go(532)
		532:
			if true:
				family_house.dad_anger = 0.0
				family_house.dad_armed = true
				dad_trouble_total = 0.0
				st_once = false
				family_house.dad_come_to_window(4.0)
				family_house.dad_x = family_house.girl_window_center() + 1.5   # test: within any random reach
				family_house.dad_target = -1.0
				family_house.dad_pause = 10.0
				_go(54)
		54:  # her dad gets up (light on), sees you at once and gets angry fast: +25%
			if dad_trouble_total >= T.DAD_TROUBLE - 0.01 and st_once == false:
				st_once = true
				st_wait = st_stage_time
			if (st_stage_time > 1.5 and h < 0.05 and player.is_on_floor()) or st_stage_time > 6.0:
				var on_map: bool = hud.map_houses.size() == 3 and hud.map_houses[1][3]
				_record("dad_sees_near_daughter", st_once and st_wait <= 0.6 and family_house.dad_anger >= 0.9 and absf(dad_trouble_total - T.DAD_TROUBLE) < 0.001,
					"dad put his light on and spotted the figure by his daughter's window in %.1f s: fully angry, trouble +%.0f%%" % [st_wait, dad_trouble_total * 100.0])
				_record("dad_knocks_down", h < 0.05 and player.is_on_floor() and not player.climbing,
					"his anger knocked the figure off the trellis down to the street (%.2f m)" % h)
				_record("map_dad_light_on", on_map, "his light shows on the map strip while he's up")
				_record("dad_knock_odds", dad_knock_rate(0.5) > dad_knock_rate(4.0) * 3.0,
					"closer means likelier to be knocked down: %.1f per s at 0.5 m vs %.1f per s at 4 m" % [dad_knock_rate(0.5), dad_knock_rate(4.0)])
				var far_house: Node2D = street_houses[2]
				var near_ok: bool = family_house.player_near and family_house.girl_lamp.visible == family_house.girl_light
				var far_ok: bool = not far_house.player_near and not far_house.girl_lamp.visible and not far_house.dad_lamp.visible
				_record("window_lights_only_near", near_ok and far_ok,
					"window lights show at the house the figure is near, not at the far house")
				var ranges: Array = []
				var range_ok := true
				for hs in street_houses:
					ranges.append(snappedf(hs.dad_sight, 0.1))
					if hs.dad_sight < T.DAD_SIGHT_M * T.DAD_SIGHT_MIN_F - 0.01 or hs.dad_sight > T.DAD_SIGHT_M * T.DAD_SIGHT_MAX_F + 0.01:
						range_ok = false
				_record("dad_sight_follows_him", range_ok,
					"each dad's sight is centred on where he paces and randomly 10-30%% shorter: %s m this game" % str(ranges))
				st_once = false
				family_house.dad_stay_away()
				_go(541)
		541:  # climb the rest of the way onto the ledge
			Input.action_press("jump")
			if not player.climbing and player.is_on_floor() and absf(h - T.LEDGE_H) < 0.08:
				Input.action_release("jump")
				_record("climb_trellis", player.climbs >= 1, "climbed on up onto the window ledge (%.2f m up)" % h)
				_hang_on_trellis(1.0)
				family_house.dad_anger = 0.0
				family_house.dad_armed = true
				family_house.dad_wake(20.0)
				family_house.dad_x = family_house.girl_window_center() + 1.5   # test: within any random reach
				family_house.dad_pause = 10.0
				_go(543)
		543:  # low on the trellis: head still below his ground floor's ceiling - he doesn't react
			if st_stage_time > 0.6:
				st_trouble_mark = family_house.dad_anger
				_hang_on_trellis(1.45)
				_go(544)
		544:  # a little higher: just the head above his ground floor - he gets angry at once
			if st_stage_time > 0.6:
				_record("dad_sees_head_above_floor", st_trouble_mark < 0.01 and family_house.dad_anger >= 0.99,
					"head below his ground floor: no reaction; head just above it (feet at 1.45 m): angry within 0.6 s")
				_place_player(T.FOUNTAIN_X_M - 6.0)
				trouble = 0.0
				grandma.start_tv(6.0)
				st_wait = 0.0
				_go(55)
			elif st_stage_time > 6.0:
				Input.action_release("jump")
				_record("climb_trellis", false, "stuck at %.2f m" % h)
				_place_player(T.FOUNTAIN_X_M - 6.0)
				grandma.start_tv(6.0)
				st_wait = 0.0
				_go(55)
		55:  # grandma sits in her armchair and watches TV; the map's house turns blue
			if grandma.watching_tv:
				st_wait += delta
			if st_wait > 0.3 and st_stage_time > 0.2:
				st_wait = 0.0
				_record("grandma_watches_tv", grandma.sitting and house.tv_on and hud.map_tv_on and house.tv_light.visible,
					"grandma walked to her armchair and is watching TV (TV on, house on the map is blue)")
				_record("dad_calms_slowly", family_house.dad_anger > 0.6 and family_house.dad_anger < 1.0,
					"after the figure left, dad is calming down only slowly (anger %.0f%%)" % [family_house.dad_anger * 100.0])
				family_house.dad_stay_away()
				_go(56)
			elif st_stage_time > 15.0:
				_record("grandma_watches_tv", false, "she never sat down to watch TV")
				_go(56)
		56:  # when the TV goes off the house on the map is yellow again
			if grandma.watching_tv:
				st_wait = 0.0
			else:
				st_wait += delta
			if st_wait > 0.3 and st_stage_time > 0.2:
				grandma.visit_timer = 1.0e9
				_record("tv_off_map_yellow", not hud.map_tv_on, "the TV went off after her programme; the house on the map is yellow again")
				var houses_ok: bool = street_houses.size() == 3 and family_house != null
				var near_house := false
				for b in boxes:
					for hs in street_houses:
						if b.position.x / m > hs.x0 - 1.0 and b.position.x / m < hs.x1 + 1.0:
							near_house = true
				_record("fewer_boxes_more_houses", boxes.size() == 7 and houses_ok and not near_house and trees.size() == T.TREES_M.size(),
					"%d boxes, none around the houses; %d trees; %d two-storey houses along the street" % [boxes.size(), trees.size(), street_houses.size()])
				var glow_ok := true
				for bt in bottles:
					if bt.glow == null or bt.glow.energy <= 0.0:
						glow_ok = false
				_record("bottles_glow", glow_ok, "every beer bottle has a soft amber glow")
				var doors: Array = [T.HOUSE_X1 + T.HOUSE_WALL / 2.0]
				for hs in street_houses:
					doors.append((hs.x0 + hs.x1) / 2.0 + 0.4)
				var clear := true
				for tr in trees:
					var tx: float = tr.position.x / m
					if absf(tx - T.FOUNTAIN_X_M) < T.TREE_FOUNTAIN_CLEAR_M:
						clear = false
					for dx in doors:
						if absf(tx - dx) < T.TREE_DOOR_CLEAR_M:
							clear = false
				var min_gap := 1000.0
				for i in range(1, trees.size()):
					min_gap = minf(min_gap, (trees[i].position.x - trees[i - 1].position.x) / m)
				_record("trees_dont_overlap", min_gap >= T.TREE_MIN_GAP_M,
					"trees are at least %.1f m apart, so they never overlap" % min_gap)
				_record("police_in_front_of_trees", police[0].z_index > trees[0].z_index and not police[0].z_as_relative,
					"policemen are drawn in front of the trees")
				var fam_ok := true
				for hs in street_houses:
					if not hs.family or hs.girl_lamp == null or hs.dad_lamp == null:
						fam_ok = false
				_record("girl_and_dad_in_every_house", fam_ok and player.climb_rects.size() == 3,
					"all 3 houses have a daughter, a dad, their own lights and a trellis")
				_record("bushes_not_trees", T.BUSH_H_M < 2.0 and trees.size() == T.TREES_M.size(),
					"the trees are now %d bushes (%.1f m tall), obvious hiding spots" % [trees.size(), T.BUSH_H_M])
				_record("lamps_in_front", lamp_layer.z_index > police[0].z_index and lamp_layer.z_index > trees[0].z_index and lamp_layer.z_index > player.z_index,
					"street lamps are drawn in front of everything else")
				_record("trees_clear_of_doors_and_fountain", clear and trees.size() >= 6,
					"%d trees, none in front of a door or the fountain" % trees.size())
				var per_min: float = grandma.pause_count / maxf(grandma.pace_time, 1.0) * 60.0
				_record("grandma_pauses_often", per_min >= 8.0,
					"grandma stops about %.0f times a minute while pacing (%d stops in %.0f s of walking)" % [per_min, grandma.pause_count, grandma.pace_time])
				for k in police:           # test: keep every policeman well away from the far end
					k.frozen = true
					k.position.x = 30.0 * m
					k.facing = -1.0
				trouble = 0.0
				_place_player(T.LEVEL_W / m - 1.0)
				st_trouble_mark = float(loops)
				_go(57)
		57:  # walk off the far end of the street: back to the start
			Input.action_press("move_right")
			if loops > int(st_trouble_mark) or st_stage_time > 4.0:
				Input.action_release("move_right")
				_record("street_loops", loops > int(st_trouble_mark) and px < (T.LOOP_TO_M + 1.5) * m,
					"walked off the end of the street and came back round to the start (%.1f m)" % [px / m])
				trouble = 0.0
				_place_player(T.FOUNTAIN_X_M - 1.0)
				_go(29)
			elif st_stage_time > 12.0:
				_record("tv_off_map_yellow", false, "TV still on")
				_place_player(T.FOUNTAIN_X_M - 1.0)
				_go(29)
		29:
			if st_stage_time > 0.25:
				_record("fountain_lit", fountain_light.enabled and player_in_light(),
					"the fountain always has a light over it; standing there the red dot is on")
				_place_cop(50.0, 1.0)
				_go(289)
		289:  # at the bed, crouching (S / Down) puts him to sleep
			if st_stage_time < 0.05:
				player.global_position = house.bedside_position()
				player.velocity = Vector2.ZERO
				st_wait = 0.0
			if st_stage_time > 0.2 and st_wait == 0.0:
				st_wait = 1.0
				_tap("sleep")
			if st_stage_time > 0.6:
				var s_sleeps: bool = player.sleeping and player.in_bed
				player.wake()
				_record("crouch_at_bed_sleeps", s_sleeps,
					"at the bed, crouching (S / Down, or the on-screen down button) puts him to sleep")
				_go(290)
		290:  # ...and so does the crouch key C
			if st_stage_time < 0.05:
				st_wait = 0.0
			if st_stage_time > 0.2 and st_wait == 0.0:
				st_wait = 1.0
				_tap("crouch")
			if st_stage_time > 0.6:
				var c_sleeps: bool = player.sleeping and player.in_bed
				player.wake()
				_record("crouch_key_at_bed_sleeps", c_sleeps, "at the bed, the crouch key (C / Ctrl) also puts him to sleep")
				_go(291)
		291:  # standing by the bed isn't enough; Q puts him to sleep in it
			if st_stage_time < 0.05:
				st_once = player_in_bed()
				st_wait = 0.0
				st_ctx["sleep"] = touch_context() == "sleep"
			if st_stage_time > 0.2 and st_wait == 0.0:
				st_wait = 1.0
				_tap("sleep_q")
			if st_stage_time > 0.6:
				_record("sleep_with_q", not st_once and player_in_bed() and player.zzz_count() > 0 and hud.sleep_label.visible,
					"just standing by the bed doesn't count; Q at the bed puts him to sleep in it (zzz's)")
				st_ctx["wake"] = touch_context() == "wake"
				var ctx_ok := true
				for k in ["drink", "talk", "pee", "sleep", "wake"]:
					if not st_ctx.get(k, false):
						ctx_ok = false
				_record("touch_action_button", ctx_ok,
					"the right-thumb ACTION button changes with the situation: DRINK at a bottle (used to drink one), TALK at her window, PEE behind a bush, SLEEP at the bed, WAKE when asleep %s" % str(st_ctx))
				st_once = false
				st_trouble_mark = float(grandma.checks)
				grandma.start_visit()
				_go(31)
		31:  # her dot on the map turns red as she heads upstairs; keep some trouble on the gauge
			if st_stage_time > 0.2 and not st_once:
				st_once = true
				_record("map_grandma_red", hud.map_grandma_upstairs and grandma.visiting,
					"grandma's dot on the map turned red when she started going upstairs")
			if float(grandma.checks) == st_trouble_mark and st_stage_time < 40.0:
				trouble = 0.6
			else:
				st_once = false
				_go(32)
		32:
			grandma.visit_timer = 1.0e9   # test: no more surprise bed checks from here on
			_record("grandma_check_in_bed_resets", player_in_bed() and trouble < 0.01 and grandma_reset_count >= 1,
				"grandma checked and found the figure asleep in bed: trouble went from 60%% to %.0f%%" % [trouble * 100.0])
			trouble = 0.5
			_go(33)
		33:  # trouble drains slowly: 1 unit (10%) every 4 seconds
			if st_stage_time >= 4.0:
				_record("trouble_drains", absf(trouble - 0.4) < 0.015,
					"trouble drained from 50%% to %.1f%% in 4 s (1 unit of 10 every 4 s)" % [trouble * 100.0])
				night_paused = false
				night_elapsed = T.NIGHT_LENGTH_S * 0.5
				_go(34)
		34:  # the night gauge fills over 3 minutes; you must be back in bed at sunrise to win
			if st_stage_time > 0.1 and not st_once:
				st_once = true
				_record("night_gauge", absf(hud.night - night_elapsed / T.NIGHT_LENGTH_S) < 0.01 and absf(hud.night - 0.5) < 0.01,
					"half way through the %.0f-minute night the gauge is %.0f%% from moon to sun" % [T.NIGHT_LENGTH_S / 60.0, hud.night * 100.0])
				night_elapsed = T.NIGHT_LENGTH_S - 0.4
			if st_stage_time > 1.0:
				_record("sunrise_win_in_bed", won and stayed_out and hud.day_label.visible and hud.night >= 1.0 and not caught
					and hud.day_label.text.begins_with("Sunrise!"),
					"asleep in his bed when the sun rose after 3 minutes: 'You made it back to your bed undetected - you win!'")
				st_once = false
				won = false
				night_elapsed = 0.0
				night_paused = true
				hud.day_label.visible = false
				player.caught = false
				_go(35)
		35:
			if st_stage_time > 0.3:
				player.wake()
				_place_player(30.0)
				night_elapsed = T.NIGHT_LENGTH_S - 0.4
				night_paused = false
				_go(36)
		36:  # out on the street at sunrise: no win
			if st_stage_time > 1.0:
				_record("sunrise_out_of_bed_loses", won and not stayed_out and hud.day_label.visible
					and not hud.day_label.text.begins_with("Sunrise!"),
					"out on the street when the sun came up: not back in bed, no win [won %s, in bed %s, shown %s, '%s']" % [str(won), str(stayed_out), str(hud.day_label.visible), hud.day_label.text.left(20)])
				won = false
				hud.day_label.visible = false
				night_paused = true
				night_elapsed = 0.0
				player.caught = false
				_place_player(T.FOUNTAIN_X_M - 1.0)
				trouble = 0.97
				_place_cop(T.FOUNTAIN_X_M + 1.0, -1.0)
				_go(30)
		30:  # trouble gauge full: caught
			if st_stage_time > 0.6:
				_record("caught_when_full", caught and player.caught and hud.caught_label.visible,
					"red trouble gauge reached 100%% when a policeman saw the figure: caught (press R to start again) [trouble %.2f, seen %s, lit %s, cop at %.1f m facing %d]" % [trouble, str(police_sees(police[0])), str(lit_outside()), police[0].position.x / m, int(police[0].facing)])
				_go(16)
		16:
			if true:
				var fxp: float = fountain.position.x
				var clear := true
				for b in boxes:
					if absf(b.position.x - fxp) < (T.FOUNTAIN_HALF_W_M + 0.3) * m + b.size.x / 2.0:
						clear = false
				var on_screen3: bool = int(fxp / T.SCREEN_W) == 2
				_record("fountain", on_screen3 and clear and fountain.anim_time > 1.0,
					"fountain at %.0f m on screen 3, %d water drops animating for %.1f s, no boxes on it: %s" % [fxp / m, fountain.drops_in_flight(), fountain.anim_time, str(clear)])
				_finish_self_test()
				return
	if st_time > 300.0:
		_record("timeout", false, "self-test did not finish in 300 s (stuck in step %d at x=%.1f m, %.2f m up)" % [st_state, px / m, h])
		_finish_self_test()


func _shadow_check() -> bool:
	for b in boxes:
		for c in b.get_children():
			if c is LightOccluder2D:
				return false
	_update_shadows()
	return shadow_segments.size() > 0


func _hang_on_trellis(feet_m: float) -> void:
	var tr: Rect2 = family_house.climb_rect_px()
	player.global_position = Vector2(tr.get_center().x, T.GROUND_Y - feet_m * T.PX_PER_M)
	player.velocity = Vector2.ZERO
	player._set_climbing(true)


func _splash_has(txt: String) -> bool:
	for c in splash.find_children("*", "Label", true, false):
		if c.text.contains(txt):
			return true
	return false


func _splash_has_goal() -> bool:
	return _splash_has("make it through the night without being detected")


func _touch(pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = get_viewport().get_final_transform() * pos   # game coordinates -> window
	e.pressed = down
	Input.parse_input_event(e)


func _click(pos: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = get_viewport().get_final_transform() * pos
	e.global_position = e.position
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(e)


# ---------------------------------------------------------------- settings (settings.json / live)

## Read settings.json (keys + values) and apply them.
func load_settings_file(path: String) -> int:
	if not FileAccess.file_exists(path):
		return 0
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return apply_settings_json(data)


func settings_has(key: String) -> bool:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://settings.json"))
	if data is Dictionary:
		for e in data.get("settings", []):
			if e is Dictionary and e.get("key", "") == key:
				return true
	return false


func apply_settings_json(data) -> int:
	var vals := {}
	if data is Dictionary and data.has("settings"):
		for entry in data["settings"]:
			if entry is Dictionary and entry.has("key") and entry.has("value"):
				vals[entry["key"]] = entry["value"]
	elif data is Dictionary:
		vals = data
	return apply_settings(vals)


## Change game settings (by key) - also while the game is running.
func apply_settings(vals: Dictionary) -> int:
	var tuning: Object = load("res://scripts/tuning.gd")
	var n := 0
	for k in vals:
		var cur = tuning.get(String(k))
		if cur == null or not (vals[k] is float or vals[k] is int):
			continue
		var v = vals[k]
		if cur is int:
			v = int(round(float(v)))
		else:
			v = float(v)
		tuning.set(String(k), v)
		n += 1
	if player:
		player.refresh_settings()
	if hud:
		hud.gauge.queue_redraw()
	settings_applied += n
	return n


## Web version: pick up settings from the page (settings.json beside the HTML, or the live
## Settings window) a few times a second.
func _poll_web_settings(delta: float) -> bool:
	if not OS.has_feature("web"):
		return false
	web_poll -= delta
	if web_poll > 0.0:
		return false
	web_poll = 0.25
	var s = JavaScriptBridge.eval("window.__takePendingSettings ? window.__takePendingSettings() : ''", true)
	if s is String and s != "":
		var n := apply_settings_json(JSON.parse_string(s))
		print("Settings applied: %d values" % n)
	return bool(JavaScriptBridge.eval("window.takeRestart?.()", true))


# ---------------------------------------------------------------- screen shape

## Portrait phones get a portrait-shaped view; landscape screens a landscape one. Either
## way the view stretches to fill the window ("expand"), then everything is laid out.
func _on_resize() -> void:
	var win := DisplayServer.window_get_size()
	var is_portrait := win.y > int(win.x * 1.05)
	get_tree().root.content_scale_size = Vector2i(720, 1280) if is_portrait else Vector2i(1280, 720)
	apply_layout(get_viewport().get_visible_rect().size)


## Lay out the camera, HUD, touch controls and title screen for a view of this size.
func apply_layout(view: Vector2) -> void:
	portrait = view.y > view.x
	if portrait:
		game_h = round(view.y * 0.56)              # the street on top, controls below
		zoom = game_h / T.SCREEN_H                  # the whole street height fills that part
	else:
		game_h = view.y
		zoom = view.y / T.SCREEN_H * T.LANDSCAPE_ZOOM   # a bit zoomed out: more street to see
	camera.zoom = Vector2(zoom, zoom)
	# put the bottom of the street (y = SCREEN_H) at the bottom of the street area
	cam_y = T.SCREEN_H - (game_h - view.y / 2.0) / zoom
	camera.position = Vector2(player.position.x, cam_y)
	camera.reset_smoothing()
	sky.size = view
	sky.queue_redraw()
	var web := OS.has_feature("web")
	hud.layout(view, portrait, game_h, 140.0 if web else 16.0, not portrait and not TouchScript.has_touch_screen())
	touch.layout(view, portrait, game_h)
	splash.layout(view)


## What the big touch ACTION button should do here.
func touch_context() -> String:
	if caught or won:
		return "restart"
	if player.sleeping:
		return "wake"
	var wh := window_house()
	if wh != null and wh.girl_in_view():
		return "talk"
	if player.can_drink() and nearest_bottle() != null:
		return "drink"
	if hidden_by_tree() and player.bladder > 0.0 and not player.collapsed:
		return "pee"
	if house.is_in_bedroom(player.global_position) and player.is_on_floor():
		return "sleep"
	return ""


func _place_player(x_m: float) -> void:
	player.global_position = Vector2(x_m * T.PX_PER_M, T.GROUND_Y)
	player.velocity = Vector2.ZERO


func _place_cop(x_m: float, facing: float) -> void:
	var cop: Node2D = police[0]
	cop.frozen = true
	cop.position.x = x_m * T.PX_PER_M
	cop.facing = facing
	cop.set_flashlight(cop.flashlight_on)


func _box_at(x_m: float) -> Node2D:
	for b in boxes:
		if absf(b.position.x / T.PX_PER_M - x_m) < 0.05:
			return b
	return boxes[0]


func _go(state: int) -> void:
	st_state = state
	st_stage_time = 0.0


func _finish_self_test() -> void:
	finished = true
	var path := _resolve(self_test_path)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"version": 1, "steps": st_results}, "  "))
		f.close()
	print("Self-test written to %s" % path)
	for r in st_results:
		print("  %s: %s - %s" % [r.step, "PASS" if r.passed else "FAIL", r.detail])
	get_tree().quit()


# ---------------------------------------------------------------- helpers

func _arg_value(flag: String) -> String:
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	for i in args.size():
		var a: String = args[i]
		if a == flag and i + 1 < args.size():
			return args[i + 1]
		if a.begins_with(flag + "="):
			return a.substr(flag.length() + 1)
	return ""


func _resolve(p: String) -> String:
	if p.is_absolute_path() and not p.begins_with("res://") and not p.begins_with("user://"):
		return p
	if p.begins_with("res://") or p.begins_with("user://"):
		return ProjectSettings.globalize_path(p)
	var base := OS.get_environment("PWD")
	if base == "":
		base = ProjectSettings.globalize_path("res://")
	return base.path_join(p)
