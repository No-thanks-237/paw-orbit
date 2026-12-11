extends StaticBody3D
class_name PipeValve
## Physical sewer wheel valve that spins smoothly when turned by the player
## and toggles water floodgates / pumps with glowing connected cables.

signal valve_changed(is_open: bool)

var is_open: bool = false
var _wheel_pivot: Node3D
var _wheel_mat: ShaderMaterial
var _cables: Array = []

func setup(pos: Vector3, rot_y: float = 0.0, wheel_color: Color = Color(0.95, 0.28, 0.22), initial_open: bool = false) -> void:
	position = pos
	rotation.y = rot_y
	is_open = initial_open
	collision_layer = 16
	collision_mask = 0
	_build_visual(wheel_color)

func add_cable(cable: Node) -> void:
	_cables.append(cable)
	if cable.has_method("set_powered"):
		cable.set_powered(is_open)

func _build_visual(wheel_color: Color) -> void:
	var col := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.58
	col.shape = s
	add_child(col)

	# Pipe stem
	var stem := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.08
	cm.bottom_radius = 0.12
	cm.height = 0.45
	stem.mesh = cm
	stem.rotation_degrees = Vector3(90, 0, 0)
	stem.position = Vector3(0, 0, -0.22)
	stem.material_override = ComicMaterials.make_toon(Color(0.32, 0.36, 0.44), 0.016)
	add_child(stem)

	_wheel_pivot = Node3D.new()
	add_child(_wheel_pivot)

	_wheel_mat = ComicMaterials.make_toon(wheel_color, 0.022)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.34
	tm.outer_radius = 0.44
	rim.mesh = tm
	rim.rotation_degrees = Vector3(90, 0, 0)
	rim.material_override = _wheel_mat
	_wheel_pivot.add_child(rim)

	# Cross spokes
	for deg in [0.0, 90.0]:
		var spoke := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.045
		sm.bottom_radius = 0.045
		sm.height = 0.78
		spoke.mesh = sm
		spoke.rotation_degrees = Vector3(0, 0, deg)
		spoke.material_override = _wheel_mat
		_wheel_pivot.add_child(spoke)

	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.11
	hm.bottom_radius = 0.11
	hm.height = 0.14
	hub.mesh = hm
	hub.rotation_degrees = Vector3(90, 0, 0)
	hub.material_override = ComicMaterials.make_toon(Color(0.95, 0.85, 0.32), 0.014)
	_wheel_pivot.add_child(hub)

func interact_with_player(_player: Node3D) -> void:
	is_open = not is_open
	SoundSynth.play_sfx("valve", 1.1 if is_open else 0.86, -3.0)
	var tw := create_tween()
	tw.tween_property(_wheel_pivot, "rotation_degrees:z", _wheel_pivot.rotation_degrees.z + (270.0 if is_open else -270.0), 0.42).set_ease(Tween.EASE_OUT)
	for c in _cables:
		if is_instance_valid(c) and c.has_method("set_powered"):
			c.set_powered(is_open)
	valve_changed.emit(is_open)

func get_reticle_mode(_carried: Node3D) -> String:
	return "use"

func set_focused(focused: bool) -> void:
	_wheel_mat.set_shader_parameter("highlight_pulse", 1.0 if focused else 0.0)
