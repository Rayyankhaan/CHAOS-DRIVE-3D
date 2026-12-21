class_name CustomizationCatalog
extends RefCounted

## Configurable catalog of vehicle paints, rim styles, cosmetic body parts,
## performance upgrade tiers (Level 1..5), and collection milestone rewards.

const MAX_UPGRADE_LEVEL: int = 5
const UPGRADE_COSTS: Array[int] = [150, 300, 500, 800, 1200]

const UPGRADE_CATEGORIES: Array[Dictionary] = [
	{"id": "engine", "name": "ENGINE", "desc": "+5% Acceleration per level"},
	{"id": "transmission", "name": "TRANSMISSION", "desc": "+2.0 m/s Top Speed per level"},
	{"id": "handling", "name": "HANDLING", "desc": "+4% Steering Grip per level"},
	{"id": "nitro", "name": "NITRO SYSTEM", "desc": "+8% Charge & Duration per level"},
	{"id": "armor", "name": "ARMOR PLATING", "desc": "+1 Hit Shield at Lv.2 & Lv.5"},
]

const PAINT_ORDER: Array[String] = [
	"default",
	"gloss_cobalt",
	"gloss_crimson",
	"matte_stealth",
	"gloss_emerald",
	"metallic_silver",
	"metallic_gold",
	"matte_arctic",
	"matte_sand",
	"pearl_sunset",
	"pearl_cyber",
	"pearl_midnight",
]

static var PAINTS: Dictionary = {
	"default": {"id": "default", "name": "Factory Finish", "finish": "Stock", "price": 0, "color": Color.WHITE, "metallic": 0.55, "roughness": 0.16, "clearcoat": true},
	"gloss_cobalt": {"id": "gloss_cobalt", "name": "Gloss Cobalt", "finish": "Glossy", "price": 0, "color": Color(0.05, 0.36, 0.96), "metallic": 0.52, "roughness": 0.14, "clearcoat": true},
	"gloss_crimson": {"id": "gloss_crimson", "name": "Gloss Crimson", "finish": "Glossy", "price": 0, "color": Color(0.90, 0.10, 0.16), "metallic": 0.50, "roughness": 0.14, "clearcoat": true},
	"matte_stealth": {"id": "matte_stealth", "name": "Matte Stealth", "finish": "Matte", "price": 0, "color": Color(0.10, 0.11, 0.14), "metallic": 0.14, "roughness": 0.72, "clearcoat": false},
	"gloss_emerald": {"id": "gloss_emerald", "name": "Gloss Venom", "finish": "Glossy", "price": 150, "color": Color(0.10, 0.78, 0.34), "metallic": 0.48, "roughness": 0.14, "clearcoat": true},
	"metallic_silver": {"id": "metallic_silver", "name": "Metallic Chrome", "finish": "Metallic", "price": 200, "color": Color(0.80, 0.84, 0.90), "metallic": 0.88, "roughness": 0.18, "clearcoat": true},
	"metallic_gold": {"id": "metallic_gold", "name": "Metallic Solar", "finish": "Metallic", "price": 280, "color": Color(0.94, 0.70, 0.16), "metallic": 0.86, "roughness": 0.18, "clearcoat": true},
	"matte_arctic": {"id": "matte_arctic", "name": "Matte Arctic", "finish": "Matte", "price": 220, "color": Color(0.90, 0.93, 0.96), "metallic": 0.10, "roughness": 0.68, "clearcoat": false},
	"matte_sand": {"id": "matte_sand", "name": "Matte Sahara", "finish": "Matte", "price": 220, "color": Color(0.78, 0.56, 0.32), "metallic": 0.12, "roughness": 0.70, "clearcoat": false},
	"pearl_sunset": {"id": "pearl_sunset", "name": "Pearl Sunset", "finish": "Pearl", "price": 350, "color": Color(0.96, 0.24, 0.58), "metallic": 0.72, "roughness": 0.12, "clearcoat": true},
	"pearl_cyber": {"id": "pearl_cyber", "name": "Pearl Cyber", "finish": "Pearl", "price": 350, "color": Color(0.12, 0.86, 0.88), "metallic": 0.72, "roughness": 0.12, "clearcoat": true},
	"pearl_midnight": {"id": "pearl_midnight", "name": "Pearl Nebula", "finish": "Pearl", "price": 420, "color": Color(0.42, 0.16, 0.92), "metallic": 0.76, "roughness": 0.11, "clearcoat": true},
}

const RIM_ORDER: Array[String] = [
	"default",
	"sport",
	"multi_spoke",
	"aero",
	"offroad",
	"premium_alloy",
]

static var RIMS: Dictionary = {
	"default": {"id": "default", "name": "Factory Rims", "price": 0, "color": Color.WHITE},
	"sport": {"id": "sport", "name": "Sport 5-Spoke", "price": 0, "color": Color(0.82, 0.86, 0.92)},
	"multi_spoke": {"id": "multi_spoke", "name": "Multi-Spoke Race", "price": 200, "color": Color(0.90, 0.92, 0.95)},
	"aero": {"id": "aero", "name": "Aero Turbine", "price": 300, "color": Color(0.28, 0.84, 1.0)},
	"offroad": {"id": "offroad", "name": "Off-Road Beadlock", "price": 350, "color": Color(0.32, 0.36, 0.42)},
	"premium_alloy": {"id": "premium_alloy", "name": "Premium Y-Alloy", "price": 500, "color": Color(0.96, 0.78, 0.30)},
}

const BODY_CATEGORIES: Array[String] = ["splitter", "spoiler", "skirts", "diffuser", "hood", "decal"]

static var BODY_OPTIONS: Dictionary = {
	"splitter": [
		{"id": "stock", "name": "Stock Front", "price": 0},
		{"id": "carbon_lip", "name": "Carbon Splitter", "price": 180},
	],
	"spoiler": [
		{"id": "stock", "name": "Stock Rear", "price": 0},
		{"id": "gt_wing", "name": "GT Track Wing", "price": 250},
		{"id": "twin_blade", "name": "Twin-Blade Wing", "price": 400},
	],
	"skirts": [
		{"id": "stock", "name": "Stock Sides", "price": 0},
		{"id": "carbon_skirts", "name": "Aero Side Skirts", "price": 180},
	],
	"diffuser": [
		{"id": "stock", "name": "Stock Bumper", "price": 0},
		{"id": "finned_diffuser", "name": "Race Diffuser", "price": 220},
	],
	"hood": [
		{"id": "stock", "name": "Stock Hood", "price": 0},
		{"id": "hood_vents", "name": "Twin Hood Vents", "price": 200},
	],
	"decal": [
		{"id": "none", "name": "No Decal", "price": 0},
		{"id": "twin_stripes", "name": "Racing Stripes", "price": 150},
		{"id": "side_apex", "name": "Apex Side Blades", "price": 250},
	],
}

const COLLECTION_MILESTONES: Array[Dictionary] = [
	{"id": "cars_3", "count": 3, "coin_reward": 350, "bonus_type": "paint", "bonus_id": "pearl_sunset", "bonus_label": "Pearl Sunset Paint"},
	{"id": "cars_5", "count": 5, "coin_reward": 600, "bonus_type": "rim", "bonus_id": "aero", "bonus_label": "Aero Turbine Rims"},
	{"id": "cars_8", "count": 8, "coin_reward": 1000, "bonus_type": "paint", "bonus_id": "pearl_midnight", "bonus_label": "Pearl Nebula Paint"},
	{"id": "cars_12", "count": 12, "coin_reward": 2500, "bonus_type": "rim", "bonus_id": "premium_alloy", "bonus_label": "Premium Y-Alloy Rims"},
]


static func get_upgrade_cost(current_level: int) -> int:
	if current_level < 0 or current_level >= MAX_UPGRADE_LEVEL:
		return 0
	return UPGRADE_COSTS[current_level]


static func build_paint_material(paint_id: String, fallback_color: Color) -> StandardMaterial3D:
	var p: Dictionary = PAINTS.get(paint_id, PAINTS["default"])
	var col: Color = fallback_color if paint_id == "default" else (p["color"] as Color)
	var finish: String = str(p.get("finish", "Glossy"))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = float(p["metallic"])
	mat.roughness = float(p["roughness"])
	var cc: bool = bool(p["clearcoat"])
	mat.clearcoat_enabled = cc
	if cc:
		mat.clearcoat = 0.96 if finish == "Metallic" else 1.0
		mat.clearcoat_roughness = 0.04 if finish == "Pearl" else (0.07 if finish == "Metallic" else 0.05)
	if finish == "Pearl":
		mat.rim_enabled = true
		mat.rim = 0.26
		mat.rim_tint = 0.55
	elif finish == "Metallic" or finish == "Glossy":
		mat.rim_enabled = true
		mat.rim = 0.16
		mat.rim_tint = 0.40
	return mat


static func get_body_option_info(category: String, option_id: String) -> Dictionary:
	var opts: Array = BODY_OPTIONS.get(category, [])
	for o in opts:
		if str(o["id"]) == option_id:
			return o
	return opts[0] if not opts.is_empty() else {"id": "stock", "name": "Stock", "price": 0}
