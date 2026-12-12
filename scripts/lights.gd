extends RefCounted
## Helpers that make 2D light shapes.


## A round light: bright and flat in the middle with a soft edge (strong contrast).
static func round_light(radius_px: float, color: Color, energy: float) -> PointLight2D:
	var gt := GradientTexture2D.new()
	gt.width = 256
	gt.height = 256
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(0, 0, 0, 0))
	g.add_point(0.55, Color(0.9, 0.9, 0.9, 0.9))
	g.add_point(0.8, Color(0.35, 0.35, 0.35, 0.35))
	gt.gradient = g
	var l := PointLight2D.new()
	l.texture = gt
	l.texture_scale = radius_px * 2.0 / 256.0
	l.color = color
	l.energy = energy
	return l


## A rectangular light that fills a room, with soft edges.
static func room_light(size_px: Vector2, color: Color, energy: float) -> PointLight2D:
	var scale := 4
	var w := int(size_px.x / scale)
	var h := int(size_px.y / scale)
	var edge := 5.0
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var d := float(mini(mini(x, w - 1 - x), mini(y, h - 1 - y)))
			var a := clampf(d / edge, 0.0, 1.0)
			img.set_pixel(x, y, Color(a, a, a, a))
	var l := PointLight2D.new()
	l.texture = ImageTexture.create_from_image(img)
	l.texture_scale = scale
	l.color = color
	l.energy = energy
	return l


## A flashlight beam pointing right (+x) from the light's position; rotate it to aim.
static func cone_light(range_px: float, half_angle_deg: float, color: Color, energy: float) -> PointLight2D:
	var scale := 4
	var r := int(range_px / scale)
	var size := r * 2
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half := deg_to_rad(half_angle_deg)
	for y in size:
		for x in size:
			var v := Vector2(x - r, y - r)
			var a := 0.0
			if v.x > 0.0:
				var ang := absf(atan2(v.y, v.x))
				var d := v.length() / r
				if ang < half and d < 1.0:
					a = pow(1.0 - d, 0.5) * clampf((half - ang) / (half * 0.35), 0.0, 1.0)
			img.set_pixel(x, y, Color(a, a, a, a))
	var l := PointLight2D.new()
	l.texture = ImageTexture.create_from_image(img)
	l.texture_scale = scale
	l.color = color
	l.energy = energy
	return l
