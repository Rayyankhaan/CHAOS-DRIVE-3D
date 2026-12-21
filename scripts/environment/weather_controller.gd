class_name WeatherController
extends Node3D

## Lightweight mobile-optimized environmental weather controller supporting
## Clear, Rain, Sandstorm, Snowfall, and Fog with dynamic sky/fog transitions.

enum WeatherType {
	CLEAR,
	RAIN,
	SANDSTORM,
	SNOWFALL,
	FOG,
}

const RAIN_BASE_AMOUNT: int = 75
const SNOW_BASE_AMOUNT: int = 70
const SAND_BASE_AMOUNT: int = 65

var current_weather: int = WeatherType.CLEAR
var _env_id: String = "metro_rush"
var _player: Node3D = null
var _world_env: WorldEnvironment = null
var _sun_light: DirectionalLight3D = null
var _road_manager: RoadManager = null
var _audio_manager: AudioManager = null

var _rain_particles: CPUParticles3D
var _snow_particles: CPUParticles3D
var _sand_particles: CPUParticles3D

var _base_fog_density: float = 0.003
var _target_fog_density: float = 0.003
var _desert_cycle_timer: float = 16.0
var _desert_storm_active: bool = false
var _graphics_quality: int = 2


func set_graphics_quality(quality: int) -> void:
	_graphics_quality = clampi(quality, 0, 2)
	if _sun_light != null:
		_sun_light.shadow_enabled = (_graphics_quality >= 1)
		_sun_light.directional_shadow_max_distance = 55.0 if _graphics_quality == 0 else (70.0 if _graphics_quality == 1 else 95.0)
	if _world_env != null and _world_env.environment != null:
		_world_env.environment.glow_enabled = (_graphics_quality >= 2)
		_world_env.environment.glow_intensity = 0.42
	var vp: Viewport = get_viewport()
	if vp != null:
		match _graphics_quality:
			0:
				vp.msaa_3d = Viewport.MSAA_DISABLED
			_:
				vp.msaa_3d = Viewport.MSAA_2X
	var ratio: float = 0.42 if _graphics_quality == 0 else (0.72 if _graphics_quality == 1 else 1.0)
	if _rain_particles != null:
		var target_rain: int = maxi(8, int(roundf(float(RAIN_BASE_AMOUNT) * ratio)))
		if _rain_particles.amount != target_rain:
			_rain_particles.amount = target_rain
	if _snow_particles != null:
		var target_snow: int = maxi(8, int(roundf(float(SNOW_BASE_AMOUNT) * ratio)))
		if _snow_particles.amount != target_snow:
			_snow_particles.amount = target_snow
	if _sand_particles != null:
		var target_sand: int = maxi(8, int(roundf(float(SAND_BASE_AMOUNT) * ratio)))
		if _sand_particles.amount != target_sand:
			_sand_particles.amount = target_sand


func initialize(
		player: Node3D,
		world_env: WorldEnvironment,
		sun_light: DirectionalLight3D,
		road_mgr: RoadManager,
		audio_mgr: AudioManager
) -> void:
	_player = player
	_world_env = world_env
	_sun_light = sun_light
	_road_manager = road_mgr
	_audio_manager = audio_mgr
	_build_emitters()


func _build_emitters() -> void:
	if _rain_particles != null:
		return

	# Rain streaks (lightweight stretched boxes, 75 particles)
	var rain_mesh := BoxMesh.new()
	rain_mesh.size = Vector3(0.035, 1.35, 0.035)
	var rain_mat := StandardMaterial3D.new()
	rain_mat.albedo_color = Color(0.68, 0.88, 1.0, 0.52)
	rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rain_particles = _make_emitter(RAIN_BASE_AMOUNT, 0.55, rain_mesh, rain_mat, Vector3(0.0, -24.0, 4.0), Vector3(16.0, 1.0, 22.0))

	# Snowflakes (lightweight quads/spheres, 70 particles)
	var snow_mesh := BoxMesh.new()
	snow_mesh.size = Vector3(0.14, 0.14, 0.14)
	var snow_mat := StandardMaterial3D.new()
	snow_mat.albedo_color = Color(0.95, 0.98, 1.0, 0.85)
	snow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	snow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_snow_particles = _make_emitter(SNOW_BASE_AMOUNT, 1.45, snow_mesh, snow_mat, Vector3(-1.2, -5.5, 2.5), Vector3(18.0, 2.0, 24.0))

	# Sandstorm dust streaks (65 particles sweeping horizontally)
	var sand_mesh := BoxMesh.new()
	sand_mesh.size = Vector3(0.65, 0.10, 0.10)
	var sand_mat := StandardMaterial3D.new()
	sand_mat.albedo_color = Color(0.94, 0.72, 0.42, 0.44)
	sand_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sand_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sand_particles = _make_emitter(SAND_BASE_AMOUNT, 0.85, sand_mesh, sand_mat, Vector3(14.0, -1.5, 2.0), Vector3(16.0, 5.0, 24.0))


func _make_emitter(
		amount_val: int,
		life: float,
		mesh_res: Mesh,
		mat: Material,
		vel_dir: Vector3,
		box_extents: Vector3
) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = amount_val
	p.lifetime = life
	p.local_coords = false
	p.mesh = mesh_res
	p.material_override = mat
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box_extents
	p.direction = vel_dir.normalized()
	p.spread = 12.0
	p.initial_velocity_min = vel_dir.length() * 0.85
	p.initial_velocity_max = vel_dir.length() * 1.15
	p.gravity = Vector3.ZERO
	p.position = Vector3(0.0, 8.0, -18.0)
	add_child(p)
	return p


func apply_environment(env_id: String) -> void:
	_env_id = env_id
	var spec: Dictionary = EnvironmentCatalog.get_spec(env_id)

	if _world_env != null and _world_env.environment != null:
		var env: Environment = _world_env.environment
		var sky: Sky = env.sky
		if sky != null and sky.sky_material is ProceduralSkyMaterial:
			var psm := sky.sky_material as ProceduralSkyMaterial
			psm.sky_top_color = spec["sky_top"]
			psm.sky_horizon_color = spec["sky_horizon"]
			psm.ground_horizon_color = spec["ground_horizon"]
		env.fog_light_color = spec["fog_color"]
		env.ambient_light_sky_contribution = float(spec["ambient_energy"])
		_base_fog_density = float(spec["fog_density"])

	if _sun_light != null:
		_sun_light.light_color = spec["light_color"]
		_sun_light.light_energy = float(spec["light_energy"])

	_desert_storm_active = false
	_desert_cycle_timer = 14.0
	set_graphics_quality(_graphics_quality)

	var weather_name: String = str(spec["weather"])
	match weather_name:
		"rain":
			set_weather(WeatherType.RAIN)
		"sandstorm":
			set_weather(WeatherType.CLEAR) # Starts clear then cycles sandstorms!
		"snowfall":
			set_weather(WeatherType.SNOWFALL)
		"fog":
			set_weather(WeatherType.FOG)
		_:
			set_weather(WeatherType.CLEAR)


func set_weather(weather_type: int) -> void:
	current_weather = weather_type
	if _rain_particles != null:
		_rain_particles.emitting = (weather_type == WeatherType.RAIN)
	if _snow_particles != null:
		_snow_particles.emitting = (weather_type == WeatherType.SNOWFALL)
	if _sand_particles != null:
		_sand_particles.emitting = (weather_type == WeatherType.SANDSTORM)

	if _road_manager != null:
		_road_manager.set_wet_road(weather_type == WeatherType.RAIN)

	match weather_type:
		WeatherType.CLEAR:
			_target_fog_density = _base_fog_density
			if _audio_manager != null:
				_audio_manager.set_weather_ambient_intensity(0.35)
		WeatherType.RAIN:
			_target_fog_density = _base_fog_density * 1.15
			if _audio_manager != null:
				_audio_manager.set_weather_ambient_intensity(0.75)
		WeatherType.SANDSTORM:
			_target_fog_density = _base_fog_density * 1.85
			if _audio_manager != null:
				_audio_manager.set_weather_ambient_intensity(0.95)
		WeatherType.SNOWFALL:
			_target_fog_density = _base_fog_density * 1.30
			if _audio_manager != null:
				_audio_manager.set_weather_ambient_intensity(0.80)
		WeatherType.FOG:
			_target_fog_density = _base_fog_density * 1.45
			if _audio_manager != null:
				_audio_manager.set_weather_ambient_intensity(0.50)


func _process(delta: float) -> void:
	if _player != null:
		global_position = Vector3(_player.global_position.x * 0.5, 0.0, _player.global_position.z)

	if _world_env != null and _world_env.environment != null:
		_world_env.environment.fog_density = lerpf(_world_env.environment.fog_density, _target_fog_density, delta * 1.5)

	if _env_id == "desert_fury":
		_desert_cycle_timer -= delta
		if _desert_cycle_timer <= 0.0:
			_desert_storm_active = not _desert_storm_active
			set_weather(WeatherType.SANDSTORM if _desert_storm_active else WeatherType.CLEAR)
			_desert_cycle_timer = 11.0 if _desert_storm_active else 16.0
