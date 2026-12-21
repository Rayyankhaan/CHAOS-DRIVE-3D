class_name TrafficManager
extends Node3D

## Pooled traffic spawner and lane-spacing controller.
## Ensures varied speeds, safe gaps, anti-walling (always leaves >=1 lane open),
## and immediate shutdown when a run ends.

const LANE_X: Array[float] = [-3.4, 0.0, 3.4]

var VEHICLE_KINDS: Array[int] = [
	ProceduralVehicleMeshes.VehicleKind.COMPACT,
	ProceduralVehicleMeshes.VehicleKind.SEDAN,
	ProceduralVehicleMeshes.VehicleKind.SUV,
	ProceduralVehicleMeshes.VehicleKind.VAN,
	ProceduralVehicleMeshes.VehicleKind.TRUCK,
]

@export var traffic_scene: PackedScene
@export var pool_size: int = 20
@export var spawn_distance_min: float = 175.0
@export var spawn_distance_max: float = 215.0
@export var recycle_behind_distance: float = 24.0
@export var min_lane_gap: float = 24.0
@export var anti_wall_window: float = 23.0

var _pool: Array[TrafficVehicle] = []
var _active: Array[TrafficVehicle] = []
var _player: PlayerCar = null
var _road_manager: RoadManager = null
var _obstacle_manager: Node = null
var _difficulty_director: DifficultyDirector = null
var _is_spawning: bool = false
var _spawn_timer: float = 0.5
var _density_multiplier: float = 1.0
var _env_id: String = "metro_rush"


func initialize(player: PlayerCar, obstacle_mgr: Node = null, diff_dir: DifficultyDirector = null) -> void:
	_player = player
	_obstacle_manager = obstacle_mgr
	_difficulty_director = diff_dir
	if _pool.is_empty():
		_build_pool()
	clear_all_traffic()


func set_environment(env_id: String) -> void:
	_env_id = env_id


func set_road_manager(road_mgr: RoadManager) -> void:
	_road_manager = road_mgr
	for v in _pool:
		v.set_road_manager(road_mgr)


func set_density_multiplier(mult: float) -> void:
	_density_multiplier = clampf(mult, 0.5, 2.0)


func spawn_event_vehicle(lane: int, z_pos: float, kind: int) -> bool:
	if _active.size() >= _pool.size() - 1:
		return false
	var spec: Dictionary = TrafficVehicle.SPECS[kind]
	var half_len: float = float(spec["half_len"])
	if _is_lane_clear(lane, z_pos, half_len) and _preserves_open_lane(lane, z_pos, half_len):
		var spd: float = _difficulty_director.get_traffic_speed_bonus() if _difficulty_director != null else 0.0
		_spawn_vehicle(kind, lane, z_pos, spd)
		return true
	return false


func _build_pool() -> void:
	var scene: PackedScene = traffic_scene
	if scene == null:
		scene = load("res://scenes/traffic/traffic_vehicle.tscn") as PackedScene
	for i in range(pool_size):
		var v: TrafficVehicle = scene.instantiate() as TrafficVehicle
		add_child(v)
		v.set_road_manager(_road_manager)
		v.set_active(false)
		_pool.append(v)


func start_spawning() -> void:
	_is_spawning = true
	_spawn_timer = 0.35
	# Seed 3 well-spaced starter vehicles far ahead so highway feels alive right away
	_seed_initial_traffic()


func stop_spawning() -> void:
	_is_spawning = false
	# Gently slow active traffic to a stop or let them clear without spawning any new vehicles
	for v in _active:
		v.target_speed = 0.0


func clear_all_traffic() -> void:
	_is_spawning = false
	for v in _active:
		v.set_active(false)
	_active.clear()


func _seed_initial_traffic() -> void:
	if _player == null:
		return
	var pz: float = _player.global_position.z
	var starter_offsets: Array[float] = [85.0, 130.0, 175.0]
	var used_lanes: Array[int] = [0, 1, 2]
	used_lanes.shuffle()
	for i in range(starter_offsets.size()):
		var lane: int = used_lanes[i]
		var z_pos: float = pz - starter_offsets[i]
		var kind: int = VEHICLE_KINDS[randi() % 3] # lighter starter cars first
		_spawn_vehicle(kind, lane, z_pos, 0.0)


func _physics_process(delta: float) -> void:
	if _player == null:
		return

	_recycle_passed_vehicles()
	_enforce_lane_spacing()

	if not _is_spawning:
		return

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_try_spawn_wave()
		var speed_factor: float = _player.get_speed_normalized()
		var interval_range: Vector2 = _difficulty_director.get_traffic_interval_range() if _difficulty_director != null else Vector2(0.85, 1.35)
		_spawn_timer = (randf_range(interval_range.x, interval_range.y) * lerpf(1.12, 0.82, speed_factor)) / _density_multiplier


func _recycle_passed_vehicles() -> void:
	var limit_z: float = _player.global_position.z + recycle_behind_distance
	for i in range(_active.size() - 1, -1, -1):
		var v: TrafficVehicle = _active[i]
		if v.global_position.z > limit_z:
			v.set_active(false)
			_active.remove_at(i)


func _enforce_lane_spacing() -> void:
	# Prevent faster cars from rear-ending slower trucks in the same lane
	for lane in range(LANE_X.size()):
		var lane_cars: Array[TrafficVehicle] = []
		for v in _active:
			if v.lane_index == lane:
				lane_cars.append(v)
		if lane_cars.size() < 2:
			continue

		# Sort front-to-back (most negative Z first)
		lane_cars.sort_custom(func(a: TrafficVehicle, b: TrafficVehicle) -> bool:
			return a.global_position.z < b.global_position.z
		)

		for idx in range(1, lane_cars.size()):
			var ahead: TrafficVehicle = lane_cars[idx - 1]
			var behind: TrafficVehicle = lane_cars[idx]
			var gap: float = (behind.global_position.z - behind.half_length) - (ahead.global_position.z + ahead.half_length)
			var safe_gap: float = 11.0
			if gap < safe_gap:
				behind.target_speed = minf(behind.base_speed, ahead.current_speed * 0.92)
			else:
				behind.target_speed = behind.base_speed


func _try_spawn_wave() -> void:
	if _active.size() >= _pool.size() - 1:
		return

	var lanes: Array[int] = [0, 1, 2]
	lanes.shuffle()

	var spawn_z: float = _player.global_position.z - randf_range(spawn_distance_min, spawn_distance_max)
	# Double-check never spawning near player
	if spawn_z > _player.global_position.z - 120.0:
		spawn_z = _player.global_position.z - 150.0

	var dist_factor: float = _difficulty_director.difficulty_ratio if _difficulty_director != null else clampf(_player.total_distance / 3000.0, 0.0, 1.0)
	var speed_bonus: float = _difficulty_director.get_traffic_speed_bonus() if _difficulty_director != null else lerpf(0.0, 3.5, dist_factor)

	for lane in lanes:
		var kind: int = _pick_weighted_vehicle_kind(dist_factor)
		var spec: Dictionary = TrafficVehicle.SPECS[kind]
		var half_len: float = float(spec["half_len"])

		if _is_lane_clear(lane, spawn_z, half_len) and _preserves_open_lane(lane, spawn_z, half_len):
			_spawn_vehicle(kind, lane, spawn_z, speed_bonus)
			return


func _pick_weighted_vehicle_kind(dist_factor: float) -> int:
	var r: float = randf()
	if _env_id == "desert_fury":
		if r < 0.16:
			return ProceduralVehicleMeshes.VehicleKind.COMPACT
		elif r < 0.34:
			return ProceduralVehicleMeshes.VehicleKind.SEDAN
		elif r < 0.62:
			return ProceduralVehicleMeshes.VehicleKind.SUV
		elif r < 0.80:
			return ProceduralVehicleMeshes.VehicleKind.VAN
		else:
			return ProceduralVehicleMeshes.VehicleKind.TRUCK
	elif _env_id == "coastal_chaos":
		if r < 0.30:
			return ProceduralVehicleMeshes.VehicleKind.COMPACT
		elif r < 0.56:
			return ProceduralVehicleMeshes.VehicleKind.SEDAN
		elif r < 0.78:
			return ProceduralVehicleMeshes.VehicleKind.SUV
		elif r < 0.92:
			return ProceduralVehicleMeshes.VehicleKind.VAN
		else:
			return ProceduralVehicleMeshes.VehicleKind.TRUCK
	# Default / Metro / Neon / Frozen mix
	if r < 0.24:
		return ProceduralVehicleMeshes.VehicleKind.COMPACT
	elif r < 0.48:
		return ProceduralVehicleMeshes.VehicleKind.SEDAN
	elif r < 0.68:
		return ProceduralVehicleMeshes.VehicleKind.SUV
	elif r < lerpf(0.86, 0.82, dist_factor):
		return ProceduralVehicleMeshes.VehicleKind.VAN
	else:
		return ProceduralVehicleMeshes.VehicleKind.TRUCK


func _is_lane_clear(lane: int, z_pos: float, half_len: float) -> bool:
	for v in _active:
		if v.lane_index != lane:
			continue
		var required_dist: float = min_lane_gap + half_len + v.half_length
		if absf(v.global_position.z - z_pos) < required_dist:
			return false
	if _obstacle_manager != null and _obstacle_manager.has_method("is_area_clear"):
		var check_x: float = LANE_X[lane] + (_road_manager.get_road_center_x(z_pos) if _road_manager != null else 0.0)
		if not _obstacle_manager.is_area_clear(check_x, z_pos, min_lane_gap + half_len):
			return false
	return true


func _preserves_open_lane(target_lane: int, z_pos: float, half_len: float) -> bool:
	# Ensure at least 1 of the 3 lanes remains navigable within anti_wall_window
	var occupied_other_lanes: int = 0
	for other_lane in range(LANE_X.size()):
		if other_lane == target_lane:
			continue
		var blocked: bool = false
		for v in _active:
			if v.lane_index != other_lane:
				continue
			if absf(v.global_position.z - z_pos) < (anti_wall_window + half_len + v.half_length):
				blocked = true
				break
		if not blocked and _obstacle_manager != null and _obstacle_manager.has_method("has_lane_blocker_near"):
			blocked = _obstacle_manager.has_lane_blocker_near(other_lane, z_pos, anti_wall_window + half_len)
		if blocked:
			occupied_other_lanes += 1
	return occupied_other_lanes < 2


func is_area_clear(x: float, z_pos: float, margin: float) -> bool:
	for v in _active:
		if absf(v.global_position.x - x) < 2.2 and absf(v.global_position.z - z_pos) < (margin + v.half_length):
			return false
	return true


func has_lane_blocker_near(lane: int, z_pos: float, window: float) -> bool:
	for v in _active:
		if v.lane_index == lane and absf(v.global_position.z - z_pos) < (window + v.half_length):
			return true
	return false


func _spawn_vehicle(kind: int, lane: int, z_pos: float, speed_bonus: float) -> void:
	for v in _pool:
		if not v.is_active:
			var spawn_x: float = LANE_X[lane] + (_road_manager.get_road_center_x(z_pos) if _road_manager != null else 0.0)
			v.configure_and_spawn(kind, lane, Vector3(spawn_x, 0.0, z_pos), speed_bonus)
			_active.append(v)
			return


func apply_origin_rebase(z_offset: float) -> void:
	for v in _active:
		v.global_position.z += z_offset
