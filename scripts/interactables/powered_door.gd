extends Node3D
class_name PoweredDoor
## Physical sliding gate, conservatory skylight, or barred cage door
## driven by 1..N named input signals. Displays diegetic colored indicator bulbs
## right above the doorframe (zero text!).

signal opened_changed(is_open: bool)

var required_keys: Array[String] = []
var stay_open_once_unlocked: bool = true
var is_open: bool = false

var _inputs: Dictionary = {}
var _bulbs: Dictionary = {} # key -> ShaderMaterial
var _door_body: StaticBody3D
var _closed_pos: Vector3 = Vector3.ZERO
var _open_offset: Vector3 = Vector3(0, 3.0, 0)

func setup(
	pos: Vector3,
	door_size: Vector3,
	open_offset: Vector3,
	keys: Array[String],
	door_color: Color = Color(0.32, 0.42, 0.56),
	rot_y: float = 0.0,
	barred: bool = false,
	latch_open: bool = true
) -> void:
	position = pos
	rotation.y = rot_y
	_open_offset = open_offset
	required_keys = keys.duplicate()
	stay_open_once_unlocked = latch_open
	for k in required_keys:
		_inputs[k] = false
	_build_visual(door_size, door_color, barred)

func _build_visual(door_size: Vector3, door_color: Color, barred: bool) -> void:
	_door_body = StaticBody3D.new()
	_door_body.collision_layer = 1
	_door_body.collision_mask = 0
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = door_size
	col.shape = bs
	col.position = Vector3(0, door_size.y * 0.5, 0)
	_door_body.add_child(col)

	if barred:
		# Comic iron gate bars so you can clearly SEE the cat waiting inside!
		var bar_mat := ComicMaterials.make_toon(door_color, 0.018)
		var bar_count := maxi(3, int(door_size.x * 2.2))
		for i in range(bar_count):
			var t := (float(i) / float(bar_count - 1)) - 0.5
			var bar := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.045
			cm.bottom_radius = 0.045
			cm.height = door_size.y
			bar.mesh = cm
			bar.position = Vector3(t * (door_size.x - 0.16), door_size.y * 0.5, 0)
			bar.material_override = bar_mat
			_door_body.add_child(bar)
		# Top & bottom crossbeams
		for hy in [0.10, door_size.y - 0.10]:
			var rail := MeshInstance3D.new()
			var rm := BoxMesh.new()
			rm.size = Vector3(door_size.x, 0.16, maxf(door_size.z, 0.14))
			rail.mesh = rm
			rail.position = Vector3(0, hy, 0)
			rail.material_override = bar_mat
			_door_body.add_child(rail)
	else:
		var panel := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = door_size
		panel.mesh = bm
		panel.position = Vector3(0, door_size.y * 0.5, 0)
		panel.material_override = ComicMaterials.make_toon(door_color, 0.024)
		_door_body.add_child(panel)

	add_child(_door_body)
	_closed_pos = _door_body.position

	# Diegetic indicator light bar above doorway (1 bulb per required input!)
	var n := required_keys.size()
	if n > 0:
		var bar := MeshInstance3D.new()
		var bmesh := BoxMesh.new()
		bmesh.size = Vector3(maxf(0.9, float(n) * 0.52), 0.28, 0.30)
		bar.mesh = bmesh
		bar.position = Vector3(0, door_size.y + 0.24, 0)
		bar.material_override = ComicMaterials.make_toon(Color(0.18, 0.18, 0.26), 0.016)
		add_child(bar)

		for idx in range(n):
			var k := required_keys[idx]
			var bx := (float(idx) - float(n - 1) * 0.5) * 0.44
			var bulb := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.12
			sm.height = 0.24
			bulb.mesh = sm
			bulb.position = Vector3(bx, door_size.y + 0.24, 0.14)
			var mat := ComicMaterials.make_toon(
				Color(0.96, 0.22, 0.22), 0.01, null, Vector2.ONE, Color(0.95, 0.18, 0.18), 1.6
			)
			bulb.material_override = mat
			add_child(bulb)
			# Back-side bulb so visible from both sides of the door
			var bulb_back := MeshInstance3D.new()
			bulb_back.mesh = sm
			bulb_back.position = Vector3(bx, door_size.y + 0.24, -0.14)
			bulb_back.material_override = mat
			add_child(bulb_back)
			_bulbs[k] = mat

func set_input(key: String, active: bool) -> void:
	if not _inputs.has(key):
		return
	_inputs[key] = active
	if _bulbs.has(key):
		var mat: ShaderMaterial = _bulbs[key]
		if active:
			mat.set_shader_parameter("albedo_color", Color(0.24, 0.98, 0.48))
			mat.set_shader_parameter("emission_color", Color(0.24, 1.0, 0.46))
			mat.set_shader_parameter("emission_energy", 2.6)
		else:
			mat.set_shader_parameter("albedo_color", Color(0.96, 0.22, 0.22))
			mat.set_shader_parameter("emission_color", Color(0.95, 0.18, 0.18))
			mat.set_shader_parameter("emission_energy", 1.6)
	_evaluate()

func _evaluate() -> void:
	var all_on := true
	for k in required_keys:
		if not _inputs[k]:
			all_on = false
			break
	if all_on and not is_open:
		_set_open(true)
	elif not all_on and is_open and not stay_open_once_unlocked:
		_set_open(false)

func _set_open(open_now: bool) -> void:
	is_open = open_now
	SoundSynth.play_sfx("door_open" if is_open else "switch_off", 1.0, -3.0)
	var target := (_closed_pos + _open_offset) if is_open else _closed_pos
	var tw := create_tween()
	tw.tween_property(_door_body, "position", target, 0.85).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	opened_changed.emit(is_open)
