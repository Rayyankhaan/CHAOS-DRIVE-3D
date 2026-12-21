class_name ObstacleItem
extends Area3D

## Pooled procedural road obstacle supporting 5 archetypes:
## Cones, Construction Barricade, Broken-Down Vehicle, Roadblock, and Stunt Ramp.

enum ObstacleKind {
	CONES,
	BARRICADE,
	BROKEN_CAR,
	ROADBLOCK,
	RAMP,
}

static var _meshes_built: bool = false
static var _shapes: Dictionary = {}
static var _primary_meshes: Dictionary = {}
static var _accent_meshes: Dictionary = {}
static var _dark_meshes: Dictionary = {}
static var _mats: Dictionary = {}

var obstacle_kind: int = ObstacleKind.CONES
var lane_index: int = 1
var half_length: float = 1.2
var is_active: bool = false

var _triggered: bool = false
var _blink_phase: float = 0.0

@onready var _collision_shape: CollisionShape3D = $CollisionShape3D
@onready var _visual_root: Node3D = $VisualRoot
@onready var _primary_mesh: MeshInstance3D = $VisualRoot/PrimaryMesh
@onready var _accent_mesh: MeshInstance3D = $VisualRoot/AccentMesh
@onready var _dark_mesh: MeshInstance3D = $VisualRoot/DarkMesh


static func _ensure_shared_assets() -> void:
	if _meshes_built:
		return
	_meshes_built = true

	# Materials
	_mats["cone_orange"] = _make_mat(Color(0.98, 0.36, 0.06), 0.45, 0.0, Color.BLACK, 0.0)
	_mats["white_stripe"] = _make_mat(Color(0.95, 0.96, 0.98), 0.50, 0.0, Color.BLACK, 0.0)
	_mats["dark_steel"] = _make_mat(Color(0.14, 0.16, 0.20), 0.55, 0.45, Color.BLACK, 0.0)
	_mats["amber_beacon"] = _make_mat(Color(1.0, 0.65, 0.08), 0.2, 0.0, Color(1.0, 0.62, 0.06), 2.4)
	_mats["red_beacon"] = _make_mat(Color(1.0, 0.15, 0.12), 0.2, 0.0, Color(1.0, 0.12, 0.10), 2.6)
	_mats["concrete"] = load("res://assets/materials/concrete_barrier.tres")
	_mats["desert_rock"] = _make_mat(Color(0.68, 0.36, 0.22), 0.90, 0.0, Color.BLACK, 0.0)
	_mats["coastal_coral"] = _make_mat(Color(0.95, 0.38, 0.34), 0.45, 0.0, Color.BLACK, 0.0)
	_mats["ice_block"] = _make_mat(Color(0.55, 0.85, 0.96), 0.22, 0.15, Color(0.25, 0.65, 0.95), 0.3)
	_mats["neon_cyan"] = _make_mat(Color(0.20, 0.90, 1.0), 0.20, 0.20, Color(0.20, 0.90, 1.0), 2.0)
	_mats["broken_paint"] = _make_mat(Color(0.36, 0.42, 0.48), 0.68, 0.15, Color.BLACK, 0.0)
	_mats["ramp_deck"] = _make_mat(Color(0.18, 0.22, 0.28), 0.40, 0.35, Color.BLACK, 0.0)
	_mats["ramp_chevron"] = _make_mat(Color(0.98, 0.80, 0.12), 0.25, 0.1, Color(0.98, 0.78, 0.14), 1.4)

	_build_cones_meshes()
	_build_barricade_meshes()
	_build_broken_car_meshes()
	_build_roadblock_meshes()
	_build_ramp_meshes()

	_shapes[ObstacleKind.CONES] = _make_box_shape(Vector3(2.1, 0.85, 1.3))
	_shapes[ObstacleKind.BARRICADE] = _make_box_shape(Vector3(2.3, 1.25, 0.85))
	_shapes[ObstacleKind.BROKEN_CAR] = _make_box_shape(Vector3(1.86, 1.25, 4.10))
	_shapes[ObstacleKind.ROADBLOCK] = _make_box_shape(Vector3(2.55, 1.55, 1.25))
	_shapes[ObstacleKind.RAMP] = _make_box_shape(Vector3(2.35, 1.05, 4.80))


static func _make_mat(col: Color, rough: float, metal: float, em_col: Color, em_energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if em_energy > 0.0:
		m.emission_enabled = true
		m.emission = em_col
		m.emission_energy_multiplier = em_energy
	return m


static func _make_box_shape(sz: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = sz
	return b


static func _build_cones_meshes() -> void:
	var p_st := SurfaceTool.new()
	p_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a_st := SurfaceTool.new()
	a_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var d_st := SurfaceTool.new()
	d_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for cx in [-0.75, 0.0, 0.75]:
		var cz: float = -0.25 if is_zero_approx(cx) else 0.15
		_append_cyl(p_st, Vector3(cx, 0.36, cz), 0.06, 0.21, 0.68, 12)
		_append_cyl(a_st, Vector3(cx, 0.40, cz), 0.105, 0.145, 0.18, 12)
		_append_box(d_st, Vector3(cx, 0.03, cz), Vector3(0.46, 0.06, 0.46), Vector3.ZERO)

	p_st.generate_normals()
	a_st.generate_normals()
	d_st.generate_normals()
	_primary_meshes[ObstacleKind.CONES] = p_st.commit()
	_accent_meshes[ObstacleKind.CONES] = a_st.commit()
	_dark_meshes[ObstacleKind.CONES] = d_st.commit()


static func _build_barricade_meshes() -> void:
	var p_st := SurfaceTool.new()
	p_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a_st := SurfaceTool.new()
	a_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var d_st := SurfaceTool.new()
	d_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Upper and lower horizontal striped planks + side beacons
	_append_box(p_st, Vector3(0.0, 0.92, 0.0), Vector3(2.35, 0.28, 0.14), Vector3.ZERO)
	_append_box(p_st, Vector3(0.0, 0.48, 0.0), Vector3(2.35, 0.24, 0.14), Vector3.ZERO)
	for sx in [-0.82, -0.28, 0.28, 0.82]:
		_append_box(a_st, Vector3(sx, 0.92, 0.0), Vector3(0.24, 0.29, 0.15), Vector3.ZERO)
		_append_box(a_st, Vector3(sx, 0.48, 0.0), Vector3(0.24, 0.25, 0.15), Vector3.ZERO)
	# Steel A-frame legs
	for lx in [-0.95, 0.95]:
		_append_box(d_st, Vector3(lx, 0.52, -0.18), Vector3(0.10, 1.08, 0.10), Vector3(0.26, 0.0, 0.0))
		_append_box(d_st, Vector3(lx, 0.52, 0.18), Vector3(0.10, 1.08, 0.10), Vector3(-0.26, 0.0, 0.0))
	# Flashing warning beacons
	_append_cyl(a_st, Vector3(-0.95, 1.15, 0.0), 0.08, 0.08, 0.14, 10)
	_append_cyl(a_st, Vector3(0.95, 1.15, 0.0), 0.08, 0.08, 0.14, 10)

	p_st.generate_normals()
	a_st.generate_normals()
	d_st.generate_normals()
	_primary_meshes[ObstacleKind.BARRICADE] = p_st.commit()
	_accent_meshes[ObstacleKind.BARRICADE] = a_st.commit()
	_dark_meshes[ObstacleKind.BARRICADE] = d_st.commit()


static func _build_broken_car_meshes() -> void:
	# Reuse sleek procedural sedan silhouette + popped hood & blinking hazard lights
	var meshes: Dictionary = ProceduralVehicleMeshes.get_vehicle_meshes(
		ProceduralVehicleMeshes.VehicleKind.SEDAN
	)
	_primary_meshes[ObstacleKind.BROKEN_CAR] = meshes["body"]

	var a_st := SurfaceTool.new()
	a_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for hx in [-0.72, 0.72]:
		_append_box(a_st, Vector3(hx, 0.74, 2.15), Vector3(0.28, 0.12, 0.10), Vector3.ZERO)
		_append_box(a_st, Vector3(hx, 0.62, -2.14), Vector3(0.24, 0.10, 0.10), Vector3.ZERO)
	a_st.generate_normals()
	_accent_meshes[ObstacleKind.BROKEN_CAR] = a_st.commit()

	var d_st := SurfaceTool.new()
	d_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	d_st.append_from(meshes["trim"], 0, Transform3D.IDENTITY)
	d_st.append_from(meshes["glass"], 0, Transform3D.IDENTITY)
	# Popped hood warning + wheels
	_append_box(d_st, Vector3(0.0, 0.92, -1.48), Vector3(1.42, 0.06, 0.92), Vector3(0.32, 0.0, 0.0))
	for wp in [Vector3(-0.78, 0.34, -1.40), Vector3(0.78, 0.34, -1.40), Vector3(-0.78, 0.34, 1.24), Vector3(0.78, 0.34, 1.24)]:
		d_st.append_from(meshes["tire"], 0, Transform3D(Basis.IDENTITY, wp))
	d_st.generate_normals()
	_dark_meshes[ObstacleKind.BROKEN_CAR] = d_st.commit()


static func _build_roadblock_meshes() -> void:
	var p_st := SurfaceTool.new()
	p_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a_st := SurfaceTool.new()
	a_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var d_st := SurfaceTool.new()
	d_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Heavy Jersey barrier core
	_append_box(p_st, Vector3(0.0, 0.36, 0.0), Vector3(2.60, 0.72, 0.78), Vector3.ZERO)
	_append_box(p_st, Vector3(0.0, 0.88, 0.0), Vector3(2.50, 0.36, 0.42), Vector3.ZERO)
	# Steel stop sign frame & crossbeam
	_append_box(d_st, Vector3(-0.98, 1.28, 0.0), Vector3(0.10, 0.60, 0.10), Vector3.ZERO)
	_append_box(d_st, Vector3(0.98, 1.28, 0.0), Vector3(0.10, 0.60, 0.10), Vector3.ZERO)
	_append_box(d_st, Vector3(0.0, 1.38, 0.0), Vector3(2.28, 0.32, 0.12), Vector3.ZERO)
	# Red warning beacons
	for rx in [-1.05, 0.0, 1.05]:
		_append_cyl(a_st, Vector3(rx, 1.62, 0.0), 0.10, 0.10, 0.14, 10)

	p_st.generate_normals()
	a_st.generate_normals()
	d_st.generate_normals()
	_primary_meshes[ObstacleKind.ROADBLOCK] = p_st.commit()
	_accent_meshes[ObstacleKind.ROADBLOCK] = a_st.commit()
	_dark_meshes[ObstacleKind.ROADBLOCK] = d_st.commit()


static func _build_ramp_meshes() -> void:
	# Sloped wedge rising from z=+2.4 (y=0) to z=-2.4 (y=1.08)
	var p_st := SurfaceTool.new()
	p_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hw: float = 1.18
	var z_b: float = 2.40
	var z_f: float = -2.40
	var h: float = 1.08

	var bl := Vector3(-hw, 0.0, z_b)
	var br := Vector3(hw, 0.0, z_b)
	var fl_b := Vector3(-hw, 0.0, z_f)
	var fr_b := Vector3(hw, 0.0, z_f)
	var fl_t := Vector3(-hw, h, z_f)
	var fr_t := Vector3(hw, h, z_f)

	# Sloped top deck (clockwise viewed from above/back)
	_add_tri(p_st, fl_t, fr_t, br)
	_add_tri(p_st, fl_t, br, bl)
	# Front vertical face (-Z)
	_add_tri(p_st, fr_b, fr_t, fl_t)
	_add_tri(p_st, fr_b, fl_t, fl_b)
	# Left side (-X)
	_add_tri(p_st, fl_t, bl, fl_b)
	# Right side (+X)
	_add_tri(p_st, br, fr_t, fr_b)

	p_st.generate_normals()
	_primary_meshes[ObstacleKind.RAMP] = p_st.commit()

	# Bright glowing chevron stripes & side guide rails
	var a_st := SurfaceTool.new()
	a_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(4):
		var t: float = 0.22 + float(i) * 0.22
		var cz: float = lerpf(z_b, z_f, t)
		var cy: float = lerpf(0.0, h, t) + 0.02
		_append_box(a_st, Vector3(-0.34, cy, cz), Vector3(0.74, 0.03, 0.22), Vector3(0.22, -0.45, 0.0))
		_append_box(a_st, Vector3(0.34, cy, cz), Vector3(0.74, 0.03, 0.22), Vector3(0.22, 0.45, 0.0))
	a_st.generate_normals()
	_accent_meshes[ObstacleKind.RAMP] = a_st.commit()

	var d_st := SurfaceTool.new()
	d_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx in [-hw + 0.06, hw - 0.06]:
		_append_box(d_st, Vector3(sx, h * 0.5 + 0.04, 0.0), Vector3(0.10, 0.12, 4.82), Vector3(0.221, 0.0, 0.0))
	d_st.generate_normals()
	_dark_meshes[ObstacleKind.RAMP] = d_st.commit()


static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func _append_box(st: SurfaceTool, center: Vector3, sz: Vector3, rot: Vector3) -> void:
	var bm := BoxMesh.new()
	bm.size = sz
	st.append_from(bm, 0, Transform3D(Basis.from_euler(rot), center))


static func _append_cyl(st: SurfaceTool, center: Vector3, rt: float, rb: float, h: float, segs: int) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = segs
	st.append_from(cm, 0, Transform3D(Basis.IDENTITY, center))


func _ready() -> void:
	_ensure_shared_assets()
	body_entered.connect(_on_body_entered)
	set_active(false)


func configure_and_spawn(kind: int, lane: int, spawn_pos: Vector3, env_id: String = "metro_rush") -> void:
	obstacle_kind = kind
	lane_index = lane
	_triggered = false
	_blink_phase = randf_range(0.0, TAU)

	_primary_mesh.mesh = _primary_meshes[kind]
	_accent_mesh.mesh = _accent_meshes[kind]
	_dark_mesh.mesh = _dark_meshes[kind]
	_collision_shape.shape = _shapes[kind]
	_visual_root.visible = true
	_visual_root.rotation = Vector3.ZERO
	_visual_root.position = Vector3.ZERO

	match kind:
		ObstacleKind.CONES:
			half_length = 0.75
			_collision_shape.position = Vector3(0.0, 0.42, 0.0)
			_primary_mesh.material_override = _mats["coastal_coral"] if env_id == "coastal_chaos" else _mats["cone_orange"]
			_accent_mesh.material_override = _mats["neon_cyan"] if env_id == "neon_district" else _mats["white_stripe"]
			_dark_mesh.material_override = _mats["dark_steel"]
		ObstacleKind.BARRICADE:
			half_length = 0.55
			_collision_shape.position = Vector3(0.0, 0.62, 0.0)
			_primary_mesh.material_override = _mats["coastal_coral"] if env_id == "coastal_chaos" else _mats["cone_orange"]
			_accent_mesh.material_override = _mats["neon_cyan"] if env_id == "neon_district" else _mats["white_stripe"]
			_dark_mesh.material_override = _mats["dark_steel"]
		ObstacleKind.BROKEN_CAR:
			half_length = 2.15
			_collision_shape.position = Vector3(0.0, 0.72, 0.0)
			_primary_mesh.material_override = _mats["broken_paint"]
			_accent_mesh.material_override = _mats["amber_beacon"]
			_dark_mesh.material_override = _mats["dark_steel"]
		ObstacleKind.ROADBLOCK:
			half_length = 0.75
			_collision_shape.position = Vector3(0.0, 0.78, 0.0)
			if env_id == "desert_fury":
				_primary_mesh.material_override = _mats["desert_rock"]
			elif env_id == "frozen_pass":
				_primary_mesh.material_override = _mats["ice_block"]
			else:
				_primary_mesh.material_override = _mats["concrete"]
			_accent_mesh.material_override = _mats["neon_cyan"] if env_id == "neon_district" else _mats["red_beacon"]
			_dark_mesh.material_override = _mats["dark_steel"]
		ObstacleKind.RAMP:
			half_length = 2.50
			_collision_shape.position = Vector3(0.0, 0.55, 0.0)
			_primary_mesh.material_override = _mats["ramp_deck"]
			_accent_mesh.material_override = _mats["neon_cyan"] if env_id == "neon_district" else _mats["ramp_chevron"]
			_dark_mesh.material_override = _mats["dark_steel"]

	global_position = spawn_pos
	set_active(true)


func set_active(active: bool) -> void:
	is_active = active
	visible = active
	_collision_shape.set_deferred("disabled", not active)
	set_process(active)
	if not active:
		global_position = Vector3(0.0, -55.0, 220.0)


func _process(delta: float) -> void:
	if not is_active:
		return
	if obstacle_kind == ObstacleKind.BROKEN_CAR or obstacle_kind == ObstacleKind.ROADBLOCK:
		_blink_phase += delta * 7.0
		_accent_mesh.visible = sin(_blink_phase) > 0.0
	else:
		_accent_mesh.visible = true


func _on_body_entered(body: Node3D) -> void:
	if not is_active or _triggered:
		return
	if not body.is_in_group("player"):
		return

	var player := body as PlayerCar
	if player == null:
		return

	if obstacle_kind == ObstacleKind.RAMP:
		_triggered = true
		player.trigger_ramp_jump()
	elif player.global_position.y > 1.45:
		return
	elif obstacle_kind == ObstacleKind.CONES:
		_triggered = true
		_visual_root.visible = false
		player.handle_soft_obstacle_hit(global_position)
	else:
		_triggered = true
		player.handle_solid_obstacle_hit(global_position, self)
