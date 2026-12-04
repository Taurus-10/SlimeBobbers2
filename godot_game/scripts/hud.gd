extends CanvasLayer

const STAM_W := 240.0
const STAM_OX := -STAM_W * 0.5
const ABIL_W := 240.0
const ABIL_OX := -ABIL_W * 0.5

var _kills: Label
var _combo: Label
var _combo_tween: Tween
var _health: Label
var _bullet_label: Label
var _balls_label: Label
var _name_label: Label
var _challenge_label: Label
var _results: Control
var _results_title: Label
var _results_body: Label
var _toast: Label
var _toast_tween: Tween
var _ball_marker: Control
var _ball_dot: ColorRect
var _ammo: Label
var _dodge: Label
var _mouse_hint: Label
var _pov_label: Label
var _stam_fill: ColorRect
var _abil_caption: Label
var _abil_bg: ColorRect
var _abil_fill: ColorRect
var _abil_charge := 0
var _abil_cost := 8
var _dmg_flash: ColorRect
var _wave_flash: ColorRect
var _wave_warn: Label
var _wave_tween: Tween
var _wave_flash_tween: Tween
var _gameover: Control
var _gameover_kills: Label
var _dodge_tween: Tween


func _ready() -> void:
	add_to_group("hud")
	layer = 10
	_build()
	Game.kills_changed.connect(_on_kills)
	Game.combo_changed.connect(_on_combo)
	Game.health_changed.connect(_on_health)
	Game.ammo_changed.connect(_on_ammo)
	Game.ability_changed.connect(_on_ability)
	Game.dodge_changed.connect(_on_dodge)
	Game.game_over_changed.connect(_on_game_over)
	Game.player_hit.connect(_on_hit)
	_on_kills(Game.kills)
	_on_health(Game.health)
	_on_ammo(Game.ammo, Game.max_ammo)
	_on_ability(Game.ability_charge, Game.ability_cost())
	if _bullet_label:
		_bullet_label.text = "BULLET  %s" % Game.BULLET_NAMES[Game.selected_bullet]


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _stylebox(bg: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


func _anchor(ctrl: Control, ax: float, ay: float, ox: float, oy: float, w: float, h: float) -> void:
	ctrl.anchor_left = ax
	ctrl.anchor_right = ax
	ctrl.anchor_top = ay
	ctrl.anchor_bottom = ay
	ctrl.offset_left = ox
	ctrl.offset_right = ox + w
	ctrl.offset_top = oy
	ctrl.offset_bottom = oy + h


func _fullrect(ctrl: Control) -> void:
	ctrl.anchor_left = 0.0
	ctrl.anchor_top = 0.0
	ctrl.anchor_right = 1.0
	ctrl.anchor_bottom = 1.0
	ctrl.offset_left = 0.0
	ctrl.offset_top = 0.0
	ctrl.offset_right = 0.0
	ctrl.offset_bottom = 0.0


func _build() -> void:
	_dmg_flash = ColorRect.new()
	_dmg_flash.color = Color(0.9, 0.05, 0.05, 0.0)
	_dmg_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fullrect(_dmg_flash)
	add_child(_dmg_flash)

	_wave_flash = ColorRect.new()
	_wave_flash.color = Color(1, 0.4, 0.1, 0.0)
	_wave_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fullrect(_wave_flash)
	add_child(_wave_flash)

	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.85)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(dot, 0.5, 0.5, -3, -3, 6, 6)
	add_child(dot)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _stylebox(Color(0, 0, 0, 0.45)))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(panel, 0.0, 0.0, 20, 20, 250, 132)
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)
	_kills = _label("KILLS  0", 30, Color(1, 0.85, 0.3))
	_health = _label("HP  3", 22, Color(1, 0.45, 0.45))
	_bullet_label = _label("BULLET  Chainer", 18, Color(0.7, 0.9, 1.0))
	_balls_label = _label("BALLS  0", 18, Color(0.6, 1.0, 0.7))
	vb.add_child(_kills)
	vb.add_child(_health)
	vb.add_child(_bullet_label)
	vb.add_child(_balls_label)

	_challenge_label = _label("", 24, Color(1, 0.95, 0.6))
	_challenge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_challenge_label, 0.5, 0.0, -320, 18, 640, 30)
	_challenge_label.visible = false
	add_child(_challenge_label)

	_abil_caption = _label("ABILITY", 14, Color(1, 0.8, 0.5))
	_abil_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_abil_caption, 0.5, 1.0, ABIL_OX, -172, ABIL_W, 18)
	add_child(_abil_caption)
	_abil_bg = ColorRect.new()
	_abil_bg.color = Color(0, 0, 0, 0.5)
	_abil_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(_abil_bg, 0.5, 1.0, ABIL_OX, -154, ABIL_W, 14)
	add_child(_abil_bg)
	_abil_fill = ColorRect.new()
	_abil_fill.color = Color(1, 0.6, 0.2)
	_abil_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(_abil_fill, 0.5, 1.0, ABIL_OX, -154, 0, 14)
	add_child(_abil_fill)

	var stam_caption := _label("STAMINA", 14, Color(1, 1, 1, 0.75))
	stam_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(stam_caption, 0.5, 1.0, STAM_OX, -128, STAM_W, 18)
	add_child(stam_caption)
	var stam_bg := ColorRect.new()
	stam_bg.color = Color(0, 0, 0, 0.5)
	stam_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(stam_bg, 0.5, 1.0, STAM_OX, -110, STAM_W, 14)
	add_child(stam_bg)
	_stam_fill = ColorRect.new()
	_stam_fill.color = Color(0.4, 0.9, 0.5)
	_stam_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(_stam_fill, 0.5, 1.0, STAM_OX, -110, STAM_W, 14)
	add_child(_stam_fill)

	_ammo = _label("AMMO  1", 26, Color(0.5, 1, 0.6))
	_ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_ammo, 0.5, 1.0, -140, -74, 280, 34)
	add_child(_ammo)

	_ball_marker = Control.new()
	_ball_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ball_marker.visible = false
	add_child(_ball_marker)
	_ball_dot = ColorRect.new()
	_ball_dot.color = Color(1, 0.7, 0.2)
	_ball_dot.size = Vector2(14, 14)
	_ball_dot.position = Vector2(-7, -7)
	_ball_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ball_marker.add_child(_ball_dot)
	var mlabel := _label("AMMO", 15, Color(1, 0.95, 0.7))
	mlabel.position = Vector2(-34, 10)
	mlabel.size = Vector2(68, 20)
	mlabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ball_marker.add_child(mlabel)

	_toast = _label("", 30, Color(1, 1, 1))
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_toast, 0.5, 0.5, -300, 150, 600, 40)
	_toast.visible = false
	add_child(_toast)

	_combo = _label("", 44, Color(1, 0.85, 0.3))
	_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_combo, 0.5, 0.0, -200, 86, 400, 56)
	_combo.pivot_offset = Vector2(200, 28)
	_combo.visible = false
	add_child(_combo)

	_dodge = _label("DODGE!", 60, Color(1, 0.25, 0.25))
	_dodge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_dodge, 0.5, 0.5, -260, -150, 520, 96)
	_dodge.visible = false
	add_child(_dodge)

	_wave_warn = _label("", 58, Color(1, 0.4, 0.15))
	_wave_warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_wave_warn, 0.5, 0.5, -360, -40, 720, 120)
	_wave_warn.pivot_offset = Vector2(360, 60)
	_wave_warn.visible = false
	add_child(_wave_warn)

	_mouse_hint = _label("Click the window for mouse look  -  or look with the Arrow keys", 22, Color(1, 1, 1, 0.9))
	_mouse_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_mouse_hint, 0.5, 0.5, -380, 80, 760, 28)
	add_child(_mouse_hint)

	_name_label = _label("", 22, Color(0.8, 0.95, 1.0))
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_anchor(_name_label, 1.0, 0.0, -312, 20, 300, 28)
	add_child(_name_label)

	_pov_label = _label("POV: YOU   [V]", 20, Color(0.7, 0.9, 1.0))
	_pov_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_anchor(_pov_label, 1.0, 0.0, -252, 50, 240, 26)
	_pov_label.visible = false
	add_child(_pov_label)

	var controls := _label("WASD move   Shift sprint   Mouse/Arrows look   LMB shoot   RMB ability   F fire ring   Esc cursor", 15, Color(1, 1, 1, 0.55))
	_anchor(controls, 0.0, 1.0, 20, -32, 860, 22)
	add_child(controls)

	_gameover = Control.new()
	_gameover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fullrect(_gameover)
	_gameover.visible = false
	add_child(_gameover)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fullrect(dim)
	_gameover.add_child(dim)
	var title := _label("GAME OVER", 64, Color(1, 0.3, 0.3))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(title, 0.5, 0.5, -300, -110, 600, 80)
	_gameover.add_child(title)
	_gameover_kills = _label("Kills: 0", 30, Color(1, 1, 1))
	_gameover_kills.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_gameover_kills, 0.5, 0.5, -300, -10, 600, 40)
	_gameover.add_child(_gameover_kills)
	var hint := _label("R  restart        M  main menu", 24, Color(0.85, 0.85, 0.85))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(hint, 0.5, 0.5, -300, 44, 600, 32)
	_gameover.add_child(hint)

	_results = Control.new()
	_results.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fullrect(_results)
	_results.visible = false
	add_child(_results)
	var rdim := ColorRect.new()
	rdim.color = Color(0, 0, 0, 0.7)
	rdim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fullrect(rdim)
	_results.add_child(rdim)
	_results_title = _label("", 60, Color(0.6, 1, 0.7))
	_results_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_results_title, 0.5, 0.5, -400, -140, 800, 76)
	_results.add_child(_results_title)
	_results_body = _label("", 28, Color(1, 1, 1))
	_results_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_results_body, 0.5, 0.5, -400, -40, 800, 180)
	_results.add_child(_results_body)


func _process(_dt: float) -> void:
	if _mouse_hint:
		_mouse_hint.visible = Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not Game.is_game_over
	if _pov_label:
		var has_bullet := Game.bullet_pov_enabled and is_instance_valid(Game.active_projectile)
		_pov_label.visible = has_bullet
		if has_bullet:
			_pov_label.text = "POV: BULLET   [V]" if Game.in_bullet_pov else "POV: YOU   [V]"
	if _balls_label:
		_balls_label.text = "BALLS  %d     WALL  %d" % [Progress.balls, Progress.walls]
	if _name_label:
		_name_label.text = "%s   Lv %d" % [Progress.username, Progress.level()]
	_update_ball_marker()
	if _stam_fill and is_instance_valid(Game.player):
		var p = Game.player
		var frac := clampf(p.stamina / maxf(p.max_stamina, 0.001), 0.0, 1.0)
		_stam_fill.offset_right = STAM_OX + STAM_W * frac
		if frac < 0.25:
			_stam_fill.color = Color(0.95, 0.5, 0.25)
		elif frac < 0.6:
			_stam_fill.color = Color(0.95, 0.85, 0.35)
		else:
			_stam_fill.color = Color(0.4, 0.9, 0.5)
	var show_ability := Game.has_ability()
	if _abil_caption:
		_abil_caption.visible = show_ability
	if _abil_bg:
		_abil_bg.visible = show_ability
	if _abil_fill:
		_abil_fill.visible = show_ability
		var full := _abil_charge >= _abil_cost
		_abil_fill.color = Color(0.4, 1.0, 0.5) if full else Color(1, 0.6, 0.2)
		if _abil_caption:
			_abil_caption.text = ("%s  READY  [RMB]" % Game.ability_name()) if full else Game.ability_name()


func _update_ball_marker() -> void:
	if not _ball_marker:
		return
	var proj = Game.active_projectile
	var cam := get_viewport().get_camera_3d()
	if not is_instance_valid(proj) or cam == null or Game.is_game_over:
		_ball_marker.visible = false
		return
	var wp: Vector3 = proj.global_position + Vector3.UP * 0.6
	var vp := get_viewport().get_visible_rect().size
	var sp := cam.unproject_position(wp)
	if cam.is_position_behind(wp):
		sp.x = vp.x - sp.x
		sp.y = vp.y
	var m := 46.0
	sp.x = clampf(sp.x, m, vp.x - m)
	sp.y = clampf(sp.y, m, vp.y - m)
	_ball_marker.position = sp
	_ball_dot.color = Game.bullet_color()
	_ball_marker.visible = true


func _on_kills(n: int) -> void:
	if _kills:
		_kills.text = "KILLS  %d" % n


func _on_combo(n: int) -> void:
	if not _combo:
		return
	if n < 2:
		_combo.visible = false
		return
	_combo.visible = true
	_combo.text = "COMBO  x%d" % n
	if n >= 5:
		_combo.add_theme_color_override("font_color", Color(1, 0.35, 0.3))
	elif n >= 3:
		_combo.add_theme_color_override("font_color", Color(1, 0.6, 0.25))
	else:
		_combo.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	if _combo_tween:
		_combo_tween.kill()
	_combo.scale = Vector2(1.5, 1.5)
	_combo_tween = create_tween().set_ignore_time_scale(true)
	_combo_tween.tween_property(_combo, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_health(hp: int) -> void:
	if _health:
		_health.text = "HP  %d" % hp


func _on_ammo(ammo: int, _max_ammo: int) -> void:
	if not _ammo:
		return
	if Game.charged_shots > 0:
		_ammo.text = "INSTANT  x%d" % Game.charged_shots
		_ammo.add_theme_color_override("font_color", Color(1, 0.75, 0.3))
	elif ammo > 0:
		_ammo.text = "AMMO  %d" % ammo
		_ammo.add_theme_color_override("font_color", Color(0.5, 1, 0.6))
	elif is_instance_valid(Game.active_projectile):
		_ammo.text = "RETRIEVE AMMO"
		_ammo.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
	else:
		_ammo.text = "NO AMMO"
		_ammo.add_theme_color_override("font_color", Color(1, 0.45, 0.45))


func set_challenge(def: Dictionary, kills: int, combo: int, remaining: float) -> void:
	if not _challenge_label:
		return
	_challenge_label.visible = true
	var prog := ""
	match String(def.get("type", "")):
		"kills_time", "kills_nohit":
			prog = "%d / %d" % [kills, int(def.get("target", 0))]
		"combo":
			prog = "x%d / x%d" % [combo, int(def.get("target", 0))]
		"survive":
			prog = "survive"
	var mm := int(remaining) / 60
	var ss := int(remaining) % 60
	_challenge_label.text = "%s    %s    %d:%02d" % [String(def.get("name", "")), prog, mm, ss]


func toast(text: String, color: Color) -> void:
	if not _toast:
		return
	_toast.text = text
	_toast.add_theme_color_override("font_color", color)
	_toast.modulate.a = 1.0
	_toast.visible = true
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween().set_ignore_time_scale(true)
	_toast_tween.tween_interval(1.0)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.6)


func speed_alert(mult: float) -> void:
	if _wave_warn:
		_wave_warn.text = "SLIMES SPEEDING UP!\nSPEED  x%.1f" % mult
		_wave_warn.visible = true
		_wave_warn.modulate.a = 1.0
		_wave_warn.scale = Vector2(1.7, 1.7)
		if _wave_tween:
			_wave_tween.kill()
		_wave_tween = create_tween().set_ignore_time_scale(true)
		_wave_tween.tween_property(_wave_warn, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_wave_tween.tween_interval(1.1)
		_wave_tween.tween_property(_wave_warn, "modulate:a", 0.0, 0.5)
		_wave_tween.tween_callback(_hide_wave_warn)
	if _wave_flash:
		if _wave_flash_tween:
			_wave_flash_tween.kill()
		_wave_flash.color.a = 0.0
		_wave_flash_tween = create_tween().set_ignore_time_scale(true)
		_wave_flash_tween.tween_property(_wave_flash, "color:a", 0.5, 0.08)
		_wave_flash_tween.tween_property(_wave_flash, "color:a", 0.0, 0.22)
		_wave_flash_tween.tween_property(_wave_flash, "color:a", 0.45, 0.08)
		_wave_flash_tween.tween_property(_wave_flash, "color:a", 0.0, 0.3)


func _hide_wave_warn() -> void:
	if _wave_warn:
		_wave_warn.visible = false


func show_results(win: bool, xp_gain: int, boxes: int, unlocks: Array) -> void:
	if not _results:
		return
	if _challenge_label:
		_challenge_label.visible = false
	_results.visible = true
	_results_title.text = "CHALLENGE COMPLETE" if win else "CHALLENGE FAILED"
	_results_title.add_theme_color_override("font_color", Color(0.6, 1, 0.7) if win else Color(1, 0.4, 0.4))
	var body := "+%d XP" % xp_gain
	if win:
		body += "\nOpened %d loot box%s!" % [boxes, ("" if boxes == 1 else "es")]
		if unlocks.size() > 0:
			var names: Array = []
			for u in unlocks:
				names.append(Game.BULLET_NAMES[u])
			body += "\nUnlocked: %s!" % ", ".join(names)
		else:
			body += "\n(no new bullet this time)"
	body += "\n\nR  retry        M  main menu"
	_results_body.text = body
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_ability(charge: int, cost: int) -> void:
	_abil_charge = charge
	_abil_cost = maxi(cost, 1)
	if _abil_fill:
		_abil_fill.offset_right = ABIL_OX + ABIL_W * (float(charge) / float(_abil_cost))


func _on_dodge(active: bool) -> void:
	if not _dodge:
		return
	_dodge.visible = active
	if _dodge_tween:
		_dodge_tween.kill()
		_dodge_tween = null
	if active:
		_dodge.modulate.a = 1.0
		_dodge_tween = create_tween().set_loops().set_ignore_time_scale(true)
		_dodge_tween.tween_property(_dodge, "modulate:a", 0.15, 0.22)
		_dodge_tween.tween_property(_dodge, "modulate:a", 1.0, 0.22)


func _on_hit() -> void:
	if not _dmg_flash:
		return
	_dmg_flash.color.a = 0.5
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(_dmg_flash, "color:a", 0.0, 0.45)


func _on_game_over(_over: bool) -> void:
	pass
