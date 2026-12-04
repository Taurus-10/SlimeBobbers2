extends Node3D

const AREAS := [
	{"c": Vector2(0, 0),    "s": Vector2(44, 44), "col": Color(0.30, 0.32, 0.37), "acc": Color(0.85, 0.85, 1.0), "theme": "hub"},
	{"c": Vector2(0, -72),  "s": Vector2(64, 64), "col": Color(0.17, 0.42, 0.20), "acc": Color(0.4, 1.0, 0.5),  "theme": "grass"},
	{"c": Vector2(0, 72),   "s": Vector2(64, 64), "col": Color(0.52, 0.70, 0.85), "acc": Color(0.7, 0.95, 1.0), "theme": "ice"},
	{"c": Vector2(72, 0),   "s": Vector2(64, 64), "col": Color(0.28, 0.07, 0.05), "acc": Color(1.0, 0.45, 0.1), "theme": "lava"},
	{"c": Vector2(-72, 0),  "s": Vector2(64, 64), "col": Color(0.10, 0.11, 0.16), "acc": Color(0.2, 0.9, 1.0),  "theme": "tech"},
]
const BRIDGES := [
	{"c": Vector2(0, -41), "s": Vector2(10, 22)},
	{"c": Vector2(0, 41),  "s": Vector2(10, 22)},
	{"c": Vector2(41, 0),  "s": Vector2(22, 10)},
	{"c": Vector2(-41, 0), "s": Vector2(22, 10)},
]

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("map")
	_rng.seed = 20240607
	for b in BRIDGES:
		_floor(b["c"], b["s"], Color(0.22, 0.22, 0.26))
		_rim(b["c"], b["s"], Color(0.7, 0.7, 0.85))
	for a in AREAS:
		_floor(a["c"], a["s"], a["col"])
		_rim(a["c"], a["s"], a["acc"])
		_decorate(a)


func _dim(c: Color, f: float) -> Color:
	return Color(c.r * f, c.g * f, c.b * f, 1.0)


func _mat(albedo: Color, emission := Color(0, 0, 0), energy := 0.0, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = rough
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	if albedo.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _floor(c: Vector2, s: Vector2, col: Color) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.position = Vector3(c.x, -0.5, c.y)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(s.x, 1, s.y)
	mi.mesh = bm
	mi.material_override = _mat(col)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(s.x, 1, s.y)
	cs.shape = bs
	body.add_child(cs)
	add_child(body)


func _collider(pos: Vector3, shape: Shape3D, rot := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.rotation = rot
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


func _deco(mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	add_child(mi)
	return mi


func _rim(c: Vector2, s: Vector2, acc: Color) -> void:
	var mat := _mat(_dim(acc, 0.35), acc, 3.0)
	var t := 0.6
	var hy := 0.35
	for sz in [-1.0, 1.0]:
		var bm := BoxMesh.new()
		bm.size = Vector3(s.x, hy, t)
		_deco(bm, Vector3(c.x, hy * 0.5, c.y + sz * (s.y * 0.5 - t * 0.5)), mat)
	for sx in [-1.0, 1.0]:
		var bm2 := BoxMesh.new()
		bm2.size = Vector3(t, hy, s.y)
		_deco(bm2, Vector3(c.x + sx * (s.x * 0.5 - t * 0.5), hy * 0.5, c.y), mat)


func _rand_pos(c: Vector2, s: Vector2) -> Vector3:
	var hx := s.x * 0.5 - 5.0
	var hz := s.y * 0.5 - 5.0
	return Vector3(c.x + _rng.randf_range(-hx, hx), 0.0, c.y + _rng.randf_range(-hz, hz))


func _decorate(a: Dictionary) -> void:
	var c: Vector2 = a["c"]
	var s: Vector2 = a["s"]
	var acc: Color = a["acc"]
	match String(a["theme"]):
		"grass":
			for i in 8:
				_tree(_rand_pos(c, s))
			for i in 5:
				_rock(_rand_pos(c, s), Color(0.35, 0.4, 0.3))
		"ice":
			for i in 11:
				_crystal(_rand_pos(c, s), acc)
		"lava":
			for i in 10:
				_lava_patch(_rand_pos(c, s))
			for i in 4:
				_rock(_rand_pos(c, s), Color(0.14, 0.09, 0.09))
			for i in 3:
				_pillar(_rand_pos(c, s), acc, _rng.randf_range(5.0, 8.0))
		"tech":
			for i in 9:
				_pillar(_rand_pos(c, s), acc, _rng.randf_range(3.0, 9.0))
		"hub":
			var hx := s.x * 0.5 - 4.0
			var hz := s.y * 0.5 - 4.0
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_pillar(Vector3(c.x + sx * hx, 0.0, c.y + sz * hz), acc, 5.0)


func _tree(p: Vector3) -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.3
	trunk.bottom_radius = 0.4
	trunk.height = 2.0
	_deco(trunk, Vector3(p.x, 1.0, p.z), _mat(Color(0.4, 0.25, 0.12)))
	var leaves := CylinderMesh.new()
	leaves.top_radius = 0.0
	leaves.bottom_radius = _rng.randf_range(1.3, 1.9)
	leaves.height = _rng.randf_range(2.6, 3.6)
	_deco(leaves, Vector3(p.x, 2.0 + leaves.height * 0.5 - 0.3, p.z), _mat(Color(0.2, 0.6, 0.25)))
	var shape := CylinderShape3D.new()
	shape.radius = 0.45
	shape.height = 2.0
	_collider(Vector3(p.x, 1.0, p.z), shape)


func _rock(p: Vector3, col: Color) -> void:
	var sc := _rng.randf_range(0.7, 1.6)
	var bm := BoxMesh.new()
	bm.size = Vector3(sc, sc * 0.8, sc)
	var rot := Vector3(0, _rng.randf() * TAU, 0)
	_deco(bm, Vector3(p.x, sc * 0.4, p.z), _mat(col), rot)
	var shape := BoxShape3D.new()
	shape.size = Vector3(sc, sc * 0.8, sc)
	_collider(Vector3(p.x, sc * 0.4, p.z), shape, rot)


func _crystal(p: Vector3, acc: Color) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = _rng.randf_range(0.4, 0.9)
	cm.height = _rng.randf_range(2.5, 5.5)
	var m := _mat(Color(0.6, 0.8, 0.95, 0.55), acc, 2.0)
	var rot := Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf() * TAU, _rng.randf_range(-0.2, 0.2))
	_deco(cm, Vector3(p.x, cm.height * 0.5, p.z), m, rot)
	var shape := CylinderShape3D.new()
	shape.radius = maxf(0.3, cm.bottom_radius * 0.7)
	shape.height = cm.height
	_collider(Vector3(p.x, cm.height * 0.5, p.z), shape, rot)


func _lava_patch(p: Vector3) -> void:
	var w := _rng.randf_range(2.0, 5.0)
	var bm := BoxMesh.new()
	bm.size = Vector3(w, 0.12, w)
	_deco(bm, Vector3(p.x, 0.08, p.z), _mat(Color(0.5, 0.15, 0.05), Color(1.0, 0.4, 0.1), 4.0), Vector3(0, _rng.randf() * TAU, 0))


func _pillar(p: Vector3, acc: Color, h: float) -> void:
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, h, 1.0)
	_deco(bm, Vector3(p.x, h * 0.5, p.z), _mat(_dim(acc, 0.25), acc, 2.5))
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, h, 1.0)
	_collider(Vector3(p.x, h * 0.5, p.z), shape)


func random_ground_point() -> Vector3:
	var a: Dictionary = AREAS[_rng.randi_range(0, AREAS.size() - 1)]
	return _rand_pos(a["c"], a["s"]) + Vector3(0, 1.0, 0)
