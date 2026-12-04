extends CanvasLayer

signal finished(result: int)
enum { SUCCESS, WRONG, TIMEOUT }

@export var duration: float = 2.5
@export var sweep_oneway: float = 1.0
@export var sweet_half: float = 0.22

const BAR_W := 460.0
const BAR_H := 46.0
const NEEDLE_W := 8.0
const Y := -24.0

var _running := false
var _pos := 0.0
var _vel := 1.0
var _elapsed := 0.0
var _sweet := 0.5

var _sweet_rect: ColorRect
var _needle: ColorRect
var _elements: Array = []


func _ready() -> void:
	add_to_group("timing")
	layer = 20
	_build()
	_set_shown(false)


func _add(ctrl: Control, ox: float, oy: float, w: float, h: float) -> void:
	ctrl.anchor_left = 0.5
	ctrl.anchor_right = 0.5
	ctrl.anchor_top = 0.5
	ctrl.anchor_bottom = 0.5
	ctrl.offset_left = ox
	ctrl.offset_right = ox + w
	ctrl.offset_top = oy
	ctrl.offset_bottom = oy + h
	ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ctrl)
	_elements.append(ctrl)


func _build() -> void:
	var title := Label.new()
	title.text = "TIME YOUR STRIKE  -  click in the green"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1, 1, 1))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	title.add_theme_constant_override("outline_size", 6)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_add(title, -280.0, Y - 54.0, 560.0, 30.0)

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	_add(bg, -BAR_W * 0.5, Y, BAR_W, BAR_H)

	_sweet_rect = ColorRect.new()
	_sweet_rect.color = Color(0.3, 0.95, 0.4, 0.9)
	_add(_sweet_rect, -BAR_W * 0.5, Y, sweet_half * 2.0 * BAR_W, BAR_H)

	_needle = ColorRect.new()
	_needle.color = Color(1, 1, 1)
	_add(_needle, -NEEDLE_W * 0.5, Y - 6.0, NEEDLE_W, BAR_H + 12.0)


func _set_shown(v: bool) -> void:
	for e in _elements:
		e.visible = v


func start() -> void:
	_running = true
	_elapsed = 0.0
	_pos = 0.0
	_vel = 1.0
	_sweet = randf_range(0.22, 0.78)
	var sx := -BAR_W * 0.5 + (_sweet - sweet_half) * BAR_W
	_sweet_rect.offset_left = sx
	_sweet_rect.offset_right = sx + sweet_half * 2.0 * BAR_W
	_update_needle()
	_set_shown(true)


func _process(delta: float) -> void:
	if not _running:
		return
	var rd := delta / maxf(Engine.time_scale, 0.001)
	_elapsed += rd
	_pos += _vel * rd / maxf(sweep_oneway, 0.05)
	if _pos >= 1.0:
		_pos = 1.0
		_vel = -1.0
	elif _pos <= 0.0:
		_pos = 0.0
		_vel = 1.0
	_update_needle()
	if _elapsed >= duration:
		_finish(TIMEOUT)


func _update_needle() -> void:
	var x := -BAR_W * 0.5 + _pos * BAR_W - NEEDLE_W * 0.5
	_needle.offset_left = x
	_needle.offset_right = x + NEEDLE_W


func _input(event: InputEvent) -> void:
	if _running and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		if absf(_pos - _sweet) <= sweet_half:
			_finish(SUCCESS)
		else:
			_finish(WRONG)


func _finish(result: int) -> void:
	_running = false
	_set_shown(false)
	finished.emit(result)
