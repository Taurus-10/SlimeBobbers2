extends Control

const WALL_PRICE := 15

var _info: Label
var _wall_btn: Button
var _weapon_btns: Array = []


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
	margin.add_theme_constant_override("margin_left", 120)
	margin.add_theme_constant_override("margin_right", 120)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 26)
	add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	var title := Label.new()
	title.text = "SHOP"
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.7, 0.9, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 20)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_info)

	_wall_btn = Button.new()
	_wall_btn.add_theme_font_size_override("font_size", 20)
	_wall_btn.custom_minimum_size = Vector2(360, 44)
	_wall_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_wall_btn.pressed.connect(_on_buy_wall)
	vb.add_child(_wall_btn)

	var hdr := Label.new()
	hdr.text = "DUEL WEAPONS  (used only in the Satan 1v1)"
	hdr.add_theme_font_size_override("font_size", 22)
	hdr.add_theme_color_override("font_color", Color(1, 0.8, 0.5))
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	for i in Game.DUEL_WEAPONS.size():
		var w: Dictionary = Game.DUEL_WEAPONS[i]
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 14)
		var lbl := Label.new()
		lbl.text = "%s   —   %d ammo, %d dmg" % [String(w["name"]), int(w["mag"]), int(w["damage"])]
		lbl.add_theme_font_size_override("font_size", 20)
		lbl.custom_minimum_size = Vector2(360, 44)
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(lbl)
		var btn := Button.new()
		btn.add_theme_font_size_override("font_size", 19)
		btn.custom_minimum_size = Vector2(220, 44)
		btn.pressed.connect(_on_weapon.bind(i))
		row.add_child(btn)
		list.add_child(row)
		_weapon_btns.append(btn)

	var back := Button.new()
	back.text = "Back"
	back.add_theme_font_size_override("font_size", 24)
	back.custom_minimum_size = Vector2(220, 44)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_on_back)
	vb.add_child(back)


func _refresh() -> void:
	_info.text = "Slime Balls: %d      Slime Walls owned: %d" % [Progress.balls, Progress.walls]
	_wall_btn.text = "Buy Slime Wall  (%d balls)" % WALL_PRICE
	_wall_btn.disabled = Progress.balls < WALL_PRICE
	for i in _weapon_btns.size():
		var btn: Button = _weapon_btns[i]
		var cost := int(Game.DUEL_WEAPONS[i]["cost"])
		if Progress.selected_weapon == i:
			btn.text = "Equipped"
			btn.disabled = true
		elif Progress.is_weapon_owned(i):
			btn.text = "Equip"
			btn.disabled = false
		else:
			btn.text = "Buy  (%d balls)" % cost
			btn.disabled = Progress.balls < cost


func _on_buy_wall() -> void:
	if Progress.spend_balls(WALL_PRICE):
		Progress.walls += 1
		Progress.save_game()
		Sfx.play("shop_buy")
	_refresh()


func _on_weapon(i: int) -> void:
	if Progress.is_weapon_owned(i):
		Progress.select_weapon(i)
	else:
		if Progress.buy_weapon(i, int(Game.DUEL_WEAPONS[i]["cost"])):
			Sfx.play("shop_buy")
	_refresh()


func _on_back() -> void:
	get_tree().change_scene_to_file("res://main_menu.tscn")
