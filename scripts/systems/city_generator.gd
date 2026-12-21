class_name CityGenerator

extends Node3D

## Procedural city generator for Chaos Drive.
## Scene node (not an autoload). Spawns deterministic building chunks along the
## -Z driving direction, with a clear corridor on either side of the road.
## main_game.gd drives it via set_world_distance(), set_seed() and apply_origin_rebase().

enum GenerationMode { ACTIVE, PASSIVE, OFF }
enum DistrictType { DOWNTOWN, COMMERCIAL, RESIDENTIAL, INDUSTRIAL, HIGHWAY }

const DISTRICT_NAMES: Array[String] = ["downtown", "commercial", "residential", "industrial", "highway"]

## ACTIVE = spawn chunks, PASSIVE = track districts only, OFF = disabled.
@export var mode: GenerationMode = GenerationMode.ACTIVE
## 0 = random seed each run; > 0 = deterministic layout. Use set_seed() at runtime.
@export var world_seed: int = 0
## Length of one chunk along the road (meters).
@export var chunk_distance: float = 200.0
## Chunks kept ahead of the player (one more is kept behind).
@export var active_chunks: int = 2
## 0.0 - 1.0: chance that a building slot is filled.
@export_range(0.0, 1.0) var building_density: float = 0.5
## Maximum buildings attempted per side, per chunk.
@export var buildings_per_chunk: int = 20
## Full road width. Set this to match your RoadManager's road width.
@export var road_width: float = 8.0
## Extra empty space between the road edge and building fronts.
@export var side_margin: float = 12.0
## Gap between neighbouring buildings along the road.
@export var building_spacing: float = 6.0
## Meters per district before the next palette takes over.
@export var district_transition_distance: float = 150.0
## Spawn a simple road under each chunk (off by default: RoadManager owns the road).
@export var spawn_demo_road: bool = false

var district_palettes: Dictionary = {
	"downtown": {
		"height_range": Vector2(40, 120),
		"facade_material": "res://assets/city_materials/downtown_material.tres",
		"fallback_color": Color(0.35, 0.5, 0.65),
		"window_variation": true,
		"balcony_variation": true,
	},
	"commercial": {
		"height_range": Vector2(20, 60),
		"facade_material": "res://assets/city_materials/commercial_material.tres",
		"fallback_color": Color(0.75, 0.6, 0.35),
		"window_variation": true,
		"balcony_variation": false,
	},
	"residential": {
		"height_range": Vector2(15, 45),
		"facade_material": "res://assets/city_materials/residential_material.tres",
		"fallback_color": Color(0.8, 0.72, 0.62),
		"window_variation": true,
		"balcony_variation": true,
	},
	"industrial": {
		"height_range": Vector2(10, 35),
		"facade_material": "res://assets/city_materials/industrial_material.tres",
		"fallback_color": Color(0.5, 0.5, 0.52),
		"window_variation": false,
		"balcony_variation": false,
	},
	"highway": {
		"height_range": Vector2(8, 20),
		"facade_material": "res://assets/city_materials/highway_material.tres",
		"fallback_color": Color(0.6, 0.35, 0.3),
		"window_variation": false,
		"balcony_variation": false,
	},
}

var _base_seed: int = 0
var _chunks: Dictionary = {}  # chunk index (int) -> Node3D
var _world_distance: float = 0.0
var _rebase_shift: float = 0.0  # total Z shift applied by origin rebasing
var _material_cache: Dictionary = {}
var _road_manager: RoadManager = null


func _ready() -> void:
	set_seed(world_seed)
	if mode == GenerationMode.OFF:
		process_mode = Node.PROCESS_MODE_DISABLED


func set_road_manager(road_mgr: RoadManager) -> void:
	_road_manager = road_mgr


func _process(_delta: float) -> void:
	if mode == GenerationMode.OFF:
		return
	if mode == GenerationMode.ACTIVE:
		_manage_chunks()


# --- Public API (called by main_game.gd) ---

func set_seed(new_seed: int) -> void:
	world_seed = new_seed
	_base_seed = new_seed if new_seed != 0 else randi()
	_clear_chunks()
	_rebase_shift = 0.0


func set_world_distance(new_distance: float) -> void:
	_world_distance = new_distance


func get_world_distance() -> float:
	return _world_distance


## Shift everything by +offset on Z so the city follows the world origin rebase.
func apply_origin_rebase(offset: float) -> void:
	_rebase_shift += offset
	for chunk in _chunks.values():
		(chunk as Node3D).position.z += offset


func get_district_at(distance: float) -> int:
	var idx: int = int(maxf(distance, 0.0) / district_transition_distance)
	return idx % DistrictType.size()


func get_current_district() -> int:
	return get_district_at(_world_distance)


func district_to_string(idx: int) -> String:
	return DISTRICT_NAMES[clampi(idx, 0, DISTRICT_NAMES.size() - 1)]


func get_performance_stats() -> Dictionary:
	return {
		"active_chunks": _chunks.size(),
		"mode": mode,
		"seed": _base_seed,
		"world_distance": _world_distance,
	}


# --- Chunk management ---

func _chunk_z(index: int) -> float:
	# The player drives toward -Z, so chunk N starts N * chunk_distance in front of the origin.
	return -float(index) * chunk_distance + _rebase_shift


func _manage_chunks() -> void:
	var current: int = int(floorf(_world_distance / chunk_distance))
	var first: int = maxi(current - 1, 0)
	var last: int = current + active_chunks

	for i in range(first, last + 1):
		if not _chunks.has(i):
			spawn_chunk(i)

	for idx in _chunks.keys():
		if idx < first or idx > last:
			recycle_chunk(idx)


func spawn_chunk(index: int) -> void:
	var chunk := Node3D.new()
	chunk.name = "CityChunk_%d" % index
	add_child(chunk)
	chunk.position = Vector3(0.0, 0.0, _chunk_z(index))
	_chunks[index] = chunk

	# Per-chunk RNG keeps layouts identical for a given seed, regardless of spawn order.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_base_seed, index])
	var district: int = get_district_at(float(index) * chunk_distance)

	if spawn_demo_road:
		_create_demo_road(chunk)
	place_buildings(chunk, district, -1, rng)
	place_buildings(chunk, district, 1, rng)


func recycle_chunk(index: int) -> void:
	var chunk: Node3D = _chunks.get(index)
	if chunk != null:
		chunk.queue_free()
	_chunks.erase(index)


func _clear_chunks() -> void:
	for chunk in _chunks.values():
		(chunk as Node3D).queue_free()
	_chunks.clear()


# --- Building placement ---

## side: -1 = left of the road, +1 = right.
func place_buildings(chunk: Node3D, district: int, side: int, rng: RandomNumberGenerator) -> void:
	var palette: Dictionary = district_palettes[district_to_string(district)]
	var height_range: Vector2 = palette["height_range"]
	var placed: int = 0
	var cursor: float = 0.0  # distance into the chunk, measured toward -Z

	while cursor < chunk_distance and placed < buildings_per_chunk:
		var depth: float = rng.randf_range(15.0, 30.0)
		var width: float = rng.randf_range(8.0, 20.0)
		var height: float = rng.randf_range(height_range.x, height_range.y)
		var fill_roll: float = rng.randf()
		var slot_start: float = cursor
		cursor += depth + building_spacing

		if fill_roll > building_density:
			continue
		if slot_start + depth > chunk_distance:
			break

		var local_z: float = -(slot_start + depth * 0.5)
		var world_z: float = chunk.position.z + local_z
		var road_cx: float = _road_manager.get_road_center_x(world_z) if _road_manager != null else 0.0
		var road_yaw: float = _road_manager.get_road_heading(world_z) if _road_manager != null else 0.0
		var pos := Vector3(
			road_cx + float(side) * (road_width * 0.5 + side_margin + width * 0.5),
			0.0,
			local_z
		)
		_create_building(chunk, pos, Vector3(width, height, depth), district, side, palette, rng, road_yaw)
		placed += 1


func _create_building(chunk: Node3D, pos: Vector3, size: Vector3, district: int, side: int, palette: Dictionary, rng: RandomNumberGenerator, yaw: float = 0.0) -> void:
	var building := Node3D.new()
	building.position = pos
	building.rotation.y = yaw
	chunk.add_child(building)

	var facade_mat: Material = _get_facade_material(palette)
	_add_box(building, size, Vector3(0.0, size.y * 0.5, 0.0), facade_mat)
	_add_district_details(building, district, size, side, palette, rng)


func _add_box(parent: Node3D, box_size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = box_size
	mi.mesh = box
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _add_district_details(building: Node3D, district: int, size: Vector3, side: int, palette: Dictionary, rng: RandomNumberGenerator) -> void:
	var accent: Material = _get_accent_material()
	var toward_road: float = -float(side)
	var face_x: float = toward_road * size.x * 0.5  # x of the road-facing wall

	match district:
		DistrictType.DOWNTOWN:
			# Antenna / sign mount on the roof.
			_add_box(building, Vector3(1.0, 8.0, 1.0), Vector3(0.0, size.y + 4.0, 0.0), accent)
		DistrictType.COMMERCIAL:
			# Ground-floor canopy and a roof-top sign block.
			_add_box(building, Vector3(3.0, 0.4, size.z * 0.6), Vector3(face_x + toward_road * 1.5, 4.0, 0.0), accent)
			_add_box(building, Vector3(3.0, 1.5, 6.0), Vector3(0.0, size.y + 0.75, 0.0), accent)
		DistrictType.RESIDENTIAL:
			if bool(palette["balcony_variation"]) and rng.randf() < 0.6:
				for k in range(3):
					var by: float = size.y * float(k + 1) / 4.0
					_add_box(building, Vector3(2.0, 0.3, size.z * 0.5), Vector3(face_x + toward_road, by, 0.0), accent)
			if rng.randi() % 3 == 0:
				_add_box(building, Vector3(size.x * 0.6, 1.0, size.z * 0.5), Vector3(0.0, size.y + 0.5, 0.0), accent)
		DistrictType.INDUSTRIAL:
			for k in range(2):
				var bz: float = -size.z * 0.25 + float(k) * size.z * 0.5
				_add_box(building, Vector3(1.0, 4.0, 6.0), Vector3(face_x + toward_road * 0.5, 2.0, bz), accent)
			for k in range(3):
				var hx: float = -size.x * 0.25 + float(k) * size.x * 0.25
				_add_box(building, Vector3(2.0, 1.0, 2.0), Vector3(hx, size.y + 0.5, 0.0), accent)
		DistrictType.HIGHWAY:
			# Fuel-station canopy with a pylon sign out front.
			if rng.randi() % 2 == 0:
				_add_box(building, Vector3(6.0, 0.6, 8.0), Vector3(face_x + toward_road * 5.0, 5.0, 0.0), accent)
			_add_box(building, Vector3(1.0, 10.0, 1.0), Vector3(face_x + toward_road * 8.0, 5.0, size.z * 0.4), accent)


# --- Materials ---

func _get_facade_material(palette: Dictionary) -> Material:
	return load_material(str(palette["facade_material"]), palette["fallback_color"])


func _get_accent_material() -> Material:
	return load_material("", Color(0.15, 0.15, 0.17))


## Loads a material from disk, falling back to a flat-colour StandardMaterial3D.
func load_material(path: String, fallback_color: Color = Color(0.8, 0.8, 0.8)) -> Material:
	var key: String = path if path != "" else "color_%s" % fallback_color.to_html()
	if _material_cache.has(key):
		return _material_cache[key]

	var mat: Material = null
	if path != "" and ResourceLoader.exists(path):
		mat = load(path) as Material
	if mat == null:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = fallback_color
		fallback.roughness = 0.7
		mat = fallback
	_material_cache[key] = mat
	return mat


# --- Optional demo road ---

func _create_demo_road(chunk: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "DemoRoad"
	body.position = Vector3(0.0, -0.05, -chunk_distance * 0.5)

	var road_size := Vector3(road_width, 0.1, chunk_distance)
	_add_box(body, road_size, Vector3.ZERO, load_material("res://assets/city_materials/road_mat.tres", Color(0.12, 0.12, 0.13)))

	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = road_size
	shape.shape = box_shape
	body.add_child(shape)

	chunk.add_child(body)