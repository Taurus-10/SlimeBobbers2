extends Control

func _ready() -> void:
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.08)
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	add_child(bg)

	var margin := MarginContainer.new()
	margin.anchor_right = 1.0
	margin.anchor_bottom = 1.0
	margin.add_theme_constant_override("margin_left", 120)
	margin.add_theme_constant_override("margin_right", 120)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	var title := Label.new()
	title.text = "CHALLENGES"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.7, 0.9, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var done_count := 0
	var total := 0
	for c in Challenges.LIST:
		if c.has("unlock") and Progress.is_unlocked(int(c["unlock"])):
			continue
		total += 1
		if Progress.is_challenge_done(String(c.get("name", ""))):
			done_count += 1
	var sub := Label.new()
	sub.text = "Completed  %d / %d" % [done_count, total]
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", Color(0.45, 0.95, 0.55))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	for i in Challenges.LIST.size():
		var c: Dictionary = Challenges.LIST[i]
		if c.has("unlock") and Progress.is_unlocked(int(c["unlock"])):
			continue
		var cname := String(c.get("name", "?"))
		var done := Progress.is_challenge_done(cname)

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 12)

		var status := Label.new()
		status.custom_minimum_size = Vector2(96, 46)
		status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status.add_theme_font_size_override("font_size", 19)
		if done:
			status.text = "DONE"
			status.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5))
		else:
			status.text = "—"
			status.add_theme_color_override("font_color", Color(0.5, 0.5, 0.55))
		row.add_child(status)

		var b := Button.new()
		b.text = "%s   —   %s" % [cname, c.get("desc", "")]
		b.add_theme_font_size_override("font_size", 20)
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if done:
			b.add_theme_color_override("font_color", Color(0.6, 1.0, 0.7))
			b.add_theme_color_override("font_hover_color", Color(0.75, 1.0, 0.85))
		b.pressed.connect(_play.bind(i))
		row.add_child(b)

		list.add_child(row)

	var back := Button.new()
	back.text = "Back"
	back.add_theme_font_size_override("font_size", 24)
	back.custom_minimum_size = Vector2(220, 46)
	back.pressed.connect(_on_back)
	vb.add_child(back)


func _play(index: int) -> void:
	Challenges.select(index)
	get_tree().change_scene_to_file("res://game.tscn")


func _on_back() -> void:
	get_tree().change_scene_to_file("res://main_menu.tscn")
