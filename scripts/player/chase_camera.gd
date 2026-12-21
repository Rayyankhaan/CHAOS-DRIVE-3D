class_name ChaseCamera
extends Camera3D

## Smooth third-person rear chase camera with speed-reactive FOV,
## subtle acceleration feedback, road/vehicle anti-clipping, and damped impact shake.

@export var target_path: NodePath

@export_group("Framing")
@export_range(4.0, 12.0, 0.1) var base_distance: float = 6.6
@export_range(1.5, 6.0, 0.1) var base_height: float = 2.65
@export var look_ahead_distance: float = 11.5
@export var look_height: float = 1.05

@export_group("Smoothing & Feedback")
@export var lateral_follow_speed: float = 9.5
@export var vertical_follow_speed: float = 8.0
@export var look_follow_speed: float = 13.0
@export var fov_base: float = 64.0
@export var fov_max: float = 78.0
@export var max_roll_deg: float = 1.8

@export_group("Safety Bounds")
@export var min_height_above_road: float = 1.15
@export var min_distance_behind: float = 3.8

var _target: PlayerCar = null
var _smoothed_x: float = 0.0
var _smoothed_y: float = 2.65
var _smoothed_dist: float = 6.6
var _smoothed_look: Vector3 = Vector3(0.0, 1.05, -11.5)
var _smoothed_roll: float = 0.0
var _shake_amount: float = 0.0
var _shake_time: float = 0.0
var _speed_rumble_time: float = 0.0

var is_menu_showcase: bool = true
var shake_enabled: bool = true
var speed_fx_enabled: bool = true
var _showcase_angle: float = 0.65


func _ready() -> void:
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as PlayerCar
	fov = fov_base
	snap_to_target()


func set_target(car: PlayerCar) -> void:
	_target = car
	snap_to_target()


func set_effects_settings(enable_shake: bool, enable_speed_fx: bool) -> void:
	shake_enabled = enable_shake
	speed_fx_enabled = enable_speed_fx
	if not shake_enabled:
		_shake_amount = 0.0


func start_chase_transition() -> void:
	is_menu_showcase = false
	_shake_amount = 0.0


func enter_menu_showcase() -> void:
	is_menu_showcase = true
	_shake_amount = 0.0


func snap_to_target() -> void:
	if _target == null:
		return
	var pos: Vector3 = _target.global_position
	_smoothed_x = pos.x * 0.85
	_smoothed_dist = base_distance
	_smoothed_y = maxf(min_height_above_road, pos.y + base_height)
	_smoothed_look = Vector3(pos.x, pos.y + look_height, pos.z - look_ahead_distance)
	_smoothed_roll = 0.0
	_shake_amount = 0.0
	if is_menu_showcase and not _target.is_driving and not _target.is_crashed:
		global_position = pos + Vector3(sin(_showcase_angle) * 5.45, 2.02, cos(_showcase_angle) * 5.45)
		look_at(pos + Vector3(0.0, 0.72, -0.25), Vector3.UP)
		fov = 54.0
	else:
		global_position = Vector3(_smoothed_x, _smoothed_y, pos.z + _smoothed_dist)
		look_at(_smoothed_look, Vector3.UP)
		fov = fov_base


func trigger_impact_shake(intensity: float = 0.32) -> void:
	if not shake_enabled:
		return
	_shake_amount = maxf(_shake_amount, clampf(intensity, 0.0, 0.55))


func apply_origin_rebase(z_offset: float) -> void:
	global_position.z += z_offset
	_smoothed_look.z += z_offset


func _physics_process(delta: float) -> void:
	if _target == null:
		return

	var car_pos: Vector3 = _target.global_position

	# Cinematic rotating showcase orbit on the live highway while on the Main Menu
	if is_menu_showcase and not _target.is_driving and not _target.is_crashed:
		_showcase_angle += delta * 0.28
		var orbit_radius: float = 5.45
		var orbit_h: float = 1.98 + sin(_showcase_angle * 1.4) * 0.16
		var desired_orbit := car_pos + Vector3(
			sin(_showcase_angle) * orbit_radius,
			orbit_h,
			cos(_showcase_angle) * orbit_radius
		)
		global_position = global_position.lerp(desired_orbit, 1.0 - exp(-4.5 * delta))
		var focus_pt: Vector3 = car_pos + Vector3(0.0, 0.72, -0.25)
		_smoothed_look = _smoothed_look.lerp(focus_pt, 1.0 - exp(-5.0 * delta))
		look_at(_smoothed_look, Vector3.UP)
		fov = lerpf(fov, 54.0, 1.0 - exp(-4.0 * delta))
		return

	var speed_norm: float = _target.get_speed_normalized()

	# Subtle speed, nitro, and acceleration/braking framing feedback
	var accel_offset: float = 0.0
	var nitro_dist_offset: float = 0.0
	if _target.is_driving:
		accel_offset = _target.throttle_input * 0.55 - _target.brake_input * 0.35
		if _target.is_nitro_active:
			nitro_dist_offset = 0.65

	var desired_dist: float = base_distance + speed_norm * 0.65 + accel_offset + nitro_dist_offset
	desired_dist = maxf(min_distance_behind, desired_dist)

	var desired_height: float = base_height - speed_norm * 0.14 - _target.throttle_input * 0.08 + car_pos.y * 0.45
	desired_height = maxf(min_height_above_road, car_pos.y + maxf(1.2, desired_height - car_pos.y))

	var desired_x: float = car_pos.x * 0.84

	_smoothed_x = lerpf(_smoothed_x, desired_x, 1.0 - exp(-lateral_follow_speed * delta))
	_smoothed_y = lerpf(_smoothed_y, desired_height, 1.0 - exp(-vertical_follow_speed * delta))
	_smoothed_dist = lerpf(_smoothed_dist, desired_dist, 1.0 - exp(-6.5 * delta))

	# Keep camera strictly behind player and safely above road plane
	var final_y: float = maxf(min_height_above_road, _smoothed_y)
	var final_z: float = car_pos.z + maxf(min_distance_behind, _smoothed_dist)

	# Very subtle high-speed motion feel (respects graphics/shake toggles)
	var speed_jitter := Vector3.ZERO
	if shake_enabled and speed_fx_enabled and _target.is_driving and speed_norm > 0.45:
		_speed_rumble_time += delta * 28.0
		var amp: float = (speed_norm - 0.45) * 0.022
		speed_jitter = Vector3(sin(_speed_rumble_time) * amp, cos(_speed_rumble_time * 1.3) * amp * 0.6, 0.0)

	# Damped collision / scrape shake
	var impact_offset := Vector3.ZERO
	if shake_enabled and _shake_amount > 0.002:
		_shake_time += delta * 46.0
		impact_offset = Vector3(
			sin(_shake_time * 1.1) * _shake_amount,
			cos(_shake_time * 1.7) * _shake_amount * 0.7,
			0.0
		)
		_shake_amount = move_toward(_shake_amount, 0.0, delta * 0.95)
	else:
		_shake_amount = 0.0

	global_position = Vector3(_smoothed_x, final_y, final_z) + speed_jitter + impact_offset
	global_position.y = maxf(min_height_above_road, global_position.y)

	# Smooth look-at ahead of the car for clear traffic visibility
	var desired_look := Vector3(
		car_pos.x * 0.92,
		car_pos.y + look_height,
		car_pos.z - look_ahead_distance
	)
	_smoothed_look = _smoothed_look.lerp(desired_look, 1.0 - exp(-look_follow_speed * delta))
	look_at(_smoothed_look, Vector3.UP)

	# Subtle camera bank roll during cornering
	var target_roll: float = deg_to_rad(-_target.current_steer * max_roll_deg) if _target.is_driving else 0.0
	_smoothed_roll = lerpf(_smoothed_roll, target_roll, 1.0 - exp(-8.0 * delta))
	rotation.z += _smoothed_roll

	# Smooth speed-reactive FOV (plus nitro boost surge)
	var target_fov: float = fov_base
	if speed_fx_enabled:
		var nitro_extra: float = 7.5 if (_target.is_driving and _target.is_nitro_active) else 0.0
		target_fov = lerpf(fov_base, fov_max, speed_norm) + nitro_extra
	elif _target.is_driving and _target.is_nitro_active:
		target_fov = fov_base + 3.0
	if _target.is_crashed:
		target_fov = fov_base - 4.0
	fov = lerpf(fov, target_fov, 1.0 - exp(-6.0 * delta))
