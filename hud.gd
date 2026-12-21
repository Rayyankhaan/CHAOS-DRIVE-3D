# class_name GameHUD  (disabled duplicate; active class is in res://scripts/ui/hud.gd)
extends CanvasLayer

## Gameplay HUD, speed lines, nitro meter & button, coin counter, mission & daily trackers,
## touch/keyboard input aggregator, main menu, worlds selector, garage, missions, pause, and game-over UI.

signal start_requested
signal pause_toggled
signal resume_requested
signal restart_requested
signal main_menu_requested
signal nitro_requested
signal horn_state_changed(is_pressed: bool)
signal mute_toggled(is_muted: bool)
signal vehicle_equipped(vehicle_id: String)
signal vehicle_unlocked(vehicle_name: String, rarity: int)
signal environment_selected(env_id: String)
signal world_unlocked(env_name: String, accent: Color)
signal tutorial_finished(launch_game: bool)
signal ui_button_clicked
signal context_audio_requested(context_id: int)

var _left_held: bool = false
var _right_held: bool = false
var _gas_held: bool = false
var _brake_held: bool = false
var _drift_held: bool = false
var _game_over_lock_timer: float = 0.0
var _near_miss_tween: Tween = null
var _coin_pop_tween: Tween = null
var _mission_banner_tween: Tween = null
var _ach_tween: Tween = null
var _countdown_tween: Tween = null
var _logo_tween: Tween = null
var _fade_tween: Tween = null
var _is_muted: bool = false
var _touch_controls_enabled: bool = true
var _speed_fx_enabled: bool = true
var _return_to_gameover_after_garage: bool = false
var _menu_slogan_timer: float = 0.0
var _last_coin_total: int = -1
var _title_enter_tween: Tween = null

var _save_manager: SaveManager = null
var _mission_manager: MissionManager = null
var _daily_manager: DailyChallengeManager = null

@onready var _speed_lines: SpeedLinesOverlay = $SpeedLines
@onready var _gameplay_root: Control = $GameplayRoot
@onready var _score_value: Label = $GameplayRoot/TopLeft/VBox/ScoreRow/ScoreValue
@onready var _best_value: Label = $GameplayRoot/TopLeft/VBox/BestRow/BestValue
@onready var _coin_value: Label = $GameplayRoot/TopLeft/VBox/CoinsRow/CoinValue
@onready var _shield_badge: PanelContainer = $GameplayRoot/ShieldBadge
@onready var _shield_label: Label = $GameplayRoot/ShieldBadge/ShieldLabel
@onready var _zone_tag: Label = $GameplayRoot/TopCenter/VBox/ZoneTag
@onready var _distance_value: Label = $GameplayRoot/TopCenter/VBox/DistanceValue
@onready var _mission_mini_title: Label = $GameplayRoot/MissionMini/VBox/TitleLabel
@onready var _mission_mini_prog: Label = $GameplayRoot/MissionMini/VBox/ProgLabel
@onready var _speed_value: Label = $GameplayRoot/SpeedPanel/VBox/SpeedRow/SpeedValue
@onready var _speed_bar: ProgressBar = $GameplayRoot/SpeedPanel/VBox/SpeedBar
@onready var _nitro_bar: ProgressBar = $GameplayRoot/SpeedPanel/VBox/NitroRow/NitroBar
@onready var _nitro_state_label: Label = $GameplayRoot/SpeedPanel/VBox/NitroRow/NitroStateLabel
@onready var _pause_btn: Button = $GameplayRoot/PauseButton
@onready var _near_miss_banner: PanelContainer = $GameplayRoot/NearMissBanner
@onready var _near_miss_label: Label = $GameplayRoot/NearMissBanner/NearMissLabel
@onready var _coin_popup: Label = $GameplayRoot/CoinPopupLabel
@onready var _mission_banner: PanelContainer = $GameplayRoot/MissionCompleteBanner
@onready var _mission_banner_label: Label = $GameplayRoot/MissionCompleteBanner/Label

@onready var _touch_controls: Control = $GameplayRoot/TouchControls
@onready var _btn_left: TouchPadButton = $GameplayRoot/TouchControls/LeftCluster/BtnSteerLeft
@onready var _btn_right: TouchPadButton = $GameplayRoot/TouchControls/LeftCluster/BtnSteerRight
@onready var _btn_brake: TouchPadButton = $GameplayRoot/TouchControls/RightCluster/BtnBrake
@onready var _btn_gas: TouchPadButton = $GameplayRoot/TouchControls/RightCluster/BtnGas
@onready var _btn_nitro: TouchPadButton = $GameplayRoot/TouchControls/RightCluster/BtnNitro
@onready var _btn_drift: TouchPadButton = $GameplayRoot/TouchControls/RightCluster/BtnDrift
@onready var _btn_horn: TouchPadButton = $GameplayRoot/TouchControls/LeftCluster/BtnHorn

@onready var _start_overlay: Control = $StartOverlay
@onready var _start_title_label: Label = $StartOverlay/TopBand/BrandCard/VBox/Title
@onready var _start_slogan_label: Label = $StartOverlay/TopBand/BrandCard/VBox/SloganLabel
@onready var _start_world_label: Label = $StartOverlay/TopBand/BrandCard/VBox/Subtitle
@onready var _start_car_label: Label = $StartOverlay/TopBand/BrandCard/VBox/CarInfoRow/SelectedCarLabel
@onready var _start_coins_label: Label = $StartOverlay/TopBand/BrandCard/VBox/CarInfoRow/MenuCoinsLabel
@onready var _start_best_label: Label = $StartOverlay/TopBand/BrandCard/VBox/BestStatsLabel
@onready var _start_stats_label: Label = $StartOverlay/TopBand/BrandCard/VBox/PlayerStatsLabel
@onready var _daily_title_label: Label = $StartOverlay/TopBand/DailyPanel/VBox/TopRow/DailyTitle
@onready var _daily_reward_label: Label = $StartOverlay/TopBand/DailyPanel/VBox/TopRow/DailyReward
@onready var _daily_prog_label: Label = $StartOverlay/TopBand/DailyPanel/VBox/BottomRow/DailyProg
@onready var _daily_timer_label: Label = $StartOverlay/TopBand/DailyPanel/VBox/BottomRow/DailyTimer
@onready var _btn_drive: Button = $StartOverlay/BottomDock/VBox/ActionBar/BtnDrive
@onready var _btn_worlds: Button = $StartOverlay/BottomDock/VBox/ActionBar/BtnWorlds
@onready var _btn_garage: Button = $StartOverlay/BottomDock/VBox/ActionBar/BtnGarage
@onready var _btn_missions: Button = $StartOverlay/BottomDock/VBox/ActionBar/BtnMissions
@onready var _btn_settings: Button = $StartOverlay/BottomDock/VBox/ActionBar/BtnSettings

@onready var _pause_overlay: Control = $PauseOverlay
@onready var _pause_missions_label: Label = $PauseOverlay/CenterBox/Card/VBox/PauseMissionsLabel
@onready var _btn_resume: Button = $PauseOverlay/CenterBox/Card/VBox/BtnResume
@onready var _btn_pause_restart: Button = $PauseOverlay/CenterBox/Card/VBox/BtnRestart
@onready var _btn_mute: Button = $PauseOverlay/CenterBox/Card/VBox/BtnMute
@onready var _btn_pause_menu: Button = $PauseOverlay/CenterBox/Card/VBox/BtnMainMenu

@onready var _game_over_overlay: Control = $GameOverOverlay
@onready var _go_title_label: Label = $GameOverOverlay/CenterBox/Card/VBox/Title
@onready var _go_sub_label: Label = $GameOverOverlay/CenterBox/Card/VBox/GameOverSubLabel
@onready var _new_record_badge: Label = $GameOverOverlay/CenterBox/Card/VBox/NewRecordBadge
@onready var _go_distance_val: Label = $GameOverOverlay/CenterBox/Card/VBox/StatsGrid/DistVal
@onready var _go_best_dist_val: Label = $GameOverOverlay/CenterBox/Card/VBox/StatsGrid/BestDistVal
@onready var _go_score_val: Label = $GameOverOverlay/CenterBox/Card/VBox/StatsGrid/ScoreVal
@onready var _go_best_score_val: Label = $GameOverOverlay/CenterBox/Card/VBox/StatsGrid/BestScoreVal
@onready var _go_nearmiss_val: Label = $GameOverOverlay/CenterBox/Card/VBox/StatsGrid/NearMissVal
@onready var _go_coins_val: Label = $GameOverOverlay/CenterBox/Card/VBox/StatsGrid/RunCoinsVal
@onready var _go_total_coins_val: Label = $GameOverOverlay/CenterBox/Card/VBox/StatsGrid/TotalCoinsVal
@onready var _go_missions_label: Label = $GameOverOverlay/CenterBox/Card/VBox/GameOverMissionsLabel
@onready var _btn_restart: Button = $GameOverOverlay/CenterBox/Card/VBox/ActionRow/BtnRestartRun
@onready var _btn_go_garage: Button = $GameOverOverlay/CenterBox/Card/VBox/ActionRow/BtnGoGarage
@onready var _btn_go_menu: Button = $GameOverOverlay/CenterBox/Card/VBox/ActionRow/BtnGoMenu

@onready var _countdown_overlay: Control = $CountdownOverlay
@onready var _countdown_world: Label = $CountdownOverlay/VBox/CountdownWorldLabel
@onready var _countdown_slogan: Label = $CountdownOverlay/VBox/CountdownSloganLabel
@onready var _countdown_number: Label = $CountdownOverlay/VBox/CountdownNumber

@onready var _ach_banner: PanelContainer = $AchievementBanner
@onready var _ach_title: Label = $AchievementBanner/VBox/AchTitle
@onready var _ach_sub: Label = $AchievementBanner/VBox/AchSub

@onready var _garage_overlay: GarageOverlay = $GarageOverlay
@onready var _missions_overlay: MissionsOverlay = $MissionsOverlay
@onready var _env_selector: EnvironmentSelector = $EnvironmentSelector
@onready var _settings_overlay: SettingsOverlay = $SettingsOverlay
@onready var _tutorial_overlay: TutorialOverlay = $TutorialOverlay


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_near_miss_banner.visible = false
	_near_miss_banner.modulate.a = 0.0
	_coin_popup.visible = false
	_mission_banner.visible = false
	_countdown_overlay.visible = false
	_ach_banner.visible = false
	_speed_lines.visible = false
	_apply_safe_area_insets()
	if not get_viewport().size_changed.is_connected(_on_viewport_size_changed):
		get_viewport().size_changed.connect(_on_viewport_size_changed)
	_setup_racing_typography_and_motion()
	_start_logo_pulse()

	_btn_left.set_pad_text("◀")
	_btn_right.set_pad_text("▶")
	_btn_brake.set_pad_text("BRAKE")
	_btn_gas.set_pad_text("GAS")
	_btn_nitro.set_pad_text("NITRO")
	_btn_drift.set_pad_text("DRIFT")
	_btn_horn.set_pad_text("HORN")

	_btn_left.press_state_changed.connect(func(p: bool) -> void: _left_held = p)
	_btn_right.press_state_changed.connect(func(p: bool) -> void: _right_held = p)
	_btn_gas.press_state_changed.connect(func(p: bool) -> void: _gas_held = p)
	_btn_brake.press_state_changed.connect(func(p: bool) -> void: _brake_held = p)
	_btn_nitro.press_state_changed.connect(func(p: bool) -> void:
		if p:
			nitro_requested.emit()
	)
	_btn_drift.press_state_changed.connect(func(p: bool) -> void: _drift_held = p)
	_btn_horn.press_state_changed.connect(func(p: bool) -> void: horn_state_changed.emit(p))

	_pause_btn.pressed.connect(func() -> void:
		ui_button_clicked.emit()
		pause_toggled.emit()
	)
	_btn_drive.pressed.connect(func() -> void:
		ui_button_clicked.emit()
		start_requested.emit()
	)
	_btn_worlds.pressed.connect(func() -> void:
		ui_button_clicked.emit()
		_start_overlay.visible = false
		_env_selector.open_selector()
		_fade_in(_env_selector)
	)
	_btn_garage.pressed.connect(func() -> void:
		ui_button_clicked.emit()
		_return_to_gameover_after_garage = false
		_start_overlay.visible = false
		_garage_overlay.open_garage()
		context_audio_requested.emit(AudioManager.AudioContext.GARAGE)
		_fade_in(_garage_overlay)
	)
	_btn_missions.pressed.connect(func() -> void:
		ui_button_clicked.emit()
		_start_overlay.visible = false
		_missions_overlay.open_missions()
		_fade_in(_missions_overlay)
	)
	_btn_settings.pressed.connect(func() -> void:
		ui_button_clicked.emit()
		_start_overlay.visible = false
		_settings_overlay.open_settings()
		_fade_in(_settings_overlay)
	)

	_env_selector.closed.connect(func() -> void:
		_refresh_start_menu_badges()
		_start_overlay.visible = true
		_fade_in(_start_overlay)
	)
	_env_selector.environment_selected.connect(func(eid: String) -> void:
		_refresh_start_menu_badges()
		environment_selected.emit(eid)
	)
	_env_selector.world_unlocked.connect(func(env_name: String, accent: Color) -> void:
		world_unlocked.emit(env_name, accent)
	)
	_env_selector.ui_click.connect(func() -> void: ui_button_clicked.emit())

	_garage_overlay.closed.connect(func() -> void:
		_refresh_start_menu_badges()
		context_audio_requested.emit(AudioManager.AudioContext.MENU)
		if _return_to_gameover_after_garage:
			_return_to_gameover_after_garage = false
			_game_over_overlay.visible = true
			_fade_in(_game_over_overlay)
		else:
			_start_overlay.visible = true
			_fade_in(_start_overlay)
	)
	_garage_overlay.vehicle_equipped.connect(func(vid: String) -> void:
		_refresh_start_menu_badges()
		vehicle_equipped.emit(vid)
	)
	_garage_overlay.vehicle_unlocked.connect(func(vname: String, rarity: int) -> void:
		vehicle_unlocked.emit(vname, rarity)
	)
	_garage_overlay.ui_click.connect(func() -> void: ui_button_clicked.emit())

	_settings_overlay.closed.connect(func() -> void:
		_refresh_start_menu_badges()
		_start_overlay.visible = true
		_fade_in(_start_overlay)
	)
	_settings_overlay.replay_tutorial_requested.connect(func() -> void:
		_settings_overlay.visible = false
		_tutorial_overlay.open_tutorial(false)
		_fade_in(_tutorial_overlay)
	)
	_settings_overlay.ui_click.connect(func() -> void: ui_button_clicked.emit())

	_tutorial_overlay.finished.connect(func(launch_game: bool) -> void:
		if not launch_game:
			_start_overlay.visible = true
			_fade_in(_start_overlay)
		tutorial_finished.emit(launch_game)
	)
	_tutorial_overlay.ui_click.connect(func() -> void: ui_button_clicked.emit())

	_btn_go_garage.pressed.connect(func() -> void:
		ui_button_clicked.emit()
		_return_to_gameover_after_garage = true
		_game_over_overlay.visible = false
		_garage_overlay.open_garage()
		context_audio_requested.emit(AudioManager.AudioContext.GARAGE)
		_fade_in(_garage_overlay)
	)

	_missions_overlay.closed.connect(func() -> void:
		_refresh_start_menu_badges()
		_start_overlay.visible = true
		_fade_in(_start_overlay)
	)
	_missions_overlay.ui_click.connect(func() -> void: ui_button_clicked.emit())

	_btn_resume.pressed.connect(func() -> void:
		ui_button_clicked.emit()
		resume_requested.emit()
	)
	_btn_pause_restart.pressed.connect(func() -> void:
		ui_button_clicked.emit()
		restart_requested.emit()
	)
	_btn_pause_menu.pressed.connect(func() -> void:
		ui_button_clicked.emit()
		main_menu_requested.emit()
	)
	_btn_restart.pressed.connect(func() -> void:
		ui_button_clicked.emit()
		restart_requested.emit()
	)
	_btn_go_menu.pressed.connect(func() -> void:
		ui_button_clicked.emit()
		main_menu_requested.emit()
	)
	_btn_mute.pressed.connect(func() -> void:
		_is_muted = not _is_muted
		_btn_mute.text = "SOUND: OFF" if _is_muted else "SOUND: ON"
		mute_toggled.emit(_is_muted)
		ui_button_clicked.emit()
	)


func initialize_progression(
		save_mgr: SaveManager,
		mission_mgr: MissionManager,
		daily_mgr: DailyChallengeManager
) -> void:
	_save_manager = save_mgr
	_mission_manager = mission_mgr
	_daily_manager = daily_mgr

	_garage_overlay.initialize(save_mgr)
	_missions_overlay.initialize(mission_mgr, save_mgr)
	_env_selector.initialize(save_mgr)
	_settings_overlay.initialize(save_mgr)
	_tutorial_overlay.initialize(save_mgr)

	_save_manager.coins_changed.connect(func(total_c: int) -> void:
		_coin_value.text = str(total_c)
		if _last_coin_total >= 0 and total_c > _last_coin_total:
			RacingUITheme.pop_value_label(_coin_value, Color(1.0, 0.90, 0.28))
		_last_coin_total = total_c
		_refresh_start_menu_badges()
	)
	_mission_manager.missions_updated.connect(_refresh_mission_widgets)
	_daily_manager.daily_updated.connect(_refresh_daily_panel)

	_last_coin_total = _save_manager.total_coins
	_coin_value.text = str(_save_manager.total_coins)
	_refresh_start_menu_badges()
	_refresh_mission_widgets()
	_refresh_daily_panel()


func _process(delta: float) -> void:
	if _game_over_lock_timer > 0.0:
		_game_over_lock_timer -= delta
	if _start_overlay.visible:
		_menu_slogan_timer += delta
		if _menu_slogan_timer >= 4.5:
			_menu_slogan_timer = 0.0
			_start_slogan_label.text = BrandTextCatalog.pick_menu_slogan()
		if _daily_manager != null:
			_daily_timer_label.text = "NEXT: %s" % _daily_manager.get_time_until_next_challenge()


func _on_viewport_size_changed() -> void:
	if is_node_ready():
		_apply_safe_area_insets()


func _apply_safe_area_insets() -> void:
	var win_size: Vector2 = get_viewport().get_visible_rect().size
	if win_size.x <= 0.0 or win_size.y <= 0.0:
		return
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win_px: Vector2i = DisplayServer.window_get_size()
	if safe.size.x <= 0 or safe.size.y <= 0 or win_px.x <= 0 or win_px.y <= 0:
		return
	var scale_x: float = win_size.x / float(win_px.x)
	var scale_y: float = win_size.y / float(win_px.y)
	var left_pad: float = clampf(float(safe.position.x) * scale_x, 0.0, 72.0)
	var top_pad: float = clampf(float(safe.position.y) * scale_y, 0.0, 48.0)
	var right_px: int = maxi(0, win_px.x - (safe.position.x + safe.size.x))
	var right_pad: float = clampf(float(right_px) * scale_x, 0.0, 72.0)
	_gameplay_root.offset_left = left_pad
	_gameplay_root.offset_top = top_pad
	_gameplay_root.offset_right = -right_pad
	_start_overlay.offset_left = left_pad
	_start_overlay.offset_top = top_pad
	_start_overlay.offset_right = -right_pad


func _setup_racing_typography_and_motion() -> void:
	var shared_theme: Theme = RacingUITheme.build_theme()
	for root_ctrl in [_gameplay_root, _start_overlay, _pause_overlay, _game_over_overlay, _countdown_overlay, _ach_banner]:
		if root_ctrl != null:
			root_ctrl.theme = shared_theme

	RacingUITheme.style_display_label(_start_title_label, Color(0.10, 0.65, 1.0, 0.72))
	var title_sweep: ShaderMaterial = RacingUITheme.get_sweep_material(0.40, 0.28)
	if title_sweep != null:
		_start_title_label.material = title_sweep
	RacingUITheme.style_heading_label(_start_slogan_label)
	RacingUITheme.style_heading_label(_start_world_label)
	RacingUITheme.style_heading_label(_daily_title_label)
	RacingUITheme.style_numeric_label(_daily_reward_label)

	RacingUITheme.style_display_label(_countdown_number, Color(0.12, 0.78, 1.0, 0.80))
	RacingUITheme.style_heading_label(_countdown_world)
	RacingUITheme.style_display_label(_go_title_label, Color(0.95, 0.32, 0.24, 0.65))
	RacingUITheme.style_display_label(_ach_title, Color(1.0, 0.82, 0.22, 0.72))

	for num_lbl in [_score_value, _best_value, _coin_value, _distance_value, _speed_value, _go_distance_val, _go_best_dist_val, _go_score_val, _go_best_score_val, _go_nearmiss_val, _go_coins_val, _go_total_coins_val]:
		RacingUITheme.style_numeric_label(num_lbl)

	RacingUITheme.enhance_button(_btn_drive, true)
	RacingUITheme.enhance_button(_btn_restart, true)
	RacingUITheme.enhance_button(_btn_resume, true)
	for sec_btn in [_btn_worlds, _btn_garage, _btn_missions, _btn_settings, _pause_btn, _btn_pause_restart, _btn_mute, _btn_pause_menu, _btn_go_garage, _btn_go_menu]:
		RacingUITheme.enhance_button(sec_btn, false)


func _play_start_menu_entrance() -> void:
	if _title_enter_tween != null and _title_enter_tween.is_valid():
		_title_enter_tween.kill()
	_start_title_label.pivot_offset = _start_title_label.size * 0.5
	_start_title_label.modulate.a = 0.0
	_start_title_label.scale = Vector2(0.90, 0.90)
	_start_slogan_label.modulate.a = 0.0
	_start_world_label.modulate.a = 0.0
	_title_enter_tween = create_tween()
	_title_enter_tween.set_parallel(true)
	_title_enter_tween.tween_property(_start_title_label, "modulate:a", 1.0, 0.28).set_ease(Tween.EASE_OUT)
	_title_enter_tween.tween_property(_start_title_label, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_title_enter_tween.tween_property(_start_slogan_label, "modulate:a", 1.0, 0.24).set_delay(0.10)
	_title_enter_tween.tween_property(_start_world_label, "modulate:a", 1.0, 0.24).set_delay(0.18)


func _start_logo_pulse() -> void:
	if _logo_tween != null and _logo_tween.is_valid():
		_logo_tween.kill()
	_start_title_label.pivot_offset = Vector2(180.0, 24.0)
	_logo_tween = create_tween()
	_logo_tween.set_loops()
	_logo_tween.tween_property(_start_title_label, "scale", Vector2(1.022, 1.022), 1.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_logo_tween.tween_property(_start_title_label, "scale", Vector2.ONE, 1.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _unhandled_input(event: InputEvent) -> void:
	if _tutorial_overlay.visible:
		if event.is_action_pressed("pause"):
			_tutorial_overlay.finish_tutorial(false)
			get_viewport().set_input_as_handled()
		return

	if _settings_overlay.visible:
		if event.is_action_pressed("pause"):
			_settings_overlay.close_settings()
			get_viewport().set_input_as_handled()
		return

	if _env_selector.visible:
		if event.is_action_pressed("pause"):
			_env_selector.close_selector()
			get_viewport().set_input_as_handled()
		return

	if _garage_overlay.visible:
		if event.is_action_pressed("pause"):
			_garage_overlay.close_garage()
			get_viewport().set_input_as_handled()
		return

	if _missions_overlay.visible:
		if event.is_action_pressed("pause"):
			_missions_overlay.visible = false
			_refresh_start_menu_badges()
			_start_overlay.visible = true
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("pause"):
		if not _start_overlay.visible and not _game_over_overlay.visible:
			pause_toggled.emit()
			get_viewport().set_input_as_handled()
		return

	if _start_overlay.visible:
		if event.is_action_pressed("accelerate") or event.is_action_pressed("ui_accept"):
			ui_button_clicked.emit()
			start_requested.emit()
			get_viewport().set_input_as_handled()
	elif _game_over_overlay.visible and _game_over_lock_timer <= 0.0:
		if event.is_action_pressed("ui_accept"):
			ui_button_clicked.emit()
			restart_requested.emit()
			get_viewport().set_input_as_handled()


func get_touch_steer() -> float:
	var val: float = 0.0
	if _left_held:
		val -= 1.0
	if _right_held:
		val += 1.0
	return val


func get_touch_throttle() -> float:
	return 1.0 if _gas_held else 0.0


func get_touch_brake() -> float:
	return 1.0 if _brake_held else 0.0


func get_touch_drift() -> bool:
	return _drift_held


func apply_display_settings(touch_enabled: bool, speed_fx_enabled: bool, muted: bool) -> void:
	_touch_controls_enabled = touch_enabled
	_speed_fx_enabled = speed_fx_enabled
	_is_muted = muted
	_btn_mute.text = "SOUND: OFF" if _is_muted else "SOUND: ON"
	if _gameplay_root.visible and not _pause_overlay.visible:
		_touch_controls.visible = _touch_controls_enabled
	if not _speed_fx_enabled:
		_speed_lines.set_speed_state(0.0, false)


func open_tutorial_overlay(launch_on_finish: bool) -> void:
	_start_overlay.visible = false
	_tutorial_overlay.open_tutorial(launch_on_finish)
	_fade_in(_tutorial_overlay)


func play_countdown_step(text_val: String, accent: Color, world_name: String, world_slogan: String) -> void:
	_start_overlay.visible = false
	_pause_overlay.visible = false
	_game_over_overlay.visible = false
	_garage_overlay.visible = false
	_missions_overlay.visible = false
	_env_selector.visible = false
	_settings_overlay.visible = false
	_tutorial_overlay.visible = false
	_gameplay_root.visible = true
	_touch_controls.visible = false

	_countdown_overlay.visible = true
	_countdown_world.text = world_name.to_upper()
	_countdown_world.add_theme_color_override("font_color", accent)
	_countdown_slogan.text = "\"%s\"" % world_slogan
	_countdown_number.text = text_val
	_countdown_number.add_theme_color_override("font_color", accent)

	if _countdown_tween != null and _countdown_tween.is_valid():
		_countdown_tween.kill()
	_countdown_number.pivot_offset = _countdown_number.size * 0.5
	_countdown_number.scale = Vector2(1.55, 1.55)
	_countdown_number.modulate.a = 0.0
	_countdown_tween = create_tween()
	_countdown_tween.set_parallel(true)
	_countdown_tween.tween_property(_countdown_number, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_countdown_tween.tween_property(_countdown_number, "modulate:a", 1.0, 0.16)
	if text_val == "GO!":
		_countdown_tween.chain().tween_interval(0.32)
		_countdown_tween.chain().tween_property(_countdown_overlay, "modulate:a", 0.0, 0.25)
		_countdown_tween.chain().tween_callback(func() -> void:
			_countdown_overlay.visible = false
			_countdown_overlay.modulate.a = 1.0
		)


func hide_countdown() -> void:
	if _countdown_tween != null and _countdown_tween.is_valid():
		_countdown_tween.kill()
	_countdown_overlay.visible = false
	_countdown_overlay.modulate.a = 1.0


func show_achievement_banner(title_txt: String, sub_txt: String, accent: Color = Color(1.0, 0.85, 0.25)) -> void:
	_ach_title.text = title_txt
	_ach_title.add_theme_color_override("font_color", accent)
	_ach_sub.text = sub_txt
	var sb := _ach_banner.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = accent

	if _ach_tween != null and _ach_tween.is_valid():
		_ach_tween.kill()
	_ach_banner.visible = true
	_ach_banner.modulate.a = 0.0
	_ach_banner.scale = Vector2(0.84, 0.84)
	_ach_banner.pivot_offset = _ach_banner.size * 0.5
	_ach_tween = create_tween()
	_ach_tween.set_parallel(true)
	_ach_tween.tween_property(_ach_banner, "modulate:a", 1.0, 0.18)
	_ach_tween.tween_property(_ach_banner, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ach_tween.chain().tween_interval(2.4)
	_ach_tween.chain().tween_property(_ach_banner, "modulate:a", 0.0, 0.30)
	_ach_tween.chain().tween_callback(func() -> void: _ach_banner.visible = false)


func show_start_screen(best_score: int, best_distance: float) -> void:
	hide_countdown()
	_return_to_gameover_after_garage = false
	_start_overlay.visible = true
	_pause_overlay.visible = false
	_game_over_overlay.visible = false
	_garage_overlay.visible = false
	_missions_overlay.visible = false
	_env_selector.visible = false
	_settings_overlay.visible = false
	_tutorial_overlay.visible = false
	_gameplay_root.visible = false
	_speed_lines.set_speed_state(0.0, false)
	_start_slogan_label.text = BrandTextCatalog.pick_menu_slogan()
	_start_best_label.text = "BEST SCORE: %d   |   BEST DISTANCE: %d m" % [best_score, int(best_distance)]
	_refresh_start_menu_badges()
	_refresh_daily_panel()
	_fade_in(_start_overlay)
	_play_start_menu_entrance()


func show_driving_hud() -> void:
	_start_overlay.visible = false
	_pause_overlay.visible = false
	_game_over_overlay.visible = false
	_garage_overlay.visible = false
	_missions_overlay.visible = false
	_env_selector.visible = false
	_settings_overlay.visible = false
	_tutorial_overlay.visible = false
	_gameplay_root.visible = true
	_touch_controls.visible = _touch_controls_enabled
	_reset_touch_states()
	_refresh_mission_widgets()
	_apply_world_accent()
	if _save_manager != null:
		_coin_value.text = str(_save_manager.total_coins)


func show_pause_menu(show_menu: bool) -> void:
	_pause_overlay.visible = show_menu
	_touch_controls.visible = (not show_menu) and _touch_controls_enabled
	if show_menu:
		_reset_touch_states()
		_refresh_mission_widgets()
		_fade_in(_pause_overlay)


func show_game_over(summary: Dictionary) -> void:
	hide_countdown()
	_game_over_lock_timer = 0.45
	_pause_overlay.visible = false
	_touch_controls.visible = false
	_gameplay_root.visible = false
	_game_over_overlay.visible = true
	_speed_lines.set_speed_state(0.0, false)
	_reset_touch_states()

	_go_title_label.text = BrandTextCatalog.pick_game_over_slogan()
	_go_sub_label.text = "ONE MORE RUN? YOUR NEXT RECORD IS WAITING."

	var is_record: bool = bool(summary.get("is_new_best_score", false)) or bool(summary.get("is_new_best_distance", false))
	_new_record_badge.visible = is_record

	_go_distance_val.text = "%d m" % int(summary.get("distance", 0.0))
	_go_best_dist_val.text = "%d m" % int(summary.get("best_distance", 0.0))
	_go_score_val.text = str(int(summary.get("score", 0)))
	_go_best_score_val.text = str(int(summary.get("best_score", 0)))
	_go_nearmiss_val.text = str(int(summary.get("near_misses", 0)))
	_go_coins_val.text = "+%d" % int(summary.get("run_coins", 0))
	_go_total_coins_val.text = str(int(summary.get("total_coins", 0)))
	if _mission_manager != null:
		var items: Array[Dictionary] = _mission_manager.get_missions_display()
		var done_cnt: int = 0
		for m in items:
			if bool(m["completed"]):
				done_cnt += 1
		_go_missions_label.text = "MISSIONS THIS SESSION: %d / %d COMPLETE" % [done_cnt, items.size()]
	_fade_in(_game_over_overlay)


func update_score(score: int, best_score: int, distance_m: float) -> void:
	_score_value.text = str(score)
	_best_value.text = str(best_score)
	_distance_value.text = "%d m" % int(distance_m)


func update_speed(speed_kmh: float, speed_norm: float, is_nitro: bool = false) -> void:
	_speed_value.text = str(int(roundf(speed_kmh)))
	_speed_bar.value = clampf(speed_norm * 100.0, 0.0, 100.0)
	if is_nitro:
		_speed_value.add_theme_color_override("font_color", Color(0.32, 0.96, 1.0))
	elif speed_norm > 0.82:
		_speed_value.add_theme_color_override("font_color", Color(1.0, 0.82, 0.30))
	else:
		_speed_value.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	if _speed_fx_enabled:
		_speed_lines.set_speed_state(speed_norm, is_nitro)
	else:
		_speed_lines.set_speed_state(0.0, false)


func update_nitro(charge: float, is_active: bool, can_activate: bool) -> void:
	_nitro_bar.value = clampf(charge, 0.0, 100.0)
	if is_active:
		_nitro_state_label.text = "BOOSTING!"
		_nitro_state_label.add_theme_color_override("font_color", Color(0.32, 0.95, 1.0))
		_btn_nitro.modulate.a = 1.0
	elif can_activate:
		_nitro_state_label.text = "READY (SHIFT)"
		_nitro_state_label.add_theme_color_override("font_color", Color(0.28, 0.88, 1.0))
		_btn_nitro.modulate.a = 0.95
	else:
		_nitro_state_label.text = "CHARGING..."
		_nitro_state_label.add_theme_color_override("font_color", Color(0.62, 0.72, 0.84))
		_btn_nitro.modulate.a = 0.42


func update_armor_badge(remaining: int) -> void:
	_shield_badge.visible = remaining > 0
	if remaining > 0:
		_shield_label.text = "SHIELD x%d" % remaining


func show_event_banner(text_val: String, bg_color: Color = Color(0.98, 0.56, 0.08, 0.92)) -> void:
	_near_miss_label.text = text_val
	var sb := _near_miss_banner.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.bg_color = bg_color

	if _near_miss_tween != null and _near_miss_tween.is_valid():
		_near_miss_tween.kill()

	_near_miss_banner.visible = true
	_near_miss_banner.modulate.a = 1.0
	_near_miss_banner.scale = Vector2(0.75, 0.75)
	_near_miss_banner.pivot_offset = _near_miss_banner.size * 0.5

	_near_miss_tween = create_tween()
	_near_miss_tween.tween_property(_near_miss_banner, "scale", Vector2(1.06, 1.06), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_near_miss_tween.tween_property(_near_miss_banner, "scale", Vector2.ONE, 0.10)
	_near_miss_tween.tween_interval(0.90)
	_near_miss_tween.tween_property(_near_miss_banner, "modulate:a", 0.0, 0.24)
	_near_miss_tween.tween_callback(func() -> void: _near_miss_banner.visible = false)


func show_near_miss_popup(bonus: int, combo: int) -> void:
	var phrase: String = BrandTextCatalog.pick_message("near_miss")
	var txt: String = ("%s  +%d  (x%d)" % [phrase, bonus, combo]) if combo > 1 else ("%s  +%d" % [phrase, bonus])
	show_event_banner(txt, Color(0.98, 0.56, 0.08, 0.92))
	RacingUITheme.pop_value_label(_score_value, Color(1.0, 0.84, 0.32))


func show_coin_popup(amount: int) -> void:
	_coin_popup.text = "+%d COIN" % amount
	if _coin_pop_tween != null and _coin_pop_tween.is_valid():
		_coin_pop_tween.kill()

	_coin_popup.visible = true
	_coin_popup.modulate.a = 1.0
	_coin_popup.position = Vector2(284.0, 74.0)

	_coin_pop_tween = create_tween()
	_coin_pop_tween.set_parallel(true)
	_coin_pop_tween.tween_property(_coin_popup, "position:y", 42.0, 0.45).set_ease(Tween.EASE_OUT)
	_coin_pop_tween.tween_property(_coin_popup, "modulate:a", 0.0, 0.45).set_delay(0.15)
	_coin_pop_tween.chain().tween_callback(func() -> void: _coin_popup.visible = false)


func show_mission_completed_banner(title_txt: String, reward: int) -> void:
	_mission_banner_label.text = title_txt if reward <= 0 else ("%s  (+%d COINS)" % [title_txt, reward])
	if _mission_banner_tween != null and _mission_banner_tween.is_valid():
		_mission_banner_tween.kill()

	_mission_banner.visible = true
	_mission_banner.modulate.a = 1.0
	_mission_banner.scale = Vector2(0.85, 0.85)
	_mission_banner.pivot_offset = _mission_banner.size * 0.5

	_mission_banner_tween = create_tween()
	_mission_banner_tween.tween_property(_mission_banner, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_mission_banner_tween.tween_interval(2.0)
	_mission_banner_tween.tween_property(_mission_banner, "modulate:a", 0.0, 0.35)
	_mission_banner_tween.tween_callback(func() -> void: _mission_banner.visible = false)


func _apply_world_accent() -> void:
	if _save_manager == null:
		return
	var spec: Dictionary = EnvironmentCatalog.get_spec(_save_manager.selected_environment)
	var accent: Color = spec["accent_color"]
	_zone_tag.text = str(spec["name"]).to_upper()
	_zone_tag.add_theme_color_override("font_color", accent)


func _refresh_start_menu_badges() -> void:
	if _save_manager == null:
		return
	var car_spec: Dictionary = VehicleCatalog.get_spec(_save_manager.selected_vehicle)
	var env_spec: Dictionary = EnvironmentCatalog.get_spec(_save_manager.selected_environment)
	var accent: Color = env_spec["accent_color"]

	_start_world_label.text = "WORLD: %s" % str(env_spec["name"]).to_upper()
	_start_world_label.add_theme_color_override("font_color", accent)
	_start_car_label.text = "CAR: %s" % str(car_spec["name"]).to_upper()
	_start_coins_label.text = "COINS: %d" % _save_manager.total_coins
	_start_stats_label.text = "RUNS: %d   |   NEAR MISSES: %d   |   DAILIES: %d" % [
		_save_manager.total_runs,
		_save_manager.total_near_misses,
		_save_manager.total_daily_completed,
	]
	_apply_world_accent()

	if _mission_manager != null and _mission_manager.has_completed_slots():
		_btn_missions.text = "MISSIONS ★"
	else:
		_btn_missions.text = "MISSIONS"


func _refresh_daily_panel() -> void:
	if _daily_manager == null:
		return
	var info: Dictionary = _daily_manager.get_display_info()
	_daily_title_label.text = "DAILY: %s" % str(info["title"])
	_daily_reward_label.text = "+%d COINS" % int(info["reward"])
	if bool(info["completed"]):
		_daily_prog_label.text = "COMPLETED & CLAIMED ✓"
		_daily_prog_label.add_theme_color_override("font_color", Color(0.24, 0.94, 0.62))
	else:
		_daily_prog_label.text = "%d / %d" % [int(info["progress"]), int(info["target"])]
		_daily_prog_label.add_theme_color_override("font_color", Color(0.65, 0.90, 1.0))
	_daily_timer_label.text = "NEXT: %s" % str(info["countdown"])


func _refresh_mission_widgets() -> void:
	if _mission_manager == null:
		return
	var items: Array[Dictionary] = _mission_manager.get_missions_display()

	var chosen: Dictionary = {}
	for m in items:
		if not bool(m["completed"]):
			chosen = m
			break
	if chosen.is_empty() and not items.is_empty():
		chosen = items[0]

	if not chosen.is_empty():
		_mission_mini_title.text = str(chosen["title"])
		if bool(chosen["completed"]):
			_mission_mini_prog.text = "DONE ✓"
		else:
			_mission_mini_prog.text = "%d / %d" % [int(chosen["progress"]), int(chosen["target"])]

	var lines: Array[String] = []
	for m in items:
		var st: String = "DONE ✓" if bool(m["completed"]) else ("%d/%d" % [int(m["progress"]), int(m["target"])])
		lines.append("• %s  [%s]" % [str(m["title"]), st])
	_pause_missions_label.text = "\n".join(lines)


func _fade_in(ctrl: Control) -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	ctrl.modulate.a = 0.0
	_fade_tween = create_tween()
	_fade_tween.tween_property(ctrl, "modulate:a", 1.0, 0.16).set_ease(Tween.EASE_OUT)


func _reset_touch_states() -> void:
	_left_held = false
	_right_held = false
	_gas_held = false
	_brake_held = false
	_drift_held = false
