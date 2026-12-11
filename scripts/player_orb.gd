extends CharacterBody3D
class_name PlayerOrb
## First-person rolling alien eyeball-orb protagonist.
## Features momentum-based rolling, shrink-tuck for vents/cat-flaps,
## physical telekinetic grab/throw, alien sonar chirp, laser eye, and optional glance cam.

signal reticle_changed(mode: String) # "dot", "grab", "use", "pet", "laser"
signal laser_state_changed(active: bool)
signal blink_pulse(amount: float)

const NORMAL_RADIUS := 0.44
const TUCK_RADIUS := 0.24
const MOVE_ACCEL := 26.0
const AIR_ACCEL := 11.0
const MAX_SPEED := 7.6
const BOOST_SPEED := 11.4
const TUCK_SPEED := 5.4
const JUMP_SPEED := 6.9
const GRAVITY := 18.5
const INTERACT_RANGE := 3.6
const CARRY_DIST := 1.65

var yaw: float = 0.0
var pitch: float = -0.08
var mouse_sensitivity: float = 0.0024
var is_tucked: bool = false
var glance_third_person: bool = false
var laser_enabled: bool = false

var _col_shape: CollisionShape3D
var _sphere_shape: SphereShape3D
var _visual_root: Node3D
var _orb_mesh_pivot: Node3D
var _cam_pivot: Node3D
var _cam: Camera3D
var _ray: RayCast3D
var _laser_ray: RayCast3D
var _laser_dot: MeshInstance3D
var _laser_beam: MeshInstance3D
var _tractor_ring: MeshInstance3D
var _roll_phase: float = 0.0
var _land_dip: float = 0.0
var _was_on_floor: bool = true
var _chirp_cooldown: float = 0.0
var _blink_timer: float = 3.2
var _current_focus: Node = null
var _carried_prop: Node3D = null
var _external_knockback: Vector3 = Vector3.ZERO
var _respawn_pos: Vector3 = Vector3(0, 1.0, 9.0)

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4 | 8 | 16 # World + Props + Cats + Interactables
	floor_max_angle = deg_to_rad(48.0)
	floor_snap_length = 0.25

	GameManager.player_node = self
	_build_collider()
	_build_alien_orb_visual()
	_build_camera_and_rays()
	_respawn_pos = global_position
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_collider() -> void:
	_col_shape = CollisionShape3D.new()
	_sphere_shape = SphereShape3D.new()
	_sphere_shape.radius = NORMAL_RADIUS
	_col_shape.shape = _sphere_shape
	add_child(_col_shape)

func _build_alien_orb_visual() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)

	_orb_mesh_pivot = Node3D.new()
	_visual_root.add_child(_orb_mesh_pivot)

	# Outer alien orb sphere (teal-mint comic shading with ink outline)
	var body := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = NORMAL_RADIUS
	sm.height = NORMAL_RADIUS * 2.0
	sm.radial_segments = 24
	sm.rings = 16
	body.mesh = sm
	body.material_override = ComicMaterials.make_toon(
		Color(0.32, 0.86, 0.84), 0.025, null, Vector2.ONE, Color(0.10, 0.45, 0.50), 0.18, 0.14
	)
	# Visible in mirrors/shadows & 3rd-person glance; layer 2 hidden from 1st-person cam
	body.layers = 2
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_orb_mesh_pivot.add_child(body)

	# Giant sclera (white of the alien eye)
	var sclera := MeshInstance3D.new()
	var scl_mesh := SphereMesh.new()
	scl_mesh.radius = 0.26
	scl_mesh.height = 0.52
	sclera.mesh = scl_mesh
	sclera.position = Vector3(0.0, 0.02, -0.25)
	sclera.material_override = ComicMaterials.make_toon(Color(0.99, 0.99, 0.96), 0.018)
	sclera.layers = 2
	_orb_mesh_pivot.add_child(sclera)

	# Iris (warm golden-amber)
	var iris := MeshInstance3D.new()
	var iris_mesh := SphereMesh.new()
	iris_mesh.radius = 0.15
	iris_mesh.height = 0.30
	iris.mesh = iris_mesh
	iris.position = Vector3(0.0, 0.02, -0.40)
	iris.material_override = ComicMaterials.make_toon(
		Color(1.0, 0.74, 0.22), 0.012, null, Vector2.ONE, Color(1.0, 0.65, 0.12), 0.4
	)
	iris.layers = 2
	_orb_mesh_pivot.add_child(iris)

	# Pupil
	var pupil := MeshInstance3D.new()
	var pup_mesh := SphereMesh.new()
	pup_mesh.radius = 0.085
	pup_mesh.height = 0.17
	pupil.mesh = pup_mesh
	pupil.position = Vector3(0.0, 0.02, -0.49)
	pupil.material_override = ComicMaterials.make_toon(Color(0.08, 0.06, 0.14), 0.0)
	pupil.layers = 2
	_orb_mesh_pivot.add_child(pupil)

	# Cute alien glowing antenna stalks on top
	for side in [-1.0, 1.0]:
		var stalk := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.025
		cm.bottom_radius = 0.04
		cm.height = 0.22
		stalk.mesh = cm
		stalk.position = Vector3(side * 0.16, 0.42, 0.05)
		stalk.rotation_degrees = Vector3(12, 0, -side * 24)
		stalk.material_override = ComicMaterials.make_toon(Color(0.24, 0.72, 0.74), 0.012)
		stalk.layers = 2
		_orb_mesh_pivot.add_child(stalk)

		var tip := MeshInstance3D.new()
		var tm := SphereMesh.new()
		tm.radius = 0.065
		tm.height = 0.13
		tip.mesh = tm
		tip.position = Vector3(side * 0.21, 0.52, 0.08)
		tip.material_override = ComicMaterials.make_toon(
			Color(1.0, 0.88, 0.35), 0.014, null, Vector2.ONE, Color(1.0, 0.84, 0.22), 1.4
		)
		tip.layers = 2
		_orb_mesh_pivot.add_child(tip)

func _build_camera_and_rays() -> void:
	_cam_pivot = Node3D.new()
	add_child(_cam_pivot)

	_cam = Camera3D.new()
	_cam.fov = 76.0
	_cam.near = 0.08
	_cam.far = 260.0
	# Hide layer 2 (own body) in 1st-person, show layer 1 (world)
	_cam.cull_mask = 1
	_cam.current = true
	_cam_pivot.add_child(_cam)

	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0, 0, -INTERACT_RANGE)
	_ray.collision_mask = 1 | 4 | 8 | 16
	_ray.collide_with_areas = true
	_ray.collide_with_bodies = true
	_cam.add_child(_ray)

	_laser_ray = RayCast3D.new()
	_laser_ray.target_position = Vector3(0, 0, -34.0)
	_laser_ray.collision_mask = 1 | 4 | 16
	_laser_ray.collide_with_areas = false
	_cam.add_child(_laser_ray)

	# Glowing comic tractor-beam ring shown when carrying props
	_tractor_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.18
	torus.outer_radius = 0.24
	_tractor_ring.mesh = torus
	_tractor_ring.material_override = ComicMaterials.make_toon(
		Color(0.36, 0.96, 1.0), 0.0, null, Vector2.ONE, Color(0.28, 0.94, 1.0), 2.2
	)
	_tractor_ring.visible = false
	_cam.add_child(_tractor_ring)

	# Red laser dot in world space
	_laser_dot = MeshInstance3D.new()
	var dot_m := SphereMesh.new()
	dot_m.radius = 0.075
	dot_m.height = 0.15
	_laser_dot.mesh = dot_m
	_laser_dot.material_override = ComicMaterials.make_toon(
		Color(1.0, 0.12, 0.16), 0.01, null, Vector2.ONE, Color(1.0, 0.12, 0.18), 4.5
	)
	_laser_dot.visible = false
	call_deferred("_attach_world_fx")

	# Faint red beam cylinder attached to camera
	_laser_beam = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.012
	bm.bottom_radius = 0.012
	bm.height = 1.0
	_laser_beam.mesh = bm
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(1.0, 0.18, 0.22, 0.55)
	beam_mat.emission_enabled = true
	beam_mat.emission = Color(1.0, 0.12, 0.18)
	beam_mat.emission_energy_multiplier = 3.0
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_laser_beam.material_override = beam_mat
	_laser_beam.visible = false
	_cam.add_child(_laser_beam)

func _attach_world_fx() -> void:
	if get_parent():
		get_parent().add_child(_laser_dot)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and event.button_index == MOUSE_BUTTON_LEFT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or (event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_LEFT)) != 0:
			yaw -= event.relative.x * mouse_sensitivity
			pitch = clampf(pitch - event.relative.y * mouse_sensitivity, deg_to_rad(-82.0), deg_to_rad(82.0))
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if Input.is_action_just_pressed("camera_glance"):
		glance_third_person = not glance_third_person
		_cam.cull_mask = 3 if glance_third_person else 1

	if Input.is_action_just_pressed("laser_toggle"):
		laser_enabled = not laser_enabled
		SoundSynth.play_sfx("laser_click", 1.15 if laser_enabled else 0.85, -5.0)
		laser_state_changed.emit(laser_enabled)
		if not laser_enabled:
			_laser_dot.visible = false
			_laser_beam.visible = false
			GameManager.update_laser(false, Vector3.ZERO, Vector3.UP)

	if Input.is_action_just_pressed("chirp") and _chirp_cooldown <= 0.0:
		_do_alien_chirp()

	if Input.is_action_just_pressed("interact"):
		_do_interact()

	if Input.is_action_just_pressed("throw_item"):
		if _carried_prop != null and is_instance_valid(_carried_prop):
			_release_prop(true)

func _physics_process(delta: float) -> void:
	_chirp_cooldown = maxf(0.0, _chirp_cooldown - delta)

	# Periodic subtle alien eye blink cue
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_timer = randf_range(4.5, 8.5)
		blink_pulse.emit(1.0)

	# Shrink-tuck to fit through cat-flaps, ceiling vents, and sewer grates
	var want_tuck := Input.is_action_pressed("tuck")
	if want_tuck != is_tucked:
		if want_tuck:
			is_tucked = true
			SoundSynth.play_sfx("tuck", 1.15, -6.0)
		elif _can_untuck():
			is_tucked = false
			SoundSynth.play_sfx("tuck", 0.85, -7.0)

	var target_r := TUCK_RADIUS if is_tucked else NORMAL_RADIUS
	_sphere_shape.radius = lerpf(_sphere_shape.radius, target_r, minf(1.0, delta * 14.0))
	var scale_ratio := _sphere_shape.radius / NORMAL_RADIUS
	_visual_root.scale = Vector3.ONE * scale_ratio

	# Movement vectors
	var in_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var basis_yaw := Basis(Vector3.UP, yaw)
	var wish_dir := (basis_yaw * Vector3(in_vec.x, 0.0, in_vec.y))
	if wish_dir.length_squared() > 0.001:
		wish_dir = wish_dir.normalized()

	var max_spd := TUCK_SPEED if is_tucked else (BOOST_SPEED if Input.is_action_pressed("boost") else MAX_SPEED)
	var accel := MOVE_ACCEL if is_on_floor() else AIR_ACCEL

	var horiz := Vector3(velocity.x, 0.0, velocity.z)
	if wish_dir.length_squared() > 0.001:
		horiz = horiz.move_toward(wish_dir * max_spd, accel * delta)
	else:
		var friction := 13.0 if is_on_floor() else 2.2
		horiz = horiz.move_toward(Vector3.ZERO, friction * delta)

	if _external_knockback.length_squared() > 0.01:
		horiz += Vector3(_external_knockback.x, 0.0, _external_knockback.z)
		velocity.y += _external_knockback.y
		_external_knockback = Vector3.ZERO

	velocity.x = horiz.x
	velocity.z = horiz.z

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		if not _was_on_floor:
			_land_dip = -0.14
			SoundSynth.play_sfx("thud", 1.15, -10.0)
		if Input.is_action_just_pressed("jump"):
			velocity.y = JUMP_SPEED * (0.86 if is_tucked else 1.0)
			SoundSynth.play_sfx("jump", 1.2 if is_tucked else 1.0, -5.0)
			_land_dip = 0.06

	_was_on_floor = is_on_floor()
	move_and_slide()

	# Push physical RigidBody3D props naturally by rolling into them!
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider is RigidBody3D and collider != _carried_prop:
			var push_dir := -col.get_normal()
			push_dir.y = clampf(push_dir.y, -0.1, 0.2)
			var push_mag := clampf(horiz.length() * 1.15, 1.5, 9.5)
			collider.apply_central_impulse(push_dir * push_mag * delta * 6.5)

	# Safety recovery if somehow falling out of bounds
	if global_position.y < -18.0:
		global_position = _respawn_pos
		velocity = Vector3.ZERO

	# Update visual orb rolling rotation
	var spd := horiz.length()
	if spd > 0.08:
		var roll_axis := Vector3.UP.cross(horiz.normalized())
		if roll_axis.length_squared() > 0.001:
			_orb_mesh_pivot.rotate(roll_axis.normalized(), (spd * delta) / maxf(_sphere_shape.radius, 0.15))
		_roll_phase += spd * delta * 2.6
	else:
		# Smoothly face gaze direction when stopped
		var target_basis := Basis(Vector3.UP, yaw)
		_orb_mesh_pivot.basis = _orb_mesh_pivot.basis.slerp(target_basis, delta * 3.5)

	# First-person camera with tactile rolling feel (gentle bob + turn bank + landing dip)
	_land_dip = lerpf(_land_dip, 0.0, minf(1.0, delta * 12.0))
	var bob_y := sin(_roll_phase) * minf(spd * 0.0075, 0.055) if is_on_floor() else 0.0
	var bank_z := clampf(-in_vec.x * minf(spd / MAX_SPEED, 1.0) * 0.055, -0.065, 0.065)

	_cam_pivot.position = Vector3(0.0, 0.22 * scale_ratio + bob_y + _land_dip, 0.0)
	_cam_pivot.rotation = Vector3(pitch, yaw, bank_z)

	if glance_third_person:
		_cam.position = _cam.position.lerp(Vector3(0.0, 0.85, 3.1), minf(1.0, delta * 10.0))
	else:
		_cam.position = _cam.position.lerp(Vector3.ZERO, minf(1.0, delta * 14.0))

	_update_focus_and_carry(delta)
	_update_laser()

func _can_untuck() -> bool:
	var space := get_world_3d().direct_space_state
	var params := PhysicsRayQueryParameters3D.create(
		global_position,
		global_position + Vector3(0, NORMAL_RADIUS + 0.12, 0),
		1
	)
	params.exclude = [get_rid()]
	var hit := space.intersect_ray(params)
	return hit.is_empty()

func _update_focus_and_carry(delta: float) -> void:
	# Update carried prop smooth spring physics
	if _carried_prop != null:
		if not is_instance_valid(_carried_prop):
			_carried_prop = null
			_tractor_ring.visible = false
		else:
			var hold_pos := _cam.global_position - _cam.global_transform.basis.z * CARRY_DIST
			hold_pos.y -= 0.12
			var rb := _carried_prop as RigidBody3D
			if rb:
				var diff := hold_pos - rb.global_position
				rb.linear_velocity = diff * 14.0
				rb.angular_velocity = rb.angular_velocity.lerp(Vector3.ZERO, minf(1.0, delta * 8.0))
			_tractor_ring.visible = true
			_tractor_ring.position = Vector3(0.0, -0.14, -CARRY_DIST + 0.25)
			_tractor_ring.rotate_z(delta * 3.5)

	# Raycast for interactive objects
	_ray.force_raycast_update()
	var hit_node: Node = null
	var mode := "laser" if laser_enabled else "dot"

	if _ray.is_colliding():
		var col := _ray.get_collider()
		hit_node = _find_interactable(col)
		if hit_node != null:
			if hit_node.has_method("get_reticle_mode"):
				mode = hit_node.get_reticle_mode(_carried_prop)
			else:
				mode = "use"

	if _current_focus != hit_node:
		if _current_focus != null and is_instance_valid(_current_focus) and _current_focus.has_method("set_focused"):
			_current_focus.set_focused(false)
		_current_focus = hit_node
		if _current_focus != null and _current_focus.has_method("set_focused"):
			_current_focus.set_focused(true)

	reticle_changed.emit(mode)

func _find_interactable(node: Object) -> Node:
	var cur := node as Node
	for _i in range(4):
		if cur == null:
			return null
		if cur.has_method("interact_with_player") or cur.has_method("can_be_grabbed"):
			return cur
		cur = cur.get_parent()
	return null

func _do_interact() -> void:
	# If holding a prop, check if aiming at a receiver (e.g., BatterySocket) first
	if _carried_prop != null and is_instance_valid(_carried_prop):
		if _current_focus != null and _current_focus.has_method("accept_prop"):
			if _current_focus.accept_prop(_carried_prop):
				_carried_prop = null
				_tractor_ring.visible = false
				return
		_release_prop(false)
		return

	if _current_focus == null or not is_instance_valid(_current_focus):
		return

	if _current_focus.has_method("can_be_grabbed") and _current_focus.can_be_grabbed():
		_grab_prop(_current_focus as Node3D)
	elif _current_focus.has_method("interact_with_player"):
		_current_focus.interact_with_player(self)

func _grab_prop(prop: Node3D) -> void:
	_carried_prop = prop
	if prop.has_method("on_grabbed"):
		prop.on_grabbed(self)
	SoundSynth.play_sfx("grab", 1.0, -4.0)

func _release_prop(throw_it: bool) -> void:
	if _carried_prop == null or not is_instance_valid(_carried_prop):
		_carried_prop = null
		_tractor_ring.visible = false
		return
	var prop := _carried_prop
	_carried_prop = null
	_tractor_ring.visible = false
	if prop.has_method("on_released"):
		prop.on_released()
	if throw_it and prop is RigidBody3D:
		var dir := -_cam.global_transform.basis.z
		(prop as RigidBody3D).linear_velocity = dir * 10.5 + Vector3(0, 2.2, 0)
		SoundSynth.play_sfx("throw", 1.0, -4.0)
	else:
		SoundSynth.play_sfx("grab", 0.78, -6.0)

func _update_laser() -> void:
	if not laser_enabled:
		if _laser_dot.visible:
			_laser_dot.visible = false
		if _laser_beam.visible:
			_laser_beam.visible = false
		return
	_laser_ray.force_raycast_update()
	if _laser_ray.is_colliding():
		var pt := _laser_ray.get_collision_point()
		var nrm := _laser_ray.get_collision_normal()
		_laser_dot.visible = true
		_laser_dot.global_position = pt + nrm * 0.04
		var dist := _cam.global_position.distance_to(pt)
		_laser_beam.visible = true
		_laser_beam.scale = Vector3(1.0, dist, 1.0)
		_laser_beam.position = Vector3(0.0, -0.06, -dist * 0.5)
		_laser_beam.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		GameManager.update_laser(true, pt, nrm)
	else:
		_laser_dot.visible = false
		_laser_beam.visible = false
		GameManager.update_laser(false, Vector3.ZERO, Vector3.UP)

func _do_alien_chirp() -> void:
	_chirp_cooldown = 0.85
	SoundSynth.play_sfx("chirp", randf_range(0.95, 1.08), -3.0)
	_spawn_sonar_ring(global_position, Color(0.32, 0.96, 1.0))

	var aim_pt := global_position - _cam.global_transform.basis.z * 6.0
	_laser_ray.force_raycast_update()
	if _laser_ray.is_colliding():
		aim_pt = _laser_ray.get_collision_point()
	GameManager.emit_chirp(global_position, aim_pt)

func _spawn_sonar_ring(pos: Vector3, col: Color) -> void:
	if get_parent() == null:
		return
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.52
	ring.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.85)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	ring.global_position = pos
	get_parent().add_child(ring)

	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(11.0, 1.0, 11.0), 0.72).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.72)
	tw.chain().tween_callback(ring.queue_free)

func apply_knockback(impulse: Vector3) -> void:
	_external_knockback += impulse
	SoundSynth.play_sfx("bonk", 1.0, -3.0)

func get_camera() -> Camera3D:
	return _cam
