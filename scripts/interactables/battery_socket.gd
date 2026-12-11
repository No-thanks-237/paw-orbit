extends StaticBody3D
class_name BatterySocket
## Physical wall/floor power socket that snaps in a GrabbableProp ("battery")
## and energizes all connected cables and powered doors.

signal powered_changed(is_powered: bool)

var is_powered: bool = false
var _ring_mat: ShaderMaterial
var _box_mat: ShaderMaterial
var _snap_point: Node3D
var _cables: Array = []
var _sensor: Area3D

func setup(pos: Vector3, rot_y: float = 0.0) -> void:
	position = pos
	rotation.y = rot_y
	collision_layer = 16
	collision_mask = 0
	_build_visual()

func add_cable(cable: Node) -> void:
	_cables.append(cable)
	if cable.has_method("set_powered"):
		cable.set_powered(is_powered)

func _build_visual() -> void:
	var col := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.85, 0.95, 0.65)
	col.shape = b
	add_child(col)

	var housing := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.74, 0.86, 0.42)
	housing.mesh = hm
	_box_mat = ComicMaterials.make_toon(Color(0.24, 0.26, 0.36), 0.022)
	housing.material_override = _box_mat
	add_child(housing)

	# Glowing battery silhouette slot ring
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.20
	tm.outer_radius = 0.27
	ring.mesh = tm
	ring.rotation_degrees = Vector3(90, 0, 0)
	ring.position = Vector3(0, 0, 0.23)
	_ring_mat = ComicMaterials.make_toon(
		Color(0.95, 0.34, 0.24), 0.015, null, Vector2.ONE, Color(0.95, 0.28, 0.20), 1.4
	)
	ring.material_override = _ring_mat
	add_child(ring)

	_snap_point = Node3D.new()
	_snap_point.position = Vector3(0, 0, 0.26)
	add_child(_snap_point)

	# Auto-snap if a battery is tossed/rolled close to the socket!
	_sensor = Area3D.new()
	_sensor.collision_layer = 0
	_sensor.collision_mask = 4
	var scol := CollisionShape3D.new()
	var ss := SphereShape3D.new()
	ss.radius = 0.85
	scol.shape = ss
	_sensor.add_child(scol)
	_sensor.body_entered.connect(_on_sensor_body_entered)
	add_child(_sensor)

func _on_sensor_body_entered(body: Node) -> void:
	if is_powered:
		return
	if body is GrabbableProp and (body as GrabbableProp).prop_kind == "battery" and not (body as GrabbableProp).is_grabbed:
		accept_prop(body as Node3D)

func accept_prop(prop: Node3D) -> bool:
	if is_powered:
		return false
	if not (prop is GrabbableProp) or (prop as GrabbableProp).prop_kind != "battery":
		return false
	var gp := prop as GrabbableProp
	gp.on_released()
	gp.freeze = true
	gp.collision_layer = 0
	gp.global_position = _snap_point.global_position
	gp.global_rotation = _snap_point.global_rotation
	is_powered = true
	SoundSynth.play_sfx("switch_on", 1.25, -2.0)
	_ring_mat.set_shader_parameter("albedo_color", Color(0.22, 0.98, 0.56))
	_ring_mat.set_shader_parameter("emission_color", Color(0.22, 1.0, 0.54))
	_ring_mat.set_shader_parameter("emission_energy", 2.8)
	for c in _cables:
		if is_instance_valid(c) and c.has_method("set_powered"):
			c.set_powered(true)
	powered_changed.emit(true)
	return true

func interact_with_player(_player: Node3D) -> void:
	# Pulse ring as visual cue when clicked without battery
	if not is_powered:
		SoundSynth.play_sfx("switch_off", 0.72, -7.0)

func get_reticle_mode(carried: Node3D) -> String:
	if carried is GrabbableProp and (carried as GrabbableProp).prop_kind == "battery" and not is_powered:
		return "use"
	return "dot" if is_powered else "use"

func set_focused(focused: bool) -> void:
	_box_mat.set_shader_parameter("highlight_pulse", 1.0 if (focused and not is_powered) else 0.0)
