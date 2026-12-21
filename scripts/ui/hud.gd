class_name GameHUD

extends CanvasLayer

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
signal garage_requested
signal career_requested
signal settings_requested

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
@onready var _start_world_label: Label = $StartOverlay/TopBand/BrandCard/VBox/SubtitleLabel
@onready var _start_car_label: Label = $StartOverlay/TopBand/BrandCard/VBox/CarInfoRow/SelectedCarLabel
@onready var _start_coins_label: Label = $StartOverlay/TopBand/BrandCard/VBox/CarInfoRow/MenuCoinsLabel
@onready var _start_best_label: Label = $StartOverlay/TopBand/BrandCard/VBox/BestStatsLabel
@onready var _start_stats_label: Label = $StartOverlay/TopBand/BrandCard/VBox/PlayerStatsLabel
@onready var _top_speed_value: Label = $StartOverlay/TopBand/BrandCard/VBox/StatsRow/TopSpeedValue
@onready var _distance_value_label: Label = $StartOverlay/TopBand/BrandCard/VBox/StatsRow/DistanceValue
@onready var _nitro_value_label: Label = $StartOverlay/TopBand/BrandCard/VBox/StatsRow/NitroValue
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
	if _near_miss_banner != null:
		_near_miss_banner.visible = false
		_near_miss_banner.modulate.a = 0.0
	if _coin_popup != null:
		_coin_popup.visible = false
	if _mission_banner != null:
		_mission_banner.visible = false
	if _countdown_overlay != null:
		_countdown_overlay.visible = false
	if _ach_banner != null:
		_ach_banner.visible = false
	if _speed_lines != null:
		_speed_lines.visible = false

	if _btn_left != null:
		_btn_left.set_pad_text("◀")
		_btn_left.press_state_changed.connect(func(p: bool) -> void: _left_held = p)
	if _btn_right != null:
		_btn_right.set_pad_text("▶")
		_btn_right.press_state_changed.connect(func(p: bool) -> void: _right_held = p)
	if _btn_gas != null:
		_btn_gas.set_pad_text("GAS")
		_btn_gas.press_state_changed.connect(func(p: bool) -> void: _gas_held = p)
	if _btn_brake != null:
		_btn_brake.set_pad_text("BRAKE")
		_btn_brake.press_state_changed.connect(func(p: bool) -> void: _brake_held = p)
	if _btn_nitro != null:
		_btn_nitro.set_pad_text("NITRO")
		_btn_nitro.press_state_changed.connect(func(p: bool) -> void:
			if p:
				nitro_requested.emit()
		)
	if _btn_drift != null:
		_btn_drift.set_pad_text("DRIFT")
		_btn_drift.press_state_changed.connect(func(p: bool) -> void: _drift_held = p)
	if _btn_horn != null:
		_btn_horn.set_pad_text("HORN")
		_btn_horn.press_state_changed.connect(func(p: bool) -> void: horn_state_changed.emit(p))

	if _pause_btn != null:
		_pause_btn.pressed.connect(func() -> void:
			ui_button_clicked.emit()
			pause_toggled.emit()
		)
	if _btn_drive != null:
		_btn_drive.pressed.connect(func() -> void:
			ui_button_clicked.emit()
			start_requested.emit()
		)
	if _btn_worlds != null:
		_btn_worlds.pressed.connect(func() -> void:
			ui_button_clicked.emit()
			if _start_overlay != null:
				_start_overlay.visible = false
			if _env_selector != null:
				_env_selector.open_selector()
				_fade_in(_env_selector)
		)
	if _btn_garage != null:
		_btn_garage.pressed.connect(func() -> void:
			ui_button_clicked.emit()
			_return_to_gameover_after_garage = false
			if _start_overlay != null:
				_start_overlay.visible = false
			if _garage_overlay != null:
				_garage_overlay.open_garage()
				context_audio_requested.emit(AudioManager.AudioContext.GARAGE)
				_fade_in(_garage_overlay)
		)
	if _btn_missions != null:
		_btn_missions.pressed.connect(func() -> void:
			ui_button_clicked.emit()
			if _start_overlay != null:
				_start_overlay.visible = false
			if _missions_overlay != null:
				_missions_overlay.open_missions()
				_fade_in(_missions_overlay)
		)
	if _btn_settings != null:
		_btn_settings.pressed.connect(func() -> void:
			ui_button_clicked.emit()
			if _start_overlay != null:
				_start_overlay.visible = false
			if _settings_overlay != null:
				_settings_overlay.open_settings()
				_fade_in(_settings_overlay)
		)

	if _env_selector != null:
		_env_selector.closed.connect(func() -> void:
			if _start_overlay != null:
				_start_overlay.visible = true
				_fade_in(_start_overlay)
		)
		_env_selector.environment_selected.connect(func(eid: String) -> void:
			environment_selected.emit(eid)
		)
		_env_selector.world_unlocked.connect(func(env_name: String, accent: Color) -> void:
			world_unlocked.emit(env_name, accent)
		)
		_env_selector.ui_click.connect(func() -> void: ui_button_clicked.emit())

	if _garage_overlay != null:
		_garage_overlay.closed.connect(func() -> void:
			context_audio_requested.emit(AudioManager.AudioContext.MENU)
			if _return_to_gameover_after_garage:
				_return_to_gameover_after_garage = false
				if _game_over_overlay != null:
					_game_over_overlay.visible = true
					_fade_in(_game_over_overlay)
			else:
				if _start_overlay != null:
					_start_overlay.visible = true
					_fade_in(_start_overlay)
		)
		_garage_overlay.vehicle_equipped.connect(func(vid: String) -> void:
			vehicle_equipped.emit(vid)
		)
		_garage_overlay.vehicle_unlocked.connect(func(vname: String, rarity: int) -> void:
			vehicle_unlocked.emit(vname, rarity)
		)
		_garage_overlay.ui_click.connect(func() -> void: ui_button_clicked.emit())

	if _settings_overlay != null:
		_settings_overlay.closed.connect(func() -> void:
			if _start_overlay != null:
				_start_overlay.visible = true
				_fade_in(_start_overlay)
		)
		_settings_overlay.replay_tutorial_requested.connect(func() -> void:
			_settings_overlay.visible = false
			if _tutorial_overlay != null:
				_tutorial_overlay.open_tutorial(false)
				_fade_in(_tutorial_overlay)
		)
		_settings_overlay.ui_click.connect(func() -> void: ui_button_clicked.emit())

	if _tutorial_overlay != null:
		_tutorial_overlay.finished.connect(func(launch_game: bool) -> void:
			if not launch_game and _start_overlay != null:
				_start_overlay.visible = true
				_fade_in(_start_overlay)
			tutorial_finished.emit(launch_game)
		)
		_tutorial_overlay.ui_click.connect(func() -> void: ui_button_clicked.emit())

	if _missions_overlay != null:
		_missions_overlay.closed.connect(func() -> void:
			if _start_overlay != null:
				_start_overlay.visible = true
				_fade_in(_start_overlay)
		)
		_missions_overlay.ui_click.connect(func() -> void: ui_button_clicked.emit())

	if _btn_resume != null:
		_btn_resume.pressed.connect(func() -> void:
			ui_button_clicked.emit()
			resume_requested.emit()
		)
	if _btn_pause_restart != null:
		_btn_pause_restart.pressed.connect(func() -> void:
			ui_button_clicked.emit()
			restart_requested.emit()
		)
	if _btn_pause_menu != null:
		_btn_pause_menu.pressed.connect(func() -> void:
			ui_button_clicked.emit()
			main_menu_requested.emit()
		)
	if _btn_mute != null:
		_btn_mute.pressed.connect(func() -> void:
			_is_muted = not _is_muted
			_btn_mute.text = "SOUND: OFF" if _is_muted else "SOUND: ON"
			mute_toggled.emit(_is_muted)
			ui_button_clicked.emit()
		)
	if _btn_restart != null:
		_btn_restart.pressed.connect(func() -> void:
			ui_button_clicked.emit()
			restart_requested.emit()
		)
	if _btn_go_garage != null:
		_btn_go_garage.pressed.connect(func() -> void:
			ui_button_clicked.emit()
			_return_to_gameover_after_garage = true
			if _game_over_overlay != null:
				_game_over_overlay.visible = false
			if _garage_overlay != null:
				_garage_overlay.open_garage()
				context_audio_requested.emit(AudioManager.AudioContext.GARAGE)
				_fade_in(_garage_overlay)
		)
	if _btn_go_menu != null:
		_btn_go_menu.pressed.connect(func() -> void:
			ui_button_clicked.emit()
			main_menu_requested.emit()
		)


func _fade_in(node: Node) -> void:
	if node != null:
		node.modulate.a = 0.0
		node.visible = true
		var tween = create_tween()
		tween.tween_property(node, "modulate:a", 1.0, 0.2).set_ease(Tween.EASE_OUT)

func _reset_touch_states() -> void:
	_left_held = false
	_right_held = false
	_gas_held = false
	_brake_held = false
	_drift_held = false

func _refresh_mission_widgets() -> void:
	if _mission_manager != null:
		var items: Array[Dictionary] = _mission_manager.get_missions_display()
		var done_cnt: int = 0
		for m in items:
			if bool(m["completed"]):
				done_cnt += 1
		_mission_mini_title.text = "Missions: %d / %d COMPLETE" % [done_cnt, items.size()]
		_mission_mini_prog.text = "%d / %d COMPLETE" % [done_cnt, items.size()]

func _refresh_daily_panel() -> void:
	if _daily_manager == null:
		return
	var info: Dictionary = _daily_manager.get_display_info()
	if _daily_title_label != null:
		_daily_title_label.text = "DAILY: %s" % str(info["title"])
	if _daily_reward_label != null:
		_daily_reward_label.text = "+%d COINS" % int(info["reward"])
	if _daily_prog_label != null:
		if bool(info["completed"]):
			_daily_prog_label.text = "COMPLETED & CLAIMED ✓"
			_daily_prog_label.add_theme_color_override("font_color", Color(0.24, 0.94, 0.62))
		else:
			_daily_prog_label.text = "%d / %d" % [int(info["progress"]), int(info["target"])]
			_daily_prog_label.add_theme_color_override("font_color", Color(0.65, 0.90, 1.0))
	if _daily_timer_label != null:
		_daily_timer_label.text = "NEXT: %s" % str(info["countdown"])

func _update_statistics() -> void:
	if _mission_manager != null and _save_manager != null:
		# Top speed derived from mission progress
		var top_speed: int = 0
		var missions = _mission_manager.get_missions_display()
		for m in missions:
			if m["id"] == "nitro_3":
				top_speed = int(m["progress"] * 150)
		_top_speed_value.text = "%d KM/H" % top_speed
		_distance_value_label.text = "%d m" % int(_save_manager.best_distance)
		_nitro_value_label.text = "NITRO: %d" % _mission_manager._run_near_misses

func update_nitro(charge: float, is_active: bool, can_activate: bool) -> void:
	if _nitro_bar != null:
		_nitro_bar.value = clampf(charge, 0.0, 100.0)
	if _nitro_state_label != null:
		if is_active:
			_nitro_state_label.text = "BOOSTING!"
			_nitro_state_label.add_theme_color_override("font_color", Color(0.32, 0.95, 1.0))
		elif can_activate:
			_nitro_state_label.text = "READY (SHIFT)"
			_nitro_state_label.add_theme_color_override("font_color", Color(0.28, 0.88, 1.0))
		else:
			_nitro_state_label.text = "CHARGING..."
			_nitro_state_label.add_theme_color_override("font_color", Color(0.62, 0.66, 0.72))
	if _btn_nitro != null:
		_btn_nitro.modulate.a = 1.0 if is_active else (0.95 if can_activate else 0.45)


func update_score(score: int, best_score: int, distance_m: float) -> void:
	if _score_value != null:
		_score_value.text = str(score)
	if _best_value != null:
		_best_value.text = str(best_score)
	if _distance_value != null:
		_distance_value.text = "%d m" % int(distance_m)


func update_speed(speed_kmh: float, speed_norm: float, is_nitro: bool = false) -> void:
	if _speed_value != null:
		_speed_value.text = str(int(roundf(speed_kmh)))
		if is_nitro:
			_speed_value.add_theme_color_override("font_color", Color(0.32, 0.96, 1.0))
		elif speed_norm > 0.82:
			_speed_value.add_theme_color_override("font_color", Color(1.0, 0.82, 0.30))
		else:
			_speed_value.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	if _speed_bar != null:
		_speed_bar.value = clampf(speed_norm * 100.0, 0.0, 100.0)
	if _speed_lines != null:
		if _speed_fx_enabled:
			_speed_lines.set_speed_state(speed_norm, is_nitro)
		else:
			_speed_lines.set_speed_state(0.0, false)


func update_armor_badge(remaining: int) -> void:
	if _shield_badge != null:
		_shield_badge.visible = remaining > 0
	if remaining > 0 and _shield_label != null:
		_shield_label.text = "SHIELD x%d" % remaining


func initialize_progression(save_mgr: SaveManager, mission_mgr: MissionManager, daily_mgr: DailyChallengeManager) -> void:
	_save_manager = save_mgr
	_mission_manager = mission_mgr
	_daily_manager = daily_mgr
	if _garage_overlay != null:
		_garage_overlay.initialize(save_mgr)
	if _missions_overlay != null:
		_missions_overlay.initialize(mission_mgr, save_mgr)
	if _env_selector != null:
		_env_selector.initialize(save_mgr)
	if _settings_overlay != null:
		_settings_overlay.initialize(save_mgr)
	if _tutorial_overlay != null:
		_tutorial_overlay.initialize(save_mgr)
	_refresh_mission_widgets()
	_refresh_daily_panel()


func apply_display_settings(touch_enabled: bool, speed_fx_enabled: bool, muted: bool) -> void:
	_touch_controls_enabled = touch_enabled
	_speed_fx_enabled = speed_fx_enabled
	_is_muted = muted
	if _touch_controls != null:
		_touch_controls.visible = touch_enabled
	if _btn_mute != null:
		_btn_mute.text = "AUDIO: OFF" if muted else "AUDIO: ON"


func get_touch_steer() -> float:
	if not _touch_controls_enabled:
		return 0.0
	var s: float = 0.0
	if _left_held:
		s -= 1.0
	if _right_held:
		s += 1.0
	return s


func get_touch_throttle() -> float:
	return 1.0 if (_touch_controls_enabled and _gas_held) else 0.0


func get_touch_brake() -> float:
	return 1.0 if (_touch_controls_enabled and _brake_held) else 0.0


func get_touch_drift() -> bool:
	return _touch_controls_enabled and _drift_held


func fade_in(ctrl: Control) -> void:
	_fade_in(ctrl)


func show_driving_hud() -> void:
	_reset_touch_states()
	if _start_overlay != null:
		_start_overlay.visible = false
	if _pause_overlay != null:
		_pause_overlay.visible = false
	if _game_over_overlay != null:
		_game_over_overlay.visible = false
	if _gameplay_root != null:
		_gameplay_root.visible = true
	if _touch_controls != null:
		_touch_controls.visible = _touch_controls_enabled
	_refresh_mission_widgets()


func show_pause_menu(show_menu: bool) -> void:
	if _pause_overlay != null:
		_pause_overlay.visible = show_menu
	if show_menu:
		_reset_touch_states()


func show_game_over(summary: Dictionary) -> void:
	_reset_touch_states()
	if _gameplay_root != null:
		_gameplay_root.visible = false
	if _game_over_overlay != null:
		_game_over_overlay.visible = true
	if _go_distance_val != null:
		_go_distance_val.text = "%d m" % int(summary.get("distance", 0.0))
	if _go_best_dist_val != null:
		_go_best_dist_val.text = "%d m" % int(summary.get("best_distance", 0.0))
	if _go_score_val != null:
		_go_score_val.text = str(int(summary.get("score", 0)))
	if _go_best_score_val != null:
		_go_best_score_val.text = str(int(summary.get("best_score", 0)))
	if _go_nearmiss_val != null:
		_go_nearmiss_val.text = str(int(summary.get("near_misses", 0)))
	if _go_coins_val != null:
		_go_coins_val.text = "+%d COINS" % int(summary.get("run_coins", 0))
	if _go_total_coins_val != null:
		_go_total_coins_val.text = "TOTAL: %d" % int(summary.get("total_coins", 0))
	if _new_record_badge != null:
		_new_record_badge.visible = bool(summary.get("is_new_best_score", false)) or bool(summary.get("is_new_best_distance", false))


func open_tutorial_overlay(launch_on_finish: bool) -> void:
	if _tutorial_overlay != null:
		_tutorial_overlay.open_tutorial(launch_on_finish)


func play_countdown_step(text_val: String, accent: Color, world_name: String, world_slogan: String) -> void:
	if _countdown_overlay != null:
		_countdown_overlay.visible = true
	if _countdown_world != null:
		_countdown_world.text = world_name.to_upper()
	if _countdown_slogan != null:
		_countdown_slogan.text = world_slogan
	if _countdown_number != null:
		_countdown_number.text = text_val
		_countdown_number.add_theme_color_override("font_color", accent)
		_countdown_number.scale = Vector2(1.35, 1.35)
		if _countdown_tween != null and _countdown_tween.is_valid():
			_countdown_tween.kill()
		_countdown_tween = create_tween()
		_countdown_tween.tween_property(_countdown_number, "scale", Vector2.ONE, 0.35).set_ease(Tween.EASE_OUT)
	if text_val == "GO!":
		get_tree().create_timer(0.45, true).timeout.connect(func() -> void:
			if _countdown_overlay != null:
				_countdown_overlay.visible = false
		)


func show_event_banner(text_val: String, bg_color: Color = Color(0.98, 0.56, 0.08, 0.92)) -> void:
	if _near_miss_label != null:
		_near_miss_label.text = text_val
	if _near_miss_banner != null:
		var sb := _near_miss_banner.get_theme_stylebox("panel") as StyleBoxFlat
		if sb != null:
			sb.bg_color = bg_color
		_near_miss_banner.visible = true
		_near_miss_banner.modulate.a = 1.0
		if _near_miss_tween != null and _near_miss_tween.is_valid():
			_near_miss_tween.kill()
		_near_miss_tween = create_tween()
		_near_miss_tween.tween_interval(1.1)
		_near_miss_tween.tween_property(_near_miss_banner, "modulate:a", 0.0, 0.28)
		_near_miss_tween.tween_callback(func() -> void: _near_miss_banner.visible = false)


func show_near_miss_popup(bonus: int, combo: int) -> void:
	var txt: String = "+%d NEAR MISS!" % bonus if combo <= 1 else "+%d NEAR MISS x%d!" % [bonus, combo]
	show_event_banner(txt, Color(0.98, 0.56, 0.08, 0.92))


func show_coin_popup(amount: int) -> void:
	if _coin_popup == null:
		return
	_coin_popup.text = "+%d COIN" % amount if amount == 1 else "+%d COINS" % amount
	_coin_popup.visible = true
	_coin_popup.modulate.a = 1.0
	if _coin_pop_tween != null and _coin_pop_tween.is_valid():
		_coin_pop_tween.kill()
	_coin_pop_tween = create_tween()
	_coin_pop_tween.tween_interval(0.55)
	_coin_pop_tween.tween_property(_coin_popup, "modulate:a", 0.0, 0.25)
	_coin_pop_tween.tween_callback(func() -> void: _coin_popup.visible = false)


func show_mission_completed_banner(title_txt: String, reward: int) -> void:
	if _mission_banner_label != null:
		_mission_banner_label.text = "%s (+%d COINS)" % [title_txt, reward]
	if _mission_banner != null:
		_mission_banner.visible = true
		_mission_banner.modulate.a = 1.0
		if _mission_banner_tween != null and _mission_banner_tween.is_valid():
			_mission_banner_tween.kill()
		_mission_banner_tween = create_tween()
		_mission_banner_tween.tween_interval(2.0)
		_mission_banner_tween.tween_property(_mission_banner, "modulate:a", 0.0, 0.35)
		_mission_banner_tween.tween_callback(func() -> void: _mission_banner.visible = false)


func show_achievement_banner(title_txt: String, sub_txt: String, accent: Color = Color(1.0, 0.85, 0.25)) -> void:
	if _ach_title != null:
		_ach_title.text = title_txt
		_ach_title.add_theme_color_override("font_color", accent)
	if _ach_sub != null:
		_ach_sub.text = sub_txt
	if _ach_banner != null:
		_ach_banner.visible = true
		_ach_banner.modulate.a = 1.0
		if _ach_tween != null and _ach_tween.is_valid():
			_ach_tween.kill()
		_ach_tween = create_tween()
		_ach_tween.tween_interval(2.2)
		_ach_tween.tween_property(_ach_banner, "modulate:a", 0.0, 0.35)
		_ach_tween.tween_callback(func() -> void: _ach_banner.visible = false)

func show_start_screen(best_score: int, best_distance: float) -> void:
	_return_to_gameover_after_garage = false
	if _start_overlay != null:
		_start_overlay.visible = true
	if _pause_overlay != null:
		_pause_overlay.visible = false
	if _game_over_overlay != null:
		_game_over_overlay.visible = false
	if _garage_overlay != null:
		_garage_overlay.visible = false
	if _missions_overlay != null:
		_missions_overlay.visible = false
	if _env_selector != null:
		_env_selector.visible = false
	if _settings_overlay != null:
		_settings_overlay.visible = false
	if _tutorial_overlay != null:
		_tutorial_overlay.visible = false
	if _gameplay_root != null:
		_gameplay_root.visible = false
	if _speed_lines != null:
		_speed_lines.set_speed_state(0.0, false)
	if _top_speed_value != null:
		_top_speed_value.text = "-- KM/H"
	if _distance_value_label != null:
		_distance_value_label.text = "%d m" % int(best_distance)
	if _nitro_value_label != null:
		_nitro_value_label.text = "NITRO: --"
	if _start_title_label != null:
		_start_title_label.text = "CHAOS DRIVE 3D"
	if _start_slogan_label != null:
		_start_slogan_label.text = "RULE THE ROAD."
	if _start_world_label != null:
		_start_world_label.text = "NO LIMITS. ONLY VELOCITY."
	if _start_best_label != null:
		_start_best_label.text = "BEST SCORE: %d   |   BEST DISTANCE: %d m" % [best_score, int(best_distance)]
	if _start_stats_label != null and _save_manager != null:
		_start_stats_label.text = "COINS: %d   |   BEST DISTANCE: %d m" % [_save_manager.total_coins, int(_save_manager.best_distance)]
	_refresh_daily_panel()
	_update_statistics()