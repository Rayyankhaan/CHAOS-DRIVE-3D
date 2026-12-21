class_name RacingUITheme
extends RefCounted

## Centralized arcade-racing typography, StyleBox palette, and lightweight
## button/counter motion helpers shared across HUD and all menu overlays.

const FONT_DISPLAY_NAMES: PackedStringArray = [
	"Bahnschrift SemiCondensed",
	"Bahnschrift",
	"Roboto Condensed",
	"Arial Narrow",
	"Impact",
	"sans-serif",
]
const FONT_BODY_NAMES: PackedStringArray = [
	"Bahnschrift",
	"Roboto",
	"Segoe UI",
	"Arial",
	"sans-serif",
]

static var _display_font: FontVariation = null
static var _heading_font: FontVariation = null
static var _numeric_font: FontVariation = null
static var _body_font: FontVariation = null
static var _shared_theme: Theme = null
static var _sweep_shader: Shader = null


static func get_display_font() -> FontVariation:
	if _display_font == null:
		var sys := SystemFont.new()
		sys.font_names = FONT_DISPLAY_NAMES
		sys.font_weight = 800
		sys.font_stretch = 85
		sys.oversampling = 2.0
		var fv := FontVariation.new()
		fv.base_font = sys
		fv.variation_embolden = 0.24
		fv.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(-0.15, 1.0), Vector2.ZERO)
		fv.spacing_glyph = 2
		_display_font = fv
	return _display_font


static func get_heading_font() -> FontVariation:
	if _heading_font == null:
		var sys := SystemFont.new()
		sys.font_names = FONT_DISPLAY_NAMES
		sys.font_weight = 700
		sys.font_stretch = 90
		sys.oversampling = 2.0
		var fv := FontVariation.new()
		fv.base_font = sys
		fv.variation_embolden = 0.14
		fv.spacing_glyph = 1
		_heading_font = fv
	return _heading_font


static func get_numeric_font() -> FontVariation:
	if _numeric_font == null:
		var sys := SystemFont.new()
		sys.font_names = FONT_BODY_NAMES
		sys.font_weight = 800
		sys.oversampling = 2.0
		var fv := FontVariation.new()
		fv.base_font = sys
		fv.variation_embolden = 0.18
		fv.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(-0.10, 1.0), Vector2.ZERO)
		fv.spacing_glyph = 1
		_numeric_font = fv
	return _numeric_font


static func get_body_font() -> FontVariation:
	if _body_font == null:
		var sys := SystemFont.new()
		sys.font_names = FONT_BODY_NAMES
		sys.font_weight = 500
		sys.oversampling = 2.0
		var fv := FontVariation.new()
		fv.base_font = sys
		fv.spacing_glyph = 0
		_body_font = fv
	return _body_font


static func get_sweep_material(intensity: float = 0.36, speed: float = 0.30) -> ShaderMaterial:
	if _sweep_shader == null:
		_sweep_shader = load("res://assets/shaders/ui_light_sweep.gdshader") as Shader
	if _sweep_shader == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = _sweep_shader
	mat.set_shader_parameter("sweep_intensity", intensity)
	mat.set_shader_parameter("sweep_speed", speed)
	mat.set_shader_parameter("sweep_width", 0.12)
	mat.set_shader_parameter("sweep_color", Color(1.0, 0.32, 0.34, 1.0))
	return mat


static func build_theme() -> Theme:
	if _shared_theme != null:
		return _shared_theme

	var t := Theme.new()
	t.default_font = get_body_font()
	t.default_font_size = 15

	t.set_font("font", "Button", get_heading_font())
	t.set_color("font_color", "Button", Color(0.95, 0.98, 1.0))
	t.set_color("font_hover_color", "Button", Color(1.0, 1.0, 1.0))
	t.set_color("font_pressed_color", "Button", Color(0.84, 0.96, 1.0))
	t.set_color("font_focus_color", "Button", Color(1.0, 1.0, 1.0))
	t.set_color("font_disabled_color", "Button", Color(0.46, 0.54, 0.66, 0.72))

	t.set_stylebox("normal", "Button", _make_btn_style(Color(0.08, 0.08, 0.10, 0.95), Color(0.55, 0.57, 0.62, 0.72), 2))
	t.set_stylebox("hover", "Button", _make_btn_style(Color(0.14, 0.08, 0.09, 0.98), Color(0.95, 0.22, 0.26, 1.0), 2))
	t.set_stylebox("pressed", "Button", _make_btn_style(Color(0.45, 0.06, 0.08, 1.0), Color(1.0, 0.38, 0.40, 1.0), 2))
	t.set_stylebox("focus", "Button", _make_btn_style(Color(0.14, 0.08, 0.09, 0.98), Color(0.95, 0.22, 0.26, 1.0), 2))
	t.set_stylebox("disabled", "Button", _make_btn_style(Color(0.06, 0.06, 0.07, 0.65), Color(0.28, 0.29, 0.32, 0.35), 1))

	t.set_font("font", "Label", get_body_font())
	t.set_color("font_color", "Label", Color(0.94, 0.97, 1.0))

	_shared_theme = t
	return t


static func _make_btn_style(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	sb.shadow_color = Color(0.0, 0.02, 0.08, 0.42)
	sb.shadow_size = 4
	return sb


static func style_display_label(lbl: Label, shadow_col: Color = Color(0.92, 0.12, 0.16, 0.72)) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_override("font", get_display_font())
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.09, 0.92))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 3)
	lbl.add_theme_color_override("font_shadow_color", shadow_col)


static func style_heading_label(lbl: Label) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_override("font", get_heading_font())
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.09, 0.85))


static func style_numeric_label(lbl: Label) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_override("font", get_numeric_font())
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.09, 0.92))


static func enhance_button(btn: Button, is_primary: bool = false) -> void:
	if btn == null or btn.has_meta("_racing_enhanced"):
		return
	btn.set_meta("_racing_enhanced", true)
	btn.add_theme_font_override("font", get_heading_font())
	btn.add_theme_constant_override("outline_size", 2)
	btn.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.12, 0.88))

	if is_primary:
		btn.add_theme_stylebox_override("normal", _make_btn_style(Color(0.82, 0.10, 0.14, 1.0), Color(1.0, 0.42, 0.44, 1.0), 2))
		btn.add_theme_stylebox_override("hover", _make_btn_style(Color(0.96, 0.14, 0.18, 1.0), Color(1.0, 0.68, 0.68, 1.0), 2))
		btn.add_theme_stylebox_override("pressed", _make_btn_style(Color(0.62, 0.06, 0.09, 1.0), Color(1.0, 0.38, 0.40, 1.0), 2))
		btn.add_theme_stylebox_override("focus", _make_btn_style(Color(0.96, 0.14, 0.18, 1.0), Color(1.0, 0.68, 0.68, 1.0), 2))
		var sweep_mat: ShaderMaterial = get_sweep_material(0.38, 0.32)
		if sweep_mat != null:
			btn.material = sweep_mat

	btn.mouse_entered.connect(func() -> void:
		if not btn.disabled:
			_tween_btn(btn, Vector2(1.035, 1.035), Color(1.08, 1.12, 1.18, 1.0), 0.12)
	)
	btn.mouse_exited.connect(func() -> void:
		_tween_btn(btn, Vector2.ONE, Color.WHITE, 0.14)
	)
	btn.focus_entered.connect(func() -> void:
		if not btn.disabled:
			_tween_btn(btn, Vector2(1.03, 1.03), Color(1.06, 1.10, 1.16, 1.0), 0.12)
	)
	btn.focus_exited.connect(func() -> void:
		_tween_btn(btn, Vector2.ONE, Color.WHITE, 0.14)
	)
	btn.button_down.connect(func() -> void:
		if not btn.disabled:
			_tween_btn(btn, Vector2(0.965, 0.965), Color(0.92, 0.96, 1.0, 1.0), 0.06)
	)
	btn.button_up.connect(func() -> void:
		var target_scale := Vector2(1.035, 1.035) if btn.is_hovered() and not btn.disabled else Vector2.ONE
		_tween_btn(btn, target_scale, Color.WHITE, 0.10)
	)


static func _tween_btn(btn: Button, target_scale: Vector2, target_mod: Color, dur: float) -> void:
	if not is_instance_valid(btn) or not btn.is_inside_tree():
		return
	btn.pivot_offset = btn.size * 0.5
	var old_tw: Variant = btn.get_meta("_btn_tw", null)
	if old_tw is Tween and (old_tw as Tween).is_valid():
		(old_tw as Tween).kill()
	var tw: Tween = btn.create_tween()
	tw.set_parallel(true)
	tw.tween_property(btn, "scale", target_scale, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(btn, "self_modulate", target_mod, dur).set_ease(Tween.EASE_OUT)
	btn.set_meta("_btn_tw", tw)


static func pop_value_label(lbl: Label, flash_col: Color = Color(1.0, 1.0, 1.0)) -> void:
	if not is_instance_valid(lbl) or not lbl.is_inside_tree():
		return
	lbl.pivot_offset = lbl.size * 0.5
	var old_tw: Variant = lbl.get_meta("_pop_tw", null)
	if old_tw is Tween and (old_tw as Tween).is_valid():
		(old_tw as Tween).kill()
	lbl.scale = Vector2(1.22, 1.22)
	lbl.self_modulate = flash_col
	var tw: Tween = lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "self_modulate", Color.WHITE, 0.26).set_ease(Tween.EASE_OUT)
	lbl.set_meta("_pop_tw", tw)


static func apply_to_overlay(root: Control, title_lbl: Label = null) -> void:
	if root == null:
		return
	root.theme = build_theme()
	if title_lbl != null:
		style_display_label(title_lbl)
	_enhance_descendants(root)


static func _enhance_descendants(node: Node) -> void:
	for child in node.get_children():
		if child is Button:
			var btn := child as Button
			var is_prim: bool = btn.name in ["BtnDrive", "BtnRestartRun", "BtnResume", "BtnAction", "BtnNext"]
			enhance_button(btn, is_prim)
		elif child is Label:
			var lbl := child as Label
			if not lbl.has_theme_font_override("font"):
				var fsz: int = lbl.get_theme_font_size("font_size")
				if fsz >= 20:
					style_heading_label(lbl)
		_enhance_descendants(child)
