class_name TrafficVehicle
extends AnimatableBody3D

## Pooled stylized 3D traffic vehicle supporting 5 distinct archetypes
## (Compact, Sedan, SUV, Delivery Van, Heavy Truck) with shared meshes & materials.

const SPECS: Dictionary = {
	ProceduralVehicleMeshes.VehicleKind.COMPACT: {
		"name": "Compact",
		"hitbox": Vector3(1.66, 1.15, 3.45),
		"hitbox_y": 0.78,
		"half_len": 1.85,
		"speed_min": 16.0,
		"speed_max": 22.0,
		"wheel_x": 0.74,
		"wheel_zf": -1.16,
		"wheel_zr": 1.14,
		"wheel_r": 0.34,
		"colors": [Color(0.95, 0.42, 0.12), Color(0.10, 0.76, 0.72), Color(0.96, 0.78, 0.14), Color(0.88, 0.22, 0.36)],
	},
	ProceduralVehicleMeshes.VehicleKind.SEDAN: {
		"name": "Sedan",
		"hitbox": Vector3(1.78, 1.15, 4.25),
		"hitbox_y": 0.78,
		"half_len": 2.25,
		"speed_min": 19.0,
		"speed_max": 27.0,
		"wheel_x": 0.78,
		"wheel_zf": -1.40,
		"wheel_zr": 1.24,
		"wheel_r": 0.34,
		"colors": [Color(0.76, 0.79, 0.84), Color(0.58, 0.12, 0.18), Color(0.12, 0.48, 0.32), Color(0.24, 0.27, 0.34)],
	},
	ProceduralVehicleMeshes.VehicleKind.SUV: {
		"name": "SUV",
		"hitbox": Vector3(1.90, 1.45, 4.55),
		"hitbox_y": 0.96,
		"half_len": 2.40,
		"speed_min": 17.5,
		"speed_max": 24.5,
		"wheel_x": 0.83,
		"wheel_zf": -1.48,
		"wheel_zr": 1.44,
		"wheel_r": 0.34,
		"colors": [Color(0.86, 0.16, 0.16), Color(0.92, 0.93, 0.95), Color(0.16, 0.36, 0.24), Color(0.32, 0.22, 0.48)],
	},
	ProceduralVehicleMeshes.VehicleKind.VAN: {
		"name": "Van",
		"hitbox": Vector3(1.94, 1.95, 5.15),
		"hitbox_y": 1.22,
		"half_len": 2.70,
		"speed_min": 15.0,
		"speed_max": 20.5,
		"wheel_x": 0.85,
		"wheel_zf": -1.68,
		"wheel_zr": 1.66,
		"wheel_r": 0.44,
		"colors": [Color(0.92, 0.93, 0.95), Color(0.20, 0.56, 0.88), Color(0.95, 0.62, 0.14)],
	},
	ProceduralVehicleMeshes.VehicleKind.TRUCK: {
		"name": "Truck",
		"hitbox": Vector3(2.18, 2.75, 7.40),
		"hitbox_y": 1.72,
		"half_len": 3.85,
		"speed_min": 13.0,
		"speed_max": 17.5,
		"wheel_x": 0.92,
		"wheel_zf": -2.78,
		"wheel_zr": 2.45,
		"wheel_r": 0.44,
		"colors": [Color(0.88, 0.90, 0.92), Color(0.84, 0.28, 0.16), Color(0.18, 0.42, 0.68), Color(0.86, 0.68, 0.18)],
	},
}

static var _shared_shapes: Dictionary = {}
static var _shared_paint_mats: Dictionary = {}

var vehicle_kind: int = ProceduralVehicleMeshes.VehicleKind.SEDAN
var lane_index: int = 1
var base_speed: float = 20.0
var target_speed: float = 20.0
var current_speed: float = 20.0
var half_length: float = 2.25
var is_active: bool = false
var near_miss_awarded: bool = false

var _wheel_radius: float = 0.34
var _wheel_spin_angle: float = 0.0
var _road_manager: RoadManager = null

@onready var _collision_shape: CollisionShape3D = $CollisionShape3D
@onready var _body_mesh: MeshInstance3D = $Visuals/BodyMesh
@onready var _glass_mesh: MeshInstance3D = $Visuals/GlassMesh
@onready var _trim_mesh: MeshInstance3D = $Visuals/TrimMesh
@onready var _headlight_mesh: MeshInstance3D = $Visuals/HeadlightMesh
@onready var _taillight_mesh: MeshInstance3D = $Visuals/TaillightMesh
@onready var _wheel_nodes: Array[Node3D] = [
	$Visuals/Wheels/WheelFL,
	$Visuals/Wheels/WheelFR,
	$Visuals/Wheels/WheelRL,
	$Visuals/Wheels/WheelRR,
]
@onready var _wheel_tire_meshes: Array[MeshInstance3D] = [
	$Visuals/Wheels/WheelFL/TireMesh,
	$Visuals/Wheels/WheelFR/TireMesh,
	$Visuals/Wheels/WheelRL/TireMesh,
	$Visuals/Wheels/WheelRR/TireMesh,
]
@onready var _wheel_rim_meshes: Array[MeshInstance3D] = [
	$Visuals/Wheels/WheelFL/RimMesh,
	$Visuals/Wheels/WheelFR/RimMesh,
	$Visuals/Wheels/WheelRL/RimMesh,
	$Visuals/Wheels/WheelRR/RimMesh,
]


func _ready() -> void:
	_trim_mesh.material_override = VehicleMaterialLibrary.get_trim_material()
	_glass_mesh.material_override = VehicleMaterialLibrary.get_glass_material()
	_headlight_mesh.material_override = VehicleMaterialLibrary.get_headlight_material()
	_taillight_mesh.material_override = VehicleMaterialLibrary.get_taillight_material()
	set_active(false)


func set_road_manager(road_mgr: RoadManager) -> void:
	_road_manager = road_mgr


func configure_and_spawn(kind: int, lane: int, spawn_pos: Vector3, speed_bonus: float = 0.0) -> void:
	vehicle_kind = kind
	lane_index = lane
	near_miss_awarded = false

	var spec: Dictionary = SPECS[kind]
	half_length = float(spec["half_len"])
	_wheel_radius = float(spec["wheel_r"])
	base_speed = randf_range(float(spec["speed_min"]), float(spec["speed_max"])) + speed_bonus
	target_speed = base_speed
	current_speed = base_speed

	_apply_kind_visuals(kind, spec)

	global_position = spawn_pos
	var initial_yaw: float = _road_manager.get_road_heading(spawn_pos.z) if (_road_manager != null and _road_manager.curve_intensity > 0.0) else 0.0
	rotation = Vector3(0.0, initial_yaw, 0.0)
	_wheel_spin_angle = randf_range(0.0, TAU)
	set_active(true)


func _apply_kind_visuals(kind: int, spec: Dictionary) -> void:
	var meshes: Dictionary = ProceduralVehicleMeshes.get_vehicle_meshes(kind)
	_body_mesh.mesh = meshes["body"]
	_glass_mesh.mesh = meshes["glass"]
	_trim_mesh.mesh = meshes["trim"]
	_headlight_mesh.mesh = meshes["headlights"]
	_taillight_mesh.mesh = meshes["taillights"]

	var colors: Array = spec["colors"]
	var chosen_color: Color = colors[randi() % colors.size()]
	_body_mesh.material_override = _get_paint_material(chosen_color)

	if not _shared_shapes.has(kind):
		var box := BoxShape3D.new()
		box.size = spec["hitbox"]
		_shared_shapes[kind] = box
	_collision_shape.shape = _shared_shapes[kind]
	_collision_shape.position = Vector3(0.0, float(spec["hitbox_y"]), 0.0)

	var wx: float = float(spec["wheel_x"])
	var wzf: float = float(spec["wheel_zf"])
	var wzr: float = float(spec["wheel_zr"])
	var wy: float = _wheel_radius
	var wheel_positions: Array[Vector3] = [
		Vector3(-wx, wy, wzf),
		Vector3(wx, wy, wzf),
		Vector3(-wx, wy, wzr),
		Vector3(wx, wy, wzr),
	]

	var tire_mat: Material = VehicleMaterialLibrary.get_tire_material()
	var rim_mat: Material = VehicleMaterialLibrary.get_alloy_material()
	var rotor_mat: Material = VehicleMaterialLibrary.get_rotor_material()
	var caliper_mat: Material = VehicleMaterialLibrary.get_caliper_material()
	var tire_mesh: ArrayMesh = meshes["tire"]
	var rim_mesh: ArrayMesh = meshes["rim"]
	var rim_surfs: int = rim_mesh.get_surface_count()

	for i in range(_wheel_nodes.size()):
		var wn: Node3D = _wheel_nodes[i]
		wn.position = wheel_positions[i]
		var tire_inst: MeshInstance3D = _wheel_tire_meshes[i]
		var rim_inst: MeshInstance3D = _wheel_rim_meshes[i]
		tire_inst.mesh = tire_mesh
		tire_inst.material_override = tire_mat
		rim_inst.mesh = rim_mesh
		rim_inst.material_override = null
		rim_inst.set_surface_override_material(0, rim_mat)
		if rim_surfs >= 2:
			rim_inst.set_surface_override_material(1, rotor_mat)
		if rim_surfs >= 3:
			rim_inst.set_surface_override_material(2, caliper_mat)


static func _get_paint_material(col: Color) -> StandardMaterial3D:
	var key: String = col.to_html(false)
	if not _shared_paint_mats.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.metallic = 0.42
		mat.roughness = 0.22
		mat.clearcoat_enabled = true
		mat.clearcoat = 0.82
		mat.clearcoat_roughness = 0.10
		_shared_paint_mats[key] = mat
	return _shared_paint_mats[key]


func set_active(active: bool) -> void:
	is_active = active
	visible = active
	_collision_shape.set_deferred("disabled", not active)
	set_physics_process(active)
	if not active:
		global_position = Vector3(0.0, -50.0, 200.0)


func try_claim_near_miss() -> bool:
	if not is_active or near_miss_awarded:
		return false
	near_miss_awarded = true
	return true


func _physics_process(delta: float) -> void:
	if not is_active:
		return
	current_speed = move_toward(current_speed, target_speed, 14.0 * delta)
	global_position.z -= current_speed * delta

	if _road_manager != null and _road_manager.curve_intensity > 0.0:
		var lane_offset: float = TrafficManager.LANE_X[clampi(lane_index, 0, TrafficManager.LANE_X.size() - 1)]
		var target_x: float = lane_offset + _road_manager.get_road_center_x(global_position.z)
		var target_yaw: float = _road_manager.get_road_heading(global_position.z)
		var follow_t: float = clampf(delta * 6.0, 0.0, 1.0)
		global_position.x = lerpf(global_position.x, target_x, follow_t)
		rotation.y = lerpf(rotation.y, target_yaw, follow_t)

	var angular_speed: float = current_speed / _wheel_radius
	_wheel_spin_angle = fmod(_wheel_spin_angle - angular_speed * delta, TAU)
	for i in range(_wheel_tire_meshes.size()):
		_wheel_tire_meshes[i].rotation.x = _wheel_spin_angle
		_wheel_rim_meshes[i].rotation.x = _wheel_spin_angle
