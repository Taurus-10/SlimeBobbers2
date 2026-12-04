extends CharacterBody3D

@export var speed: float = 6.0
@export var sprint_multiplier: float = 1.7
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.0025
@export var keyboard_look_speed: float = 2.4
@export var slowmo_player_scale: float = 1.0
@export var shake_decay: float = 6.0
@export var shake_max_offset: float = 0.22

@export var surge_speed_mult: float = 1.6
@export var knockback_decay: float = 16.0
@export var void_y: float = -4.0

@export_group("Stamina")
@export var max_stamina: float = 100.0
@export var stamina_drain: float = 28.0
@export var stamina_regen: float = 22.0
@export var sprint_min_stamina: float = 12.0

const Projectile := preload("res://projectile.tscn")

@onready var camera: Camera3D = $Camera3D

var stamina: float = 0.0
var _headless := false
var _web := false
var _can_sprint := true
var _skip_next_motion := false
var _shake := 0.0
var _surge_t := 0.0
var _knockback := Vector3.ZERO
var _gun: Node3D
var _gun_base := Vector3.ZERO
var _gun_base_rx := 0.0
var _gun_base_rot := Vector3.ZERO
var _is_bat := false
var _gun_tween: Tween
var _ring_cd := 0.0


func sprint_surge(duration: float) -> void:
	_surge_t = maxf(_surge_t, duration)


func apply_knockback(from_pos: Vector3, strength: float) -> void:
	var dir := global_position - from_pos
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = -global_transform.basis.z
	_knockback = dir.normalized() * strength
	add_shake(0.3)


func _fall_out() -> void:
	if Progress.walls > 0:
		Progress.walls -= 1
		Progress.save_game()
		global_position = Vector3(0, 2, 0)
		velocity = Vector3.ZERO
		_knockback = Vector3.ZERO
		Fx.flash(global_position, Color(0.4, 1, 0.6), 6, 9, 0.35)
		var hud = get_tree().get_first_node_in_group("hud")
		if hud and hud.has_method("toast"):
			hud.toast("SLIME WALL SHATTERED", Color(0.4, 1, 0.6))
	else:
		Game.damage(99)


func _ready() -> void:
	Game.player = self
	Game.player_cam = camera
	add_to_group("player")
	_build_gun()
	stamina = max_stamina
	Game.player_hit.connect(_on_player_hit)
	_headless = DisplayServer.get_name() == "headless"
	_web = OS.has_feature("web")
	if not _headless:
		call_deferred("_lock_mouse")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_IN or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if not _headless and not _web and not Game.is_game_over:
			_lock_mouse()


func _lock_mouse() -> void:
	if _headless or get_tree().paused:
		return
	if _web:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	DisplayServer.window_move_to_foreground()
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _skip_next_motion:
			_skip_next_motion = false
		elif Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			_apply_look(-event.relative.x * mouse_sensitivity, -event.relative.y * mouse_sensitivity)
			_recenter_if_near_edge()
		return

	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_V:
		if is_instance_valid(Game.active_projectile) and Game.active_projectile.has_method("toggle_pov"):
			Game.active_projectile.toggle_pov()
		return

	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F:
		_try_fire_ring()
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		Game.try_ability()
		return

	if event.is_action_pressed("shoot"):
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			_fire()
		elif not _headless:
			_lock_mouse()


func _apply_look(yaw: float, pitch: float) -> void:
	rotate_y(yaw)
	camera.rotate_x(pitch)
	camera.rotation.x = clampf(camera.rotation.x, -1.4, 1.4)


func _recenter_if_near_edge() -> void:
	if _web:
		return
	var ws := Vector2(get_window().size)
	var m := get_viewport().get_mouse_position()
	var margin := 150.0
	if m.x < margin or m.y < margin or m.x > ws.x - margin or m.y > ws.y - margin:
		Input.warp_mouse(ws * 0.5)
		_skip_next_motion = true


func _build_gun() -> void:
	if Game.has_parry():
		_is_bat = true
		_gun = Guns.steel_bat()
		_gun_base = Vector3(0.33, -0.48, -0.55)
		_gun.position = _gun_base
		_gun.rotation = Vector3(-0.3, -0.2, -0.55)
	else:
		_is_bat = false
		_gun = Guns.player_launcher(Game.bullet_color())
		_gun_base = Vector3(0.3, -0.24, -0.62)
		_gun.position = _gun_base
		_gun.rotation = Vector3(0.0, -0.08, 0.0)
	_gun_base_rot = _gun.rotation
	_gun_base_rx = _gun.rotation.x
	if Progress.selected_skin > 0 and Progress.selected_skin < Guns.SKINS.size():
		Guns.tint_body(_gun, Guns.SKINS[Progress.selected_skin]["color"])
	camera.add_child(_gun)


func _recoil_gun() -> void:
	if not is_instance_valid(_gun):
		return
	if _gun_tween:
		_gun_tween.kill()
	_gun.position = _gun_base + Vector3(0, 0.02, 0.13)
	_gun.rotation.x = _gun_base_rx + 0.18
	_gun_tween = create_tween().set_ignore_time_scale(true)
	_gun_tween.tween_property(_gun, "position", _gun_base, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_gun_tween.parallel().tween_property(_gun, "rotation:x", _gun_base_rx, 0.14)


func swing_bat() -> void:
	if not is_instance_valid(_gun) or not _is_bat:
		return
	if _gun_tween:
		_gun_tween.kill()
	var base := _gun_base_rot
	_gun.rotation = base + Vector3(-0.55, 0.25, 0.15)
	_gun_tween = create_tween().set_ignore_time_scale(true)
	_gun_tween.tween_property(_gun, "rotation", base + Vector3(1.5, -0.45, 0.6), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_gun_tween.tween_callback(_bat_smash_fx)
	_gun_tween.tween_property(_gun, "rotation", base, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _bat_smash_fx() -> void:
	if not is_instance_valid(_gun):
		return
	var tip := _gun.to_global(Vector3(0, 0.78, 0))
	var c := Color(0.82, 0.5, 1.0)
	Fx.flash(tip, c, 6.0, 7.0, 0.2)
	Fx.burst(tip, c, 18, 6.5, 0.4)
	add_shake(0.18)


func add_shake(amount: float) -> void:
	_shake = minf(1.0, _shake + amount)


func _on_player_hit() -> void:
	add_shake(1.0)


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - shake_decay * delta)
		var s := _shake * _shake * shake_max_offset
		camera.h_offset = randf_range(-s, s)
		camera.v_offset = randf_range(-s, s)
	elif camera.h_offset != 0.0 or camera.v_offset != 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

	if _ring_cd > 0.0:
		_ring_cd = maxf(0.0, _ring_cd - delta / maxf(Engine.time_scale, 0.001))


func _try_fire_ring() -> void:
	if Game.selected_bullet != 4 or Game.is_game_over:
		return
	var hud = get_tree().get_first_node_in_group("hud")
	if _ring_cd > 0.0:
		if hud and hud.has_method("toast"):
			hud.toast("FIRE RING  %ds" % int(ceil(_ring_cd)), Color(1, 0.6, 0.2))
		return
	_spawn_fire_ring()
	_ring_cd = 20.0
	if hud and hud.has_method("toast"):
		hud.toast("FIRE RING", Color(1, 0.5, 0.1))


func _spawn_fire_ring() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var ring: Node3D = load("res://scripts/fire_ring.gd").new()
	ring.position = Vector3(global_position.x, global_position.y - 0.9, global_position.z)
	scene.add_child(ring)


func _fire() -> void:
	if not Game.can_fire():
		return
	if is_instance_valid(Game.active_projectile):
		Game.active_projectile.queue_free()
		Game.active_projectile = null
	var instant := Game.begin_shot()
	var proj = Projectile.instantiate()
	get_tree().current_scene.add_child(proj)
	var forward := -camera.global_transform.basis.z
	var muzzle := camera.global_position + forward * 0.8
	proj.launch(muzzle, forward, instant)
	add_shake(0.12)
	Fx.flash(muzzle, Game.bullet_color(), 2.0, 3.5, 0.12)
	if _is_bat:
		Sfx.play("bat")
		swing_bat()
	else:
		Sfx.play("fireball_shoot" if Game.selected_bullet == 4 else "shoot")
		_recoil_gun()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var look_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if look_dir != Vector2.ZERO:
		_apply_look(-look_dir.x * keyboard_look_speed * delta, -look_dir.y * keyboard_look_speed * delta)

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var moving := input_dir != Vector2.ZERO

	var real_delta := delta / maxf(Engine.time_scale, 0.001)
	if _surge_t > 0.0:
		_surge_t = maxf(0.0, _surge_t - real_delta)
	var surge := _surge_t > 0.0
	var sprinting := moving and (surge or (Input.is_physical_key_pressed(KEY_SHIFT) and _can_sprint and stamina > 0.0))
	if sprinting and not surge:
		stamina = maxf(0.0, stamina - stamina_drain * real_delta)
		if stamina <= 0.0:
			_can_sprint = false
	elif not sprinting:
		stamina = minf(max_stamina, stamina + stamina_regen * real_delta)
		if not _can_sprint and stamina >= sprint_min_stamina:
			_can_sprint = true

	var move_speed := speed
	if Game.slowmo_active:
		move_speed = speed * slowmo_player_scale
	if sprinting:
		move_speed *= sprint_multiplier
	if surge:
		move_speed *= surge_speed_mult

	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed)
		velocity.z = move_toward(velocity.z, 0.0, move_speed)
	velocity.x += _knockback.x
	velocity.z += _knockback.z
	_knockback = _knockback.move_toward(Vector3.ZERO, knockback_decay * delta)
	move_and_slide()
	if not Game.is_game_over and global_position.y < void_y:
		_fall_out()
