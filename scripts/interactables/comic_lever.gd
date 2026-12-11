extends StaticBody3D
class_name ComicLever
## Physical toggleable lever that activates connected cables/doors.
## Can be pulled by the alien orb OR mischievously swatted by rescued cats!

signal toggled(is_on: bool)

var is_on: bool = false
var _handle_pivot: Node3D
var _knob_mat: ShaderMaterial
var _base_mat: ShaderMaterial
var _cables: Array = []
var _cooldown: float = 0.0

func setup(pos: Vector3, rot_y: float = 0.0, initial_on: bool = false) -> void:
	position = pos
	rotation.y = rot_y
	is_on = initial_on
	collision_layer = 16
	collision_mask = 0
	add_to_group("levers")
	_build_visual()
	_apply_visual_state(true)

func add_cable(cable: Node) -> void:
	_cables.append(cable)
	if cable.has_method("set_powered"):
		cable.set_powered(is_on)

func _build_visual() -> void:
	var col := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.75, 0.95, 0.75)
	col.shape = b
	col.position = Vector3(0, 0.45, 0)
	add_child(col)

	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.54, 0.22, 0.54)
	base.mesh = bm
	base.position = Vector3(0, 0.11, 0)
	_base_mat = ComicMaterials.make_toon(Color(0.28, 0.28, 0.38), 0.02)
	base.material_override = _base_mat
	add_child(base)

	_handle_pivot = Node3D.new()
	_handle_pivot.position = Vector3(0, 0.22, 0)
	add_child(_handle_pivot)

	var rod := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.045
	cm.bottom_radius = 0.055
	cm.height = 0.65
	rod.mesh = cm
	rod.position = Vector3(0, 0.32, 0)
	rod.material_override = ComicMaterials.make_toon(Color(0.76, 0.78, 0.84), 0.014)
	_handle_pivot.add_child(rod)

	var knob := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	knob.mesh = sm
	knob.position = Vector3(0, 0.68, 0)
	_knob_mat = ComicMaterials.make_toon(Color(0.96, 0.26, 0.24), 0.018)
	knob.material_override = _knob_mat
	_handle_pivot.add_child(knob)

func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)

func toggle_lever(by_cat: bool = false) -> void:
	if _cooldown > 0.0:
		return
	_cooldown = 0.45
	is_on = not is_on
	SoundSynth.play_sfx("switch_on" if is_on else "switch_off", 1.15 if by_cat else 1.0, -4.0)
	_apply_visual_state(false)
	for c in _cables:
		if is_instance_valid(c) and c.has_method("set_powered"):
			c.set_powered(is_on)
	toggled.emit(is_on)

func _apply_visual_state(instant: bool) -> void:
	var target_deg := 38.0 if is_on else -38.0
	if instant:
		_handle_pivot.rotation_degrees.z = target_deg
	else:
		var tw := create_tween()
		tw.tween_property(_handle_pivot, "rotation_degrees:z", target_deg, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	if is_on:
		_knob_mat.set_shader_parameter("albedo_color", Color(0.24, 0.96, 0.46))
		_knob_mat.set_shader_parameter("emission_color", Color(0.22, 1.0, 0.45))
		_knob_mat.set_shader_parameter("emission_energy", 1.8)
	else:
		_knob_mat.set_shader_parameter("albedo_color", Color(0.96, 0.26, 0.24))
		_knob_mat.set_shader_parameter("emission_color", Color(0.95, 0.20, 0.18))
		_knob_mat.set_shader_parameter("emission_energy", 0.5)

func interact_with_player(_player: Node3D) -> void:
	toggle_lever(false)

func get_reticle_mode(_carried: Node3D) -> String:
	return "use"

func set_focused(focused: bool) -> void:
	_base_mat.set_shader_parameter("highlight_pulse", 1.0 if focused else 0.0)
	_knob_mat.set_shader_parameter("highlight_pulse", 1.0 if focused else 0.0)
