class_name DifficultyDirector
extends Node

## Gradually scales traffic, obstacle, coin, and event pacing based on
## run distance and survival time, with a fair upper difficulty cap.

const MAX_DISTANCE_SCALE: float = 4200.0
const MAX_TIME_SCALE: float = 160.0

var difficulty_ratio: float = 0.0
var elapsed_run_time: float = 0.0
var env_speed_mult: float = 1.0


func reset(speed_multiplier: float = 1.0) -> void:
	difficulty_ratio = 0.0
	elapsed_run_time = 0.0
	env_speed_mult = clampf(speed_multiplier, 0.85, 1.25)


func update_difficulty(delta: float, distance_m: float) -> void:
	elapsed_run_time += delta
	var dist_t: float = clampf(distance_m / MAX_DISTANCE_SCALE, 0.0, 1.0)
	var time_t: float = clampf(elapsed_run_time / MAX_TIME_SCALE, 0.0, 1.0)
	difficulty_ratio = clampf(dist_t * 0.65 + time_t * 0.35, 0.0, 1.0)


func get_traffic_speed_bonus() -> float:
	return lerpf(0.0, 6.2, difficulty_ratio) * env_speed_mult


func get_traffic_interval_range() -> Vector2:
	# Returns Vector2(min_interval, max_interval)
	return Vector2(
		lerpf(0.92, 0.48, difficulty_ratio),
		lerpf(1.42, 0.82, difficulty_ratio)
	)


func get_obstacle_interval_range() -> Vector2:
	return Vector2(
		lerpf(3.0, 1.9, difficulty_ratio),
		lerpf(4.6, 3.0, difficulty_ratio)
	)


func get_event_interval_range() -> Vector2:
	return Vector2(
		lerpf(15.0, 8.5, difficulty_ratio),
		lerpf(21.0, 13.0, difficulty_ratio)
	)


func get_coin_pattern_bonus_chance() -> float:
	return lerpf(0.25, 0.65, difficulty_ratio)
