class_name DailyChallengeManager
extends Node

## Deterministic date-seeded daily challenge system with local midnight
## countdown, live run tracking, and duplicate-safe coin rewards.

signal daily_updated
signal daily_challenge_completed(info: Dictionary)

var today_date_str: String = ""
var challenge_title: String = ""
var challenge_type: String = "distance"
var target_value: float = 1500.0
var reward_coins: int = 300
var current_progress: float = 0.0
var is_completed_today: bool = false

var _save_manager: SaveManager = null
var _completed_notified_this_run: bool = false


func initialize(save_mgr: SaveManager) -> void:
	_save_manager = save_mgr
	refresh_for_today()


func refresh_for_today() -> void:
	var dt: Dictionary = Time.get_date_dict_from_system()
	var y: int = int(dt["year"])
	var m: int = int(dt["month"])
	var d: int = int(dt["day"])
	var new_date: String = "%04d-%02d-%02d" % [y, m, d]

	if new_date != today_date_str:
		today_date_str = new_date
		_generate_challenge_for_date(y, m, d)

	if _save_manager != null:
		is_completed_today = (_save_manager.daily_completed_date == today_date_str and _save_manager.daily_reward_claimed)
	else:
		is_completed_today = false

	if is_completed_today:
		current_progress = target_value
	daily_updated.emit()


func _generate_challenge_for_date(y: int, m: int, d: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = y * 10000 + m * 100 + d

	var kind_idx: int = rng.randi_range(0, 3)
	match kind_idx:
		0:
			var dist_opts: Array[int] = [1200, 1500, 1800, 2000]
			var chosen_d: int = dist_opts[rng.randi_range(0, dist_opts.size() - 1)]
			challenge_type = "distance"
			target_value = float(chosen_d)
			reward_coins = 260 + int((chosen_d - 1200) / 10)
			challenge_title = "Drive %d m in one run" % chosen_d
		1:
			var score_opts: Array[int] = [4000, 5000, 6000, 7500]
			var chosen_s: int = score_opts[rng.randi_range(0, score_opts.size() - 1)]
			challenge_type = "score"
			target_value = float(chosen_s)
			reward_coins = 280 + int((chosen_s - 4000) / 35)
			challenge_title = "Score %d points in one run" % chosen_s
		2:
			var coin_opts: Array[int] = [18, 22, 26, 30]
			var chosen_c: int = coin_opts[rng.randi_range(0, coin_opts.size() - 1)]
			challenge_type = "coins"
			target_value = float(chosen_c)
			reward_coins = 240 + (chosen_c - 18) * 10
			challenge_title = "Collect %d coins in one run" % chosen_c
		_:
			var nm_opts: Array[int] = [6, 8, 10, 12]
			var chosen_nm: int = nm_opts[rng.randi_range(0, nm_opts.size() - 1)]
			challenge_type = "near_misses"
			target_value = float(chosen_nm)
			reward_coins = 260 + (chosen_nm - 6) * 20
			challenge_title = "Perform %d near-misses in one run" % chosen_nm


func start_run() -> void:
	refresh_for_today()
	_completed_notified_this_run = false
	if not is_completed_today:
		current_progress = 0.0
	daily_updated.emit()


func update_run(distance_m: float, score_val: int, run_coins: int, run_near_misses: int) -> void:
	if today_date_str.is_empty():
		refresh_for_today()
	if is_completed_today:
		return

	var val: float = 0.0
	match challenge_type:
		"distance":
			val = distance_m
		"score":
			val = float(score_val)
		"coins":
			val = float(run_coins)
		"near_misses":
			val = float(run_near_misses)

	if val != current_progress:
		current_progress = minf(val, target_value)
		daily_updated.emit()

	if current_progress >= target_value:
		_complete_daily_challenge()


func _complete_daily_challenge() -> void:
	if is_completed_today or _completed_notified_this_run:
		return
	if _save_manager != null and _save_manager.daily_completed_date == today_date_str and _save_manager.daily_reward_claimed:
		is_completed_today = true
		return

	is_completed_today = true
	_completed_notified_this_run = true
	current_progress = target_value

	if _save_manager != null:
		_save_manager.daily_completed_date = today_date_str
		_save_manager.daily_reward_claimed = true
		_save_manager.total_daily_completed += 1
		_save_manager.add_coins(reward_coins, false, true)

	daily_updated.emit()
	daily_challenge_completed.emit({
		"title": challenge_title,
		"reward": reward_coins,
		"date": today_date_str,
	})


func get_time_until_next_challenge() -> String:
	var tm: Dictionary = Time.get_time_dict_from_system()
	var sec_today: int = int(tm["hour"]) * 3600 + int(tm["minute"]) * 60 + int(tm["second"])
	var sec_left: int = maxi(0, 86400 - sec_today)
	var hh: int = sec_left / 3600
	var mm: int = (sec_left % 3600) / 60
	var ss: int = sec_left % 60
	return "%02d:%02d:%02d" % [hh, mm, ss]


func get_display_info() -> Dictionary:
	return {
		"date": today_date_str,
		"title": challenge_title,
		"progress": current_progress,
		"target": target_value,
		"reward": reward_coins,
		"completed": is_completed_today,
		"countdown": get_time_until_next_challenge(),
	}
