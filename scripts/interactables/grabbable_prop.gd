extends RigidBody3D
class_name GrabbableProp
## Physical interactive prop in the comic city (fish, yarn ball, battery cell,
## wooden plank, heavy crate, brass key, tin can).
## Supports carrying, throwing, sewer water buoyancy, cat attraction, and highlight pulse.

@export var prop_kind: String = "crate" # fish, yarn, battery, plank, crate, can, key
@export var weight_value: float = 1.0
@export var floats_in_water: bool = false

var is_grabbed: bool = false
var _water_level_getter: Callable = Callable()
var _toon_mats: Array[ShaderMaterial] = []
var _spawn_pos: Vector3 = Vector3.ZERO
var _last_owner_bot: Node = null

func setup(kind: String, pos: Vector3, rot_y: float = 0.0) -> void:
	prop_kind = kind
	position = pos
	rotation.y = rot_y
	_spawn_pos = pos
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 8 | 16
	add_to_group("props")
	add_to_group("prop_" + kind)
	_build_prop_geometry()

func set_water_level_getter(getter: Callable) -> void:
	_water_level_getter = getter

func _build_prop_geometry() -> void:
	var col := CollisionShape3D.new()
	match prop_kind:
		"fish":
			mass = 0.65
			weight_value = 0.45
			floats_in_water = true
			var b := BoxShape3D.new()
			b.size = Vector3(0.56, 0.24, 0.22)
			col.shape = b
			add_child(col)
			var body := _make_mesh(SphereMesh.new(), Color(0.28, 0.72, 0.96), Vector3(0.55, 0.24, 0.20), Vector3.ZERO)
			add_child(body)
			var tail := _make_mesh(PrismMesh.new(), Color(0.18, 0.54, 0.84), Vector3(0.20, 0.24, 0.08), Vector3(0.32, 0, 0))
			tail.rotation_degrees = Vector3(0, 0, 90)
			add_child(tail)
			var eye := _make_mesh(SphereMesh.new(), Color(0.99, 0.99, 0.96), Vector3(0.08, 0.08, 0.08), Vector3(-0.16, 0.04, 0.08))
			add_child(eye)
			var eye2 := _make_mesh(SphereMesh.new(), Color(0.99, 0.99, 0.96), Vector3(0.08, 0.08, 0.08), Vector3(-0.16, 0.04, -0.08))
			add_child(eye2)
		"yarn":
			mass = 0.45
			weight_value = 0.35
			floats_in_water = true
			var s := SphereShape3D.new()
			s.radius = 0.24
			col.shape = s
			add_child(col)
			var phys := PhysicsMaterial.new()
			phys.bounce = 0.55
			physics_material_override = phys
			var ball := _make_mesh(SphereMesh.new(), Color(0.98, 0.36, 0.58), Vector3(0.48, 0.48, 0.48), Vector3.ZERO)
			add_child(ball)
			for r in [Vector3(25, 0, 0), Vector3(-35, 45, 0), Vector3(60, -25, 40)]:
				var band := _make_mesh(TorusMesh.new(), Color(1.0, 0.58, 0.74), Vector3(0.26, 0.26, 0.26), Vector3.ZERO)
				band.rotation_degrees = r
				add_child(band)
		"battery":
			mass = 1.1
			weight_value = 0.8
			var c := CylinderShape3D.new()
			c.radius = 0.20
			c.height = 0.52
			col.shape = c
			add_child(col)
			var cell := _make_mesh(
				CylinderMesh.new(), Color(0.18, 0.88, 0.54), Vector3(0.38, 0.26, 0.38), Vector3.ZERO,
				Color(0.20, 0.96, 0.52), 1.4
			)
			add_child(cell)
			var cap_t := _make_mesh(CylinderMesh.new(), Color(0.96, 0.82, 0.22), Vector3(0.22, 0.06, 0.22), Vector3(0, 0.27, 0))
			add_child(cap_t)
			var cap_b := _make_mesh(CylinderMesh.new(), Color(0.20, 0.20, 0.28), Vector3(0.40, 0.06, 0.40), Vector3(0, -0.25, 0))
			add_child(cap_b)
		"plank":
			mass = 2.4
			weight_value = 1.0
			floats_in_water = true
			var b := BoxShape3D.new()
			b.size = Vector3(3.4, 0.16, 0.86)
			col.shape = b
			add_child(col)
			var mesh := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = b.size
			mesh.mesh = bm
			var mat := ComicMaterials.make_toon(
				Color(0.86, 0.64, 0.38), 0.022, ComicMaterials.get_wood_texture(), Vector2(2.0, 1.0)
			)
			mesh.material_override = mat
			_toon_mats.append(mat)
			add_child(mesh)
		"crate":
			mass = 3.2
			weight_value = 1.25
			floats_in_water = true
			var b := BoxShape3D.new()
			b.size = Vector3(1.15, 1.0, 1.15)
			col.shape = b
			add_child(col)
			var mesh := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = b.size
			mesh.mesh = bm
			var mat := ComicMaterials.make_toon(
				Color(0.88, 0.62, 0.32), 0.026, ComicMaterials.get_wood_texture(), Vector2(1.0, 1.0)
			)
			mesh.material_override = mat
			_toon_mats.append(mat)
			add_child(mesh)
			# Corner trim bands
			var trim := _make_mesh(BoxMesh.new(), Color(0.54, 0.34, 0.18), Vector3(1.19, 0.14, 1.19), Vector3(0, 0.44, 0))
			add_child(trim)
			var trim2 := _make_mesh(BoxMesh.new(), Color(0.54, 0.34, 0.18), Vector3(1.19, 0.14, 1.19), Vector3(0, -0.44, 0))
			add_child(trim2)
		"can":
			mass = 0.5
			weight_value = 0.35
			var c := CylinderShape3D.new()
			c.radius = 0.16
			c.height = 0.32
			col.shape = c
			add_child(col)
			var m := _make_mesh(CylinderMesh.new(), Color(0.95, 0.36, 0.24), Vector3(0.32, 0.16, 0.32), Vector3.ZERO)
			add_child(m)
		_:
			mass = 1.0
			var b := BoxShape3D.new()
			b.size = Vector3(0.5, 0.5, 0.5)
			col.shape = b
			add_child(col)
			add_child(_make_mesh(BoxMesh.new(), Color(0.9, 0.8, 0.3), b.size, Vector3.ZERO))

func _make_mesh(mesh: Mesh, col: Color, scl: Vector3, pos: Vector3, em: Color = Color.BLACK, em_e: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.scale = scl
	mi.position = pos
	var mat := ComicMaterials.make_toon(col, 0.018, null, Vector2.ONE, em, em_e)
	mi.material_override = mat
	_toon_mats.append(mat)
	return mi

func _physics_process(delta: float) -> void:
	if floats_in_water and _water_level_getter.is_valid() and not is_grabbed:
		var wy: float = _water_level_getter.call(global_position)
		if wy > -90.0:
			var depth := wy - global_position.y
			if depth > -0.1:
				var buoy := clampf(depth * 26.0, 0.0, 32.0)
				apply_central_force(Vector3(0.0, buoy * mass, 0.0))
				linear_velocity *= (1.0 - clampf(delta * 2.4, 0.0, 0.4))
				angular_velocity *= (1.0 - clampf(delta * 2.8, 0.0, 0.4))

	if global_position.y < -20.0:
		global_position = _spawn_pos
		linear_velocity = Vector3.ZERO

func can_be_grabbed() -> bool:
	return true

func get_reticle_mode(_carried: Node3D) -> String:
	return "grab"

func set_focused(focused: bool) -> void:
	for mat in _toon_mats:
		mat.set_shader_parameter("highlight_pulse", 1.0 if focused else 0.0)

func on_grabbed(_player: Node3D) -> void:
	is_grabbed = true
	freeze = false
	gravity_scale = 0.0
	linear_damp = 4.0
	collision_mask = 1 | 16 # Avoid snagging on player while held
	if _last_owner_bot != null and is_instance_valid(_last_owner_bot) and _last_owner_bot.has_method("on_battery_removed"):
		_last_owner_bot.on_battery_removed()
		_last_owner_bot = null

func on_released() -> void:
	is_grabbed = false
	gravity_scale = 1.0
	linear_damp = 0.35
	collision_mask = 1 | 2 | 4 | 8 | 16

func attach_to_bot(bot: Node) -> void:
	_last_owner_bot = bot
	freeze = true
