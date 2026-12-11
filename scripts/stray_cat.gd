extends CharacterBody3D
class_name StrayCat
## Procedural 3D comic cel-shaded cat with articulated limbs, tail, ears,
## zero-text comic thought bubbles, autonomous roaming AI, laser/yarn/fish chasing,
## AND distinct post-rescue helper & playful mischief behaviors!

signal rescued_by_player(cat_id: String)

enum AIState {
	TRAPPED,
	IDLE,
	WANDER,
	CHASE_LASER,
	CHASE_PROP,
	FOLLOW_PLAYER,
	HELP_ACTION,
	MISCHIEF,
	NAP,
	ZOOMIES,
}

var cat_id: String = "marmalade"
var role: String = "lounger" # lounger, scout, diva, pathfinder, acrobat, cloud
var fur_primary: Color = Color(0.96, 0.58, 0.22)
var fur_secondary: Color = Color(1.0, 0.94, 0.84)
var eye_color: Color = Color(0.28, 0.84, 0.42)
var collar_color: Color = Color(0.95, 0.25, 0.35)
var meow_pitch: float = 1.0
var is_fluffy: bool = false

var is_rescued: bool = false
var rescue_unlocked: bool = false # Set true once puzzle obstacle is cleared (or true for open puzzles)
var requires_fish_or_touch: bool = false
var sanctuary_pos: Vector3 = Vector3.ZERO
var roam_points: Array[Vector3] = []
var trapped_home: Vector3 = Vector3.ZERO
var trapped_can_chase_laser: bool = false
var trapped_leash_radius: float = 3.2

var state: AIState = AIState.TRAPPED
var _state_timer: float = 2.0
var _target_pos: Vector3 = Vector3.ZERO
var _target_prop: Node3D = null
var _meow_cooldown: float = 0.0
var _mischief_cooldown: float = 10.0
var _walk_phase: float = 0.0
var _tail_phase: float = 0.0
var _bubble_timer: float = 0.0
var _hop_timer: float = 0.0

# Articulated rig parts
var _body_pivot: Node3D
var _head_pivot: Node3D
var _tail_pivots: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _collar_node: Node3D
var _bubble: Sprite3D
var _toon_mats: Array[ShaderMaterial] = []

func setup(cfg: Dictionary) -> void:
	cat_id = cfg.get("id", "marmalade")
	role = cfg.get("role", "lounger")
	fur_primary = cfg.get("primary", Color(0.96, 0.58, 0.22))
	fur_secondary = cfg.get("secondary", Color(1.0, 0.94, 0.84))
	eye_color = cfg.get("eyes", Color(0.32, 0.86, 0.45))
	collar_color = cfg.get("collar", Color(0.95, 0.28, 0.38))
	meow_pitch = cfg.get("pitch", 1.0)
	is_fluffy = cfg.get("fluffy", false)
	rescue_unlocked = cfg.get("initially_unlocked", false)
	trapped_can_chase_laser = cfg.get("trapped_chase_laser", false)
	trapped_leash_radius = cfg.get("leash_radius", 3.2)
	sanctuary_pos = cfg.get("sanctuary_pos", Vector3.ZERO)
	position = cfg.get("start_pos", Vector3.ZERO)
	trapped_home = position
	if cfg.has("roam_points"):
		for pt in cfg["roam_points"]:
			roam_points.append(pt)

	collision_layer = 8
	collision_mask = 1 | 4 | 16
	floor_max_angle = deg_to_rad(50.0)
	add_to_group("cats")
	_build_collider()
	_build_comic_cat_rig()

	GameManager.register_cat(cat_id, self, fur_primary, sanctuary_pos, role)
	GameManager.player_chirped.connect(_on_player_chirped)
	GameManager.all_cats_rescued.connect(_on_all_rescued)

func unlock_rescue() -> void:
	if rescue_unlocked:
		return
	rescue_unlocked = true
	if not is_rescued:
		show_bubble("exclamation", 3.0)
		SoundSynth.play_sfx("meow", meow_pitch * 1.1, -3.0)
		velocity.y = 4.2

func _build_collider() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 0.62
	col.shape = cap
	col.position = Vector3(0, 0.34, 0)
	add_child(col)

func _add_part(parent: Node3D, mesh: Mesh, pos: Vector3, scl: Vector3, col: Color, rot_deg: Vector3 = Vector3.ZERO, outline: float = 0.016) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scl
	mi.rotation_degrees = rot_deg
	var mat := ComicMaterials.make_toon(col, outline)
	mi.material_override = mat
	_toon_mats.append(mat)
	parent.add_child(mi)
	return mi

func _build_comic_cat_rig() -> void:
	_body_pivot = Node3D.new()
	_body_pivot.position = Vector3(0, 0.34, 0)
	add_child(_body_pivot)

	var fluff := 1.18 if is_fluffy else 1.0

	# Torso (rounded pill silhouette)
	var torso := CapsuleMesh.new()
	torso.radius = 0.21 * fluff
	torso.height = 0.72
	_add_part(_body_pivot, torso, Vector3(0, 0.02, 0), Vector3(1.0, 1.0, 1.0), fur_primary, Vector3(90, 0, 0), 0.020)

	# Chest & belly accent patch
	var chest := SphereMesh.new()
	chest.radius = 0.19 * fluff
	chest.height = 0.36 * fluff
	_add_part(_body_pivot, chest, Vector3(0, -0.02, -0.22), Vector3(0.95, 0.95, 0.95), fur_secondary, Vector3.ZERO, 0.014)

	# Back stripe / calico patch detail
	var patch := SphereMesh.new()
	patch.radius = 0.16
	patch.height = 0.26
	var patch_col := fur_secondary if cat_id != "calico" else Color(0.16, 0.14, 0.20)
	_add_part(_body_pivot, patch, Vector3(0.06, 0.11, 0.08), Vector3(0.9, 0.7, 1.1), patch_col, Vector3.ZERO, 0.012)

	# Collar + glowing bell (appears when rescued!)
	_collar_node = Node3D.new()
	_collar_node.position = Vector3(0, 0.08, -0.29)
	_collar_node.visible = false
	_body_pivot.add_child(_collar_node)
	var c_torus := TorusMesh.new()
	c_torus.inner_radius = 0.13
	c_torus.outer_radius = 0.175
	_add_part(_collar_node, c_torus, Vector3.ZERO, Vector3.ONE, collar_color, Vector3(65, 0, 0), 0.012)
	var bell := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.065
	bm.height = 0.13
	bell.mesh = bm
	bell.position = Vector3(0, -0.14, -0.08)
	bell.material_override = ComicMaterials.make_toon(
		Color(1.0, 0.86, 0.24), 0.01, null, Vector2.ONE, Color(1.0, 0.82, 0.18), 1.6
	)
	_collar_node.add_child(bell)

	# Articulated Head
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0, 0.20, -0.35)
	_body_pivot.add_child(_head_pivot)

	var head_m := SphereMesh.new()
	head_m.radius = 0.22 * fluff
	head_m.height = 0.40 * fluff
	_add_part(_head_pivot, head_m, Vector3.ZERO, Vector3(1.06, 0.96, 1.0), fur_primary, Vector3.ZERO, 0.020)

	# Muzzle cheeks
	var cheek := SphereMesh.new()
	cheek.radius = 0.085
	cheek.height = 0.14
	_add_part(_head_pivot, cheek, Vector3(-0.07, -0.05, -0.17), Vector3.ONE, fur_secondary, Vector3.ZERO, 0.008)
	_add_part(_head_pivot, cheek, Vector3(0.07, -0.05, -0.17), Vector3.ONE, fur_secondary, Vector3.ZERO, 0.008)

	# Pink triangle nose
	var nose := PrismMesh.new()
	nose.size = Vector3(0.06, 0.05, 0.05)
	_add_part(_head_pivot, nose, Vector3(0, -0.02, -0.22), Vector3.ONE, Color(1.0, 0.56, 0.66), Vector3(180, 0, 0), 0.006)

	# Pointed Ears (outer + pink inner)
	for side in [-1.0, 1.0]:
		var ear := PrismMesh.new()
		ear.size = Vector3(0.14, 0.20, 0.09)
		_add_part(_head_pivot, ear, Vector3(side * 0.13, 0.21, -0.01), Vector3.ONE, fur_primary, Vector3(6, 0, -side * 16), 0.014)
		var inner_ear := PrismMesh.new()
		inner_ear.size = Vector3(0.08, 0.12, 0.04)
		_add_part(_head_pivot, inner_ear, Vector3(side * 0.13, 0.20, -0.04), Vector3.ONE, Color(1.0, 0.68, 0.76), Vector3(6, 0, -side * 16), 0.0)

		# Expressive Comic Eyes
		var eye_bg := SphereMesh.new()
		eye_bg.radius = 0.068
		eye_bg.height = 0.13
		_add_part(_head_pivot, eye_bg, Vector3(side * 0.095, 0.04, -0.175), Vector3(1.0, 1.1, 0.7), eye_color, Vector3.ZERO, 0.008)
		var pupil := SphereMesh.new()
		pupil.radius = 0.036
		pupil.height = 0.085
		_add_part(_head_pivot, pupil, Vector3(side * 0.095, 0.04, -0.215), Vector3(0.65, 1.15, 0.6), Color(0.06, 0.05, 0.10), Vector3.ZERO, 0.0)
		# Crisp white comic eye glint
		var glint := SphereMesh.new()
		glint.radius = 0.018
		glint.height = 0.036
		_add_part(_head_pivot, glint, Vector3(side * 0.095 + 0.02, 0.065, -0.232), Vector3.ONE, Color.WHITE, Vector3.ZERO, 0.0)

		# Stylized comic whiskers
		for w_idx in [-1, 1]:
			var whisk := CylinderMesh.new()
			whisk.top_radius = 0.008
			whisk.bottom_radius = 0.008
			whisk.height = 0.20
			_add_part(
				_head_pivot, whisk,
				Vector3(side * 0.19, -0.04 + float(w_idx) * 0.025, -0.16),
				Vector3.ONE, Color(0.10, 0.08, 0.15),
				Vector3(0, side * 12, 90 + side * w_idx * 12), 0.0
			)

	# 4 Articulated Legs with cute contrasting paws
	var leg_offsets := [
		Vector3(-0.12, -0.08, -0.22),
		Vector3(0.12, -0.08, -0.22),
		Vector3(-0.12, -0.08, 0.22),
		Vector3(0.12, -0.08, 0.22),
	]
	for lo in leg_offsets:
		var lp := Node3D.new()
		lp.position = lo
		_body_pivot.add_child(lp)
		var lm := CapsuleMesh.new()
		lm.radius = 0.062 * fluff
		lm.height = 0.30
		_add_part(lp, lm, Vector3(0, -0.13, 0), Vector3.ONE, fur_primary, Vector3.ZERO, 0.012)
		var paw := SphereMesh.new()
		paw.radius = 0.068
		paw.height = 0.09
		_add_part(lp, paw, Vector3(0, -0.25, -0.03), Vector3(1.0, 0.75, 1.2), fur_secondary, Vector3.ZERO, 0.010)
		_legs.append(lp)

	# Multi-segment expressive tail
	var tail_parent := _body_pivot
	var tail_start := Vector3(0, 0.10, 0.34)
	for seg_i in range(3):
		var tp := Node3D.new()
		tp.position = tail_start if seg_i == 0 else Vector3(0, 0.18, 0.04)
		tail_parent.add_child(tp)
		var tm := CapsuleMesh.new()
		tm.radius = (0.052 - float(seg_i) * 0.008) * fluff
		tm.height = 0.24
		var tcol := fur_secondary if (seg_i == 2) else fur_primary
		_add_part(tp, tm, Vector3(0, 0.10, 0.02), Vector3.ONE, tcol, Vector3(18, 0, 0), 0.012)
		_tail_pivots.append(tp)
		tail_parent = tp

	# Zero-text Comic Thought Bubble above head
	_bubble = Sprite3D.new()
	_bubble.position = Vector3(0, 1.28, 0)
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.pixel_size = 0.0078
	_bubble.visible = false
	add_child(_bubble)

func show_bubble(icon_kind: String, duration: float = 2.6) -> void:
	_bubble.texture = ComicIcons.get_icon(icon_kind)
	_bubble.visible = true
	_bubble_timer = duration

func _physics_process(delta: float) -> void:
	_meow_cooldown = maxf(0.0, _meow_cooldown - delta)
	_mischief_cooldown = maxf(0.0, _mischief_cooldown - delta)
	_hop_timer = maxf(0.0, _hop_timer - delta)

	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		_bubble.position.y = 1.28 + sin(_bubble_timer * 6.0) * 0.06
		if _bubble_timer <= 0.0:
			_bubble.visible = false

	# Gravity
	if not is_on_floor():
		velocity.y -= 17.5 * delta

	if not is_rescued:
		_tick_trapped(delta)
	else:
		_tick_rescued_ai(delta)

	move_and_slide()
	_animate_rig(delta)

func _tick_trapped(delta: float) -> void:
	# Check if rescue condition unlocked & player approaches or feeds fish!
	if rescue_unlocked:
		if is_instance_valid(GameManager.player_node):
			var dist := global_position.distance_to(GameManager.player_node.global_position)
			if dist < 2.2:
				_complete_rescue()
				return
		# Also check nearby fish!
		for fish in get_tree().get_nodes_in_group("prop_fish"):
			if fish is Node3D and fish.global_position.distance_to(global_position) < 2.5:
				_complete_rescue()
				return

	# Even while trapped (e.g., Shadow behind café glass), chase the red laser dot inside leash radius!
	if trapped_can_chase_laser and GameManager.laser_active:
		var lp := GameManager.laser_point
		if lp.distance_to(trapped_home) <= trapped_leash_radius and absf(lp.y - global_position.y) < 1.8:
			if _bubble_timer <= 0.0:
				show_bubble("laser", 1.5)
			_steer_toward(lp, 4.4, delta)
			return

	# Gentle restless pacing or looking at player
	velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 6.0))
	velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 6.0))
	if is_instance_valid(GameManager.player_node):
		var to_p := GameManager.player_node.global_position - global_position
		if to_p.length() < 12.0:
			var want_yaw := atan2(-to_p.x, -to_p.z)
			rotation.y = lerp_angle(rotation.y, want_yaw, minf(1.0, delta * 4.0))
			if _meow_cooldown <= 0.0 and to_p.length() < 8.5:
				_meow_cooldown = randf_range(5.0, 9.0)
				SoundSynth.play_sfx("meow", meow_pitch, -6.0)
				show_bubble("fish" if requires_fish_or_touch else "paw", 2.4)

func _tick_rescued_ai(delta: float) -> void:
	_state_timer -= delta

	# Priority 1: Red Laser Dot! (Core diegetic way to guide rescued cats onto plates, baskets, vents!)
	if GameManager.laser_active:
		var lp := GameManager.laser_point
		var max_v := 4.5 if role == "acrobat" else 2.2
		if lp.distance_to(global_position) < 18.0 and absf(lp.y - global_position.y) < max_v:
			if state != AIState.CHASE_LASER:
				state = AIState.CHASE_LASER
				show_bubble("laser", 2.2)
				SoundSynth.play_sfx("meow_high", meow_pitch * 1.15, -7.0)
			_target_pos = lp
			_steer_toward(_target_pos, 6.2 if role == "acrobat" else 5.2, delta)
			# Acrobat Luna can jump extra high toward elevated laser dots!
			if is_on_floor() and lp.y > global_position.y + 0.65 and _hop_timer <= 0.0:
				velocity.y = 7.4 if role == "acrobat" else 5.2
				_hop_timer = 0.9
			# Scout Shadow automatically bats levers when guided right up to them!
			if role == "scout":
				_try_bat_nearby_lever(true)
			return

	# Priority 2: Diva Mochi automatically dashes to distract nearby active PatrolBots!
	if role == "diva":
		for bot in get_tree().get_nodes_in_group("patrol_bots"):
			if bot is PatrolBot and not bot.is_disabled and bot.global_position.distance_to(global_position) < 10.5:
				state = AIState.HELP_ACTION
				_steer_toward(bot.global_position, 5.8, delta)
				if bot.global_position.distance_to(global_position) < 2.6:
					bot.distract(7.0)
					if _bubble_timer <= 0.0:
						show_bubble("heart", 2.5)
						SoundSynth.play_sfx("meow_high", meow_pitch, -5.0)
				return

	# Priority 3: Nearby Yarn Ball or Fish!
	var yummy := _find_nearby_prop(["yarn", "fish"], 8.5)
	if yummy != null and state != AIState.NAP:
		state = AIState.CHASE_PROP
		_target_prop = yummy
		_steer_toward(yummy.global_position, 4.8, delta)
		if yummy.global_position.distance_to(global_position) < 1.05:
			if yummy is RigidBody3D:
				var bat_dir := (yummy.global_position - global_position)
				bat_dir.y = 0.35
				(yummy as RigidBody3D).apply_central_impulse(bat_dir.normalized() * 4.5)
				if _bubble_timer <= 0.0:
					show_bubble("music" if (yummy as GrabbableProp).prop_kind == "yarn" else "fish", 1.8)
					SoundSynth.play_sfx("purr", meow_pitch, -8.0)
		return

	# Priority 4: Playful Mischief Triggers! (Makes rescued cats feel alive and hilariously chaotic!)
	if _mischief_cooldown <= 0.0 and state in [AIState.IDLE, AIState.WANDER]:
		if _try_start_mischief():
			return

	# State execution
	match state:
		AIState.FOLLOW_PLAYER:
			if is_instance_valid(GameManager.player_node):
				var ppos := GameManager.player_node.global_position
				var d := global_position.distance_to(ppos)
				if d > 2.6 and d < 22.0 and absf(ppos.y - global_position.y) < 3.0:
					_steer_toward(ppos, 4.8, delta)
				else:
					_brake(delta)
					if _state_timer <= 0.0:
						_pick_next_autonomous_state()
			else:
				_pick_next_autonomous_state()

		AIState.WANDER, AIState.HELP_ACTION:
			_steer_toward(_target_pos, 3.6, delta)
			if Vector2(_target_pos.x - global_position.x, _target_pos.z - global_position.z).length() < 0.85 or _state_timer <= 0.0:
				_pick_next_autonomous_state()

		AIState.ZOOMIES:
			_steer_toward(_target_pos, 7.6, delta)
			if is_on_floor() and randf() < delta * 1.6:
				velocity.y = 4.6
			if Vector2(_target_pos.x - global_position.x, _target_pos.z - global_position.z).length() < 1.2:
				_target_pos = _pick_roam_point()
			if _state_timer <= 0.0:
				_pick_next_autonomous_state()

		AIState.MISCHIEF:
			if _target_prop != null and is_instance_valid(_target_prop):
				_steer_toward(_target_prop.global_position, 5.2, delta)
				if _target_prop.global_position.distance_to(global_position) < 1.35:
					if _target_prop is ComicLever:
						(_target_prop as ComicLever).toggle_lever(true)
						show_bubble("mischief", 2.5)
					elif _target_prop is RigidBody3D:
						var push := Vector3(randf_range(-1, 1), 0.45, randf_range(-1, 1)).normalized() * 5.8
						(_target_prop as RigidBody3D).apply_central_impulse(push)
						SoundSynth.play_sfx("thud", 1.3, -7.0)
						show_bubble("mischief", 2.4)
					_target_prop = null
					_mischief_cooldown = randf_range(14.0, 24.0)
					_pick_next_autonomous_state()
			elif _state_timer <= 0.0:
				_pick_next_autonomous_state()

		AIState.NAP:
			_brake(delta)
			if _state_timer <= 0.0:
				_pick_next_autonomous_state()

		_:
			_brake(delta)
			if _state_timer <= 0.0:
				_pick_next_autonomous_state()

func _try_start_mischief() -> bool:
	_mischief_cooldown = randf_range(12.0, 22.0)
	match role:
		"lounger":
			# Marmalade either naps on a nearby pressure plate (helpful!) or bats a small prop off a table!
			var plate := _find_nearest_in_group("pressure_plates", 9.0)
			if plate != null and randf() < 0.55:
				state = AIState.HELP_ACTION
				_target_pos = plate.global_position
				_state_timer = 7.0
				show_bubble("sleep", 2.2)
				return true
			var prop := _find_nearby_prop(["can", "fish", "battery"], 7.5)
			if prop != null:
				state = AIState.MISCHIEF
				_target_prop = prop
				_state_timer = 5.0
				show_bubble("mischief", 2.4)
				return true
		"scout":
			# Shadow loves batting nearby levers!
			var lev := _find_nearest_in_group("levers", 7.0)
			if lev != null:
				state = AIState.MISCHIEF
				_target_prop = lev
				_state_timer = 5.0
				show_bubble("mischief", 2.2)
				return true
		"acrobat":
			# Luna bursts into chaotic zoomies!
			state = AIState.ZOOMIES
			_target_pos = _pick_roam_point()
			_state_timer = 6.5
			show_bubble("bolt", 3.0)
			SoundSynth.play_sfx("meow_high", meow_pitch * 1.2, -5.0)
			return true
		"diva":
			# Mochi bats shiny props away playfully
			var shiny := _find_nearby_prop(["battery", "can"], 7.5)
			if shiny != null:
				state = AIState.MISCHIEF
				_target_prop = shiny
				_state_timer = 5.0
				show_bubble("mischief", 2.2)
				return true
		"pathfinder":
			# Biscuit flops into a dramatic nap blocking paths until chirped
			state = AIState.NAP
			_state_timer = 7.5
			show_bubble("sleep", 3.2)
			return true
	return false

func _try_bat_nearby_lever(only_off: bool = false) -> void:
	for lev in get_tree().get_nodes_in_group("levers"):
		if lev is ComicLever and lev.global_position.distance_to(global_position) < 1.35:
			if not only_off or not lev.is_on:
				lev.toggle_lever(true)
				show_bubble("paw", 2.0)

func _pick_next_autonomous_state() -> void:
	var roll := randf()
	if roll < 0.25:
		state = AIState.IDLE
		_state_timer = randf_range(2.2, 4.5)
	elif roll < 0.42:
		state = AIState.NAP
		_state_timer = randf_range(4.0, 7.0)
		show_bubble("sleep", 2.6)
	elif roll < 0.65 and is_instance_valid(GameManager.player_node) and global_position.distance_to(GameManager.player_node.global_position) < 15.0:
		state = AIState.FOLLOW_PLAYER
		_state_timer = randf_range(4.5, 8.0)
	else:
		state = AIState.WANDER
		_target_pos = _pick_roam_point()
		_state_timer = randf_range(5.0, 9.0)

func _pick_roam_point() -> Vector3:
	if roam_points.size() > 0:
		return roam_points[randi() % roam_points.size()]
	return sanctuary_pos + Vector3(randf_range(-5.0, 5.0), 0.0, randf_range(-5.0, 5.0))

func _find_nearby_prop(kinds: Array[String], max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_d := max_dist
	for p in get_tree().get_nodes_in_group("props"):
		if p is GrabbableProp:
			var gp: GrabbableProp = p
			if kinds.has(gp.prop_kind) and not gp.is_grabbed:
				var d: float = gp.global_position.distance_to(global_position)
				if d < best_d and absf(gp.global_position.y - global_position.y) < 1.6:
					best_d = d
					best = gp
	return best

func _find_nearest_in_group(group_name: String, max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_d := max_dist
	for n in get_tree().get_nodes_in_group(group_name):
		if n is Node3D:
			var n3: Node3D = n
			var d: float = n3.global_position.distance_to(global_position)
			if d < best_d and absf(n3.global_position.y - global_position.y) < 1.8:
				best_d = d
				best = n3
	return best

func _steer_toward(pt: Vector3, spd: float, delta: float) -> void:
	var diff := pt - global_position
	diff.y = 0.0
	if diff.length() < 0.32:
		_brake(delta)
		return
	var dir := diff.normalized()
	velocity.x = lerpf(velocity.x, dir.x * spd, minf(1.0, delta * 8.0))
	velocity.z = lerpf(velocity.z, dir.z * spd, minf(1.0, delta * 8.0))
	var want_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, want_yaw, minf(1.0, delta * 9.0))
	# Little hop if blocked by a low step
	if is_on_wall() and is_on_floor() and _hop_timer <= 0.0:
		velocity.y = 4.6
		_hop_timer = 0.75

func _brake(delta: float) -> void:
	velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 8.0))
	velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 8.0))

func _animate_rig(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	_tail_phase += delta * (5.5 if is_rescued else 3.2)

	if state == AIState.NAP:
		_body_pivot.position.y = lerpf(_body_pivot.position.y, 0.21, minf(1.0, delta * 6.0))
		_head_pivot.rotation_degrees.x = lerpf(_head_pivot.rotation_degrees.x, 22.0, minf(1.0, delta * 6.0))
	else:
		var bounce := absf(sin(_walk_phase)) * minf(spd * 0.015, 0.06)
		_body_pivot.position.y = lerpf(_body_pivot.position.y, 0.34 + bounce, minf(1.0, delta * 12.0))
		_head_pivot.rotation_degrees.x = lerpf(_head_pivot.rotation_degrees.x, 0.0, minf(1.0, delta * 8.0))

	if spd > 0.25:
		_walk_phase += delta * spd * 3.2
		var swing := sin(_walk_phase) * 34.0
		_legs[0].rotation_degrees.x = swing
		_legs[1].rotation_degrees.x = -swing
		_legs[2].rotation_degrees.x = -swing
		_legs[3].rotation_degrees.x = swing
	else:
		for l in _legs:
			l.rotation_degrees.x = lerpf(l.rotation_degrees.x, 0.0, minf(1.0, delta * 10.0))

	# Expressive swishing tail!
	for idx in range(_tail_pivots.size()):
		var tp := _tail_pivots[idx]
		var upright := 16.0 if is_rescued else -10.0
		tp.rotation_degrees.x = upright + sin(_tail_phase + float(idx) * 0.8) * 10.0
		tp.rotation_degrees.z = cos(_tail_phase * 0.9 + float(idx) * 0.9) * 18.0

func _on_player_chirped(origin: Vector3, aim_point: Vector3) -> void:
	var dist := origin.distance_to(global_position)
	if not is_rescued:
		# Unrescued cats echo back with a visible sonar ring & meow across the city!
		if dist < 60.0:
			get_tree().create_timer(clampf(dist * 0.015, 0.12, 0.65)).timeout.connect(func():
				if is_instance_valid(self) and not is_rescued:
					SoundSynth.play_sfx("meow", meow_pitch, clampf(-2.0 - dist * 0.28, -18.0, -2.0))
					show_bubble("music", 3.0)
					_spawn_echo_ring()
			)
	else:
		if dist < 24.0:
			# Pathfinder Biscuit points toward the nearest UNRESCUED cat when chirped!
			if role == "pathfinder":
				var unrescued := GameManager.get_unrescued_cats()
				if unrescued.size() > 0:
					var nearest: Node3D = unrescued[0]
					var nd := global_position.distance_to(nearest.global_position)
					for u in unrescued:
						var ud := global_position.distance_to(u.global_position)
						if ud < nd:
							nd = ud
							nearest = u
					state = AIState.HELP_ACTION
					var dir := (nearest.global_position - global_position)
					dir.y = 0.0
					if dir.length() > 0.2:
						_target_pos = global_position + dir.normalized() * minf(dir.length(), 8.0)
					_state_timer = 5.5
					show_bubble("paw", 3.2)
					SoundSynth.play_sfx("meow_high", meow_pitch, -4.0)
					return

			# Other rescued cats trot toward player or where player aimed
			state = AIState.HELP_ACTION
			_target_pos = aim_point if aim_point.distance_to(global_position) < 16.0 else origin
			_state_timer = 5.5
			show_bubble("heart", 2.2)
			SoundSynth.play_sfx("meow_high", meow_pitch, -6.0)

func _on_all_rescued() -> void:
	# All 6 rescued cats gather happily around the sunlit Central Sanctuary Fountain!
	state = AIState.HELP_ACTION
	_target_pos = sanctuary_pos
	_state_timer = 14.0
	show_bubble("heart", 8.0)

func _spawn_echo_ring() -> void:
	if get_parent() == null:
		return
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.35
	tm.outer_radius = 0.48
	ring.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.78, 0.22, 0.90)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.72, 0.18)
	mat.emission_energy_multiplier = 3.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	ring.global_position = global_position + Vector3(0, 0.65, 0)
	get_parent().add_child(ring)
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(9.5, 1.0, 9.5), 0.95).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.95)
	tw.chain().tween_callback(ring.queue_free)

func _complete_rescue() -> void:
	if is_rescued:
		return
	is_rescued = true
	_collar_node.visible = true
	state = AIState.FOLLOW_PLAYER
	_state_timer = 6.0
	velocity.y = 5.4
	show_bubble("heart", 4.0)
	GameManager.mark_cat_rescued(cat_id)
	rescued_by_player.emit(cat_id)

func interact_with_player(_player: Node3D) -> void:
	if not is_rescued and rescue_unlocked:
		_complete_rescue()
	elif not is_rescued:
		SoundSynth.play_sfx("meow", meow_pitch, -4.0)
		show_bubble("exclamation", 2.2)
	else:
		# Petting a rescued cat makes them purr, hop happily, and follow you!
		SoundSynth.play_sfx("purr", meow_pitch, -3.0)
		show_bubble("heart", 2.8)
		if is_on_floor():
			velocity.y = 3.8
		state = AIState.FOLLOW_PLAYER
		_state_timer = 7.0

func get_reticle_mode(_carried: Node3D) -> String:
	return "pet"

func set_focused(focused: bool) -> void:
	for mat in _toon_mats:
		mat.set_shader_parameter("highlight_pulse", 0.7 if focused else 0.0)
