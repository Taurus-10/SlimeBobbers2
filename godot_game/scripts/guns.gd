class_name Guns
extends RefCounted

const SKINS := [
	{"name": "Default", "cost": 0, "color": Color(0.6, 0.62, 0.66)},
	{"name": "Toxic", "cost": 150, "color": Color(0.4, 0.95, 0.3)},
	{"name": "Carbon", "cost": 300, "color": Color(0.09, 0.09, 0.11)},
	{"name": "Crimson", "cost": 400, "color": Color(0.82, 0.1, 0.12)},
	{"name": "Royal", "cost": 500, "color": Color(0.42, 0.3, 0.95)},
	{"name": "Gold", "cost": 600, "color": Color(1.0, 0.82, 0.25)},
]


static func combined_aabb(root: Node3D, node: Node) -> AABB:
	var out := AABB()
	var started := false
	for child in node.get_children():
		if child is MeshInstance3D:
			var t: Transform3D = root.global_transform.affine_inverse() * child.global_transform
			var a: AABB = t * child.get_aabb()
			out = a if not started else out.merge(a)
			started = true
		if child.get_child_count() > 0:
			var ca := combined_aabb(root, child)
			if ca.size.length() > 0.0:
				out = ca if not started else out.merge(ca)
				started = true
	return out


static func fit_centered(model: Node3D, target: float) -> void:
	var box := combined_aabb(model, model)
	var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
	if longest < 0.0001:
		return
	var s := target / longest
	model.scale = Vector3(s, s, s)
	model.position -= box.get_center() * s


static func tint_body(node: Node, color: Color) -> void:
	for c in node.get_children():
		if c is MeshInstance3D and c.material_override is StandardMaterial3D:
			var m: StandardMaterial3D = c.material_override
			if not m.emission_enabled:
				var m2: StandardMaterial3D = m.duplicate()
				m2.albedo_color = color
				c.material_override = m2

static func _metal(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.7
	m.roughness = 0.35
	return m


static func _glow(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 3.5
	return m


static func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.position = pos
	mi.material_override = mat
	return mi


static func _tube(radius: float, length: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = length
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.position = pos
	mi.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	mi.material_override = mat
	return mi


static func _vcyl(bottom_r: float, top_r: float, length: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = bottom_r
	c.top_radius = top_r
	c.height = length
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.position = pos
	mi.material_override = mat
	return mi


static func player_launcher(tint: Color) -> Node3D:
	var g := Node3D.new()
	var dark := _metal(Color(0.13, 0.14, 0.17))
	var mid := _metal(Color(0.22, 0.23, 0.27))
	var lit := _glow(tint)
	g.add_child(_box(Vector3(0.14, 0.17, 0.46), Vector3(0, 0, 0), dark))
	g.add_child(_box(Vector3(0.09, 0.05, 0.4), Vector3(0, 0.11, -0.03), mid))
	g.add_child(_tube(0.05, 0.34, Vector3(0, 0.0, -0.34), mid))
	g.add_child(_box(Vector3(0.09, 0.22, 0.11), Vector3(0, -0.17, 0.14), dark))
	g.add_child(_box(Vector3(0.05, 0.05, 0.1), Vector3(0.1, 0.0, -0.08), lit))
	g.add_child(_box(Vector3(0.05, 0.05, 0.1), Vector3(-0.1, 0.0, -0.08), lit))
	g.add_child(_tube(0.055, 0.06, Vector3(0, 0, -0.5), lit))
	return g


static func shotgun() -> Node3D:
	var g := Node3D.new()
	var steel := _metal(Color(0.18, 0.19, 0.22))
	var wood := _metal(Color(0.32, 0.19, 0.09))
	wood.metallic = 0.1
	wood.roughness = 0.7
	g.add_child(_box(Vector3(0.16, 0.16, 0.34), Vector3(0, 0, 0.02), steel))
	g.add_child(_tube(0.05, 0.62, Vector3(0.05, 0.03, -0.42), steel))
	g.add_child(_tube(0.05, 0.62, Vector3(-0.05, 0.03, -0.42), steel))
	g.add_child(_box(Vector3(0.14, 0.09, 0.16), Vector3(0, -0.09, -0.3), steel))
	g.add_child(_box(Vector3(0.1, 0.15, 0.32), Vector3(0, -0.05, 0.3), wood))
	return g


static func smg() -> Node3D:
	var g := Node3D.new()
	var steel := _metal(Color(0.16, 0.17, 0.2))
	var dark := _metal(Color(0.1, 0.1, 0.12))
	g.add_child(_box(Vector3(0.12, 0.14, 0.4), Vector3(0, 0, 0.0), steel))
	g.add_child(_tube(0.035, 0.3, Vector3(0, 0.02, -0.34), dark))
	g.add_child(_box(Vector3(0.08, 0.22, 0.1), Vector3(0, -0.2, 0.02), dark))
	g.add_child(_box(Vector3(0.08, 0.16, 0.1), Vector3(0, -0.15, 0.2), dark))
	g.add_child(_box(Vector3(0.06, 0.1, 0.18), Vector3(0, 0.02, 0.3), dark))
	return g


static func sniper() -> Node3D:
	var g := Node3D.new()
	var steel := _metal(Color(0.14, 0.15, 0.18))
	var dark := _metal(Color(0.08, 0.08, 0.1))
	g.add_child(_box(Vector3(0.1, 0.12, 0.6), Vector3(0, 0, 0.1), steel))
	g.add_child(_tube(0.03, 0.95, Vector3(0, 0.03, -0.55), dark))
	g.add_child(_tube(0.045, 0.22, Vector3(0, 0.14, -0.05), dark))
	g.add_child(_tube(0.06, 0.04, Vector3(0, 0.14, -0.17), steel))
	g.add_child(_box(Vector3(0.08, 0.16, 0.12), Vector3(0, -0.14, 0.18), dark))
	g.add_child(_box(Vector3(0.09, 0.14, 0.34), Vector3(0, -0.02, 0.42), steel))
	return g


static func satan_rifle() -> Node3D:
	var g := Node3D.new()
	var black := _metal(Color(0.08, 0.05, 0.06))
	var red := _glow(Color(0.95, 0.15, 0.1))
	g.add_child(_box(Vector3(0.2, 0.22, 0.75), Vector3(0, 0, 0), black))
	g.add_child(_tube(0.06, 0.85, Vector3(0, 0.03, -0.6), black))
	g.add_child(_box(Vector3(0.06, 0.06, 0.5), Vector3(0.12, 0.05, -0.1), red))
	g.add_child(_box(Vector3(0.06, 0.06, 0.5), Vector3(-0.12, 0.05, -0.1), red))
	g.add_child(_tube(0.07, 0.08, Vector3(0, 0.03, -1.02), red))
	g.add_child(_box(Vector3(0.12, 0.26, 0.14), Vector3(0, -0.22, 0.2), black))
	return g


static func steel_bat() -> Node3D:
	var g := Node3D.new()
	var steel := _metal(Color(0.62, 0.64, 0.68))
	steel.metallic = 0.95
	steel.roughness = 0.18
	var grip := StandardMaterial3D.new()
	grip.albedo_color = Color(0.08, 0.08, 0.1)
	grip.roughness = 0.9
	g.add_child(_vcyl(0.034, 0.034, 0.05, Vector3(0, 0.02, 0), steel))
	g.add_child(_vcyl(0.026, 0.026, 0.24, Vector3(0, 0.16, 0), grip))
	g.add_child(_vcyl(0.028, 0.055, 0.26, Vector3(0, 0.41, 0), steel))
	g.add_child(_vcyl(0.058, 0.058, 0.32, Vector3(0, 0.7, 0), steel))
	g.add_child(_vcyl(0.06, 0.06, 0.05, Vector3(0, 0.88, 0), steel))
	return g
