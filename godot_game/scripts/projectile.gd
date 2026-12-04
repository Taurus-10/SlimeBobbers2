extends Area3D

@export var base_speed: float = 20.0
@export var accel_per_bounce: float = 3.0
@export var max_speed: float = 34.0
@export var friction: float = 9.0
@export var bounces_to_turn: int = 5
@export var homing_speed: float = 16.0
@export var homing_turn_radius: float = 5.0
@export var return_speed: float = 20.0
@export var pickup_speed_threshold: float = 2.0
@export var pickup_radius: float = 1.6

@export var arena_half_extent: float = 102.0
@export var floor_y: float = 0.4
@export var ceil_y: float = 14.0

@export var parry_range: float = 4.5

@export_group("Bullet camera")
@export var pov_distance: float = 1.8
@export var pov_height: float = 0.7

enum State { FLYING, HOMING, SPENT, TIMING }

var _state: int = State.FLYING
var _dir := Vector3.FORWARD
var _speed := 0.0
var _chain_speed := 0.0
var _bounces := 0
var _active := false
var _homing_real_t := 0.0
var _min_player_dist := INF
var _track := false
var _guaranteed := 0
var _instant := false
var _timing_pos := Vector3.ZERO
var _trail: CPUParticles3D
var _trail_mat: StandardMaterial3D
var _model: Node3D

@onready var _mesh: MeshInstance3D = $Mesh
@onready var _pov_cam: Camera3D = $POVCam


func _ready() -> void:
	_pov_cam.top_level = true
	_pov_cam.current = false
	_add_trail()
	_apply_color(Game.bullet_color())
	_apply_model()


func _apply_model() -> void:
	var path := ""
	if Game.selected_bullet == 2:
		path = "res://spikeball.tscn"
	elif Game.selected_bullet == 3:
		path = "res://pocketwatch.tscn"
	if path == "" or not ResourceLoader.exists(path):
		return
	var scene = load(path)
	if scene == null:
		return
	_model = scene.instantiate()
	_model.name = "ModelVisual"
	add_child(_model)
	Guns.fit_centered(_model, 0.85)
	if _mesh:
		_mesh.visible = false


func _apply_color(c: Color) -> void:
	if _mesh and _mesh.material_override:
		var m: StandardMaterial3D = _mesh.material_override.duplicate()
		m.albedo_color = c
		m.emission = c
		_mesh.material_override = m
	var light := get_node_or_null("Light") as OmniLight3D
	if light:
		light.light_color = c
	_set_trail_color(c, c)


func launch(start_pos: Vector3, dir: Vector3, instant: bool = false) -> void:
	global_position = start_pos
	_dir = dir.normalized()
	_speed = base_speed
	_chain_speed = base_speed
	_bounces = 0
	_instant = instant
	_guaranteed = 999999 if instant else Game.guaranteed_chains()
	_state = State.FLYING
	_active = true
	Game.active_projectile = self
	_update_pov_cam()
	if Game.bullet_pov_enabled:
		_set_bullet_pov(true)


func _set_bullet_pov(on: bool) -> void:
	if on and is_instance_valid(_pov_cam):
		_pov_cam.current = true
		Game.in_bullet_pov = true
	else:
		if is_instance_valid(Game.player_cam):
			Game.player_cam.current = true
		Game.in_bullet_pov = false


func toggle_pov() -> void:
	if not Game.bullet_pov_enabled or _state == State.SPENT or not _active:
		return
	_set_bullet_pov(not Game.in_bullet_pov)


func _update_pov_cam() -> void:
	if not is_instance_valid(_pov_cam):
		return
	var d := _dir
	if d.length() < 0.01:
		d = Vector3.FORWARD
	_pov_cam.global_position = global_position - d * pov_distance + Vector3.UP * pov_height
	if absf(d.y) < 0.95:
		_pov_cam.look_at(global_position + d * 2.0, Vector3.UP)


func _physics_process(delta: float) -> void:
	if not _active:
		return

	match _state:
		State.SPENT:
			_update_pov_cam()
			_check_pickup()
			return
		State.TIMING:
			global_position = _timing_pos
			_update_pov_cam()
			return
		State.FLYING:
			_speed = move_toward(_speed, 0.0, friction * delta)
		State.HOMING:
			_update_homing(delta)

	global_position += _dir * _speed * delta
	_bounce_off_bounds()
	_update_pov_cam()

	if _state == State.FLYING:
		var slime := _overlapping_slime()
		if slime != null:
			_hit_slime(slime)
		elif _speed <= pickup_speed_threshold:
			_become_spent()
	elif _state == State.HOMING:
		if _overlapping_player():
			_hit_player()


func _update_homing(delta: float) -> void:
	_homing_real_t += delta / maxf(Engine.time_scale, 0.001)
	if is_instance_valid(Game.player):
		var to: Vector3 = Game.player.global_position - global_position
		var dist := to.length()
		if Game.has_parry() and dist <= parry_range and Input.is_action_just_pressed("shoot"):
			_parry()
			return
		if _track and dist > 0.001:
			var omega := _speed / maxf(homing_turn_radius, 0.1)
			_dir = _steer_toward(_dir, to / dist, omega * delta)
		_min_player_dist = minf(_min_player_dist, dist)
		if dist > _min_player_dist + 3.0:
			_become_spent()
			return
	if _homing_real_t > 4.0:
		_become_spent()


func _steer_toward(cur: Vector3, target: Vector3, max_angle: float) -> Vector3:
	var ang := cur.angle_to(target)
	if ang <= max_angle or ang < 0.0001:
		return target
	var axis := cur.cross(target)
	if axis.length() < 0.0001:
		return target
	return cur.rotated(axis.normalized(), max_angle).normalized()


func _bounce_off_bounds() -> void:
	var p := global_position
	if absf(p.x) > arena_half_extent:
		p.x = clampf(p.x, -arena_half_extent, arena_half_extent)
		_dir.x = -_dir.x
	if absf(p.z) > arena_half_extent:
		p.z = clampf(p.z, -arena_half_extent, arena_half_extent)
		_dir.z = -_dir.z
	if p.y < floor_y:
		p.y = floor_y
		_dir.y = absf(_dir.y)
	elif p.y > ceil_y:
		p.y = ceil_y
		_dir.y = -absf(_dir.y)
	global_position = p


func _overlapping_slime() -> Node3D:
	for b in get_overlapping_bodies():
		if is_instance_valid(b) and b.is_in_group("slimes"):
			return b
	return null


func _overlapping_player() -> bool:
	for b in get_overlapping_bodies():
		if is_instance_valid(b) and b.is_in_group("player"):
			return true
	return false


func _hit_slime(slime: Node3D) -> void:
	_timing_pos = slime.global_position
	global_position = _timing_pos
	_speed = 0.0
	if _trail:
		_trail.emitting = false
	if slime.has_method("die"):
		slime.die()
	Game.add_kill()
	Game.add_combo()
	Sfx.play("fireball_impact" if Game.selected_bullet == 4 else "kill")
	_bounces += 1
	_chain_speed = minf(_chain_speed + accel_per_bounce, max_speed)
	var c := Game.bullet_color()
	Fx.burst(_timing_pos, c, 14, 6.0, 0.45)
	Fx.flash(_timing_pos, c, 5.0, 6.0, 0.22)

	if _instant or (_bounces < bounces_to_turn and _bounces <= _guaranteed):
		if _trail:
			_trail.emitting = true
		_chain_to_next()
	else:
		_begin_timing()


func _begin_timing() -> void:
	_state = State.TIMING
	Game.start_slowmo(0.08)
	var tg = get_tree().get_first_node_in_group("timing")
	if tg and tg.has_method("start"):
		if not tg.finished.is_connected(_on_timing_finished):
			tg.finished.connect(_on_timing_finished, CONNECT_ONE_SHOT)
		tg.start()
	else:
		_on_timing_finished(0)


func _chain_to_next() -> void:
	_state = State.FLYING
	_speed = _chain_speed
	var target: Node3D = _nearest_slime(null)
	if target != null:
		_dir = (target.global_position - global_position).normalized()
	global_position += _dir * 0.6


func _on_timing_finished(result: int) -> void:
	if _trail:
		_trail.emitting = true
	if result == 0 and _bounces < bounces_to_turn:
		_chain_to_next()
		Sfx.play("chain")
		Game.end_slowmo()
	else:
		if result != 0:
			Game.reset_combo()
			Sfx.play("mistime")
		var slow := true
		if Game.has_parry() and is_instance_valid(Game.player):
			slow = global_position.distance_to(Game.player.global_position) < 2.0
		_begin_return(slow)


func _begin_return(slow: bool) -> void:
	_state = State.HOMING
	_homing_real_t = 0.0
	_min_player_dist = INF
	_track = slow
	_set_bullet_pov(false)
	if is_instance_valid(Game.player):
		_dir = (Game.player.global_position - global_position).normalized()
		if Game.player.has_method("add_shake"):
			Game.player.add_shake(0.5 if slow else 0.3)
	Fx.flash(global_position, Color(1, 0.2, 0.2), 6.0, 9.0, 0.3)
	_set_trail_color(Color(1, 0.2, 0.2), Color(1, 0.1, 0.1))
	if slow:
		_speed = homing_speed
		Game.set_dodge(true)
		Game.start_slowmo(0.2)
		Sfx.play("slomo_dodge", 15.0)
	else:
		_speed = return_speed
		Game.end_slowmo()


func _parry() -> void:
	Game.set_dodge(false)
	Game.end_slowmo()
	Sfx.play("parry")
	if is_instance_valid(Game.player) and Game.player.has_method("swing_bat"):
		Game.player.swing_bat()
	var pc := Color(0.8, 0.5, 1.0)
	Fx.flash(global_position, pc, 7.0, 10.0, 0.3)
	Fx.burst(global_position, pc, 24, 8.0, 0.5)
	if is_instance_valid(Game.player) and Game.player.has_method("add_shake"):
		Game.player.add_shake(0.3)
	if _mesh:
		_mesh.scale = Vector3(2.4, 2.4, 2.4)
		var t := create_tween().set_ignore_time_scale(true)
		t.tween_property(_mesh, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Game.add_combo()
	_chain_to_next()


func _hit_player() -> void:
	Game.damage(1)
	Fx.burst(global_position, Color(1, 0.3, 0.3), 20, 7.0, 0.5)
	_become_spent()


func _nearest_slime(exclude: Node) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for s in get_tree().get_nodes_in_group("slimes"):
		if s == exclude or not is_instance_valid(s):
			continue
		var d: float = global_position.distance_squared_to(s.global_position)
		if d < best_d:
			best_d = d
			best = s
	return best


func _become_spent() -> void:
	if _state == State.HOMING:
		Game.set_dodge(false)
		Game.end_slowmo()
	_state = State.SPENT
	_speed = 0.0
	if _trail:
		_trail.emitting = false
	_set_bullet_pov(false)
	Game.on_bullet_spent()
	_settle_on_ground()


func _settle_on_ground() -> void:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 2.0, global_position + Vector3.DOWN * 14.0)
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		global_position = Vector3(global_position.x, float(hit["position"].y) + 0.3, global_position.z)
	elif is_instance_valid(Game.player):
		global_position = Game.player.global_position
		Fx.flash(global_position, Game.bullet_color(), 4.0, 7.0, 0.25)
	else:
		global_position = Vector3(0, floor_y, 0)


func _check_pickup() -> void:
	if not is_instance_valid(Game.player):
		return
	if global_position.distance_to(Game.player.global_position) <= pickup_radius:
		if Game.active_projectile == self:
			Game.active_projectile = null
		Game.on_retrieve()
		queue_free()


func _add_trail() -> void:
	_trail = CPUParticles3D.new()
	_trail.local_coords = false
	_trail.amount = 26
	_trail.lifetime = 0.35
	_trail.spread = 8.0
	_trail.initial_velocity_min = 0.0
	_trail.initial_velocity_max = 0.5
	_trail.gravity = Vector3.ZERO
	_trail.scale_amount_min = 0.5
	_trail.scale_amount_max = 1.0
	var mesh := SphereMesh.new()
	mesh.radius = 0.08
	mesh.height = 0.16
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.7, 0.25)
	mat.emission_enabled = true
	mat.emission = Color(1, 0.6, 0.1)
	mat.emission_energy_multiplier = 2.0
	mesh.material = mat
	_trail_mat = mat
	_trail.mesh = mesh
	add_child(_trail)
	_trail.emitting = true


func _set_trail_color(albedo: Color, emission: Color) -> void:
	if _trail_mat:
		_trail_mat.albedo_color = albedo
		_trail_mat.emission = emission
