extends RefCounted
class_name ComicIcons
## Purely graphical, ZERO-TEXT comic icons and thought-bubble sprites
## generated procedurally as crisp ImageTextures.

static var _cache: Dictionary = {}

static func _draw_disc(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var x0 := maxi(0, int(floor(cx - r - 1.0)))
	var x1 := mini(img.get_width() - 1, int(ceil(cx + r + 1.0)))
	var y0 := maxi(0, int(floor(cy - r - 1.0)))
	var y1 := mini(img.get_height() - 1, int(ceil(cy + r + 1.0)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var d := Vector2(x - cx, y - cy).length()
			if d <= r:
				img.set_pixel(x, y, col)

static func _draw_line(img: Image, a: Vector2, b: Vector2, radius: float, col: Color) -> void:
	var steps := maxi(1, int(a.distance_to(b) * 1.5))
	for i in range(steps + 1):
		var p := a.lerp(b, float(i) / float(steps))
		_draw_disc(img, p.x, p.y, radius, col)

static func _draw_triangle(img: Image, p0: Vector2, p1: Vector2, p2: Vector2, col: Color) -> void:
	var minx := maxi(0, int(floor(minf(p0.x, minf(p1.x, p2.x)))))
	var maxx := mini(img.get_width() - 1, int(ceil(maxf(p0.x, maxf(p1.x, p2.x)))))
	var miny := maxi(0, int(floor(minf(p0.y, minf(p1.y, p2.y)))))
	var maxy := mini(img.get_height() - 1, int(ceil(maxf(p0.y, maxf(p1.y, p2.y)))))
	for y in range(miny, maxy + 1):
		for x in range(minx, maxx + 1):
			var p := Vector2(x, y)
			var d1 := (p.x - p1.x) * (p0.y - p1.y) - (p0.x - p1.x) * (p.y - p1.y)
			var d2 := (p.x - p2.x) * (p1.y - p2.y) - (p1.x - p2.x) * (p.y - p2.y)
			var d3 := (p.x - p0.x) * (p2.y - p0.y) - (p2.x - p0.x) * (p.y - p0.y)
			var has_neg := (d1 < 0.0) or (d2 < 0.0) or (d3 < 0.0)
			var has_pos := (d1 > 0.0) or (d2 > 0.0) or (d3 > 0.0)
			if not (has_neg and has_pos):
				img.set_pixel(x, y, col)

static func _make_bubble_base(bg: Color = Color(1.0, 0.99, 0.94, 0.96)) -> Image:
	var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var ink := Color(0.09, 0.07, 0.14, 1.0)
	# Comic speech/thought bubble outline + fill + tail
	_draw_triangle(img, Vector2(38, 76), Vector2(54, 76), Vector2(46, 92), ink)
	_draw_disc(img, 48, 44, 38, ink)
	_draw_triangle(img, Vector2(41, 74), Vector2(51, 74), Vector2(46, 86), bg)
	_draw_disc(img, 48, 44, 33, bg)
	return img

static func get_icon(kind: String) -> ImageTexture:
	if _cache.has(kind):
		return _cache[kind]
	var ink := Color(0.09, 0.07, 0.14, 1.0)
	var img: Image

	match kind:
		"heart":
			img = _make_bubble_base(Color(1.0, 0.94, 0.96, 0.97))
			var red := Color(0.96, 0.24, 0.42)
			_draw_disc(img, 39, 38, 12, ink)
			_draw_disc(img, 57, 38, 12, ink)
			_draw_triangle(img, Vector2(27, 42), Vector2(69, 42), Vector2(48, 66), ink)
			_draw_disc(img, 39, 38, 9.5, red)
			_draw_disc(img, 57, 38, 9.5, red)
			_draw_triangle(img, Vector2(30, 42), Vector2(66, 42), Vector2(48, 62), red)
			_draw_disc(img, 36, 35, 3.0, Color(1, 0.85, 0.9))
		"fish":
			img = _make_bubble_base(Color(0.94, 0.99, 1.0, 0.97))
			var blue := Color(0.24, 0.68, 0.94)
			# Tail fin
			_draw_triangle(img, Vector2(58, 44), Vector2(73, 30), Vector2(73, 58), ink)
			_draw_triangle(img, Vector2(60, 44), Vector2(70, 34), Vector2(70, 54), blue)
			# Body
			_draw_disc(img, 44, 44, 16, ink)
			_draw_disc(img, 44, 44, 13, blue)
			_draw_disc(img, 36, 41, 3.5, Color.WHITE)
			_draw_disc(img, 35, 41, 1.8, ink)
		"music":
			img = _make_bubble_base(Color(1.0, 0.98, 0.88, 0.97))
			var note_col := Color(0.95, 0.52, 0.16)
			_draw_line(img, Vector2(40, 26), Vector2(60, 22), 3.5, ink)
			_draw_line(img, Vector2(40, 26), Vector2(40, 54), 3.0, ink)
			_draw_line(img, Vector2(60, 22), Vector2(60, 50), 3.0, ink)
			_draw_disc(img, 35, 55, 7.0, ink)
			_draw_disc(img, 55, 51, 7.0, ink)
			_draw_disc(img, 35, 55, 4.5, note_col)
			_draw_disc(img, 55, 51, 4.5, note_col)
		"exclamation":
			img = _make_bubble_base(Color(1.0, 0.95, 0.72, 0.98))
			var accent := Color(0.96, 0.24, 0.18)
			_draw_line(img, Vector2(48, 22), Vector2(48, 47), 6.5, ink)
			_draw_line(img, Vector2(48, 23), Vector2(48, 46), 4.0, accent)
			_draw_disc(img, 48, 60, 6.2, ink)
			_draw_disc(img, 48, 60, 3.8, accent)
		"laser":
			img = _make_bubble_base(Color(1.0, 0.94, 0.94, 0.97))
			_draw_disc(img, 48, 44, 17, Color(1.0, 0.25, 0.25, 0.35))
			_draw_disc(img, 48, 44, 10, ink)
			_draw_disc(img, 48, 44, 7.5, Color(1.0, 0.15, 0.18))
			_draw_disc(img, 45, 41, 2.5, Color.WHITE)
		"paw":
			img = _make_bubble_base(Color(1.0, 0.97, 0.92, 0.97))
			var pad := Color(0.95, 0.56, 0.64)
			_draw_disc(img, 48, 52, 11, ink)
			_draw_disc(img, 48, 52, 8.5, pad)
			for toe in [Vector2(34, 38), Vector2(43, 31), Vector2(53, 31), Vector2(62, 38)]:
				_draw_disc(img, toe.x, toe.y, 6.0, ink)
				_draw_disc(img, toe.x, toe.y, 4.0, pad)
		"bolt":
			img = _make_bubble_base(Color(0.96, 1.0, 0.88, 0.97))
			var yel := Color(1.0, 0.84, 0.14)
			_draw_triangle(img, Vector2(52, 18), Vector2(33, 47), Vector2(50, 47), ink)
			_draw_triangle(img, Vector2(44, 68), Vector2(63, 41), Vector2(46, 41), ink)
			_draw_triangle(img, Vector2(50, 23), Vector2(37, 45), Vector2(49, 45), yel)
			_draw_triangle(img, Vector2(46, 63), Vector2(59, 43), Vector2(47, 43), yel)
		"sleep":
			img = _make_bubble_base(Color(0.90, 0.92, 1.0, 0.96))
			# Stylized crescent moon (zero letters!)
			_draw_disc(img, 48, 44, 17, ink)
			_draw_disc(img, 48, 44, 14, Color(0.98, 0.86, 0.36))
			_draw_disc(img, 55, 39, 12, Color(0.90, 0.92, 1.0))
		"mischief":
			img = _make_bubble_base(Color(1.0, 0.92, 0.80, 0.97))
			# Playful spiral swirl icon
			var sw := Color(0.92, 0.36, 0.18)
			var prev := Vector2(48, 44)
			for i in range(1, 36):
				var a := float(i) * 0.42
				var r := float(i) * 0.62
				var cur := Vector2(48.0 + cos(a) * r, 44.0 + sin(a) * r)
				_draw_line(img, prev, cur, 3.0, ink)
				_draw_line(img, prev, cur, 1.8, sw)
				prev = cur
		_:
			img = _make_bubble_base()
			_draw_disc(img, 48, 44, 10, ink)

	var tex := ImageTexture.create_from_image(img)
	_cache[kind] = tex
	return tex

static func get_sign_pictogram(kind: String, bg: Color, accent: Color) -> ImageTexture:
	var key := "sign_%s_%s" % [kind, accent.to_html()]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var ink := Color(0.08, 0.06, 0.14)
	img.fill(ink)
	img.fill_rect(Rect2i(3, 3, 58, 58), bg)
	match kind:
		"cafe_cup":
			img.fill_rect(Rect2i(16, 27, 27, 24), ink)
			img.fill_rect(Rect2i(19, 30, 21, 18), accent)
			_draw_disc(img, 45, 38, 7, ink)
			_draw_disc(img, 45, 38, 4, bg)
			for s in [22, 30, 37]:
				img.fill_rect(Rect2i(s, 14, 3, 10), Color.WHITE)
		"fish_shop":
			_draw_triangle(img, Vector2(40, 32), Vector2(54, 20), Vector2(54, 44), ink)
			_draw_triangle(img, Vector2(42, 32), Vector2(51, 24), Vector2(51, 40), accent)
			_draw_disc(img, 27, 32, 14, ink)
			_draw_disc(img, 27, 32, 11.5, accent)
			_draw_disc(img, 21, 29, 2.8, Color.WHITE)
			_draw_disc(img, 20.5, 29, 1.4, ink)
		"cat_mural":
			_draw_triangle(img, Vector2(15, 28), Vector2(18, 12), Vector2(28, 22), ink)
			_draw_triangle(img, Vector2(49, 28), Vector2(46, 12), Vector2(36, 22), ink)
			_draw_disc(img, 32, 35, 17, ink)
			_draw_disc(img, 32, 35, 14, accent)
			_draw_disc(img, 26, 33, 3.0, Color.WHITE)
			_draw_disc(img, 38, 33, 3.0, Color.WHITE)
			_draw_disc(img, 26, 33, 1.5, ink)
			_draw_disc(img, 38, 33, 1.5, ink)
			_draw_triangle(img, Vector2(30, 38), Vector2(34, 38), Vector2(32, 41), Color(1.0, 0.55, 0.65))
		"bolt_sign":
			_draw_triangle(img, Vector2(36, 9), Vector2(18, 34), Vector2(33, 34), ink)
			_draw_triangle(img, Vector2(28, 55), Vector2(46, 30), Vector2(31, 30), ink)
			_draw_triangle(img, Vector2(34, 13), Vector2(22, 32), Vector2(32, 32), accent)
			_draw_triangle(img, Vector2(30, 51), Vector2(42, 32), Vector2(32, 32), accent)
		_:
			_draw_disc(img, 32, 32, 14, accent)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
