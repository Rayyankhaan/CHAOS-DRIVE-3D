class_name ScoreManager
extends Node

## Tracks run distance, survival score, near-miss combos, airtime bonuses,
## and run coins while delegating persistent saving to SaveManager.

signal score_updated(score: int, best_score: int, distance_m: float)
signal near_miss_awarded(bonus: int, combo: int)
signal airtime_awarded(bonus: int, air_sec: float)
signal records_loaded(best_score: int, best_distance: float)

const POINTS_PER_METER: float = 2.0
const NEAR_MISS_BASE_BONUS: int = 100
const COMBO_WINDOW_SEC: float = 3.2
const MAX_COMBO: int = 5
const AIRTIME_POINTS_PER_SEC: float = 180.0

var current_score: int = 0
var distance_meters: float = 0.0
var near_miss_count: int = 0
var near_miss_combo: int = 0
var run_coins: int = 0
var best_score: int = 0
var best_distance: float = 0.0

var _save_manager: SaveManager = null
var _is_running: bool = false
var _survival_accum: float = 0.0
var _bonus_points: int = 0
var _combo_timer: float = 0.0


func initialize(save_mgr: SaveManager) -> void:
	_save_manager = save_mgr
	load_records()


func load_records() -> void:
	if _save_manager != null:
		best_score = _save_manager.best_score
		best_distance = _save_manager.best_distance
	else:
		var cfg := ConfigFile.new()
		if cfg.load(SaveManager.SAVE_PATH) == OK:
			best_score = int(cfg.get_value("records", "best_score", 0))
			best_distance = float(cfg.get_value("records", "best_distance", 0.0))
	records_loaded.emit(best_score, best_distance)


func start_run() -> void:
	current_score = 0
	distance_meters = 0.0
	near_miss_count = 0
	near_miss_combo = 0
	run_coins = 0
	_survival_accum = 0.0
	_bonus_points = 0
	_combo_timer = 0.0
	_is_running = true
	if _save_manager != null:
		best_score = _save_manager.best_score
		best_distance = _save_manager.best_distance
	score_updated.emit(current_score, best_score, distance_meters)


func update_run(delta: float, total_dist: float, speed_norm: float) -> void:
	if not _is_running:
		return

	distance_meters = total_dist
	_survival_accum += delta * lerpf(8.0, 22.0, speed_norm)

	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			near_miss_combo = 0

	var dist_points: int = int(distance_meters * POINTS_PER_METER)
	current_score = dist_points + int(_survival_accum) + _bonus_points
	if current_score > best_score:
		best_score = current_score
	if distance_meters > best_distance:
		best_distance = distance_meters

	score_updated.emit(current_score, best_score, distance_meters)


func register_near_miss() -> void:
	if not _is_running:
		return
	near_miss_count += 1
	near_miss_combo = mini(near_miss_combo + 1, MAX_COMBO) if _combo_timer > 0.0 else 1
	_combo_timer = COMBO_WINDOW_SEC

	var bonus: int = NEAR_MISS_BASE_BONUS * near_miss_combo
	_bonus_points += bonus
	current_score += bonus
	if current_score > best_score:
		best_score = current_score

	near_miss_awarded.emit(bonus, near_miss_combo)
	score_updated.emit(current_score, best_score, distance_meters)


func register_airtime(air_sec: float) -> void:
	if not _is_running or air_sec < 0.25:
		return
	var bonus: int = int(roundf(air_sec * AIRTIME_POINTS_PER_SEC))
	_bonus_points += bonus
	current_score += bonus
	if current_score > best_score:
		best_score = current_score

	airtime_awarded.emit(bonus, air_sec)
	score_updated.emit(current_score, best_score, distance_meters)


func register_coin(amount: int = 1) -> void:
	if not _is_running or amount <= 0:
		return
	run_coins += amount
	if _save_manager != null:
		_save_manager.add_coins(amount, true, false)


func finalize_run() -> Dictionary:
	_is_running = false
	var prev_best_score: int = _save_manager.best_score if _save_manager != null else 0
	var prev_best_dist: float = _save_manager.best_distance if _save_manager != null else 0.0

	var is_new_best_score: bool = current_score > prev_best_score
	var is_new_best_dist: bool = distance_meters > prev_best_dist

	best_score = maxi(best_score, prev_best_score)
	best_distance = maxf(best_distance, prev_best_dist)

	if _save_manager != null:
		_save_manager.best_score = best_score
		_save_manager.best_distance = best_distance
		_save_manager.update_environment_records(_save_manager.selected_environment, current_score, distance_meters)
		_save_manager.total_runs += 1
		_save_manager.total_near_misses += near_miss_count
		_save_manager.save_all()

	return {
		"score": current_score,
		"distance": distance_meters,
		"best_score": best_score,
		"best_distance": best_distance,
		"near_misses": near_miss_count,
		"run_coins": run_coins,
		"total_coins": _save_manager.total_coins if _save_manager != null else run_coins,
		"is_new_best_score": is_new_best_score,
		"is_new_best_distance": is_new_best_dist,
	}
