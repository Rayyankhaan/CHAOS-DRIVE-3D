class_name RoadManager
extends Node3D

## Manages a fixed pool of modular RoadSegments that recycle seamlessly ahead
## of the player across all 5 selectable environments.

@export var segment_scene: PackedScene
@export var segment_count: int = 8
@export var recycle_behind_distance: float = 72.0
@export_range(0.0, 0.12, 0.005) var curve_intensity: float = 0.02

var _segments: Array[RoadSegment] = []
var _furthest_z: float = 0.0
var _furthest_x: float = 0.0
var _curve_phase: float = 0.0
var _player: Node3D = null
var _current_env_id: String = "metro_rush"


func initialize(player: Node3D) -> void:
	_player = player
	if _segments.is_empty():
		_create_pool()
	set_environment(_current_env_id)


func _create_pool() -> void:
	var scene: PackedScene = segment_scene
	if scene == null:
		scene = load("res://scenes/environment/road_segment.tscn") as PackedScene

	for i in range(segment_count):
		var seg: RoadSegment = scene.instantiate() as RoadSegment
		add_child(seg)
		_segments.append(seg)


func set_environment(env_id: String) -> void:
	_current_env_id = env_id
	for seg in _segments:
		seg.set_environment(env_id)
	reset_road()


func set_wet_road(is_wet: bool) -> void:
	RoadSegment.set_wet_road_surface(_current_env_id, is_wet)


func reset_road() -> void:
	_curve_phase = 0.0
	_furthest_x = 0.0
	for i in range(_segments.size()):
		var seg: RoadSegment = _segments[i]
		var z_center: float = 30.0 - float(i) * RoadSegment.SEGMENT_LENGTH
		var yaw: float = _sample_curve_yaw(z_center)
		seg.position = Vector3(_furthest_x, 0.0, z_center)
		seg.rotation = Vector3(0.0, yaw, 0.0)
		seg.randomize_scenery(i > 1)
		_furthest_z = z_center
		if curve_intensity > 0.0:
			_furthest_x -= sin(yaw) * RoadSegment.SEGMENT_LENGTH


func _sample_curve_yaw(z_pos: float) -> float:
	if curve_intensity <= 0.0:
		return 0.0
	return sin(z_pos * 0.0065) * curve_intensity


func get_road_center_x(z_pos: float) -> float:
	if curve_intensity <= 0.0 or _segments.is_empty():
		return 0.0
	var closest: RoadSegment = _segments[0]
	var best_d: float = absf(closest.position.z - z_pos)
	for seg in _segments:
		var d: float = absf(seg.position.z - z_pos)
		if d < best_d:
			best_d = d
			closest = seg
	return closest.position.x


func get_road_heading(z_pos: float) -> float:
	return _sample_curve_yaw(z_pos)


func _process(_delta: float) -> void:
	if _player == null or _segments.is_empty():
		return

	var player_z: float = _player.global_position.z
	for seg in _segments:
		if seg.position.z > player_z + recycle_behind_distance:
			_furthest_z -= RoadSegment.SEGMENT_LENGTH
			var yaw: float = _sample_curve_yaw(_furthest_z)
			if curve_intensity > 0.0:
				_furthest_x -= sin(yaw) * RoadSegment.SEGMENT_LENGTH
			seg.position = Vector3(_furthest_x, 0.0, _furthest_z)
			seg.rotation = Vector3(0.0, yaw, 0.0)
			seg.randomize_scenery(true)


func apply_origin_rebase(z_offset: float) -> void:
	_furthest_z += z_offset
	for seg in _segments:
		seg.position.z += z_offset
