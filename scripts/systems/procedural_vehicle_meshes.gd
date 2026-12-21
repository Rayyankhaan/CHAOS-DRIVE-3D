class_name ProceduralVehicleMeshes
extends RefCounted

## Builds and caches reusable procedural 3D meshes for the player sports car
## and all five traffic vehicle archetypes.

enum VehicleKind {
	PLAYER_SPORTS,
	PLAYER_MINI,
	PLAYER_VELOCITY_GT,
	PLAYER_THUNDER_X,
	PLAYER_ROUGH_RIDER,
	PLAYER_PHANTOM_RS,
	PLAYER_VORTEX_GT,
	PLAYER_TITAN_SUV,
	PLAYER_INFERNO_X,
	PLAYER_AERO_SPRINT,
	PLAYER_SHADOW_ZX,
	PLAYER_MONSTER_TORQUE,
	COMPACT,
	SEDAN,
	SUV,
	VAN,
	TRUCK,
}

# Cached mesh dictionaries keyed by VehicleKind.
static var _body_meshes: Dictionary = {}
static var _glass_meshes: Dictionary = {}
static var _trim_meshes: Dictionary = {}
static var _headlight_meshes: Dictionary = {}
static var _taillight_meshes: Dictionary = {}
static var _tire_mesh: ArrayMesh = null
static var _rim_mesh: ArrayMesh = null
static var _rim_variants: Dictionary = {}
static var _custom_rim_cache: Dictionary = {}
static var _cosmetic_cache: Dictionary = {}
static var _heavy_tire_mesh: ArrayMesh = null
static var _heavy_rim_mesh: ArrayMesh = null
static var _monster_tire_mesh: ArrayMesh = null


static func get_vehicle_meshes(kind: int) -> Dictionary:
	if not _body_meshes.has(kind):
		_build_vehicle_kind(kind)
	var is_monster: bool = (kind == VehicleKind.PLAYER_MONSTER_TORQUE)
	var is_heavy: bool = (kind == VehicleKind.TRUCK or kind == VehicleKind.VAN or kind == VehicleKind.PLAYER_ROUGH_RIDER or kind == VehicleKind.PLAYER_TITAN_SUV)
	var rim_mesh: ArrayMesh
	match kind:
		VehicleKind.PLAYER_MINI:
			rim_mesh = get_rim_variant(4, false)
		VehicleKind.PLAYER_VELOCITY_GT:
			rim_mesh = get_rim_variant(7, false)
		VehicleKind.PLAYER_THUNDER_X:
			rim_mesh = get_rim_variant(8, false)
		VehicleKind.PLAYER_ROUGH_RIDER, VehicleKind.PLAYER_TITAN_SUV:
			rim_mesh = get_rim_variant(6, true)
		VehicleKind.PLAYER_MONSTER_TORQUE:
			rim_mesh = get_custom_rim_mesh("offroad", false, true)
		VehicleKind.PLAYER_PHANTOM_RS, VehicleKind.PLAYER_VORTEX_GT:
			rim_mesh = get_custom_rim_mesh("premium_alloy", false, false)
		VehicleKind.PLAYER_AERO_SPRINT:
			rim_mesh = get_custom_rim_mesh("aero", false, false)
		VehicleKind.PLAYER_SHADOW_ZX, VehicleKind.PLAYER_INFERNO_X:
			rim_mesh = get_custom_rim_mesh("multi_spoke", false, false)
		_:
			rim_mesh = get_heavy_rim_mesh() if is_heavy else get_rim_mesh()

	var tire_m: ArrayMesh
	if is_monster:
		tire_m = get_monster_tire_mesh()
	elif is_heavy:
		tire_m = get_heavy_tire_mesh()
	else:
		tire_m = get_tire_mesh()

	return {
		"body": _body_meshes[kind],
		"glass": _glass_meshes[kind],
		"trim": _trim_meshes[kind],
		"headlights": _headlight_meshes[kind],
		"taillights": _taillight_meshes[kind],
		"tire": tire_m,
		"rim": rim_mesh,
	}


static func get_monster_tire_mesh() -> ArrayMesh:
	if _monster_tire_mesh == null:
		_monster_tire_mesh = _build_lathed_tire(0.58, 0.44, 0.30, 24)
	return _monster_tire_mesh


static func get_custom_rim_mesh(style_id: String, heavy: bool, monster: bool) -> ArrayMesh:
	var size_tag: String = "m" if monster else ("h" if heavy else "s")
	var key: String = "%s_%s" % [style_id, size_tag]
	if _custom_rim_cache.has(key):
		return _custom_rim_cache[key]

	var r: float = 0.305 if monster else (0.255 if heavy else 0.215)
	var w: float = 0.40 if monster else (0.32 if heavy else 0.26)
	var mesh: ArrayMesh
	match style_id:
		"multi_spoke":
			mesh = _build_alloy_rim(r, w, 10)
		"aero":
			mesh = _build_aero_disc_rim(r, w)
		"offroad":
			mesh = _build_offroad_rim(r, w)
		"premium_alloy":
			mesh = _build_y_spoke_rim(r, w)
		_:
			mesh = _build_alloy_rim(r, w, 5)
	_custom_rim_cache[key] = mesh
	return mesh


static func get_body_cosmetic_mesh(kind: int, category: String, variant: String, dims: Dictionary) -> ArrayMesh:
	if variant.is_empty() or variant == "none" or variant == "stock":
		return null
	var key: String = "%d_%s_%s" % [kind, category, variant]
	if _cosmetic_cache.has(key):
		return _cosmetic_cache[key]

	var zf: float = float(dims.get("zf", -2.2))
	var zr: float = float(dims.get("zr", 2.2))
	var hw: float = float(dims.get("hw", 0.96))
	var y_low: float = float(dims.get("y_low", 0.18))
	var y_hood: float = float(dims.get("y_hood", 0.72))
	var y_roof: float = float(dims.get("y_roof", 1.24))
	var y_deck: float = float(dims.get("y_deck", 0.90))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	match category:
		"splitter":
			_append_box_to_st(st, Vector3(0.0, y_low - 0.01, zf + 0.14), Vector3(hw * 2.02, 0.055, 0.50), Vector3.ZERO)
			_append_box_to_st(st, Vector3(-hw * 0.98, y_low + 0.04, zf + 0.20), Vector3(0.05, 0.12, 0.34), Vector3.ZERO)
			_append_box_to_st(st, Vector3(hw * 0.98, y_low + 0.04, zf + 0.20), Vector3(0.05, 0.12, 0.34), Vector3.ZERO)
		"spoiler":
			if variant == "twin_blade":
				_append_box_to_st(st, Vector3(-0.46, y_deck + 0.18, zr - 0.20), Vector3(0.05, 0.32, 0.20), Vector3(-0.22, 0.0, 0.0))
				_append_box_to_st(st, Vector3(0.46, y_deck + 0.18, zr - 0.20), Vector3(0.05, 0.32, 0.20), Vector3(-0.22, 0.0, 0.0))
				_append_aerofoil_wing(st, y_deck + 0.28, zr - 0.14, hw * 1.92, 0.24, 0.10, 0.16, 0.30)
				_append_aerofoil_wing(st, y_deck + 0.40, zr - 0.04, hw * 1.96, 0.22, 0.14, 0.20, 0.34)
			else:
				_append_box_to_st(st, Vector3(-0.42, y_deck + 0.14, zr - 0.20), Vector3(0.05, 0.24, 0.18), Vector3(-0.20, 0.0, 0.0))
				_append_box_to_st(st, Vector3(0.42, y_deck + 0.14, zr - 0.20), Vector3(0.05, 0.24, 0.18), Vector3(-0.20, 0.0, 0.0))
				_append_aerofoil_wing(st, y_deck + 0.25, zr - 0.14, hw * 1.88, 0.28, 0.09, 0.16, 0.32)
		"skirts":
			_append_box_to_st(st, Vector3(-hw - 0.03, y_low + 0.02, 0.0), Vector3(0.14, 0.07, (zr - zf) * 0.44), Vector3.ZERO)
			_append_box_to_st(st, Vector3(hw + 0.03, y_low + 0.02, 0.0), Vector3(0.14, 0.07, (zr - zf) * 0.44), Vector3.ZERO)
		"diffuser":
			_append_box_to_st(st, Vector3(0.0, y_low + 0.08, zr - 0.04), Vector3(hw * 1.72, 0.18, 0.22), Vector3.ZERO)
			for fx in [-0.52, -0.26, 0.0, 0.26, 0.52]:
				_append_box_to_st(st, Vector3(fx, y_low + 0.07, zr + 0.04), Vector3(0.04, 0.16, 0.18), Vector3.ZERO)
		"hood":
			var hood_z: float = zf * 0.56
			_append_box_to_st(st, Vector3(-0.26, y_hood + 0.03, hood_z), Vector3(0.28, 0.06, 0.54), Vector3(0.08, 0.0, 0.0))
			_append_box_to_st(st, Vector3(0.26, y_hood + 0.03, hood_z), Vector3(0.28, 0.06, 0.54), Vector3(0.08, 0.0, 0.0))
			_append_box_to_st(st, Vector3(0.0, y_hood + 0.04, hood_z + 0.08), Vector3(0.40, 0.05, 0.42), Vector3(0.08, 0.0, 0.0))
		"decal":
			if variant == "twin_stripes":
				for sx in [-0.15, 0.15]:
					_append_box_to_st(st, Vector3(sx, y_hood + 0.02, zf * 0.58), Vector3(0.14, 0.02, absf(zf) * 0.54), Vector3(0.12, 0.0, 0.0))
					_append_box_to_st(st, Vector3(sx, y_roof + 0.02, 0.10), Vector3(0.14, 0.02, 0.85), Vector3.ZERO)
					_append_box_to_st(st, Vector3(sx, y_deck + 0.02, zr * 0.72), Vector3(0.14, 0.02, zr * 0.42), Vector3(-0.04, 0.0, 0.0))
			elif variant == "side_apex":
				_append_box_to_st(st, Vector3(-hw - 0.02, y_low + 0.34, 0.04), Vector3(0.03, 0.14, 1.45), Vector3(-0.08, 0.0, 0.0))
				_append_box_to_st(st, Vector3(hw + 0.02, y_low + 0.34, 0.04), Vector3(0.03, 0.14, 1.45), Vector3(-0.08, 0.0, 0.0))

	st.generate_normals()
	var built: ArrayMesh = st.commit()
	_cosmetic_cache[key] = built
	return built


static func get_rim_variant(spokes: int, heavy: bool) -> ArrayMesh:
	var key: String = "%d_%s" % [spokes, str(heavy)]
	if not _rim_variants.has(key):
		if heavy:
			_rim_variants[key] = _build_alloy_rim(0.255, 0.32, spokes)
		else:
			_rim_variants[key] = _build_alloy_rim(0.215, 0.26, spokes)
	return _rim_variants[key]


static func get_tire_mesh() -> ArrayMesh:
	if _tire_mesh == null:
		_tire_mesh = _build_lathed_tire(0.34, 0.28, 0.21, 24)
	return _tire_mesh


static func get_rim_mesh() -> ArrayMesh:
	if _rim_mesh == null:
		_rim_mesh = _build_alloy_rim(0.215, 0.26, 5)
	return _rim_mesh


static func get_heavy_tire_mesh() -> ArrayMesh:
	if _heavy_tire_mesh == null:
		_heavy_tire_mesh = _build_lathed_tire(0.44, 0.34, 0.25, 24)
	return _heavy_tire_mesh


static func get_heavy_rim_mesh() -> ArrayMesh:
	if _heavy_rim_mesh == null:
		_heavy_rim_mesh = _build_alloy_rim(0.255, 0.32, 6)
	return _heavy_rim_mesh


static func _build_vehicle_kind(kind: int) -> void:
	match kind:
		VehicleKind.PLAYER_SPORTS:
			_build_player_sports_car()
		VehicleKind.PLAYER_MINI:
			_build_player_mini()
		VehicleKind.PLAYER_VELOCITY_GT:
			_build_player_velocity_gt()
		VehicleKind.PLAYER_THUNDER_X:
			_build_player_thunder_x()
		VehicleKind.PLAYER_ROUGH_RIDER:
			_build_player_rough_rider()
		VehicleKind.PLAYER_PHANTOM_RS:
			_build_player_phantom_rs()
		VehicleKind.PLAYER_VORTEX_GT:
			_build_player_vortex_gt()
		VehicleKind.PLAYER_TITAN_SUV:
			_build_player_titan_suv()
		VehicleKind.PLAYER_INFERNO_X:
			_build_player_inferno_x()
		VehicleKind.PLAYER_AERO_SPRINT:
			_build_player_aero_sprint()
		VehicleKind.PLAYER_SHADOW_ZX:
			_build_player_shadow_zx()
		VehicleKind.PLAYER_MONSTER_TORQUE:
			_build_player_monster_torque()
		VehicleKind.COMPACT:
			_build_compact_car()
		VehicleKind.SEDAN:
			_build_sedan_car()
		VehicleKind.SUV:
			_build_suv_car()
		VehicleKind.VAN:
			_build_delivery_van()
		VehicleKind.TRUCK:
			_build_heavy_truck()


static func _build_player_sports_car() -> void:
	# Station format: [z, y_bot, w_rocker, y_rocker, w_fender, y_fender, w_shoulder, y_shoulder, w_roof, y_roof_edge, y_roof_top]
	# Facing -Z (front at -2.22, rear at +2.18). Sculpted wheel arches around z=-1.36 and z=+1.36.
	var body_stations: Array = [
		[-2.22, 0.21, 0.56, 0.25, 0.64, 0.32, 0.66, 0.38, 0.42, 0.41, 0.42],
		[-2.04, 0.19, 0.78, 0.25, 0.88, 0.38, 0.86, 0.48, 0.56, 0.52, 0.54],
		[-1.76, 0.19, 0.62, 0.36, 0.96, 0.56, 0.94, 0.64, 0.68, 0.66, 0.68],
		[-1.36, 0.20, 0.58, 0.72, 1.00, 0.73, 0.96, 0.75, 0.72, 0.73, 0.75],
		[-0.96, 0.19, 0.62, 0.36, 0.95, 0.56, 0.94, 0.74, 0.74, 0.77, 0.79],
		[-0.68, 0.19, 0.88, 0.25, 0.93, 0.52, 0.92, 0.76, 0.74, 0.82, 0.84],
		[-0.18, 0.19, 0.88, 0.25, 0.94, 0.54, 0.93, 0.78, 0.68, 1.18, 1.22],
		[0.36,  0.19, 0.89, 0.25, 0.95, 0.56, 0.94, 0.80, 0.67, 1.18, 1.22],
		[0.92,  0.19, 0.62, 0.36, 0.99, 0.60, 0.98, 0.84, 0.72, 0.94, 0.96],
		[1.36,  0.20, 0.58, 0.73, 1.02, 0.75, 0.99, 0.86, 0.76, 0.89, 0.91],
		[1.76,  0.21, 0.64, 0.38, 0.98, 0.62, 0.96, 0.86, 0.76, 0.88, 0.89],
		[2.06,  0.24, 0.84, 0.34, 0.92, 0.58, 0.90, 0.84, 0.72, 0.86, 0.87],
		[2.18,  0.28, 0.76, 0.36, 0.84, 0.56, 0.82, 0.78, 0.66, 0.81, 0.82],
	]
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim_st := SurfaceTool.new()
	trim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(body_st, body_stations, true)
	# Sculpted side mirrors (pod on body_st, stalk/bezel on trim_st)
	_append_sculpted_mirror(body_st, trim_st, -1.0, Vector3(-1.02, 0.80, -0.45))
	_append_sculpted_mirror(body_st, trim_st, 1.0, Vector3(1.02, 0.80, -0.45))
	# Multi-element cambered GT spoiler wing + endplates
	_append_aerofoil_wing(body_st, 1.05, 1.98, 1.74, 0.26, 0.08, 0.16, 0.32)
	body_st.index()
	_body_meshes[VehicleKind.PLAYER_SPORTS] = body_st.commit()

	# Curved windshield, side windows, and fastback rear window canopy
	var glass_stations: Array = [
		[-0.66, 0.80, 0.74, 0.81, 0.75, 0.82, 0.75, 0.82, 0.71, 0.83, 0.84],
		[-0.22, 0.80, 0.76, 0.82, 0.75, 0.90, 0.72, 1.06, 0.65, 1.17, 1.20],
		[0.34,  0.80, 0.76, 0.82, 0.75, 0.92, 0.71, 1.08, 0.64, 1.17, 1.20],
		[0.88,  0.82, 0.76, 0.84, 0.76, 0.88, 0.74, 0.93, 0.66, 0.96, 0.97],
		[1.18,  0.83, 0.74, 0.85, 0.74, 0.86, 0.73, 0.88, 0.65, 0.90, 0.91],
	]
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(glass_st, glass_stations, true)
	glass_st.index()
	_glass_meshes[VehicleKind.PLAYER_SPORTS] = glass_st.commit()

	# Dark carbon trim: front splitter, recessed grille intake, wheel wells, door handles, side skirts, rear diffuser, exhausts
	_append_wheel_wells(trim_st, 0.79, 0.81, -1.36, 1.36, 0.34)
	_append_cabin_interior(trim_st, -0.66, 1.18, 0.80, 1.20, 0.75)
	_append_door_handles(trim_st, 0.93, 0.72, 0.14)
	# Front splitter lip
	_append_box_to_st(trim_st, Vector3(0.0, 0.17, -2.06), Vector3(1.78, 0.05, 0.46), Vector3.ZERO)
	# Recessed sport grille intake with horizontal aero strakes
	_append_grille_detail(trim_st, Vector3(0.0, 0.28, -2.17), Vector3(1.10, 0.15, 0.12), "sport")
	# Side skirts
	_append_box_to_st(trim_st, Vector3(-0.92, 0.18, -0.02), Vector3(0.12, 0.06, 1.84), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.92, 0.18, -0.02), Vector3(0.12, 0.06, 1.84), Vector3.ZERO)
	# Rear spoiler struts
	_append_box_to_st(trim_st, Vector3(-0.46, 0.94, 1.94), Vector3(0.05, 0.22, 0.16), Vector3(-0.22, 0.0, 0.0))
	_append_box_to_st(trim_st, Vector3(0.46, 0.94, 1.94), Vector3(0.05, 0.22, 0.16), Vector3(-0.22, 0.0, 0.0))
	# Rear lower diffuser, vertical aero fins & plate recess
	_append_box_to_st(trim_st, Vector3(0.0, 0.25, 2.13), Vector3(1.56, 0.16, 0.20), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.0, 0.48, 2.16), Vector3(0.56, 0.14, 0.04), Vector3.ZERO)
	for fin_x in [-0.46, -0.16, 0.16, 0.46]:
		_append_box_to_st(trim_st, Vector3(fin_x, 0.23, 2.18), Vector3(0.035, 0.14, 0.16), Vector3.ZERO)
	# Stepped quad exhaust tips
	for ex_x in [-0.60, -0.46, 0.46, 0.60]:
		_append_exhaust_tip(trim_st, Vector3(ex_x, 0.27, 2.20), 0.050, 0.13)
	# Underbody shadow tray
	_append_box_to_st(trim_st, Vector3(0.0, 0.17, 0.0), Vector3(1.16, 0.05, 3.85), Vector3.ZERO)

	# Headlights (multi-element dual projector + DRL blade in recessed housing)
	var hl_st := SurfaceTool.new()
	hl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_headlight_cluster(hl_st, trim_st, Vector3(-0.68, 0.47, -2.02), 0.34, 0.085, 0.22, Vector3(-0.18, 0.24, -0.12), "blade")
	_append_headlight_cluster(hl_st, trim_st, Vector3(0.68, 0.47, -2.02), 0.34, 0.085, 0.22, Vector3(-0.18, -0.24, 0.12), "blade")
	hl_st.index()
	_headlight_meshes[VehicleKind.PLAYER_SPORTS] = hl_st.commit()

	# Distinctive rear LED taillight bar + sculpted twin outer blades
	var tl_st := SurfaceTool.new()
	tl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box_to_st(tl_st, Vector3(0.0, 0.68, 2.16), Vector3(1.58, 0.040, 0.07), Vector3.ZERO)
	_append_taillight_cluster(tl_st, trim_st, Vector3(-0.64, 0.64, 2.15), 0.38, 0.10, 0.09, Vector3(0.0, -0.10, 0.0), "blade")
	_append_taillight_cluster(tl_st, trim_st, Vector3(0.64, 0.64, 2.15), 0.38, 0.10, 0.09, Vector3(0.0, 0.10, 0.0), "blade")
	tl_st.index()
	_taillight_meshes[VehicleKind.PLAYER_SPORTS] = tl_st.commit()

	trim_st.index()
	_trim_meshes[VehicleKind.PLAYER_SPORTS] = trim_st.commit()


static func _build_player_mini() -> void:
	# Street Mini: wide-body compact hot-hatch (z=-1.82..+1.80, wheel arches at -1.16, +1.14)
	var body_stations: Array = [
		[-1.82, 0.21, 0.56, 0.28, 0.72, 0.40, 0.70, 0.52, 0.52, 0.56, 0.58],
		[-1.54, 0.19, 0.64, 0.42, 0.88, 0.62, 0.86, 0.70, 0.68, 0.73, 0.75],
		[-1.16, 0.20, 0.56, 0.72, 0.94, 0.74, 0.90, 0.78, 0.74, 0.81, 0.83],
		[-0.76, 0.19, 0.78, 0.30, 0.89, 0.60, 0.88, 0.80, 0.74, 0.88, 0.90],
		[-0.22, 0.19, 0.84, 0.26, 0.90, 0.58, 0.89, 0.84, 0.68, 1.38, 1.42],
		[0.54,  0.19, 0.84, 0.26, 0.90, 0.58, 0.89, 0.86, 0.68, 1.38, 1.42],
		[1.14,  0.20, 0.56, 0.72, 0.95, 0.75, 0.91, 0.86, 0.70, 1.28, 1.31],
		[1.56,  0.21, 0.66, 0.44, 0.88, 0.64, 0.86, 0.84, 0.70, 1.00, 1.02],
		[1.80,  0.24, 0.72, 0.34, 0.80, 0.56, 0.78, 0.76, 0.64, 0.84, 0.86],
	]
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(body_st, body_stations, true)
	# Rally roof wing & side mirrors
	_append_box_to_st(body_st, Vector3(0.0, 1.39, 1.36), Vector3(1.42, 0.05, 0.28), Vector3(0.14, 0.0, 0.0))
	_append_box_to_st(body_st, Vector3(-0.96, 0.86, -0.50), Vector3(0.16, 0.10, 0.14), Vector3.ZERO)
	_append_box_to_st(body_st, Vector3(0.96, 0.86, -0.50), Vector3(0.16, 0.10, 0.14), Vector3.ZERO)
	body_st.index()
	_body_meshes[VehicleKind.PLAYER_MINI] = body_st.commit()

	var glass_stations: Array = [
		[-0.72, 0.86, 0.74, 0.88, 0.75, 0.90, 0.74, 0.92, 0.70, 0.93, 0.94],
		[-0.22, 0.86, 0.76, 0.88, 0.75, 1.04, 0.72, 1.22, 0.65, 1.34, 1.37],
		[0.54,  0.86, 0.76, 0.88, 0.75, 1.04, 0.72, 1.22, 0.65, 1.34, 1.37],
		[1.22,  0.88, 0.74, 0.90, 0.74, 1.00, 0.72, 1.10, 0.66, 1.16, 1.18],
	]
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(glass_st, glass_stations, true)
	glass_st.index()
	_glass_meshes[VehicleKind.PLAYER_MINI] = glass_st.commit()

	var trim_st := SurfaceTool.new()
	trim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_wheel_wells(trim_st, 0.75, 0.76, -1.16, 1.14, 0.34)
	_append_cabin_interior(trim_st, -0.72, 1.22, 0.86, 1.37, 0.75)
	_append_door_handles(trim_st, 0.89, 0.80, 0.12)
	_append_sculpted_mirror(trim_st, trim_st, -1.0, Vector3(-0.96, 0.88, -0.44), 0.90)
	_append_sculpted_mirror(trim_st, trim_st, 1.0, Vector3(0.96, 0.88, -0.44), 0.90)
	_append_box_to_st(trim_st, Vector3(0.0, 0.18, -1.72), Vector3(1.52, 0.05, 0.34), Vector3.ZERO)
	_append_grille_detail(trim_st, Vector3(0.0, 0.35, -1.80), Vector3(1.02, 0.18, 0.10), "mesh")
	_append_box_to_st(trim_st, Vector3(0.0, 0.24, 1.76), Vector3(1.36, 0.14, 0.16), Vector3.ZERO)
	for ex_x in [-0.14, 0.14]:
		_append_cylinder_to_st(trim_st, Vector3(ex_x, 0.25, 1.82), 0.052, 0.12, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_append_box_to_st(trim_st, Vector3(0.0, 0.18, 0.0), Vector3(1.10, 0.05, 3.20), Vector3.ZERO)

	var hl_st := SurfaceTool.new()
	hl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_headlight_cluster(hl_st, trim_st, Vector3(-0.62, 0.58, -1.66), 0.28, 0.18, 0.16, Vector3.ZERO, "twin_round")
	_append_headlight_cluster(hl_st, trim_st, Vector3(0.62, 0.58, -1.66), 0.28, 0.18, 0.16, Vector3.ZERO, "twin_round")
	hl_st.index()
	_headlight_meshes[VehicleKind.PLAYER_MINI] = hl_st.commit()

	var tl_st := SurfaceTool.new()
	tl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_taillight_cluster(tl_st, trim_st, Vector3(-0.64, 0.72, 1.78), 0.24, 0.18, 0.09, Vector3.ZERO, "vertical")
	_append_taillight_cluster(tl_st, trim_st, Vector3(0.64, 0.72, 1.78), 0.24, 0.18, 0.09, Vector3.ZERO, "vertical")
	_append_box_to_st(tl_st, Vector3(0.0, 1.38, 1.48), Vector3(0.60, 0.04, 0.06), Vector3.ZERO)
	tl_st.index()
	_taillight_meshes[VehicleKind.PLAYER_MINI] = tl_st.commit()

	trim_st.index()
	_trim_meshes[VehicleKind.PLAYER_MINI] = trim_st.commit()


static func _build_player_velocity_gt() -> void:
	# Velocity GT: longer sleek grand tourer (z=-2.32..+2.26, arches at -1.42, +1.38)
	var body_stations: Array = [
		[-2.32, 0.20, 0.54, 0.24, 0.68, 0.34, 0.68, 0.42, 0.44, 0.44, 0.45],
		[-2.10, 0.18, 0.78, 0.24, 0.90, 0.40, 0.89, 0.52, 0.60, 0.56, 0.58],
		[-1.80, 0.18, 0.62, 0.36, 0.98, 0.58, 0.96, 0.66, 0.72, 0.69, 0.71],
		[-1.42, 0.19, 0.58, 0.72, 1.02, 0.73, 0.99, 0.76, 0.74, 0.74, 0.76],
		[-1.00, 0.18, 0.62, 0.36, 0.97, 0.56, 0.96, 0.75, 0.76, 0.78, 0.80],
		[-0.62, 0.18, 0.90, 0.24, 0.95, 0.52, 0.94, 0.78, 0.74, 0.84, 0.86],
		[-0.10, 0.18, 0.90, 0.24, 0.96, 0.54, 0.95, 0.80, 0.68, 1.19, 1.23],
		[0.48,  0.18, 0.90, 0.24, 0.97, 0.56, 0.96, 0.82, 0.68, 1.18, 1.22],
		[1.00,  0.18, 0.62, 0.36, 1.01, 0.60, 1.00, 0.86, 0.74, 0.94, 0.96],
		[1.38,  0.19, 0.58, 0.73, 1.04, 0.75, 1.02, 0.88, 0.78, 0.90, 0.92],
		[1.82,  0.20, 0.66, 0.38, 1.00, 0.62, 0.98, 0.88, 0.78, 0.89, 0.91],
		[2.16,  0.24, 0.86, 0.34, 0.94, 0.58, 0.92, 0.86, 0.74, 0.88, 0.89],
		[2.26,  0.28, 0.78, 0.36, 0.86, 0.56, 0.84, 0.80, 0.68, 0.84, 0.85],
	]
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim_st := SurfaceTool.new()
	trim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(body_st, body_stations, true)
	# Sculpted hood power-bulge creases
	_append_box_to_st(body_st, Vector3(-0.34, 0.72, -1.38), Vector3(0.08, 0.028, 1.05), Vector3(0.14, 0.08, 0.0))
	_append_box_to_st(body_st, Vector3(0.34, 0.72, -1.38), Vector3(0.08, 0.028, 1.05), Vector3(0.14, -0.08, 0.0))
	_append_sculpted_mirror(body_st, trim_st, -1.0, Vector3(-1.02, 0.81, -0.44))
	_append_sculpted_mirror(body_st, trim_st, 1.0, Vector3(1.02, 0.81, -0.44))
	# Integrated ducktail + wide low-slung cambered GT wing
	_append_aerofoil_wing(body_st, 1.01, 2.08, 1.82, 0.24, 0.10, 0.14, 0.28)
	body_st.index()
	_body_meshes[VehicleKind.PLAYER_VELOCITY_GT] = body_st.commit()

	var glass_stations: Array = [
		[-0.60, 0.82, 0.74, 0.83, 0.75, 0.84, 0.75, 0.84, 0.71, 0.85, 0.86],
		[-0.14, 0.82, 0.76, 0.84, 0.75, 0.92, 0.72, 1.08, 0.65, 1.18, 1.21],
		[0.46,  0.82, 0.76, 0.84, 0.75, 0.92, 0.71, 1.08, 0.64, 1.17, 1.20],
		[1.04,  0.84, 0.76, 0.86, 0.76, 0.90, 0.74, 0.94, 0.67, 0.96, 0.97],
	]
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(glass_st, glass_stations, true)
	glass_st.index()
	_glass_meshes[VehicleKind.PLAYER_VELOCITY_GT] = glass_st.commit()

	_append_wheel_wells(trim_st, 0.81, 0.83, -1.42, 1.38, 0.34)
	_append_cabin_interior(trim_st, -0.60, 1.04, 0.82, 1.20, 0.75)
	_append_door_handles(trim_st, 0.95, 0.74, 0.16)
	# Door shut lines (front & rear vertical panel seams)
	for side in [-1.0, 1.0]:
		_append_box_to_st(trim_st, Vector3(side * 0.955, 0.56, -0.58), Vector3(0.014, 0.42, 0.018), Vector3(0.08, 0.0, 0.0))
		_append_box_to_st(trim_st, Vector3(side * 0.965, 0.58, 0.48), Vector3(0.014, 0.44, 0.018), Vector3(-0.06, 0.0, 0.0))
		# Carbon side skirts with rear aero winglets
		_append_box_to_st(trim_st, Vector3(side * 0.95, 0.18, -0.02), Vector3(0.14, 0.05, 1.92), Vector3.ZERO)
		_append_box_to_st(trim_st, Vector3(side * 1.01, 0.24, 0.82), Vector3(0.03, 0.12, 0.22), Vector3(-0.15, 0.0, 0.0))
		# Sculpted side air-intake channels & blades
		_append_box_to_st(trim_st, Vector3(side * 0.98, 0.48, 0.52), Vector3(0.07, 0.36, 0.78), Vector3.ZERO)
	# Front carbon splitter + outer canards + mesh grille
	_append_box_to_st(trim_st, Vector3(0.0, 0.16, -2.14), Vector3(1.88, 0.05, 0.52), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(-0.92, 0.22, -2.08), Vector3(0.04, 0.11, 0.30), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.92, 0.22, -2.08), Vector3(0.04, 0.11, 0.30), Vector3.ZERO)
	_append_grille_detail(trim_st, Vector3(0.0, 0.28, -2.26), Vector3(1.24, 0.16, 0.12), "mesh")
	# Swan-neck wing pylons & 5-fin rear diffuser + plate recess
	_append_box_to_st(trim_st, Vector3(-0.42, 0.94, 2.04), Vector3(0.05, 0.16, 0.14), Vector3(-0.20, 0.0, 0.0))
	_append_box_to_st(trim_st, Vector3(0.42, 0.94, 2.04), Vector3(0.05, 0.16, 0.14), Vector3(-0.20, 0.0, 0.0))
	_append_box_to_st(trim_st, Vector3(0.0, 0.25, 2.22), Vector3(1.64, 0.16, 0.20), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.0, 0.48, 2.24), Vector3(0.54, 0.14, 0.04), Vector3.ZERO)
	for fin_x in [-0.52, -0.26, 0.0, 0.26, 0.52]:
		_append_box_to_st(trim_st, Vector3(fin_x, 0.23, 2.27), Vector3(0.032, 0.14, 0.16), Vector3.ZERO)
	for ex_x in [-0.66, -0.52, 0.52, 0.66]:
		_append_exhaust_tip(trim_st, Vector3(ex_x, 0.28, 2.28), 0.052, 0.13)
	_append_box_to_st(trim_st, Vector3(0.0, 0.16, 0.0), Vector3(1.18, 0.05, 4.00), Vector3.ZERO)

	var hl_st := SurfaceTool.new()
	hl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_headlight_cluster(hl_st, trim_st, Vector3(-0.70, 0.49, -2.10), 0.36, 0.078, 0.24, Vector3(-0.16, 0.22, -0.10), "blade")
	_append_headlight_cluster(hl_st, trim_st, Vector3(0.70, 0.49, -2.10), 0.36, 0.078, 0.24, Vector3(-0.16, -0.22, 0.10), "blade")
	hl_st.index()
	_headlight_meshes[VehicleKind.PLAYER_VELOCITY_GT] = hl_st.commit()

	var tl_st := SurfaceTool.new()
	tl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_taillight_cluster(tl_st, trim_st, Vector3(-0.62, 0.68, 2.24), 0.46, 0.085, 0.08, Vector3.ZERO, "blade")
	_append_taillight_cluster(tl_st, trim_st, Vector3(0.62, 0.68, 2.24), 0.46, 0.085, 0.08, Vector3.ZERO, "blade")
	_append_box_to_st(tl_st, Vector3(0.0, 0.68, 2.24), Vector3(0.32, 0.032, 0.06), Vector3.ZERO)
	tl_st.index()
	_taillight_meshes[VehicleKind.PLAYER_VELOCITY_GT] = tl_st.commit()

	trim_st.index()
	_trim_meshes[VehicleKind.PLAYER_VELOCITY_GT] = trim_st.commit()


static func _build_player_thunder_x() -> void:
	# Thunder X: futuristic hypercar wedge (z=-2.36..+2.28, arches at -1.46, +1.40)
	var body_stations: Array = [
		[-2.36, 0.18, 0.48, 0.21, 0.62, 0.28, 0.64, 0.34, 0.38, 0.36, 0.37],
		[-2.10, 0.17, 0.78, 0.22, 0.92, 0.36, 0.90, 0.44, 0.56, 0.49, 0.51],
		[-1.82, 0.17, 0.62, 0.36, 1.00, 0.56, 0.98, 0.62, 0.68, 0.62, 0.64],
		[-1.46, 0.18, 0.58, 0.72, 1.04, 0.74, 1.00, 0.76, 0.72, 0.70, 0.72],
		[-1.04, 0.17, 0.62, 0.36, 0.98, 0.56, 0.97, 0.72, 0.72, 0.76, 0.78],
		[-0.68, 0.17, 0.88, 0.22, 0.96, 0.50, 0.95, 0.74, 0.68, 0.88, 0.90],
		[-0.14, 0.17, 0.90, 0.22, 0.97, 0.52, 0.96, 0.76, 0.58, 1.12, 1.16],
		[0.42,  0.17, 0.90, 0.22, 0.98, 0.54, 0.97, 0.78, 0.58, 1.11, 1.15],
		[0.98,  0.17, 0.62, 0.36, 1.03, 0.58, 1.02, 0.82, 0.68, 0.92, 0.94],
		[1.40,  0.18, 0.58, 0.73, 1.06, 0.76, 1.04, 0.84, 0.74, 0.88, 0.90],
		[1.86,  0.19, 0.66, 0.38, 1.02, 0.60, 1.00, 0.84, 0.74, 0.86, 0.88],
		[2.18,  0.22, 0.88, 0.32, 0.95, 0.56, 0.94, 0.80, 0.70, 0.82, 0.84],
		[2.28,  0.26, 0.80, 0.34, 0.86, 0.52, 0.84, 0.74, 0.64, 0.76, 0.78],
	]
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(body_st, body_stations, true)
	# Twin dorsal vertical tail fins & wide active aero cambered wing
	_append_box_to_st(body_st, Vector3(-0.62, 0.98, 1.72), Vector3(0.06, 0.28, 0.90), Vector3(-0.18, 0.0, 0.0))
	_append_box_to_st(body_st, Vector3(0.62, 0.98, 1.72), Vector3(0.06, 0.28, 0.90), Vector3(-0.18, 0.0, 0.0))
	_append_aerofoil_wing(body_st, 1.08, 2.08, 1.88, 0.30, 0.08, 0.16, 0.34)
	body_st.index()
	_body_meshes[VehicleKind.PLAYER_THUNDER_X] = body_st.commit()

	# Teardrop bubble canopy
	var glass_stations: Array = [
		[-0.72, 0.76, 0.66, 0.77, 0.67, 0.78, 0.66, 0.79, 0.62, 0.80, 0.81],
		[-0.18, 0.76, 0.68, 0.78, 0.66, 0.90, 0.62, 1.04, 0.54, 1.12, 1.15],
		[0.42,  0.76, 0.68, 0.78, 0.66, 0.90, 0.62, 1.04, 0.54, 1.11, 1.14],
		[1.12,  0.78, 0.66, 0.80, 0.65, 0.84, 0.62, 0.88, 0.56, 0.91, 0.92],
	]
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(glass_st, glass_stations, true)
	glass_st.index()
	_glass_meshes[VehicleKind.PLAYER_THUNDER_X] = glass_st.commit()

	var trim_st := SurfaceTool.new()
	trim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_wheel_wells(trim_st, 0.82, 0.85, -1.46, 1.40, 0.34)
	_append_cabin_interior(trim_st, -0.72, 1.12, 0.76, 1.14, 0.66)
	_append_box_to_st(trim_st, Vector3(0.0, 0.15, -2.20), Vector3(1.88, 0.05, 0.54), Vector3.ZERO)
	_append_grille_detail(trim_st, Vector3(0.0, 0.25, -2.30), Vector3(1.16, 0.12, 0.10), "sport")
	_append_box_to_st(trim_st, Vector3(-0.96, 0.16, 0.0), Vector3(0.16, 0.06, 2.00), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.96, 0.16, 0.0), Vector3(0.16, 0.06, 2.00), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.0, 0.24, 2.24), Vector3(1.68, 0.18, 0.22), Vector3.ZERO)
	for fin_x in [-0.52, -0.26, 0.0, 0.26, 0.52]:
		_append_box_to_st(trim_st, Vector3(fin_x, 0.22, 2.29), Vector3(0.035, 0.15, 0.18), Vector3.ZERO)
	# Twin center hex exhaust thrusters
	for ex_x in [-0.18, 0.18]:
		_append_cylinder_to_st(trim_st, Vector3(ex_x, 0.42, 2.28), 0.075, 0.16, 6, Vector3(PI * 0.5, 0.0, 0.0))
	_append_box_to_st(trim_st, Vector3(0.0, 0.15, 0.0), Vector3(1.20, 0.05, 4.10), Vector3.ZERO)

	var hl_st := SurfaceTool.new()
	hl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_headlight_cluster(hl_st, trim_st, Vector3(-0.68, 0.42, -2.14), 0.38, 0.065, 0.26, Vector3(-0.14, 0.28, -0.10), "blade")
	_append_headlight_cluster(hl_st, trim_st, Vector3(0.68, 0.42, -2.14), 0.38, 0.065, 0.26, Vector3(-0.14, -0.28, 0.10), "blade")
	hl_st.index()
	_headlight_meshes[VehicleKind.PLAYER_THUNDER_X] = hl_st.commit()

	var tl_st := SurfaceTool.new()
	tl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box_to_st(tl_st, Vector3(0.0, 0.64, 2.27), Vector3(1.68, 0.050, 0.08), Vector3.ZERO)
	_append_taillight_cluster(tl_st, trim_st, Vector3(-0.74, 0.58, 2.26), 0.22, 0.14, 0.08, Vector3(0.0, 0.0, 0.35), "vertical")
	_append_taillight_cluster(tl_st, trim_st, Vector3(0.74, 0.58, 2.26), 0.22, 0.14, 0.08, Vector3(0.0, 0.0, -0.35), "vertical")
	tl_st.index()
	_taillight_meshes[VehicleKind.PLAYER_THUNDER_X] = tl_st.commit()

	trim_st.index()
	_trim_meshes[VehicleKind.PLAYER_THUNDER_X] = trim_st.commit()


static func _build_player_rough_rider() -> void:
	# Rough Rider: muscular raid SUV / rally truck (z=-2.36..+2.34, heavy wheels at -1.48, +1.46)
	var body_stations: Array = [
		[-2.36, 0.34, 0.68, 0.44, 0.88, 0.64, 0.88, 0.84, 0.68, 0.88, 0.90],
		[-2.04, 0.33, 0.74, 0.60, 1.04, 0.84, 1.02, 0.98, 0.82, 1.02, 1.05],
		[-1.48, 0.34, 0.62, 0.94, 1.08, 0.96, 1.05, 1.04, 0.86, 1.08, 1.10],
		[-0.92, 0.33, 0.92, 0.44, 1.04, 0.78, 1.02, 1.06, 0.86, 1.14, 1.16],
		[-0.32, 0.33, 0.96, 0.42, 1.04, 0.78, 1.02, 1.08, 0.80, 1.76, 1.82],
		[0.78,  0.33, 0.96, 0.42, 1.04, 0.78, 1.02, 1.08, 0.80, 1.76, 1.82],
		[1.46,  0.34, 0.62, 0.94, 1.08, 0.96, 1.05, 1.08, 0.80, 1.66, 1.70],
		[2.02,  0.34, 0.76, 0.60, 1.02, 0.86, 1.00, 1.06, 0.80, 1.38, 1.42],
		[2.34,  0.38, 0.84, 0.48, 0.94, 0.78, 0.92, 1.00, 0.78, 1.10, 1.12],
	]
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(body_st, body_stations, true)
	body_st.index()
	_body_meshes[VehicleKind.PLAYER_ROUGH_RIDER] = body_st.commit()

	var glass_stations: Array = [
		[-0.86, 1.12, 0.84, 1.14, 0.85, 1.16, 0.84, 1.18, 0.79, 1.20, 1.21],
		[-0.30, 1.12, 0.86, 1.14, 0.85, 1.32, 0.82, 1.56, 0.76, 1.72, 1.75],
		[0.78,  1.12, 0.86, 1.14, 0.85, 1.32, 0.82, 1.56, 0.76, 1.72, 1.75],
		[1.56,  1.12, 0.84, 1.14, 0.83, 1.24, 0.80, 1.38, 0.76, 1.48, 1.50],
	]
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(glass_st, glass_stations, true)
	glass_st.index()
	_glass_meshes[VehicleKind.PLAYER_ROUGH_RIDER] = glass_st.commit()

	var trim_st := SurfaceTool.new()
	trim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_wheel_wells(trim_st, 0.88, 0.88, -1.48, 1.46, 0.44)
	_append_cabin_interior(trim_st, -0.86, 1.56, 1.12, 1.75, 0.85)
	_append_door_handles(trim_st, 1.02, 1.02, 0.10)
	_append_sculpted_mirror(trim_st, trim_st, -1.0, Vector3(-1.10, 1.12, -0.58), 1.20)
	_append_sculpted_mirror(trim_st, trim_st, 1.0, Vector3(1.10, 1.12, -0.58), 1.20)
	# Heavy front bull bar, recessed SUV grille & skid plate
	_append_grille_detail(trim_st, Vector3(0.0, 0.78, -2.30), Vector3(1.18, 0.24, 0.14), "suv")
	_append_box_to_st(trim_st, Vector3(0.0, 0.44, -2.38), Vector3(1.88, 0.24, 0.24), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.0, 0.72, -2.42), Vector3(1.36, 0.26, 0.10), Vector3.ZERO)
	# Side steps
	_append_box_to_st(trim_st, Vector3(-1.02, 0.36, 0.0), Vector3(0.14, 0.06, 1.65), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(1.02, 0.36, 0.0), Vector3(0.14, 0.06, 1.65), Vector3.ZERO)
	# Roof rack & roll cage rails
	_append_box_to_st(trim_st, Vector3(-0.68, 1.85, 0.22), Vector3(0.08, 0.08, 1.46), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.68, 1.85, 0.22), Vector3(0.08, 0.08, 1.46), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.0, 1.87, -0.35), Vector3(1.42, 0.08, 0.14), Vector3.ZERO)
	# Rear bumper + spare tire mount on tailgate
	_append_box_to_st(trim_st, Vector3(0.0, 0.46, 2.34), Vector3(1.88, 0.22, 0.20), Vector3.ZERO)
	_append_cylinder_to_st(trim_st, Vector3(0.0, 1.02, 2.40), 0.36, 0.22, 16, Vector3(PI * 0.5, 0.0, 0.0))
	for ex_x in [-0.66, 0.66]:
		_append_cylinder_to_st(trim_st, Vector3(ex_x, 0.38, 2.38), 0.065, 0.16, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_append_box_to_st(trim_st, Vector3(0.0, 0.32, 0.0), Vector3(1.40, 0.10, 4.10), Vector3.ZERO)

	# Headlights + roof LED light bar
	var hl_st := SurfaceTool.new()
	hl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_headlight_cluster(hl_st, trim_st, Vector3(-0.74, 0.84, -2.30), 0.32, 0.14, 0.14, Vector3.ZERO, "heavy")
	_append_headlight_cluster(hl_st, trim_st, Vector3(0.74, 0.84, -2.30), 0.32, 0.14, 0.14, Vector3.ZERO, "heavy")
	_append_box_to_st(hl_st, Vector3(0.0, 1.88, -0.44), Vector3(1.24, 0.08, 0.08), Vector3.ZERO)
	hl_st.index()
	_headlight_meshes[VehicleKind.PLAYER_ROUGH_RIDER] = hl_st.commit()

	var tl_st := SurfaceTool.new()
	tl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_taillight_cluster(tl_st, trim_st, Vector3(-0.82, 0.88, 2.32), 0.24, 0.22, 0.09, Vector3.ZERO, "vertical")
	_append_taillight_cluster(tl_st, trim_st, Vector3(0.82, 0.88, 2.32), 0.24, 0.22, 0.09, Vector3.ZERO, "vertical")
	tl_st.index()
	_taillight_meshes[VehicleKind.PLAYER_ROUGH_RIDER] = tl_st.commit()

	trim_st.index()
	_trim_meshes[VehicleKind.PLAYER_ROUGH_RIDER] = trim_st.commit()


static func _build_compact_car() -> void:
	# Nimble 3.65m hatchback
	var body_stations: Array = [
		[-1.82, 0.22, 0.56, 0.28, 0.68, 0.40, 0.68, 0.52, 0.50, 0.56, 0.58],
		[-1.58, 0.21, 0.62, 0.44, 0.84, 0.62, 0.83, 0.70, 0.66, 0.73, 0.75],
		[-1.18, 0.22, 0.56, 0.72, 0.88, 0.74, 0.86, 0.78, 0.72, 0.81, 0.83],
		[-0.76, 0.21, 0.76, 0.30, 0.86, 0.62, 0.85, 0.82, 0.72, 0.90, 0.92],
		[-0.25, 0.21, 0.82, 0.28, 0.87, 0.60, 0.86, 0.84, 0.66, 1.42, 1.46],
		[0.58,  0.21, 0.82, 0.28, 0.87, 0.60, 0.86, 0.86, 0.66, 1.42, 1.46],
		[1.14,  0.22, 0.56, 0.72, 0.88, 0.74, 0.86, 0.86, 0.68, 1.32, 1.35],
		[1.58,  0.22, 0.62, 0.46, 0.84, 0.66, 0.82, 0.84, 0.68, 1.04, 1.06],
		[1.82,  0.25, 0.68, 0.36, 0.76, 0.58, 0.74, 0.76, 0.62, 0.84, 0.85],
	]
	var glass_stations: Array = [
		[-0.74, 0.86, 0.72, 0.88, 0.73, 0.90, 0.72, 0.92, 0.68, 0.93, 0.94],
		[-0.26, 0.86, 0.74, 0.88, 0.73, 1.04, 0.70, 1.24, 0.63, 1.38, 1.41],
		[0.58,  0.86, 0.74, 0.88, 0.73, 1.04, 0.70, 1.24, 0.63, 1.38, 1.41],
		[1.24,  0.88, 0.74, 0.90, 0.73, 1.00, 0.71, 1.10, 0.65, 1.18, 1.20],
		[1.56,  0.88, 0.72, 0.90, 0.71, 0.94, 0.70, 0.98, 0.64, 1.02, 1.03],
	]
	_finalize_traffic_meshes(VehicleKind.COMPACT, body_stations, glass_stations, 1.50, 3.30, -1.80, 1.80, 0.56, 0.78)


static func _build_sedan_car() -> void:
	# Sleek 4.45m 3-box sedan
	var body_stations: Array = [
		[-2.22, 0.22, 0.58, 0.28, 0.72, 0.40, 0.72, 0.52, 0.54, 0.56, 0.58],
		[-1.95, 0.21, 0.66, 0.42, 0.90, 0.62, 0.89, 0.70, 0.70, 0.72, 0.74],
		[-1.42, 0.22, 0.58, 0.72, 0.93, 0.74, 0.92, 0.78, 0.76, 0.80, 0.82],
		[-0.92, 0.21, 0.82, 0.30, 0.92, 0.60, 0.91, 0.80, 0.76, 0.84, 0.86],
		[-0.36, 0.21, 0.86, 0.28, 0.92, 0.58, 0.91, 0.82, 0.68, 1.38, 1.42],
		[0.54,  0.21, 0.86, 0.28, 0.92, 0.58, 0.91, 0.84, 0.68, 1.38, 1.42],
		[1.16,  0.22, 0.60, 0.70, 0.93, 0.74, 0.92, 0.88, 0.76, 0.94, 0.96],
		[1.68,  0.22, 0.64, 0.52, 0.91, 0.68, 0.90, 0.88, 0.76, 0.92, 0.93],
		[2.10,  0.24, 0.76, 0.36, 0.84, 0.62, 0.82, 0.82, 0.70, 0.86, 0.87],
		[2.22,  0.28, 0.70, 0.38, 0.78, 0.58, 0.76, 0.76, 0.64, 0.80, 0.81],
	]
	var glass_stations: Array = [
		[-0.86, 0.84, 0.76, 0.86, 0.77, 0.88, 0.76, 0.90, 0.71, 0.91, 0.92],
		[-0.34, 0.84, 0.78, 0.86, 0.77, 1.04, 0.73, 1.24, 0.65, 1.36, 1.39],
		[0.54,  0.84, 0.78, 0.86, 0.77, 1.04, 0.73, 1.24, 0.65, 1.36, 1.39],
		[1.12,  0.86, 0.78, 0.88, 0.77, 0.94, 0.75, 0.98, 0.70, 1.00, 1.01],
	]
	_finalize_traffic_meshes(VehicleKind.SEDAN, body_stations, glass_stations, 1.62, 4.00, -2.20, 2.20, 0.56, 0.74)


static func _build_suv_car() -> void:
	# Muscular 4.75m urban SUV
	var body_stations: Array = [
		[-2.36, 0.28, 0.66, 0.36, 0.82, 0.54, 0.82, 0.72, 0.62, 0.76, 0.78],
		[-2.06, 0.27, 0.72, 0.52, 0.98, 0.76, 0.96, 0.90, 0.78, 0.93, 0.95],
		[-1.50, 0.28, 0.62, 0.80, 1.01, 0.84, 0.99, 0.96, 0.82, 0.99, 1.01],
		[-0.95, 0.27, 0.88, 0.36, 0.99, 0.70, 0.98, 0.98, 0.82, 1.04, 1.06],
		[-0.38, 0.27, 0.92, 0.36, 0.99, 0.70, 0.98, 1.02, 0.76, 1.68, 1.73],
		[0.82,  0.27, 0.92, 0.36, 0.99, 0.70, 0.98, 1.02, 0.76, 1.68, 1.73],
		[1.46,  0.28, 0.62, 0.80, 1.01, 0.84, 0.99, 1.02, 0.76, 1.62, 1.66],
		[2.05,  0.28, 0.72, 0.54, 0.97, 0.78, 0.95, 1.00, 0.78, 1.48, 1.50],
		[2.36,  0.32, 0.78, 0.42, 0.88, 0.68, 0.86, 0.94, 0.74, 1.06, 1.08],
	]
	var glass_stations: Array = [
		[-0.90, 1.04, 0.82, 1.06, 0.83, 1.08, 0.82, 1.10, 0.77, 1.11, 1.12],
		[-0.36, 1.04, 0.84, 1.06, 0.83, 1.24, 0.79, 1.48, 0.73, 1.64, 1.67],
		[0.84,  1.04, 0.84, 1.06, 0.83, 1.24, 0.79, 1.48, 0.73, 1.64, 1.67],
		[1.92,  1.04, 0.82, 1.06, 0.81, 1.18, 0.78, 1.32, 0.74, 1.42, 1.44],
	]
	_finalize_traffic_meshes(VehicleKind.SUV, body_stations, glass_stations, 1.74, 4.20, -2.34, 2.34, 0.72, 0.92)


static func _build_delivery_van() -> void:
	# Commercial 5.35m delivery van with sloped cab nose and high cargo box
	var body_stations: Array = [
		[-2.66, 0.30, 0.68, 0.38, 0.86, 0.60, 0.86, 0.82, 0.68, 0.88, 0.90],
		[-2.32, 0.28, 0.74, 0.58, 1.00, 0.84, 0.99, 1.04, 0.82, 1.10, 1.14],
		[-1.70, 0.30, 0.64, 0.94, 1.03, 0.96, 1.02, 1.16, 0.84, 2.08, 2.16],
		[-1.08, 0.28, 0.94, 0.40, 1.02, 0.82, 1.02, 1.20, 0.84, 2.22, 2.28],
		[0.0,   0.28, 0.96, 0.40, 1.02, 0.82, 1.02, 1.24, 0.86, 2.22, 2.28],
		[1.10,  0.28, 0.94, 0.40, 1.02, 0.82, 1.02, 1.24, 0.86, 2.22, 2.28],
		[1.66,  0.30, 0.64, 0.94, 1.03, 0.96, 1.02, 1.24, 0.86, 2.22, 2.28],
		[2.28,  0.30, 0.74, 0.58, 1.01, 0.86, 1.00, 1.24, 0.86, 2.20, 2.26],
		[2.66,  0.32, 0.88, 0.44, 0.96, 0.82, 0.95, 1.24, 0.84, 2.16, 2.20],
	]
	var glass_stations: Array = [
		[-2.18, 1.08, 0.84, 1.10, 0.85, 1.14, 0.84, 1.18, 0.80, 1.22, 1.24],
		[-1.56, 1.14, 0.86, 1.16, 0.86, 1.44, 0.84, 1.76, 0.78, 1.98, 2.02],
		[-0.86, 1.16, 0.86, 1.18, 0.86, 1.44, 0.84, 1.76, 0.78, 1.98, 2.02],
	]
	_finalize_traffic_meshes(VehicleKind.VAN, body_stations, glass_stations, 1.82, 4.80, -2.64, 2.64, 0.66, 0.96)


static func _build_heavy_truck() -> void:
	# 7.60m heavy cab-over cargo truck
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Forward cab (painted) from z=-3.80 to z=-1.75
	var cab_stations: Array = [
		[-3.80, 0.42, 0.82, 0.50, 1.04, 0.88, 1.04, 1.48, 0.92, 2.38, 2.46],
		[-3.48, 0.40, 0.88, 0.72, 1.10, 1.02, 1.09, 1.60, 0.96, 2.64, 2.72],
		[-2.78, 0.42, 0.70, 1.06, 1.12, 1.10, 1.10, 1.64, 0.98, 2.68, 2.76],
		[-2.10, 0.40, 0.96, 0.56, 1.10, 1.04, 1.09, 1.64, 0.98, 2.68, 2.76],
		[-1.80, 0.42, 0.96, 0.56, 1.08, 1.04, 1.08, 1.64, 0.98, 2.64, 2.72],
	]
	_append_loft_to_st(body_st, cab_stations, true, true)
	# Cargo box (chamfered heavy container from z=-1.60 to z=+3.80, keep angular corners)
	var cargo_stations: Array = [
		[-1.60, 0.96, 1.12, 1.02, 1.14, 1.50, 1.14, 2.20, 1.08, 3.06, 3.12],
		[-1.30, 0.96, 1.14, 1.02, 1.15, 1.50, 1.15, 2.20, 1.10, 3.10, 3.15],
		[3.50,  0.96, 1.14, 1.02, 1.15, 1.50, 1.15, 2.20, 1.10, 3.10, 3.15],
		[3.80,  0.96, 1.12, 1.02, 1.13, 1.50, 1.13, 2.20, 1.08, 3.06, 3.12],
	]
	_append_loft_to_st(body_st, cargo_stations, true, false)
	body_st.index()
	_body_meshes[VehicleKind.TRUCK] = body_st.commit()

	# Cab windshield + side glass
	var glass_stations: Array = [
		[-3.74, 1.48, 0.96, 1.52, 0.96, 1.72, 0.95, 2.02, 0.90, 2.24, 2.28],
		[-3.42, 1.50, 0.98, 1.54, 0.98, 1.76, 0.97, 2.08, 0.92, 2.32, 2.36],
		[-2.40, 1.50, 0.98, 1.54, 0.98, 1.76, 0.97, 2.08, 0.92, 2.32, 2.36],
	]
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(glass_st, glass_stations, true)
	glass_st.index()
	_glass_meshes[VehicleKind.TRUCK] = glass_st.commit()

	# Chassis rails, heavy bumpers, wheel wells, louvered truck grille, fuel tanks, rear underride guard, side mirrors
	var trim_st := SurfaceTool.new()
	trim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_wheel_wells(trim_st, 0.92, 0.92, -2.78, 2.45, 0.44)
	_append_cabin_interior(trim_st, -3.74, -2.40, 1.48, 2.36, 0.98)
	_append_box_to_st(trim_st, Vector3(0.0, 0.66, 0.20), Vector3(1.40, 0.48, 6.90), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.0, 0.56, -3.76), Vector3(2.14, 0.34, 0.24), Vector3.ZERO)
	_append_grille_detail(trim_st, Vector3(0.0, 1.06, -3.76), Vector3(1.48, 0.42, 0.14), "truck")
	# Side fuel tanks
	_append_cylinder_to_st(trim_st, Vector3(-0.92, 0.64, -0.40), 0.26, 1.35, 12, Vector3(PI * 0.5, 0.0, 0.0))
	_append_cylinder_to_st(trim_st, Vector3(0.92, 0.64, -0.40), 0.26, 1.35, 12, Vector3(PI * 0.5, 0.0, 0.0))
	# Rear bumper & underride bar
	_append_box_to_st(trim_st, Vector3(0.0, 0.62, 3.78), Vector3(2.18, 0.24, 0.18), Vector3.ZERO)
	# Big side mirrors
	_append_box_to_st(trim_st, Vector3(-1.22, 1.92, -3.40), Vector3(0.14, 0.42, 0.16), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(1.22, 1.92, -3.40), Vector3(0.14, 0.42, 0.16), Vector3.ZERO)
	# Rear roll-up door trim ribs
	_append_box_to_st(trim_st, Vector3(0.0, 2.02, 3.81), Vector3(1.88, 1.85, 0.05), Vector3.ZERO)

	# Headlights
	var hl_st := SurfaceTool.new()
	hl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_headlight_cluster(hl_st, trim_st, Vector3(-0.82, 0.78, -3.80), 0.32, 0.14, 0.10, Vector3.ZERO, "heavy")
	_append_headlight_cluster(hl_st, trim_st, Vector3(0.82, 0.78, -3.80), 0.32, 0.14, 0.10, Vector3.ZERO, "heavy")
	hl_st.index()
	_headlight_meshes[VehicleKind.TRUCK] = hl_st.commit()

	# Taillights + top clearance lights
	var tl_st := SurfaceTool.new()
	tl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_taillight_cluster(tl_st, trim_st, Vector3(-0.90, 0.82, 3.82), 0.34, 0.14, 0.08, Vector3.ZERO, "blade")
	_append_taillight_cluster(tl_st, trim_st, Vector3(0.90, 0.82, 3.82), 0.34, 0.14, 0.08, Vector3.ZERO, "blade")
	for cx in [-0.75, 0.0, 0.75]:
		_append_box_to_st(tl_st, Vector3(cx, 3.04, 3.80), Vector3(0.14, 0.06, 0.06), Vector3.ZERO)
	tl_st.index()
	_taillight_meshes[VehicleKind.TRUCK] = tl_st.commit()

	trim_st.index()
	_trim_meshes[VehicleKind.TRUCK] = trim_st.commit()


static func _finalize_traffic_meshes(
		kind: int,
		body_stations: Array,
		glass_stations: Array,
		bumper_w: float,
		underbody_len: float,
		z_front: float,
		z_rear: float,
		hl_y: float,
		tl_y: float
) -> void:
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(body_st, body_stations, true)
	body_st.index()
	_body_meshes[kind] = body_st.commit()

	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(glass_st, glass_stations, true)
	glass_st.index()
	_glass_meshes[kind] = glass_st.commit()

	var trim_st := SurfaceTool.new()
	trim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		VehicleKind.COMPACT:
			_append_wheel_wells(trim_st, 0.74, 0.74, -1.16, 1.14, 0.34)
			_append_cabin_interior(trim_st, -0.74, 1.56, 0.86, 1.41, 0.73)
			_append_door_handles(trim_st, 0.86, 0.80, 0.12)
			_append_grille_detail(trim_st, Vector3(0.0, 0.34, z_front + 0.02), Vector3(bumper_w * 0.60, 0.16, 0.12), "mesh")
		VehicleKind.SEDAN:
			_append_wheel_wells(trim_st, 0.78, 0.78, -1.40, 1.24, 0.34)
			_append_cabin_interior(trim_st, -0.86, 1.12, 0.84, 1.39, 0.77)
			_append_door_handles(trim_st, 0.91, 0.78, 0.10)
			_append_grille_detail(trim_st, Vector3(0.0, 0.34, z_front + 0.02), Vector3(bumper_w * 0.62, 0.16, 0.12), "sport")
		VehicleKind.SUV:
			_append_wheel_wells(trim_st, 0.83, 0.83, -1.48, 1.44, 0.34)
			_append_cabin_interior(trim_st, -0.90, 1.92, 1.04, 1.67, 0.83)
			_append_door_handles(trim_st, 0.98, 0.98, 0.18)
			_append_grille_detail(trim_st, Vector3(0.0, 0.44, z_front + 0.02), Vector3(bumper_w * 0.62, 0.24, 0.14), "suv")
		_:
			_append_wheel_wells(trim_st, 0.85, 0.85, -1.68, 1.66, 0.44)
			_append_cabin_interior(trim_st, -2.18, -0.86, 1.08, 2.02, 0.86)
			_append_door_handles(trim_st, 1.02, 1.12, -1.00)
			_append_grille_detail(trim_st, Vector3(0.0, 0.42, z_front + 0.02), Vector3(bumper_w * 0.66, 0.22, 0.14), "truck")

	_append_box_to_st(trim_st, Vector3(0.0, 0.22, 0.0), Vector3(bumper_w * 0.72, 0.08, underbody_len), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.0, 0.30, z_rear - 0.02), Vector3(bumper_w * 0.78, 0.14, 0.12), Vector3.ZERO)

	var hl_st := SurfaceTool.new()
	hl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lx: float = bumper_w * 0.36
	var hl_style: String = "heavy" if (kind == VehicleKind.SUV or kind == VehicleKind.VAN) else "blade"
	_append_headlight_cluster(hl_st, trim_st, Vector3(-lx, hl_y, z_front + 0.08), 0.28, 0.11, 0.14, Vector3.ZERO, hl_style)
	_append_headlight_cluster(hl_st, trim_st, Vector3(lx, hl_y, z_front + 0.08), 0.28, 0.11, 0.14, Vector3.ZERO, hl_style)
	hl_st.index()
	_headlight_meshes[kind] = hl_st.commit()

	var tl_st := SurfaceTool.new()
	tl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tl_style: String = "vertical" if (kind == VehicleKind.COMPACT or kind == VehicleKind.VAN or kind == VehicleKind.SUV) else "blade"
	_append_taillight_cluster(tl_st, trim_st, Vector3(-lx, tl_y, z_rear - 0.04), 0.32, 0.12, 0.10, Vector3.ZERO, tl_style)
	_append_taillight_cluster(tl_st, trim_st, Vector3(lx, tl_y, z_rear - 0.04), 0.32, 0.12, 0.10, Vector3.ZERO, tl_style)
	tl_st.index()
	_taillight_meshes[kind] = tl_st.commit()

	trim_st.index()
	_trim_meshes[kind] = trim_st.commit()


static func _station_ring_points(st_data: Array, smooth_profile: bool = true) -> Dictionary:
	var z: float = float(st_data[0])
	var y_bot: float = float(st_data[1])
	var w_rocker: float = float(st_data[2])
	var y_rocker: float = float(st_data[3])
	var w_fender: float = float(st_data[4])
	var y_fender: float = float(st_data[5])
	var w_shoulder: float = float(st_data[6])
	var y_shoulder: float = float(st_data[7])
	var w_roof: float = float(st_data[8])
	var y_roof_edge: float = float(st_data[9])
	var y_roof_top: float = float(st_data[10])

	if not smooth_profile:
		var right_ang: Array[Vector3] = [
			Vector3(0.0, y_bot, z),
			Vector3(w_rocker, y_rocker, z),
			Vector3(w_fender, y_fender, z),
			Vector3(w_shoulder, y_shoulder, z),
			Vector3(w_roof, y_roof_edge, z),
			Vector3(0.0, y_roof_top, z),
		]
		var left_ang: Array[Vector3] = [
			Vector3(0.0, y_bot, z),
			Vector3(-w_rocker, y_rocker, z),
			Vector3(-w_fender, y_fender, z),
			Vector3(-w_shoulder, y_shoulder, z),
			Vector3(-w_roof, y_roof_edge, z),
			Vector3(0.0, y_roof_top, z),
		]
		return {"right": right_ang, "left": left_ang, "z": z}

	# 10-point contoured automotive cross-section per side for smooth compound curvature
	var mid_body_bulge: float = maxf(w_fender, w_shoulder) * 0.018
	var roof_crown_w: float = w_roof * 0.46
	var roof_crown_y: float = lerpf(y_roof_edge, y_roof_top, 0.78)
	var right_pts: Array[Vector3] = [
		Vector3(0.0, y_bot, z),
		Vector3(w_rocker * 0.72, lerpf(y_bot, y_rocker, 0.24), z),
		Vector3(w_rocker, y_rocker, z),
		Vector3(lerpf(w_rocker, w_fender, 0.72), lerpf(y_rocker, y_fender, 0.48), z),
		Vector3(w_fender, y_fender, z),
		Vector3(lerpf(w_fender, w_shoulder, 0.52) + mid_body_bulge, lerpf(y_fender, y_shoulder, 0.52), z),
		Vector3(w_shoulder, y_shoulder, z),
		Vector3(lerpf(w_shoulder, w_roof, 0.48), lerpf(y_shoulder, y_roof_edge, 0.52), z),
		Vector3(w_roof, y_roof_edge, z),
		Vector3(roof_crown_w, roof_crown_y, z),
		Vector3(0.0, y_roof_top, z),
	]
	var left_pts: Array[Vector3] = []
	left_pts.resize(right_pts.size())
	for idx in range(right_pts.size()):
		var rp: Vector3 = right_pts[idx]
		left_pts[idx] = Vector3(-rp.x, rp.y, rp.z)
	return {"right": right_pts, "left": left_pts, "z": z}


static func _subdivide_stations_smooth(stations: Array) -> Array:
	if stations.size() < 3:
		return stations.duplicate(true)

	var out: Array = []
	for i in range(stations.size() - 1):
		var s1: Array = stations[i]
		var s2: Array = stations[i + 1]
		var s0: Array = stations[maxi(0, i - 1)]
		var s3: Array = stations[mini(stations.size() - 1, i + 2)]
		out.append(s1)

		# Catmull-Rom midpoint (t = 0.5) with monotonic bounds to avoid overshoot around wheel arches
		var mid: Array = []
		mid.resize(11)
		for k in range(11):
			var p0: float = float(s0[k])
			var p1: float = float(s1[k])
			var p2: float = float(s2[k])
			var p3: float = float(s3[k])
			var val: float = 0.5 * ((2.0 * p1) + (-p0 + p2) * 0.5 + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * 0.25 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * 0.125)
			var lo: float = minf(p1, p2)
			var hi: float = maxf(p1, p2)
			if k == 0:
				mid[k] = lerpf(p1, p2, 0.5)
			elif k == 3:
				# Allow gentle arch rounding while preventing dipping below floor
				mid[k] = clampf(val, maxf(float(mid[1]), lo - 0.04), hi + 0.06)
			else:
				mid[k] = clampf(val, lo - 0.02, hi + 0.02)
		out.append(mid)
	out.append(stations[stations.size() - 1])
	return out


static func _make_bumper_tuck_ring(base_ring: Dictionary, z_offset: float) -> Dictionary:
	var r_src: Array = base_ring["right"]
	var l_src: Array = base_ring["left"]
	var y_sum: float = 0.0
	for p in r_src:
		y_sum += p.y
	var y_mid: float = y_sum / float(r_src.size())

	var r_out: Array[Vector3] = []
	var l_out: Array[Vector3] = []
	for i in range(r_src.size()):
		var rp: Vector3 = r_src[i]
		var lp: Vector3 = l_src[i]
		r_out.append(Vector3(rp.x * 0.84, lerpf(rp.y, y_mid, 0.22), rp.z + z_offset))
		l_out.append(Vector3(lp.x * 0.84, lerpf(lp.y, y_mid, 0.22), lp.z + z_offset))
	return {"right": r_out, "left": l_out, "z": float(base_ring["z"]) + z_offset}


static func _append_loft_to_st(target_st: SurfaceTool, stations: Array, cap_ends: bool, smooth_loft: bool = true) -> void:
	# Generate loft normals in an isolated SurfaceTool so subsequent BoxMesh accessories
	# retain their crisp flat per-face normals when indexed into target_st.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var work_stations: Array = _subdivide_stations_smooth(stations) if smooth_loft else stations
	var rings: Array = []
	for s in work_stations:
		rings.append(_station_ring_points(s, smooth_loft))

	if smooth_loft and cap_ends and rings.size() >= 2:
		var front_tuck: Dictionary = _make_bumper_tuck_ring(rings[0], -0.032)
		var rear_tuck: Dictionary = _make_bumper_tuck_ring(rings[rings.size() - 1], 0.032)
		rings.insert(0, front_tuck)
		rings.append(rear_tuck)

	var num_pts: int = (rings[0]["right"] as Array).size()
	var z_min: float = float(rings[0]["z"])
	var z_max: float = float(rings[rings.size() - 1]["z"])
	var z_span: float = maxf(0.01, z_max - z_min)
	var v_scale: float = z_span * 0.28

	# Continuous seam-free UVs across the roof (u=0.5 at centerline top, 0.0 at left floor, 1.0 at right floor)
	st.set_smooth_group(0 if smooth_loft else -1)
	for s_idx in range(rings.size() - 1):
		var r0: Array = rings[s_idx]["right"]
		var r1: Array = rings[s_idx + 1]["right"]
		var l0: Array = rings[s_idx]["left"]
		var l1: Array = rings[s_idx + 1]["left"]
		var v0: float = ((float(rings[s_idx]["z"]) - z_min) / z_span) * v_scale
		var v1: float = ((float(rings[s_idx + 1]["z"]) - z_min) / z_span) * v_scale

		for i in range(num_pts - 1):
			var frac0: float = float(i) / float(num_pts - 1)
			var frac1: float = float(i + 1) / float(num_pts - 1)
			var ur0: float = 1.0 - frac0 * 0.5
			var ur1: float = 1.0 - frac1 * 0.5
			var ul0: float = frac0 * 0.5
			var ul1: float = frac1 * 0.5

			# Right side (+X outward)
			_add_tri_uv(st, r1[i + 1], r0[i + 1], r0[i], Vector2(ur1, v1), Vector2(ur1, v0), Vector2(ur0, v0))
			_add_tri_uv(st, r1[i + 1], r0[i], r1[i], Vector2(ur1, v1), Vector2(ur0, v0), Vector2(ur0, v1))
			# Left side (-X outward)
			_add_tri_uv(st, l0[i + 1], l1[i + 1], l1[i], Vector2(ul1, v0), Vector2(ul1, v1), Vector2(ul0, v1))
			_add_tri_uv(st, l0[i + 1], l1[i], l0[i], Vector2(ul1, v0), Vector2(ul0, v1), Vector2(ul0, v0))

	if cap_ends and rings.size() >= 2:
		st.set_smooth_group(-1)
		var rf: Array = rings[0]["right"]
		var lf: Array = rings[0]["left"]
		for i in range(num_pts - 1):
			var uv_rf0 := Vector2(0.5 + rf[i].x * 0.35, 0.2 + rf[i].y * 0.35)
			var uv_rf1 := Vector2(0.5 + rf[i + 1].x * 0.35, 0.2 + rf[i + 1].y * 0.35)
			var uv_lf0 := Vector2(0.5 + lf[i].x * 0.35, 0.2 + lf[i].y * 0.35)
			var uv_lf1 := Vector2(0.5 + lf[i + 1].x * 0.35, 0.2 + lf[i + 1].y * 0.35)
			_add_tri_uv(st, rf[i], rf[i + 1], lf[i + 1], uv_rf0, uv_rf1, uv_lf1)
			_add_tri_uv(st, rf[i], lf[i + 1], lf[i], uv_rf0, uv_lf1, uv_lf0)

		var rr: Array = rings[rings.size() - 1]["right"]
		var lr: Array = rings[rings.size() - 1]["left"]
		for i in range(num_pts - 1):
			var uv_rr0 := Vector2(0.5 + rr[i].x * 0.35, 0.2 + rr[i].y * 0.35)
			var uv_rr1 := Vector2(0.5 + rr[i + 1].x * 0.35, 0.2 + rr[i + 1].y * 0.35)
			var uv_lr0 := Vector2(0.5 + lr[i].x * 0.35, 0.2 + lr[i].y * 0.35)
			var uv_lr1 := Vector2(0.5 + lr[i + 1].x * 0.35, 0.2 + lr[i + 1].y * 0.35)
			_add_tri_uv(st, lr[i], lr[i + 1], rr[i + 1], uv_lr0, uv_lr1, uv_rr1)
			_add_tri_uv(st, lr[i], rr[i + 1], rr[i], uv_lr0, uv_rr1, uv_rr0)
	if smooth_loft:
		st.index()
	st.set_smooth_group(-1)
	st.generate_normals()
	var loft_mesh: ArrayMesh = st.commit()
	target_st.append_from(loft_mesh, 0, Transform3D.IDENTITY)


static func _add_tri_uv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, uv_a: Vector2, uv_b: Vector2, uv_c: Vector2) -> void:
	st.set_uv(uv_a)
	st.add_vertex(a)
	st.set_uv(uv_b)
	st.add_vertex(b)
	st.set_uv(uv_c)
	st.add_vertex(c)


static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func _append_box_to_st(st: SurfaceTool, center: Vector3, size: Vector3, rot_euler: Vector3) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	var basis := Basis.from_euler(rot_euler)
	var xform := Transform3D(basis, center)
	st.append_from(bm, 0, xform)


static func _append_cylinder_to_st(
		st: SurfaceTool,
		center: Vector3,
		radius: float,
		height: float,
		radial_segments: int,
		rot_euler: Vector3
) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = radial_segments
	var basis := Basis.from_euler(rot_euler)
	var xform := Transform3D(basis, center)
	st.append_from(cm, 0, xform)


static func _append_wheel_wells(
		trim_st: SurfaceTool,
		wxf: float,
		wxr: float,
		wzf: float,
		wzr: float,
		wheel_r: float
) -> void:
	# Tucked 9-segment circular inner wheel-well liners behind all 4 wheels (never protrudes through fenders)
	var arch_r: float = wheel_r + 0.026
	var liner_w: float = 0.22 if wheel_r < 0.42 else 0.28
	var seg_len: float = arch_r * 0.35
	var coords: Array = [
		[-wxf, wzf],
		[wxf, wzf],
		[-wxr, wzr],
		[wxr, wzr],
	]
	for c in coords:
		var wx: float = float(c[0])
		var wz: float = float(c[1])
		var side_sign: float = signf(wx)
		var liner_x: float = wx - side_sign * 0.07
		var inner_wall_x: float = wx - side_sign * (liner_w * 0.52 + 0.04)
		# Inner bulkhead wall preventing see-through under fenders, kept above rocker bottom
		var wall_h: float = arch_r * 0.96
		var wall_y: float = maxf(0.22 + wall_h * 0.5, wheel_r + 0.02)
		_append_box_to_st(trim_st, Vector3(inner_wall_x, wall_y, wz), Vector3(0.035, wall_h, arch_r * 1.82), Vector3.ZERO)
		# 9-plate smooth circular arch liner hood (-72 deg to +72 deg)
		for step in range(-4, 5):
			var ang: float = deg_to_rad(float(step) * 18.0)
			var py: float = wheel_r + cos(ang) * arch_r
			var pz: float = wz + sin(ang) * arch_r
			_append_box_to_st(trim_st, Vector3(liner_x, py, pz), Vector3(liner_w, 0.022, seg_len), Vector3(-ang, 0.0, 0.0))


static func _append_door_handles(trim_st: SurfaceTool, half_w: float, y_pos: float, z_pos: float) -> void:
	for side in [-1.0, 1.0]:
		_append_box_to_st(trim_st, Vector3(side * (half_w + 0.012), y_pos, z_pos), Vector3(0.03, 0.036, 0.19), Vector3.ZERO)


static func _append_sculpted_mirror(
		body_st: SurfaceTool,
		trim_st: SurfaceTool,
		side_sign: float,
		pos: Vector3,
		scale_mult: float = 1.0
) -> void:
	# Aerodynamic tapered mirror housing firmly anchored into the door shoulder
	var s: float = scale_mult
	_append_box_to_st(trim_st, pos + Vector3(-side_sign * 0.10 * s, -0.025 * s, 0.01 * s), Vector3(0.18 * s, 0.032 * s, 0.055 * s), Vector3(0.0, 0.0, -side_sign * 0.24))
	_append_box_to_st(body_st, pos, Vector3(0.15 * s, 0.074 * s, 0.13 * s), Vector3(0.0, side_sign * -0.18, side_sign * 0.06))
	_append_box_to_st(body_st, pos + Vector3(side_sign * 0.03 * s, 0.004 * s, -0.025 * s), Vector3(0.095 * s, 0.056 * s, 0.085 * s), Vector3(0.0, side_sign * -0.30, side_sign * 0.08))
	_append_box_to_st(trim_st, pos + Vector3(0.0, 0.0, 0.056 * s), Vector3(0.12 * s, 0.054 * s, 0.02 * s), Vector3(0.0, side_sign * -0.18, side_sign * 0.06))


static func _append_aerofoil_wing(
		body_st: SurfaceTool,
		y_pos: float,
		z_pos: float,
		span: float,
		chord: float,
		aoa_rad: float,
		endplate_h: float,
		endplate_len: float
) -> void:
	# Multi-element cambered GT wing (main plane + trailing gurney flap + swept endplates)
	_append_box_to_st(body_st, Vector3(0.0, y_pos, z_pos), Vector3(span, 0.036, chord), Vector3(aoa_rad, 0.0, 0.0))
	_append_box_to_st(body_st, Vector3(0.0, y_pos + 0.022, z_pos + chord * 0.42), Vector3(span * 0.98, 0.024, chord * 0.24), Vector3(aoa_rad + 0.18, 0.0, 0.0))
	var ep_x: float = span * 0.505
	_append_box_to_st(body_st, Vector3(-ep_x, y_pos - 0.01, z_pos + 0.01), Vector3(0.038, endplate_h, endplate_len), Vector3(aoa_rad * 0.75, 0.0, 0.0))
	_append_box_to_st(body_st, Vector3(ep_x, y_pos - 0.01, z_pos + 0.01), Vector3(0.038, endplate_h, endplate_len), Vector3(aoa_rad * 0.75, 0.0, 0.0))


static func _append_exhaust_tip(trim_st: SurfaceTool, pos: Vector3, radius: float, length: float) -> void:
	# Stepped outer exhaust bezel + recessed inner pipe bore
	_append_cylinder_to_st(trim_st, pos, radius, length, 12, Vector3(PI * 0.5, 0.0, 0.0))
	_append_cylinder_to_st(trim_st, pos + Vector3(0.0, 0.0, length * 0.20), radius * 0.78, length * 0.75, 10, Vector3(PI * 0.5, 0.0, 0.0))


static func _append_cabin_interior(
		trim_st: SurfaceTool,
		z_front: float,
		z_rear: float,
		y_base: float,
		y_top: float,
		half_w: float,
		single_seat: bool = false
) -> void:
	# Dashboard cowl, center console, steering wheel, sport seats & B-pillars visible through smoked glass
	var cab_h: float = maxf(0.28, y_top - y_base)
	var z_dash: float = lerpf(z_front, z_rear, 0.22)
	var z_seat: float = lerpf(z_front, z_rear, 0.56)
	var y_dash: float = y_base + cab_h * 0.20
	# Dashboard + center console
	_append_box_to_st(trim_st, Vector3(0.0, y_dash, z_dash), Vector3(half_w * 1.62, cab_h * 0.26, 0.30), Vector3(0.14, 0.0, 0.0))
	_append_box_to_st(trim_st, Vector3(0.0, y_base - 0.04, lerpf(z_dash, z_seat, 0.5)), Vector3(0.18, 0.14, absf(z_seat - z_dash) * 1.05), Vector3.ZERO)
	# Steering column + angled steering wheel rim
	var sw_x: float = 0.0 if single_seat else -half_w * 0.44
	var sw_pos := Vector3(sw_x, y_dash + cab_h * 0.14, z_dash + 0.17)
	_append_cylinder_to_st(trim_st, sw_pos + Vector3(0.0, -0.04, -0.07), 0.025, 0.16, 8, Vector3(1.15, 0.0, 0.0))
	var sw_r: float = minf(0.135, half_w * 0.24)
	for i in range(8):
		var ang: float = TAU * float(i) / 8.0
		var p := sw_pos + Vector3(cos(ang) * sw_r, sin(ang) * sw_r * 0.88, -sin(ang) * sw_r * 0.35)
		_append_box_to_st(trim_st, p, Vector3(0.024, 0.024, 0.024), Vector3(0.38, 0.0, ang))
	# Sport bucket seat(s) with headrest
	var seat_xs: Array = [0.0] if single_seat else [-half_w * 0.44, half_w * 0.44]
	var seat_w: float = minf(0.38, half_w * 0.66)
	for sx in seat_xs:
		_append_box_to_st(trim_st, Vector3(float(sx), y_base + cab_h * 0.04, z_seat - 0.04), Vector3(seat_w, 0.10, 0.36), Vector3(-0.08, 0.0, 0.0))
		_append_box_to_st(trim_st, Vector3(float(sx), y_base + cab_h * 0.34, z_seat + 0.14), Vector3(seat_w * 0.92, cab_h * 0.46, 0.11), Vector3(-0.24, 0.0, 0.0))
		_append_box_to_st(trim_st, Vector3(float(sx), y_base + cab_h * 0.62, z_seat + 0.19), Vector3(seat_w * 0.56, cab_h * 0.20, 0.09), Vector3(-0.14, 0.0, 0.0))
	# Subtle B-pillar window mullions on left & right
	var z_mid: float = lerpf(z_front, z_rear, 0.50)
	for side in [-1.0, 1.0]:
		_append_box_to_st(trim_st, Vector3(side * half_w * 0.95, y_base + cab_h * 0.46, z_mid), Vector3(0.035, cab_h * 0.78, 0.09), Vector3(0.0, 0.0, side * 0.18))


static func _append_grille_detail(
		trim_st: SurfaceTool,
		center: Vector3,
		size: Vector3,
		style: String = "sport"
) -> void:
	# Recessed dark housing frame + pattern bars
	_append_box_to_st(trim_st, center, Vector3(size.x, size.y, size.z), Vector3.ZERO)
	var bar_z: float = center.z - size.z * 0.42
	match style:
		"suv":
			# Bold horizontal bars + vertical upright slats
			for sy in [-0.28, 0.0, 0.28]:
				_append_box_to_st(trim_st, Vector3(center.x, center.y + size.y * sy, bar_z), Vector3(size.x * 0.94, 0.025, 0.04), Vector3.ZERO)
			for sx in [-0.34, -0.17, 0.0, 0.17, 0.34]:
				_append_box_to_st(trim_st, Vector3(center.x + size.x * sx, center.y, bar_z), Vector3(0.032, size.y * 0.88, 0.04), Vector3.ZERO)
		"truck":
			# Heavy-duty horizontal louvers + central spine
			for sy in [-0.32, -0.11, 0.11, 0.32]:
				_append_box_to_st(trim_st, Vector3(center.x, center.y + size.y * sy, bar_z), Vector3(size.x * 0.96, 0.035, 0.045), Vector3.ZERO)
			_append_box_to_st(trim_st, Vector3(center.x, center.y, bar_z), Vector3(0.06, size.y * 0.92, 0.05), Vector3.ZERO)
		"mesh":
			# Cross-slat mesh grille
			for sy in [-0.24, 0.0, 0.24]:
				_append_box_to_st(trim_st, Vector3(center.x, center.y + size.y * sy, bar_z), Vector3(size.x * 0.94, 0.020, 0.035), Vector3.ZERO)
			for sx in [-0.28, 0.0, 0.28]:
				_append_box_to_st(trim_st, Vector3(center.x + size.x * sx, center.y, bar_z), Vector3(0.024, size.y * 0.86, 0.035), Vector3.ZERO)
		_:
			# Sport horizontal aero strakes + center splitter vane
			for sy in [-0.26, 0.26]:
				_append_box_to_st(trim_st, Vector3(center.x, center.y + size.y * sy, bar_z), Vector3(size.x * 0.94, 0.022, 0.035), Vector3.ZERO)
			_append_box_to_st(trim_st, Vector3(center.x, center.y, bar_z), Vector3(size.x * 0.86, 0.024, 0.04), Vector3.ZERO)


static func _append_headlight_cluster(
		hl_st: SurfaceTool,
		trim_st: SurfaceTool,
		pos: Vector3,
		w: float,
		h: float,
		depth: float,
		rot_euler: Vector3,
		style: String = "blade"
) -> void:
	# Recessed dark housing bezel behind emissive LED projector elements
	_append_box_to_st(trim_st, pos + Vector3(0.0, 0.0, 0.025), Vector3(w * 1.14, h * 1.32, depth * 0.94), rot_euler)
	match style:
		"twin_round":
			_append_cylinder_to_st(hl_st, pos + Vector3(-w * 0.22, 0.0, -0.01), h * 0.42, depth * 0.72, 12, Vector3(PI * 0.5, 0.0, 0.0))
			_append_cylinder_to_st(hl_st, pos + Vector3(w * 0.22, 0.0, -0.01), h * 0.34, depth * 0.72, 12, Vector3(PI * 0.5, 0.0, 0.0))
			_append_box_to_st(hl_st, pos + Vector3(0.0, -h * 0.45, -0.02), Vector3(w * 0.88, h * 0.18, depth * 0.55), rot_euler)
		"heavy":
			_append_box_to_st(hl_st, pos + Vector3(0.0, h * 0.12, -0.01), Vector3(w * 0.92, h * 0.52, depth * 0.75), rot_euler)
			_append_box_to_st(hl_st, pos + Vector3(0.0, -h * 0.34, -0.015), Vector3(w * 0.96, h * 0.20, depth * 0.65), rot_euler)
		_:
			# Dual cylindrical projector optics + crisp lower & outer DRL light-blade
			var proj_r: float = maxf(0.024, minf(w * 0.15, h * 0.40))
			_append_cylinder_to_st(hl_st, pos + Vector3(-w * 0.18, h * 0.10, -0.008), proj_r, depth * 0.68, 10, Vector3(PI * 0.5, rot_euler.y, 0.0))
			_append_cylinder_to_st(hl_st, pos + Vector3(w * 0.18, h * 0.10, -0.008), proj_r * 0.92, depth * 0.68, 10, Vector3(PI * 0.5, rot_euler.y, 0.0))
			_append_box_to_st(hl_st, pos + Vector3(0.0, -h * 0.34, -0.016), Vector3(w * 0.98, h * 0.22, depth * 0.72), rot_euler)


static func _append_taillight_cluster(
		tl_st: SurfaceTool,
		trim_st: SurfaceTool,
		pos: Vector3,
		w: float,
		h: float,
		depth: float,
		rot_euler: Vector3,
		style: String = "blade"
) -> void:
	_append_box_to_st(trim_st, pos + Vector3(0.0, 0.0, -0.02), Vector3(w * 1.14, h * 1.28, depth * 0.92), rot_euler)
	if style == "vertical":
		_append_box_to_st(tl_st, pos + Vector3(0.0, h * 0.22, 0.01), Vector3(w * 0.84, h * 0.34, depth * 0.82), rot_euler)
		_append_box_to_st(tl_st, pos + Vector3(0.0, -h * 0.02, 0.005), Vector3(w * 0.64, h * 0.16, depth * 0.72), rot_euler)
		_append_box_to_st(tl_st, pos + Vector3(0.0, -h * 0.26, 0.01), Vector3(w * 0.84, h * 0.24, depth * 0.82), rot_euler)
	else:
		# Sculpted upper signature LED blade + lower brake bar + inner separator housing
		_append_box_to_st(tl_st, pos + Vector3(0.0, h * 0.22, 0.012), Vector3(w * 0.96, h * 0.26, depth * 0.82), rot_euler)
		_append_box_to_st(tl_st, pos + Vector3(0.0, -h * 0.20, 0.012), Vector3(w * 0.82, h * 0.22, depth * 0.82), rot_euler)
		_append_box_to_st(tl_st, pos + Vector3(signf(pos.x) * w * 0.42, 0.0, 0.01), Vector3(w * 0.12, h * 0.74, depth * 0.82), rot_euler)


static func _build_lathed_tire(outer_r: float, width: float, rim_r: float, segs: int) -> ArrayMesh:
	# Rounded sidewall tire profile revolved around X axis (wheel axle is X),
	# with bead lip, sidewall bulge, shoulder taper, dual rain grooves, and valid UVs.
	var hw: float = width * 0.5
	var tread_r: float = outer_r
	var is_offroad: bool = (outer_r >= 0.42)
	var groove_d: float = 0.014 if is_offroad else 0.008
	var shoulder_r: float = outer_r - (0.030 if is_offroad else 0.022)
	var mid_sw_r: float = lerpf(rim_r, tread_r, 0.48)
	var profile: Array[Vector2] = [
		Vector2(-hw * 0.85, rim_r * 0.98),
		Vector2(-hw * 0.96, rim_r + 0.016),
		Vector2(-hw * 1.02, mid_sw_r),
		Vector2(-hw * 0.90, shoulder_r),
		Vector2(-hw * 0.68, tread_r),
		Vector2(-hw * 0.34, tread_r),
		Vector2(-hw * 0.26, tread_r - groove_d),
		Vector2(-hw * 0.18, tread_r),
		Vector2(hw * 0.18, tread_r),
		Vector2(hw * 0.26, tread_r - groove_d),
		Vector2(hw * 0.34, tread_r),
		Vector2(hw * 0.68, tread_r),
		Vector2(hw * 0.90, shoulder_r),
		Vector2(hw * 1.02, mid_sw_r),
		Vector2(hw * 0.96, rim_r + 0.016),
		Vector2(hw * 0.85, rim_r * 0.98),
	]

	var lathe_st := SurfaceTool.new()
	lathe_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	lathe_st.set_smooth_group(0)
	var prof_max: float = float(profile.size() - 1)
	for s in range(segs):
		var u0: float = float(s) / float(segs)
		var u1: float = float(s + 1) / float(segs)
		var a0: float = TAU * u0
		var a1: float = TAU * u1
		var c0: float = cos(a0)
		var sn0: float = sin(a0)
		var c1: float = cos(a1)
		var sn1: float = sin(a1)
		for i in range(profile.size() - 1):
			var p0: Vector2 = profile[i]
			var p1: Vector2 = profile[i + 1]
			var v_uv0: float = float(i) / prof_max
			var v_uv1: float = float(i + 1) / prof_max
			var v00 := Vector3(p0.x, p0.y * c0, p0.y * sn0)
			var v01 := Vector3(p0.x, p0.y * c1, p0.y * sn1)
			var v10 := Vector3(p1.x, p1.y * c0, p1.y * sn0)
			var v11 := Vector3(p1.x, p1.y * c1, p1.y * sn1)
			_add_tri_uv(lathe_st, v00, v10, v11, Vector2(u0, v_uv0), Vector2(u0, v_uv1), Vector2(u1, v_uv1))
			_add_tri_uv(lathe_st, v00, v11, v01, Vector2(u0, v_uv0), Vector2(u1, v_uv1), Vector2(u1, v_uv0))
	lathe_st.index()
	lathe_st.generate_normals()

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(lathe_st.commit(), 0, Transform3D.IDENTITY)
	st.index()
	return st.commit()


static func _append_rim_core(
		st: SurfaceTool,
		rim_r: float,
		width: float,
		barrel_segs: int,
		lug_count: int,
		include_caliper: bool = true
) -> void:
	# Machined outer rim lips on both -X and +X faces (open negative space between spokes)
	for side in [-1.0, 1.0]:
		var lip := CylinderMesh.new()
		lip.top_radius = rim_r
		lip.bottom_radius = rim_r * 0.96
		lip.height = width * 0.12
		lip.radial_segments = barrel_segs
		st.append_from(lip, 0, Transform3D(Basis.from_euler(Vector3(0.0, 0.0, PI * 0.5)), Vector3(side * width * 0.36, 0.0, 0.0)))

	# Center hub & sculpted center cap
	var hub := CylinderMesh.new()
	hub.top_radius = rim_r * 0.30
	hub.bottom_radius = rim_r * 0.30
	hub.height = width * 0.78
	hub.radial_segments = 16
	st.append_from(hub, 0, Transform3D(Basis.from_euler(Vector3(0.0, 0.0, PI * 0.5)), Vector3.ZERO))

	for side in [-1.0, 1.0]:
		var cap := CylinderMesh.new()
		cap.top_radius = rim_r * 0.18
		cap.bottom_radius = rim_r * 0.22
		cap.height = width * 0.08
		cap.radial_segments = 16
		st.append_from(cap, 0, Transform3D(Basis.from_euler(Vector3(0.0, 0.0, PI * 0.5)), Vector3(side * width * 0.40, 0.0, 0.0)))

	# Symmetric lug nuts on both outer faces
	if lug_count > 0:
		var lug_r: float = rim_r * 0.26
		var lug_sz: float = maxf(0.016, rim_r * 0.075)
		for i in range(lug_count):
			var lang: float = TAU * float(i) / float(lug_count)
			var ly: float = cos(lang) * lug_r
			var lz: float = sin(lang) * lug_r
			for side in [-1.0, 1.0]:
				_append_box_to_st(st, Vector3(side * width * 0.38, ly, lz), Vector3(width * 0.08, lug_sz, lug_sz), Vector3(lang, 0.0, 0.0))


static func _commit_rim_with_brakes(st: SurfaceTool, rim_r: float, width: float, include_caliper: bool) -> ArrayMesh:
	st.index()
	var mesh: ArrayMesh = st.commit()

	# Surface 1: Brushed cast-iron slotted brake rotor disc & rotor hat
	var rotor_st := SurfaceTool.new()
	rotor_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rotor := CylinderMesh.new()
	rotor.top_radius = rim_r * 0.72
	rotor.bottom_radius = rim_r * 0.72
	rotor.height = width * 0.12
	rotor.radial_segments = 16
	rotor_st.append_from(rotor, 0, Transform3D(Basis.from_euler(Vector3(0.0, 0.0, PI * 0.5)), Vector3.ZERO))
	var hat := CylinderMesh.new()
	hat.top_radius = rim_r * 0.36
	hat.bottom_radius = rim_r * 0.38
	hat.height = width * 0.22
	hat.radial_segments = 12
	rotor_st.append_from(hat, 0, Transform3D(Basis.from_euler(Vector3(0.0, 0.0, PI * 0.5)), Vector3.ZERO))
	# 4 radial cooling slots on rotor faces
	for sl in range(4):
		var sang: float = TAU * float(sl) / 4.0 + 0.35
		_append_box_to_st(rotor_st, Vector3(0.0, cos(sang) * rim_r * 0.54, sin(sang) * rim_r * 0.54), Vector3(width * 0.15, rim_r * 0.28, 0.012), Vector3(sang, 0.0, 0.0))
	rotor_st.index()
	rotor_st.commit(mesh)

	# Surface 2: Anodized performance 2-piece brake caliper
	if include_caliper:
		var cal_st := SurfaceTool.new()
		cal_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_box_to_st(cal_st, Vector3(0.0, rim_r * 0.50, rim_r * 0.26), Vector3(width * 0.30, rim_r * 0.34, rim_r * 0.24), Vector3(-0.45, 0.0, 0.0))
		_append_box_to_st(cal_st, Vector3(0.0, rim_r * 0.58, rim_r * 0.30), Vector3(width * 0.34, rim_r * 0.16, rim_r * 0.18), Vector3(-0.45, 0.0, 0.0))
		cal_st.index()
		cal_st.commit(mesh)

	return mesh


static func _build_aero_disc_rim(rim_r: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_rim_core(st, rim_r, width, 24, 0, false)

	# Recessed aerodynamic turbofan disc + center-lock cap + 6 directional cooling vanes
	var disc := CylinderMesh.new()
	disc.top_radius = rim_r * 0.88
	disc.bottom_radius = rim_r * 0.88
	disc.height = width * 0.70
	disc.radial_segments = 24
	st.append_from(disc, 0, Transform3D(Basis.from_euler(Vector3(0.0, 0.0, PI * 0.5)), Vector3.ZERO))

	for i in range(6):
		var ang: float = TAU * float(i) / 6.0
		var pos := Vector3(0.0, cos(ang) * rim_r * 0.62, sin(ang) * rim_r * 0.62)
		_append_box_to_st(st, pos, Vector3(width * 0.78, rim_r * 0.42, rim_r * 0.14), Vector3(ang + 0.38, 0.0, 0.0))

	return _commit_rim_with_brakes(st, rim_r, width, false)


static func _build_offroad_rim(rim_r: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_rim_core(st, rim_r, width, 24, 6, true)

	# Heavy concave 6-spoke off-road face on outer faces
	for i in range(6):
		var ang: float = TAU * float(i) / 6.0
		var dir_y: float = cos(ang)
		var dir_z: float = sin(ang)
		var pos_y: float = dir_y * rim_r * 0.56
		var pos_z: float = dir_z * rim_r * 0.56
		for side in [-1.0, 1.0]:
			_append_box_to_st(st, Vector3(side * width * 0.26, pos_y, pos_z), Vector3(width * 0.18, rim_r * 0.62, rim_r * 0.20), Vector3(ang, 0.0, 0.0))

	# 10 radially oriented beadlock bolts recessed inside outer rim lip
	var bolt_r: float = rim_r * 0.88
	var bolt_sz: float = maxf(0.018, rim_r * 0.075)
	for b in range(10):
		var bang: float = TAU * float(b) / 10.0
		var by: float = cos(bang) * bolt_r
		var bz: float = sin(bang) * bolt_r
		for side in [-1.0, 1.0]:
			_append_box_to_st(st, Vector3(side * width * 0.40, by, bz), Vector3(width * 0.06, bolt_sz, bolt_sz), Vector3(bang, 0.0, 0.0))

	return _commit_rim_with_brakes(st, rim_r, width, true)


static func _build_y_spoke_rim(rim_r: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_rim_core(st, rim_r, width, 24, 5, true)

	# Concave 5-twin Y-spoke geometry on outer faces
	for i in range(5):
		var base_ang: float = TAU * float(i) / 5.0
		for branch in [-0.22, 0.22]:
			var ang: float = base_ang + branch
			var mid_r: float = rim_r * 0.58
			for side in [-1.0, 1.0]:
				var pos := Vector3(side * width * 0.26, cos(ang) * mid_r, sin(ang) * mid_r)
				_append_box_to_st(st, pos, Vector3(width * 0.16, rim_r * 0.66, rim_r * 0.09), Vector3(ang, 0.0, 0.0))
				var outer_pos := Vector3(side * width * 0.30, cos(ang) * rim_r * 0.74, sin(ang) * rim_r * 0.74)
				_append_box_to_st(st, outer_pos, Vector3(width * 0.12, rim_r * 0.30, rim_r * 0.075), Vector3(ang, 0.0, 0.0))

	return _commit_rim_with_brakes(st, rim_r, width, true)


static func _build_player_phantom_rs() -> void:
	# Phantom RS: Le Mans prototype supercar with central shark fin & raised pontoon fenders
	var body_stations: Array = [
		[-2.38, 0.18, 0.46, 0.21, 0.64, 0.29, 0.68, 0.36, 0.38, 0.37, 0.38],
		[-2.12, 0.17, 0.78, 0.22, 0.94, 0.42, 0.92, 0.50, 0.54, 0.48, 0.50],
		[-1.82, 0.17, 0.62, 0.36, 1.02, 0.62, 1.00, 0.68, 0.64, 0.62, 0.64],
		[-1.44, 0.18, 0.58, 0.72, 1.06, 0.76, 1.02, 0.78, 0.68, 0.68, 0.70],
		[-1.02, 0.17, 0.62, 0.36, 0.98, 0.54, 0.96, 0.72, 0.68, 0.74, 0.76],
		[-0.68, 0.17, 0.88, 0.22, 0.96, 0.48, 0.94, 0.70, 0.62, 0.90, 0.92],
		[-0.12, 0.17, 0.90, 0.22, 0.98, 0.50, 0.96, 0.72, 0.52, 1.10, 1.14],
		[0.44,  0.17, 0.90, 0.22, 0.99, 0.52, 0.97, 0.74, 0.52, 1.08, 1.12],
		[1.00,  0.17, 0.62, 0.36, 1.04, 0.58, 1.02, 0.80, 0.64, 0.88, 0.90],
		[1.42,  0.18, 0.58, 0.73, 1.07, 0.76, 1.04, 0.82, 0.72, 0.84, 0.86],
		[1.90,  0.19, 0.66, 0.38, 1.02, 0.60, 1.00, 0.82, 0.72, 0.82, 0.84],
		[2.30,  0.24, 0.86, 0.34, 0.94, 0.56, 0.92, 0.78, 0.68, 0.78, 0.80],
	]
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(body_st, body_stations, true)
	# Central LMP shark-fin spine + high rear GT wing
	_append_box_to_st(body_st, Vector3(0.0, 1.02, 1.15), Vector3(0.06, 0.34, 1.55), Vector3(-0.08, 0.0, 0.0))
	_append_box_to_st(body_st, Vector3(0.0, 1.10, 2.12), Vector3(1.94, 0.045, 0.32), Vector3(0.09, 0.0, 0.0))
	_append_box_to_st(body_st, Vector3(-0.96, 1.08, 2.12), Vector3(0.045, 0.22, 0.36), Vector3.ZERO)
	_append_box_to_st(body_st, Vector3(0.96, 1.08, 2.12), Vector3(0.045, 0.22, 0.36), Vector3.ZERO)
	body_st.index()
	_body_meshes[VehicleKind.PLAYER_PHANTOM_RS] = body_st.commit()

	var glass_stations: Array = [
		[-0.72, 0.74, 0.62, 0.76, 0.62, 0.78, 0.60, 0.80, 0.56, 0.82, 0.83],
		[-0.14, 0.74, 0.64, 0.76, 0.62, 0.88, 0.56, 1.02, 0.48, 1.10, 1.13],
		[0.44,  0.74, 0.64, 0.76, 0.62, 0.88, 0.56, 1.00, 0.48, 1.08, 1.11],
		[1.06,  0.76, 0.62, 0.78, 0.60, 0.82, 0.58, 0.86, 0.52, 0.88, 0.89],
	]
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(glass_st, glass_stations, true)
	glass_st.index()
	_glass_meshes[VehicleKind.PLAYER_PHANTOM_RS] = glass_st.commit()

	var trim_st := SurfaceTool.new()
	trim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_wheel_wells(trim_st, 0.83, 0.85, -1.44, 1.42, 0.34)
	_append_cabin_interior(trim_st, -0.72, 1.06, 0.74, 1.11, 0.62)
	_append_box_to_st(trim_st, Vector3(0.0, 0.16, -2.22), Vector3(1.92, 0.05, 0.54), Vector3.ZERO)
	_append_grille_detail(trim_st, Vector3(0.0, 0.26, -2.30), Vector3(1.18, 0.12, 0.10), "sport")
	_append_box_to_st(trim_st, Vector3(-0.97, 0.18, 0.0), Vector3(0.14, 0.06, 1.85), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.97, 0.18, 0.0), Vector3(0.14, 0.06, 1.85), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.0, 0.24, 2.26), Vector3(1.74, 0.18, 0.24), Vector3.ZERO)
	for ex_x in [-0.28, 0.28]:
		_append_cylinder_to_st(trim_st, Vector3(ex_x, 0.46, 2.32), 0.068, 0.16, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_append_box_to_st(trim_st, Vector3(0.0, 0.15, 0.0), Vector3(1.20, 0.05, 4.10), Vector3.ZERO)

	var hl_st := SurfaceTool.new()
	hl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_headlight_cluster(hl_st, trim_st, Vector3(-0.74, 0.48, -2.10), 0.22, 0.08, 0.42, Vector3(-0.18, 0.14, 0.0), "blade")
	_append_headlight_cluster(hl_st, trim_st, Vector3(0.74, 0.48, -2.10), 0.22, 0.08, 0.42, Vector3(-0.18, -0.14, 0.0), "blade")
	hl_st.index()
	_headlight_meshes[VehicleKind.PLAYER_PHANTOM_RS] = hl_st.commit()

	var tl_st := SurfaceTool.new()
	tl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box_to_st(tl_st, Vector3(0.0, 0.64, 2.31), Vector3(1.66, 0.045, 0.08), Vector3.ZERO)
	_append_taillight_cluster(tl_st, trim_st, Vector3(-0.68, 0.62, 2.30), 0.34, 0.08, 0.08, Vector3.ZERO, "blade")
	_append_taillight_cluster(tl_st, trim_st, Vector3(0.68, 0.62, 2.30), 0.34, 0.08, 0.08, Vector3.ZERO, "blade")
	tl_st.index()
	_taillight_meshes[VehicleKind.PLAYER_PHANTOM_RS] = tl_st.commit()

	trim_st.index()
	_trim_meshes[VehicleKind.PLAYER_PHANTOM_RS] = trim_st.commit()


static func _build_player_vortex_gt() -> void:
	# Vortex GT: sweeping long-tail futuristic GT with split twin tail blades
	var body_stations: Array = [
		[-2.34, 0.19, 0.54, 0.23, 0.66, 0.34, 0.68, 0.44, 0.46, 0.46, 0.47],
		[-2.04, 0.18, 0.78, 0.24, 0.90, 0.42, 0.89, 0.54, 0.60, 0.58, 0.60],
		[-1.42, 0.19, 0.58, 0.72, 1.00, 0.74, 0.98, 0.78, 0.72, 0.76, 0.78],
		[-0.96, 0.18, 0.62, 0.36, 0.96, 0.56, 0.94, 0.78, 0.72, 0.82, 0.84],
		[-0.24, 0.18, 0.88, 0.24, 0.96, 0.56, 0.94, 0.80, 0.64, 1.16, 1.20],
		[0.52,  0.18, 0.88, 0.24, 0.97, 0.58, 0.95, 0.82, 0.62, 1.14, 1.18],
		[1.40,  0.19, 0.58, 0.73, 1.02, 0.75, 0.99, 0.84, 0.70, 0.92, 0.94],
		[2.04,  0.22, 0.78, 0.36, 0.94, 0.60, 0.92, 0.82, 0.68, 0.84, 0.86],
		[2.36,  0.26, 0.72, 0.36, 0.82, 0.54, 0.80, 0.74, 0.62, 0.76, 0.78],
	]
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(body_st, body_stations, true)
	# Swept split twin rear aero fins
	_append_box_to_st(body_st, Vector3(-0.62, 0.96, 2.08), Vector3(0.56, 0.045, 0.28), Vector3(0.10, 0.0, 0.16))
	_append_box_to_st(body_st, Vector3(0.62, 0.96, 2.08), Vector3(0.56, 0.045, 0.28), Vector3(0.10, 0.0, -0.16))
	body_st.index()
	_body_meshes[VehicleKind.PLAYER_VORTEX_GT] = body_st.commit()

	var glass_stations: Array = [
		[-0.84, 0.80, 0.70, 0.82, 0.71, 0.84, 0.70, 0.86, 0.66, 0.87, 0.88],
		[-0.22, 0.80, 0.72, 0.82, 0.70, 0.94, 0.66, 1.08, 0.60, 1.15, 1.18],
		[0.54,  0.80, 0.72, 0.82, 0.70, 0.94, 0.66, 1.06, 0.60, 1.13, 1.16],
		[1.26,  0.82, 0.70, 0.84, 0.69, 0.88, 0.66, 0.92, 0.60, 0.94, 0.95],
	]
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(glass_st, glass_stations, true)
	glass_st.index()
	_glass_meshes[VehicleKind.PLAYER_VORTEX_GT] = glass_st.commit()

	var trim_st := SurfaceTool.new()
	trim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_wheel_wells(trim_st, 0.81, 0.83, -1.42, 1.40, 0.34)
	_append_cabin_interior(trim_st, -0.84, 1.26, 0.80, 1.16, 0.70)
	_append_door_handles(trim_st, 0.94, 0.76, 0.18)
	_append_sculpted_mirror(trim_st, trim_st, -1.0, Vector3(-1.02, 0.82, -0.46), 0.95)
	_append_sculpted_mirror(trim_st, trim_st, 1.0, Vector3(1.02, 0.82, -0.46), 0.95)
	_append_box_to_st(trim_st, Vector3(0.0, 0.16, -2.18), Vector3(1.80, 0.05, 0.46), Vector3.ZERO)
	_append_grille_detail(trim_st, Vector3(0.0, 0.27, -2.28), Vector3(1.16, 0.13, 0.10), "mesh")
	_append_box_to_st(trim_st, Vector3(0.0, 0.24, 2.28), Vector3(1.56, 0.16, 0.22), Vector3.ZERO)
	for ex_x in [-0.46, 0.46]:
		_append_cylinder_to_st(trim_st, Vector3(ex_x, 0.30, 2.36), 0.06, 0.14, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_append_box_to_st(trim_st, Vector3(0.0, 0.16, 0.0), Vector3(1.18, 0.05, 4.00), Vector3.ZERO)

	var hl_st := SurfaceTool.new()
	hl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box_to_st(hl_st, Vector3(0.0, 0.46, -2.30), Vector3(1.38, 0.038, 0.12), Vector3.ZERO)
	_append_headlight_cluster(hl_st, trim_st, Vector3(-0.62, 0.44, -2.26), 0.30, 0.065, 0.16, Vector3(0.0, 0.16, 0.0), "blade")
	_append_headlight_cluster(hl_st, trim_st, Vector3(0.62, 0.44, -2.26), 0.30, 0.065, 0.16, Vector3(0.0, -0.16, 0.0), "blade")
	hl_st.index()
	_headlight_meshes[VehicleKind.PLAYER_VORTEX_GT] = hl_st.commit()

	var tl_st := SurfaceTool.new()
	tl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_taillight_cluster(tl_st, trim_st, Vector3(-0.62, 0.68, 2.35), 0.42, 0.075, 0.08, Vector3(0.0, 0.0, 0.18), "blade")
	_append_taillight_cluster(tl_st, trim_st, Vector3(0.62, 0.68, 2.35), 0.42, 0.075, 0.08, Vector3(0.0, 0.0, -0.18), "blade")
	tl_st.index()
	_taillight_meshes[VehicleKind.PLAYER_VORTEX_GT] = tl_st.commit()

	trim_st.index()
	_trim_meshes[VehicleKind.PLAYER_VORTEX_GT] = trim_st.commit()


static func _build_player_titan_suv() -> void:
	# Titan SUV: commanding off-road SUV with flared armor arches & roof expedition rack
	var body_stations: Array = [
		[-2.40, 0.34, 0.70, 0.42, 0.90, 0.66, 0.90, 0.88, 0.70, 0.92, 0.94],
		[-2.06, 0.32, 0.74, 0.58, 1.04, 0.86, 1.02, 1.02, 0.82, 1.06, 1.08],
		[-1.50, 0.34, 0.64, 0.92, 1.08, 0.96, 1.05, 1.06, 0.86, 1.10, 1.12],
		[-0.94, 0.32, 0.92, 0.42, 1.04, 0.80, 1.02, 1.08, 0.86, 1.14, 1.16],
		[-0.34, 0.32, 0.96, 0.42, 1.04, 0.80, 1.02, 1.10, 0.82, 1.78, 1.84],
		[0.92,  0.32, 0.96, 0.42, 1.04, 0.80, 1.02, 1.10, 0.82, 1.78, 1.84],
		[1.48,  0.34, 0.64, 0.92, 1.08, 0.96, 1.05, 1.10, 0.82, 1.74, 1.78],
		[2.12,  0.34, 0.78, 0.58, 1.02, 0.88, 1.00, 1.08, 0.82, 1.66, 1.70],
		[2.40,  0.38, 0.86, 0.48, 0.94, 0.80, 0.92, 1.04, 0.80, 1.24, 1.28],
	]
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(body_st, body_stations, true)
	body_st.index()
	_body_meshes[VehicleKind.PLAYER_TITAN_SUV] = body_st.commit()

	var glass_stations: Array = [
		[-0.88, 1.12, 0.84, 1.14, 0.85, 1.16, 0.84, 1.18, 0.79, 1.20, 1.21],
		[-0.32, 1.12, 0.86, 1.14, 0.85, 1.34, 0.83, 1.58, 0.78, 1.74, 1.77],
		[0.94,  1.12, 0.86, 1.14, 0.85, 1.34, 0.83, 1.58, 0.78, 1.74, 1.77],
		[2.00,  1.12, 0.84, 1.14, 0.83, 1.28, 0.81, 1.46, 0.77, 1.60, 1.62],
	]
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(glass_st, glass_stations, true)
	glass_st.index()
	_glass_meshes[VehicleKind.PLAYER_TITAN_SUV] = glass_st.commit()

	var trim_st := SurfaceTool.new()
	trim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_wheel_wells(trim_st, 0.88, 0.88, -1.50, 1.48, 0.44)
	_append_cabin_interior(trim_st, -0.88, 2.00, 1.12, 1.77, 0.85)
	_append_door_handles(trim_st, 1.02, 1.04, 0.18)
	_append_sculpted_mirror(trim_st, trim_st, -1.0, Vector3(-1.10, 1.14, -0.58), 1.20)
	_append_sculpted_mirror(trim_st, trim_st, 1.0, Vector3(1.10, 1.14, -0.58), 1.20)
	_append_grille_detail(trim_st, Vector3(0.0, 0.82, -2.34), Vector3(1.20, 0.26, 0.14), "suv")
	_append_box_to_st(trim_st, Vector3(0.0, 0.48, -2.40), Vector3(1.88, 0.28, 0.24), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(-1.02, 0.36, 0.0), Vector3(0.14, 0.06, 1.72), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(1.02, 0.36, 0.0), Vector3(0.14, 0.06, 1.72), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.0, 1.88, 0.30), Vector3(1.52, 0.08, 1.78), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.0, 0.46, 2.38), Vector3(1.88, 0.24, 0.20), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.0, 0.32, 0.0), Vector3(1.42, 0.10, 4.10), Vector3.ZERO)

	var hl_st := SurfaceTool.new()
	hl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_headlight_cluster(hl_st, trim_st, Vector3(-0.74, 0.86, -2.34), 0.34, 0.14, 0.14, Vector3.ZERO, "heavy")
	_append_headlight_cluster(hl_st, trim_st, Vector3(0.74, 0.86, -2.34), 0.34, 0.14, 0.14, Vector3.ZERO, "heavy")
	hl_st.index()
	_headlight_meshes[VehicleKind.PLAYER_TITAN_SUV] = hl_st.commit()

	var tl_st := SurfaceTool.new()
	tl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_taillight_cluster(tl_st, trim_st, Vector3(-0.82, 0.92, 2.38), 0.24, 0.32, 0.08, Vector3.ZERO, "vertical")
	_append_taillight_cluster(tl_st, trim_st, Vector3(0.82, 0.92, 2.38), 0.24, 0.32, 0.08, Vector3.ZERO, "vertical")
	tl_st.index()
	_taillight_meshes[VehicleKind.PLAYER_TITAN_SUV] = tl_st.commit()

	trim_st.index()
	_trim_meshes[VehicleKind.PLAYER_TITAN_SUV] = trim_st.commit()


static func _build_player_inferno_x() -> void:
	# Inferno X: aggressive muscle-track coupe with hood supercharger scoop & wide rear haunches
	var body_stations: Array = [
		[-2.28, 0.20, 0.62, 0.26, 0.80, 0.42, 0.80, 0.56, 0.58, 0.60, 0.62],
		[-1.98, 0.19, 0.72, 0.38, 0.94, 0.60, 0.93, 0.70, 0.72, 0.74, 0.76],
		[-1.40, 0.20, 0.58, 0.72, 1.02, 0.74, 0.99, 0.80, 0.76, 0.80, 0.82],
		[-0.92, 0.19, 0.84, 0.28, 0.98, 0.60, 0.96, 0.82, 0.76, 0.86, 0.88],
		[-0.26, 0.19, 0.90, 0.26, 0.98, 0.60, 0.96, 0.84, 0.68, 1.24, 1.28],
		[0.48,  0.19, 0.90, 0.26, 0.99, 0.62, 0.97, 0.86, 0.68, 1.23, 1.27],
		[1.04,  0.19, 0.62, 0.38, 1.04, 0.66, 1.02, 0.90, 0.74, 0.96, 0.98],
		[1.40,  0.20, 0.58, 0.74, 1.06, 0.76, 1.03, 0.90, 0.78, 0.92, 0.94],
		[1.96,  0.22, 0.74, 0.40, 0.98, 0.64, 0.96, 0.88, 0.76, 0.90, 0.92],
		[2.24,  0.26, 0.80, 0.36, 0.90, 0.60, 0.88, 0.84, 0.72, 0.86, 0.88],
	]
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(body_st, body_stations, true)
	# Rear muscle spoiler lip
	_append_box_to_st(body_st, Vector3(0.0, 0.98, 2.12), Vector3(1.78, 0.14, 0.20), Vector3(-0.26, 0.0, 0.0))
	body_st.index()
	_body_meshes[VehicleKind.PLAYER_INFERNO_X] = body_st.commit()

	var glass_stations: Array = [
		[-0.78, 0.86, 0.74, 0.88, 0.75, 0.90, 0.74, 0.92, 0.70, 0.93, 0.94],
		[-0.22, 0.86, 0.76, 0.88, 0.75, 1.02, 0.72, 1.14, 0.65, 1.22, 1.25],
		[0.48,  0.86, 0.76, 0.88, 0.75, 1.02, 0.72, 1.14, 0.65, 1.21, 1.24],
		[1.10,  0.88, 0.74, 0.90, 0.74, 0.94, 0.72, 0.96, 0.66, 0.98, 0.99],
	]
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(glass_st, glass_stations, true)
	glass_st.index()
	_glass_meshes[VehicleKind.PLAYER_INFERNO_X] = glass_st.commit()

	var trim_st := SurfaceTool.new()
	trim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_wheel_wells(trim_st, 0.82, 0.84, -1.40, 1.40, 0.34)
	_append_cabin_interior(trim_st, -0.78, 1.10, 0.86, 1.24, 0.75)
	_append_door_handles(trim_st, 0.96, 0.78, 0.14)
	_append_sculpted_mirror(trim_st, trim_st, -1.0, Vector3(-1.04, 0.86, -0.50), 1.00)
	_append_sculpted_mirror(trim_st, trim_st, 1.0, Vector3(1.04, 0.86, -0.50), 1.00)
	# Hood supercharger scoop & wide muscle grille
	_append_box_to_st(trim_st, Vector3(0.0, 0.86, -1.36), Vector3(0.46, 0.16, 0.72), Vector3(0.06, 0.0, 0.0))
	_append_grille_detail(trim_st, Vector3(0.0, 0.38, -2.24), Vector3(1.24, 0.18, 0.12), "mesh")
	_append_box_to_st(trim_st, Vector3(0.0, 0.18, -2.14), Vector3(1.76, 0.06, 0.42), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.0, 0.28, 2.20), Vector3(1.60, 0.18, 0.18), Vector3.ZERO)
	for ex_x in [-0.66, 0.66]:
		_append_cylinder_to_st(trim_st, Vector3(ex_x, 0.28, 2.26), 0.07, 0.16, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_append_box_to_st(trim_st, Vector3(0.0, 0.18, 0.0), Vector3(1.24, 0.05, 3.90), Vector3.ZERO)

	var hl_st := SurfaceTool.new()
	hl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_headlight_cluster(hl_st, trim_st, Vector3(-0.68, 0.54, -2.22), 0.34, 0.12, 0.14, Vector3.ZERO, "twin_round")
	_append_headlight_cluster(hl_st, trim_st, Vector3(0.68, 0.54, -2.22), 0.34, 0.12, 0.14, Vector3.ZERO, "twin_round")
	hl_st.index()
	_headlight_meshes[VehicleKind.PLAYER_INFERNO_X] = hl_st.commit()

	var tl_st := SurfaceTool.new()
	tl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box_to_st(tl_st, Vector3(0.0, 0.72, 2.24), Vector3(1.64, 0.045, 0.08), Vector3.ZERO)
	_append_taillight_cluster(tl_st, trim_st, Vector3(-0.64, 0.72, 2.23), 0.38, 0.11, 0.08, Vector3.ZERO, "blade")
	_append_taillight_cluster(tl_st, trim_st, Vector3(0.64, 0.72, 2.23), 0.38, 0.11, 0.08, Vector3.ZERO, "blade")
	tl_st.index()
	_taillight_meshes[VehicleKind.PLAYER_INFERNO_X] = tl_st.commit()

	trim_st.index()
	_trim_meshes[VehicleKind.PLAYER_INFERNO_X] = trim_st.commit()


static func _build_player_aero_sprint() -> void:
	# Aero Sprint: lightweight track racer with narrow tapered formula nose, wide sidepods & tall airbox
	var body_stations: Array = [
		[-2.36, 0.17, 0.26, 0.20, 0.34, 0.28, 0.34, 0.34, 0.22, 0.36, 0.38],
		[-1.96, 0.17, 0.42, 0.24, 0.56, 0.38, 0.54, 0.48, 0.36, 0.50, 0.52],
		[-1.44, 0.18, 0.48, 0.72, 0.94, 0.72, 0.90, 0.74, 0.48, 0.62, 0.64],
		[-0.90, 0.17, 0.68, 0.28, 0.96, 0.54, 0.94, 0.68, 0.48, 0.72, 0.74],
		[-0.22, 0.17, 0.88, 0.24, 0.98, 0.52, 0.95, 0.72, 0.44, 1.06, 1.12],
		[0.48,  0.17, 0.88, 0.24, 0.98, 0.54, 0.95, 0.74, 0.44, 1.08, 1.14],
		[1.16,  0.18, 0.52, 0.72, 0.98, 0.74, 0.95, 0.78, 0.52, 0.84, 0.88],
		[1.82,  0.20, 0.64, 0.36, 0.86, 0.56, 0.84, 0.74, 0.54, 0.78, 0.80],
		[2.16,  0.24, 0.58, 0.36, 0.74, 0.52, 0.72, 0.68, 0.48, 0.72, 0.74],
	]
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(body_st, body_stations, true)
	# Formula-style wide front wing & tall rear track wing
	_append_box_to_st(body_st, Vector3(0.0, 0.20, -2.26), Vector3(1.88, 0.05, 0.38), Vector3.ZERO)
	_append_box_to_st(body_st, Vector3(0.0, 1.16, 2.00), Vector3(1.86, 0.05, 0.32), Vector3(0.10, 0.0, 0.0))
	body_st.index()
	_body_meshes[VehicleKind.PLAYER_AERO_SPRINT] = body_st.commit()

	var glass_stations: Array = [
		[-0.78, 0.70, 0.46, 0.72, 0.46, 0.74, 0.45, 0.76, 0.42, 0.78, 0.79],
		[-0.20, 0.70, 0.48, 0.72, 0.46, 0.86, 0.44, 0.98, 0.40, 1.04, 1.07],
		[0.44,  0.70, 0.48, 0.72, 0.46, 0.86, 0.44, 0.98, 0.40, 1.04, 1.07],
		[0.92,  0.72, 0.46, 0.74, 0.45, 0.80, 0.43, 0.86, 0.40, 0.90, 0.91],
	]
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(glass_st, glass_stations, true)
	glass_st.index()
	_glass_meshes[VehicleKind.PLAYER_AERO_SPRINT] = glass_st.commit()

	var trim_st := SurfaceTool.new()
	trim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_wheel_wells(trim_st, 0.80, 0.82, -1.44, 1.16, 0.34)
	_append_cabin_interior(trim_st, -0.78, 0.92, 0.70, 1.07, 0.46, true)
	_append_grille_detail(trim_st, Vector3(0.0, 0.25, -2.32), Vector3(0.56, 0.10, 0.10), "sport")
	_append_box_to_st(trim_st, Vector3(-0.36, 0.94, 1.98), Vector3(0.05, 0.40, 0.20), Vector3(-0.18, 0.0, 0.0))
	_append_box_to_st(trim_st, Vector3(0.36, 0.94, 1.98), Vector3(0.05, 0.40, 0.20), Vector3(-0.18, 0.0, 0.0))
	_append_cylinder_to_st(trim_st, Vector3(0.0, 0.42, 2.20), 0.11, 0.16, 12, Vector3(PI * 0.5, 0.0, 0.0))
	_append_box_to_st(trim_st, Vector3(0.0, 0.16, 0.0), Vector3(1.10, 0.05, 3.80), Vector3.ZERO)

	var hl_st := SurfaceTool.new()
	hl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_headlight_cluster(hl_st, trim_st, Vector3(-0.46, 0.44, -1.86), 0.24, 0.07, 0.16, Vector3.ZERO, "blade")
	_append_headlight_cluster(hl_st, trim_st, Vector3(0.46, 0.44, -1.86), 0.24, 0.07, 0.16, Vector3.ZERO, "blade")
	hl_st.index()
	_headlight_meshes[VehicleKind.PLAYER_AERO_SPRINT] = hl_st.commit()

	var tl_st := SurfaceTool.new()
	tl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_taillight_cluster(tl_st, trim_st, Vector3(0.0, 0.62, 2.18), 1.16, 0.07, 0.08, Vector3.ZERO, "blade")
	tl_st.index()
	_taillight_meshes[VehicleKind.PLAYER_AERO_SPRINT] = tl_st.commit()

	trim_st.index()
	_trim_meshes[VehicleKind.PLAYER_AERO_SPRINT] = trim_st.commit()


static func _build_player_shadow_zx() -> void:
	# Shadow ZX: angular stealth-inspired wedge coupe
	var body_stations: Array = [
		[-2.32, 0.19, 0.56, 0.22, 0.70, 0.30, 0.70, 0.38, 0.48, 0.40, 0.41],
		[-1.96, 0.18, 0.78, 0.24, 0.94, 0.44, 0.92, 0.54, 0.66, 0.56, 0.58],
		[-1.40, 0.19, 0.58, 0.72, 1.02, 0.74, 0.98, 0.76, 0.72, 0.72, 0.74],
		[-0.86, 0.18, 0.86, 0.24, 0.98, 0.54, 0.96, 0.76, 0.70, 0.82, 0.84],
		[-0.18, 0.18, 0.90, 0.24, 0.99, 0.56, 0.97, 0.78, 0.60, 1.14, 1.18],
		[0.54,  0.18, 0.90, 0.24, 1.00, 0.58, 0.98, 0.80, 0.62, 1.12, 1.16],
		[1.38,  0.19, 0.58, 0.73, 1.04, 0.75, 1.00, 0.84, 0.72, 0.90, 0.92],
		[2.16,  0.24, 0.84, 0.34, 0.94, 0.58, 0.92, 0.80, 0.72, 0.82, 0.84],
	]
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(body_st, body_stations, true)
	# Twin angled stealth tail stabilizers
	_append_box_to_st(body_st, Vector3(-0.72, 0.96, 1.98), Vector3(0.06, 0.26, 0.64), Vector3(-0.18, 0.0, -0.35))
	_append_box_to_st(body_st, Vector3(0.72, 0.96, 1.98), Vector3(0.06, 0.26, 0.64), Vector3(-0.18, 0.0, 0.35))
	body_st.index()
	_body_meshes[VehicleKind.PLAYER_SHADOW_ZX] = body_st.commit()

	var glass_stations: Array = [
		[-0.80, 0.78, 0.70, 0.80, 0.70, 0.82, 0.68, 0.84, 0.64, 0.85, 0.86],
		[-0.18, 0.78, 0.72, 0.80, 0.68, 0.94, 0.64, 1.06, 0.56, 1.12, 1.15],
		[0.54,  0.78, 0.72, 0.80, 0.68, 0.94, 0.64, 1.06, 0.58, 1.10, 1.13],
		[1.24,  0.80, 0.70, 0.82, 0.68, 0.86, 0.66, 0.90, 0.60, 0.92, 0.93],
	]
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(glass_st, glass_stations, true)
	glass_st.index()
	_glass_meshes[VehicleKind.PLAYER_SHADOW_ZX] = glass_st.commit()

	var trim_st := SurfaceTool.new()
	trim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_wheel_wells(trim_st, 0.81, 0.83, -1.40, 1.38, 0.34)
	_append_cabin_interior(trim_st, -0.80, 1.24, 0.78, 1.13, 0.68)
	_append_box_to_st(trim_st, Vector3(0.0, 0.16, -2.16), Vector3(1.82, 0.05, 0.44), Vector3.ZERO)
	_append_grille_detail(trim_st, Vector3(0.0, 0.27, -2.26), Vector3(1.18, 0.13, 0.10), "sport")
	_append_box_to_st(trim_st, Vector3(0.0, 0.26, 2.16), Vector3(1.66, 0.18, 0.22), Vector3.ZERO)
	for ex_x in [-0.42, 0.42]:
		_append_cylinder_to_st(trim_st, Vector3(ex_x, 0.28, 2.24), 0.055, 0.14, 6, Vector3(PI * 0.5, 0.0, 0.0))
	_append_box_to_st(trim_st, Vector3(0.0, 0.16, 0.0), Vector3(1.18, 0.05, 3.90), Vector3.ZERO)

	var hl_st := SurfaceTool.new()
	hl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_headlight_cluster(hl_st, trim_st, Vector3(-0.68, 0.42, -2.18), 0.38, 0.055, 0.16, Vector3(0.0, 0.20, 0.0), "blade")
	_append_headlight_cluster(hl_st, trim_st, Vector3(0.68, 0.42, -2.18), 0.38, 0.055, 0.16, Vector3(0.0, -0.20, 0.0), "blade")
	hl_st.index()
	_headlight_meshes[VehicleKind.PLAYER_SHADOW_ZX] = hl_st.commit()

	var tl_st := SurfaceTool.new()
	tl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_taillight_cluster(tl_st, trim_st, Vector3(0.0, 0.66, 2.19), 1.64, 0.06, 0.08, Vector3.ZERO, "blade")
	tl_st.index()
	_taillight_meshes[VehicleKind.PLAYER_SHADOW_ZX] = tl_st.commit()

	trim_st.index()
	_trim_meshes[VehicleKind.PLAYER_SHADOW_ZX] = trim_st.commit()


static func _build_player_monster_torque() -> void:
	# Monster Torque: oversized high-clearance monster truck on 0.58m wheels
	var body_stations: Array = [
		[-2.42, 0.68, 0.72, 0.76, 0.94, 0.96, 0.94, 1.18, 0.76, 1.24, 1.26],
		[-2.06, 0.66, 0.78, 0.88, 1.06, 1.16, 1.04, 1.32, 0.86, 1.38, 1.40],
		[-1.50, 0.68, 0.66, 1.24, 1.12, 1.26, 1.08, 1.36, 0.88, 1.42, 1.44],
		[-0.90, 0.66, 0.94, 0.76, 1.06, 1.14, 1.04, 1.40, 0.88, 1.46, 1.48],
		[-0.36, 0.66, 0.98, 0.76, 1.06, 1.14, 1.04, 1.42, 0.84, 2.08, 2.14],
		[0.64,  0.66, 0.98, 0.76, 1.06, 1.14, 1.04, 1.42, 0.84, 2.08, 2.14],
		[0.92,  0.68, 0.94, 0.76, 1.06, 1.14, 1.04, 1.42, 0.88, 1.44, 1.46],
		[1.50,  0.68, 0.66, 1.24, 1.12, 1.26, 1.08, 1.42, 0.88, 1.44, 1.46],
		[2.34,  0.72, 0.84, 0.84, 0.98, 1.12, 0.96, 1.40, 0.84, 1.42, 1.44],
	]
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(body_st, body_stations, true)
	body_st.index()
	_body_meshes[VehicleKind.PLAYER_MONSTER_TORQUE] = body_st.commit()

	var glass_stations: Array = [
		[-0.84, 1.44, 0.86, 1.46, 0.87, 1.48, 0.86, 1.50, 0.82, 1.52, 1.53],
		[-0.32, 1.44, 0.88, 1.46, 0.87, 1.68, 0.85, 1.90, 0.80, 2.04, 2.07],
		[0.64,  1.44, 0.88, 1.46, 0.87, 1.68, 0.85, 1.90, 0.80, 2.04, 2.07],
		[0.86,  1.44, 0.86, 1.46, 0.86, 1.62, 0.84, 1.78, 0.80, 1.92, 1.94],
	]
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_loft_to_st(glass_st, glass_stations, true)
	glass_st.index()
	_glass_meshes[VehicleKind.PLAYER_MONSTER_TORQUE] = glass_st.commit()

	var trim_st := SurfaceTool.new()
	trim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_wheel_wells(trim_st, 0.96, 0.96, -1.50, 1.50, 0.58)
	_append_cabin_interior(trim_st, -0.84, 0.86, 1.44, 2.07, 0.87)
	_append_door_handles(trim_st, 1.04, 1.38, 0.14)
	_append_sculpted_mirror(trim_st, trim_st, -1.0, Vector3(-1.12, 1.48, -0.56), 1.25)
	_append_sculpted_mirror(trim_st, trim_st, 1.0, Vector3(1.12, 1.48, -0.56), 1.25)
	_append_grille_detail(trim_st, Vector3(0.0, 1.14, -2.38), Vector3(1.26, 0.28, 0.14), "suv")
	# Monster tubular chassis & suspension struts
	_append_box_to_st(trim_st, Vector3(0.0, 0.56, 0.0), Vector3(1.12, 0.24, 3.85), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.0, 0.84, -2.42), Vector3(1.94, 0.30, 0.28), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.0, 0.84, 2.36), Vector3(1.94, 0.28, 0.24), Vector3.ZERO)
	# Roll bar in pickup bed + twin exhaust stacks
	_append_box_to_st(trim_st, Vector3(-0.74, 1.82, 0.92), Vector3(0.10, 0.78, 0.10), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.74, 1.82, 0.92), Vector3(0.10, 0.78, 0.10), Vector3.ZERO)
	_append_box_to_st(trim_st, Vector3(0.0, 2.18, 0.92), Vector3(1.56, 0.10, 0.12), Vector3.ZERO)
	_append_cylinder_to_st(trim_st, Vector3(-0.84, 1.86, 0.84), 0.07, 0.88, 10, Vector3.ZERO)
	_append_cylinder_to_st(trim_st, Vector3(0.84, 1.86, 0.84), 0.07, 0.88, 10, Vector3.ZERO)

	var hl_st := SurfaceTool.new()
	hl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_headlight_cluster(hl_st, trim_st, Vector3(-0.74, 1.18, -2.38), 0.32, 0.14, 0.14, Vector3.ZERO, "heavy")
	_append_headlight_cluster(hl_st, trim_st, Vector3(0.74, 1.18, -2.38), 0.32, 0.14, 0.14, Vector3.ZERO, "heavy")
	_append_box_to_st(hl_st, Vector3(0.0, 2.26, 0.86), Vector3(1.30, 0.10, 0.10), Vector3.ZERO)
	hl_st.index()
	_headlight_meshes[VehicleKind.PLAYER_MONSTER_TORQUE] = hl_st.commit()

	var tl_st := SurfaceTool.new()
	tl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_taillight_cluster(tl_st, trim_st, Vector3(-0.84, 1.24, 2.36), 0.24, 0.26, 0.08, Vector3.ZERO, "vertical")
	_append_taillight_cluster(tl_st, trim_st, Vector3(0.84, 1.24, 2.36), 0.24, 0.26, 0.08, Vector3.ZERO, "vertical")
	tl_st.index()
	_taillight_meshes[VehicleKind.PLAYER_MONSTER_TORQUE] = tl_st.commit()

	trim_st.index()
	_trim_meshes[VehicleKind.PLAYER_MONSTER_TORQUE] = trim_st.commit()


static func _build_alloy_rim(rim_r: float, width: float, spokes: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_rim_core(st, rim_r, width, 24, mini(spokes, 6) if spokes >= 5 else 4, true)

	# Machined outer-face spokes with tapered hub connection & stepped lip flare
	var spoke_w: float = rim_r * (0.10 if spokes >= 7 else 0.13)
	for i in range(spokes):
		var angle: float = TAU * float(i) / float(spokes)
		var dir_y: float = cos(angle)
		var dir_z: float = sin(angle)
		var inner_r: float = rim_r * 0.36
		var mid_r: float = rim_r * 0.60
		var spoke_rot := Vector3(angle, 0.0, 0.0)
		for side in [-1.0, 1.0]:
			_append_box_to_st(st, Vector3(side * width * 0.25, dir_y * inner_r, dir_z * inner_r), Vector3(width * 0.18, rim_r * 0.28, spoke_w * 1.25), spoke_rot)
			_append_box_to_st(st, Vector3(side * width * 0.27, dir_y * mid_r, dir_z * mid_r), Vector3(width * 0.16, rim_r * 0.56, spoke_w), spoke_rot)
			var flare_pos := Vector3(side * width * 0.31, dir_y * rim_r * 0.76, dir_z * rim_r * 0.76)
			_append_box_to_st(st, flare_pos, Vector3(width * 0.12, rim_r * 0.30, spoke_w * 0.82), spoke_rot)

	return _commit_rim_with_brakes(st, rim_r, width, true)
