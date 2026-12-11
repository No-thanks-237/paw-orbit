extends Node
## Global GameManager autoload tracking the 6 stray cats, rescue progress,
## sanctuary fountain state, player signals (chirp & laser), and world celebration.

signal cat_registered(cat_id: String, color: Color)
signal cat_rescued(cat_id: String, cat_node: Node3D)
signal all_cats_rescued()
signal player_chirped(origin: Vector3, aim_point: Vector3)
signal laser_updated(active: bool, world_pos: Vector3, normal: Vector3)

var cats: Dictionary = {} # cat_id -> {node, color, rescued, sanctuary_pos, role}
var cat_order: Array[String] = []
var sanctuary_beacons: Dictionary = {} # cat_id -> MeshInstance3D
var player_node: Node3D = null
var laser_active: bool = false
var laser_point: Vector3 = Vector3.ZERO
var celebration_triggered: bool = false

func _exit_tree() -> void:
	ComicMaterials._mat_cache.clear()
	ComicMaterials._tex_cache.clear()
	ComicMaterials._outline_cache.clear()
	ComicMaterials._toon_shader = null
	ComicMaterials._outline_shader = null
	ComicMaterials._water_shader = null
	ComicMaterials._cable_shader = null
	ComicIcons._cache.clear()

func reset_state() -> void:
	cats.clear()
	cat_order.clear()
	sanctuary_beacons.clear()
	laser_active = false
	celebration_triggered = false

func register_cat(cat_id: String, cat_node: Node3D, badge_color: Color, sanctuary_pos: Vector3, role: String) -> void:
	cats[cat_id] = {
		"node": cat_node,
		"color": badge_color,
		"rescued": false,
		"sanctuary_pos": sanctuary_pos,
		"role": role,
	}
	if not cat_order.has(cat_id):
		cat_order.append(cat_id)
	cat_registered.emit(cat_id, badge_color)

func register_sanctuary_beacon(cat_id: String, beacon_mesh: MeshInstance3D) -> void:
	sanctuary_beacons[cat_id] = beacon_mesh

func mark_cat_rescued(cat_id: String) -> void:
	if not cats.has(cat_id):
		return
	if cats[cat_id]["rescued"]:
		return
	cats[cat_id]["rescued"] = true
	SoundSynth.play_sfx("rescue", 1.0, -2.0)

	# Light up its diegetic sanctuary cushion halo in the Central Fountain
	if sanctuary_beacons.has(cat_id):
		var m: MeshInstance3D = sanctuary_beacons[cat_id]
		if is_instance_valid(m) and m.material_override is ShaderMaterial:
			var sm: ShaderMaterial = m.material_override
			sm.set_shader_parameter("emission_color", cats[cat_id]["color"])
			sm.set_shader_parameter("emission_energy", 2.4)

	cat_rescued.emit(cat_id, cats[cat_id]["node"])

	if get_rescued_count() == cats.size() and cats.size() > 0 and not celebration_triggered:
		celebration_triggered = true
		SoundSynth.play_sfx("celebration", 1.0, -1.0)
		all_cats_rescued.emit()

func get_rescued_count() -> int:
	var c := 0
	for k in cats.keys():
		if cats[k]["rescued"]:
			c += 1
	return c

func get_unrescued_cats() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for k in cat_order:
		if not cats[k]["rescued"] and is_instance_valid(cats[k]["node"]):
			out.append(cats[k]["node"])
	return out

func get_rescued_cats() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for k in cat_order:
		if cats[k]["rescued"] and is_instance_valid(cats[k]["node"]):
			out.append(cats[k]["node"])
	return out

func emit_chirp(origin: Vector3, aim_point: Vector3) -> void:
	player_chirped.emit(origin, aim_point)

func update_laser(active: bool, world_pos: Vector3, normal: Vector3) -> void:
	laser_active = active
	laser_point = world_pos
	laser_updated.emit(active, world_pos, normal)
