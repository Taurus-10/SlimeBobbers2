extends Control

func _ready() -> void:
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()
	Sfx.play("game_over")


func _lbl(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.04, 0.06)
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	add_child(bg)

	var center := CenterContainer.new()
	center.anchor_right = 1.0
	center.anchor_bottom = 1.0
	add_child(center)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	center.add_child(vb)

	var won := Game.end_title == "CHALLENGE COMPLETE"
	vb.add_child(_lbl(Game.end_title, 56, Color(0.6, 1, 0.7) if won else Color(1, 0.45, 0.4)))

	if Game.end_note != "":
		vb.add_child(_lbl(Game.end_note, 26, Color(0.6, 1, 0.7)))

	var mm := int(Game.run_time) / 60
	var ss := int(Game.run_time) % 60
	var stats := _lbl("", 28, Color(1, 1, 1))
	stats.text = "Kills   %d\nHighest Combo   x%d\nSatan Defeated   %d\nTimes Died   %d\nTime   %d:%02d" % [
		Game.kills, Game.highest_combo, Game.satan_defeated, Game.satan_deaths, mm, ss]
	vb.add_child(stats)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 12)
	vb.add_child(gap)

	var cont := Button.new()
	if Game.end_won and Progress.pending_boxes > 0:
		var plural := "" if Progress.pending_boxes == 1 else "es"
		cont.text = "Continue  —  open %d box%s" % [Progress.pending_boxes, plural]
	else:
		cont.text = "Continue"
	cont.add_theme_font_size_override("font_size", 26)
	cont.custom_minimum_size = Vector2(400, 54)
	cont.pressed.connect(_on_continue)
	vb.add_child(cont)


func _on_continue() -> void:
	if Game.end_won and Progress.pending_boxes > 0:
		get_tree().change_scene_to_file("res://box_open.tscn")
	else:
		get_tree().change_scene_to_file("res://main_menu.tscn")
