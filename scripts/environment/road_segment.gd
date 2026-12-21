class_name RoadSegment
extends Node3D

## Modular 60m highway segment supporting all 5 worlds (Metro Rush, Neon District,
## Desert Fury, Frozen Pass, Coastal Chaos) using shared procedural meshes & materials.

const SEGMENT_LENGTH: float = 60.0
const LANE_X: Array[float] = [-3.4, 0.0, 3.4]

static var _shared_built: bool = false
static var _meshes: Dictionary = {}
static var _env_mats: Dictionary = {}

var _env_id: String = "metro_rush"

# Core structural meshes (materials swapped per environment)
var _road_mi: MeshInstance3D
var _shoulder_l_mi: MeshInstance3D
var _shoulder_r_mi: MeshInstance3D
var _ground_l_mi: MeshInstance3D
var _ground_r_mi: MeshInstance3D
var _ocean_r_mi: MeshInstance3D
var _ocean_under_mi: MeshInstance3D
var _edge_l_mi: MeshInstance3D
var _edge_r_mi: MeshInstance3D
var _amber_l_mi: MeshInstance3D
var _amber_r_mi: MeshInstance3D
var _dash_mis: Array[MeshInstance3D] = []
var _barrier_mis: Array[MeshInstance3D] = []
var _rail_mis: Array[MeshInstance3D] = []
var _post_mis: Array[MeshInstance3D] = []
var _pole_mis: Array[MeshInstance3D] = []
var _arm_mis: Array[MeshInstance3D] = []
var _lamp_mis: Array[MeshInstance3D] = []

# Scenery & world-specific prop containers
var _city_slots: Array[Dictionary] = []
var _prop_slots_l: Array[MeshInstance3D] = []
var _prop_slots_r: Array[MeshInstance3D] = []
var _palm_slots: Array[Node3D] = []

var _metro_gantry_root: Node3D
var _neon_tunnel_root: Node3D
var _canyon_walls_root: Node3D
var _snow_tunnel_root: Node3D
var _coastal_bridge_root: Node3D
var _ice_patch_area: Area3D
var _ice_patch_shape: CollisionShape3D
var _ice_patch_mi: MeshInstance3D
var _ice_triggered: bool = false


static func _ensure_shared_resources() -> void:
	if _shared_built:
		return
	_shared_built = true

	_meshes["road"] = _box(Vector3(10.4, 0.2, SEGMENT_LENGTH))
	_meshes["shoulder"] = _box(Vector3(1.55, 0.2, SEGMENT_LENGTH))
	_meshes["ground_half"] = _box(Vector3(114.0, 0.2, SEGMENT_LENGTH))
	_meshes["ocean_under"] = _box(Vector3(240.0, 0.16, SEGMENT_LENGTH))
	_meshes["edge_line"] = _box(Vector3(0.16, 0.015, SEGMENT_LENGTH))
	_meshes["dash_line"] = _box(Vector3(0.16, 0.015, 6.2))
	_meshes["barrier"] = _box(Vector3(0.55, 1.05, SEGMENT_LENGTH))
	_meshes["guardrail"] = _box(Vector3(0.12, 0.34, SEGMENT_LENGTH))
	_meshes["post"] = _box(Vector3(0.14, 0.85, 0.14))
	_meshes["pole_vert"] = _cyl(0.085, 0.13, 7.4, 8)
	_meshes["pole_arm"] = _box(Vector3(2.4, 0.12, 0.14))
	_meshes["lamp_head"] = _box(Vector3(0.85, 0.10, 0.36))
	_meshes["unit_box"] = _box(Vector3(1.0, 1.0, 1.0))
	_meshes["window_band"] = _box(Vector3(1.03, 0.045, 1.03))
	_meshes["neon_strip"] = _box(Vector3(0.12, 0.96, 1.04))
	_meshes["bldg_tower"] = _build_building_mesh("tower")
	_meshes["bldg_stepped"] = _build_building_mesh("stepped")
	_meshes["bldg_wide"] = _build_building_mesh("wide")
	_meshes["bldg_shop"] = _build_building_mesh("shop")

	# Gantry
	_meshes["gantry_pillar"] = _box(Vector3(0.38, 6.4, 0.38))
	_meshes["gantry_beam"] = _box(Vector3(14.2, 0.42, 0.42))
	_meshes["gantry_sign"] = _box(Vector3(7.6, 1.35, 0.16))

	# Desert dunes, cactus, mountain peaks, pine, palm tree, bridge pylon, ice patch
	_meshes["dune"] = _build_dune_mesh()
	_meshes["mountain"] = _build_mountain_mesh()
	_meshes["pine_tree"] = _build_pine_mesh()
	_meshes["cactus"] = _build_cactus_mesh()
	_meshes["palm_trunk"] = _build_palm_trunk_mesh()
	_meshes["palm_crown"] = _build_palm_crown_mesh()
	_meshes["tunnel_wall"] = _box(Vector3(0.8, 6.8, SEGMENT_LENGTH))
	_meshes["tunnel_roof"] = _box(Vector3(15.6, 0.65, SEGMENT_LENGTH))
	_meshes["tunnel_rib"] = _box(Vector3(13.8, 0.24, 0.36))
	_meshes["bridge_pylon"] = _box(Vector3(1.1, 8.5, 1.6))
	_meshes["ice_patch"] = _box(Vector3(2.8, 0.03, 12.0))

	_build_all_env_materials()


static func _build_all_env_materials() -> void:
	# 1. Metro Rush (reuses Stage 1 .tres materials)
	_env_mats["metro_rush"] = {
		"road": (load("res://assets/materials/road_asphalt.tres") as StandardMaterial3D).duplicate(),
		"shoulder": load("res://assets/materials/road_shoulder.tres"),
		"ground": load("res://assets/materials/ground_metro.tres"),
		"edge": load("res://assets/materials/road_marking_white.tres"),
		"accent_line": load("res://assets/materials/road_marking_amber.tres"),
		"barrier": load("res://assets/materials/concrete_barrier.tres"),
		"rail": load("res://assets/materials/guardrail_metal.tres"),
		"lamp": load("res://assets/materials/streetlight_lamp.tres"),
		"buildings": [
			_mat(Color(0.20, 0.24, 0.32), 0.72, 0.15),
			_mat(Color(0.24, 0.28, 0.36), 0.72, 0.15),
			_mat(Color(0.17, 0.21, 0.29), 0.72, 0.15),
			_mat(Color(0.28, 0.31, 0.38), 0.72, 0.15),
		],
		"windows": [
			_emissive(Color(0.45, 0.85, 1.0), 1.35),
			_emissive(Color(1.0, 0.78, 0.42), 1.35),
			_emissive(Color(0.72, 0.92, 1.0), 1.35),
		],
		"gantry_sign": _emissive(Color(0.08, 0.50, 0.32), 0.55),
	}

	# 2. Neon District
	_env_mats["neon_district"] = {
		"road": _mat(Color(0.08, 0.09, 0.13), 0.24, 0.22),
		"shoulder": _mat(Color(0.11, 0.12, 0.18), 0.30, 0.20),
		"ground": _mat(Color(0.05, 0.05, 0.10), 0.85, 0.10),
		"edge": _emissive(Color(0.25, 0.92, 1.0), 1.8),
		"accent_line": _emissive(Color(0.95, 0.24, 0.88), 1.7),
		"barrier": _mat(Color(0.12, 0.13, 0.22), 0.42, 0.35),
		"rail": _emissive(Color(0.22, 0.82, 1.0), 0.85),
		"lamp": _emissive(Color(0.92, 0.30, 1.0), 2.8),
		"buildings": [
			_mat(Color(0.06, 0.07, 0.14), 0.48, 0.30),
			_mat(Color(0.08, 0.08, 0.18), 0.45, 0.35),
			_mat(Color(0.05, 0.09, 0.16), 0.50, 0.28),
		],
		"windows": [
			_emissive(Color(0.18, 0.92, 1.0), 2.4),
			_emissive(Color(0.98, 0.22, 0.84), 2.4),
			_emissive(Color(0.54, 0.36, 1.0), 2.2),
		],
		"tunnel_wall": _mat(Color(0.09, 0.10, 0.18), 0.40, 0.40),
		"tunnel_rib": _emissive(Color(0.20, 0.88, 1.0), 2.4),
	}

	# 3. Desert Fury
	_env_mats["desert_fury"] = {
		"road": _mat(Color(0.24, 0.21, 0.19), 0.92, 0.0),
		"shoulder": _mat(Color(0.68, 0.46, 0.27), 0.94, 0.0),
		"ground": _mat(Color(0.80, 0.55, 0.31), 0.96, 0.0),
		"edge": _mat(Color(0.96, 0.90, 0.72), 0.70, 0.0),
		"accent_line": _mat(Color(0.95, 0.62, 0.16), 0.65, 0.0),
		"barrier": _mat(Color(0.64, 0.42, 0.28), 0.88, 0.0),
		"rail": _mat(Color(0.52, 0.38, 0.28), 0.72, 0.25),
		"lamp": _emissive(Color(1.0, 0.78, 0.40), 2.0),
		"dune": _mat(Color(0.84, 0.58, 0.32), 0.95, 0.0),
		"canyon": _mat(Color(0.64, 0.31, 0.19), 0.90, 0.0),
		"cactus": _mat(Color(0.20, 0.46, 0.22), 0.85, 0.0),
	}

	# 4. Frozen Pass
	_env_mats["frozen_pass"] = {
		"road": _mat(Color(0.22, 0.26, 0.32), 0.68, 0.08),
		"shoulder": _mat(Color(0.88, 0.93, 0.98), 0.75, 0.0),
		"ground": _mat(Color(0.86, 0.92, 0.97), 0.82, 0.0),
		"edge": _mat(Color(0.96, 0.98, 1.0), 0.55, 0.0),
		"accent_line": _mat(Color(0.36, 0.82, 0.98), 0.45, 0.0),
		"barrier": _mat(Color(0.66, 0.82, 0.94), 0.42, 0.10),
		"rail": _mat(Color(0.76, 0.84, 0.90), 0.38, 0.45),
		"lamp": _emissive(Color(0.76, 0.94, 1.0), 2.4),
		"mountain": _mat(Color(0.46, 0.56, 0.68), 0.88, 0.05),
		"snow_cap": _mat(Color(0.92, 0.96, 1.0), 0.72, 0.0),
		"pine": _mat(Color(0.14, 0.32, 0.26), 0.85, 0.0),
		"tunnel_wall": _mat(Color(0.38, 0.46, 0.56), 0.82, 0.05),
		"tunnel_rib": _emissive(Color(0.55, 0.90, 1.0), 1.8),
		"ice_patch": _make_ice_mat(),
	}

	# 5. Coastal Chaos
	_env_mats["coastal_chaos"] = {
		"road": _mat(Color(0.18, 0.20, 0.24), 0.82, 0.05),
		"shoulder": _mat(Color(0.84, 0.74, 0.54), 0.88, 0.0),
		"ground": _mat(Color(0.72, 0.60, 0.42), 0.90, 0.0),
		"ocean": _make_ocean_mat(),
		"edge": _mat(Color(0.96, 0.96, 0.96), 0.60, 0.0),
		"accent_line": _mat(Color(0.98, 0.52, 0.36), 0.55, 0.0),
		"barrier": _mat(Color(0.78, 0.74, 0.68), 0.78, 0.0),
		"rail": _mat(Color(0.82, 0.84, 0.88), 0.35, 0.55),
		"lamp": _emissive(Color(1.0, 0.76, 0.52), 2.4),
		"cliff": _mat(Color(0.52, 0.44, 0.36), 0.90, 0.0),
		"palm_trunk": _mat(Color(0.46, 0.32, 0.20), 0.90, 0.0),
		"palm_crown": _mat(Color(0.18, 0.56, 0.24), 0.75, 0.0),
		"villa": _mat(Color(0.94, 0.88, 0.80), 0.72, 0.0),
		"villa_glow": _emissive(Color(1.0, 0.76, 0.42), 1.4),
	}


static func set_wet_road_surface(env_id: String, is_wet: bool) -> void:
	if not _env_mats.has(env_id):
		return
	var rmat := _env_mats[env_id].get("road") as StandardMaterial3D
	if rmat == null:
		return
	if env_id == "neon_district":
		rmat.roughness = 0.16 if is_wet else 0.28
		rmat.metallic = 0.28 if is_wet else 0.18
	elif env_id == "coastal_chaos":
		rmat.roughness = 0.28 if is_wet else 0.82
		rmat.metallic = 0.20 if is_wet else 0.05
	elif env_id == "metro_rush":
		rmat.roughness = 0.32 if is_wet else 0.90


static func _mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func _emissive(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.25
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m


static func _make_ice_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.92, 1.0, 0.72)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.25
	m.emission_enabled = true
	m.emission = Color(0.32, 0.82, 1.0)
	m.emission_energy_multiplier = 0.55
	return m


static func _make_ocean_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.06, 0.36, 0.52)
	m.roughness = 0.16
	m.metallic = 0.42
	m.clearcoat_enabled = true
	m.clearcoat = 0.85
	m.clearcoat_roughness = 0.12
	return m


static func _box(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b


static func _cyl(rt: float, rb: float, h: float, segs: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = segs
	return c


static func _build_dune_mesh() -> ArrayMesh:
	var pm := PrismMesh.new()
	pm.size = Vector3(1.0, 1.0, 1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(pm, 0, Transform3D.IDENTITY)
	st.generate_normals()
	return st.commit()


static func _build_mountain_mesh() -> ArrayMesh:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.72
	cm.height = 1.0
	cm.radial_segments = 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(cm, 0, Transform3D.IDENTITY)
	st.generate_normals()
	return st.commit()


static func _build_pine_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(3):
		var c := CylinderMesh.new()
		c.top_radius = 0.05
		c.bottom_radius = 1.6 - float(i) * 0.35
		c.height = 2.4
		c.radial_segments = 7
		st.append_from(c, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.0 + float(i) * 1.4, 0.0)))
	st.generate_normals()
	return st.commit()


static func _build_cactus_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk := _cyl(0.24, 0.28, 3.6, 8)
	st.append_from(trunk, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.8, 0.0)))
	var arm := _cyl(0.18, 0.18, 1.4, 7)
	st.append_from(arm, 0, Transform3D(Basis.from_euler(Vector3(0.0, 0.0, 0.7)), Vector3(0.55, 2.1, 0.0)))
	st.append_from(arm, 0, Transform3D(Basis.from_euler(Vector3(0.0, 0.0, -0.7)), Vector3(-0.55, 2.5, 0.0)))
	st.generate_normals()
	return st.commit()


static func _build_palm_trunk_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(4):
		var seg := _cyl(0.22 - float(i) * 0.025, 0.26 - float(i) * 0.025, 1.8, 7)
		var x_off: float = float(i) * 0.22
		var y_off: float = 0.85 + float(i) * 1.65
		st.append_from(seg, 0, Transform3D(Basis.from_euler(Vector3(0.0, 0.0, -0.14)), Vector3(x_off, y_off, 0.0)))
	st.generate_normals()
	return st.commit()


static func _build_palm_crown_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frond := _box(Vector3(2.8, 0.08, 0.55))
	for i in range(6):
		var ang: float = TAU * float(i) / 6.0
		var b := Basis.from_euler(Vector3(0.0, ang, -0.35))
		var pos := Vector3(0.75, 6.7, 0.0) + b * Vector3(1.2, 0.0, 0.0)
		st.append_from(frond, 0, Transform3D(b, pos))
	st.generate_normals()
	return st.commit()


func _ready() -> void:
	_ensure_shared_resources()
	_build_segment()
	set_environment("metro_rush")


func _build_segment() -> void:
	_road_mi = _add_mi(_meshes["road"], Vector3(0.0, -0.10, 0.0), false)
	_shoulder_l_mi = _add_mi(_meshes["shoulder"], Vector3(-5.975, -0.10, 0.0), false)
	_shoulder_r_mi = _add_mi(_meshes["shoulder"], Vector3(5.975, -0.10, 0.0), false)

	_ground_l_mi = _add_mi(_meshes["ground_half"], Vector3(-63.5, -0.22, 0.0), false)
	_ground_r_mi = _add_mi(_meshes["ground_half"], Vector3(63.5, -0.22, 0.0), false)
	_ocean_r_mi = _add_mi(_meshes["ground_half"], Vector3(63.5, -0.85, 0.0), false)
	_ocean_under_mi = _add_mi(_meshes["ocean_under"], Vector3(0.0, -3.4, 0.0), false)
	_ocean_r_mi.visible = false
	_ocean_under_mi.visible = false

	_edge_l_mi = _add_mi(_meshes["edge_line"], Vector3(-5.05, 0.004, 0.0), false)
	_edge_r_mi = _add_mi(_meshes["edge_line"], Vector3(5.05, 0.004, 0.0), false)
	_amber_l_mi = _add_mi(_meshes["edge_line"], Vector3(-5.30, 0.004, 0.0), false)
	_amber_r_mi = _add_mi(_meshes["edge_line"], Vector3(5.30, 0.004, 0.0), false)

	for i in range(4):
		var z_pos: float = -22.5 + float(i) * 15.0
		_dash_mis.append(_add_mi(_meshes["dash_line"], Vector3(-1.70, 0.004, z_pos), false))
		_dash_mis.append(_add_mi(_meshes["dash_line"], Vector3(1.70, 0.004, z_pos), false))

	for side in [-1.0, 1.0]:
		_barrier_mis.append(_add_mi(_meshes["barrier"], Vector3(side * 6.88, 0.48, 0.0), true))
		_rail_mis.append(_add_mi(_meshes["guardrail"], Vector3(side * 6.26, 0.62, 0.0), false))
		for p in range(6):
			var pz: float = -25.0 + float(p) * 10.0
			_post_mis.append(_add_mi(_meshes["post"], Vector3(side * 6.38, 0.42, pz), false))

	for lz in [-15.0, 15.0]:
		for side in [-1.0, 1.0]:
			_pole_mis.append(_add_mi(_meshes["pole_vert"], Vector3(side * 6.95, 3.70, lz), false))
			_arm_mis.append(_add_mi(_meshes["pole_arm"], Vector3(side * 5.80, 7.28, lz), false))
			_lamp_mis.append(_add_mi(_meshes["lamp_head"], Vector3(side * 4.78, 7.18, lz), false))

	# City/building/dune/mountain slots (5 per side)
	var z_offsets: Array[float] = [-20.0, 0.0, 20.0, -10.0, 14.0]
	for idx in range(z_offsets.size()):
		var is_back: bool = idx >= 3
		_create_city_slot(Vector3(-28.0 if is_back else -15.5, 0.0, z_offsets[idx]))
		_create_city_slot(Vector3(28.0 if is_back else 15.5, 0.0, z_offsets[idx]))

	# Roadside detail prop slots (cacti, pines, desert/snow boulders)
	for pz in [-22.0, -7.0, 8.0, 23.0]:
		_prop_slots_l.append(_add_mi(_meshes["cactus"], Vector3(-9.5, 0.0, pz), false))
		_prop_slots_r.append(_add_mi(_meshes["cactus"], Vector3(9.5, 0.0, pz), false))

	# Coastal palm tree slots on left side
	for pz in [-21.0, -5.0, 11.0, 24.0]:
		var p_root := Node3D.new()
		p_root.position = Vector3(-9.6, 0.0, pz)
		add_child(p_root)
		var trunk := MeshInstance3D.new()
		trunk.mesh = _meshes["palm_trunk"]
		trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p_root.add_child(trunk)
		var crown := MeshInstance3D.new()
		crown.mesh = _meshes["palm_crown"]
		crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p_root.add_child(crown)
		_palm_slots.append(p_root)

	_build_world_arches()
	_build_ice_patch()


func _build_world_arches() -> void:
	# 1. Metro Gantry
	_metro_gantry_root = Node3D.new()
	add_child(_metro_gantry_root)
	for side in [-1.0, 1.0]:
		_add_child_mi(_metro_gantry_root, _meshes["gantry_pillar"], Vector3(side * 6.75, 3.20, 0.0))
	_add_child_mi(_metro_gantry_root, _meshes["gantry_beam"], Vector3(0.0, 6.25, 0.0))
	_add_child_mi(_metro_gantry_root, _meshes["gantry_sign"], Vector3(0.0, 6.25, 0.25))

	# 2. Neon District Tunnel
	_neon_tunnel_root = Node3D.new()
	add_child(_neon_tunnel_root)
	_add_child_mi(_neon_tunnel_root, _meshes["tunnel_wall"], Vector3(-7.3, 3.4, 0.0))
	_add_child_mi(_neon_tunnel_root, _meshes["tunnel_wall"], Vector3(7.3, 3.4, 0.0))
	_add_child_mi(_neon_tunnel_root, _meshes["tunnel_roof"], Vector3(0.0, 6.9, 0.0))
	for rz in [-20.0, 0.0, 20.0]:
		_add_child_mi(_neon_tunnel_root, _meshes["tunnel_rib"], Vector3(0.0, 6.45, rz))

	# 3. Desert Canyon Walls
	_canyon_walls_root = Node3D.new()
	add_child(_canyon_walls_root)
	_add_child_mi(_canyon_walls_root, _meshes["unit_box"], Vector3(-13.5, 8.0, 0.0), Vector3(8.5, 18.0, SEGMENT_LENGTH))
	_add_child_mi(_canyon_walls_root, _meshes["unit_box"], Vector3(13.5, 8.0, 0.0), Vector3(8.5, 18.0, SEGMENT_LENGTH))

	# 4. Frozen Pass Mountain Tunnel
	_snow_tunnel_root = Node3D.new()
	add_child(_snow_tunnel_root)
	_add_child_mi(_snow_tunnel_root, _meshes["tunnel_wall"], Vector3(-7.4, 3.4, 0.0))
	_add_child_mi(_snow_tunnel_root, _meshes["tunnel_wall"], Vector3(7.4, 3.4, 0.0))
	_add_child_mi(_snow_tunnel_root, _meshes["tunnel_roof"], Vector3(0.0, 7.0, 0.0))
	for rz in [-22.0, 0.0, 22.0]:
		_add_child_mi(_snow_tunnel_root, _meshes["tunnel_rib"], Vector3(0.0, 6.48, rz))

	# 5. Coastal Chaos Elevated Bridge Pylons
	_coastal_bridge_root = Node3D.new()
	add_child(_coastal_bridge_root)
	for bz in [-18.0, 18.0]:
		_add_child_mi(_coastal_bridge_root, _meshes["bridge_pylon"], Vector3(-4.8, -4.3, bz))
		_add_child_mi(_coastal_bridge_root, _meshes["bridge_pylon"], Vector3(4.8, -4.3, bz))


func _build_ice_patch() -> void:
	_ice_patch_area = Area3D.new()
	_ice_patch_area.collision_layer = 32
	_ice_patch_area.collision_mask = 1
	_ice_patch_area.monitorable = false
	add_child(_ice_patch_area)

	_ice_patch_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.7, 0.8, 11.6)
	_ice_patch_shape.shape = box
	_ice_patch_shape.position = Vector3(0.0, 0.4, 0.0)
	_ice_patch_area.add_child(_ice_patch_shape)

	_ice_patch_mi = MeshInstance3D.new()
	_ice_patch_mi.mesh = _meshes["ice_patch"]
	_ice_patch_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ice_patch_area.add_child(_ice_patch_mi)

	_ice_patch_area.body_entered.connect(_on_ice_body_entered)
	_ice_patch_area.visible = false
	_ice_patch_shape.disabled = true


func _on_ice_body_entered(body: Node3D) -> void:
	if _ice_triggered or _env_id != "frozen_pass":
		return
	if body.is_in_group("player") and body.has_method("apply_ice_patch"):
		_ice_triggered = true
		body.apply_ice_patch(1.25)


func _create_city_slot(base_pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = base_pos
	add_child(root)

	var main_mi := MeshInstance3D.new()
	main_mi.mesh = _meshes["unit_box"]
	main_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(main_mi)

	var bands: Array[MeshInstance3D] = []
	for i in range(3):
		var band := MeshInstance3D.new()
		band.mesh = _meshes["window_band"]
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(band)
		bands.append(band)

	_city_slots.append({
		"root": root,
		"base_x": base_pos.x,
		"main": main_mi,
		"bands": bands,
	})


func _add_mi(mesh: Mesh, pos: Vector3, shadows: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _add_child_mi(parent_node: Node3D, mesh: Mesh, pos: Vector3, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scale_v
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent_node.add_child(mi)
	return mi


func set_environment(env_id: String) -> void:
	_env_id = env_id if _env_mats.has(env_id) else "metro_rush"
	var mats: Dictionary = _env_mats[_env_id]

	_road_mi.material_override = mats["road"]
	_shoulder_l_mi.material_override = mats["shoulder"]
	_shoulder_r_mi.material_override = mats["shoulder"]
	_ground_l_mi.material_override = mats["ground"]
	_ground_r_mi.material_override = mats["ground"]
	_edge_l_mi.material_override = mats["edge"]
	_edge_r_mi.material_override = mats["edge"]
	_amber_l_mi.material_override = mats["accent_line"]
	_amber_r_mi.material_override = mats["accent_line"]

	for d in _dash_mis:
		d.material_override = mats["edge"]
	for b in _barrier_mis:
		b.material_override = mats["barrier"]
	for r in _rail_mis:
		r.material_override = mats["rail"]
	for p in _post_mis:
		p.material_override = mats["rail"]
	for po in _pole_mis:
		po.material_override = mats["rail"]
	for ar in _arm_mis:
		ar.material_override = mats["rail"]
	for la in _lamp_mis:
		la.material_override = mats["lamp"]

	# Coastal ocean setup
	var is_coastal: bool = (_env_id == "coastal_chaos")
	_ocean_r_mi.visible = is_coastal
	_ocean_under_mi.visible = is_coastal
	if is_coastal:
		_ocean_r_mi.material_override = mats["ocean"]
		_ocean_under_mi.material_override = mats["ocean"]
		_ground_r_mi.visible = false
	else:
		_ground_r_mi.visible = true

	# Arches material setup
	if _env_id == "metro_rush":
		for ch in _metro_gantry_root.get_children():
			var m := ch as MeshInstance3D
			if m != null:
				m.material_override = mats["gantry_sign"] if m.mesh == _meshes["gantry_sign"] else mats["rail"]
	elif _env_id == "neon_district":
		for ch in _neon_tunnel_root.get_children():
			var m := ch as MeshInstance3D
			if m != null:
				m.material_override = mats["tunnel_rib"] if m.mesh == _meshes["tunnel_rib"] else mats["tunnel_wall"]
	elif _env_id == "desert_fury":
		for ch in _canyon_walls_root.get_children():
			(ch as MeshInstance3D).material_override = mats["canyon"]
	elif _env_id == "frozen_pass":
		for ch in _snow_tunnel_root.get_children():
			var m := ch as MeshInstance3D
			if m != null:
				m.material_override = mats["tunnel_rib"] if m.mesh == _meshes["tunnel_rib"] else mats["tunnel_wall"]
		_ice_patch_mi.material_override = mats["ice_patch"]
	elif _env_id == "coastal_chaos":
		for ch in _coastal_bridge_root.get_children():
			(ch as MeshInstance3D).material_override = mats["barrier"]


func randomize_scenery(allow_special: bool = true) -> void:
	_metro_gantry_root.visible = false
	_neon_tunnel_root.visible = false
	_canyon_walls_root.visible = false
	_snow_tunnel_root.visible = false
	_coastal_bridge_root.visible = false
	_ice_patch_area.visible = false
	_ice_patch_shape.set_deferred("disabled", true)
	_ice_triggered = false

	for p in _prop_slots_l:
		p.visible = false
	for p in _prop_slots_r:
		p.visible = false
	for palm in _palm_slots:
		palm.visible = false

	match _env_id:
		"metro_rush":
			_randomize_city_scenery(allow_special, false)
		"neon_district":
			_randomize_city_scenery(allow_special, true)
		"desert_fury":
			_randomize_desert_scenery(allow_special)
		"frozen_pass":
			_randomize_frozen_scenery(allow_special)
		"coastal_chaos":
			_randomize_coastal_scenery(allow_special)


func _randomize_city_scenery(allow_special: bool, is_neon: bool) -> void:
	var mats: Dictionary = _env_mats[_env_id]
	var b_mats: Array = mats["buildings"]
	var w_mats: Array = mats["windows"]

	for slot in _city_slots:
		var root: Node3D = slot["root"]
		var main_mi: MeshInstance3D = slot["main"]
		var bands: Array = slot["bands"]
		var base_x: float = float(slot["base_x"])

		root.visible = randf() < 0.84
		if not root.visible:
			continue

		var w: float = randf_range(7.5, 13.5)
		var d: float = randf_range(9.0, 16.0)
		var h: float = randf_range(18.0, 56.0) if (is_neon or absf(base_x) > 20.0) else randf_range(12.0, 32.0)
		root.position.x = signf(base_x) * (absf(base_x) + w * 0.5 + randf_range(0.0, 4.5))

		var bldg_keys: Array[String] = ["bldg_tower", "bldg_stepped", "bldg_wide", "bldg_shop"]
		var chosen_key: String = bldg_keys[randi() % bldg_keys.size()]
		main_mi.mesh = _meshes[chosen_key]
		main_mi.scale = Vector3(w, h, d)
		main_mi.position = Vector3(0.0, -0.15, 0.0)
		main_mi.material_override = null
		main_mi.set_surface_override_material(0, b_mats[randi() % b_mats.size()])

		var wmat: Material = w_mats[randi() % w_mats.size()]
		main_mi.set_surface_override_material(1, wmat)
		for b_idx in range(bands.size()):
			var band: MeshInstance3D = bands[b_idx]
			if is_neon and b_idx == 0:
				band.visible = true
				band.mesh = _meshes["neon_strip"]
				band.scale = Vector3(w * 0.28, h * 0.82, d)
				band.position = Vector3(0.0, h * 0.5, 0.0)
				band.material_override = wmat
			else:
				band.visible = false

	if allow_special:
		if is_neon:
			_neon_tunnel_root.visible = randf() < 0.30
		else:
			_metro_gantry_root.visible = randf() < 0.28


func _randomize_desert_scenery(allow_special: bool) -> void:
	var mats: Dictionary = _env_mats["desert_fury"]
	var canyon_active: bool = allow_special and (randf() < 0.32)
	_canyon_walls_root.visible = canyon_active

	for slot in _city_slots:
		var root: Node3D = slot["root"]
		var main_mi: MeshInstance3D = slot["main"]
		var bands: Array = slot["bands"]
		var base_x: float = float(slot["base_x"])

		root.visible = randf() < 0.82
		if not root.visible:
			continue

		for band in bands:
			(band as MeshInstance3D).visible = false

		var is_mesa: bool = (absf(base_x) > 20.0) or (randf() < 0.35)
		var w: float = randf_range(12.0, 22.0)
		var d: float = randf_range(14.0, 24.0)
		var h: float = randf_range(9.0, 22.0) if is_mesa else randf_range(4.0, 10.0)
		root.position.x = signf(base_x) * (absf(base_x) + w * 0.45 + randf_range(2.0, 8.0))

		main_mi.mesh = _meshes["unit_box"] if is_mesa else _meshes["dune"]
		main_mi.scale = Vector3(w, h, d)
		main_mi.position = Vector3(0.0, h * 0.48 - 0.15, 0.0)
		main_mi.material_override = mats["canyon"] if is_mesa else mats["dune"]

	for p_list in [_prop_slots_l, _prop_slots_r]:
		for p in p_list:
			p.visible = randf() < 0.55
			p.mesh = _meshes["cactus"]
			p.material_override = mats["cactus"]
			p.scale = Vector3.ONE * randf_range(0.85, 1.35)


func _randomize_frozen_scenery(allow_special: bool) -> void:
	var mats: Dictionary = _env_mats["frozen_pass"]
	var tunnel_active: bool = allow_special and (randf() < 0.25)
	_snow_tunnel_root.visible = tunnel_active

	for slot in _city_slots:
		var root: Node3D = slot["root"]
		var main_mi: MeshInstance3D = slot["main"]
		var bands: Array = slot["bands"]
		var base_x: float = float(slot["base_x"])

		root.visible = randf() < 0.85
		if not root.visible:
			continue

		var w: float = randf_range(14.0, 24.0)
		var d: float = randf_range(14.0, 22.0)
		var h: float = randf_range(18.0, 38.0) if absf(base_x) > 20.0 else randf_range(10.0, 22.0)
		root.position.x = signf(base_x) * (absf(base_x) + w * 0.4 + randf_range(1.0, 6.0))

		main_mi.mesh = _meshes["mountain"]
		main_mi.scale = Vector3(w, h, d)
		main_mi.position = Vector3(0.0, h * 0.48 - 0.15, 0.0)
		main_mi.material_override = mats["mountain"]

		# Snow cap peak
		var cap: MeshInstance3D = bands[0]
		cap.visible = true
		cap.mesh = _meshes["mountain"]
		cap.scale = Vector3(w * 0.42, h * 0.38, d * 0.42)
		cap.position = Vector3(0.0, h * 0.80, 0.0)
		cap.material_override = mats["snow_cap"]
		(bands[1] as MeshInstance3D).visible = false
		(bands[2] as MeshInstance3D).visible = false

	for p_list in [_prop_slots_l, _prop_slots_r]:
		for p in p_list:
			p.visible = (not tunnel_active) and (randf() < 0.65)
			p.mesh = _meshes["pine_tree"]
			p.material_override = mats["pine"]
			p.scale = Vector3.ONE * randf_range(0.9, 1.45)

	# Controlled slippery ice patch on ~45% of segments (never right at spawn)
	if allow_special and randf() < 0.45:
		var lane: int = randi() % LANE_X.size()
		_ice_patch_area.position = Vector3(LANE_X[lane], 0.01, randf_range(-16.0, 16.0))
		_ice_patch_area.visible = true
		_ice_patch_shape.set_deferred("disabled", false)


func _randomize_coastal_scenery(allow_special: bool) -> void:
	var mats: Dictionary = _env_mats["coastal_chaos"]
	var bridge_active: bool = allow_special and (randf() < 0.38)
	_coastal_bridge_root.visible = bridge_active
	_ground_l_mi.visible = not bridge_active

	for slot in _city_slots:
		var root: Node3D = slot["root"]
		var main_mi: MeshInstance3D = slot["main"]
		var bands: Array = slot["bands"]
		var base_x: float = float(slot["base_x"])

		# Right side (+X) is open ocean horizon! Left side (-X) has coastal cliffs & villas.
		if base_x > 0.0 or bridge_active:
			root.visible = false
			continue

		root.visible = randf() < 0.85
		if not root.visible:
			continue

		var is_villa: bool = (absf(base_x) < 20.0) and (randf() < 0.42)
		if is_villa:
			var w: float = randf_range(6.5, 9.5)
			var h: float = randf_range(6.0, 12.0)
			var d: float = randf_range(8.0, 12.0)
			root.position.x = -16.0 - w * 0.5
			main_mi.mesh = _meshes["unit_box"]
			main_mi.scale = Vector3(w, h, d)
			main_mi.position = Vector3(0.0, h * 0.5 - 0.15, 0.0)
			main_mi.material_override = mats["villa"]
			(bands[0] as MeshInstance3D).visible = true
			(bands[0] as MeshInstance3D).mesh = _meshes["window_band"]
			(bands[0] as MeshInstance3D).scale = Vector3(w, h * 0.5, d)
			(bands[0] as MeshInstance3D).position = Vector3(0.0, h * 0.55, 0.0)
			(bands[0] as MeshInstance3D).material_override = mats["villa_glow"]
			(bands[1] as MeshInstance3D).visible = false
			(bands[2] as MeshInstance3D).visible = false
		else:
			var w_c: float = randf_range(14.0, 22.0)
			var h_c: float = randf_range(12.0, 26.0)
			var d_c: float = randf_range(14.0, 24.0)
			root.position.x = -26.0 - w_c * 0.3
			main_mi.mesh = _meshes["mountain"]
			main_mi.scale = Vector3(w_c, h_c, d_c)
			main_mi.position = Vector3(0.0, h_c * 0.45 - 0.15, 0.0)
			main_mi.material_override = mats["cliff"]
			for b in bands:
				(b as MeshInstance3D).visible = false

	for palm in _palm_slots:
		palm.visible = (not bridge_active) and (randf() < 0.72)
		if palm.visible:
			palm.rotation.y = randf_range(0.0, TAU)
			var trunk: MeshInstance3D = palm.get_child(0) as MeshInstance3D
			var crown: MeshInstance3D = palm.get_child(1) as MeshInstance3D
			trunk.material_override = mats["palm_trunk"]
			crown.material_override = mats["palm_crown"]


static func _append_bldg_box(st: SurfaceTool, center: Vector3, size: Vector3) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	st.append_from(bm, 0, Transform3D(Basis.IDENTITY, center))


static func _build_building_mesh(style: String) -> ArrayMesh:
	# Normalized unit footprint (1.0 x 1.0 x 1.0, base at y=0.0, top at y=1.0).
	# Surface 0: concrete/facade, podium, vertical pillars, floor ledges, rooftop structures.
	# Surface 1: recessed window grid.
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var win_st := SurfaceTool.new()
	win_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	match style:
		"stepped":
			# Podium + mid tower + upper setback + rooftop crown & antenna
			_append_bldg_box(body_st, Vector3(0.0, 0.08, 0.0), Vector3(1.04, 0.16, 1.04))
			_append_bldg_box(body_st, Vector3(0.0, 0.38, 0.0), Vector3(0.92, 0.44, 0.92))
			_append_bldg_box(body_st, Vector3(0.0, 0.74, 0.0), Vector3(0.72, 0.28, 0.72))
			_append_bldg_box(body_st, Vector3(0.0, 0.92, 0.0), Vector3(0.46, 0.08, 0.46))
			_append_bldg_box(body_st, Vector3(0.0, 1.00, 0.0), Vector3(0.04, 0.12, 0.04))
			for fy in [0.24, 0.36, 0.48, 0.60]:
				_append_bldg_box(body_st, Vector3(0.0, fy, 0.0), Vector3(0.95, 0.018, 0.95))
				_append_bldg_box(win_st, Vector3(0.0, fy - 0.055, 0.0), Vector3(0.935, 0.065, 0.935))
			for fy in [0.68, 0.78, 0.86]:
				_append_bldg_box(body_st, Vector3(0.0, fy, 0.0), Vector3(0.75, 0.016, 0.75))
				_append_bldg_box(win_st, Vector3(0.0, fy - 0.045, 0.0), Vector3(0.735, 0.055, 0.735))
		"wide":
			# Wide commercial block with vertical facade pillars, floor ledges & rooftop AC units
			_append_bldg_box(body_st, Vector3(0.0, 0.07, 0.0), Vector3(1.04, 0.14, 1.04))
			_append_bldg_box(body_st, Vector3(0.0, 0.54, 0.0), Vector3(0.96, 0.80, 0.96))
			_append_bldg_box(body_st, Vector3(0.0, 0.95, 0.0), Vector3(1.00, 0.04, 1.00))
			_append_bldg_box(body_st, Vector3(-0.22, 1.00, -0.18), Vector3(0.24, 0.08, 0.24))
			_append_bldg_box(body_st, Vector3(0.24, 0.99, 0.20), Vector3(0.20, 0.06, 0.28))
			for px in [-0.36, 0.0, 0.36]:
				_append_bldg_box(body_st, Vector3(px, 0.54, 0.0), Vector3(0.07, 0.80, 1.00))
			for fy in [0.26, 0.44, 0.62, 0.80]:
				_append_bldg_box(body_st, Vector3(0.0, fy, 0.0), Vector3(0.99, 0.020, 0.99))
				_append_bldg_box(win_st, Vector3(0.0, fy - 0.08, 0.0), Vector3(0.975, 0.095, 0.975))
		"shop":
			# Low storefront podium with awning ledge, upper apartments & rooftop water tank
			_append_bldg_box(body_st, Vector3(0.0, 0.12, 0.0), Vector3(1.04, 0.24, 1.04))
			_append_bldg_box(body_st, Vector3(0.0, 0.25, 0.0), Vector3(1.08, 0.03, 1.08))
			_append_bldg_box(body_st, Vector3(0.0, 0.48, 0.0), Vector3(0.94, 0.44, 0.94))
			_append_bldg_box(body_st, Vector3(0.20, 0.75, 0.16), Vector3(0.22, 0.10, 0.22))
			_append_bldg_box(win_st, Vector3(0.0, 0.12, 0.0), Vector3(1.055, 0.12, 1.055))
			for fy in [0.38, 0.54, 0.68]:
				_append_bldg_box(body_st, Vector3(0.0, fy, 0.0), Vector3(0.97, 0.018, 0.97))
				_append_bldg_box(win_st, Vector3(0.0, fy - 0.06, 0.0), Vector3(0.955, 0.075, 0.955))
		_:
			# "tower": tall modern skyscraper with podium, 4 corner pilasters, floor bands & rooftop mechanicals
			_append_bldg_box(body_st, Vector3(0.0, 0.07, 0.0), Vector3(1.05, 0.14, 1.05))
			_append_bldg_box(body_st, Vector3(0.0, 0.54, 0.0), Vector3(0.94, 0.82, 0.94))
			_append_bldg_box(body_st, Vector3(0.0, 0.97, 0.0), Vector3(0.72, 0.06, 0.72))
			_append_bldg_box(body_st, Vector3(0.0, 1.04, 0.0), Vector3(0.05, 0.10, 0.05))
			for sx in [-0.44, 0.44]:
				for sz in [-0.44, 0.44]:
					_append_bldg_box(body_st, Vector3(sx, 0.54, sz), Vector3(0.10, 0.84, 0.10))
			for fy in [0.22, 0.34, 0.46, 0.58, 0.70, 0.82, 0.92]:
				_append_bldg_box(body_st, Vector3(0.0, fy, 0.0), Vector3(0.97, 0.016, 0.97))
				_append_bldg_box(win_st, Vector3(0.0, fy - 0.05, 0.0), Vector3(0.955, 0.065, 0.955))

	body_st.index()
	var mesh: ArrayMesh = body_st.commit()
	win_st.index()
	win_st.commit(mesh)
	return mesh
