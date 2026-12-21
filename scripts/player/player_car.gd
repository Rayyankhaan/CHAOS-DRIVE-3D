class_name PlayerCar
extends CharacterBody3D

## Arcade sports car controller with speed-dependent steering, suspension feel,
## wheel animation, guardrail clamping, nitro boost, stunt ramp jumps,
## multi-vehicle Garage specs, armor shield, and near-miss detection.

signal crashed(impact_position: Vector3, impact_speed: float)
signal near_miss_detected(vehicle: Node3D, world_position: Vector3)
signal guardrail_scraped(side: float)
signal speed_changed(speed_mps: float, speed_kmh: float)
signal nitro_changed(charge: float, is_active: bool, can_activate: bool)
signal nitro_activated
signal ramp_jumped
signal landed_from_jump(airtime_sec: float)
signal soft_obstacle_hit(world_position: Vector3)
signal shield_absorbed(world_position: Vector3, remaining_armor: int)
signal ice_patch_entered
signal high_speed_milestone(speed_kmh: float)
signal drift_awarded(points: int)

const ROAD_HALF_BOUND: float = 4.95
const NITRO_START_CHARGE: float = 40.0
const NITRO_MIN_ACTIVATE: float = 25.0
const NITRO_DRAIN_RATE: float = 26.0
const NITRO_PASSIVE_CHARGE: float = 4.5
const NITRO_NEAR_MISS_CHARGE: float = 22.0
const NITRO_RECHARGE_DELAY: float = 0.75
const NITRO_SPEED_BONUS: float = 18.0
const NITRO_ACCEL_MULT: float = 1.65
const GRAVITY_ACCEL: float = 26.0

@export_group("Speed")
@export var start_speed: float = 0.0
@export var min_speed: float = 0.0
@export var cruise_speed: float = 25.0
@export var max_speed: float = 64.0
@export var acceleration_low: float = 24.0
@export var acceleration_high: float = 9.5
@export var brake_deceleration: float = 36.0
@export var coast_rate: float = 7.0

@export_group("Steering")
@export var max_lateral_speed: float = 11.2
@export var high_speed_steer_factor: float = 0.76
@export var steer_response: float = 6.8
@export var steer_return_speed: float = 8.5

@export_group("Visual Polish")
@export var max_body_roll_deg: float = 4.6
@export var max_body_yaw_deg: float = 8.0
@export var max_front_wheel_turn_deg: float = 22.0

var current_speed: float = 24.0
var current_steer: float = 0.0
var throttle_input: float = 0.0
var brake_input: float = 0.0
var steer_input: float = 0.0

var is_driving: bool = false
var is_crashed: bool = false
var total_distance: float = 0.0

# Nitro state
var nitro_charge: float = NITRO_START_CHARGE
var is_nitro_active: bool = false
var _nitro_recharge_delay: float = 0.0
var _nitro_charge_bonus: float = 0.0
var _nitro_drain_mult: float = 1.0

# Vehicle & Armor state
var current_vehicle_id: String = "apex_blue"
var _wheel_radius: float = 0.34
var _armor_hits_max: int = 0
var _armor_remaining: int = 0
var _invuln_timer: float = 0.0

# Airborne / Stunt Ramp state
var _is_airborne: bool = false
var _vertical_velocity: float = 0.0
var _airtime_accum: float = 0.0
var _ramp_cooldown: float = 0.0
var _landing_dip: float = 0.0

# Touch control values set by HUD
var touch_steer: float = 0.0
var touch_throttle: float = 0.0
var touch_brake: float = 0.0
var touch_nitro_requested: bool = false
var touch_drift: bool = false
var is_drifting: bool = false
var _drift_score_accum: float = 0.0
var _drift_duration: float = 0.0

var _wheel_spin_angle: float = 0.0
var _suspension_phase: float = 0.0
var _body_pitch_rad: float = 0.0
var _body_roll_rad: float = 0.0
var _guardrail_cooldown: float = 0.0
var _crash_velocity: Vector3 = Vector3.ZERO
var _crash_yaw_rate: float = 0.0

var _near_miss_candidates: Dictionary = {}
var _ice_slip_timer: float = 0.0
var _ice_drift_bias: float = 0.0
var _taillight_mat: StandardMaterial3D = null
var _paint_mats: Dictionary = {}
var _rim_mats: Dictionary = {}
var _glb_root: Node3D = null
var _glb_wheels: Array[Node3D] = []
var _glb_cache: Dictionary = {}

var steering_sensitivity_mult: float = 1.0
var steering_assist_enabled: bool = false
var _road_manager: RoadManager = null
var _dust_environment_active: bool = false
var _speed_fx_enabled: bool = true
var _high_speed_cooldown: float = 0.0

@onready var _chassis_pivot: Node3D = $ChassisPivot
@onready var _body_mesh: MeshInstance3D = $ChassisPivot/BodyMesh
@onready var _glass_mesh: MeshInstance3D = $ChassisPivot/GlassMesh
@onready var _trim_mesh: MeshInstance3D = $ChassisPivot/TrimMesh
@onready var _headlight_mesh: MeshInstance3D = $ChassisPivot/HeadlightMesh
@onready var _taillight_mesh: MeshInstance3D = $ChassisPivot/TaillightMesh
@onready var _cosmetic_nodes: Dictionary = {
	"splitter": $ChassisPivot/Cosmetics/SplitterMesh,
	"spoiler": $ChassisPivot/Cosmetics/SpoilerMesh,
	"skirts": $ChassisPivot/Cosmetics/SkirtsMesh,
	"diffuser": $ChassisPivot/Cosmetics/DiffuserMesh,
	"hood": $ChassisPivot/Cosmetics/HoodMesh,
	"decal": $ChassisPivot/Cosmetics/DecalMesh,
}
@onready var _flame_l: MeshInstance3D = $ChassisPivot/NitroFX/FlameL
@onready var _flame_r: MeshInstance3D = $ChassisPivot/NitroFX/FlameR
@onready var _nitro_particles: CPUParticles3D = $ChassisPivot/NitroFX/NitroParticles
@onready var _spark_particles: CPUParticles3D = $ChassisPivot/SparkParticles
@onready var _dust_particles: CPUParticles3D = $ChassisPivot/DustParticles


@onready var _wheel_fl: Node3D = $Wheels/WheelFL
@onready var _wheel_fr: Node3D = $Wheels/WheelFR
@onready var _wheel_rl: Node3D = $Wheels/WheelRL
@onready var _wheel_rr: Node3D = $Wheels/WheelRR
@onready var _wheel_tire_meshes: Array[MeshInstance3D] = [
	$Wheels/WheelFL/TireMesh,
	$Wheels/WheelFR/TireMesh,
	$Wheels/WheelRL/TireMesh,
	$Wheels/WheelRR/TireMesh,
]
@onready var _wheel_rim_meshes: Array[MeshInstance3D] = [
	$Wheels/WheelFL/RimMesh,
	$Wheels/WheelFR/RimMesh,
	$Wheels/WheelRL/RimMesh,
	$Wheels/WheelRR/RimMesh,
]
@onready var _crash_area: Area3D = $CrashArea
@onready var _near_miss_zone: Area3D = $NearMissZone


func _ready() -> void:
	_setup_nitro_particles()
	_setup_vfx_particles()
	_setup_base_materials()
	apply_vehicle_spec(current_vehicle_id)
	_crash_area.body_entered.connect(_on_crash_area_body_entered)
	_near_miss_zone.body_entered.connect(_on_near_miss_body_entered)
	_near_miss_zone.body_exited.connect(_on_near_miss_body_exited)
	reset_car()


func _setup_vfx_particles() -> void:
	# Lightweight one-shot orange/gold sparks for collisions & guardrail scrapes
	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(0.08, 0.08, 0.24)
	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(1.0, 0.72, 0.20)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color(1.0, 0.56, 0.12)
	spark_mat.emission_energy_multiplier = 2.8
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_particles.mesh = spark_mesh
	_spark_particles.material_override = spark_mat
	_spark_particles.direction = Vector3(0.0, 0.7, 0.5)
	_spark_particles.spread = 58.0
	_spark_particles.gravity = Vector3(0.0, -14.0, 0.0)
	_spark_particles.initial_velocity_min = 4.5
	_spark_particles.initial_velocity_max = 9.5

	# Subtle tire dust cloud for off-road cars & Desert Fury
	var dust_mesh := SphereMesh.new()
	dust_mesh.radius = 0.16
	dust_mesh.height = 0.22
	dust_mesh.radial_segments = 6
	dust_mesh.rings = 3
	var dust_mat := StandardMaterial3D.new()
	dust_mat.albedo_color = Color(0.78, 0.72, 0.62, 0.36)
	dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dust_particles.mesh = dust_mesh
	_dust_particles.material_override = dust_mat
	_dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust_particles.emission_box_extents = Vector3(0.75, 0.05, 0.15)
	_dust_particles.direction = Vector3(0.0, 0.25, 1.0)
	_dust_particles.spread = 18.0
	_dust_particles.gravity = Vector3(0.0, -0.5, 0.0)
	_dust_particles.initial_velocity_min = 2.2
	_dust_particles.initial_velocity_max = 4.2


func set_control_settings(sensitivity: float, assist: bool) -> void:
	steering_sensitivity_mult = clampf(sensitivity, 0.6, 1.5)
	steering_assist_enabled = assist


func set_road_manager(road_mgr: RoadManager) -> void:
	_road_manager = road_mgr


func set_environment_dust(enabled: bool) -> void:
	_dust_environment_active = enabled


func set_speed_fx_enabled(enabled: bool) -> void:
	_speed_fx_enabled = enabled
	if not _speed_fx_enabled:
		_dust_particles.emitting = false


func _emit_sparks(world_pos: Vector3) -> void:
	_spark_particles.global_position = Vector3(world_pos.x, maxf(0.35, world_pos.y), world_pos.z)
	_spark_particles.restart()
	_spark_particles.emitting = true


func _setup_base_materials() -> void:
	_glass_mesh.material_override = VehicleMaterialLibrary.get_glass_material()
	_trim_mesh.material_override = VehicleMaterialLibrary.get_trim_material()
	_headlight_mesh.material_override = VehicleMaterialLibrary.get_headlight_material()
	var base_tl: Material = VehicleMaterialLibrary.get_taillight_material()
	_taillight_mat = base_tl.duplicate() as StandardMaterial3D
	_taillight_mesh.material_override = _taillight_mat


func _setup_nitro_particles() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.09
	sphere.height = 0.18
	sphere.radial_segments = 6
	sphere.rings = 4
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.28, 0.88, 1.0)
	pmat.emission_enabled = true
	pmat.emission = Color(0.25, 0.85, 1.0)
	pmat.emission_energy_multiplier = 2.4
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_nitro_particles.mesh = sphere
	_nitro_particles.material_override = pmat
	_nitro_particles.emitting = false


func apply_vehicle_spec(
		vehicle_id: String,
		paint_id: String = "default",
		rim_id: String = "default",
		body_parts: Dictionary = {},
		upgrades: Dictionary = {}
) -> void:
	current_vehicle_id = vehicle_id
	var spec: Dictionary = VehicleCatalog.get_spec(vehicle_id)
	var upg_stats: Dictionary = VehicleCatalog.get_upgraded_stats(vehicle_id, upgrades)

	max_speed = float(upg_stats["max_speed"])
	acceleration_low = float(upg_stats["accel_low"])
	acceleration_high = float(upg_stats["accel_high"])
	max_lateral_speed = float(upg_stats["max_lateral"])
	steer_response = float(upg_stats["steer_resp"])
	high_speed_steer_factor = float(upg_stats["high_speed_steer"])
	_armor_hits_max = int(upg_stats["armor_hits"])
	_nitro_charge_bonus = float(upg_stats["nitro_bonus"])
	_nitro_drain_mult = float(upg_stats["nitro_drain_mult"])
	_wheel_radius = float(spec["wheel_r"])

	var kind: int = int(spec["mesh_kind"])
	var use_vgt_glb: bool = (vehicle_id == "velocity_gt")
	var use_other_glb: bool = VehicleGlbHelper.has_glb(vehicle_id)
	var active_glb: bool = false
	_glb_wheels = []
	if use_vgt_glb:
		for k in _glb_cache:
			var cn: Node3D = _glb_cache[k] as Node3D
			if cn != null:
				cn.visible = false
		var glb_info: Dictionary = VelocityGTGlbHelper.attach_or_update(
			_chassis_pivot,
			_glb_root,
			paint_id,
			spec["paint_color"],
			rim_id,
			spec["rim_color"]
		)
		_glb_root = glb_info.get("root", null)
		_glb_wheels = glb_info.get("wheels", [])
		active_glb = (_glb_root != null)
	elif use_other_glb:
		if _glb_root != null:
			_glb_root.visible = false
		var info: Dictionary = VehicleGlbHelper.attach_or_update(_chassis_pivot, _glb_cache, vehicle_id)
		var g_root: Node3D = info.get("root", null)
		if g_root != null:
			_glb_wheels = info.get("wheels", [])
			active_glb = true
	else:
		if _glb_root != null:
			_glb_root.visible = false
		for k in _glb_cache:
			var cn: Node3D = _glb_cache[k] as Node3D
			if cn != null:
				cn.visible = false

	_body_mesh.visible = not active_glb
	_glass_mesh.visible = not active_glb
	_trim_mesh.visible = not active_glb
	_headlight_mesh.visible = not active_glb
	_taillight_mesh.visible = not active_glb
	$Wheels.visible = not active_glb
	var meshes: Dictionary = ProceduralVehicleMeshes.get_vehicle_meshes(kind)
	_body_mesh.mesh = meshes["body"]
	_glass_mesh.mesh = meshes["glass"]
	_trim_mesh.mesh = meshes["trim"]
	_headlight_mesh.mesh = meshes["headlights"]
	_taillight_mesh.mesh = meshes["taillights"]

	_body_mesh.material_override = VehicleMaterialLibrary.get_paint_material(paint_id, spec["paint_color"])

	var tire_mat: Material = VehicleMaterialLibrary.get_tire_material()
	var rotor_mat: Material = VehicleMaterialLibrary.get_rotor_material()
	var caliper_mat: Material = VehicleMaterialLibrary.get_caliper_material()
	var rim_col: Color = spec["rim_color"] if rim_id == "default" else Color(CustomizationCatalog.RIMS.get(rim_id, {}).get("color", spec["rim_color"]))
	var rim_mat: Material = VehicleMaterialLibrary.get_rim_material(rim_col)
	var tire_mesh: ArrayMesh = meshes["tire"]
	var is_heavy: bool = (kind == ProceduralVehicleMeshes.VehicleKind.PLAYER_ROUGH_RIDER or kind == ProceduralVehicleMeshes.VehicleKind.PLAYER_TITAN_SUV)
	var is_monster: bool = (kind == ProceduralVehicleMeshes.VehicleKind.PLAYER_MONSTER_TORQUE)
	var rim_mesh: ArrayMesh = meshes["rim"] if rim_id == "default" else ProceduralVehicleMeshes.get_custom_rim_mesh(rim_id, is_heavy, is_monster)

	var wxf: float = float(spec["wheel_x_f"])
	var wxr: float = float(spec["wheel_x_r"])
	var wzf: float = float(spec["wheel_z_f"])
	var wzr: float = float(spec["wheel_z_r"])
	var wheel_positions: Array[Vector3] = [
		Vector3(-wxf, _wheel_radius, wzf),
		Vector3(wxf, _wheel_radius, wzf),
		Vector3(-wxr, _wheel_radius, wzr),
		Vector3(wxr, _wheel_radius, wzr),
	]
	var wheel_arr: Array[Node3D] = [_wheel_fl, _wheel_fr, _wheel_rl, _wheel_rr]
	var rim_surfs: int = rim_mesh.get_surface_count()
	for i in range(wheel_arr.size()):
		var wn: Node3D = wheel_arr[i]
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

	# Cosmetic body parts & decals
	var dims: Dictionary = spec.get("dims", {})
	var trim_mat: Material = VehicleMaterialLibrary.get_trim_material()
	var decal_mat: Material = VehicleMaterialLibrary.get_decal_material(paint_id, spec["paint_color"])
	for cat in _cosmetic_nodes:
		var mi: MeshInstance3D = _cosmetic_nodes[cat]
		var variant: String = str(body_parts.get(cat, "stock"))
		var cmesh: ArrayMesh = ProceduralVehicleMeshes.get_body_cosmetic_mesh(kind, cat, variant, dims)
		mi.mesh = cmesh
		mi.visible = (cmesh != null)
		if cmesh != null:
			mi.material_override = decal_mat if cat == "decal" else trim_mat

	# Adjust rear nitro flame placement per vehicle rear length
	var exhaust_z: float = wzr + 1.18
	var flame_y: float = 0.62 if is_monster else 0.28
	_flame_l.position = Vector3(-0.48, flame_y, exhaust_z)
	_flame_r.position = Vector3(0.48, flame_y, exhaust_z)
	_nitro_particles.position = Vector3(0.0, flame_y + 0.02, wzr + 0.85)


func _get_paint_mat_by_id(paint_id: String, fallback_col: Color) -> StandardMaterial3D:
	var key: String = "%s_%s" % [paint_id, fallback_col.to_html(false)]
	if not _paint_mats.has(key):
		_paint_mats[key] = CustomizationCatalog.build_paint_material(paint_id, fallback_col)
	return _paint_mats[key]


func _get_decal_mat(paint_id: String, fallback_col: Color) -> StandardMaterial3D:
	var base_col: Color = fallback_col if paint_id == "default" else Color(CustomizationCatalog.PAINTS.get(paint_id, {}).get("color", fallback_col))
	var bright: bool = base_col.get_luminance() > 0.55
	var dkey: String = "dark" if bright else "light"
	if not _paint_mats.has("decal_" + dkey):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.08, 0.10, 0.14) if bright else Color(0.95, 0.96, 0.98)
		m.roughness = 0.22
		m.metallic = 0.25
		_paint_mats["decal_" + dkey] = m
	return _paint_mats["decal_" + dkey]


func _get_rim_mat(col: Color) -> StandardMaterial3D:
	var key: String = col.to_html(false)
	if not _rim_mats.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.metallic = 0.92
		mat.roughness = 0.18
		mat.clearcoat_enabled = true
		mat.clearcoat = 0.45
		mat.clearcoat_roughness = 0.12
		_rim_mats[key] = mat
	return _rim_mats[key]


func reset_car(spawn_pos: Vector3 = Vector3.ZERO) -> void:
	global_position = spawn_pos
	rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	current_speed = start_speed
	current_steer = 0.0
	throttle_input = 0.0
	brake_input = 0.0
	steer_input = 0.0
	touch_steer = 0.0
	touch_throttle = 0.0
	touch_brake = 0.0
	touch_nitro_requested = false
	total_distance = 0.0
	is_crashed = false
	is_driving = false

	nitro_charge = NITRO_START_CHARGE
	is_nitro_active = false
	_nitro_recharge_delay = 0.0
	_armor_remaining = _armor_hits_max
	_invuln_timer = 0.0
	_is_airborne = false
	_vertical_velocity = 0.0
	_airtime_accum = 0.0
	_ramp_cooldown = 0.0
	_landing_dip = 0.0

	_crash_velocity = Vector3.ZERO
	_crash_yaw_rate = 0.0
	_guardrail_cooldown = 0.0
	_ice_slip_timer = 0.0
	_ice_drift_bias = 0.0
	_high_speed_cooldown = 3.0
	_body_pitch_rad = 0.0
	_body_roll_rad = 0.0
	_near_miss_candidates.clear()
	_chassis_pivot.visible = true
	_chassis_pivot.position = Vector3.ZERO
	_chassis_pivot.rotation = Vector3.ZERO
	_set_nitro_fx(false)
	_dust_particles.emitting = false
	_spark_particles.emitting = false
	_update_wheels(0.0)
	_update_taillights(false)
	speed_changed.emit(current_speed, current_speed * 3.6)
	nitro_changed.emit(nitro_charge, is_nitro_active, nitro_charge >= NITRO_MIN_ACTIVATE)


func start_driving() -> void:
	is_driving = true
	is_crashed = false


func set_touch_inputs(steer_val: float, throttle_val: float, brake_val: float) -> void:
	touch_steer = clampf(steer_val, -1.0, 1.0)
	touch_throttle = clampf(throttle_val, 0.0, 1.0)
	touch_brake = clampf(brake_val, 0.0, 1.0)


func set_touch_drift(active: bool) -> void:
	touch_drift = active


func request_nitro_activate() -> void:
	touch_nitro_requested = true


func apply_ice_patch(duration_sec: float = 1.25) -> void:
	if is_crashed or not is_driving or _is_airborne:
		return
	_ice_slip_timer = maxf(_ice_slip_timer, duration_sec)
	_ice_drift_bias = (1.0 if randf() < 0.5 else -1.0) * 0.22
	ice_patch_entered.emit()


func get_remaining_armor() -> int:
	return _armor_remaining


func _physics_process(delta: float) -> void:
	if _guardrail_cooldown > 0.0:
		_guardrail_cooldown -= delta
	if _high_speed_cooldown > 0.0:
		_high_speed_cooldown -= delta
	if _ramp_cooldown > 0.0:
		_ramp_cooldown -= delta
	if _invuln_timer > 0.0:
		_invuln_timer -= delta
		_chassis_pivot.visible = int(_invuln_timer * 14.0) % 2 == 0
		if _invuln_timer <= 0.0:
			_chassis_pivot.visible = true

	if is_crashed:
		_dust_particles.emitting = false
		_process_crashed_motion(delta)
		return

	if not is_driving:
		_dust_particles.emitting = false
		_suspension_phase += delta * 2.4
		_chassis_pivot.position.y = sin(_suspension_phase) * 0.004
		return

	_read_combined_inputs()
	_update_nitro(delta)
	_update_speed(delta)
	_update_steering_and_movement(delta)
	_update_visual_chassis(delta)
	_update_wheels(delta)

	var offroad_car: bool = current_vehicle_id in ["rough_rider", "titan_suv", "monster_torque"]
	_dust_particles.emitting = _speed_fx_enabled and not _is_airborne and ((is_drifting and current_speed > 12.0) or (current_speed > 18.0 and (_dust_environment_active or offroad_car)))

	var kmh: float = current_speed * 3.6
	if kmh >= 205.0 and _high_speed_cooldown <= 0.0:
		_high_speed_cooldown = 16.0
		high_speed_milestone.emit(kmh)
	speed_changed.emit(current_speed, kmh)


func _read_combined_inputs() -> void:
	var kb_steer: float = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	var kb_throttle: float = Input.get_action_strength("accelerate")
	var kb_brake: float = Input.get_action_strength("brake")

	steer_input = clampf(kb_steer + touch_steer, -1.0, 1.0)
	throttle_input = clampf(maxf(kb_throttle, touch_throttle), 0.0, 1.0)
	brake_input = clampf(maxf(kb_brake, touch_brake), 0.0, 1.0)

	if Input.is_action_just_pressed("nitro") or touch_nitro_requested:
		touch_nitro_requested = false
		_try_activate_nitro()


func _try_activate_nitro() -> void:
	if is_nitro_active or is_crashed or not is_driving:
		return
	if nitro_charge >= NITRO_MIN_ACTIVATE:
		is_nitro_active = true
		_set_nitro_fx(true)
		nitro_activated.emit()
		nitro_changed.emit(nitro_charge, is_nitro_active, false)


func _update_nitro(delta: float) -> void:
	if is_nitro_active:
		# Allow player to cancel nitro early by braking hard
		if brake_input > 0.35:
			is_nitro_active = false
			_set_nitro_fx(false)
			_nitro_recharge_delay = 0.35
		else:
			nitro_charge -= NITRO_DRAIN_RATE * _nitro_drain_mult * delta
			_animate_nitro_flames()
			if nitro_charge <= 0.0:
				nitro_charge = 0.0
				is_nitro_active = false
				_nitro_recharge_delay = NITRO_RECHARGE_DELAY
				_set_nitro_fx(false)
	else:
		if _nitro_recharge_delay > 0.0:
			_nitro_recharge_delay -= delta
		else:
			var charge_rate: float = NITRO_PASSIVE_CHARGE * (1.0 + _nitro_charge_bonus)
			if throttle_input > 0.1:
				charge_rate *= 1.25
			nitro_charge = minf(100.0, nitro_charge + charge_rate * delta)

	nitro_changed.emit(nitro_charge, is_nitro_active, not is_nitro_active and nitro_charge >= NITRO_MIN_ACTIVATE)


func _set_nitro_fx(enabled: bool) -> void:
	_flame_l.visible = enabled
	_flame_r.visible = enabled
	_nitro_particles.emitting = enabled


func _animate_nitro_flames() -> void:
	var flicker: float = randf_range(0.82, 1.24)
	_flame_l.scale = Vector3(1.0, flicker, 1.0)
	_flame_r.scale = Vector3(1.0, randf_range(0.82, 1.24), 1.0)


func _update_speed(delta: float) -> void:
	var effective_max: float = max_speed + (NITRO_SPEED_BONUS if is_nitro_active else 0.0)
	var speed_ratio: float = clampf((current_speed - min_speed) / maxf(1.0, effective_max - min_speed), 0.0, 1.0)

	if brake_input > 0.05 and not is_nitro_active:
		current_speed -= brake_deceleration * brake_input * delta
	elif is_nitro_active:
		var boost_accel: float = lerpf(acceleration_low, acceleration_high, speed_ratio) * NITRO_ACCEL_MULT
		current_speed += boost_accel * delta
	elif throttle_input > 0.05:
		var accel: float = lerpf(acceleration_low, acceleration_high, speed_ratio)
		current_speed += accel * throttle_input * delta
	else:
		current_speed = move_toward(current_speed, cruise_speed, coast_rate * delta)

	current_speed = clampf(current_speed, min_speed, effective_max)
	_update_taillights(brake_input > 0.1 and not is_nitro_active)


func _update_steering_and_movement(delta: float) -> void:
	var slip_active: bool = _ice_slip_timer > 0.0
	if slip_active:
		_ice_slip_timer -= delta

	var resp: float = steer_response * steering_sensitivity_mult * (0.68 if slip_active else 1.0)
	var ret_spd: float = steer_return_speed * (0.38 if slip_active else 1.0)
	if absf(steer_input) > 0.01:
		current_steer = move_toward(current_steer, steer_input, resp * delta)
	elif steering_assist_enabled and not slip_active and not _is_airborne:
		# Gentle lane-centering assist when player releases steering near a lane center
		var nearest_lane_x: float = clampf(roundf(global_position.x / 3.4) * 3.4, -3.4, 3.4)
		var lane_err: float = nearest_lane_x - global_position.x
		var assist_target: float = clampf(lane_err * 0.35, -0.18, 0.18) if absf(lane_err) < 0.85 and absf(lane_err) > 0.06 else 0.0
		current_steer = move_toward(current_steer, assist_target, ret_spd * delta)
	else:
		current_steer = move_toward(current_steer, _ice_drift_bias if slip_active else 0.0, ret_spd * delta)

	var speed_norm: float = clampf((current_speed - min_speed) / maxf(1.0, max_speed - min_speed), 0.0, 1.0)
	var steer_sensitivity: float = lerpf(1.0, high_speed_steer_factor, speed_norm) * lerpf(1.0, steering_sensitivity_mult, 0.55)
	if _is_airborne:
		steer_sensitivity *= 0.45
	var want_drift: bool = (touch_drift or Input.is_key_pressed(KEY_SPACE)) and not _is_airborne and current_speed > min_speed + 6.0 and absf(current_steer) > 0.18
	if want_drift:
		is_drifting = true
		_drift_duration += delta
		var speed_factor: float = clampf(current_speed / maxf(1.0, max_speed), 0.3, 1.35)
		var combo_mult: float = clampf(1.0 + _drift_duration * 0.45, 1.0, 3.0)
		_drift_score_accum += delta * (42.0 + absf(current_steer) * 35.0) * speed_factor * combo_mult
	elif is_drifting:
		is_drifting = false
		var pts: int = int(roundf(_drift_score_accum))
		_drift_score_accum = 0.0
		_drift_duration = 0.0
		if pts >= 15:
			drift_awarded.emit(pts)

	var drift_lat_mult: float = 1.22 if is_drifting else 1.0
	var lateral_vel: float = current_steer * max_lateral_speed * steer_sensitivity * drift_lat_mult

	# Controlled stunt jump vertical kinematics
	if _is_airborne:
		_vertical_velocity -= GRAVITY_ACCEL * delta
		_airtime_accum += delta

	var prev_z: float = global_position.z
	velocity = Vector3(lateral_vel, _vertical_velocity, -current_speed)
	move_and_slide()

	if _is_airborne:
		if global_position.y <= 0.0:
			global_position.y = 0.0
			_vertical_velocity = 0.0
			_is_airborne = false
			_landing_dip = -0.10
			landed_from_jump.emit(_airtime_accum)
			_airtime_accum = 0.0
	else:
		global_position.y = 0.0

	var road_center_x: float = _road_manager.get_road_center_x(global_position.z) if _road_manager != null else 0.0
	if global_position.x < road_center_x - ROAD_HALF_BOUND:
		global_position.x = road_center_x - ROAD_HALF_BOUND
		if current_steer < -0.05:
			current_steer *= 0.35
			_on_guardrail_contact(-1.0)
	elif global_position.x > road_center_x + ROAD_HALF_BOUND:
		global_position.x = road_center_x + ROAD_HALF_BOUND
		if current_steer > 0.05:
			current_steer *= 0.35
			_on_guardrail_contact(1.0)

	var step_dist: float = maxf(0.0, prev_z - global_position.z)
	total_distance += step_dist

	for i in range(get_slide_collision_count()):
		var col: KinematicCollision3D = get_slide_collision(i)
		var collider: Object = col.get_collider()
		if collider == null:
			continue
		if collider.is_in_group("traffic"):
			if global_position.y > 1.55:
				continue
			_handle_solid_impact(col.get_position(), collider)
			return


func trigger_ramp_jump() -> void:
	if is_crashed or not is_driving or _ramp_cooldown > 0.0:
		return
	_ramp_cooldown = 0.65
	_is_airborne = true
	_airtime_accum = 0.0
	_vertical_velocity = clampf(current_speed * 0.34, 8.8, 14.2)
	current_speed = minf(max_speed + NITRO_SPEED_BONUS, current_speed + 4.0)
	ramp_jumped.emit()


func handle_soft_obstacle_hit(world_pos: Vector3) -> void:
	if is_crashed or not is_driving:
		return
	current_speed = maxf(min_speed, current_speed - 6.0)
	_landing_dip = -0.04
	soft_obstacle_hit.emit(world_pos)


func handle_solid_obstacle_hit(world_pos: Vector3, obstacle_node: Object) -> void:
	if is_crashed or not is_driving:
		return
	if global_position.y > 1.55:
		return
	_handle_solid_impact(world_pos, obstacle_node)


func _handle_solid_impact(impact_pos: Vector3, collider: Object) -> void:
	if _invuln_timer > 0.0:
		return
	if _armor_remaining > 0:
		_armor_remaining -= 1
		_invuln_timer = 1.35
		is_nitro_active = false
		_set_nitro_fx(false)
		current_speed = maxf(min_speed, current_speed * 0.72)
		var push_dir: float = signf(global_position.x - impact_pos.x)
		if is_zero_approx(push_dir):
			push_dir = 1.0 if global_position.x < 0.0 else -1.0
		global_position.x = clampf(global_position.x + push_dir * 0.65, -ROAD_HALF_BOUND, ROAD_HALF_BOUND)
		_landing_dip = -0.09
		_emit_sparks(impact_pos)
		shield_absorbed.emit(impact_pos, _armor_remaining)
		return
	_emit_sparks(impact_pos)
	_trigger_crash(impact_pos, collider)


func _on_guardrail_contact(side: float) -> void:
	if _guardrail_cooldown <= 0.0:
		_guardrail_cooldown = 0.28
		current_speed = maxf(min_speed, current_speed - 3.5)
		_emit_sparks(global_position + Vector3(side * 0.9, 0.45, 0.0))
		guardrail_scraped.emit(side)


func _trigger_crash(impact_pos: Vector3, _collider: Object) -> void:
	if is_crashed:
		return
	is_crashed = true
	is_driving = false
	is_nitro_active = false
	is_drifting = false
	_drift_duration = 0.0
	_drift_score_accum = 0.0
	_set_nitro_fx(false)
	_invuln_timer = 0.0
	_chassis_pivot.visible = true

	var crash_speed: float = current_speed
	var deflect_x: float = signf(global_position.x - impact_pos.x)
	if is_zero_approx(deflect_x):
		deflect_x = 1.0 if current_steer >= 0.0 else -1.0
	_crash_velocity = Vector3(deflect_x * 4.5, 0.0, -minf(crash_speed * 0.35, 14.0))
	_crash_yaw_rate = -deflect_x * 1.9
	current_speed = 0.0
	_update_taillights(true)
	_near_miss_candidates.clear()
	crashed.emit(impact_pos, crash_speed)


func _process_crashed_motion(delta: float) -> void:
	if _crash_velocity.length_squared() > 0.04:
		global_position += _crash_velocity * delta
		global_position.x = clampf(global_position.x, -ROAD_HALF_BOUND, ROAD_HALF_BOUND)
		global_position.y = 0.0
		_crash_velocity = _crash_velocity.move_toward(Vector3.ZERO, 24.0 * delta)
		_chassis_pivot.rotate_y(_crash_yaw_rate * delta)
		_crash_yaw_rate = move_toward(_crash_yaw_rate, 0.0, 3.8 * delta)
		_suspension_phase += delta * 22.0
		_chassis_pivot.position.y = maxf(0.0, sin(_suspension_phase) * 0.05 * (_crash_velocity.length() / 14.0))
	else:
		_chassis_pivot.position.y = move_toward(_chassis_pivot.position.y, 0.0, delta * 0.5)


func _update_visual_chassis(delta: float) -> void:
	var target_roll: float = deg_to_rad(current_steer * max_body_roll_deg)
	var drift_yaw_bonus: float = 1.65 if is_drifting else 1.0
	var target_yaw: float = deg_to_rad(-current_steer * max_body_yaw_deg * drift_yaw_bonus)
	var target_pitch: float = 0.0

	if _is_airborne:
		target_pitch = clampf(_vertical_velocity * 0.025, -0.18, 0.24)
	elif brake_input > 0.05 and not is_nitro_active:
		target_pitch = deg_to_rad(-2.4 * brake_input)
	elif is_nitro_active:
		target_pitch = deg_to_rad(2.5)
	elif throttle_input > 0.05:
		target_pitch = deg_to_rad(1.6 * throttle_input)

	_body_roll_rad = lerpf(_body_roll_rad, target_roll, 1.0 - exp(-11.0 * delta))
	_body_pitch_rad = lerpf(_body_pitch_rad, target_pitch, 1.0 - exp(-9.0 * delta))

	_landing_dip = move_toward(_landing_dip, 0.0, delta * 0.55)
	_suspension_phase += delta * (current_speed * 0.65)
	var road_bob: float = 0.0 if _is_airborne else sin(_suspension_phase) * 0.007 * clampf(current_speed / max_speed, 0.25, 1.0)

	_chassis_pivot.position.y = road_bob + _landing_dip
	_chassis_pivot.rotation = Vector3(_body_pitch_rad, target_yaw, _body_roll_rad)


func _update_wheels(delta: float) -> void:
	if delta > 0.0:
		var angular_speed: float = current_speed / _wheel_radius
		_wheel_spin_angle = fmod(_wheel_spin_angle - angular_speed * delta, TAU)

	var front_turn_rad: float = deg_to_rad(-current_steer * max_front_wheel_turn_deg)
	_wheel_fl.rotation = Vector3(0.0, front_turn_rad, 0.0)
	_wheel_fr.rotation = Vector3(0.0, front_turn_rad, 0.0)

	for i in range(4):
		var tire_inst: MeshInstance3D = _wheel_tire_meshes[i]
		var rim_inst: MeshInstance3D = _wheel_rim_meshes[i]
		tire_inst.rotation.x = _wheel_spin_angle
		rim_inst.rotation.x = _wheel_spin_angle
	# Do not rotate GLB wheel meshes directly around their local X axis, as exported
	# wheel pivots in several GLB models (e.g. apex_blue) are offset from the wheel
	# center and cause wheels to swing above the road.
	pass


func _update_taillights(is_braking: bool) -> void:
	if _taillight_mat != null:
		_taillight_mat.emission_energy_multiplier = 6.2 if is_braking else 2.8


func _on_crash_area_body_entered(body: Node3D) -> void:
	if is_crashed or not is_driving:
		return
	if global_position.y > 1.55:
		return
	if body.is_in_group("traffic"):
		_handle_solid_impact(body.global_position, body)


func _on_near_miss_body_entered(body: Node3D) -> void:
	if is_crashed or not is_driving:
		return
	if body.is_in_group("traffic"):
		_near_miss_candidates[body.get_instance_id()] = body


func _on_near_miss_body_exited(body: Node3D) -> void:
	var id: int = body.get_instance_id()
	if not _near_miss_candidates.has(id):
		return
	_near_miss_candidates.erase(id)

	if is_crashed or not is_driving:
		return
	if current_speed < 18.0:
		return
	if body.has_method("try_claim_near_miss"):
		if body.try_claim_near_miss():
			if not is_nitro_active:
				nitro_charge = minf(100.0, nitro_charge + NITRO_NEAR_MISS_CHARGE * (1.0 + _nitro_charge_bonus))
				nitro_changed.emit(nitro_charge, is_nitro_active, nitro_charge >= NITRO_MIN_ACTIVATE)
			near_miss_detected.emit(body, (global_position + body.global_position) * 0.5)


func get_speed_normalized() -> float:
	var cap: float = max_speed + (NITRO_SPEED_BONUS if is_nitro_active else 0.0)
	return clampf((current_speed - min_speed) / maxf(1.0, cap - min_speed), 0.0, 1.0)


func apply_origin_rebase(z_offset: float) -> void:
	global_position.z += z_offset
