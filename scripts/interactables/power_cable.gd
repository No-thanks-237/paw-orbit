extends Node3D
class_name PowerCable
## Physical 3D glowing conduit cable connecting switches/sockets/valves to doors
## so puzzle logic is 100% visually readable with zero text.

var _mat: ShaderMaterial

func setup(points: Array[Vector3], on_color: Color = Color(0.25, 1.0, 0.55), radius: float = 0.075) -> void:
	_mat = ComicMaterials.make_cable(on_color)
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var dist := a.distance_to(b)
		if dist < 0.02:
			continue
		var seg := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = radius
		cm.bottom_radius = radius
		cm.height = dist
		cm.radial_segments = 8
		seg.mesh = cm
		seg.material_override = _mat
		add_child(seg)
		seg.position = (a + b) * 0.5
		var dir := (b - a).normalized()
		if absf(dir.dot(Vector3.UP)) > 0.99:
			seg.basis = Basis.IDENTITY
		else:
			seg.basis = Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5)

		# Corner joint node
		var joint := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = radius * 1.35
		sm.height = radius * 2.7
		joint.mesh = sm
		joint.material_override = _mat
		joint.position = a
		add_child(joint)

func set_powered(on: bool) -> void:
	if _mat:
		_mat.set_shader_parameter("powered", 1.0 if on else 0.0)
