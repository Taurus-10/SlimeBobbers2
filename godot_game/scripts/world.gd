extends Node3D

const WAVE_INTERVAL := 10.0
const SPEED_STEP := 0.2

var _challenge: Dictionary = {}
var _ended := false
var _last_kills := 0
var _wave_t := 0.0
var _wave := 0


func _ready() -> void:
	if Game.resume_run:
		Game.resume_after_duel()
		_wave = Game.carry_wave
	else:
		Game.reset()
		_wave = 0
	_wave_t = 0.0
	_last_kills = Game.kills
	Game.apply_web_profile(self)
	if Challenges.active:
		_challenge = Challenges.def()
		if not Challenges.resuming:
			Challenges.run_kills = 0
			Challenges.run_elapsed = 0.0
			Challenges.run_combo = 0
		Challenges.resuming = false
		Game.kills_changed.connect(_on_kills_changed)
		Game.combo_changed.connect(_on_combo_changed)
	Game.game_over_changed.connect(_on_game_over_changed)


func _on_kills_changed(n: int) -> void:
	if n < _last_kills:
		_last_kills = n
		return
	Challenges.run_kills += n - _last_kills
	_last_kills = n


func _on_combo_changed(c: int) -> void:
	Challenges.run_combo = maxi(Challenges.run_combo, c)


func _process(delta: float) -> void:
	if _ended:
		return
	_tick_speed_waves(delta)
	Game.run_time += delta / maxf(Engine.time_scale, 0.001)
	if _challenge.is_empty():
		return
	Challenges.run_elapsed += delta / maxf(Engine.time_scale, 0.001)
	var kills := Challenges.run_kills
	var tlimit := float(_challenge.get("time", 0.0))
	var remaining := maxf(0.0, tlimit - Challenges.run_elapsed)

	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("set_challenge"):
		hud.set_challenge(_challenge, kills, Challenges.run_combo, remaining)

	match String(_challenge.get("type", "")):
		"kills_time":
			if kills >= int(_challenge.get("target", 0)): _finish(true)
			elif Challenges.run_elapsed >= tlimit: _finish(false)
		"survive":
			if Challenges.run_elapsed >= tlimit: _finish(true)
		"combo":
			if Challenges.run_combo >= int(_challenge.get("target", 0)): _finish(true)
			elif Challenges.run_elapsed >= tlimit: _finish(false)
		"kills_nohit":
			if kills >= int(_challenge.get("target", 0)): _finish(true)
			elif Challenges.run_elapsed >= tlimit: _finish(false)


func _tick_speed_waves(delta: float) -> void:
	_wave_t += delta / maxf(Engine.time_scale, 0.001)
	if _wave_t < WAVE_INTERVAL:
		return
	_wave_t -= WAVE_INTERVAL
	_wave += 1
	Game.slime_speed_mult = 1.0 + _wave * SPEED_STEP
	Sfx.play("alarm")
	if is_instance_valid(Game.player) and Game.player.has_method("add_shake"):
		Game.player.add_shake(1.0)
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("speed_alert"):
		hud.speed_alert(Game.slime_speed_mult)


func _on_game_over_changed(over: bool) -> void:
	if not over or _ended:
		return
	_ended = true
	Game.snapshot_run()
	Game.carry_wave = _wave
	Game.satan_deaths += 1
	Game.resume_run = true
	Progress.save_game()
	Challenges.resuming = Challenges.active
	get_tree().call_deferred("change_scene_to_file", "res://satan.tscn")


func _finish(win: bool) -> void:
	if _ended:
		return
	_ended = true
	Game.end_note = ""
	if win:
		Progress.mark_challenge_done(String(_challenge.get("name", "")))
		var unlock_idx := int(_challenge.get("unlock", -1))
		if unlock_idx >= 0 and not Progress.is_unlocked(unlock_idx):
			Progress.unlock_bullet(unlock_idx)
			Game.end_note = "Unlocked: %s!" % Game.BULLET_NAMES[unlock_idx]
		Progress.pending_boxes += int(_challenge.get("boxes", 1))
		Progress.save_game()
		Game.go_to_game_over("CHALLENGE COMPLETE", true)
	else:
		Progress.add_xp(20)
		Progress.save_game()
		Game.go_to_game_over("CHALLENGE FAILED", false)


func _unhandled_input(event: InputEvent) -> void:
	if not _ended:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			Engine.time_scale = 1.0
			get_tree().reload_current_scene()
		elif event.physical_keycode == KEY_M:
			Engine.time_scale = 1.0
			get_tree().change_scene_to_file("res://main_menu.tscn")
