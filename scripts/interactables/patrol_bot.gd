extends CharacterBody3D
class_name PatrolBot
## Goofy comic courtyard Guard-Bot (Roomba with rotating dome eye & detachable rear battery).
## Patrols waypoints, playfully bumps the alien orb away, gets adorably distracted
## by rescued cats (especially Mochi!) or yarn balls, OR shuts down if you pluck its rear battery!

var waypoints: Array[Vector3] = []
var _wp_idx: int = 0
var is_disabled: bool = false
var is_distracted: bool = false
var _distract_timer: float = 0.0
var _bonk_cooldown: float = 0.0

var _eye_mat: ShaderMaterial
var _dome: Node3D
var _bubble: Sprite3D
var _rear_battery: GrabbableProp = null

func setup(pts: Array[Vector3], parent_for_battery: Node) -> void:
	waypoints = pts
	position = pts[0] if pts.size() > 0 else Vector3.ZERO
	collision_layer = 16
	collision_mask = 1 | 2
	add_to_group("patrol_bots")
	_build_visual()
	call_deferred("_attach_rear_battery", parent_for_battery)

func _build_visual() -> void:
	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 0.85
	cs.height = 1.05
	col.shape = cs
	col.position = Vector3(0, 0.52, 0)
	add_child(col)

	# Chunky comic saucer chassis
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.82
	bm.bottom_radius = 0.90
	bm.height = 0.52
	base.mesh = bm
	base.position = Vector3(0, 0.28, 0)
	base.material_override = ComicMaterials.make_toon(Color(0.95, 0.42, 0.22), 0.026)
	add_child(base)

	# Bumper ring
	var bumper := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.80
	tm.outer_radius = 0.94
	bumper.mesh = tm
	bumper.position = Vector3(0, 0.20, 0)
	bumper.material_override = ComicMaterials.make_toon(Color(0.18, 0.18, 0.26), 0.02)
	add_child(bumper)

	# Rotating upper dome + Cyclops scanner eye
	_dome = Node3D.new()
	_dome.position = Vector3(0, 0.55, 0)
	add_child(_dome)

	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.56
	hm.height = 0.92
	head.mesh = hm
	head.material_override = ComicMaterials.make_toon(Color(0.96, 0.94, 0.88), 0.024)
	_dome.add_child(head)

	var eye := MeshInstance3D.new()
	var em := SphereMesh.new()
	em.radius = 0.18
	em.height = 0.36
	eye.mesh = em
	eye.position = Vector3(0, 0.05, -0.48)
	_eye_mat = ComicMaterials.make_toon(
		Color(1.0, 0.20, 0.18), 0.014, null, Vector2.ONE, Color(1.0, 0.16, 0.16), 2.5
	)
	eye.material_override = _eye_mat
	_dome.add_child(eye)

	# Cute spring antenna
	var ant := MeshInstance3D.new()
	var am := CylinderMesh.new()
	am.top_radius = 0.03
	am.bottom_radius = 0.04
	am.height = 0.55
	ant.mesh = am
	ant.position = Vector3(0, 0.65, 0)
	ant.material_override = ComicMaterials.make_toon(Color(0.24, 0.26, 0.34), 0.012)
	_dome.add_child(ant)

	var ant_ball := MeshInstance3D.new()
	var abm := SphereMesh.new()
	abm.radius = 0.11
	abm.height = 0.22
	ant_ball.mesh = abm
	ant_ball.position = Vector3(0, 0.94, 0)
	ant_ball.material_override = _eye_mat
	_dome.add_child(ant_ball)

	# Zero-text comic icon bubble above bot
	_bubble = Sprite3D.new()
	_bubble.position = Vector3(0, 1.95, 0)
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.pixel_size = 0.0085
	_bubble.visible = false
	add_child(_bubble)

func _attach_rear_battery(parent_node: Node) -> void:
	if parent_node == null:
		return
	var bat := GrabbableProp.new()
	bat.setup("battery", global_position + Vector3(0, 0.55, 0.88))
	bat.attach_to_bot(self)
	parent_node.add_child(bat)
	_rear_battery = bat

func on_battery_removed() -> void:
	is_disabled = true
	SoundSynth.play_sfx("switch_off", 0.65, -2.0)
	_eye_mat.set_shader_parameter("albedo_color", Color(0.25, 0.25, 0.32))
	_eye_mat.set_shader_parameter("emission_energy", 0.0)
	_bubble.texture = ComicIcons.get_icon("sleep")
	_bubble.visible = true

func distract(duration: float = 6.5) -> void:
	if is_disabled:
		return
	is_distracted = true
	_distract_timer = maxf(_distract_timer, duration)
	_bubble.texture = ComicIcons.get_icon("heart")
	_bubble.visible = true
	_eye_mat.set_shader_parameter("albedo_color", Color(1.0, 0.52, 0.78))
	_eye_mat.set_shader_parameter("emission_color", Color(1.0, 0.42, 0.72))

func _physics_process(delta: float) -> void:
	_bonk_cooldown = maxf(0.0, _bonk_cooldown - delta)

	# Keep rear battery mounted on our back until player grabs it!
	if _rear_battery != null and is_instance_valid(_rear_battery) and _rear_battery.freeze and not is_disabled:
		var back_pos := global_transform * Vector3(0, 0.56, 0.88)
		_rear_battery.global_position = back_pos
		_rear_battery.global_rotation = global_rotation

	if is_disabled:
		return

	# Check for nearby distracting rescued cats or yarn balls
	for yarn in get_tree().get_nodes_in_group("prop_yarn"):
		if yarn is Node3D and yarn.global_position.distance_to(global_position) < 3.6:
			distract(4.0)

	if is_distracted:
		_distract_timer -= delta
		rotation.y += delta * 2.8
		if _distract_timer <= 0.0:
			is_distracted = false
			_bubble.visible = false
			_eye_mat.set_shader_parameter("albedo_color", Color(1.0, 0.20, 0.18))
			_eye_mat.set_shader_parameter("emission_color", Color(1.0, 0.16, 0.16))
		return

	# Patrol waypoints
	if waypoints.size() > 1:
		var target := waypoints[_wp_idx]
		var to_t := target - global_position
		to_t.y = 0.0
		if to_t.length() < 0.45:
			_wp_idx = (_wp_idx + 1) % waypoints.size()
		else:
			var dir := to_t.normalized()
			velocity = dir * 3.1
			var target_yaw := atan2(-dir.x, -dir.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 5.0))
			move_and_slide()

	# Playfully bonk the alien orb back if it rolls right in front of the bot!
	if _bonk_cooldown <= 0.0 and is_instance_valid(GameManager.player_node):
		var p := GameManager.player_node
		var diff := p.global_position - global_position
		if absf(diff.y) < 1.2 and Vector2(diff.x, diff.z).length() < 1.65:
			var fwd := -global_transform.basis.z
			if fwd.dot(diff.normalized()) > 0.15:
				_bonk_cooldown = 1.4
				var push := Vector3(diff.x, 0.0, diff.z).normalized() * 11.0 + Vector3(0, 4.2, 0)
				if p.has_method("apply_knockback"):
					p.apply_knockback(push)
				_bubble.texture = ComicIcons.get_icon("exclamation")
				_bubble.visible = true
				get_tree().create_timer(1.1).timeout.connect(func():
					if is_instance_valid(self) and not is_distracted and not is_disabled:
						_bubble.visible = false
				)
