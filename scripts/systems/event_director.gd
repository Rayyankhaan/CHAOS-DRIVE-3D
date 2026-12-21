class_name EventDirector
extends Node3D

## Orchestrates dynamic road events (traffic jams, construction zones, moving barriers,
## surge density, stunt sequences, narrow road sections, temp hazards, coin bonanzas)
## using pooled objects, warning banners, and strict open-lane guarantees.

signal event_warning(title: String, accent_color: Color)

const LANE_X: Array[float] = [-3.4, 0.0, 3.4]

@export var moving_barrier_scene: PackedScene
@export var barrier_pool_size: int = 6

var _player: PlayerCar = null
var _traffic_manager: TrafficManager = null
var _obstacle_manager: ObstacleManager = null
var _coin_manager: CoinManager = null
var _difficulty_director: DifficultyDirector = null

var _barrier_pool: Array[MovingBarrier] = []
var _active_barriers: Array[MovingBarrier] = []

var _is_running: bool = false
var _event_cooldown: float = 11.0
var _surge_timer: float = 0.0
var _env_id: String = "metro_rush"


func initialize(
		player: PlayerCar,
		traffic_mgr: TrafficManager,
		obstacle_mgr: ObstacleManager,
		coin_mgr: CoinManager,
		diff_dir: DifficultyDirector
) -> void:
	_player = player
	_traffic_manager = traffic_mgr
	_obstacle_manager = obstacle_mgr
	_coin_manager = coin_mgr
	_difficulty_director = diff_dir
	if _barrier_pool.is_empty():
		_build_barrier_pool()
	clear_all_events()


func _build_barrier_pool() -> void:
	var scene: PackedScene = moving_barrier_scene
	if scene == null:
		scene = load("res://scenes/environment/moving_barrier.tscn") as PackedScene
	for i in range(barrier_pool_size):
		var b: MovingBarrier = scene.instantiate() as MovingBarrier
		add_child(b)
		b.set_active(false)
		_barrier_pool.append(b)


func set_environment(env_id: String) -> void:
	_env_id = env_id


func start_events() -> void:
	_is_running = true
	_event_cooldown = 9.5
	_surge_timer = 0.0
	if _traffic_manager != null:
		_traffic_manager.set_density_multiplier(1.0)


func stop_events() -> void:
	_is_running = false
	_surge_timer = 0.0
	if _traffic_manager != null:
		_traffic_manager.set_density_multiplier(1.0)


func clear_all_events() -> void:
	stop_events()
	for b in _active_barriers:
		b.set_active(false)
	_active_barriers.clear()


func _process(delta: float) -> void:
	if _player == null:
		return

	_recycle_passed_barriers()

	if not _is_running:
		return

	if _surge_timer > 0.0:
		_surge_timer -= delta
		if _surge_timer <= 0.0 and _traffic_manager != null:
			_traffic_manager.set_density_multiplier(1.0)

	_event_cooldown -= delta
	if _event_cooldown <= 0.0:
		_trigger_next_event()
		var rng_range: Vector2 = _difficulty_director.get_event_interval_range() if _difficulty_director != null else Vector2(10.0, 16.0)
		_event_cooldown = randf_range(rng_range.x, rng_range.y)


func _recycle_passed_barriers() -> void:
	var limit_z: float = _player.global_position.z + 22.0
	for i in range(_active_barriers.size() - 1, -1, -1):
		var b: MovingBarrier = _active_barriers[i]
		if b.global_position.z > limit_z:
			b.set_active(false)
			_active_barriers.remove_at(i)


func _trigger_next_event() -> void:
	# Choose from 8 event archetypes (biased slightly by environment flavor)
	var roll: int = randi() % 8
	if _env_id == "neon_district" and randf() < 0.30:
		roll = 2 # Moving laser gates fit Neon District!
	elif _env_id == "frozen_pass" and randf() < 0.25:
		roll = 5 # Narrow mountain pass!

	match roll:
		0:
			_event_traffic_jam()
		1:
			_event_construction_zone()
		2:
			_event_moving_barrier()
		3:
			_event_traffic_surge()
		4:
			_event_stunt_sequence()
		5:
			_event_narrow_road()
		6:
			_event_temp_hazards()
		7:
			_event_coin_bonanza()


func _event_traffic_jam() -> void:
	# 2 staggered slow lanes ahead, 1 guaranteed open escape lane
	if _traffic_manager == null:
		return
	var open_lane: int = randi() % 3
	var base_z: float = _player.global_position.z - 195.0
	var spawned_any: bool = false
	for lane in range(3):
		if lane == open_lane:
			continue
		var z_off: float = base_z - (0.0 if lane < open_lane else 18.0)
		if _traffic_manager.spawn_event_vehicle(lane, z_off, ProceduralVehicleMeshes.VehicleKind.TRUCK if randf() < 0.5 else ProceduralVehicleMeshes.VehicleKind.SUV):
			spawned_any = true
	if spawned_any:
		event_warning.emit("⚠ HEAVY TRAFFIC JAM AHEAD!", Color(0.98, 0.45, 0.16, 0.94))


func _event_construction_zone() -> void:
	if _obstacle_manager == null:
		return
	var blocked_lane: int = randi() % 3
	var open_lane: int = (blocked_lane + 1) % 3
	var base_z: float = _player.global_position.z - 190.0
	var seq: Array[int] = [
		ObstacleItem.ObstacleKind.CONES,
		ObstacleItem.ObstacleKind.BARRICADE,
		ObstacleItem.ObstacleKind.CONES,
	]
	var placed: int = 0
	for i in range(seq.size()):
		if _obstacle_manager.spawn_event_obstacle(seq[i], blocked_lane, base_z - float(i) * 20.0):
			placed += 1
	if placed > 0:
		if _coin_manager != null:
			_coin_manager.spawn_lane_line(open_lane, base_z, 4, 8.0)
		event_warning.emit("⚠ CONSTRUCTION ZONE AHEAD!", Color(0.98, 0.62, 0.12, 0.94))


func _event_moving_barrier() -> void:
	var z_pos: float = _player.global_position.z - 195.0
	var sweep_left: bool = randf() < 0.5
	for b in _barrier_pool:
		if not b.is_active:
			b.spawn_gate(sweep_left, z_pos, randf_range(1.8, 2.5))
			_active_barriers.append(b)
			event_warning.emit("⚠ MOVING BARRIER AHEAD!", Color(0.92, 0.20, 0.56, 0.94))
			return


func _event_traffic_surge() -> void:
	if _traffic_manager == null:
		return
	_surge_timer = 9.0
	_traffic_manager.set_density_multiplier(1.45)
	event_warning.emit("⚡ RUSH HOUR TRAFFIC SURGE!", Color(0.98, 0.36, 0.22, 0.94))


func _event_stunt_sequence() -> void:
	if _obstacle_manager == null:
		return
	var lane_a: int = randi() % 3
	var lane_b: int = (lane_a + (1 if randf() < 0.5 else 2)) % 3
	var z_a: float = _player.global_position.z - 185.0
	var z_b: float = z_a - 54.0
	var ok_a: bool = _obstacle_manager.spawn_event_obstacle(ObstacleItem.ObstacleKind.RAMP, lane_a, z_a)
	var ok_b: bool = _obstacle_manager.spawn_event_obstacle(ObstacleItem.ObstacleKind.RAMP, lane_b, z_b)
	if ok_a and _coin_manager != null:
		_coin_manager.spawn_ramp_arc(lane_a, z_a)
	if ok_b and _coin_manager != null:
		_coin_manager.spawn_ramp_arc(lane_b, z_b)
	if ok_a or ok_b:
		event_warning.emit("🚀 STUNT RAMP SEQUENCE!", Color(0.16, 0.72, 0.98, 0.94))


func _event_narrow_road() -> void:
	# Outer lanes blocked with barriers, center lane strictly clear!
	if _obstacle_manager == null:
		return
	var base_z: float = _player.global_position.z - 195.0
	var ok_l: bool = _obstacle_manager.spawn_event_obstacle(ObstacleItem.ObstacleKind.BARRICADE, 0, base_z)
	var ok_r: bool = _obstacle_manager.spawn_event_obstacle(ObstacleItem.ObstacleKind.BARRICADE, 2, base_z)
	if ok_l or ok_r:
		if _coin_manager != null:
			_coin_manager.spawn_lane_line(1, base_z + 6.0, 4, 7.0)
		event_warning.emit("⚠ NARROW ROAD — CENTER CLEAR!", Color(0.96, 0.56, 0.14, 0.94))


func _event_temp_hazards() -> void:
	if _obstacle_manager == null:
		return
	var base_z: float = _player.global_position.z - 188.0
	var lane_1: int = randi() % 3
	var lane_2: int = (lane_1 + 1) % 3
	var ok1: bool = _obstacle_manager.spawn_event_obstacle(ObstacleItem.ObstacleKind.BROKEN_CAR, lane_1, base_z)
	var ok2: bool = _obstacle_manager.spawn_event_obstacle(ObstacleItem.ObstacleKind.CONES, lane_2, base_z - 28.0)
	if ok1 or ok2:
		event_warning.emit("⚠ ROAD HAZARD AHEAD!", Color(0.95, 0.34, 0.24, 0.94))


func _event_coin_bonanza() -> void:
	if _coin_manager == null:
		return
	var base_z: float = _player.global_position.z - 175.0
	var lane: int = randi() % 3
	_coin_manager.spawn_lane_line(lane, base_z, 8, 5.5)
	event_warning.emit("★ COIN BONANZA! ★", Color(0.95, 0.76, 0.12, 0.94))


func apply_origin_rebase(z_offset: float) -> void:
	for b in _active_barriers:
		b.global_position.z += z_offset
