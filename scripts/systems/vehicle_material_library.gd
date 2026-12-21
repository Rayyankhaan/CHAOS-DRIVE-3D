class_name VehicleMaterialLibrary
extends RefCounted

## Shared cached PBR material library for player vehicles, traffic vehicles,
## and the Garage showroom preview.

static var _base_mats: Dictionary = {}
static var _paint_mats: Dictionary = {}
static var _rim_mats: Dictionary = {}
static var _decal_mats: Dictionary = {}


static func _load_cached(key: String, path: String) -> Material:
	if not _base_mats.has(key):
		_base_mats[key] = load(path)
	return _base_mats[key]


static func get_glass_material() -> Material:
	return _load_cached("glass", "res://assets/materials/car_glass.tres")


static func get_trim_material() -> Material:
	return _load_cached("trim", "res://assets/materials/car_trim_dark.tres")


static func get_headlight_material() -> Material:
	return _load_cached("headlights", "res://assets/materials/headlight_emissive.tres")


static func get_taillight_material() -> Material:
	return _load_cached("taillights", "res://assets/materials/taillight_emissive.tres")


static func get_tire_material() -> Material:
	return _load_cached("tire", "res://assets/materials/tire_rubber.tres")


static func get_rotor_material() -> Material:
	return _load_cached("rotor", "res://assets/materials/brake_rotor.tres")


static func get_caliper_material() -> Material:
	return _load_cached("caliper", "res://assets/materials/brake_caliper.tres")


static func get_alloy_material() -> Material:
	return _load_cached("alloy", "res://assets/materials/wheel_alloy.tres")


static func get_paint_material(paint_id: String, fallback_col: Color) -> StandardMaterial3D:
	var key: String = "%s_%s" % [paint_id, fallback_col.to_html(false)]
	if not _paint_mats.has(key):
		_paint_mats[key] = CustomizationCatalog.build_paint_material(paint_id, fallback_col)
	return _paint_mats[key]


static func get_rim_material(col: Color) -> StandardMaterial3D:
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


static func get_decal_material(paint_id: String, fallback_col: Color) -> StandardMaterial3D:
	var base_col: Color = fallback_col if paint_id == "default" else Color(CustomizationCatalog.PAINTS.get(paint_id, {}).get("color", fallback_col))
	var bright: bool = base_col.get_luminance() > 0.55
	var dkey: String = "dark" if bright else "light"
	if not _decal_mats.has(dkey):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.08, 0.10, 0.14) if bright else Color(0.95, 0.96, 0.98)
		m.roughness = 0.22
		m.metallic = 0.25
		_decal_mats[dkey] = m
	return _decal_mats[dkey]
