extends Node3D

var _shells: Label
var _center: Label
var _over := false
var _duel_time := 0.0

var _you_fill: ColorRect
var _you_x0 := 0.0
var _you_w := 0.0
var _you_max := 0

var _satan_fill: ColorRect
var _satan_x0 := 0.0
var _satan_w := 0.0
var _satan_max := 0


func _ready() -> void:
	add_to_group("satan_world")
	Engine.time_scale = 1.0
	Game.apply_web_profile(self)
	_build_hud()
	_intro()


func _mk(parent: Node, text: String, size: int, color: Color, ax: float, ay: float, ox: float, oy: float, w: float, halign: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = halign
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.anchor_left = ax
	l.anchor_right = ax
	l.anchor_top = ay
	l.anchor_bottom = ay
	l.offset_left = ox
	l.offset_right = ox + w
	l.offset_top = oy
	l.offset_bottom = oy + 80
	parent.add_child(l)
	return l


func _bar(parent: Node, ax: float, ay: float, ox: float, oy: float, w: float, h: float, bg: Color, fg: Color) -> ColorRect:
	var back := ColorRect.new()
	back.color = bg
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.anchor_left = ax
	back.anchor_right = ax
	back.anchor_top = ay
	back.anchor_bottom = ay
	back.offset_left = ox
	back.offset_right = ox + w
	back.offset_top = oy
	back.offset_bottom = oy + h
	parent.add_child(back)
	var fill := ColorRect.new()
	fill.color = fg
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.anchor_left = ax
	fill.anchor_right = ax
	fill.anchor_top = ay
	fill.anchor_bottom = ay
	fill.offset_left = ox + 2
	fill.offset_right = ox + w - 2
	fill.offset_top = oy + 2
	fill.offset_bottom = oy + h - 2
	parent.add_child(fill)
	return fill


func _set_fill(fill: ColorRect, x0: float, w: float, frac: float) -> void:
	if fill == null:
		return
	fill.offset_right = x0 + w * clampf(frac, 0.0, 1.0)


func _build_hud() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 10
	add_child(cl)

	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.85)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.anchor_left = 0.5
	dot.anchor_right = 0.5
	dot.anchor_top = 0.5
	dot.anchor_bottom = 0.5
	dot.offset_left = -3
	dot.offset_right = 3
	dot.offset_top = -3
	dot.offset_bottom = 3
	cl.add_child(dot)

	_mk(cl, "SATAN", 26, Color(1, 0.35, 0.3), 0.5, 0.0, -300, 12, 600, HORIZONTAL_ALIGNMENT_CENTER)
	_satan_fill = _bar(cl, 0.5, 0.0, -300, 48, 600, 26, Color(0.16, 0.02, 0.02, 0.85), Color(0.9, 0.15, 0.12))
	_satan_x0 = -298.0
	_satan_w = 596.0

	_mk(cl, "YOU", 24, Color(0.55, 0.95, 0.7), 0.0, 1.0, 24, -94, 320, HORIZONTAL_ALIGNMENT_LEFT)
	_you_fill = _bar(cl, 0.0, 1.0, 24, -64, 320, 24, Color(0.02, 0.12, 0.05, 0.85), Color(0.35, 0.95, 0.5))
	_you_x0 = 26.0
	_you_w = 316.0

	_mk(cl, "A duel for your soul.  Fire: left-click, R to reload.", 18, Color(1, 1, 1, 0.55), 0.5, 0.0, -340, 84, 680, HORIZONTAL_ALIGNMENT_CENTER)
	_shells = _mk(cl, "AMMO  2/2", 26, Color(1, 0.8, 0.5), 0.5, 1.0, -160, -62, 320, HORIZONTAL_ALIGNMENT_CENTER)
	_center = _mk(cl, "", 54, Color(1, 0.9, 0.5), 0.5, 0.5, -420, -70, 840, HORIZONTAL_ALIGNMENT_CENTER)


func _intro() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 20
	add_child(cl)
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 1)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.anchor_right = 1.0
	black.anchor_bottom = 1.0
	cl.add_child(black)
	var title := _mk(cl, "DRAGGED TO HELL", 72, Color(1, 0.22, 0.18), 0.5, 0.5, -500, -90, 1000, HORIZONTAL_ALIGNMENT_CENTER)
	var sub := _mk(cl, "win your soul back", 28, Color(1, 0.7, 0.55), 0.5, 0.5, -500, 8, 1000, HORIZONTAL_ALIGNMENT_CENTER)
	Sfx.play("satan_laugh")
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_interval(0.9)
	t.tween_property(title, "modulate:a", 0.0, 1.0)
	t.parallel().tween_property(sub, "modulate:a", 0.0, 1.0)
	t.parallel().tween_property(black, "color:a", 0.0, 1.1)
	t.tween_callback(cl.queue_free)


func _process(dt: float) -> void:
	if not _over:
		_duel_time += dt
	var p = get_tree().get_first_node_in_group("satan_player")
	var s = get_tree().get_first_node_in_group("satan")
	if is_instance_valid(p):
		_you_max = maxi(_you_max, p.hp)
		_set_fill(_you_fill, _you_x0, _you_w, float(p.hp) / float(maxi(1, _you_max)))
		if _shells:
			_shells.text = "RELOADING..." if p.reloading else "AMMO  %d/%d" % [p.mag, p.mag_size]
	if is_instance_valid(s):
		_satan_max = maxi(_satan_max, s.hp)
		_set_fill(_satan_fill, _satan_x0, _satan_w, float(s.hp) / float(maxi(1, _satan_max)))
	else:
		_set_fill(_satan_fill, _satan_x0, _satan_w, 0.0)


func win() -> void:
	if _over:
		return
	_over = true
	Game.satan_defeated += 1
	Sfx.play("win")
	_center.add_theme_color_override("font_color", Color(0.6, 1, 0.7))
	if Game.resume_run:
		if Challenges.active and Challenges.resuming:
			Challenges.run_elapsed += _duel_time * 0.1
		_center.text = "SOUL RECLAIMED\n\nback to the run..."
		await get_tree().create_timer(1.6).timeout
		get_tree().change_scene_to_file("res://game.tscn")
	else:
		_center.text = "YOUR SOUL IS YOURS\n\nPress M for the menu"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func lose() -> void:
	if _over:
		return
	_over = true
	Sfx.play("satan_soul")
	Game.resume_run = false
	if Challenges.active:
		Progress.add_xp(20)
		Challenges.clear()
	_center.text = "YOUR SOUL IS LOST"
	_center.add_theme_color_override("font_color", Color(1, 0.35, 0.3))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await get_tree().create_timer(1.6).timeout
	Game.go_to_game_over("YOUR SOUL IS LOST", false)


func _unhandled_input(event: InputEvent) -> void:
	if _over and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M:
		get_tree().change_scene_to_file("res://main_menu.tscn")
