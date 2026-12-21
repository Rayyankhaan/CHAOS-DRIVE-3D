class_name MainGame

extends Node3D

## Top-level game coordinator connecting player vehicle, chase camera,
## 5 environments, weather, dynamic road events, difficulty director,
## traffic, obstacles, coins, nitro, missions, daily challenges, garage, audio, and UI.

const ORIGIN_REBASE_THRESHOLD: float = -4000.0
const ORIGIN_REBASE_OFFSET: float = 4000.0

var _run_active: bool = false
var _is_counting_down: bool = false
var _run_generation: int = 0
var _run_coin_streak: int = 0

@onready var _world_env: WorldEnvironment = $WorldEnvironment
@onready var _sun_light: DirectionalLight3D = $DirectionalLight3D
@onready var _save_manager: SaveManager = $SaveManager
@onready var _mission_manager: MissionManager = $MissionManager
@onready var _daily_manager: DailyChallengeManager = $DailyChallengeManager
@onready var _difficulty_director: DifficultyDirector = $DifficultyDirector
@onready var _weather_controller: WeatherController = $WeatherController
@onready var _road_manager: RoadManager = $RoadManager
@onready var _traffic_manager: TrafficManager = $TrafficManager
@onready var _obstacle_manager: ObstacleManager = $ObstacleManager
@onready var _coin_manager: CoinManager = $CoinManager
@onready var _event_director: EventDirector = $EventDirector
@onready var _player: PlayerCar = $PlayerCar
@onready var _camera: ChaseCamera = $ChaseCamera
@onready var _score_manager: ScoreManager = $ScoreManager
@onready var _audio_manager: AudioManager = $AudioManager
@onready var _hud: GameHUD = $HUD
@onready var _city_generator: CityGenerator = $CityGenerator


func _ready() -> void:
	_ensure_input_actions()
	_connect_signals()

	_score_manager.initialize(_save_manager)
	_mission_manager.initialize(_save_manager)
	_daily_manager.initialize(_save_manager)
	_apply_selected_player_vehicle()

	_road_manager.initialize(_player)
	_player.set_road_manager(_road_manager)
	_traffic_manager.set_road_manager(_road_manager)
	_obstacle_manager.set_road_manager(_road_manager)
	_coin_manager.set_road_manager(_road_manager)
	_city_generator.set_road_manager(_road_manager)
	_traffic_manager.initialize(_player, _obstacle_manager, _difficulty_director)
	_obstacle_manager.initialize(_player, _traffic_manager, _coin_manager, _difficulty_director)
	_coin_manager.initialize(_player, _traffic_manager, _obstacle_manager)
	_event_director.initialize(_player, _traffic_manager, _obstacle_manager, _coin_manager, _difficulty_director)
	_weather_controller.initialize(_player, _world_env, _sun_light, _road_manager, _audio_manager)
	_camera.set_target(_player)

	_apply_environment(_save_manager.selected_environment)
	_apply_saved_settings()
	_camera.enter_menu_showcase()
	_camera.snap_to_target()
	_audio_manager.set_audio_context(AudioManager.AudioContext.MENU)

	_hud.initialize_progression(_save_manager, _mission_manager, _daily_manager)
	_hud.show_start_screen(_score_manager.best_score, _score_manager.best_distance)
	_hud.update_score(0, _score_manager.best_score, 0.0)

	_city_generator.mode = CityGenerator.GenerationMode.ACTIVE
	_city_generator.set_seed(42)

	# Dark Velocity Main Menu navigation connections
	_hud.garage_requested.connect(_on_garage_requested)
	_hud.career_requested.connect(_on_career_requested)
	_hud.settings_requested.connect(_on_settings_requested)


func _connect_signals() -> void:
	_player.crashed.connect(_on_player_crashed)
	_player.near_miss_detected.connect(_on_player_near_miss)
	_player.guardrail_scraped.connect(_on_guardrail_scraped)
	_player.speed_changed.connect(_on_speed_changed)
	_player.nitro_changed.connect(_hud.update_nitro)
	_player.nitro_activated.connect(_on_nitro_activated)
	_player.ramp_jumped.connect(_on_ramp_jumped)
	_player.landed_from_jump.connect(_on_landed_from_jump)
	_player.soft_obstacle_hit.connect(_on_soft_obstacle_hit)
	_player.shield_absorbed.connect(_on_shield_absorbed)
	_player.ice_patch_entered.connect(_on_ice_patch_entered)
	_player.high_speed_milestone.connect(_on_high_speed_milestone)
	_player.drift_awarded.connect(func(pts: int) -> void:
		_score_manager.add_bonus(pts)
		_hud.show_event_banner("DRIFT BONUS!  +%d" % pts, Color(1.0, 0.62, 0.14, 0.92))
	)

	_coin_manager.coin_picked_up.connect(_on_coin_picked_up)

	_score_manager.score_updated.connect(_hud.update_score)
	_score_manager.near_miss_awarded.connect(_on_near_miss_awarded)
	_score_manager.airtime_awarded.connect(_on_airtime_awarded)

	_mission_manager.mission_completed.connect(_on_mission_completed)
	_daily_manager.daily_challenge_completed.connect(_on_daily_completed)
	_event_director.event_warning.connect(_on_event_warning)
	_save_manager.garage_changed.connect(_on_garage_changed)
	_save_manager.collection_milestone_claimed.connect(_on_milestone_claimed)
	_save_manager.settings_changed.connect(_apply_saved_settings)

	_hud.start_requested.connect(_on_start_requested)
	_hud.pause_toggled.connect(toggle_pause)
	_hud.resume_requested.connect(func() -> void: set_paused(false))
	_hud.restart_requested.connect(restart_run)
	_hud.main_menu_requested.connect(return_to_main_menu)
	_hud.nitro_requested.connect(_player.request_nitro_activate)
	_hud.horn_state_changed.connect(func(p: bool) -> void:
		if p:
			_audio_manager.start_horn()
		else:
			_audio_manager.stop_horn()
	)
	_hud.vehicle_equipped.connect(_on_vehicle_equipped)
	_hud.vehicle_unlocked.connect(_on_vehicle_unlocked)
	_hud.environment_selected.connect(_on_environment_selected)
	_hud.world_unlocked.connect(_on_world_unlocked)
	_hud.tutorial_finished.connect(_on_tutorial_finished)
	_hud.mute_toggled.connect(_on_hud_mute_toggled)
	_hud.context_audio_requested.connect(_audio_manager.set_audio_context)
	_hud.ui_button_clicked.connect(_audio_manager.play_ui_click)


func _apply_saved_settings() -> void:
	_audio_manager.apply_settings(
		_save_manager.music_volume,
		_save_manager.sfx_volume,
		_save_manager.is_muted
	)
	_weather_controller.set_graphics_quality(_save_manager.graphics_quality)
	_camera.set_effects_settings(_save_manager.camera_shake_enabled, _save_manager.speed_effects_enabled)
	_player.set_control_settings(_save_manager.steering_sensitivity, _save_manager.steering_assist)
	_player.set_speed_fx_enabled(_save_manager.speed_effects_enabled)
	_hud.apply_display_settings(
		_save_manager.touch_controls_enabled,
		_save_manager.speed_effects_enabled,
		_save_manager.is_muted
	)


func _on_hud_mute_toggled(muted: bool) -> void:
	_save_manager.is_muted = muted
	_save_manager.notify_settings_updated(true)


func _on_start_requested() -> void:
	if not _save_manager.tutorial_completed:
		_hud.open_tutorial_overlay(true)
	else:
		start_run()


func _on_garage_requested() -> void:
	if not _run_active:
		_apply_selected_player_vehicle()
		_hud._start_overlay.visible = false
		_hud._garage_overlay.open_garage()
		_audio_manager.set_audio_context(AudioManager.AudioContext.GARAGE)


func _on_career_requested() -> void:
	_hud._start_overlay.visible = false
	_hud._env_selector.open_selector()
	_hud.fade_in(_hud._env_selector)


func _on_settings_requested() -> void:
	_hud._start_overlay.visible = false
	_hud._settings_overlay.open_settings()
	_hud.fade_in(_hud._settings_overlay)


func _on_tutorial_finished(launch_game: bool) -> void:
	if launch_game:
		start_run()


func _apply_selected_player_vehicle() -> void:
	var vid: String = _save_manager.selected_vehicle
	_player.apply_vehicle_spec(
		vid,
		_save_manager.get_vehicle_paint(vid),
		_save_manager.get_vehicle_rim(vid),
		_save_manager.get_vehicle_body_parts(vid),
		_save_manager.get_vehicle_upgrades(vid)
	)


func _apply_environment(env_id: String) -> void:
	var spec: Dictionary = EnvironmentCatalog.get_spec(env_id)
	_road_manager.set_environment(env_id)
	_traffic_manager.set_environment(env_id)
	_obstacle_manager.set_environment(env_id)
	_event_director.set_environment(env_id)
	_weather_controller.apply_environment(env_id)
	_audio_manager.set_environment_ambient(str(spec["ambient_audio"]))
	_player.set_environment_dust(env_id == "desert_fury")


func start_run() -> void:
	_run_generation += 1
	var gen: int = _run_generation
	set_paused(false)
	_run_active = false
	_is_counting_down = true
	_run_coin_streak = 0

	var env_id: String = _save_manager.selected_environment
	var env_spec: Dictionary = EnvironmentCatalog.get_spec(env_id)

	_apply_selected_player_vehicle()
	_player.reset_car(Vector3.ZERO)
	_apply_environment(env_id)
	_difficulty_director.reset(float(env_spec["traffic_speed_mult"]))
	_traffic_manager.clear_all_traffic()
	_obstacle_manager.clear_all_obstacles()
	_coin_manager.clear_all_coins()
	_event_director.clear_all_events()
	_camera.start_chase_transition()
	_audio_manager.set_audio_context(AudioManager.AudioContext.GAMEPLAY)
	_audio_manager.start_engine()
	_audio_manager.update_engine(0.08, 0.2, false, false)

	_score_manager.start_run()
	_mission_manager.start_run()
	_daily_manager.start_run()
	_hud.show_driving_hud()
	_hud.update_armor_badge(_player.get_remaining_armor())

	var world_name: String = str(env_spec["name"])
	var world_slogan: String = BrandTextCatalog.get_world_slogan(env_id)
	var accent: Color = env_spec["accent_color"]

	for count_txt in ["3", "2", "1"]:
		if gen != _run_generation:
			return
		_hud.play_countdown_step(count_txt, accent, world_name, world_slogan)
		_audio_manager.play_countdown_beep()
		await get_tree().create_timer(0.46, true).timeout

	if gen != _run_generation:
		return

	_is_counting_down = false
	_run_active = true
	_hud.play_countdown_step("GO!", BrandTextCatalog.COLOR_CYAN_ACCENT, world_name, world_slogan)
	_audio_manager.play_countdown_go()
	_hud.show_driving_hud()
	_player.start_driving()
	_traffic_manager.start_spawning()
	_obstacle_manager.start_spawning()
	_coin_manager.start_spawning()
	_event_director.start_events()

	_city_generator.set_seed(42)


func restart_run() -> void:
	start_run()


func return_to_main_menu() -> void:
	_run_generation += 1
	_is_counting_down = false
	set_paused(false)
	_run_active = false
	_traffic_manager.clear_all_traffic()
	_obstacle_manager.clear_all_obstacles()
	_coin_manager.clear_all_coins()
	_event_director.clear_all_events()
	_audio_manager.stop_engine()
	_audio_manager.set_audio_context(AudioManager.AudioContext.MENU)

	_apply_selected_player_vehicle()
	_player.reset_car(Vector3.ZERO)
	_apply_environment(_save_manager.selected_environment)
	_camera.enter_menu_showcase()
	_camera.snap_to_target()
	_hud.show_start_screen(_save_manager.best_score, _save_manager.best_distance)


func toggle_pause() -> void:
	if not _run_active or _is_counting_down:
		return
	set_paused(not get_tree().paused)


func set_paused(paused: bool) -> void:
	get_tree().paused = paused
	if _run_active:
		_hud.show_pause_menu(paused)
	if paused:
		_audio_manager.update_engine(0.0, 0.0, false, false)


func _physics_process(delta: float) -> void:
	if not _run_active or get_tree().paused:
		return

	_player.set_touch_inputs(
		_hud.get_touch_steer(),
		_hud.get_touch_throttle(),
		_hud.get_touch_brake()
	)
	_player.set_touch_drift(_hud.get_touch_drift())
	_difficulty_director.update_difficulty(delta, _player.total_distance)
	_score_manager.update_run(delta, _player.total_distance, _player.get_speed_normalized())
	_mission_manager.update_run(delta, _player.total_distance)
	_daily_manager.update_run(_player.total_distance, _score_manager.current_score, _score_manager.run_coins, 0)
	_audio_manager.update_engine(
		_player.get_speed_normalized(),
		_player.throttle_input,
		_player.is_driving,
		_player.is_nitro_active
	)

	# Update city generator world distance using cumulative driving distance. total_distance tracks cumulative distance and is more reliable than position-based tracking. It already includes origin rebasing resilience since it's cumulative.
	_city_generator.set_world_distance(_player.total_distance)

	if _player.global_position.z < ORIGIN_REBASE_THRESHOLD:
		_player.apply_origin_rebase(ORIGIN_REBASE_OFFSET)
		_camera.apply_origin_rebase(ORIGIN_REBASE_OFFSET)
		_road_manager.apply_origin_rebase(ORIGIN_REBASE_OFFSET)
		_traffic_manager.apply_origin_rebase(ORIGIN_REBASE_OFFSET)
		_obstacle_manager.apply_origin_rebase(ORIGIN_REBASE_OFFSET)
		_coin_manager.apply_origin_rebase(ORIGIN_REBASE_OFFSET)
		_event_director.apply_origin_rebase(ORIGIN_REBASE_OFFSET)


func _on_player_crashed(_impact_pos: Vector3, _impact_speed: float) -> void:
	if not _run_active:
		return
	_run_active = false
	var gen: int = _run_generation

	_traffic_manager.stop_spawning()
	_obstacle_manager.stop_spawning()
	_coin_manager.stop_spawning()
	_event_director.stop_events()
	_audio_manager.play_crash()
	_camera.trigger_impact_shake(0.38)
	_mission_manager.finalize_run()
	var summary: Dictionary = _score_manager.finalize_run()

	if bool(summary.get("is_new_best_score", false)) or bool(summary.get("is_new_best_distance", false)):
		_audio_manager.play_achievement()
		_hud.show_achievement_banner(
			"NEW RECORD!",
			"PERSONAL BEST: %d SCORE  •  %d m" % [int(summary.get("score", 0)), int(summary.get("distance", 0.0))],
			BrandTextCatalog.COLOR_LEGENDARY_GOLD
		)

	await get_tree().create_timer(0.65).timeout
	if gen == _run_generation and not _run_active:
		_hud.show_game_over(summary)


func _on_player_near_miss(_vehicle: Node3D, _world_pos: Vector3) -> void:
	if _run_active:
		_score_manager.register_near_miss()
		_mission_manager.record_near_miss()


func _on_near_miss_awarded(bonus: int, combo: int) -> void:
	_hud.show_near_miss_popup(bonus, combo)
	_audio_manager.play_near_miss(combo)


func _on_coin_picked_up(amount: int, _world_pos: Vector3) -> void:
	if not _run_active:
		return
	_run_coin_streak += amount
	_score_manager.register_coin(amount)
	_mission_manager.record_coin_collected(amount)
	_audio_manager.play_coin()
	_hud.show_coin_popup(amount)
	if _run_coin_streak % 8 == 0:
		_hud.show_event_banner(BrandTextCatalog.pick_message("coins"), Color(0.95, 0.72, 0.12, 0.92))


func _on_nitro_activated() -> void:
	if not _run_active:
		return
	_audio_manager.play_nitro()
	_mission_manager.record_nitro_activated()
	_hud.show_event_banner(BrandTextCatalog.pick_message("nitro"), Color(0.08, 0.65, 0.96, 0.92))


func _on_high_speed_milestone(speed_kmh: float) -> void:
	if not _run_active:
		return
	_hud.show_event_banner("%s (%d KM/H)" % [BrandTextCatalog.pick_message("speed"), int(roundf(speed_kmh))], Color(0.14, 0.56, 0.98, 0.92))


func _on_ramp_jumped() -> void:
	if not _run_active:
		return
	_audio_manager.play_ramp_jump()
	_mission_manager.record_ramp_jump()


func _on_landed_from_jump(airtime_sec: float) -> void:
	if not _run_active:
		return
	_camera.trigger_impact_shake(0.16)
	_audio_manager.play_obstacle_hit()
	_score_manager.register_airtime(airtime_sec)


func _on_airtime_awarded(bonus: int, _air_sec: float) -> void:
	_hud.show_event_banner("+%d  STUNT AIRTIME!" % bonus, Color(0.14, 0.56, 0.96, 0.92))


func _on_soft_obstacle_hit(_world_pos: Vector3) -> void:
	_camera.trigger_impact_shake(0.18)
	_audio_manager.play_obstacle_hit()


func _on_shield_absorbed(_world_pos: Vector3, remaining: int) -> void:
	_camera.trigger_impact_shake(0.28)
	_audio_manager.play_obstacle_hit()
	_hud.update_armor_badge(remaining)
	_hud.show_event_banner("ARMOR SHIELD ABSORBED!", Color(0.18, 0.62, 0.92, 0.94))


func _on_ice_patch_entered() -> void:
	_audio_manager.play_scrape()
	_hud.show_event_banner("❄ ICE PATCH! STEADY STEERING", Color(0.24, 0.72, 0.96, 0.92))


func _on_event_warning(title: String, accent_col: Color) -> void:
	_audio_manager.play_event_warning()
	_hud.show_event_banner(title, accent_col)


func _on_mission_completed(mission_info: Dictionary) -> void:
	_audio_manager.play_mission_complete()
	_hud.show_mission_completed_banner("MISSION COMPLETE! %s" % str(mission_info["title"]), int(mission_info["reward"]))
	if _mission_manager.has_completed_slots():
		_hud.show_achievement_banner("MISSION MASTER!", "%s (+%d COINS)" % [str(mission_info["title"]), int(mission_info["reward"])], BrandTextCatalog.COLOR_CYAN_ACCENT)


func _on_daily_completed(info: Dictionary) -> void:
	_audio_manager.play_achievement()
	_hud.show_mission_completed_banner("DAILY CHALLENGE COMPLETE! %s" % str(info["title"]), int(info["reward"]))
	_hud.show_achievement_banner("DAILY CHALLENGE COMPLETE!", "+%d COINS AWARDED!" % int(info["reward"]), BrandTextCatalog.COLOR_LEGENDARY_GOLD)


func _on_vehicle_equipped(_vehicle_id: String) -> void:
	if not _run_active:
		_apply_selected_player_vehicle()
		_player.reset_car(Vector3.ZERO)


func _on_vehicle_unlocked(vehicle_name: String, rarity: int) -> void:
	_audio_manager.play_achievement()
	var rinfo: Dictionary = VehicleCatalog.get_rarity_info(rarity)
	_hud.show_achievement_banner(
		BrandTextCatalog.get_vehicle_acquire_title(rarity),
		"%s JOINED YOUR GARAGE!" % vehicle_name.to_upper(),
		rinfo["color"]
	)


func _on_world_unlocked(env_name: String, accent: Color) -> void:
	_audio_manager.play_achievement()
	_hud.show_achievement_banner(
		"NEW WORLD UNLOCKED!",
		"%s — CONQUER THE ROAD!" % env_name.to_upper(),
		accent
	)


func _on_garage_changed() -> void:
	if not _run_active:
		_apply_selected_player_vehicle()


func _on_milestone_claimed(m: Dictionary) -> void:
	_audio_manager.play_achievement()
	_hud.show_achievement_banner(
		"COLLECTION MILESTONE!",
		"%d CARS COLLECTED: +%d COINS & %s" % [int(m["count"]), int(m["coin_reward"]), str(m["bonus_label"])],
		BrandTextCatalog.COLOR_EPIC_PURPLE
	)


func _on_environment_selected(env_id: String) -> void:
	if not _run_active:
		_apply_environment(env_id)


func _on_guardrail_scraped(_side: float) -> void:
	_camera.trigger_impact_shake(0.14)
	_audio_manager.play_scrape()


func _on_speed_changed(_speed_mps: float, speed_kmh: float) -> void:
	_hud.update_speed(speed_kmh, _player.get_speed_normalized(), _player.is_nitro_active)


func _ensure_input_actions() -> void:
	var bindings: Dictionary = {
		"steer_left": [KEY_A, KEY_LEFT],
		"steer_right": [KEY_D, KEY_RIGHT],
		"accelerate": [KEY_W, KEY_UP],
		"brake": [KEY_S, KEY_DOWN],
		"pause": [KEY_ESCAPE],
		"nitro": [KEY_SHIFT],
	}
	for action_name in bindings:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name, 0.2)
		var keys: Array = bindings[action_name]
		for k in keys:
			var already: bool = false
			for ev in InputMap.action_get_events(action_name):
				if ev is InputEventKey and (ev as InputEventKey).physical_keycode == k:
					already = true
					break
			if not already:
				var kev := InputEventKey.new()
				kev.physical_keycode = k
				InputMap.action_add_event(action_name, kev)