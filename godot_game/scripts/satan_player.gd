extends CharacterBody3D

@export var speed: float = 6.5
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.0025
@export var mag_size := 2
@export var reload_time := 1.8
@export var pellets := 8
@export var spread := 0.06

@onready var camera: Camera3D = $Camera3D

var hp := 5
var mag := 2
var reloading := false
var _reload_t := 0.0
var _skip := false
var _headless := false
var _web := false
var _shoot_queued := false
var _gun: Node3D
var _gun_base := Vector3.ZERO
var _gun_tween: Tween
var _damage := 1
var _fire_sfx := "shotgun"


func _ready() -> void:
	add_to_group("satan_player")
	_load_weapon()
	mag = mag_size
	_headless = DisplayServer.get_name() == "headless"
	_web = OS.has_feature("web")
	_build_gun()
	if not _headless:
		call_deferred("_lock")


func _load_weapon() -> void:
	var i := clampi(Progress.selected_weapon, 0, Game.DUEL_WEAPONS.size() - 1)
	var w: Dictionary = Game.DUEL_WEAPONS[i]
	mag_size = int(w["mag"])
	reload_time = float(w["reload"])
	pellets = int(w["pellets"])
	spread = float(w["spread"])
	_damage = int(w["damage"])
	_fire_sfx = String(w["sfx"])


func _build_gun() -> void:
	match Progress.selected_weapon:
		1:
			_gun = Guns.smg()
		2:
			_gun = Guns.sniper()
		_:
			_gun = Guns.shotgun()
	_gun_base = Vector3(0.28, -0.26, -0.66)
	_gun.position = _gun_base
	_gun.rotation = Vector3(0.0, -0.06, 0.0)
	if Progress.selected_skin > 0 and Progress.selected_skin < Guns.SKINS.size():
		Guns.tint_body(_gun, Guns.SKINS[Progress.selected_skin]["color"])
	camera.add_child(_gun)


func _gun_recoil() -> void:
	if not is_instance_valid(_gun):
		return
	if _gun_tween:
		_gun_tween.kill()
	_gun.position = _gun_base + Vector3(0, 0.04, 0.2)
	_gun.rotation.x = 0.26
	_gun_tween = create_tween()
	_gun_tween.tween_property(_gun, "position", _gun_base, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_gun_tween.parallel().tween_property(_gun, "rotation:x", 0.0, 0.18)


func _lock() -> void:
	if _headless or get_tree().paused:
		return
	if _web:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	DisplayServer.window_move_to_foreground()
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN


func _notification(what: int) -> void:
	if (what == NOTIFICATION_WM_WINDOW_FOCUS_IN or what == NOTIFICATION_APPLICATION_FOCUS_IN) and not _headless and not _web and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _skip:
			_skip = false
		elif Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			rotate_y(-event.relative.x * mouse_sensitivity)
			camera.rotate_x(-event.relative.y * mouse_sensitivity)
			camera.rotation.x = clampf(camera.rotation.x, -1.4, 1.4)
			_recenter()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _web and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			_lock()
		else:
			_shoot_queued = true
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		_start_reload()


func _recenter() -> void:
	if _web:
		return
	var ws := Vector2(get_window().size)
	var m := get_viewport().get_mouse_position()
	if m.x < 150 or m.y < 150 or m.x > ws.x - 150 or m.y > ws.y - 150:
		Input.warp_mouse(ws * 0.5)
		_skip = true


func _start_reload() -> void:
	if reloading or mag >= mag_size:
		return
	reloading = true
	_reload_t = reload_time
	Sfx.play("reload")


func _fire_shell() -> void:
	if reloading:
		return
	if mag <= 0:
		_start_reload()
		return
	mag -= 1
	Sfx.play(_fire_sfx)
	_gun_recoil()
	var from := camera.global_position
	var fwd := -camera.global_transform.basis.z
	var right := camera.global_transform.basis.x
	var up := camera.global_transform.basis.y
	Fx.flash(from + fwd * 1.2, Color(1, 0.85, 0.4), 3.5, 5.0, 0.1)
	var space := get_world_3d().direct_space_state
	var landed := false
	for i in pellets:
		var d := (fwd + right * randf_range(-spread, spread) + up * randf_range(-spread, spread)).normalized()
		var q := PhysicsRayQueryParameters3D.create(from, from + d * 100.0)
		q.collision_mask = 1 | 4
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if hit and is_instance_valid(hit.get("collider")) and hit["collider"].is_in_group("satan"):
			landed = true
	if landed:
		var s = get_tree().get_first_node_in_group("satan")
		if is_instance_valid(s) and s.has_method("hit"):
			s.hit(_damage)
	if mag <= 0:
		_start_reload()


func take_damage(n: int) -> void:
	hp -= n
	Fx.flash(global_position + Vector3.UP * 1.5, Color(1, 0.2, 0.1), 3.0, 5.0, 0.2)
	Sfx.play("hurt")
	if hp <= 0:
		var w = get_tree().get_first_node_in_group("satan_world")
		if w and w.has_method("lose"):
			w.lose()


func _physics_process(delta: float) -> void:
	if reloading:
		_reload_t -= delta
		if _reload_t <= 0.0:
			mag = mag_size
			reloading = false
	if not is_on_floor():
		velocity += get_gravity() * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	var look := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if look != Vector2.ZERO:
		rotate_y(-look.x * 2.4 * delta)
		camera.rotate_x(-look.y * 2.4 * delta)
		camera.rotation.x = clampf(camera.rotation.x, -1.4, 1.4)
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var d := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	if d:
		velocity.x = d.x * speed
		velocity.z = d.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)
	move_and_slide()
	if _shoot_queued:
		_shoot_queued = false
		_fire_shell()
