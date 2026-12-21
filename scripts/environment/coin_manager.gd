class_name CoinManager
extends Node3D

## Pooled coin spawner supporting single coins, lane trails, weave arcs,
## stunt-ramp airtime arcs, lightweight burst particles, and safe overlap checks.

signal coin_picked_up(amount: int, world_position: Vector3)

const LANE_X: Array[float] = [-3.4, 0.0, 3.4]

@export var coin_scene: PackedScene
@export var pool_size: int = 40
@export var spawn_distance_min: float = 150.0
@export var spawn_distance_max: float = 190.0
@export var recycle_behind_distance: float = 18.0

var _pool: Array[CoinPickup] = []
var _active: Array[CoinPickup] = []
var _burst_pool: Array[CPUParticles3D] = []
var _burst_cursor: int = 0
var _player: Node3D = null
var _road_manager: RoadManager = null
var _traffic_manager: Node = null
var _obstacle_manager: Node = null
var _is_spawning: bool = false
var _spawn_timer: float = 0.9


func initialize(player: Node3D, traffic_mgr: Node, obstacle_mgr: Node) -> void:
	_player = player
	_traffic_manager = traffic_mgr
	_obstacle_manager = obstacle_mgr
	if _pool.is_empty():
		_build_pool()
		_build_burst_pool()
	clear_all_coins()


func _build_pool() -> void:
	var scene: PackedScene = coin_scene
	if scene == null:
		scene = load("res://scenes/environment/coin.tscn") as PackedScene
	for i in range(pool_size):
		var c: CoinPickup = scene.instantiate() as CoinPickup
		add_child(c)
		c.collected.connect(_on_coin_collected)
		c.set_active(false)
		_pool.append(c)


func _build_burst_pool() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.08
	sphere.height = 0.16
	sphere.radial_segments = 6
	sphere.rings = 4

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.88, 0.25)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.85, 0.20)
	mat.emission_energy_multiplier = 2.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for i in range(5):
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 1.0
		p.amount = 10
		p.lifetime = 0.36
		p.mesh = sphere
		p.material_override = mat
		p.direction = Vector3(0.0, 1.0, 0.0)
		p.spread = 180.0
		p.initial_velocity_min = 3.2
		p.initial_velocity_max = 6.0
		p.gravity = Vector3(0.0, -9.8, 0.0)
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.2
		add_child(p)
		_burst_pool.append(p)


func start_spawning() -> void:
	_is_spawning = true
	_spawn_timer = 0.65


func set_road_manager(road_mgr: RoadManager) -> void:
	_road_manager = road_mgr


func stop_spawning() -> void:
	_is_spawning = false


func clear_all_coins() -> void:
	_is_spawning = false
	for c in _active:
		c.set_active(false)
	_active.clear()


func spawn_ramp_arc(lane: int, ramp_z: float) -> void:
	# Spawn 3 elevated coins along the stunt jump trajectory after a ramp
	var lx: float = LANE_X[clampi(lane, 0, LANE_X.size() - 1)] + (_road_manager.get_road_center_x(ramp_z) if _road_manager != null else 0.0)
	var offsets: Array[Vector2] = [
		Vector2(ramp_z - 9.0, 1.8),
		Vector2(ramp_z - 16.0, 2.7),
		Vector2(ramp_z - 23.0, 1.9),
	]
	for idx in range(offsets.size()):
		var pt: Vector2 = offsets[idx]
		_spawn_single(Vector3(lx, pt.y, pt.x), float(idx) * 0.5)


func spawn_lane_line(lane: int, start_z: float, count: int, spacing: float = 6.5) -> void:
	var lx: float = LANE_X[clampi(lane, 0, LANE_X.size() - 1)] + (_road_manager.get_road_center_x(start_z) if _road_manager != null else 0.0)
	for k in range(count):
		var z_pos: float = start_z - float(k) * spacing
		if _is_point_safe(lx, z_pos, 4.5):
			_spawn_single(Vector3(lx, 0.95, z_pos), float(k) * 0.4)


func _process(delta: float) -> void:
	if _player == null:
		return

	_recycle_passed_coins()

	if not _is_spawning:
		return

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_try_spawn_pattern()
		_spawn_timer = randf_range(0.95, 1.65)


func _recycle_passed_coins() -> void:
	var limit_z: float = _player.global_position.z + recycle_behind_distance
	for i in range(_active.size() - 1, -1, -1):
		var c: CoinPickup = _active[i]
		if not c.is_active or c.global_position.z > limit_z:
			c.set_active(false)
			_active.remove_at(i)


func _try_spawn_pattern() -> void:
	var lanes: Array[int] = [0, 1, 2]
	lanes.shuffle()

	var base_z: float = _player.global_position.z - randf_range(spawn_distance_min, spawn_distance_max)
	var pattern: int = randi() % 3 # 0: single, 1: straight trail, 2: weave trail

	if pattern == 0:
		for lane in lanes:
			var x: float = LANE_X[lane]
			if _is_point_safe(x, base_z, 8.0):
				_spawn_single(Vector3(x, 0.95, base_z), randf_range(0.0, TAU))
				return
	elif pattern == 1:
		var count: int = randi_range(3, 5)
		for lane in lanes:
			var x: float = LANE_X[lane]
			var all_safe: bool = true
			for k in range(count):
				if not _is_point_safe(x, base_z - float(k) * 6.5, 6.0):
					all_safe = false
					break
			if all_safe:
				for k in range(count):
					_spawn_single(Vector3(x, 0.95, base_z - float(k) * 6.5), float(k) * 0.4)
				return
	else:
		# 4-coin diagonal weave between two adjacent lanes
		var start_lane: int = 0 if randf() < 0.5 else 2
		var end_lane: int = 1
		var x0: float = LANE_X[start_lane]
		var x1: float = LANE_X[end_lane]
		var safe: bool = true
		for k in range(4):
			var t: float = float(k) / 3.0
			var x: float = lerpf(x0, x1, t)
			var z: float = base_z - float(k) * 6.5
			if not _is_point_safe(x, z, 6.0):
				safe = false
				break
		if safe:
			for k in range(4):
				var t: float = float(k) / 3.0
				var x: float = lerpf(x0, x1, t)
				var z: float = base_z - float(k) * 6.5
				_spawn_single(Vector3(x, 0.95, z), float(k) * 0.4)


func _is_point_safe(x: float, z: float, margin: float) -> bool:
	if absf(x) > 4.0:
		return false
	for c in _active:
		if absf(c.global_position.x - x) < 1.6 and absf(c.global_position.z - z) < 4.5:
			return false
	if _traffic_manager != null and _traffic_manager.has_method("is_area_clear"):
		if not _traffic_manager.is_area_clear(x, z, margin):
			return false
	if _obstacle_manager != null and _obstacle_manager.has_method("is_area_clear"):
		if not _obstacle_manager.is_area_clear(x, z, margin):
			return false
	return true


func _spawn_single(pos: Vector3, phase_offset: float) -> void:
	for c in _pool:
		if not c.is_active:
			c.spawn_at(pos, phase_offset)
			_active.append(c)
			return


func _on_coin_collected(coin: CoinPickup, world_pos: Vector3) -> void:
	_active.erase(coin)
	_play_burst_at(world_pos)
	coin_picked_up.emit(1, world_pos)


func _play_burst_at(world_pos: Vector3) -> void:
	if _burst_pool.is_empty():
		return
	var p: CPUParticles3D = _burst_pool[_burst_cursor]
	_burst_cursor = (_burst_cursor + 1) % _burst_pool.size()
	p.global_position = world_pos
	p.restart()
	p.emitting = true


func apply_origin_rebase(z_offset: float) -> void:
	for c in _active:
		c.global_position.z += z_offset
