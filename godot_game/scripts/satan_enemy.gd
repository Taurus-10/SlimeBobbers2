extends CharacterBody3D

@export var move_speed: float = 3.6
@export var fire_interval: float = 1.3
@export var preferred_dist: float = 9.0
@export var hit_chance: float = 0.5

var hp := 5
var _t := 0.0
var _strafe := 1.0
var _gun: Node3D
var _gun_base := Vector3.ZERO
var _gun_tween: Tween


func _ready() -> void:
	add_to_group("satan")
	collision_layer = 4
	collision_mask = 1
	_t = randf() * fire_interval
	hp = Game.satan_hp()
	_build_gun()
	_build_devil()


func _build_devil() -> void:
	if not ResourceLoader.exists("res://devil.tscn"):
		return
	var model: Node3D = load("res://devil.tscn").instantiate()
	model.name = "DevilVisual"
	add_child(model)
	Guns.fit_centered(model, 3.2)
	var mesh := get_node_or_null("Mesh") as MeshInstance3D
	if mesh:
		mesh.visible = false


func _build_gun() -> void:
	_gun = Guns.satan_rifle()
	_gun_base = Vector3(0.45, 0.35, -0.95)
	_gun.position = _gun_base
	add_child(_gun)


func _gun_recoil() -> void:
	if not is_instance_valid(_gun):
		return
	if _gun_tween:
		_gun_tween.kill()
	_gun.position = _gun_base + Vector3(0, 0.05, 0.22)
	_gun_tween = create_tween()
	_gun_tween.tween_property(_gun, "position", _gun_base, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hit(amount: int = 1) -> void:
	hp -= amount
	Fx.flash(global_position + Vector3.UP * 1.6, Color(1, 0.5, 0.2), 4.0, 6.0, 0.15)
	if hp <= 0:
		Sfx.play("satan_die")
		var w = get_tree().get_first_node_in_group("satan_world")
		if w and w.has_method("win"):
			w.win()
		queue_free()
	elif randf() < 0.5:
		Sfx.play("satan_hurt")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	var p = get_tree().get_first_node_in_group("satan_player")
	if is_instance_valid(p):
		var to: Vector3 = p.global_position - global_position
		to.y = 0.0
		var dist := to.length()
		if dist > 0.2:
			var dir := to.normalized()
			var side := Vector3(-dir.z, 0.0, dir.x) * _strafe
			var move := side
			if dist > preferred_dist + 1.0:
				move = dir
			elif dist < preferred_dist - 1.0:
				move = -dir
			if randf() < 0.01:
				_strafe = -_strafe
			velocity.x = move.x * move_speed
			velocity.z = move.z * move_speed
			look_at(Vector3(p.global_position.x, global_position.y, p.global_position.z), Vector3.UP)
		_t += delta
		if _t >= fire_interval:
			_t = 0.0
			_fire_at(p)
	move_and_slide()


func _fire_at(p: Node) -> void:
	_gun_recoil()
	var mz := global_position + Vector3.UP * 1.6
	if is_instance_valid(_gun):
		mz = _gun.to_global(Vector3(0, 0.03, -1.05))
	Fx.flash(mz, Color(1, 0.3, 0.1), 5.0, 6.0, 0.12)
	Sfx.play("shotgun", -8.0, 0.8)
	if randf() < hit_chance and p.has_method("take_damage"):
		p.take_damage(1)
