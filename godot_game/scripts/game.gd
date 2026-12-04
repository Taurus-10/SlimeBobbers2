extends Node

signal kills_changed(total: int)
signal combo_changed(combo: int)
signal ammo_changed(ammo: int, max_ammo: int)
signal ability_changed(charge: int, cost: int)
signal health_changed(hp: int)
signal player_hit
signal slowmo_changed(active: bool)
signal dodge_changed(active: bool)
signal game_over_changed(over: bool)

const MAX_HEALTH := 3
const SLOWMO_SCALE := 0.2
const ABILITY_COST := 8

const BULLET_NAMES := ["Chainer", "Overload", "Parry", "THE WORLD", "Mage"]
const BULLET_COLORS := [Color(0.4, 0.8, 1.0), Color(1.0, 0.55, 0.2), Color(0.75, 0.45, 1.0), Color(0.95, 0.72, 0.12), Color(0.85, 0.3, 0.95)]

const DUEL_WEAPONS := [
	{"name": "Shotgun", "cost": 0, "mag": 2, "damage": 1, "reload": 1.8, "pellets": 8, "spread": 0.06, "sfx": "shotgun"},
	{"name": "SMG", "cost": 100, "mag": 8, "damage": 1, "reload": 1.5, "pellets": 1, "spread": 0.02, "sfx": "shoot"},
	{"name": "Sniper", "cost": 250, "mag": 1, "damage": 10, "reload": 1.8, "pellets": 1, "spread": 0.0, "sfx": "shotgun"},
]

var selected_bullet := 0
var charged_shots := 0

var kills := 0
var combo := 0
var health := MAX_HEALTH
var ammo := 1
var max_ammo := 1
var ability_charge := 0
var bullet_live := false
var slime_speed_mult := 1.0

var slowmo_active := false
var is_game_over := false

var resume_run := false
var satan_deaths := 0
var carry_kills := 0
var carry_combo := 0
var carry_speed_mult := 1.0
var carry_wave := 0
var killed_positions: Array = []

var highest_combo := 0
var satan_defeated := 0
var run_time := 0.0
var end_title := "RUN OVER"
var end_note := ""
var end_won := false
var player: Node3D = null
var player_cam: Camera3D = null
var active_projectile: Node = null
var in_bullet_pov := false
var bullet_pov_enabled := false


func set_bullet(index: int) -> void:
	selected_bullet = clampi(index, 0, BULLET_NAMES.size() - 1)


func bullet_color() -> Color:
	return BULLET_COLORS[selected_bullet]


func guaranteed_chains() -> int:
	return 3 if selected_bullet == 0 else 0


func has_parry() -> bool:
	return selected_bullet == 2


func has_ability() -> bool:
	return selected_bullet == 1 or selected_bullet == 3 or selected_bullet == 4


func ability_cost() -> int:
	match selected_bullet:
		1: return 8
		3: return 10
		4: return 10
		_: return ABILITY_COST


func ability_name() -> String:
	match selected_bullet:
		1: return "OVERLOAD"
		3: return "THE WORLD"
		4: return "REVIVE"
		_: return "ABILITY"


func _base_max_ammo() -> int:
	return 1


func reset() -> void:
	kills = 0
	combo = 0
	health = MAX_HEALTH
	max_ammo = _base_max_ammo()
	ammo = max_ammo
	ability_charge = 0
	charged_shots = 0
	bullet_live = false
	slime_speed_mult = 1.0
	killed_positions.clear()
	highest_combo = 0
	satan_defeated = 0
	run_time = 0.0
	end_note = ""
	resume_run = false
	satan_deaths = 0
	slowmo_active = false
	is_game_over = false
	active_projectile = null
	in_bullet_pov = false
	Engine.time_scale = 1.0
	_set_saturation(1.0, true)
	kills_changed.emit(kills)
	combo_changed.emit(combo)
	health_changed.emit(health)
	ammo_changed.emit(ammo, max_ammo)
	ability_changed.emit(ability_charge, ability_cost())
	slowmo_changed.emit(false)
	dodge_changed.emit(false)
	game_over_changed.emit(false)


func satan_hp() -> int:
	return 5 * int(pow(2.0, maxi(0, satan_deaths - 1)))


func snapshot_run() -> void:
	carry_kills = kills
	carry_combo = combo
	carry_speed_mult = slime_speed_mult


func resume_after_duel() -> void:
	kills = carry_kills
	combo = carry_combo
	slime_speed_mult = carry_speed_mult
	health = MAX_HEALTH
	max_ammo = _base_max_ammo()
	ammo = max_ammo
	ability_charge = 0
	charged_shots = 0
	bullet_live = false
	slowmo_active = false
	is_game_over = false
	active_projectile = null
	in_bullet_pov = false
	resume_run = false
	Engine.time_scale = 1.0
	_set_saturation(1.0, true)
	kills_changed.emit(kills)
	combo_changed.emit(combo)
	health_changed.emit(health)
	ammo_changed.emit(ammo, max_ammo)
	ability_changed.emit(ability_charge, ability_cost())
	slowmo_changed.emit(false)
	dodge_changed.emit(false)
	game_over_changed.emit(false)


func add_combo() -> void:
	combo += 1
	highest_combo = maxi(highest_combo, combo)
	combo_changed.emit(combo)


func reset_combo() -> void:
	if combo != 0:
		combo = 0
		combo_changed.emit(0)


func add_kill(charge_ability: bool = true) -> void:
	kills += 1
	kills_changed.emit(kills)
	Progress.add_balls(1)
	if charge_ability and has_ability() and ability_charge < ability_cost():
		ability_charge = mini(ability_charge + 1, ability_cost())
		ability_changed.emit(ability_charge, ability_cost())


func can_fire() -> bool:
	return not is_game_over and not bullet_live and (ammo > 0 or charged_shots > 0)


func begin_shot() -> bool:
	bullet_live = true
	if charged_shots > 0:
		charged_shots -= 1
		ammo_changed.emit(ammo, max_ammo)
		return true
	ammo -= 1
	ammo_changed.emit(ammo, max_ammo)
	return false


func on_bullet_spent() -> void:
	bullet_live = false
	ammo_changed.emit(ammo, max_ammo)


func on_retrieve() -> void:
	ammo = mini(ammo + 1, max_ammo)
	ammo_changed.emit(ammo, max_ammo)


func try_ability() -> bool:
	if is_game_over or not has_ability() or ability_charge < ability_cost():
		return false
	ability_charge = 0
	ability_changed.emit(ability_charge, ability_cost())
	match selected_bullet:
		1:
			charged_shots = 5
			ammo_changed.emit(ammo, max_ammo)
		3:
			_steamroller()
		4:
			_revive_slimes()
	return true


func _revive_slimes() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var slime_scene = load("res://slime.tscn")
	if slime_scene == null:
		return
	var spots := killed_positions.duplicate()
	killed_positions.clear()
	var n: int = mini(spots.size(), 25)
	var purple := Color(0.85, 0.3, 0.95)
	for i in n:
		var pos: Vector3 = spots[spots.size() - 1 - i]
		var s = slime_scene.instantiate()
		scene.add_child(s)
		s.global_position = pos + Vector3.UP * 0.6
		Fx.flash(pos + Vector3.UP * 0.6, purple, 6.0, 7.0, 0.4)
		Fx.burst(pos + Vector3.UP * 0.6, purple, 18, 5.0, 0.6)


func _steamroller() -> void:
	if not is_instance_valid(player):
		return
	var scene := get_tree().current_scene
	if scene == null:
		return
	var sr: Node3D = load("res://scripts/steamroller.gd").new()
	scene.add_child(sr)


func grant_charged_shots(n: int) -> void:
	charged_shots += n
	ammo_changed.emit(ammo, max_ammo)


func recharge_ability() -> void:
	ability_charge = ability_cost()
	ability_changed.emit(ability_charge, ability_cost())


func random_powerup() -> int:
	var pool := [0, 2]
	if has_ability():
		pool.append(1)
	return pool[randi() % pool.size()]


func damage(amount: int) -> void:
	if is_game_over:
		return
	health = maxi(0, health - amount)
	health_changed.emit(health)
	player_hit.emit()
	Sfx.play("hurt")
	if health <= 0:
		is_game_over = true
		game_over_changed.emit(true)
		end_slowmo()


func start_slowmo(scale: float = SLOWMO_SCALE) -> void:
	Engine.time_scale = scale
	if not slowmo_active:
		slowmo_active = true
		slowmo_changed.emit(true)
		_set_saturation(0.0, false)


func end_slowmo() -> void:
	if not slowmo_active:
		return
	slowmo_active = false
	Engine.time_scale = 1.0
	slowmo_changed.emit(false)
	_set_saturation(1.0, false)


func set_dodge(active: bool) -> void:
	dodge_changed.emit(active)


func _set_saturation(target: float, instant: bool) -> void:
	var we = get_tree().get_first_node_in_group("world_env")
	if we == null or we.environment == null:
		return
	var env = we.environment
	env.adjustment_enabled = true
	if instant:
		env.adjustment_saturation = target
		return
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(env, "adjustment_saturation", target, 0.25)


func apply_web_profile(root: Node) -> void:
	if not OS.has_feature("web"):
		return
	for n in root.get_children():
		if n is DirectionalLight3D:
			n.shadow_enabled = false
		elif n is WorldEnvironment and n.environment != null:
			n.environment.glow_enabled = false
			n.environment.ssao_enabled = false


func go_to_game_over(title: String, won: bool = false) -> void:
	end_title = title
	end_won = won
	is_game_over = true
	Engine.time_scale = 1.0
	get_tree().call_deferred("change_scene_to_file", "res://game_over.tscn")
