class_name ObstacleManager
extends Node3D

## Pooled road obstacle & stunt ramp spawner with lane-aware safety checks
## ensuring at least one clear escape lane and ample reaction distance.

const LANE_X: Array[float] = [-3.4, 0.0, 3.4]

@export var obstacle_scene: PackedScene
@export var pool_size: int = 12
@export var spawn_distance_min: float = 170.0
@export var spawn_distance_max: float = 215.0
@export var recycle_behind_distance: float = 22.0
@export var anti_wall_window: float = 26.0

var _pool: Array[ObstacleItem] = []
var _active: Array[ObstacleItem] = []
var _player: Node3D = null
var _road_manager: RoadManager = null
var _traffic_manager: Node = null
var _coin_manager: Node = null
var _difficulty_director: DifficultyDirector = null
var _is_spawning: bool = false
var _spawn_timer: float = 2.4
var _env_id: String = "metro_rush"


func initialize(player: Node3D, traffic_mgr: Node, coin_mgr: Node, diff_dir: DifficultyDirector = null) -> void:
	_player = player
	_traffic_manager = traffic_mgr
	_coin_manager = coin_mgr
	_difficulty_director = diff_dir
	if _pool.is_empty():
		_build_pool()
	clear_all_obstacles()


func set_environment(env_id: String) -> void:
	_env_id = env_id


func set_road_manager(road_mgr: RoadManager) -> void:
	_road_manager = road_mgr


func spawn_event_obstacle(kind: int, lane: int, z_pos: float) -> bool:
	if _active.size() >= _pool.size() - 1:
		return false
	var x: float = LANE_X[clampi(lane, 0, LANE_X.size() - 1)]
	if not is_area_clear(x, z_pos, 12.0):
		return false
	if _traffic_manager != null and _traffic_manager.has_method("is_area_clear"):
		if not _traffic_manager.is_area_clear(x, z_pos, 18.0):
			return false
	if _preserves_open_lane(lane, z_pos):
		_spawn_obstacle(kind, lane, z_pos)
		return true
	return false


func _build_pool() -> void:
	var scene: PackedScene = obstacle_scene
	if scene == null:
		scene = load("res://scenes/environment/obstacle_item.tscn") as PackedScene
	for i in range(pool_size):
		var o: ObstacleItem = scene.instantiate() as ObstacleItem
		add_child(o)
		o.set_active(false)
		_pool.append(o)


func start_spawning() -> void:
	_is_spawning = true
	_spawn_timer = 2.2


func stop_spawning() -> void:
	_is_spawning = false


func clear_all_obstacles() -> void:
	_is_spawning = false
	for o in _active:
		o.set_active(false)
	_active.clear()


func is_area_clear(x: float, z: float, margin: float) -> bool:
	for o in _active:
		if absf(o.global_position.x - x) < 2.2 and absf(o.global_position.z - z) < (margin + o.half_length):
			return false
	return true


func has_lane_blocker_near(lane: int, z_pos: float, window: float) -> bool:
	for o in _active:
		if o.lane_index == lane and absf(o.global_position.z - z_pos) < (window + o.half_length):
			return true
	return false


func _process(delta: float) -> void:
	if _player == null:
		return

	_recycle_passed_obstacles()

	if not _is_spawning:
		return

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_try_spawn_obstacle()
		var rng_range: Vector2 = _difficulty_director.get_obstacle_interval_range() if _difficulty_director != null else Vector2(2.6, 4.2)
		_spawn_timer = randf_range(rng_range.x, rng_range.y)


func _recycle_passed_obstacles() -> void:
	var limit_z: float = _player.global_position.z + recycle_behind_distance
	for i in range(_active.size() - 1, -1, -1):
		var o: ObstacleItem = _active[i]
		if o.global_position.z > limit_z:
			o.set_active(false)
			_active.remove_at(i)


func _try_spawn_obstacle() -> void:
	if _active.size() >= _pool.size() - 1:
		return

	var lanes: Array[int] = [0, 1, 2]
	lanes.shuffle()
	var spawn_z: float = _player.global_position.z - randf_range(spawn_distance_min, spawn_distance_max)
	var kind: int = _pick_obstacle_kind()

	for lane in lanes:
		var x: float = LANE_X[lane]
		if not is_area_clear(x, spawn_z, 26.0):
			continue
		if _traffic_manager != null and _traffic_manager.has_method("is_area_clear"):
			if not _traffic_manager.is_area_clear(x, spawn_z, 28.0):
				continue
		if _preserves_open_lane(lane, spawn_z):
			_spawn_obstacle(kind, lane, spawn_z)
			if kind == ObstacleItem.ObstacleKind.RAMP and _coin_manager != null and _coin_manager.has_method("spawn_ramp_arc"):
				_coin_manager.spawn_ramp_arc(lane, spawn_z)
			return


func _pick_obstacle_kind() -> int:
	var r: float = randf()
	if r < 0.24:
		return ObstacleItem.ObstacleKind.CONES
	elif r < 0.44:
		return ObstacleItem.ObstacleKind.BARRICADE
	elif r < 0.64:
		return ObstacleItem.ObstacleKind.BROKEN_CAR
	elif r < 0.80:
		return ObstacleItem.ObstacleKind.ROADBLOCK
	else:
		return ObstacleItem.ObstacleKind.RAMP


func _preserves_open_lane(target_lane: int, z_pos: float) -> bool:
	var occupied_other: int = 0
	for other_lane in range(LANE_X.size()):
		if other_lane == target_lane:
			continue
		var blocked: bool = has_lane_blocker_near(other_lane, z_pos, anti_wall_window)
		if not blocked and _traffic_manager != null and _traffic_manager.has_method("has_lane_blocker_near"):
			blocked = _traffic_manager.has_lane_blocker_near(other_lane, z_pos, anti_wall_window)
		if blocked:
			occupied_other += 1
	return occupied_other < 2


func _spawn_obstacle(kind: int, lane: int, z_pos: float) -> void:
	for o in _pool:
		if not o.is_active:
			var spawn_x: float = LANE_X[lane] + (_road_manager.get_road_center_x(z_pos) if _road_manager != null else 0.0)
			o.configure_and_spawn(kind, lane, Vector3(spawn_x, 0.0, z_pos), _env_id)
			_active.append(o)
			return


func apply_origin_rebase(z_offset: float) -> void:
	for o in _active:
		o.global_position.z += z_offset
