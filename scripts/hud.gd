extends CanvasLayer
## On-screen information. Top left: controls. Top right (no text, only pictures):
##  - a map strip of the street with dots for grandma (red when she heads upstairs), the two
##    policemen and you,
##  - the night gauge (moon to sun, 3 minutes until daylight, which wins the game),
##  - the red "in the light" dot,
##  - the yellow bladder gauge and the red trouble gauge.
## Centre: sleep / too-full / caught / daylight messages.

const T := preload("res://scripts/tuning.gd")

const PANEL_W := 280.0
var panel_x := T.SCREEN_W - 300.0

var help: Label
var sleep_label: Label
var collapse_label: Label
var caught_label: Label
var replay_hint := "Press R to play again"
var win_label: Label
var day_label: Label

var minimap: Control
var night_gauge: Control
var light_dot: Control
var gauge: Control
var trouble_gauge: Control
var icons: Control
var green_gauge: Control
var green := 0.0
var love_label: Label

var light_on := false
var bladder := 0.0
var gauge_marker := 1.0 / 3.0
var trouble := 0.0
var night := 0.0
var beers_drunk := 0
var bottles_left := 0

# map: positions as fractions of the level
var map_player := 0.0
var map_grandma := 0.0
var map_grandma_upstairs := false
var map_police: Array = []
var map_tv_on := false
var map_houses: Array = []        # [x0 frac, x1 frac, girl light on, dad light on]


func update_houses(houses: Array) -> void:
	map_houses = houses
	minimap.queue_redraw()


func _ready() -> void:
	layer = 10
	help = _label(Vector2(16, 10), Vector2(950, 30), 18, HORIZONTAL_ALIGNMENT_LEFT)
	help.text = "Walk: A / D or arrows    Run: Shift    Drink: X    Talk: T    Pee: P (behind a bush)    Sleep: Q or crouch (at your bed)"
	sleep_label = _label(Vector2(0, 62), Vector2(T.SCREEN_W, 40), 28, HORIZONTAL_ALIGNMENT_CENTER)
	sleep_label.text = "Zzz...  press Q (or walk) to get up"
	sleep_label.add_theme_color_override("font_color", Color(0.80, 0.88, 1.0))
	sleep_label.visible = false          # sleeping was removed
	win_label = _label(Vector2(0, 200), Vector2(T.SCREEN_W, 60), 44, HORIZONTAL_ALIGNMENT_CENTER)
	win_label.text = "You made it to the end of the street!"
	win_label.visible = false
	collapse_label = _label(Vector2(0, 100), Vector2(T.SCREEN_W, 40), 28, HORIZONTAL_ALIGNMENT_CENTER)
	collapse_label.text = "Too full to stand up!  Wait for the gauge to drop..."
	collapse_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.35))
	collapse_label.visible = false
	caught_label = _label(Vector2(0, 230), Vector2(T.SCREEN_W, 120), 40, HORIZONTAL_ALIGNMENT_CENTER)
	caught_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.30))
	caught_label.visible = false
	day_label = _label(Vector2(0, 230), Vector2(T.SCREEN_W, 120), 44, HORIZONTAL_ALIGNMENT_CENTER)
	day_label.text = "Daylight!  You made it through the night - you win!\nPress R to play again"
	day_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40))
	day_label.visible = false

	minimap = _panel(Vector2(panel_x, 16), Vector2(PANEL_W, 14), _draw_minimap)
	night_gauge = _panel(Vector2(panel_x + 22, 40), Vector2(PANEL_W - 44, 18), _draw_night)
	light_dot = _panel(Vector2(T.SCREEN_W - 44, 64), Vector2(24, 24), _draw_dot)
	light_dot.visible = false          # the "in the light" dot was removed (person)
	gauge = _panel(Vector2(panel_x + 26, 72), Vector2(PANEL_W - 26, 14), _draw_gauge)
	trouble_gauge = _panel(Vector2(panel_x + 26, 96), Vector2(PANEL_W - 26, 14), _draw_trouble)
	green_gauge = _panel(Vector2(panel_x + 26, 120), Vector2(PANEL_W - 26, 14), _draw_green)
	icons = _panel(Vector2(panel_x, 40), Vector2(PANEL_W, 130), _draw_icons)
	love_label = _label(Vector2(0, 230), Vector2(T.SCREEN_W, 120), 44, HORIZONTAL_ALIGNMENT_CENTER)
	love_label.text = "She likes you!  You win!\nPress R to play again"
	love_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.55))
	love_label.visible = false


func _panel(pos: Vector2, sz: Vector2, fn: Callable) -> Control:
	var c := Control.new()
	c.position = pos
	c.size = sz
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(fn)
	add_child(c)
	return c


func _label(pos: Vector2, sz: Vector2, font_size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = sz
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(0.96, 0.95, 0.88))
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.14, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l


# ---------------------------------------------------------------- setters (called by main)

func update_map(player_x: float, grandma_x: float, grandma_upstairs: bool, police_xs: Array, tv_on: bool = false) -> void:
	map_tv_on = tv_on
	map_player = clampf(player_x / T.LEVEL_W, 0.0, 1.0)
	map_grandma = clampf(grandma_x / T.LEVEL_W, 0.0, 1.0)
	map_grandma_upstairs = grandma_upstairs
	map_police = police_xs.map(func(x): return clampf(x / T.LEVEL_W, 0.0, 1.0))
	minimap.queue_redraw()


func set_night(progress: float, is_day: bool, stayed_out: bool = true) -> void:
	night = clampf(progress, 0.0, 1.0)
	if is_day:
		var result := "Sunrise!  You're asleep in your bed, undetected - you win!" if stayed_out \
			else "Sunrise... and you're not asleep in your bed!  Busted.\nGet into bed before the sun comes up."
		day_label.text = result + "\n" + replay_hint
	icons.queue_redraw()
	day_label.visible = is_day
	night_gauge.queue_redraw()


func show_win(on: bool) -> void:
	win_label.visible = on


## Place everything for a screen of size `view`. In portrait the street is the top `game_h`.
func layout(view: Vector2, portrait: bool, game_h: float, help_left: float, show_help: bool) -> void:
	panel_x = (view.x - 280.0) / 2.0 if not show_help else view.x - 300.0
	minimap.position = Vector2(panel_x, 16)
	night_gauge.position = Vector2(panel_x + 22, 40)
	gauge.position = Vector2(panel_x + 26, 72)
	trouble_gauge.position = Vector2(panel_x + 26, 96)
	green_gauge.position = Vector2(panel_x + 26, 120)
	icons.position = Vector2(panel_x, 40)
	help.position = Vector2(help_left, 10)
	help.size = Vector2(maxf(panel_x - help_left - 20.0, 200.0), 60)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.visible = show_help
	var mid := game_h * 0.38
	for l in [sleep_label, collapse_label]:
		l.position = Vector2(20, 150)
		l.size = Vector2(view.x - 40, 80)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l in [caught_label, day_label, win_label, love_label]:
		l.position = Vector2(20, maxf(mid, 150.0))
		l.size = Vector2(view.x - 40, 200)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 34 if portrait else 44)


func show_sleep(on: bool) -> void:
	sleep_label.visible = on


func set_light(on: bool) -> void:
	if on != light_on:
		light_on = on
		light_dot.queue_redraw()


func set_bladder(level: float, wobble_from: float, collapsed: bool) -> void:
	if absf(level - bladder) > 0.0005 or collapsed != collapse_label.visible:
		bladder = level
		gauge_marker = wobble_from
		collapse_label.visible = collapsed
		gauge.queue_redraw()


func set_trouble(level: float, is_caught: bool) -> void:
	if is_caught:
		caught_label.text = "CAUGHT!  You're in big trouble.\n" + replay_hint
	caught_label.visible = is_caught
	if absf(level - trouble) > 0.0005:
		trouble = level
		trouble_gauge.queue_redraw()


func set_green(level: float, won: bool) -> void:
	love_label.visible = won
	if absf(level - green) > 0.0005:
		green = level
		green_gauge.queue_redraw()


func _draw_green() -> void:
	var r := Rect2(Vector2.ZERO, green_gauge.size)
	green_gauge.draw_rect(r, BG)
	green_gauge.draw_rect(Rect2(r.position, Vector2(r.size.x * green, r.size.y)), Color(0.20, 0.85, 0.30))
	green_gauge.draw_rect(r, OUTLINE, false, 2.0)


func set_beers(drunk: int, left: int) -> void:
	beers_drunk = drunk
	bottles_left = left


## Is there any text in the top-right corner? (self-test)
func top_right_has_text() -> bool:
	for c in get_children():
		if c is Label and c.visible and c.text != "" and c.position.x + c.size.x > panel_x and c.position.y < 160 \
				and c.position.x > T.SCREEN_W * 0.5:
			return true
	return false


# ---------------------------------------------------------------- drawing

const OUTLINE := Color(0.95, 0.95, 0.88)
const BG := Color(0.08, 0.08, 0.14, 0.85)


func _draw_minimap() -> void:
	var r := Rect2(Vector2.ZERO, minimap.size)
	minimap.draw_rect(r, BG)
	# the house at the left end
	var house_w := (T.HOUSE_X1 + T.HOUSE_WALL) * T.PX_PER_M / T.LEVEL_W * r.size.x
	# grandma's house: bright yellow, blue while her TV is on
	minimap.draw_rect(Rect2(0, 0, house_w, r.size.y), Color(0.25, 0.50, 1.0) if map_tv_on else Color(1.0, 0.88, 0.15))
	# the street houses: left half = daughter's light, right half = dad's light
	for hs in map_houses:
		var ax: float = float(hs[0]) * r.size.x
		var bx: float = float(hs[1]) * r.size.x
		var mid := (ax + bx) / 2.0
		minimap.draw_rect(Rect2(ax, 2, mid - ax - 1, r.size.y - 4), Color(1.0, 0.85, 0.35) if hs[2] else Color(0.25, 0.25, 0.32))
		minimap.draw_rect(Rect2(mid + 1, 2, bx - mid - 1, r.size.y - 4), Color(1.0, 0.60, 0.25) if hs[3] else Color(0.25, 0.25, 0.32))
	minimap.draw_rect(r, OUTLINE, false, 2.0)
	var cy := r.size.y / 2.0
	# police: blue dots
	for px in map_police:
		minimap.draw_circle(Vector2(px * r.size.x, cy), 5.5, Color(0.30, 0.55, 1.0))
		minimap.draw_arc(Vector2(px * r.size.x, cy), 5.5, 0, TAU, 16, Color(0.02, 0.04, 0.12), 1.5, true)
	# grandma: pink dot, red while she is going upstairs
	var gcol := Color(1.0, 0.12, 0.10) if map_grandma_upstairs else Color(1.0, 0.65, 0.85)
	minimap.draw_circle(Vector2(map_grandma * r.size.x, cy), 5.5, gcol)
	minimap.draw_arc(Vector2(map_grandma * r.size.x, cy), 5.5, 0, TAU, 16, Color(0.02, 0.04, 0.12), 1.5, true)
	# you: a small white marker
	var mx := map_player * r.size.x
	minimap.draw_colored_polygon(PackedVector2Array([Vector2(mx - 4, -4), Vector2(mx + 4, -4), Vector2(mx, 3)]), Color(1, 1, 1))


func _draw_night() -> void:
	var r := Rect2(Vector2.ZERO, night_gauge.size)
	# the night still to come: light blue so it stands out
	night_gauge.draw_rect(r, Color(0.42, 0.66, 1.0))
	# the night gone: from blue through to dawn gold, filling from the moon toward the sun
	var steps := 24
	var fill_w := r.size.x * night
	for i in steps:
		var x0 := r.size.x * float(i) / steps
		if x0 >= fill_w:
			break
		var w := minf(r.size.x / steps + 1.0, fill_w - x0)
		var t := float(i) / (steps - 1)
		night_gauge.draw_rect(Rect2(x0, 0, w, r.size.y), Color(0.20, 0.32, 0.80).lerp(Color(1.0, 0.96, 0.62), t))
	# "now" marker
	night_gauge.draw_line(Vector2(fill_w, -3), Vector2(fill_w, r.size.y + 3), Color(1, 1, 1), 3.0)
	night_gauge.draw_rect(r, OUTLINE, false, 2.0)


func _draw_icons() -> void:
	# Moon (left) and sun (right) at the ends of the night gauge
	var moon := Vector2(10, 9)
	icons.draw_circle(moon, 7.0, Color(0.95, 0.94, 0.80))
	icons.draw_circle(moon + Vector2(3, -2), 6.0, Color(0.08, 0.08, 0.14))
	var sun := Vector2(PANEL_W - 10, 9)
	var sun_col := Color(1.0, 0.85, 0.25) if night >= 1.0 else Color(0.85, 0.65, 0.25)
	icons.draw_circle(sun, 5.5, sun_col)
	for i in 8:
		var a := TAU * i / 8.0
		icons.draw_line(sun + Vector2(cos(a), sin(a)) * 7.0, sun + Vector2(cos(a), sin(a)) * 10.0, sun_col, 2.0)
	# Bottle icon by the bladder gauge
	var b := Vector2(10, 39)
	icons.draw_rect(Rect2(b + Vector2(-4, -4), Vector2(8, 11)), Color(0.75, 0.45, 0.15))
	icons.draw_rect(Rect2(b + Vector2(-1.5, -9), Vector2(3, 5)), Color(0.75, 0.45, 0.15))
	icons.draw_rect(Rect2(b + Vector2(-4, -1), Vector2(8, 4)), Color(1.0, 0.92, 0.60))
	# Heart icon by the green gauge
	var hc := Vector2(10, 87)
	icons.draw_circle(hc + Vector2(-3, -1), 4.0, Color(0.35, 0.95, 0.40))
	icons.draw_circle(hc + Vector2(3, -1), 4.0, Color(0.35, 0.95, 0.40))
	icons.draw_colored_polygon(PackedVector2Array([hc + Vector2(-7, 0), hc + Vector2(7, 0), hc + Vector2(0, 8)]), Color(0.35, 0.95, 0.40))
	# Police-light icon by the trouble gauge
	var s := Vector2(10, 63)
	icons.draw_colored_polygon(PackedVector2Array([s + Vector2(-7, 6), s + Vector2(7, 6), s + Vector2(5, -2), s + Vector2(-5, -2)]), Color(0.9, 0.12, 0.10))
	icons.draw_circle(s + Vector2(0, -2), 5.0, Color(0.95, 0.20, 0.15))
	icons.draw_circle(s + Vector2(-1.5, -3.5), 1.6, Color(1.0, 0.8, 0.8))


func _draw_dot() -> void:
	var c := light_dot.size / 2.0
	if light_on:
		for i in 5:
			light_dot.draw_circle(c, 18.0 - i * 2.0, Color(1.0, 0.2, 0.15, 0.10))
		light_dot.draw_circle(c, 9.0, Color(1.0, 0.18, 0.12))
		light_dot.draw_circle(c + Vector2(-3, -3), 3.0, Color(1.0, 0.75, 0.70))
	else:
		light_dot.draw_circle(c, 9.0, Color(0.30, 0.06, 0.06))
	light_dot.draw_arc(c, 9.0, 0, TAU, 24, Color(0.05, 0.05, 0.10), 2.0, true)


func _draw_gauge() -> void:
	var r := Rect2(Vector2.ZERO, gauge.size)
	gauge.draw_rect(r, BG)
	var col := Color(1.0, 0.86, 0.15) if bladder < 0.999 else Color(1.0, 0.65, 0.10)
	gauge.draw_rect(Rect2(r.position, Vector2(r.size.x * bladder, r.size.y)), col)
	# one notch per beer, and a red mark where walking gets hard
	for i in range(1, T.BEERS_TO_FILL):
		var x := r.size.x * float(i) / T.BEERS_TO_FILL
		gauge.draw_line(Vector2(x, 0), Vector2(x, r.size.y), Color(0.05, 0.05, 0.10, 0.5), 1.0)
	var wx := r.size.x * gauge_marker
	gauge.draw_line(Vector2(wx, -3), Vector2(wx, r.size.y + 3), Color(1.0, 0.3, 0.2), 2.0)
	gauge.draw_rect(r, OUTLINE, false, 2.0)


func _draw_trouble() -> void:
	var r := Rect2(Vector2.ZERO, trouble_gauge.size)
	trouble_gauge.draw_rect(r, BG)
	trouble_gauge.draw_rect(Rect2(r.position, Vector2(r.size.x * trouble, r.size.y)), Color(0.92, 0.12, 0.10))
	# 10 units; one drains away every 2 seconds
	for i in range(1, T.TROUBLE_UNITS):
		var x := r.size.x * float(i) / T.TROUBLE_UNITS
		trouble_gauge.draw_line(Vector2(x, 0), Vector2(x, r.size.y), Color(0.05, 0.05, 0.10, 0.5), 1.0)
	trouble_gauge.draw_rect(r, OUTLINE, false, 2.0)
