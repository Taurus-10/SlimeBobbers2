extends Control

const DESCS := [
	"Chainer: first 3 chains are automatic, the last 2 are manual timing.",
	"Overload: all manual. Right-click (charges over 8 kills) for 5 instant-chain shots.",
	"Parry: all manual. When a mistimed shot returns, click as it reaches you to parry it back into a chain.",
	"THE WORLD: shoots a pocketwatch. Right-click (charges over 10 kills) to stop time and roll a road roller 20m ahead, flattening everything.",
	"Mage: right-click (charges over 10 kills) to revive the slimes you've killed. Press F to drop a fire ring at your feet (20s cooldown) that burns nearby slimes.",
]

var _sel_buttons: Array = []
var _desc: Label
var _stats: Label
var _overlay: Control
var _overlay_text: Label
var _overlay_input: LineEdit
var _overlay_action := ""


func _ready() -> void:
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Challenges.clear()
	if Progress.username == "":
		get_tree().call_deferred("change_scene_to_file", "res://name_entry.tscn")
		return
	if not Progress.seen_tutorial:
		get_tree().call_deferred("change_scene_to_file", "res://tutorial.tscn")
		return
	_build()
	_refresh()


func _btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 26)
	b.custom_minimum_size = Vector2(320, 50)
	b.pressed.connect(cb)
	return b


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.09)
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	add_child(bg)

	var center := CenterContainer.new()
	center.anchor_right = 1.0
	center.anchor_bottom = 1.0
	add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	center.add_child(vb)

	var title := Label.new()
	title.text = "SLIME BOBBERS"
	title.add_theme_font_size_override("font_size", 60)
	title.add_theme_color_override("font_color", Color(0.7, 0.9, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	_stats = Label.new()
	_stats.add_theme_font_size_override("font_size", 20)
	_stats.add_theme_color_override("font_color", Color(0.9, 0.9, 0.6))
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_stats)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)
	for i in Game.BULLET_NAMES.size():
		var b := Button.new()
		b.add_theme_font_size_override("font_size", 20)
		b.custom_minimum_size = Vector2(180, 46)
		b.pressed.connect(_select.bind(i))
		row.add_child(b)
		_sel_buttons.append(b)

	_desc = Label.new()
	_desc.add_theme_font_size_override("font_size", 16)
	_desc.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	_desc.custom_minimum_size = Vector2(700, 44)
	vb.add_child(_desc)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	vb.add_child(gap)

	vb.add_child(_btn("Challenges", _on_challenges))
	vb.add_child(_btn("Free Play", _on_free))
	vb.add_child(_btn("Shop", _on_shop))
	vb.add_child(_btn("Locker", _on_skins))
	vb.add_child(_btn("How to Play", _on_tutorial))
	vb.add_child(_btn("Quit", _on_quit))

	var devrow := HBoxContainer.new()
	devrow.alignment = BoxContainer.ALIGNMENT_CENTER
	devrow.add_theme_constant_override("separation", 12)
	vb.add_child(devrow)
	var rb := _btn("Reset Account", _on_reset)
	rb.custom_minimum_size = Vector2(195, 40)
	rb.add_theme_font_size_override("font_size", 18)
	devrow.add_child(rb)
	var db := _btn("Dev Account", _on_dev)
	db.custom_minimum_size = Vector2(195, 40)
	db.add_theme_font_size_override("font_size", 18)
	devrow.add_child(db)

	_build_overlay()


func _build_overlay() -> void:
	_overlay = Control.new()
	_overlay.anchor_right = 1.0
	_overlay.anchor_bottom = 1.0
	_overlay.visible = false
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.8)
	dim.anchor_right = 1.0
	dim.anchor_bottom = 1.0
	_overlay.add_child(dim)
	var cc := CenterContainer.new()
	cc.anchor_right = 1.0
	cc.anchor_bottom = 1.0
	_overlay.add_child(cc)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	cc.add_child(box)
	_overlay_text = Label.new()
	_overlay_text.add_theme_font_size_override("font_size", 22)
	_overlay_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_text.custom_minimum_size = Vector2(680, 150)
	_overlay_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(_overlay_text)
	_overlay_input = LineEdit.new()
	_overlay_input.placeholder_text = "type confirm"
	_overlay_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_input.add_theme_font_size_override("font_size", 22)
	_overlay_input.custom_minimum_size = Vector2(320, 44)
	_overlay_input.text_submitted.connect(func(_t): _overlay_confirm())
	box.add_child(_overlay_input)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var confirm := _btn("Confirm", _overlay_confirm)
	confirm.custom_minimum_size = Vector2(170, 44)
	confirm.add_theme_font_size_override("font_size", 20)
	row.add_child(confirm)
	var cancel := _btn("Cancel", _overlay_cancel)
	cancel.custom_minimum_size = Vector2(170, 44)
	cancel.add_theme_font_size_override("font_size", 20)
	row.add_child(cancel)


func _select(i: int) -> void:
	if Progress.is_unlocked(i):
		Game.set_bullet(i)
		_refresh()


func _refresh() -> void:
	_stats.text = "%s    Lv %d    XP %d    Coins %d    Slime Balls %d" % [Progress.username, Progress.level(), Progress.xp, Progress.coins, Progress.balls]
	for i in _sel_buttons.size():
		var b: Button = _sel_buttons[i]
		var unlocked := Progress.is_unlocked(i)
		b.disabled = not unlocked
		b.text = Game.BULLET_NAMES[i] if unlocked else Game.BULLET_NAMES[i] + "  (locked)"
		b.add_theme_color_override("font_color", Game.BULLET_COLORS[i] if unlocked else Color(0.5, 0.5, 0.5))
		b.modulate = Color(1, 1, 1) if (unlocked and i == Game.selected_bullet) else Color(0.65, 0.65, 0.65)
	_desc.text = DESCS[Game.selected_bullet]


func _on_challenges() -> void:
	get_tree().change_scene_to_file("res://challenges_menu.tscn")


func _on_free() -> void:
	Challenges.clear()
	get_tree().change_scene_to_file("res://game.tscn")


func _on_shop() -> void:
	get_tree().change_scene_to_file("res://shop_menu.tscn")


func _on_skins() -> void:
	get_tree().change_scene_to_file("res://skins_menu.tscn")


func _on_tutorial() -> void:
	get_tree().change_scene_to_file("res://tutorial.tscn")


func _on_quit() -> void:
	get_tree().quit()


func _on_reset() -> void:
	_overlay_action = "reset"
	_overlay_text.add_theme_color_override("font_color", Color(1, 0.5, 0.42))
	_overlay_text.text = "RESET ACCOUNT\n\nThis wipes everything: your name, level, XP, coins, unlocked bullets and skins. It cannot be undone.\n\nType  confirm  below to proceed."
	_overlay_input.text = ""
	_overlay.visible = true
	_overlay_input.grab_focus()


func _on_dev() -> void:
	_overlay_action = "dev"
	_overlay_text.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	_overlay_text.text = "DEV ACCOUNT\n\nThis unlocks EVERYTHING the game has to offer — every bullet and every weapon skin, right now. It's meant for testing the whole game.\n\nType  confirm  below to proceed."
	_overlay_input.text = ""
	_overlay.visible = true
	_overlay_input.grab_focus()


func _overlay_confirm() -> void:
	if _overlay_input.text.strip_edges().to_lower() != "confirm":
		_overlay_text.text = "Type the word  confirm  exactly to proceed, or press Cancel."
		return
	if _overlay_action == "reset":
		Progress.reset_account()
		get_tree().change_scene_to_file("res://name_entry.tscn")
		return
	if _overlay_action == "dev":
		Progress.unlock_all()
	_overlay.visible = false
	_refresh()


func _overlay_cancel() -> void:
	_overlay.visible = false
