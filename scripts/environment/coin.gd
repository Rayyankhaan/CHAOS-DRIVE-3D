class_name CoinPickup
extends Area3D

## Pooled 3D golden coin with embossed central lightning bolt,
## smooth rotation/floating animation, and duplicate-collection guard.

signal collected(coin: CoinPickup, world_position: Vector3)

static var _shared_built: bool = false
static var _disc_mesh: ArrayMesh
static var _bolt_mesh: ArrayMesh
static var _gold_mat: StandardMaterial3D
static var _bolt_mat: StandardMaterial3D

var is_active: bool = false
var _is_collected: bool = false
var _base_y: float = 0.95
var _phase: float = 0.0

@onready var _collision_shape: CollisionShape3D = $CollisionShape3D
@onready var _visual_pivot: Node3D = $VisualPivot
@onready var _disc_inst: MeshInstance3D = $VisualPivot/DiscMesh
@onready var _bolt_inst: MeshInstance3D = $VisualPivot/BoltMesh


static func _ensure_shared_meshes() -> void:
	if _shared_built:
		return
	_shared_built = true

	# Outer beveled coin disc + raised edge rim
	var disc_st := SurfaceTool.new()
	disc_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var core := CylinderMesh.new()
	core.top_radius = 0.44
	core.bottom_radius = 0.44
	core.height = 0.10
	core.radial_segments = 24
	disc_st.append_from(core, 0, Transform3D(Basis.from_euler(Vector3(PI * 0.5, 0.0, 0.0)), Vector3.ZERO))

	var rim := TorusMesh.new()
	rim.inner_radius = 0.39
	rim.outer_radius = 0.48
	rim.rings = 24
	rim.ring_segments = 10
	disc_st.append_from(rim, 0, Transform3D(Basis.from_euler(Vector3(PI * 0.5, 0.0, 0.0)), Vector3.ZERO))

	disc_st.generate_normals()
	_disc_mesh = disc_st.commit()

	# Central stylized lightning bolt extruded across both faces
	var bolt_st := SurfaceTool.new()
	bolt_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var upper_arm := BoxMesh.new()
	upper_arm.size = Vector3(0.16, 0.28, 0.145)
	bolt_st.append_from(upper_arm, 0, Transform3D(Basis.from_euler(Vector3(0.0, 0.0, -0.45)), Vector3(0.04, 0.11, 0.0)))

	var mid_bar := BoxMesh.new()
	mid_bar.size = Vector3(0.26, 0.10, 0.145)
	bolt_st.append_from(mid_bar, 0, Transform3D(Basis.from_euler(Vector3(0.0, 0.0, 0.12)), Vector3(0.0, 0.0, 0.0)))

	var lower_arm := BoxMesh.new()
	lower_arm.size = Vector3(0.15, 0.28, 0.145)
	bolt_st.append_from(lower_arm, 0, Transform3D(Basis.from_euler(Vector3(0.0, 0.0, -0.45)), Vector3(-0.04, -0.11, 0.0)))

	bolt_st.generate_normals()
	_bolt_mesh = bolt_st.commit()

	_gold_mat = StandardMaterial3D.new()
	_gold_mat.albedo_color = Color(1.0, 0.78, 0.14)
	_gold_mat.metallic = 0.88
	_gold_mat.roughness = 0.18
	_gold_mat.emission_enabled = true
	_gold_mat.emission = Color(0.95, 0.70, 0.10)
	_gold_mat.emission_energy_multiplier = 0.42

	_bolt_mat = StandardMaterial3D.new()
	_bolt_mat.albedo_color = Color(1.0, 0.96, 0.65)
	_bolt_mat.metallic = 0.55
	_bolt_mat.roughness = 0.12
	_bolt_mat.emission_enabled = true
	_bolt_mat.emission = Color(1.0, 0.92, 0.40)
	_bolt_mat.emission_energy_multiplier = 1.45


func _ready() -> void:
	_ensure_shared_meshes()
	_disc_inst.mesh = _disc_mesh
	_disc_inst.material_override = _gold_mat
	_bolt_inst.mesh = _bolt_mesh
	_bolt_inst.material_override = _bolt_mat
	body_entered.connect(_on_body_entered)
	set_active(false)


func spawn_at(pos: Vector3, phase_offset: float = 0.0) -> void:
	_base_y = pos.y
	_phase = phase_offset
	_is_collected = false
	global_position = pos
	_visual_pivot.position = Vector3.ZERO
	_visual_pivot.rotation.y = phase_offset
	set_active(true)


func set_active(active: bool) -> void:
	is_active = active
	visible = active
	_collision_shape.set_deferred("disabled", not active)
	set_process(active)
	if not active:
		global_position = Vector3(0.0, -60.0, 220.0)


func _process(delta: float) -> void:
	if not is_active:
		return
	_phase += delta * 3.8
	_visual_pivot.rotate_y(delta * 2.6)
	_visual_pivot.position.y = sin(_phase) * 0.12


func _on_body_entered(body: Node3D) -> void:
	if not is_active or _is_collected:
		return
	if body.is_in_group("player"):
		_is_collected = true
		var hit_pos: Vector3 = global_position
		set_active(false)
		collected.emit(self, hit_pos)
