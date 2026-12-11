extends Node3D
## Main entry scene tying together the Comic Sky & Lighting, Interconnected City,
## 6 Cat Rescue Puzzles, First-Person Alien Eyeball-Orb Player, and Zero-Text Comic HUD.

var city: CityBuilder
var puzzles: PuzzleDirector
var player: PlayerOrb
var hud: DiegeticHUD

func _ready() -> void:
	GameManager.reset_state()
	_setup_comic_environment()

	var cat_defs := PuzzleDirector.get_cat_definitions()

	city = CityBuilder.new()
	city.name = "CityBuilder"
	add_child(city)
	city.build_city(cat_defs)

	puzzles = PuzzleDirector.new()
	puzzles.name = "PuzzleDirector"
	add_child(puzzles)
	puzzles.build_puzzles(city, cat_defs)

	player = PlayerOrb.new()
	player.name = "PlayerOrb"
	player.position = Vector3(0.0, 0.95, 10.8)
	add_child(player)

	hud = DiegeticHUD.new()
	hud.name = "DiegeticHUD"
	add_child(hud)
	hud.bind_player(player)

	# Register existing cats in HUD (in case signals fired before HUD joined)
	for cid in GameManager.cat_order:
		hud._on_cat_registered(cid, GameManager.cats[cid]["color"])

func _setup_comic_environment() -> void:
	var is_web := OS.has_feature("web")
	# Stylized Warm Golden-Hour Comic Sun + Crisp Shadows
	var sun := DirectionalLight3D.new()
	sun.name = "ComicSun"
	sun.rotation_degrees = Vector3(-44.0, 34.0, 0.0)
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 0.78
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	if is_web:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 70.0
	else:
		sun.directional_shadow_max_distance = 110.0
	add_child(sun)

	# Cool comic fill light from opposite sky angle so shadow side stays vibrant!
	var fill := DirectionalLight3D.new()
	fill.name = "ComicFillLight"
	fill.rotation_degrees = Vector3(-28.0, -145.0, 0.0)
	fill.light_color = Color(0.58, 0.72, 0.98)
	fill.light_energy = 0.18
	fill.shadow_enabled = false
	add_child(fill)

	# WorldEnvironment with custom Comic Sky Shader
	var env_node := WorldEnvironment.new()
	env_node.name = "ComicWorldEnv"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/comic_sky.gdshader")
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.46, 0.50, 0.68)
	env.ambient_light_energy = 0.24
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.88
	env.glow_enabled = not is_web
	env.glow_intensity = 0.25
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.35
	env.fog_enabled = true
	env.fog_light_color = Color(0.84, 0.88, 0.98)
	env.fog_density = 0.0024
	env_node.environment = env
	add_child(env_node)
