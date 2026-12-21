class_name SaveManager
extends Node

## Central ConfigFile persistence manager preserving Stage 1-3 records
## while storing Stage 4 vehicle customizations, upgrades, and collection milestones.

signal coins_changed(total_coins: int)
signal garage_changed
signal environments_changed
signal collection_milestone_claimed(milestone_info: Dictionary)
signal settings_changed

const SAVE_PATH: String = "user://save_data.cfg"
const DEFAULT_VEHICLE_ID: String = "apex_blue"
const DEFAULT_ENV_ID: String = "metro_rush"

var best_score: int = 0
var best_distance: float = 0.0
var total_coins: int = 0
var unlocked_vehicles: Array[String] = [DEFAULT_VEHICLE_ID]
var selected_vehicle: String = DEFAULT_VEHICLE_ID

var active_missions: Array = []
var mission_rotation_cursor: int = 0

var total_runs: int = 0
var total_coins_collected: int = 0
var total_near_misses: int = 0

# Stage 3 fields
var unlocked_environments: Array[String] = [DEFAULT_ENV_ID]
var selected_environment: String = DEFAULT_ENV_ID
var env_best_distance: Dictionary = {}
var env_best_score: Dictionary = {}
var daily_completed_date: String = ""
var daily_reward_claimed: bool = false
var total_daily_completed: int = 0

# Stage 4 fields
var unlocked_paints: Array[String] = ["default", "gloss_cobalt", "gloss_crimson", "matte_stealth"]
var unlocked_rims: Array[String] = ["default", "sport"]
var unlocked_body_parts: Array[String] = [] # entries formatted "category:option_id"
var vehicle_paints: Dictionary = {}
var vehicle_rims: Dictionary = {}
var vehicle_body_parts: Dictionary = {}
var vehicle_upgrades: Dictionary = {}
var claimed_milestones: Array[String] = []

# Stage 5 settings fields
var music_volume: float = 0.80
var sfx_volume: float = 0.90
var is_muted: bool = false
var graphics_quality: int = 1 # 0=Low, 1=Medium, 2=High
var touch_controls_enabled: bool = true
var steering_sensitivity: float = 1.0
var steering_assist: bool = true
var camera_shake_enabled: bool = true
var speed_effects_enabled: bool = true
var tutorial_completed: bool = false


func _ready() -> void:
	load_all()


func load_all() -> void:
	var cfg := ConfigFile.new()
	var err: Error = cfg.load(SAVE_PATH)

	if err == OK:
		best_score = maxi(0, int(cfg.get_value("records", "best_score", 0)))
		best_distance = maxf(0.0, float(cfg.get_value("records", "best_distance", 0.0)))
		total_coins = maxi(0, int(cfg.get_value("economy", "total_coins", 0)))

		var raw_unlocked: Variant = cfg.get_value("garage", "unlocked_vehicles", [DEFAULT_VEHICLE_ID])
		unlocked_vehicles.clear()
		if raw_unlocked is Array:
			for item in raw_unlocked:
				var vid: String = str(item)
				if not vid.is_empty() and not unlocked_vehicles.has(vid):
					unlocked_vehicles.append(vid)
		if not unlocked_vehicles.has(DEFAULT_VEHICLE_ID):
			unlocked_vehicles.insert(0, DEFAULT_VEHICLE_ID)

		selected_vehicle = str(cfg.get_value("garage", "selected_vehicle", DEFAULT_VEHICLE_ID))
		if not unlocked_vehicles.has(selected_vehicle):
			selected_vehicle = DEFAULT_VEHICLE_ID

		var raw_missions: Variant = cfg.get_value("missions", "active_missions", [])
		active_missions = raw_missions.duplicate(true) if raw_missions is Array else []
		mission_rotation_cursor = maxi(0, int(cfg.get_value("missions", "rotation_cursor", 0)))

		total_runs = maxi(0, int(cfg.get_value("stats", "total_runs", 0)))
		total_coins_collected = maxi(0, int(cfg.get_value("stats", "total_coins_collected", 0)))
		total_near_misses = maxi(0, int(cfg.get_value("stats", "total_near_misses", 0)))

		# Stage 3
		var raw_envs: Variant = cfg.get_value("worlds", "unlocked_environments", [DEFAULT_ENV_ID])
		unlocked_environments.clear()
		if raw_envs is Array:
			for item in raw_envs:
				var eid: String = str(item)
				if not eid.is_empty() and not unlocked_environments.has(eid):
					unlocked_environments.append(eid)
		if not unlocked_environments.has(DEFAULT_ENV_ID):
			unlocked_environments.insert(0, DEFAULT_ENV_ID)

		selected_environment = str(cfg.get_value("worlds", "selected_environment", DEFAULT_ENV_ID))
		if not unlocked_environments.has(selected_environment):
			selected_environment = DEFAULT_ENV_ID

		var raw_env_dist: Variant = cfg.get_value("worlds", "env_best_distance", {})
		env_best_distance = raw_env_dist.duplicate(true) if raw_env_dist is Dictionary else {}
		var raw_env_score: Variant = cfg.get_value("worlds", "env_best_score", {})
		env_best_score = raw_env_score.duplicate(true) if raw_env_score is Dictionary else {}

		if not env_best_distance.has(DEFAULT_ENV_ID) and best_distance > 0.0:
			env_best_distance[DEFAULT_ENV_ID] = best_distance
		if not env_best_score.has(DEFAULT_ENV_ID) and best_score > 0:
			env_best_score[DEFAULT_ENV_ID] = best_score

		daily_completed_date = str(cfg.get_value("daily", "completed_date", ""))
		daily_reward_claimed = bool(cfg.get_value("daily", "reward_claimed", false))
		total_daily_completed = maxi(0, int(cfg.get_value("daily", "total_completed", 0)))

		# Stage 4
		_load_string_array(cfg, "customization", "unlocked_paints", unlocked_paints, ["default", "gloss_cobalt", "gloss_crimson", "matte_stealth"])
		_load_string_array(cfg, "customization", "unlocked_rims", unlocked_rims, ["default", "sport"])
		_load_string_array(cfg, "customization", "unlocked_body_parts", unlocked_body_parts, [])
		_load_string_array(cfg, "collection", "claimed_milestones", claimed_milestones, [])

		var raw_vp: Variant = cfg.get_value("customization", "vehicle_paints", {})
		vehicle_paints = raw_vp.duplicate(true) if raw_vp is Dictionary else {}
		var raw_vr: Variant = cfg.get_value("customization", "vehicle_rims", {})
		vehicle_rims = raw_vr.duplicate(true) if raw_vr is Dictionary else {}
		var raw_vb: Variant = cfg.get_value("customization", "vehicle_body_parts", {})
		vehicle_body_parts = raw_vb.duplicate(true) if raw_vb is Dictionary else {}
		var raw_vu: Variant = cfg.get_value("upgrades", "vehicle_upgrades", {})
		vehicle_upgrades = raw_vu.duplicate(true) if raw_vu is Dictionary else {}

		# Stage 5 settings
		music_volume = clampf(float(cfg.get_value("settings", "music_volume", 0.80)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("settings", "sfx_volume", 0.90)), 0.0, 1.0)
		is_muted = bool(cfg.get_value("settings", "is_muted", false))
		graphics_quality = clampi(int(cfg.get_value("settings", "graphics_quality", 1)), 0, 2)
		touch_controls_enabled = bool(cfg.get_value("settings", "touch_controls_enabled", true))
		steering_sensitivity = clampf(float(cfg.get_value("settings", "steering_sensitivity", 1.0)), 0.6, 1.5)
		steering_assist = bool(cfg.get_value("settings", "steering_assist", true))
		camera_shake_enabled = bool(cfg.get_value("settings", "camera_shake_enabled", true))
		speed_effects_enabled = bool(cfg.get_value("settings", "speed_effects_enabled", true))
		tutorial_completed = bool(cfg.get_value("settings", "tutorial_completed", false))
	else:
		best_score = 0
		best_distance = 0.0
		total_coins = 0
		unlocked_vehicles = [DEFAULT_VEHICLE_ID]
		selected_vehicle = DEFAULT_VEHICLE_ID
		active_missions = []
		mission_rotation_cursor = 0
		total_runs = 0
		total_coins_collected = 0
		total_near_misses = 0
		unlocked_environments = [DEFAULT_ENV_ID]
		selected_environment = DEFAULT_ENV_ID
		env_best_distance = {}
		env_best_score = {}
		daily_completed_date = ""
		daily_reward_claimed = false
		total_daily_completed = 0
		unlocked_paints = ["default", "gloss_cobalt", "gloss_crimson", "matte_stealth"]
		unlocked_rims = ["default", "sport"]
		unlocked_body_parts = []
		vehicle_paints = {}
		vehicle_rims = {}
		vehicle_body_parts = {}
		vehicle_upgrades = {}
		claimed_milestones = []
		reset_settings_values()


func _load_string_array(cfg: ConfigFile, sec: String, key: String, target: Array[String], defaults: Array[String]) -> void:
	target.clear()
	var raw: Variant = cfg.get_value(sec, key, defaults)
	if raw is Array:
		for item in raw:
			var s: String = str(item)
			if not s.is_empty() and not target.has(s):
				target.append(s)
	for d in defaults:
		if not target.has(d):
			target.append(d)


func save_all() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)

	cfg.set_value("records", "best_score", best_score)
	cfg.set_value("records", "best_distance", best_distance)
	cfg.set_value("economy", "total_coins", total_coins)

	cfg.set_value("garage", "unlocked_vehicles", unlocked_vehicles)
	cfg.set_value("garage", "selected_vehicle", selected_vehicle)

	cfg.set_value("missions", "active_missions", active_missions)
	cfg.set_value("missions", "rotation_cursor", mission_rotation_cursor)

	cfg.set_value("stats", "total_runs", total_runs)
	cfg.set_value("stats", "total_coins_collected", total_coins_collected)
	cfg.set_value("stats", "total_near_misses", total_near_misses)

	cfg.set_value("worlds", "unlocked_environments", unlocked_environments)
	cfg.set_value("worlds", "selected_environment", selected_environment)
	cfg.set_value("worlds", "env_best_distance", env_best_distance)
	cfg.set_value("worlds", "env_best_score", env_best_score)

	cfg.set_value("daily", "completed_date", daily_completed_date)
	cfg.set_value("daily", "reward_claimed", daily_reward_claimed)
	cfg.set_value("daily", "total_completed", total_daily_completed)

	cfg.set_value("customization", "unlocked_paints", unlocked_paints)
	cfg.set_value("customization", "unlocked_rims", unlocked_rims)
	cfg.set_value("customization", "unlocked_body_parts", unlocked_body_parts)
	cfg.set_value("customization", "vehicle_paints", vehicle_paints)
	cfg.set_value("customization", "vehicle_rims", vehicle_rims)
	cfg.set_value("customization", "vehicle_body_parts", vehicle_body_parts)
	cfg.set_value("upgrades", "vehicle_upgrades", vehicle_upgrades)
	cfg.set_value("collection", "claimed_milestones", claimed_milestones)

	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "is_muted", is_muted)
	cfg.set_value("settings", "graphics_quality", graphics_quality)
	cfg.set_value("settings", "touch_controls_enabled", touch_controls_enabled)
	cfg.set_value("settings", "steering_sensitivity", steering_sensitivity)
	cfg.set_value("settings", "steering_assist", steering_assist)
	cfg.set_value("settings", "camera_shake_enabled", camera_shake_enabled)
	cfg.set_value("settings", "speed_effects_enabled", speed_effects_enabled)
	cfg.set_value("settings", "tutorial_completed", tutorial_completed)

	cfg.save(SAVE_PATH)


func reset_settings_values() -> void:
	music_volume = 0.80
	sfx_volume = 0.90
	is_muted = false
	graphics_quality = 1
	touch_controls_enabled = true
	steering_sensitivity = 1.0
	steering_assist = true
	camera_shake_enabled = true
	speed_effects_enabled = true


func reset_settings() -> void:
	reset_settings_values()
	save_all()
	settings_changed.emit()


func notify_settings_updated(save_now: bool = true) -> void:
	if save_now:
		save_all()
	settings_changed.emit()


func add_coins(amount: int, count_as_collected: bool = true, save_now: bool = false) -> void:
	if amount <= 0:
		return
	total_coins += amount
	if count_as_collected:
		total_coins_collected += amount
	coins_changed.emit(total_coins)
	if save_now:
		save_all()


func spend_coins(amount: int) -> bool:
	if amount < 0 or total_coins < amount:
		return false
	total_coins -= amount
	coins_changed.emit(total_coins)
	save_all()
	return true


func is_vehicle_unlocked(vehicle_id: String) -> bool:
	return unlocked_vehicles.has(vehicle_id)


func unlock_vehicle(vehicle_id: String, price: int) -> bool:
	if is_vehicle_unlocked(vehicle_id):
		return true
	if not spend_coins(price):
		return false
	unlocked_vehicles.append(vehicle_id)
	selected_vehicle = vehicle_id
	_evaluate_collection_milestones()
	save_all()
	garage_changed.emit()
	return true


func select_vehicle(vehicle_id: String) -> bool:
	if not is_vehicle_unlocked(vehicle_id):
		return false
	selected_vehicle = vehicle_id
	save_all()
	garage_changed.emit()
	return true


func is_paint_unlocked(paint_id: String) -> bool:
	var p: Dictionary = CustomizationCatalog.PAINTS.get(paint_id, {})
	if int(p.get("price", 0)) == 0:
		return true
	return unlocked_paints.has(paint_id)


func get_vehicle_paint(vehicle_id: String) -> String:
	return str(vehicle_paints.get(vehicle_id, "default"))


func unlock_and_equip_paint(vehicle_id: String, paint_id: String) -> bool:
	if not is_vehicle_unlocked(vehicle_id):
		return false
	if not is_paint_unlocked(paint_id):
		var price: int = int(CustomizationCatalog.PAINTS.get(paint_id, {}).get("price", 0))
		if not spend_coins(price):
			return false
		unlocked_paints.append(paint_id)
	vehicle_paints[vehicle_id] = paint_id
	save_all()
	garage_changed.emit()
	return true


func is_rim_unlocked(rim_id: String) -> bool:
	var r: Dictionary = CustomizationCatalog.RIMS.get(rim_id, {})
	if int(r.get("price", 0)) == 0:
		return true
	return unlocked_rims.has(rim_id)


func get_vehicle_rim(vehicle_id: String) -> String:
	return str(vehicle_rims.get(vehicle_id, "default"))


func unlock_and_equip_rim(vehicle_id: String, rim_id: String) -> bool:
	if not is_vehicle_unlocked(vehicle_id):
		return false
	if not is_rim_unlocked(rim_id):
		var price: int = int(CustomizationCatalog.RIMS.get(rim_id, {}).get("price", 0))
		if not spend_coins(price):
			return false
		unlocked_rims.append(rim_id)
	vehicle_rims[vehicle_id] = rim_id
	save_all()
	garage_changed.emit()
	return true


func is_body_part_unlocked(category: String, option_id: String) -> bool:
	var info: Dictionary = CustomizationCatalog.get_body_option_info(category, option_id)
	if int(info.get("price", 0)) == 0:
		return true
	return unlocked_body_parts.has("%s:%s" % [category, option_id])


func get_vehicle_body_parts(vehicle_id: String) -> Dictionary:
	var raw: Variant = vehicle_body_parts.get(vehicle_id, {})
	if raw is Dictionary:
		return (raw as Dictionary).duplicate(true)
	return {}


func unlock_and_equip_body_part(vehicle_id: String, category: String, option_id: String) -> bool:
	if not is_vehicle_unlocked(vehicle_id):
		return false
	if not is_body_part_unlocked(category, option_id):
		var info: Dictionary = CustomizationCatalog.get_body_option_info(category, option_id)
		var price: int = int(info.get("price", 0))
		if not spend_coins(price):
			return false
		unlocked_body_parts.append("%s:%s" % [category, option_id])
	var cur: Dictionary = get_vehicle_body_parts(vehicle_id)
	cur[category] = option_id
	vehicle_body_parts[vehicle_id] = cur
	save_all()
	garage_changed.emit()
	return true


func get_vehicle_upgrades(vehicle_id: String) -> Dictionary:
	var raw: Variant = vehicle_upgrades.get(vehicle_id, {})
	if raw is Dictionary:
		return (raw as Dictionary).duplicate(true)
	return {}


func get_upgrade_level(vehicle_id: String, category: String) -> int:
	var upg: Dictionary = get_vehicle_upgrades(vehicle_id)
	return clampi(int(upg.get(category, 0)), 0, CustomizationCatalog.MAX_UPGRADE_LEVEL)


func upgrade_vehicle_stat(vehicle_id: String, category: String) -> bool:
	if not is_vehicle_unlocked(vehicle_id):
		return false
	var cur_lv: int = get_upgrade_level(vehicle_id, category)
	if cur_lv >= CustomizationCatalog.MAX_UPGRADE_LEVEL:
		return false
	var cost: int = CustomizationCatalog.get_upgrade_cost(cur_lv)
	if not spend_coins(cost):
		return false
	var upg: Dictionary = get_vehicle_upgrades(vehicle_id)
	upg[category] = cur_lv + 1
	vehicle_upgrades[vehicle_id] = upg
	save_all()
	garage_changed.emit()
	return true


func _evaluate_collection_milestones() -> void:
	var count: int = unlocked_vehicles.size()
	for m in CustomizationCatalog.COLLECTION_MILESTONES:
		var mid: String = str(m["id"])
		if claimed_milestones.has(mid):
			continue
		if count >= int(m["count"]):
			claimed_milestones.append(mid)
			var reward: int = int(m["coin_reward"])
			if reward > 0:
				add_coins(reward, false, false)
			var btype: String = str(m["bonus_type"])
			var bid: String = str(m["bonus_id"])
			if btype == "paint" and not unlocked_paints.has(bid):
				unlocked_paints.append(bid)
			elif btype == "rim" and not unlocked_rims.has(bid):
				unlocked_rims.append(bid)
			collection_milestone_claimed.emit(m)


func is_milestone_claimed(milestone_id: String) -> bool:
	return claimed_milestones.has(milestone_id)


func is_environment_unlocked(env_id: String) -> bool:
	return unlocked_environments.has(env_id)


func unlock_environment(env_id: String, price: int) -> bool:
	if is_environment_unlocked(env_id):
		return true
	if not spend_coins(price):
		return false
	unlocked_environments.append(env_id)
	selected_environment = env_id
	save_all()
	environments_changed.emit()
	return true


func select_environment(env_id: String) -> bool:
	if not is_environment_unlocked(env_id):
		return false
	selected_environment = env_id
	save_all()
	environments_changed.emit()
	return true


func update_environment_records(env_id: String, score_val: int, dist_val: float) -> void:
	var prev_s: int = int(env_best_score.get(env_id, 0))
	var prev_d: float = float(env_best_distance.get(env_id, 0.0))
	if score_val > prev_s:
		env_best_score[env_id] = score_val
	if dist_val > prev_d:
		env_best_distance[env_id] = dist_val


func get_environment_best_distance(env_id: String) -> float:
	return float(env_best_distance.get(env_id, 0.0))


func get_environment_best_score(env_id: String) -> int:
	return int(env_best_score.get(env_id, 0))
