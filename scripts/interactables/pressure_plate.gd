extends Node3D
class_name PressurePlate
## Weight-sensitive physical floor plate triggered by the alien orb,
## heavy crates, or rescued cats lounging on it!

signal state_changed(active: bool)

var required_weight: float = 0.8
var is_active: bool = false
var _pad_mesh: MeshInstance3D
var _pad_mat: ShaderMaterial
var _area: Area3D
var _bodies: Array[Node] = []
var _cables: Array = []

func setup(pos: Vector3, req_weight: float = 0.8, pad_size: Vector2 = Vector2(1.5, 1.5)) -> void:
	position = pos
	required_weight = req_weight
	add_to_group("pressure_plates")
	_build_visual(pad_size)

func add_cable(cable: Node) -> void:
	_cables.append(cable)
	if cable.has_method("set_powered"):
		cable.set_powered(is_active)

func _build_visual(pad_size: Vector2) -> void:
	# Outer heavy steel frame
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(pad_size.x + 0.24, 0.10, pad_size.y + 0.24)
	frame.mesh = fm
	frame.position = Vector3(0, 0.05, 0)
	frame.material_override = ComicMaterials.make_toon(Color(0.24, 0.24, 0.34), 0.02)
	add_child(frame)

	# Moving top plate
	_pad_mesh = MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(pad_size.x, 0.14, pad_size.y)
	_pad_mesh.mesh = pm
	_pad_mesh.position = Vector3(0, 0.13, 0)
	_pad_mat = ComicMaterials.make_toon(
		Color(0.96, 0.62, 0.18), 0.02, null, Vector2.ONE, Color(0.96, 0.56, 0.14), 0.5
	)
	_pad_mesh.material_override = _pad_mat
	add_child(_pad_mesh)

	# Detection Area3D
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = 2 | 4 | 8 # Player + Props + Cats
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(pad_size.x, 0.75, pad_size.y)
	col.shape = bs
	col.position = Vector3(0, 0.42, 0)
	_area.add_child(col)
	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)
	add_child(_area)

func _on_body_entered(body: Node) -> void:
	if not _bodies.has(body):
		_bodies.append(body)
	_recompute()

func _on_body_exited(body: Node) -> void:
	_bodies.erase(body)
	_recompute()

func _recompute() -> void:
	var total := 0.0
	var clean: Array[Node] = []
	for b in _bodies:
		if not is_instance_valid(b):
			continue
		clean.append(b)
		if b is PlayerOrb:
			total += 1.0
		elif b is GrabbableProp:
			total += (b as GrabbableProp).weight_value
		elif b.is_in_group("cats"):
			total += 1.05 # Cats can comfortably hold down a 1.0 plate!
		else:
			total += 0.6
	_bodies = clean

	var now_active := total >= required_weight
	if now_active != is_active:
		is_active = now_active
		SoundSynth.play_sfx("switch_on" if is_active else "switch_off", 0.92, -5.0)
		var tw := create_tween()
		tw.tween_property(_pad_mesh, "position:y", 0.06 if is_active else 0.13, 0.12)
		if is_active:
			_pad_mat.set_shader_parameter("albedo_color", Color(0.24, 0.96, 0.52))
			_pad_mat.set_shader_parameter("emission_color", Color(0.22, 1.0, 0.48))
			_pad_mat.set_shader_parameter("emission_energy", 1.8)
		else:
			_pad_mat.set_shader_parameter("albedo_color", Color(0.96, 0.62, 0.18))
			_pad_mat.set_shader_parameter("emission_color", Color(0.96, 0.56, 0.14))
			_pad_mat.set_shader_parameter("emission_energy", 0.5)
		for c in _cables:
			if is_instance_valid(c) and c.has_method("set_powered"):
				c.set_powered(is_active)
		state_changed.emit(is_active)
