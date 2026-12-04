extends Control

var _edit: LineEdit


func _ready() -> void:
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()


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
	vb.add_theme_constant_override("separation", 18)
	center.add_child(vb)

	var title := Label.new()
	title.text = "ENTER YOUR NAME"
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.7, 0.9, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	_edit = LineEdit.new()
	_edit.placeholder_text = "Reaper"
	_edit.text = Progress.username
	_edit.max_length = 16
	_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit.add_theme_font_size_override("font_size", 28)
	_edit.custom_minimum_size = Vector2(360, 54)
	_edit.text_submitted.connect(func(_t): _confirm())
	vb.add_child(_edit)

	var confirm := Button.new()
	confirm.text = "Confirm"
	confirm.add_theme_font_size_override("font_size", 26)
	confirm.custom_minimum_size = Vector2(240, 50)
	confirm.pressed.connect(_confirm)
	vb.add_child(confirm)

	_edit.grab_focus()


func _confirm() -> void:
	var n := _edit.text.strip_edges()
	Progress.username = n if n != "" else "Reaper"
	Progress.save_game()
	get_tree().change_scene_to_file("res://main_menu.tscn")
