class_name SettingsOverlay
extends Control

## Persistent settings screen covering Audio, Graphics presets (Low/Med/High),
## Touch/Steering controls, Gameplay toggles, Tutorial replay, and Reset.

signal closed
signal replay_tutorial_requested
signal ui_click

var _save_manager: SaveManager = null
var _updating_ui: bool = false

@onready var _music_slider: HSlider = $CenterBox/Card/VBox/Scroll/Grid/MusicRow/MusicSlider
@onready var _music_val_lbl: Label = $CenterBox/Card/VBox/Scroll/Grid/MusicRow/MusicVal
@onready var _sfx_slider: HSlider = $CenterBox/Card/VBox/Scroll/Grid/SfxRow/SfxSlider
@onready var _sfx_val_lbl: Label = $CenterBox/Card/VBox/Scroll/Grid/SfxRow/SfxVal
@onready var _btn_mute: Button = $CenterBox/Card/VBox/Scroll/Grid/BtnMute

@onready var _gfx_buttons: Array[Button] = [
	$CenterBox/Card/VBox/Scroll/Grid/GfxRow/BtnLow,
	$CenterBox/Card/VBox/Scroll/Grid/GfxRow/BtnMed,
	$CenterBox/Card/VBox/Scroll/Grid/GfxRow/BtnHigh,
]

@onready var _btn_touch: Button = $CenterBox/Card/VBox/Scroll/Grid/BtnTouch
@onready var _sens_slider: HSlider = $CenterBox/Card/VBox/Scroll/Grid/SensRow/SensSlider
@onready var _sens_val_lbl: Label = $CenterBox/Card/VBox/Scroll/Grid/SensRow/SensVal
@onready var _btn_assist: Button = $CenterBox/Card/VBox/Scroll/Grid/BtnAssist
@onready var _btn_shake: Button = $CenterBox/Card/VBox/Scroll/Grid/BtnShake
@onready var _btn_speed_fx: Button = $CenterBox/Card/VBox/Scroll/Grid/BtnSpeedFx
@onready var _btn_tutorial: Button = $CenterBox/Card/VBox/Scroll/Grid/BtnTutorial

@onready var _btn_reset: Button = $CenterBox/Card/VBox/FooterRow/BtnReset
@onready var _btn_back: Button = $CenterBox/Card/VBox/FooterRow/BtnBack


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RacingUITheme.apply_to_overlay(self, $CenterBox/Card/VBox/Title)
	var credits_lbl := Label.new()
	credits_lbl.text = "3D Credits: \"low poly supercar\" by \"the 86 guy\" (CC BY 4.0) - https://sketchfab.com/3d-models/low-poly-supercar-6a00959ab47b4fc5b08e8c92590904bd"
	credits_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credits_lbl.add_theme_font_size_override("font_size", 11)
	credits_lbl.add_theme_color_override("font_color", Color(0.62, 0.72, 0.86, 0.9))
	$CenterBox/Card/VBox.add_child(credits_lbl)

	_music_slider.value_changed.connect(func(v: float) -> void:
		if _updating_ui or _save_manager == null: return
		_save_manager.music_volume = clampf(v, 0.0, 1.0)
		_music_val_lbl.text = "%d%%" % int(roundf(v * 100.0))
		_save_manager.notify_settings_updated(true)
	)
	_sfx_slider.value_changed.connect(func(v: float) -> void:
		if _updating_ui or _save_manager == null: return
		_save_manager.sfx_volume = clampf(v, 0.0, 1.0)
		_sfx_val_lbl.text = "%d%%" % int(roundf(v * 100.0))
		_save_manager.notify_settings_updated(true)
	)
	_btn_mute.pressed.connect(func() -> void:
		ui_click.emit()
		if _save_manager == null: return
		_save_manager.is_muted = not _save_manager.is_muted
		_save_manager.notify_settings_updated(true)
		_refresh_ui()
	)

	for i in range(_gfx_buttons.size()):
		var q: int = i
		_gfx_buttons[i].pressed.connect(func() -> void:
			ui_click.emit()
			if _save_manager == null: return
			_save_manager.graphics_quality = q
			_save_manager.notify_settings_updated(true)
			_refresh_ui()
		)

	_btn_touch.pressed.connect(func() -> void:
		ui_click.emit()
		if _save_manager == null: return
		_save_manager.touch_controls_enabled = not _save_manager.touch_controls_enabled
		_save_manager.notify_settings_updated(true)
		_refresh_ui()
	)
	_sens_slider.value_changed.connect(func(v: float) -> void:
		if _updating_ui or _save_manager == null: return
		_save_manager.steering_sensitivity = clampf(v, 0.6, 1.5)
		_sens_val_lbl.text = "%.2fx" % _save_manager.steering_sensitivity
		_save_manager.notify_settings_updated(true)
	)
	_btn_assist.pressed.connect(func() -> void:
		ui_click.emit()
		if _save_manager == null: return
		_save_manager.steering_assist = not _save_manager.steering_assist
		_save_manager.notify_settings_updated(true)
		_refresh_ui()
	)
	_btn_shake.pressed.connect(func() -> void:
		ui_click.emit()
		if _save_manager == null: return
		_save_manager.camera_shake_enabled = not _save_manager.camera_shake_enabled
		_save_manager.notify_settings_updated(true)
		_refresh_ui()
	)
	_btn_speed_fx.pressed.connect(func() -> void:
		ui_click.emit()
		if _save_manager == null: return
		_save_manager.speed_effects_enabled = not _save_manager.speed_effects_enabled
		_save_manager.notify_settings_updated(true)
		_refresh_ui()
	)
	_btn_tutorial.pressed.connect(func() -> void:
		ui_click.emit()
		visible = false
		replay_tutorial_requested.emit()
	)
	_btn_reset.pressed.connect(func() -> void:
		ui_click.emit()
		if _save_manager == null: return
		_save_manager.reset_settings()
		_refresh_ui()
	)
	_btn_back.pressed.connect(func() -> void:
		ui_click.emit()
		close_settings()
	)


func initialize(save_mgr: SaveManager) -> void:
	_save_manager = save_mgr
	_refresh_ui()


func open_settings() -> void:
	visible = true
	_refresh_ui()


func close_settings() -> void:
	visible = false
	closed.emit()


func _refresh_ui() -> void:
	if _save_manager == null:
		return
	_updating_ui = true

	_music_slider.value = _save_manager.music_volume
	_music_val_lbl.text = "%d%%" % int(roundf(_save_manager.music_volume * 100.0))
	_sfx_slider.value = _save_manager.sfx_volume
	_sfx_val_lbl.text = "%d%%" % int(roundf(_save_manager.sfx_volume * 100.0))
	_btn_mute.text = "MUTED: YES" if _save_manager.is_muted else "MUTED: NO"

	for i in range(_gfx_buttons.size()):
		_gfx_buttons[i].modulate = Color(0.32, 0.92, 1.0) if i == _save_manager.graphics_quality else Color(0.75, 0.80, 0.88)

	_btn_touch.text = "TOUCH CONTROLS: ON" if _save_manager.touch_controls_enabled else "TOUCH CONTROLS: OFF"
	_sens_slider.value = _save_manager.steering_sensitivity
	_sens_val_lbl.text = "%.2fx" % _save_manager.steering_sensitivity
	_btn_assist.text = "STEER ASSIST: ON" if _save_manager.steering_assist else "STEER ASSIST: OFF"
	_btn_shake.text = "CAMERA SHAKE: ON" if _save_manager.camera_shake_enabled else "CAMERA SHAKE: OFF"
	_btn_speed_fx.text = "SPEED EFFECTS: ON" if _save_manager.speed_effects_enabled else "SPEED EFFECTS: OFF"

	_updating_ui = false
