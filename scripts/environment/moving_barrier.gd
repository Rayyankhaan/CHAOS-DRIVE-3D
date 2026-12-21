class_name MovingBarrier
extends Area3D

## Pooled dynamic oscillating road barrier / neon gate sweeping smoothly
## across 2 lanes while always leaving at least 1 lane clear.

static var _shared_built: bool = false
static var _beam_mesh: BoxMesh
static var _base_mesh: BoxMesh
static var _neon_mat: StandardMaterial3D
static var _base_mat: StandardMaterial3D

var is_active: bool = false
var _center_x: float = -1.7
var _amplitude: float = 1.7
var _phase: float = 0.0
var _speed: float = 2.1
var _triggered: bool = false

@onready var _col_shape: CollisionShape3D = $CollisionShape3D
@onready var _beam_mi: MeshInstance3D = $VisualRoot/BeamMesh
@onready var _base_mi: MeshInstance3D = $VisualRoot/BaseMesh


static func _ensure_meshes() -> void:
	if _shared_built:
		return
	_shared_built = true

	_beam_mesh = BoxMesh.new()
	_beam_mesh.size = Vector3(2.8, 0.95, 0.45)
	_base_mesh = BoxMesh.new()
	_base_mesh.size = Vector3(3.0, 0.35, 0.75)

	_neon_mat = StandardMaterial3D.new()
	_neon_mat.albedo_color = Color(1.0, 0.22, 0.45)
	_neon_mat.emission_enabled = true
	_neon_mat.emission = Color(1.0, 0.16, 0.42)
	_neon_mat.emission_energy_multiplier = 2.2

	_base_mat = StandardMaterial3D.new()
	_base_mat.albedo_color = Color(0.14, 0.16, 0.22)
	_base_mat.metallic = 0.45
	_base_mat.roughness = 0.45


func _ready() -> void:
	_ensure_meshes()
	_beam_mi.mesh = _beam_mesh
	_beam_mi.material_override = _neon_mat
	_base_mi.mesh = _base_mesh
	_base_mi.material_override = _base_mat
	body_entered.connect(_on_body_entered)
	set_active(false)


func spawn_gate(sweep_left_side: bool, z_pos: float, speed_val: float = 2.1) -> void:
	# Sweep either lanes 0..1 (center -1.7) or lanes 1..2 (center +1.7), leaving 1 lane fully safe
	_center_x = -1.7 if sweep_left_side else 1.7
	_amplitude = 1.7
	_speed = speed_val
	_phase = randf_range(0.0, TAU)
	_triggered = false
	global_position = Vector3(_center_x + sin(_phase) * _amplitude, 0.0, z_pos)
	set_active(true)


func set_active(active: bool) -> void:
	is_active = active
	visible = active
	_col_shape.set_deferred("disabled", not active)
	set_process(active)
	if not active:
		global_position = Vector3(0.0, -55.0, 220.0)


func _process(delta: float) -> void:
	if not is_active:
		return
	_phase += delta * _speed
	global_position.x = _center_x + sin(_phase) * _amplitude


func _on_body_entered(body: Node3D) -> void:
	if not is_active or _triggered:
		return
	if body.is_in_group("player"):
		var player := body as PlayerCar
		if player == null or player.global_position.y > 1.45:
			return
		_triggered = true
		player.handle_solid_obstacle_hit(global_position, self)
