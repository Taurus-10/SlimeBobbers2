extends Node3D

const ROLL_DIST := 20.0
const DROP_TIME := 0.34
const ROLL_TIME := 1.0
const KILL_RADIUS := 3.0

var _dir := Vector3.FORWARD
var _start_xz := Vector3.ZERO
var _ground_y := 1.0
var _drum: MeshInstance3D
var _killed := {}
var _rolling := false

var _cl: CanvasLayer
var _title: Label
var _flash: ColorRect


func _ready() -> void:
	if not is_instance_valid(Game.player):
		queue_free()
		return
	var p: Node3D = Game.player
	_dir = -p.global_transform.basis.z
	_dir.y = 0.0
	if _dir.length() < 0.01:
		_dir = Vector3.FORWARD
	_dir = _dir.normalized()
	_ground_y = p.global_position.y
	_start_xz = p.global_position + _dir * 3.5
	global_position = Vector3(_start_xz.x, _ground_y + 15.0, _start_xz.z)
	look_at(global_position + _dir, Vector3.UP)
	_build()
	_build_overlay()

	Game.start_slowmo(0.03)
	if p.has_method("add_shake"):
		p.add_shake(0.6)
	_sequence()


func _sequence() -> void:
	var ground := Vector3(_start_xz.x, _ground_y, _start_xz.z)
	var dest := ground + _dir * ROLL_DIST
	var t := create_tween().set_ignore_time_scale(true)
	_title.text = "THE WORLD"
	_title.scale = Vector2(3.0, 3.0)
	_flash.color.a = 0.65
	t.parallel().tween_property(_flash, "color:a", 0.0, 0.4)
	t.parallel().tween_property(_title, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.7)
	t.tween_callback(_announce)
	t.tween_property(self, "global_position", ground, DROP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(_on_land)
	t.tween_property(self, "global_position", dest, ROLL_TIME).set_trans(Tween.TRANS_SINE)
	t.tween_callback(_finish)


func _announce() -> void:
	if _title:
		_title.text = "ROAD ROLLER DA!"
		_title.scale = Vector2(1.6, 1.6)
		create_tween().set_ignore_time_scale(true).tween_property(_title, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_land() -> void:
	_rolling = true
	Fx.burst(global_position, Color(1, 0.7, 0.2), 32, 9.0, 0.6)
	Fx.flash(global_position, Color(1, 0.8, 0.3), 9.0, 13.0, 0.3)
	if is_instance_valid(Game.player) and Game.player.has_method("add_shake"):
		Game.player.add_shake(1.0)
	if _flash:
		_flash.color.a = 0.5
		create_tween().set_ignore_time_scale(true).tween_property(_flash, "color:a", 0.0, 0.3)


func _build() -> void:
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.92, 0.72, 0.1)
	body_mat.metallic = 0.5
	body_mat.roughness = 0.5
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.3, 0.3, 0.34)
	steel.metallic = 0.9
	steel.roughness = 0.3

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.6, 2.1, 3.6)
	body.mesh = bm
	body.material_override = body_mat
	body.position = Vector3(0, 1.6, 1.5)
	add_child(body)

	var cab := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(2.4, 1.6, 1.8)
	cab.mesh = cm
	cab.material_override = body_mat
	cab.position = Vector3(0, 3.1, 2.2)
	add_child(cab)

	_drum = MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 1.8
	dm.bottom_radius = 1.8
	dm.height = 4.0
	_drum.mesh = dm
	_drum.material_override = steel
	_drum.rotation = Vector3(0, 0, PI * 0.5)
	_drum.position = Vector3(0, 1.8, -1.3)
	add_child(_drum)


func _build_overlay() -> void:
	_cl = CanvasLayer.new()
	_cl.layer = 24
	add_child(_cl)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.anchor_right = 1.0
	_flash.anchor_bottom = 1.0
	_cl.add_child(_flash)
	_title = Label.new()
	_title.text = ""
	_title.add_theme_font_size_override("font_size", 96)
	_title.add_theme_color_override("font_color", Color(0.98, 0.85, 0.3))
	_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_title.add_theme_constant_override("outline_size", 10)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.anchor_left = 0.5
	_title.anchor_right = 0.5
	_title.anchor_top = 0.5
	_title.anchor_bottom = 0.5
	_title.offset_left = -600
	_title.offset_right = 600
	_title.offset_top = -160
	_title.offset_bottom = -40
	_title.pivot_offset = Vector2(600, 60)
	_cl.add_child(_title)


func _process(delta: float) -> void:
	if is_instance_valid(_drum):
		_drum.rotate_y(delta * 20.0)
	if not _rolling:
		return
	for s in get_tree().get_nodes_in_group("slimes"):
		if not is_instance_valid(s) or _killed.has(s):
			continue
		if global_position.distance_to(s.global_position) <= KILL_RADIUS:
			_killed[s] = true
			Fx.burst(s.global_position, Color(1, 0.7, 0.2), 16, 6.0, 0.4)
			if s.has_method("die"):
				s.die()
			Game.add_kill(false)
			if is_instance_valid(Game.player) and Game.player.has_method("add_shake"):
				Game.player.add_shake(0.12)


func _finish() -> void:
	_rolling = false
	Game.end_slowmo()
	var t := create_tween().set_ignore_time_scale(true)
	if _title:
		t.parallel().tween_property(_title, "modulate:a", 0.0, 0.3)
	t.parallel().tween_property(self, "scale", Vector3(1, 0.02, 1), 0.25)
	t.tween_callback(queue_free)
