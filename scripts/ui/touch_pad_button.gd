class_name TouchPadButton
extends Control

## Multi-touch friendly arcade button supporting simultaneous left/right thumb
## ScreenTouch/ScreenDrag input on Android and mouse testing on desktop.

signal press_state_changed(is_pressed: bool)

@export var label_text: String = ""
@export var accent_color: Color = Color(0.18, 0.72, 1.0, 1.0)
@export var idle_alpha: float = 0.58

var is_pressed: bool = false

var _active_touch_index: int = -1
var _mouse_held: bool = false
var _panel: Panel
var _label: Label
var _idle_style: StyleBoxFlat
var _pressed_style: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_visuals()
	_apply_visual_state(false)


func _build_visuals() -> void:
	_idle_style = StyleBoxFlat.new()
	_idle_style.bg_color = Color(0.06, 0.09, 0.14, 0.55)
	_idle_style.border_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.65)
	_idle_style.set_border_width_all(2)
	_idle_style.set_corner_radius_all(18)

	_pressed_style = StyleBoxFlat.new()
	_pressed_style.bg_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.42)
	_pressed_style.border_color = Color(1.0, 1.0, 1.0, 0.95)
	_pressed_style.set_border_width_all(3)
	_pressed_style.set_corner_radius_all(18)

	_panel = Panel.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.text = label_text
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


func set_pad_text(text_val: String) -> void:
	label_text = text_val
	if _label != null:
		_label.text = text_val


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		if is_pressed:
			_release_all()
		return

	if event is InputEventScreenTouch:
		var touch_ev := event as InputEventScreenTouch
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * touch_ev.position
		var inside: bool = Rect2(Vector2.ZERO, size).has_point(local_pos)
		if touch_ev.pressed and inside and _active_touch_index == -1:
			_active_touch_index = touch_ev.index
			_set_pressed(true)
		elif not touch_ev.pressed and touch_ev.index == _active_touch_index:
			_active_touch_index = -1
			_set_pressed(_mouse_held)
	elif event is InputEventScreenDrag:
		var drag_ev := event as InputEventScreenDrag
		if drag_ev.index == _active_touch_index:
			var local_pos_d: Vector2 = get_global_transform_with_canvas().affine_inverse() * drag_ev.position
			var margin := Vector2(18.0, 18.0)
			var expanded := Rect2(-margin, size + margin * 2.0)
			if not expanded.has_point(local_pos_d):
				_active_touch_index = -1
				_set_pressed(_mouse_held)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_held = mb.pressed
			_set_pressed(_mouse_held or _active_touch_index != -1)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_release_all()


func _release_all() -> void:
	_active_touch_index = -1
	_mouse_held = false
	_set_pressed(false)


func _set_pressed(val: bool) -> void:
	if is_pressed == val:
		return
	is_pressed = val
	_apply_visual_state(val)
	press_state_changed.emit(val)


func _apply_visual_state(pressed: bool) -> void:
	if _panel == null:
		return
	_panel.add_theme_stylebox_override("panel", _pressed_style if pressed else _idle_style)
	modulate.a = 0.98 if pressed else idle_alpha
	scale = Vector2(0.94, 0.94) if pressed else Vector2.ONE
	pivot_offset = size * 0.5
