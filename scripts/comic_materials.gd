extends Node
class_name ComicMaterials
## Shared factory for 3D comic cel-shaded materials and fast C++ fill_rect procedural textures.

static var _toon_shader: Shader = null
static var _outline_shader: Shader = null
static var _water_shader: Shader = null
static var _cable_shader: Shader = null
static var _tex_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}
static var _outline_cache: Dictionary = {}

static func _ensure_shaders() -> void:
	if _toon_shader == null:
		_toon_shader = load("res://shaders/toon_comic.gdshader")
	if _outline_shader == null:
		_outline_shader = load("res://shaders/comic_outline.gdshader")
	if _water_shader == null:
		_water_shader = load("res://shaders/comic_water.gdshader")
	if _cable_shader == null:
		_cable_shader = load("res://shaders/comic_cable.gdshader")

static func make_outline_pass(width: float = 0.022, color: Color = Color(0.08, 0.06, 0.13)) -> ShaderMaterial:
	_ensure_shaders()
	var key := "%.3f_%s" % [width, color.to_html()]
	if _outline_cache.has(key):
		return _outline_cache[key]
	var om := ShaderMaterial.new()
	om.shader = _outline_shader
	om.set_shader_parameter("outline_width", width)
	om.set_shader_parameter("outline_color", color)
	_outline_cache[key] = om
	return om

static func make_toon(
	color: Color,
	outline_width: float = 0.022,
	tex: Texture2D = null,
	uv_scale: Vector2 = Vector2.ONE,
	emission: Color = Color.BLACK,
	emission_energy: float = 0.0,
	halftone: float = 0.15,
	cache_key: String = "",
	triplanar: bool = false
) -> ShaderMaterial:
	_ensure_shaders()
	if cache_key != "" and _mat_cache.has(cache_key):
		return _mat_cache[cache_key]
	var mat := ShaderMaterial.new()
	mat.shader = _toon_shader
	mat.set_shader_parameter("albedo_color", color)
	mat.set_shader_parameter("halftone_strength", halftone)
	mat.set_shader_parameter("emission_color", emission)
	mat.set_shader_parameter("emission_energy", emission_energy)
	mat.set_shader_parameter("use_triplanar", triplanar)
	if tex != null:
		mat.set_shader_parameter("use_texture", true)
		mat.set_shader_parameter("albedo_texture", tex)
		mat.set_shader_parameter("uv_scale", uv_scale)
	else:
		mat.set_shader_parameter("use_texture", false)
	if outline_width > 0.001:
		mat.next_pass = make_outline_pass(outline_width)
	if cache_key != "":
		_mat_cache[cache_key] = mat
	return mat

static func make_glass(tint: Color = Color(0.72, 0.90, 1.0, 0.32)) -> StandardMaterial3D:
	var key := "glass_" + tint.to_html()
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.08
	mat.metallic = 0.15
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_cache[key] = mat
	return mat

static func make_mirror() -> StandardMaterial3D:
	if _mat_cache.has("mirror"):
		return _mat_cache["mirror"]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.84, 0.93, 0.98)
	mat.metallic = 0.92
	mat.roughness = 0.06
	_mat_cache["mirror"] = mat
	return mat

static func make_water() -> ShaderMaterial:
	_ensure_shaders()
	var mat := ShaderMaterial.new()
	mat.shader = _water_shader
	return mat

static func make_cable(on_color: Color) -> ShaderMaterial:
	_ensure_shaders()
	var mat := ShaderMaterial.new()
	mat.shader = _cable_shader
	mat.set_shader_parameter("on_color", on_color)
	mat.set_shader_parameter("powered", 0.0)
	return mat

# --- Ultra-Fast C++ fill_rect Procedural Comic Textures (instant in WebAssembly!) ---

static func get_brick_texture(base: Color, mortar: Color, key: String) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(mortar)
	var rows := 4
	var cols := 2
	var rh := 16
	var cw := 32
	var rng := RandomNumberGenerator.new()
	rng.seed = key.hash()
	for r in range(rows):
		var offset := 16 if (r % 2 == 1) else 0
		for c in range(cols + 1):
			var shade := rng.randf_range(0.90, 1.08)
			var bcol := Color(clampf(base.r * shade, 0, 1), clampf(base.g * shade, 0, 1), clampf(base.b * shade, 0, 1), 1.0)
			var x0 := c * cw - offset
			var y0 := r * rh + 1
			if x0 + 1 >= 0 and x0 + cw - 2 <= 64:
				img.fill_rect(Rect2i(x0 + 1, y0, cw - 2, rh - 2), bcol)
			else:
				# Wrap edge brick cleanly
				var rx0 := posmod(x0 + 1, 64)
				var w1 := mini(cw - 2, 64 - rx0)
				img.fill_rect(Rect2i(rx0, y0, w1, rh - 2), bcol)
				if w1 < cw - 2:
					img.fill_rect(Rect2i(0, y0, (cw - 2) - w1, rh - 2), bcol)
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

static func get_cobble_texture() -> ImageTexture:
	if _tex_cache.has("cobble"):
		return _tex_cache["cobble"]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.28, 0.27, 0.34))
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for row in range(4):
		var shift := 8 if row % 2 == 1 else 0
		for col in range(4):
			var v := rng.randf_range(0.70, 0.86)
			var stone := Color(v * 0.96, v * 0.92, v * 0.88)
			var sx := posmod(col * 16 + shift, 64)
			var sy := row * 16
			img.fill_rect(Rect2i(sx + 1, sy + 1, mini(14, 63 - sx), 14), stone)
	var tex := ImageTexture.create_from_image(img)
	_tex_cache["cobble"] = tex
	return tex

static func get_stripe_texture(c1: Color, c2: Color, key: String) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for i in range(4):
		img.fill_rect(Rect2i(i * 16, 0, 16, 64), c1 if i % 2 == 0 else c2)
		img.fill_rect(Rect2i(i * 16, 0, 1, 64), Color(0.12, 0.10, 0.18))
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

static func get_wood_texture() -> ImageTexture:
	if _tex_cache.has("wood"):
		return _tex_cache["wood"]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 901
	for p in range(4):
		var shade := rng.randf_range(0.88, 1.06)
		var base := Color(0.72 * shade, 0.48 * shade, 0.28 * shade)
		img.fill_rect(Rect2i(0, p * 16, 64, 16), base)
		img.fill_rect(Rect2i(0, p * 16, 64, 1), Color(0.24, 0.15, 0.10))
	var tex := ImageTexture.create_from_image(img)
	_tex_cache["wood"] = tex
	return tex

static func get_asphalt_texture() -> ImageTexture:
	if _tex_cache.has("asphalt"):
		return _tex_cache["asphalt"]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.28, 0.29, 0.35))
	img.fill_rect(Rect2i(30, 4, 4, 24), Color(0.96, 0.82, 0.28))
	img.fill_rect(Rect2i(30, 36, 4, 24), Color(0.96, 0.82, 0.28))
	var tex := ImageTexture.create_from_image(img)
	_tex_cache["asphalt"] = tex
	return tex

static func get_tile_texture(c1: Color, c2: Color, key: String) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.18, 0.16, 0.25))
	for ty in range(4):
		for tx in range(4):
			var col := c1 if (tx + ty) % 2 == 0 else c2
			img.fill_rect(Rect2i(tx * 16 + 1, ty * 16 + 1, 14, 14), col)
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex
