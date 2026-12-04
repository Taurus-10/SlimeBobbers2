extends CharacterBody3D

@export var move_speed: float = 2.2
@export var attack_range: float = 2.4
@export var charge_time: float = 0.9
@export var knockback_strength: float = 28.0
@export var attack_cooldown: float = 2.5

const Powerup := preload("res://powerup.tscn")

var special := false
var power := 0
var max_hp := 4
var hp := 4
var _time := 0.0
var _charge := 0.0
var _cooldown := 0.0
var _dying := false
var _visual: Node3D


func damage(n: int) -> bool:
	if _dying:
		return false
	hp -= n
	if hp <= 0:
		die()
		return true
	return false

@onready var _mesh: MeshInstance3D = $Mesh


func _ready() -> void:
	add_to_group("slimes")
	collision_layer = 4
	collision_mask = 1
	_time = randf() * TAU
	_build_visual()
	if special:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.85, 0.35)
		light.light_energy = 2.5
		light.omni_range = 4.0
		light.position = Vector3(0, 0.8, 0)
		add_child(light)


func _build_visual() -> void:
	_visual = _mesh
	var path := "res://Alex_assets/SlimeStuff/Slimetry1.glb"
	if not ResourceLoader.exists(path):
		return
	var holder := Node3D.new()
	add_child(holder)
	var model = load(path).instantiate()
	holder.add_child(model)
	Guns.fit_centered(model, 1.2)
	_visual = holder
	if _mesh:
		_mesh.visible = false


func _physics_process(delta: float) -> void:
	if _dying or Game.is_game_over:
		return
	if not is_on_floor():
		velocity += get_gravity() * delta
	if _cooldown > 0.0:
		_cooldown -= delta

	var charging := false
	var target = Game.player
	if is_instance_valid(target):
		var to: Vector3 = target.global_position - global_position
		to.y = 0.0
		var d := to.length()
		if d <= attack_range and _cooldown <= 0.0:
			charging = true
			velocity.x = 0.0
			velocity.z = 0.0
			_charge += delta
			if _charge >= charge_time:
				if target.has_method("apply_knockback"):
					target.apply_knockback(global_position, knockback_strength)
				Fx.flash(global_position, Color(1, 0.4, 0.2), 5.0, 7.0, 0.25)
				Sfx.play("slimehit")
				_charge = 0.0
				_cooldown = attack_cooldown
		elif d > 0.6:
			_charge = 0.0
			var dir := to.normalized()
			var ms := move_speed * Game.slime_speed_mult
			velocity.x = dir.x * ms
			velocity.z = dir.z * ms
		else:
			_charge = 0.0
			velocity.x = 0.0
			velocity.z = 0.0
	move_and_slide()

	_time += delta
	if _visual:
		if charging:
			var g := 1.0 + 0.6 * (_charge / charge_time)
			_visual.scale = Vector3(g, g * 0.8, g)
		else:
			var squish := 0.12 * sin(_time * 6.0)
			_visual.scale = Vector3(1.0 + squish, 0.7 - squish, 1.0 + squish)


func die() -> void:
	if _dying:
		return
	_dying = true
	Game.killed_positions.append(global_position)
	if Game.killed_positions.size() > 60:
		Game.killed_positions.pop_front()
	remove_from_group("slimes")
	set_physics_process(false)
	$Col.set_deferred("disabled", true)
	Fx.burst(global_position + Vector3.UP * 0.5, Color(0.3, 0.95, 0.45), 18, 5.0, 0.5)
	if special:
		var p = Powerup.instantiate()
		p.type = power
		get_tree().current_scene.add_child(p)
		p.global_position = global_position + Vector3.UP * 0.6
	var t := create_tween()
	t.tween_property(_visual, "scale", Vector3.ZERO, 0.15)
	t.tween_callback(queue_free)
