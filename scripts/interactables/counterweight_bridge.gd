extends Node3D
class_name CounterweightBridge
## Rooftop pulley drawbridge lowered physically when enough weight
## (wooden crates, props, or a rescued cat lured by laser!) sits inside the counterweight basket.

signal lowered_changed(is_lowered: bool)

var required_weight: float = 1.6
var is_lowered: bool = false

var _bridge_pivot: Node3D
var _basket_pivot: Node3D
var _rope_mesh: MeshInstance3D
var _sensor: Area3D
var _bodies: Array[Node] = []
var _basket_mat: ShaderMaterial

func setup(bridge_pos: Vector3, bridge_length: float, bridge_width: float, basket_offset: Vector3, req_weight: float = 1.6, rot_y: float = 0.0) -> void:
	position = bridge_pos
	rotation.y = rot_y
	required_weight = req_weight
	_build_visual(bridge_length, bridge_width, basket_offset)

func _build_visual(length: float, width: float, basket_offset: Vector3) -> void:
	# Pulley post gantry
	var post_mat := ComicMaterials.make_toon(Color(0.30, 0.34, 0.44), 0.022)
	for side in [-width * 0.55, width * 0.55]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.28, 3.8, 0.28)
		post.mesh = pm
		post.position = Vector3(0, 1.9, side)
		post.material_override = post_mat
		add_child(post)

	var cross := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.32, 0.28, width * 1.3 + absf(basket_offset.z))
	cross.mesh = cm
	cross.position = Vector3(0, 3.7, basket_offset.z * 0.4)
	cross.material_override = post_mat
	add_child(cross)

	# Drawbridge hinge pivot (starts tilted up at 74 degrees!)
	_bridge_pivot = Node3D.new()
	_bridge_pivot.rotation_degrees = Vector3(0, 0, 74.0)
	add_child(_bridge_pivot)

	var plank_body := StaticBody3D.new()
	plank_body.collision_layer = 1
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(length, 0.24, width)
	col.shape = bs
	col.position = Vector3(length * 0.5, 0.0, 0)
	plank_body.add_child(col)

	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = bs.size
	deck.mesh = dm
	deck.position = col.position
	deck.material_override = ComicMaterials.make_toon(
		Color(0.84, 0.58, 0.32), 0.024, ComicMaterials.get_wood_texture(), Vector2(2.5, 1.0)
	)
	plank_body.add_child(deck)
	_bridge_pivot.add_child(plank_body)

	# Counterweight Basket
	_basket_pivot = Node3D.new()
	_basket_pivot.position = basket_offset + Vector3(0, 0.65, 0)
	add_child(_basket_pivot)

	_basket_mat = ComicMaterials.make_toon(
		Color(0.95, 0.68, 0.20), 0.022, null, Vector2.ONE, Color(0.96, 0.64, 0.16), 0.45
	)
	var bbody := StaticBody3D.new()
	bbody.collision_layer = 1
	var bcol := CollisionShape3D.new()
	var bbs := BoxShape3D.new()
	bbs.size = Vector3(1.9, 0.18, 1.9)
	bcol.shape = bbs
	bbody.add_child(bcol)
	var bfloor := MeshInstance3D.new()
	var bfm := BoxMesh.new()
	bfm.size = bbs.size
	bfloor.mesh = bfm
	bfloor.material_override = _basket_mat
	bbody.add_child(bfloor)

	# Low rim walls around basket so props/cats stay neatly inside
	for w in [
		[Vector3(1.9, 0.32, 0.12), Vector3(0, 0.22, 0.9)],
		[Vector3(1.9, 0.32, 0.12), Vector3(0, 0.22, -0.9)],
		[Vector3(0.12, 0.32, 1.9), Vector3(0.9, 0.22, 0)],
		[Vector3(0.12, 0.32, 1.9), Vector3(-0.9, 0.22, 0)],
	]:
		var wall := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = w[0]
		wall.mesh = wm
		wall.position = w[1]
		wall.material_override = _basket_mat
		bbody.add_child(wall)
	_basket_pivot.add_child(bbody)

	# Visual rope connecting crossbeam to basket
	_rope_mesh = MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.04
	rm.bottom_radius = 0.04
	rm.height = 3.0
	_rope_mesh.mesh = rm
	_rope_mesh.position = Vector3(basket_offset.x, 2.2, basket_offset.z)
	_rope_mesh.material_override = ComicMaterials.make_toon(Color(0.86, 0.78, 0.56), 0.012)
	add_child(_rope_mesh)

	# Weight sensor inside basket
	_sensor = Area3D.new()
	_sensor.collision_layer = 0
	_sensor.collision_mask = 2 | 4 | 8
	var scol := CollisionShape3D.new()
	var sbs := BoxShape3D.new()
	sbs.size = Vector3(1.85, 1.5, 1.85)
	scol.shape = sbs
	scol.position = Vector3(0, 0.75, 0)
	_sensor.add_child(scol)
	_sensor.body_entered.connect(_on_entered)
	_sensor.body_exited.connect(_on_exited)
	_basket_pivot.add_child(_sensor)

func _on_entered(body: Node) -> void:
	if not _bodies.has(body):
		_bodies.append(body)
	_evaluate()

func _on_exited(body: Node) -> void:
	_bodies.erase(body)
	_evaluate()

func _evaluate() -> void:
	var weight := 0.0
	var clean: Array[Node] = []
	for b in _bodies:
		if not is_instance_valid(b):
			continue
		clean.append(b)
		if b is GrabbableProp:
			weight += (b as GrabbableProp).weight_value
		elif b.is_in_group("cats"):
			weight += 1.0
		elif b is PlayerOrb:
			weight += 0.95
	_bodies = clean

	if weight >= required_weight and not is_lowered:
		is_lowered = true
		SoundSynth.play_sfx("door_open", 0.9, -2.0)
		_basket_mat.set_shader_parameter("albedo_color", Color(0.26, 0.94, 0.54))
		_basket_mat.set_shader_parameter("emission_color", Color(0.24, 0.98, 0.52))
		_basket_mat.set_shader_parameter("emission_energy", 1.4)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_bridge_pivot, "rotation_degrees:z", 0.0, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
		tw.tween_property(_basket_pivot, "position:y", _basket_pivot.position.y - 0.55, 0.9).set_ease(Tween.EASE_OUT)
		lowered_changed.emit(true)
