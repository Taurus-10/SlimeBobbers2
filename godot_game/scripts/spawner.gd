extends Node3D

const Slime := preload("res://slime.tscn")

@export var spawn_interval: float = 1.6
@export var min_interval: float = 0.6
@export var interval_ramp: float = 0.03
@export var max_slimes: int = 22
@export var special_chance: float = 0.15

var _t := 0.0
var _interval := 0.0


func _ready() -> void:
	_interval = spawn_interval


func _physics_process(delta: float) -> void:
	if Game.is_game_over:
		return
	_t += delta
	if _t >= _interval:
		_t = 0.0
		_spawn()
		_interval = maxf(min_interval, _interval - interval_ramp)


func _spawn() -> void:
	if get_tree().get_nodes_in_group("slimes").size() >= max_slimes:
		return
	var slime = Slime.instantiate()
	if randf() < special_chance:
		slime.special = true
		slime.power = Game.random_powerup()
	get_tree().current_scene.add_child(slime)
	slime.global_position = _spawn_pos()


func _spawn_pos() -> Vector3:
	var player = Game.player
	if is_instance_valid(player):
		for i in 10:
			var ang := randf() * TAU
			var r := randf_range(12.0, 28.0)
			var cand: Vector3 = player.global_position + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
			if _on_ground(cand):
				return Vector3(cand.x, 1.0, cand.z)
	var m = get_tree().get_first_node_in_group("map")
	if m and m.has_method("random_ground_point"):
		return m.random_ground_point()
	return Vector3(0, 1, 0)


func _on_ground(p: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 6.0, p + Vector3.DOWN * 4.0)
	q.collision_mask = 1
	return not space.intersect_ray(q).is_empty()
