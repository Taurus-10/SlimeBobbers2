extends Node3D

const COLORS := [Color(1, 0.9, 0.3), Color(0.4, 0.8, 1.0), Color(0.5, 1.0, 0.6)]
const NAMES := ["INFINITE SHOT", "ABILITY CHARGED", "SPRINT SURGE"]

var type := 0
var _t := 0.0
var _base_set := false
var _base_y := 1.0
var _collected := false


func _ready() -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.32
	sm.height = 0.64
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COLORS[type]
	mat.emission_enabled = true
	mat.emission = COLORS[type]
	mat.emission_energy_multiplier = 3.0
	sm.material = mat
	mi.mesh = sm
	add_child(mi)
	var light := OmniLight3D.new()
	light.light_color = COLORS[type]
	light.light_energy = 3.0
	light.omni_range = 5.0
	add_child(light)


func _process(delta: float) -> void:
	if _collected:
		return
	if not _base_set:
		_base_y = global_position.y
		_base_set = true
	_t += delta
	rotate_y(delta * 2.0)
	global_position.y = _base_y + sin(_t * 3.0) * 0.2
	if is_instance_valid(Game.player) and global_position.distance_to(Game.player.global_position) < 1.8:
		_collect()


func _collect() -> void:
	_collected = true
	match type:
		0:
			Game.grant_charged_shots(1)
		1:
			Game.recharge_ability()
		2:
			if is_instance_valid(Game.player) and Game.player.has_method("sprint_surge"):
				Game.player.sprint_surge(20.0)
	Fx.flash(global_position, COLORS[type], 5.0, 7.0, 0.3)
	Fx.burst(global_position, COLORS[type], 18, 6.0, 0.5)
	Sfx.play("powerup")
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("toast"):
		hud.toast(NAMES[type], COLORS[type])
	queue_free()
