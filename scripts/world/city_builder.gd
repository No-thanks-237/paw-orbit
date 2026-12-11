extends Node3D
class_name CityBuilder
## Constructs the complete, interconnected multi-layered 3D Comic City ("Meowtown District"):
## 1. Central Sanctuary Plaza & Main Street (Y = 0)
## 2. Cozy Cat Café Interior, Wall Mirror & 2nd-Floor Glass Storage Loft (Y = 0 -> 4.2 -> 8.4)
## 3. Fish Market, Alley Storage Shed & Construction Courtyard (Y = 0 -> 3.6)
## 4. Rooftop District, Apartments, Greenhouse & Sky-Conservatory Tower (Y = 8.4 -> 12.2)
## 5. Underground Sewer Canals, Storm Culvert Ramp, Manhole & Pump Room (Y = -5.0 -> 0)

var sewer_water_node: MeshInstance3D
var sewer_water_y: float = -3.15
var sanctuary_positions: Array[Vector3] = []

# Shared Comic Architecture Palette
var _mat_asphalt: Material
var _mat_cobble: Material
var _mat_sidewalk: Material
var _mat_brick_warm: Material
var _mat_brick_cream: Material
var _mat_brick_teal: Material
var _mat_brick_sewer: Material
var _mat_roof_slate: Material
var _mat_wood_floor: Material
var _mat_cafe_tile: Material
var _mat_metal_dark: Material
var _mat_metal_red: Material
var _mat_glass: Material
var _mat_concrete: Material

func build_city(cat_defs: Array[Dictionary]) -> void:
	_init_materials()
	_build_ground_and_plaza(cat_defs)
	_build_cat_cafe_and_loft()
	_build_fish_market_and_shed()
	_build_construction_courtyard()
	_build_north_apartments_rooftops_and_tower()
	_build_underground_sewer_network()
	_build_surrounding_comic_skyline()

func _init_materials() -> void:
	_mat_asphalt = ComicMaterials.make_toon(Color(0.76, 0.78, 0.86), 0.0, ComicMaterials.get_asphalt_texture(), Vector2(0.18, 0.18), Color.BLACK, 0.0, 0.16, "", true)
	_mat_cobble = ComicMaterials.make_toon(Color(0.94, 0.88, 0.80), 0.0, ComicMaterials.get_cobble_texture(), Vector2(0.38, 0.38), Color.BLACK, 0.0, 0.16, "", true)
	_mat_sidewalk = ComicMaterials.make_toon(Color(0.86, 0.84, 0.80), 0.018, ComicMaterials.get_tile_texture(Color(0.88, 0.86, 0.82), Color(0.82, 0.80, 0.76), "sidewalk"), Vector2(0.4, 0.4), Color.BLACK, 0.0, 0.14, "", true)
	_mat_brick_warm = ComicMaterials.make_toon(Color.WHITE, 0.024, ComicMaterials.get_brick_texture(Color(0.88, 0.44, 0.30), Color(0.92, 0.86, 0.78), "brick_warm"), Vector2(0.32, 0.32), Color.BLACK, 0.0, 0.16, "", true)
	_mat_brick_cream = ComicMaterials.make_toon(Color.WHITE, 0.024, ComicMaterials.get_brick_texture(Color(0.94, 0.82, 0.58), Color(0.78, 0.68, 0.54), "brick_cream"), Vector2(0.32, 0.32), Color.BLACK, 0.0, 0.16, "", true)
	_mat_brick_teal = ComicMaterials.make_toon(Color.WHITE, 0.024, ComicMaterials.get_brick_texture(Color(0.28, 0.66, 0.70), Color(0.18, 0.38, 0.44), "brick_teal"), Vector2(0.32, 0.32), Color.BLACK, 0.0, 0.16, "", true)
	_mat_brick_sewer = ComicMaterials.make_toon(Color.WHITE, 0.020, ComicMaterials.get_brick_texture(Color(0.30, 0.42, 0.40), Color(0.14, 0.20, 0.22), "brick_sewer"), Vector2(0.35, 0.35), Color.BLACK, 0.0, 0.18, "", true)
	_mat_roof_slate = ComicMaterials.make_toon(Color(0.38, 0.40, 0.52), 0.022, ComicMaterials.get_tile_texture(Color(0.42, 0.44, 0.56), Color(0.36, 0.38, 0.50), "roof"), Vector2(0.35, 0.35), Color.BLACK, 0.0, 0.16, "", true)
	_mat_wood_floor = ComicMaterials.make_toon(Color.WHITE, 0.016, ComicMaterials.get_wood_texture(), Vector2(0.38, 0.38), Color.BLACK, 0.0, 0.14, "", true)
	_mat_cafe_tile = ComicMaterials.make_toon(Color.WHITE, 0.0, ComicMaterials.get_tile_texture(Color(0.95, 0.90, 0.80), Color(0.86, 0.70, 0.56), "cafe_tile"), Vector2(0.45, 0.45), Color.BLACK, 0.0, 0.14, "", true)
	_mat_metal_dark = ComicMaterials.make_toon(Color(0.22, 0.24, 0.34), 0.020)
	_mat_metal_red = ComicMaterials.make_toon(Color(0.88, 0.28, 0.24), 0.022)
	_mat_glass = ComicMaterials.make_glass(Color(0.62, 0.86, 0.98, 0.32))
	_mat_concrete = ComicMaterials.make_toon(Color(0.68, 0.68, 0.74), 0.020)

func _build_ground_and_plaza(cat_defs: Array[Dictionary]) -> void:
	var g := Node3D.new()
	g.name = "GroundAndPlaza"
	add_child(g)

	# Ground slabs tiled cleanly around TWO open portals into the underground sewer:
	# Portal A: Storm Culvert Ramp Opening at X ∈ [10, 22], Z ∈ [10, 15]
	# Portal B: Plaza Manhole Shaft at X ∈ [5.5, 7.5], Z ∈ [5.5, 7.5]
	# Build thick ground deck (Y = -0.5..0.0) in crisp rectangular patches leaving exact holes!
	# North & Center-West Slab: X ∈ [-36, +36], Z ∈ [-36, +5.5]
	WorldProps.add_solid_box(g, Vector3(0.0, -0.25, -15.25), Vector3(72.0, 0.5, 41.5), _mat_asphalt)
	# Mid-Strip West of Manhole: X ∈ [-36, +5.5], Z ∈ [5.5, 10.0]
	WorldProps.add_solid_box(g, Vector3(-15.25, -0.25, 7.75), Vector3(41.5, 0.5, 4.5), _mat_asphalt)
	# Mid-Strip East of Manhole: X ∈ [7.5, +36], Z ∈ [5.5, 10.0]
	WorldProps.add_solid_box(g, Vector3(21.75, -0.25, 7.75), Vector3(28.5, 0.5, 4.5), _mat_asphalt)
	# South-West of Culvert Ramp: X ∈ [-36, +10.0], Z ∈ [10.0, 15.0]
	WorldProps.add_solid_box(g, Vector3(-13.0, -0.25, 12.5), Vector3(46.0, 0.5, 5.0), _mat_asphalt)
	# South-East of Culvert Ramp: X ∈ [22.0, +36], Z ∈ [10.0, 15.0]
	WorldProps.add_solid_box(g, Vector3(29.0, -0.25, 12.5), Vector3(14.0, 0.5, 5.0), _mat_asphalt)
	# Far South Slab: X ∈ [-36, +36], Z ∈ [15.0, +36]
	WorldProps.add_solid_box(g, Vector3(0.0, -0.25, 25.5), Vector3(72.0, 0.5, 21.0), _mat_asphalt)

	# Raised Cobblestone Central Plaza (visual carpet slightly above asphalt around fountain)
	WorldProps.add_visual_box(g, Vector3(0.0, 0.015, -1.0), Vector3(18.0, 0.03, 12.5), _mat_cobble)

	# Central Sanctuary Fountain with 6 glowing cat cushions
	sanctuary_positions = WorldProps.add_sanctuary_fountain(g, Vector3(0.0, 0.0, -1.0), cat_defs)

	# Manhole rim & comic warning ring around (6.5, 0.0, 6.5)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.05
	tm.outer_radius = 1.25
	rim.mesh = tm
	rim.position = Vector3(6.5, 0.06, 6.5)
	rim.material_override = ComicMaterials.make_toon(Color(0.96, 0.78, 0.18), 0.02)
	g.add_child(rim)
	# Manhole cover resting pushed slightly to the side!
	var lid := MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 1.0
	lm.bottom_radius = 1.0
	lm.height = 0.14
	lid.mesh = lm
	lid.position = Vector3(8.5, 0.07, 6.5)
	lid.material_override = _mat_metal_dark
	g.add_child(lid)

	# Street Dressing around Plaza
	for lp in [Vector3(-8.5, 0, 7.5), Vector3(8.5, 0, -9.0), Vector3(-8.5, 0, -9.0), Vector3(9.5, 0, 15.5)]:
		WorldProps.add_streetlamp(g, lp)
	for tp in [Vector3(-8.0, 0, 4.5), Vector3(8.2, 0, -5.5), Vector3(-7.5, 0, -7.5), Vector3(-4.0, 0, 14.5)]:
		WorldProps.add_comic_tree(g, tp, randf_range(0.92, 1.15))

	WorldProps.add_bench(g, Vector3(-5.8, 0, -1.0), PI * 0.5)
	WorldProps.add_bench(g, Vector3(5.8, 0, -1.0), -PI * 0.5)
	WorldProps.add_bench(g, Vector3(-4.6, 0, 6.6), 0.25)

	# Stylized Comic Delivery Van parked near South Street
	WorldProps.add_comic_van(g, Vector3(-13.5, 0.0, 17.5), deg_to_rad(72.0), Color(0.28, 0.78, 0.90))
	WorldProps.add_comic_van(g, Vector3(22.5, 0.0, 19.5), deg_to_rad(-18.0), Color(0.96, 0.64, 0.24))

	# Cozy Café Patio Bistro Tables (outside café)
	for tz in [-4.5, 6.2]:
		var table_top := ComicMaterials.make_toon(Color(0.98, 0.95, 0.88), 0.018)
		WorldProps.add_solid_box(g, Vector3(-8.4, 0.82, tz), Vector3(1.25, 0.12, 1.25), table_top)
		WorldProps.add_solid_box(g, Vector3(-8.4, 0.40, tz), Vector3(0.18, 0.80, 0.18), _mat_metal_dark)

func _build_cat_cafe_and_loft() -> void:
	# West Building: X ∈ [-24, -10], Z ∈ [-8, +10]
	# Ground floor Y = 0..4.2 | 2nd floor loft Y = 4.2..8.4 | Roof Y = 8.4
	var c := Node3D.new()
	c.name = "CozyCatCafe"
	add_child(c)

	# Warm Checkered Interior Floor
	WorldProps.add_visual_box(c, Vector3(-17.0, 0.02, 1.0), Vector3(13.6, 0.04, 17.6), _mat_cafe_tile)

	# Outer Walls (Ground + 2nd Floor = height 8.4m)
	# West Back Wall (solid X = -24)
	WorldProps.add_solid_box(c, Vector3(-24.0, 4.2, 1.0), Vector3(0.5, 8.4, 18.5), _mat_brick_warm)
	# South Wall (Z = +10)
	WorldProps.add_solid_box(c, Vector3(-17.0, 4.2, 10.0), Vector3(14.5, 8.4, 0.5), _mat_brick_warm)
	# North Wall (Z = -8) — with open balcony doorway on 2nd floor (X = -22..-19, Y = 4.2..7.0) to Fire Escape!
	WorldProps.add_solid_box(c, Vector3(-17.0, 2.1, -8.0), Vector3(14.5, 4.2, 0.5), _mat_brick_warm)
	WorldProps.add_solid_box(c, Vector3(-14.5, 6.3, -8.0), Vector3(9.5, 4.2, 0.5), _mat_brick_warm)
	WorldProps.add_solid_box(c, Vector3(-23.0, 6.3, -8.0), Vector3(2.2, 4.2, 0.5), _mat_brick_warm)
	WorldProps.add_solid_box(c, Vector3(-20.5, 7.8, -8.0), Vector3(3.2, 1.2, 0.5), _mat_brick_warm)

	# East Storefront Wall (X = -10):
	# Open wide Café Entrance Door at Z ∈ [0.2, 3.6], Y ∈ [0, 3.2]
	WorldProps.add_solid_box(c, Vector3(-10.0, 2.1, -3.9), Vector3(0.5, 4.2, 8.2), _mat_brick_warm)
	WorldProps.add_solid_box(c, Vector3(-10.0, 2.1, 6.8), Vector3(0.5, 4.2, 6.4), _mat_brick_warm)
	WorldProps.add_solid_box(c, Vector3(-10.0, 3.7, 1.9), Vector3(0.5, 1.0, 3.6), _mat_brick_warm)
	# 2nd Floor East Wall overlooking Plaza with big panoramic glass window!
	WorldProps.add_solid_box(c, Vector3(-10.0, 4.7, 1.0), Vector3(0.5, 1.0, 18.2), _mat_brick_cream)
	WorldProps.add_solid_box(c, Vector3(-10.0, 7.8, 1.0), Vector3(0.5, 1.2, 18.2), _mat_brick_cream)
	WorldProps.add_solid_box(c, Vector3(-10.0, 6.2, -5.5), Vector3(0.5, 2.2, 5.0), _mat_brick_cream)
	WorldProps.add_solid_box(c, Vector3(-10.0, 6.2, 7.5), Vector3(0.5, 2.2, 5.0), _mat_brick_cream)
	WorldProps.add_visual_box(c, Vector3(-10.0, 6.2, 1.0), Vector3(0.14, 2.2, 8.2), _mat_glass)

	# Striped Red & Cream Café Awning + Zero-Text Coffee Cup & Cat Mural Signs!
	WorldProps.add_striped_awning(c, Vector3(-8.8, 3.6, 1.8), Vector3(2.4, 0.18, 9.2), Color(0.95, 0.28, 0.28), Color(1.0, 0.96, 0.88), "awning_cafe", Vector3(0, 0, -22))
	WorldProps.add_pictogram_sign(c, Vector3(-9.5, 5.2, 6.5), Vector2(2.2, 2.2), "cafe_cup", Color(0.22, 0.16, 0.32), Color(1.0, 0.78, 0.28), PI * 0.5)
	WorldProps.add_pictogram_sign(c, Vector3(-9.5, 2.4, -4.2), Vector2(2.4, 2.4), "cat_mural", Color(1.0, 0.94, 0.82), Color(0.96, 0.54, 0.22), PI * 0.5)

	# Café Interior Furniture: Serving Counter (with space behind for Battery Cell!)
	WorldProps.add_solid_box(c, Vector3(-16.5, 0.55, 5.5), Vector3(5.8, 1.1, 1.1), _mat_wood_floor)
	WorldProps.add_solid_box(c, Vector3(-19.5, 0.55, 7.5), Vector3(1.1, 1.1, 3.2), _mat_wood_floor)
	# Wall Mirror inside Café (West-South wall at X=-23.6, Z=2.0) + warm interior lamp
	WorldProps.add_visual_box(c, Vector3(-23.6, 1.8, 2.0), Vector3(0.12, 2.4, 3.2), ComicMaterials.make_mirror())
	WorldProps.add_visual_box(c, Vector3(-23.65, 1.8, 2.0), Vector3(0.16, 2.65, 3.45), ComicMaterials.make_toon(Color(0.95, 0.75, 0.28), 0.018))
	var cafe_light := OmniLight3D.new()
	cafe_light.position = Vector3(-16.5, 3.5, 2.0)
	cafe_light.light_color = Color(1.0, 0.90, 0.72)
	cafe_light.light_energy = 1.6
	cafe_light.omni_range = 15.0
	c.add_child(cafe_light)

	# 2nd Floor Slab (Y = 4.2) with stairwell opening along North-West side (X ∈ [-23.5, -14.0], Z ∈ [-7.5, -4.5])
	WorldProps.add_solid_box(c, Vector3(-17.0, 4.05, 2.75), Vector3(13.6, 0.3, 14.5), _mat_wood_floor)
	WorldProps.add_solid_box(c, Vector3(-12.0, 4.05, -6.0), Vector3(3.8, 0.3, 3.6), _mat_wood_floor)
	# Smooth Interior Ramp Staircase from Ground (-13.5, 0.0, -6.0) up to 2nd Floor (-22.0, 4.2, -6.0)!
	WorldProps.add_ramp(c, Vector3(-13.2, 0.0, -6.0), Vector3(-21.8, 4.2, -6.0), 2.8, _mat_wood_floor)
	# Landing platform at top of interior ramp so you can turn smoothly onto the 2nd floor!
	WorldProps.add_solid_box(c, Vector3(-22.6, 4.05, -6.0), Vector3(2.4, 0.3, 3.6), _mat_wood_floor)

	# 2nd Floor Glass-Walled Storage Room (X ∈ [-23.5, -15.2], Z ∈ [2.2, 9.6]) — Shadow's Room!
	# North Wall of storage room (Z = 2.2):
	# - Large transparent Glass Window (X = -22.5..-17.5, Y = 4.2..7.8) so you can SEE Shadow & shine Laser Eye inside!
	# - Small upper Cat-Vent Tunnel at X = -16.4, Y = 5.0..5.75 (0.85m wide x 0.75m tall -> passable by tucked alien orb!)
	# - Doorway opening on East Wall (X = -15.2, Z = 5.2..7.4, Y = 4.2..7.0) sealed by PoweredDoor!
	WorldProps.add_solid_box(c, Vector3(-20.0, 4.55, 2.2), Vector3(7.4, 0.70, 0.28), _mat_brick_cream) # low window sill
	WorldProps.add_solid_box(c, Vector3(-20.0, 7.6, 2.2), Vector3(7.4, 1.4, 0.28), _mat_brick_cream) # window lintel
	WorldProps.add_solid_box(c, Vector3(-20.0, 6.0, 2.2), Vector3(7.2, 2.2, 0.14), _mat_glass) # physical glass (blocks movement, passes laser ray? Wait: make glass non-colliding with laser or low sill/gap!)
	# Make a crisp horizontal laser slot gap or use layer 1 so laser shines cleanly through glass?
	# Even better: give glass collision_layer = 32 so player/cats collide with glass, while _laser_ray (mask 1|4|16) passes RIGHT THROUGH glass!!
	var glass_pane := c.get_child(c.get_child_count() - 1) as StaticBody3D
	if glass_pane:
		glass_pane.collision_layer = 32 # Solid to player/cats if we include 32? Wait: simpler -> leave a clear open window slot at Y=5.6..7.0 or solid waist wall + glass bars!
	# Let's add slim iron window bars & keep the middle pane visual-only (with solid bottom sill + solid top lintel) so the laser ray shines effortlessly through the window into Shadow's room while keeping Shadow inside!
	if glass_pane:
		glass_pane.queue_free()
	WorldProps.add_visual_box(c, Vector3(-20.0, 6.0, 2.2), Vector3(7.2, 2.2, 0.08), _mat_glass)
	for bx in [-22.6, -21.0, -19.4, -17.8]:
		WorldProps.add_solid_box(c, Vector3(bx, 6.0, 2.2), Vector3(0.10, 2.2, 0.18), _mat_metal_dark)

	# Vent wall section (X = -16.8..-15.2, Z = 2.2): leaves a tucked-orb vent hole at Y = 4.2..5.05!
	WorldProps.add_solid_box(c, Vector3(-16.0, 6.7, 2.2), Vector3(1.6, 3.3, 0.28), _mat_brick_cream)
	# Decorative comic vent frame around the low cat-vent
	WorldProps.add_visual_box(c, Vector3(-16.0, 5.05, 2.2), Vector3(1.3, 0.14, 0.36), _mat_metal_red)

	# East Wall of storage room (X = -15.2, Z = 2.2..9.8) leaving doorway at Z = 4.8..7.2
	WorldProps.add_solid_box(c, Vector3(-15.2, 6.3, 3.5), Vector3(0.32, 4.2, 2.6), _mat_brick_cream)
	WorldProps.add_solid_box(c, Vector3(-15.2, 6.3, 8.5), Vector3(0.32, 4.2, 2.6), _mat_brick_cream)
	WorldProps.add_solid_box(c, Vector3(-15.2, 7.7, 6.0), Vector3(0.32, 1.4, 2.5), _mat_brick_cream)

	var loft_light := OmniLight3D.new()
	loft_light.position = Vector3(-17.0, 7.6, 4.5)
	loft_light.light_color = Color(1.0, 0.94, 0.80)
	loft_light.light_energy = 1.4
	loft_light.omni_range = 14.0
	c.add_child(loft_light)

	# Café Roof Slab (Y = 8.4) + Rooftop Parapet Walls
	WorldProps.add_solid_box(c, Vector3(-17.0, 8.25, 1.0), Vector3(14.6, 0.32, 18.6), _mat_roof_slate)
	WorldProps.add_solid_box(c, Vector3(-24.0, 8.95, 1.0), Vector3(0.4, 1.1, 18.4), _mat_brick_warm)
	WorldProps.add_solid_box(c, Vector3(-17.0, 8.95, 10.0), Vector3(14.4, 1.1, 0.4), _mat_brick_warm)
	WorldProps.add_solid_box(c, Vector3(-10.0, 8.95, 1.0), Vector3(0.4, 1.1, 18.4), _mat_brick_warm)
	# North parapet has an opening (X = -19..-14) toward the Apartment Roof plank bridge!
	WorldProps.add_solid_box(c, Vector3(-21.8, 8.95, -8.0), Vector3(4.8, 1.1, 0.4), _mat_brick_warm)
	WorldProps.add_solid_box(c, Vector3(-12.0, 8.95, -8.0), Vector3(4.2, 1.1, 0.4), _mat_brick_warm)

	# Exterior Red Fire Escape connecting 2nd Floor North Door (-20.5, 4.2, -8.8) -> Café Roof (-22.2, 8.4, -4.0)!
	WorldProps.add_solid_box(c, Vector3(-20.5, 4.05, -9.2), Vector3(4.2, 0.25, 2.4), _mat_metal_red)
	WorldProps.add_solid_box(c, Vector3(-25.4, 6.2, -9.2), Vector3(2.8, 0.25, 2.4), _mat_metal_red)
	WorldProps.add_ramp(c, Vector3(-21.8, 4.2, -9.2), Vector3(-24.6, 6.3, -9.2), 1.9, _mat_metal_red)
	WorldProps.add_ramp(c, Vector3(-25.4, 6.3, -8.0), Vector3(-25.4, 8.4, -2.5), 2.1, _mat_metal_red)
	WorldProps.add_solid_box(c, Vector3(-24.6, 8.25, -1.6), Vector3(3.2, 0.28, 2.2), _mat_metal_red)

func _build_fish_market_and_shed() -> void:
	# East Plaza Side: Fish Market Stall + Alley Storage Shed (Marmalade's Puzzle)
	var m := Node3D.new()
	m.name = "FishMarketAndShed"
	add_child(m)

	# Fish Market Stall at (13.5, 0.0, -5.5)
	WorldProps.add_solid_box(m, Vector3(13.5, 0.52, -5.5), Vector3(4.2, 1.04, 1.6), _mat_wood_floor)
	# Ice tray on top
	WorldProps.add_visual_box(m, Vector3(13.5, 1.08, -5.5), Vector3(3.8, 0.14, 1.25), ComicMaterials.make_toon(Color(0.84, 0.96, 1.0), 0.015))
	# Stall corner posts + blue-and-white striped awning
	for sx in [11.6, 15.4]:
		for sz in [-6.2, -4.8]:
			WorldProps.add_solid_box(m, Vector3(sx, 1.65, sz), Vector3(0.16, 3.3, 0.16), _mat_wood_floor)
	WorldProps.add_striped_awning(m, Vector3(13.5, 3.35, -5.5), Vector3(4.8, 0.18, 2.6), Color(0.20, 0.62, 0.94), Color(0.98, 0.98, 0.96), "awning_fish", Vector3(14, 0, 0))
	WorldProps.add_pictogram_sign(m, Vector3(13.5, 4.15, -6.2), Vector2(2.2, 1.6), "fish_shop", Color(0.16, 0.24, 0.38), Color(0.32, 0.84, 1.0), 0.0)

	# Alley Storage Shed / Marmalade's Enclosure: X ∈ [15, 22], Z ∈ [-1, +5]
	WorldProps.add_solid_box(m, Vector3(22.0, 1.75, 2.0), Vector3(0.4, 3.5, 6.4), _mat_brick_teal) # East wall
	WorldProps.add_solid_box(m, Vector3(18.5, 1.75, -1.0), Vector3(7.2, 3.5, 0.4), _mat_brick_teal) # North wall
	WorldProps.add_solid_box(m, Vector3(18.5, 1.75, 5.0), Vector3(7.2, 3.5, 0.4), _mat_brick_teal) # South wall
	WorldProps.add_solid_box(m, Vector3(18.5, 3.65, 2.0), Vector3(7.6, 0.32, 6.8), _mat_roof_slate) # Shed roof
	# West wall (X = 15) has doorway opening at Z ∈ [0.6, 3.4] sealed by Marmalade's Barred PoweredDoor!
	WorldProps.add_solid_box(m, Vector3(15.0, 1.75, -0.2), Vector3(0.4, 3.5, 1.6), _mat_brick_teal)
	WorldProps.add_solid_box(m, Vector3(15.0, 1.75, 4.2), Vector3(0.4, 3.5, 1.6), _mat_brick_teal)
	WorldProps.add_solid_box(m, Vector3(15.0, 3.15, 2.0), Vector3(0.4, 0.7, 2.9), _mat_brick_teal)

	# Elevated Dumpster / Platform next to shed at (18.5, 1.05, -2.4) holding Marmalade's Lever!
	# Player can stack/push a crate nearby or hop from the fish stall to pull it!
	WorldProps.add_solid_box(m, Vector3(18.5, 1.0, -2.5), Vector3(2.8, 2.0, 1.8), ComicMaterials.make_toon(Color(0.24, 0.62, 0.44), 0.024))
	# Stepping crate/bin beside the dumpster
	WorldProps.add_solid_box(m, Vector3(16.4, 0.48, -2.5), Vector3(1.1, 0.96, 1.2), _mat_concrete)

func _build_construction_courtyard() -> void:
	# North-East Construction Courtyard: X ∈ [11, 28], Z ∈ [-27, -10]
	var cy := Node3D.new()
	cy.name = "ConstructionCourtyard"
	add_child(cy)

	# Courtyard perimeter fence walls (open entry on South-West X = 11..15, Z = -10)
	WorldProps.add_solid_box(cy, Vector3(28.0, 2.2, -18.5), Vector3(0.5, 4.4, 17.5), _mat_concrete)
	WorldProps.add_solid_box(cy, Vector3(19.5, 2.2, -27.0), Vector3(17.5, 4.4, 0.5), _mat_concrete)
	WorldProps.add_solid_box(cy, Vector3(22.5, 1.6, -10.0), Vector3(11.5, 3.2, 0.4), _mat_concrete)

	# Yellow-and-black comic construction hazard sign (bolt pictogram)
	WorldProps.add_pictogram_sign(cy, Vector3(17.2, 2.4, -9.7), Vector2(1.8, 1.8), "bolt_sign", Color(0.98, 0.80, 0.16), Color(0.14, 0.12, 0.18), 0.0)

	# Scaffolding Deck (Y = 3.6) along North wall for Luna's Crane Lever!
	WorldProps.add_solid_box(cy, Vector3(15.2, 3.45, -24.2), Vector3(5.6, 0.30, 3.2), _mat_wood_floor)
	for px in [12.7, 17.7]:
		for pz in [-25.5, -22.9]:
			WorldProps.add_solid_box(cy, Vector3(px, 1.75, pz), Vector3(0.24, 3.5, 0.24), _mat_metal_red)
	# Smooth ramp up onto scaffolding from (12.6, 0.0, -15.5) -> (12.6, 3.6, -22.6)
	WorldProps.add_ramp(cy, Vector3(12.6, 0.0, -15.5), Vector3(12.6, 3.6, -22.6), 2.1, _mat_wood_floor)

	# Luna's Barred Construction Pen: X ∈ [21.5, 27.5], Z ∈ [-25.5, -19.5]
	WorldProps.add_solid_box(cy, Vector3(24.5, 1.8, -19.5), Vector3(6.2, 3.6, 0.35), _mat_metal_dark)
	WorldProps.add_solid_box(cy, Vector3(24.5, 3.7, -22.5), Vector3(6.4, 0.28, 6.4), _mat_metal_dark)
	# West wall of pen (X = 21.5) leaves doorway at Z ∈ [-24.0, -21.2] for Luna's PoweredDoor!
	WorldProps.add_solid_box(cy, Vector3(21.5, 1.8, -24.8), Vector3(0.35, 3.6, 1.5), _mat_metal_dark)
	WorldProps.add_solid_box(cy, Vector3(21.5, 1.8, -20.3), Vector3(0.35, 3.6, 1.6), _mat_metal_dark)

func _build_north_apartments_rooftops_and_tower() -> void:
	var r := Node3D.new()
	r.name = "NorthApartmentsAndRooftops"
	add_child(r)

	# --- Apartment Building A (North-West: X ∈ [-22, -10], Z ∈ [-24, -12], Roof Y = 8.4) ---
	# Solid colorful comic apartment block with windows & balconies!
	WorldProps.add_solid_box(r, Vector3(-16.0, 4.2, -18.0), Vector3(12.0, 8.4, 12.0), _mat_brick_cream)
	for wx in [-19.0, -13.0]:
		for wy in [2.4, 5.8]:
			WorldProps.add_window_facade(r, Vector3(wx, wy, -11.95), Vector2(1.7, 1.8), 0.0, wy > 4.0)
	# AC units on South face as charming detail & alternate stepping ledges!
	WorldProps.add_ac_unit(r, Vector3(-16.0, 2.2, -11.4), 0.0)
	WorldProps.add_ac_unit(r, Vector3(-13.2, 4.6, -11.4), 0.0)

	# 2nd-Floor Apartment Balcony Nook (East side of Apt A, X ∈ [-10, -6.2], Z ∈ [-16, -11.5], Y = 4.2)
	# Holds the Blue-Cable Switch for Nimbus's Conservatory!
	# Reached via exterior AC/stairs ramp from Plaza/Alley OR tiny cat-vent from the balcony railing!
	WorldProps.add_solid_box(r, Vector3(-8.1, 4.05, -13.75), Vector3(3.8, 0.30, 4.5), _mat_concrete)
	WorldProps.add_ramp(r, Vector3(-8.2, 0.0, -9.8), Vector3(-8.2, 4.2, -11.6), 1.9, _mat_metal_red)
	# Glass/iron partition creating a narrow cat-vent alcove (passable by tucked orb or Shadow!)
	WorldProps.add_solid_box(r, Vector3(-8.1, 6.2, -13.2), Vector3(3.8, 2.5, 0.26), _mat_brick_cream) # leaves 0.85m vent gap at Y=4.2..5.0!
	WorldProps.add_visual_box(r, Vector3(-8.1, 4.98, -13.2), Vector3(1.5, 0.14, 0.34), ComicMaterials.make_toon(Color(0.24, 0.64, 1.0), 0.015))

	# Roof parapet on Apartment A (leaving openings on South for plank bridge & East for CounterweightBridge!)
	WorldProps.add_solid_box(r, Vector3(-21.8, 8.95, -18.0), Vector3(0.4, 1.1, 12.0), _mat_brick_cream)
	WorldProps.add_solid_box(r, Vector3(-16.0, 8.95, -23.8), Vector3(12.0, 1.1, 0.4), _mat_brick_cream)

	# --- Central North Tower & Rooftop Greenhouse (X ∈ [-4, +9], Z ∈ [-25, -12]) ---
	# Lower building block (Y = 0..8.4)
	WorldProps.add_solid_box(r, Vector3(2.5, 4.2, -18.5), Vector3(13.0, 8.4, 13.0), _mat_brick_teal)
	for wx in [-1.5, 2.5, 6.5]:
		for wy in [2.4, 5.8]:
			WorldProps.add_window_facade(r, Vector3(wx, wy, -11.95), Vector2(1.7, 1.8), 0.0, true)
	WorldProps.add_pictogram_sign(r, Vector3(2.5, 4.4, -11.8), Vector2(2.6, 2.6), "cat_mural", Color(0.16, 0.22, 0.34), Color(0.98, 0.72, 0.26), 0.0)

	# Cozy Open Rooftop Greenhouse at (1.5, 8.4, -15.5) — Mochi's Perch!
	var gh_frame := ComicMaterials.make_toon(Color(0.96, 0.96, 0.94), 0.018)
	for gx in [-1.0, 4.0]:
		for gz in [-17.5, -13.5]:
			WorldProps.add_solid_box(r, Vector3(gx, 9.8, gz), Vector3(0.22, 2.8, 0.22), gh_frame)
	WorldProps.add_visual_box(r, Vector3(1.5, 11.2, -15.5), Vector3(5.4, 0.16, 4.4), _mat_glass)
	# Warm greenhouse planter bed
	WorldProps.add_solid_box(r, Vector3(1.5, 8.7, -16.8), Vector3(4.2, 0.6, 0.9), ComicMaterials.make_toon(Color(0.78, 0.44, 0.30), 0.018))

	# Upper Sky-Conservatory Deck (Y = 12.2) sitting on the northern half of the Central Tower!
	WorldProps.add_solid_box(r, Vector3(1.5, 12.05, -21.5), Vector3(11.6, 0.32, 7.6), _mat_roof_slate)
	# Support pillars under upper deck
	for sx in [-3.8, 6.8]:
		for sz in [-24.8, -18.2]:
			WorldProps.add_solid_box(r, Vector3(sx, 10.2, sz), Vector3(0.55, 3.6, 0.55), _mat_concrete)
	# Wide Rooftop Ramp climbing smoothly from Greenhouse Deck (7.4, 8.4, -13.2) -> Upper Conservatory Deck (7.4, 12.2, -19.5)!
	WorldProps.add_ramp(r, Vector3(7.4, 8.4, -13.2), Vector3(7.4, 12.2, -19.8), 2.3, _mat_metal_red)
	WorldProps.add_solid_box(r, Vector3(7.4, 12.05, -21.2), Vector3(2.5, 0.32, 3.0), _mat_roof_slate)

	# Glass Sky-Conservatory Vault (X ∈ [-4.0, +2.6], Z ∈ [-24.8, -18.6], Y = 12.2..15.6) — Nimbus's Sanctuary!
	WorldProps.add_solid_box(r, Vector3(-4.0, 13.9, -21.7), Vector3(0.25, 3.4, 6.2), _mat_glass)
	WorldProps.add_solid_box(r, Vector3(-0.7, 13.9, -24.8), Vector3(6.8, 3.4, 0.25), _mat_glass)
	WorldProps.add_solid_box(r, Vector3(-0.7, 13.9, -18.6), Vector3(6.8, 3.4, 0.25), _mat_glass)
	WorldProps.add_solid_box(r, Vector3(-0.7, 15.65, -21.7), Vector3(7.0, 0.25, 6.6), _mat_glass)
	# Golden trim beams around Conservatory
	var gold := ComicMaterials.make_toon(Color(0.98, 0.78, 0.28), 0.022)
	for cx in [-4.0, 2.6]:
		for cz in [-24.8, -18.6]:
			WorldProps.add_solid_box(r, Vector3(cx, 13.9, cz), Vector3(0.32, 3.5, 0.32), gold)
	# East wall of conservatory (X = 2.6) leaves doorway at Z ∈ [-23.0, -20.4] for Nimbus's 3-Cable PoweredDoor!
	WorldProps.add_solid_box(r, Vector3(2.6, 13.9, -24.0), Vector3(0.28, 3.4, 1.6), _mat_glass)
	WorldProps.add_solid_box(r, Vector3(2.6, 13.9, -19.4), Vector3(0.28, 3.4, 1.6), _mat_glass)

	# Water Tower Landmark on far West-North roof edge!
	var wt := Node3D.new()
	wt.position = Vector3(-19.5, 8.4, -21.2)
	r.add_child(wt)
	for lx in [-0.9, 0.9]:
		for lz in [-0.9, 0.9]:
			WorldProps.add_solid_box(wt, Vector3(lx, 1.4, lz), Vector3(0.22, 2.8, 0.22), _mat_metal_dark)
	var tank := MeshInstance3D.new()
	var tcm := CylinderMesh.new()
	tcm.top_radius = 1.45
	tcm.bottom_radius = 1.45
	tcm.height = 2.6
	tank.mesh = tcm
	tank.position = Vector3(0, 4.1, 0)
	tank.material_override = _mat_wood_floor
	wt.add_child(tank)
	var cone := MeshInstance3D.new()
	var ccm := CylinderMesh.new()
	ccm.top_radius = 0.08
	ccm.bottom_radius = 1.75
	ccm.height = 1.2
	cone.mesh = ccm
	cone.position = Vector3(0, 5.95, 0)
	cone.material_override = _mat_metal_red
	wt.add_child(cone)

func _build_underground_sewer_network() -> void:
	# Subterranean Sewers: Floor Y = -5.0, Ceiling Y = -0.5, X ∈ [-8, +22], Z ∈ [2, +18]
	var s := Node3D.new()
	s.name = "UndergroundSewers"
	add_child(s)

	# Sewer Floor Slab (Y = -5.0)
	WorldProps.add_solid_box(s, Vector3(7.0, -5.25, 10.0), Vector3(32.0, 0.5, 18.0), _mat_brick_sewer)
	# Perimeter Underground Walls (Y = -5.0..-0.2)
	WorldProps.add_solid_box(s, Vector3(-8.5, -2.6, 10.0), Vector3(0.6, 5.2, 18.5), _mat_brick_sewer) # West wall
	WorldProps.add_solid_box(s, Vector3(22.5, -2.6, 10.0), Vector3(0.6, 5.2, 18.5), _mat_brick_sewer) # East wall
	WorldProps.add_solid_box(s, Vector3(7.0, -2.6, 1.5), Vector3(31.5, 5.2, 0.6), _mat_brick_sewer) # North wall
	WorldProps.add_solid_box(s, Vector3(7.0, -2.6, 18.5), Vector3(31.5, 5.2, 0.6), _mat_brick_sewer) # South wall

	# Wide Storm Culvert Ramp descending smoothly from Street East Alley (21.5, 0.0, 12.5) -> Sewer Floor (11.0, -5.0, 12.5)!
	WorldProps.add_ramp(s, Vector3(21.5, 0.0, 12.5), Vector3(11.0, -5.0, 12.5), 4.6, _mat_concrete)
	# Side parapet rails around the street-level storm culvert opening so it looks like real civic infrastructure!
	WorldProps.add_solid_box(s, Vector3(16.0, 0.55, 9.8), Vector3(12.2, 1.1, 0.35), _mat_concrete)
	WorldProps.add_solid_box(s, Vector3(16.0, 0.55, 15.2), Vector3(12.2, 1.1, 0.35), _mat_concrete)

	# Raised Dry Sewer Walkways:
	# 1. East Valve Walkway (X ∈ [7.5, 11.5], Z ∈ [13.5, 17.8], Top Y = -3.6) — holds Red Drain Valve!
	WorldProps.add_solid_box(s, Vector3(9.5, -4.3, 15.6), Vector3(4.2, 1.4, 4.4), _mat_concrete)
	WorldProps.add_ramp(s, Vector3(12.2, -5.0, 15.6), Vector3(11.4, -3.6, 15.6), 2.4, _mat_concrete)

	# 2. Central Dry Stone Island (X ∈ [-2.5, +2.5], Z ∈ [10.0, 15.0], Top Y = -3.8) — Biscuit's Island!
	WorldProps.add_solid_box(s, Vector3(0.0, -4.4, 12.5), Vector3(5.0, 1.2, 5.0), _mat_cobble)
	# Low stone stepping ramp on East side of Biscuit's Island (submerged until water drains!)
	WorldProps.add_ramp(s, Vector3(4.2, -5.0, 12.5), Vector3(2.4, -3.8, 12.5), 2.4, _mat_cobble)

	# 3. North-East Deep Pump Room Alcove (X ∈ [12.0, 21.5], Z ∈ [2.2, 8.0], Floor Y = -4.6)
	# Holds Yellow Generator Valve for Nimbus's Sky-Conservatory!
	WorldProps.add_solid_box(s, Vector3(16.8, -4.8, 5.0), Vector3(9.6, 0.4, 5.8), _mat_concrete)

	# 4. Manhole Drop Landing & Ramp below Plaza Manhole (6.5, -5.0, 6.5)
	WorldProps.add_solid_box(s, Vector3(6.5, -4.2, 6.5), Vector3(3.2, 1.6, 3.2), _mat_concrete)
	WorldProps.add_ramp(s, Vector3(8.0, -3.4, 6.5), Vector3(10.8, -5.0, 6.5), 2.2, _mat_concrete)

	# Decorative Comic Sewer Pipes & Glowing Lanterns
	var copper := ComicMaterials.make_toon(Color(0.76, 0.46, 0.28), 0.018)
	for pz in [2.6, 17.4]:
		var pipe := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.42
		pm.bottom_radius = 0.42
		pm.height = 28.0
		pipe.mesh = pm
		pipe.rotation_degrees = Vector3(0, 0, 90)
		pipe.position = Vector3(7.0, -1.6, pz)
		pipe.material_override = copper
		s.add_child(pipe)

	for lx in [-3.0, 5.5, 14.5]:
		var lantern := OmniLight3D.new()
		lantern.position = Vector3(lx, -1.5, 10.5)
		lantern.light_color = Color(0.68, 0.98, 0.88)
		lantern.light_energy = 1.65
		lantern.omni_range = 14.0
		s.add_child(lantern)

		var bulb := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.22
		bm.height = 0.44
		bulb.mesh = bm
		bulb.position = lantern.position
		bulb.material_override = ComicMaterials.make_toon(Color(0.76, 1.0, 0.90), 0.012, null, Vector2.ONE, Color(0.42, 0.96, 0.80), 2.4)
		s.add_child(bulb)

	# Animated Stylized Comic Water Surface (smoothly drains when Red Valve is turned!)
	sewer_water_node = MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(30.0, 16.5)
	wm.subdivide_width = 24
	wm.subdivide_depth = 16
	sewer_water_node.mesh = wm
	sewer_water_node.position = Vector3(7.0, sewer_water_y, 10.0)
	sewer_water_node.material_override = ComicMaterials.make_water()
	s.add_child(sewer_water_node)

func set_sewer_water_level(target_y: float) -> void:
	sewer_water_y = target_y
	SoundSynth.play_sfx("water", 0.95, -2.0)
	if is_instance_valid(sewer_water_node):
		var tw := create_tween()
		tw.tween_property(sewer_water_node, "position:y", target_y, 1.6).set_ease(Tween.EASE_IN_OUT)

func get_sewer_water_y(world_pos: Vector3) -> float:
	if world_pos.y < -0.5 and world_pos.x > -9.0 and world_pos.x < 23.0 and world_pos.z > 1.0 and world_pos.z < 19.0:
		return sewer_water_node.position.y if is_instance_valid(sewer_water_node) else sewer_water_y
	return -100.0

func _build_surrounding_comic_skyline() -> void:
	# Vibrant stylized comic cityscape framing the playable district so the city feels expansive!
	var bg := Node3D.new()
	bg.name = "ComicSkyline"
	add_child(bg)

	var palettes := [
		Color(0.96, 0.62, 0.46),
		Color(0.98, 0.82, 0.48),
		Color(0.46, 0.78, 0.84),
		Color(0.84, 0.56, 0.74),
		Color(0.62, 0.74, 0.92),
	]
	var towers := [
		[Vector3(-34, 9.0, -28), Vector3(12, 18, 12), 0],
		[Vector3(-35, 7.0, -8), Vector3(10, 14, 14), 1],
		[Vector3(-34, 11.0, 14), Vector3(12, 22, 14), 2],
		[Vector3(-18, 8.0, 32), Vector3(14, 16, 10), 3],
		[Vector3(2, 10.5, 34), Vector3(14, 21, 10), 0],
		[Vector3(22, 7.5, 33), Vector3(14, 15, 10), 4],
		[Vector3(36, 10.0, 12), Vector3(10, 20, 14), 1],
		[Vector3(36, 8.5, -10), Vector3(10, 17, 14), 3],
		[Vector3(34, 12.5, -32), Vector3(12, 25, 12), 2],
		[Vector3(14, 11.5, -36), Vector3(14, 23, 10), 4],
		[Vector3(-10, 13.0, -36), Vector3(16, 26, 10), 0],
	]
	for t in towers:
		var mat := ComicMaterials.make_toon(palettes[t[2]], 0.04)
		WorldProps.add_solid_box(bg, t[0], t[1], mat)
		# Crisp glowing comic roof crown & upper windows
		var pos: Vector3 = t[0]
		var sz: Vector3 = t[1]
		WorldProps.add_visual_box(bg, pos + Vector3(0, sz.y * 0.5 + 0.3, 0), Vector3(sz.x + 0.5, 0.6, sz.z + 0.5), _mat_roof_slate)
