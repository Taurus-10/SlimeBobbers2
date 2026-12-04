extends Control

var _total := 0
var _index := 0
var _step := 0

var _title: Label
var _item: Label
var _hint: Label
var _crate: Panel
var _badge: Panel


func _ready() -> void:
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_total = Progress.pending_boxes
	if _total <= 0:
		get_tree().call_deferred("change_scene_to_file", "res://main_menu.tscn")
		return
	_build()
	_open_box()


func _style(c: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	for corner in ["corner_radius_top_left", "corner_radius_top_right", "corner_radius_bottom_left", "corner_radius_bottom_right"]:
		sb.set(corner, 12)
	for edge in ["border_width_left", "border_width_right", "border_width_top", "border_width_bottom"]:
		sb.set(edge, 4)
	sb.border_color = border
	return sb


func _mk(text: String, size: int, color: Color, ax: float, ay: float, ox: float, oy: float, w: float, h: float) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.anchor_left = ax
	l.anchor_right = ax
	l.anchor_top = ay
	l.anchor_bottom = ay
	l.offset_left = ox
	l.offset_right = ox + w
	l.offset_top = oy
	l.offset_bottom = oy + h
	add_child(l)
	return l


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.04, 0.06)
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_title = _mk("", 32, Color(1, 0.9, 0.5), 0.5, 0.0, -300, 40, 600, 44)

	_crate = Panel.new()
	_crate.add_theme_stylebox_override("panel", _style(Color(0.4, 0.26, 0.12), Color(1, 0.85, 0.4)))
	_crate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crate.anchor_left = 0.5
	_crate.anchor_right = 0.5
	_crate.anchor_top = 0.5
	_crate.anchor_bottom = 0.5
	_crate.offset_left = -110
	_crate.offset_right = 110
	_crate.offset_top = -160
	_crate.offset_bottom = 60
	_crate.pivot_offset = Vector2(110, 110)
	add_child(_crate)
	var q := Label.new()
	q.text = "?"
	q.add_theme_font_size_override("font_size", 120)
	q.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	q.anchor_right = 1.0
	q.anchor_bottom = 1.0
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crate.add_child(q)

	_item = _mk("", 46, Color(1, 0.9, 0.4), 0.5, 0.5, -400, 100, 800, 120)
	_item.pivot_offset = Vector2(400, 60)

	_hint = _mk("Click to open", 22, Color(1, 1, 1, 0.7), 0.5, 1.0, -300, -70, 600, 30)

	_badge = Panel.new()
	_badge.add_theme_stylebox_override("panel", _style(Color(0.9, 0.3, 0.2), Color(1, 0.8, 0.5)))
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.anchor_left = 1.0
	_badge.anchor_right = 1.0
	_badge.anchor_top = 1.0
	_badge.anchor_bottom = 1.0
	_badge.offset_left = -100
	_badge.offset_right = -40
	_badge.offset_top = -100
	_badge.offset_bottom = -40
	_badge.visible = false
	add_child(_badge)
	var b := Label.new()
	b.text = "1"
	b.add_theme_font_size_override("font_size", 30)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.anchor_right = 1.0
	b.anchor_bottom = 1.0
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.add_child(b)


func _open_box() -> void:
	_step = 0
	_title.text = "LOOT BOX   %d / %d" % [_index + 1, _total]
	_item.text = ""
	_badge.visible = false
	_crate.visible = true
	_hint.text = "Click to open"
	_pop(_crate, Vector2(110, 110))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()


func _advance() -> void:
	match _step:
		0:
			Progress.add_xp(50)
			_item.text = "+50 XP"
			_item.add_theme_color_override("font_color", Color(1, 0.9, 0.4))
			_badge.visible = true
			_hint.text = "Click for item 2"
			_pop(_item, Vector2(400, 60))
			_step = 1
		1:
			_badge.visible = false
			var txt := "+50 XP"
			var col := Color(1, 0.9, 0.4)
			if randf() < 0.4:
				var bullet := Progress.unlock_random()
				if bullet >= 0:
					txt = "NEW BULLET:\n%s!" % Game.BULLET_NAMES[bullet]
					col = Color(0.6, 1, 0.7)
				else:
					Progress.add_xp(50)
			else:
				Progress.add_xp(50)
			_item.text = txt
			_item.add_theme_color_override("font_color", col)
			_pop(_item, Vector2(400, 60))
			Progress.pending_boxes = maxi(0, Progress.pending_boxes - 1)
			Progress.save_game()
			_hint.text = "Click to continue"
			_step = 2
		2:
			_index += 1
			if _index >= _total:
				get_tree().change_scene_to_file("res://main_menu.tscn")
			else:
				_open_box()


func _pop(node: Control, pivot: Vector2) -> void:
	node.pivot_offset = pivot
	node.scale = Vector2(1.6, 1.6)
	var t := create_tween()
	t.tween_property(node, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
