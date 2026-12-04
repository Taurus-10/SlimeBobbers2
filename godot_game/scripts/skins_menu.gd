extends Control

var _coins_label: Label
var _rows: Array = []


func _ready() -> void:
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()
	_refresh()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.08)
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	add_child(bg)

	var margin := MarginContainer.new()
	margin.anchor_right = 1.0
	margin.anchor_bottom = 1.0
	margin.add_theme_constant_override("margin_left", 140)
	margin.add_theme_constant_override("margin_right", 140)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	var title := Label.new()
	title.text = "LOCKER"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.7, 0.9, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	_coins_label = Label.new()
	_coins_label.add_theme_font_size_override("font_size", 22)
	_coins_label.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_coins_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	for i in Guns.SKINS.size():
		var skin: Dictionary = Guns.SKINS[i]
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 14)

		var swatch := ColorRect.new()
		swatch.color = skin["color"]
		swatch.custom_minimum_size = Vector2(44, 44)
		row.add_child(swatch)

		var name_l := Label.new()
		name_l.text = String(skin["name"])
		name_l.add_theme_font_size_override("font_size", 22)
		name_l.custom_minimum_size = Vector2(240, 44)
		name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(name_l)

		var btn := Button.new()
		btn.add_theme_font_size_override("font_size", 20)
		btn.custom_minimum_size = Vector2(240, 44)
		btn.pressed.connect(_on_row.bind(i))
		row.add_child(btn)

		list.add_child(row)
		_rows.append(btn)

	var back := Button.new()
	back.text = "Back"
	back.add_theme_font_size_override("font_size", 24)
	back.custom_minimum_size = Vector2(220, 46)
	back.pressed.connect(_on_back)
	vb.add_child(back)


func _refresh() -> void:
	_coins_label.text = "Coins  %d        (10 earned per level)" % Progress.coins
	for i in _rows.size():
		var btn: Button = _rows[i]
		var cost := int(Guns.SKINS[i]["cost"])
		if Progress.selected_skin == i:
			btn.text = "Equipped"
			btn.disabled = true
		elif Progress.is_skin_owned(i):
			btn.text = "Equip"
			btn.disabled = false
		else:
			btn.text = "Buy  (%d)" % cost
			btn.disabled = Progress.coins < cost


func _on_row(i: int) -> void:
	if Progress.is_skin_owned(i):
		Progress.select_skin(i)
	else:
		if Progress.buy_skin(i, int(Guns.SKINS[i]["cost"])):
			Sfx.play("shop_buy")
	_refresh()


func _on_back() -> void:
	get_tree().change_scene_to_file("res://main_menu.tscn")
