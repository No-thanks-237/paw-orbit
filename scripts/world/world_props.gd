extends RefCounted
class_name WorldProps
## Modular builders for detailed 3D comic architecture, interiors, street dressing,
## mirrors, neon pictogram signs (zero text!), trees, vehicles, and the Central Sanctuary Fountain.

static func add_solid_box(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	mat: Material,
	rot_deg: Vector3 = Vector3.ZERO,
	layer: int = 1
) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation_degrees = rot_deg
	sb.collision_layer = layer
	sb.collision_mask = 0

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	col.shape = bs
	sb.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	sb.add_child(mi)

	parent.add_child(sb)
	return sb

static func add_visual_box(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	mat: Material,
	rot_deg: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi

static func add_ramp(
	parent: Node3D,
	start_pt: Vector3,
	end_pt: Vector3,
	width: float,
	mat: Material,
	thickness: float = 0.28
) -> StaticBody3D:
	var mid := (start_pt + end_pt) * 0.5
	var delta := end_pt - start_pt
	var horiz_len := Vector2(delta.x, delta.z).length()
	var length := delta.length()
	var yaw := atan2(delta.x, delta.z)
	var pitch := -atan2(delta.y, maxf(horiz_len, 0.001))

	var sb := StaticBody3D.new()
	sb.position = mid - Vector3(0, thickness * 0.5, 0)
	sb.rotation = Vector3(pitch, yaw, 0.0)
	sb.collision_layer = 1
	sb.collision_mask = 0

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, thickness, length + 0.12)
	col.shape = bs
	sb.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bs.size
	mi.mesh = bm
	mi.material_override = mat
	sb.add_child(mi)

	parent.add_child(sb)
	return sb

static func add_streetlamp(parent: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var dark_metal := ComicMaterials.make_toon(Color(0.18, 0.20, 0.28), 0.018, null, Vector2.ONE, Color.BLACK, 0.0, 0.15, "metal_dark")
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.09
	pm.bottom_radius = 0.14
	pm.height = 4.6
	pole.mesh = pm
	pole.position = Vector3(0, 2.3, 0)
	pole.material_override = dark_metal
	root.add_child(pole)

	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(0.12, 0.12, 1.05)
	arm.mesh = am
	arm.position = Vector3(0, 4.45, 0.42)
	arm.material_override = dark_metal
	root.add_child(arm)

	var globe := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 0.28
	gm.height = 0.56
	globe.mesh = gm
	globe.position = Vector3(0, 4.24, 0.86)
	globe.material_override = ComicMaterials.make_toon(
		Color(1.0, 0.94, 0.68), 0.015, null, Vector2.ONE, Color(1.0, 0.86, 0.44), 2.0, 0.0, "lamp_glow"
	)
	root.add_child(globe)

	var col_sb := StaticBody3D.new()
	col_sb.collision_layer = 1
	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 0.16
	cs.height = 4.6
	col.shape = cs
	col.position = Vector3(0, 2.3, 0)
	col_sb.add_child(col)
	root.add_child(col_sb)

static func add_comic_tree(parent: Node3D, pos: Vector3, scale_f: float = 1.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_f
	parent.add_child(root)

	# Planter box
	var stone_mat := ComicMaterials.make_toon(Color(0.82, 0.78, 0.72), 0.02, null, Vector2.ONE, Color.BLACK, 0.0, 0.16, "planter_stone")
	add_solid_box(root, Vector3(0, 0.35, 0), Vector3(1.9, 0.70, 1.9), stone_mat)

	# Trunk
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.18
	tm.bottom_radius = 0.28
	tm.height = 2.6
	trunk.mesh = tm
	trunk.position = Vector3(0, 1.65, 0)
	trunk.material_override = ComicMaterials.make_toon(Color(0.50, 0.32, 0.20), 0.02, null, Vector2.ONE, Color.BLACK, 0.0, 0.16, "tree_bark")
	root.add_child(trunk)

	# Puffy comic foliage clusters
	var leaf_main := ComicMaterials.make_toon(Color(0.28, 0.74, 0.36), 0.028, null, Vector2.ONE, Color.BLACK, 0.0, 0.14, "tree_leaf_a")
	var leaf_hi := ComicMaterials.make_toon(Color(0.46, 0.86, 0.42), 0.024, null, Vector2.ONE, Color.BLACK, 0.0, 0.12, "tree_leaf_b")
	var puffs := [
		[Vector3(0, 3.4, 0), 1.35, leaf_main],
		[Vector3(0.85, 2.95, 0.35), 0.95, leaf_hi],
		[Vector3(-0.78, 3.05, -0.45), 1.02, leaf_main],
		[Vector3(0.15, 4.1, -0.25), 0.88, leaf_hi],
	]
	for pf in puffs:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = pf[1]
		sm.height = pf[1] * 1.85
		mi.mesh = sm
		mi.position = pf[0]
		mi.material_override = pf[2]
		root.add_child(mi)

static func add_bench(parent: Node3D, pos: Vector3, rot_y: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)

	var wood := ComicMaterials.make_toon(Color(0.76, 0.48, 0.26), 0.018, ComicMaterials.get_wood_texture(), Vector2(1.5, 1.0), Color.BLACK, 0.0, 0.14, "bench_wood")
	var iron := ComicMaterials.make_toon(Color(0.20, 0.22, 0.30), 0.016, null, Vector2.ONE, Color.BLACK, 0.0, 0.14, "metal_dark")
	add_solid_box(root, Vector3(0, 0.52, 0), Vector3(2.2, 0.12, 0.68), wood)
	add_solid_box(root, Vector3(0, 0.95, -0.28), Vector3(2.2, 0.52, 0.10), wood, Vector3(-12, 0, 0))
	add_solid_box(root, Vector3(-0.85, 0.26, 0), Vector3(0.14, 0.52, 0.58), iron)
	add_solid_box(root, Vector3(0.85, 0.26, 0), Vector3(0.14, 0.52, 0.58), iron)

static func add_striped_awning(parent: Node3D, pos: Vector3, size: Vector3, c1: Color, c2: Color, key: String, rot_deg: Vector3 = Vector3(20, 0, 0)) -> void:
	var tex := ComicMaterials.get_stripe_texture(c1, c2, key)
	var mat := ComicMaterials.make_toon(Color.WHITE, 0.022, tex, Vector2(3.0, 1.0))
	add_solid_box(parent, pos, size, mat, rot_deg)

static func add_pictogram_sign(parent: Node3D, pos: Vector3, size: Vector2, kind: String, bg: Color, accent: Color, rot_y: float = 0.0) -> void:
	var tex := ComicIcons.get_sign_pictogram(kind, bg, accent)
	var mat := ComicMaterials.make_toon(Color.WHITE, 0.02, tex, Vector2.ONE, accent, 0.65, 0.0)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, size.y, 0.16)
	mi.mesh = bm
	mi.position = pos
	mi.rotation.y = rot_y
	mi.material_override = mat
	parent.add_child(mi)

static func add_comic_van(parent: Node3D, pos: Vector3, rot_y: float = 0.0, body_color: Color = Color(0.24, 0.72, 0.88)) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)

	var body_mat := ComicMaterials.make_toon(body_color, 0.026)
	var cream := ComicMaterials.make_toon(Color(0.98, 0.95, 0.86), 0.022)
	var tire_mat := ComicMaterials.make_toon(Color(0.14, 0.14, 0.20), 0.018)
	var glass := ComicMaterials.make_toon(Color(0.68, 0.88, 0.98), 0.014, null, Vector2.ONE, Color(0.45, 0.76, 0.92), 0.25)

	add_solid_box(root, Vector3(0, 0.92, 0), Vector3(2.2, 1.15, 4.6), body_mat)
	add_solid_box(root, Vector3(0, 1.82, 0.25), Vector3(2.05, 0.88, 3.3), cream)
	add_visual_box(root, Vector3(0, 1.78, -1.42), Vector3(1.75, 0.62, 0.12), glass)
	# Headlights
	var hl := ComicMaterials.make_toon(Color(1.0, 0.96, 0.65), 0.012, null, Vector2.ONE, Color(1.0, 0.92, 0.45), 1.8)
	for sx in [-0.72, 0.72]:
		add_visual_box(root, Vector3(sx, 0.86, -2.32), Vector3(0.36, 0.24, 0.10), hl)
	# 4 Wheels
	for wz in [-1.35, 1.35]:
		for wx in [-1.05, 1.05]:
			var w := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.42
			wm.bottom_radius = 0.42
			wm.height = 0.30
			w.mesh = wm
			w.position = Vector3(wx, 0.42, wz)
			w.rotation_degrees = Vector3(0, 0, 90)
			w.material_override = tire_mat
			root.add_child(w)

static func add_ac_unit(parent: Node3D, pos: Vector3, rot_y: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var mat := ComicMaterials.make_toon(Color(0.84, 0.86, 0.88), 0.020, null, Vector2.ONE, Color.BLACK, 0.0, 0.15, "ac_metal")
	add_solid_box(root, Vector3.ZERO, Vector3(1.55, 0.92, 0.96), mat)
	var grill := MeshInstance3D.new()
	var gm := CylinderMesh.new()
	gm.top_radius = 0.32
	gm.bottom_radius = 0.32
	gm.height = 0.12
	grill.mesh = gm
	grill.rotation_degrees = Vector3(90, 0, 0)
	grill.position = Vector3(-0.22, 0, 0.46)
	grill.material_override = ComicMaterials.make_toon(Color(0.18, 0.20, 0.26), 0.012, null, Vector2.ONE, Color.BLACK, 0.0, 0.15, "metal_dark")
	root.add_child(grill)

static func add_window_facade(parent: Node3D, pos: Vector3, size: Vector2, rot_y: float = 0.0, warm_glow: bool = true) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)

	var frame := ComicMaterials.make_toon(Color(0.96, 0.94, 0.88), 0.016, null, Vector2.ONE, Color.BLACK, 0.0, 0.12, "win_frame")
	var pane_col := Color(1.0, 0.88, 0.56) if warm_glow else Color(0.58, 0.78, 0.94)
	var em_col := Color(1.0, 0.78, 0.35) if warm_glow else Color(0.35, 0.60, 0.85)
	var pane := ComicMaterials.make_toon(pane_col, 0.0, null, Vector2.ONE, em_col, 0.55 if warm_glow else 0.15, 0.0)

	add_visual_box(root, Vector3(0, 0, 0), Vector3(size.x + 0.24, size.y + 0.24, 0.14), frame)
	add_visual_box(root, Vector3(0, 0, 0.06), Vector3(size.x, size.y, 0.08), pane)
	# Cross muntin bars
	add_visual_box(root, Vector3(0, 0, 0.11), Vector3(size.x + 0.05, 0.10, 0.08), frame)
	add_visual_box(root, Vector3(0, 0, 0.11), Vector3(0.10, size.y + 0.05, 0.08), frame)
	# Flower sill
	add_visual_box(root, Vector3(0, -size.y * 0.5 - 0.14, 0.16), Vector3(size.x + 0.32, 0.16, 0.30), ComicMaterials.make_toon(Color(0.84, 0.44, 0.32), 0.015))

static func add_sanctuary_fountain(parent: Node3D, pos: Vector3, cat_defs: Array[Dictionary]) -> Array[Vector3]:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var stone := ComicMaterials.make_toon(Color(0.92, 0.88, 0.80), 0.026, ComicMaterials.get_cobble_texture(), Vector2(2.0, 2.0))
	var trim := ComicMaterials.make_toon(Color(0.98, 0.76, 0.34), 0.022)

	# Raised octagonal sanctuary dais
	var base := StaticBody3D.new()
	base.collision_layer = 1
	var bcol := CollisionShape3D.new()
	var bcs := CylinderShape3D.new()
	bcs.radius = 4.4
	bcs.height = 0.45
	bcol.shape = bcs
	bcol.position = Vector3(0, 0.225, 0)
	base.add_child(bcol)
	var bm := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 4.35
	bcyl.bottom_radius = 4.65
	bcyl.height = 0.45
	bcyl.radial_segments = 16
	bm.mesh = bcyl
	bm.position = Vector3(0, 0.225, 0)
	bm.material_override = stone
	base.add_child(bm)
	root.add_child(base)

	# Central Golden Cat Monument Pillar
	var pillar := StaticBody3D.new()
	pillar.collision_layer = 1
	var pcol := CollisionShape3D.new()
	var pcs := CylinderShape3D.new()
	pcs.radius = 1.15
	pcs.height = 3.2
	pcol.shape = pcs
	pcol.position = Vector3(0, 1.8, 0)
	pillar.add_child(pcol)
	var pm := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = 0.88
	pcyl.bottom_radius = 1.18
	pcyl.height = 2.6
	pm.mesh = pcyl
	pm.position = Vector3(0, 1.75, 0)
	pm.material_override = stone
	pillar.add_child(pm)
	root.add_child(pillar)

	# Stylized Golden Cat Head Sculpture on top of fountain!
	var head := MeshInstance3D.new()
	var hsm := SphereMesh.new()
	hsm.radius = 0.72
	hsm.height = 1.32
	head.mesh = hsm
	head.position = Vector3(0, 3.55, 0)
	head.material_override = trim
	root.add_child(head)
	for side in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var em := PrismMesh.new()
		em.size = Vector3(0.45, 0.65, 0.30)
		ear.mesh = em
		ear.position = Vector3(side * 0.42, 4.22, 0)
		ear.rotation_degrees = Vector3(0, 0, -side * 16)
		ear.material_override = trim
		root.add_child(ear)

	# 6 Diegetic Plush Cat Sanctuary Cushions arranged around the fountain!
	var cushion_positions: Array[Vector3] = []
	for i in range(cat_defs.size()):
		var ang := float(i) * (TAU / float(cat_defs.size())) + PI * 0.16
		var local_p := Vector3(cos(ang) * 2.95, 0.56, sin(ang) * 2.95)
		cushion_positions.append(pos + local_p + Vector3(0, 0.25, 0))

		var cush := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.66
		cm.bottom_radius = 0.74
		cm.height = 0.22
		cush.mesh = cm
		cush.position = local_p
		var cat_col: Color = cat_defs[i]["primary"]
		cush.material_override = ComicMaterials.make_toon(cat_col.darkened(0.18), 0.018)
		root.add_child(cush)

		# Glowing halo ring (lights up brightly when that cat is rescued!)
		var halo := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.68
		tm.outer_radius = 0.80
		halo.mesh = tm
		halo.position = local_p + Vector3(0, -0.04, 0)
		var hmat := ComicMaterials.make_toon(
			Color(0.24, 0.22, 0.32), 0.012, null, Vector2.ONE, Color.BLACK, 0.0
		)
		halo.material_override = hmat
		root.add_child(halo)
		GameManager.register_sanctuary_beacon(cat_defs[i]["id"], halo)

	return cushion_positions
