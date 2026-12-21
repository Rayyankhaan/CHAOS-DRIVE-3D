class_name VehicleCatalog
extends RefCounted

## Configurable catalog of all 12 playable vehicles, rarity tiers, handling stats,
## visual mesh archetypes, cosmetic anchor bounds, and unlock prices.

enum Rarity {
	COMMON,
	RARE,
	EPIC,
	LEGENDARY,
}

const VEHICLE_ORDER: Array[String] = [
	"apex_blue",
	"street_mini",
	"velocity_gt",
	"aero_sprint",
	"titan_suv",
	"thunder_x",
	"shadow_zx",
	"rough_rider",
	"inferno_x",
	"vortex_gt",
	"phantom_rs",
	"monster_torque",
]

static var _rarity_meta: Dictionary = {
	Rarity.COMMON: {"label": "COMMON", "color": Color(0.62, 0.78, 0.96)},
	Rarity.RARE: {"label": "RARE", "color": Color(0.22, 0.88, 1.0)},
	Rarity.EPIC: {"label": "EPIC", "color": Color(0.76, 0.36, 1.0)},
	Rarity.LEGENDARY: {"label": "LEGENDARY", "color": Color(1.0, 0.82, 0.22)},
}

static var _specs: Dictionary = {
	"apex_blue": {
		"id": "apex_blue",
		"name": "Apex Blue",
		"tagline": "Balanced Arcade Sports Coupe",
		"rarity": Rarity.COMMON,
		"price": 0,
		"mesh_kind": ProceduralVehicleMeshes.VehicleKind.PLAYER_SPORTS,
		"paint_color": Color(0.05, 0.36, 0.96),
		"rim_color": Color(0.76, 0.80, 0.86),
		"max_speed": 64.0,
		"accel_low": 24.0,
		"accel_high": 9.5,
		"max_lateral": 11.2,
		"steer_resp": 6.8,
		"high_speed_steer": 0.76,
		"armor_hits": 0,
		"nitro_bonus": 0.04,
		"wheel_x_f": 0.79, "wheel_x_r": 0.81, "wheel_z_f": -1.36, "wheel_z_r": 1.36, "wheel_r": 0.34,
		"dims": {"zf": -2.22, "zr": 2.18, "hw": 0.96, "y_low": 0.19, "y_hood": 0.70, "y_roof": 1.22, "y_deck": 0.89},
		"stat_speed": 0.70, "stat_accel": 0.68, "stat_handling": 0.75, "stat_nitro": 0.65, "stat_durability": 0.45,
	},
	"street_mini": {
		"id": "street_mini",
		"name": "Street Mini",
		"tagline": "Ultra-Agile Urban Hot Hatch",
		"rarity": Rarity.COMMON,
		"price": 500,
		"mesh_kind": ProceduralVehicleMeshes.VehicleKind.PLAYER_MINI,
		"paint_color": Color(0.98, 0.36, 0.10),
		"rim_color": Color(0.92, 0.94, 0.96),
		"max_speed": 60.5,
		"accel_low": 26.5,
		"accel_high": 8.9,
		"max_lateral": 13.0,
		"steer_resp": 8.6,
		"high_speed_steer": 0.86,
		"armor_hits": 0,
		"nitro_bonus": 0.10,
		"wheel_x_f": 0.75, "wheel_x_r": 0.76, "wheel_z_f": -1.16, "wheel_z_r": 1.14, "wheel_r": 0.34,
		"dims": {"zf": -1.82, "zr": 1.80, "hw": 0.90, "y_low": 0.19, "y_hood": 0.78, "y_roof": 1.42, "y_deck": 1.02},
		"stat_speed": 0.62, "stat_accel": 0.76, "stat_handling": 0.96, "stat_nitro": 0.72, "stat_durability": 0.40,
	},
	"velocity_gt": {
		"id": "velocity_gt",
		"name": "Velocity GT",
		"tagline": "Twin-Turbo Highway Grand Tourer",
		"rarity": Rarity.RARE,
		"price": 1000,
		"mesh_kind": ProceduralVehicleMeshes.VehicleKind.PLAYER_VELOCITY_GT,
		"paint_color": Color(0.88, 0.10, 0.16),
		"rim_color": Color(0.92, 0.76, 0.34),
		"max_speed": 67.5,
		"accel_low": 25.5,
		"accel_high": 10.8,
		"max_lateral": 11.8,
		"steer_resp": 7.2,
		"high_speed_steer": 0.79,
		"armor_hits": 0,
		"nitro_bonus": 0.08,
		"wheel_x_f": 0.81, "wheel_x_r": 0.83, "wheel_z_f": -1.42, "wheel_z_r": 1.38, "wheel_r": 0.34,
		"dims": {"zf": -2.32, "zr": 2.26, "hw": 0.98, "y_low": 0.18, "y_hood": 0.72, "y_roof": 1.23, "y_deck": 0.91},
		"stat_speed": 0.80, "stat_accel": 0.76, "stat_handling": 0.81, "stat_nitro": 0.70, "stat_durability": 0.50,
	},
	"aero_sprint": {
		"id": "aero_sprint",
		"name": "Aero Sprint",
		"tagline": "Featherweight Track-Day Racer",
		"rarity": Rarity.RARE,
		"price": 1300,
		"mesh_kind": ProceduralVehicleMeshes.VehicleKind.PLAYER_AERO_SPRINT,
		"paint_color": Color(0.10, 0.82, 0.78),
		"rim_color": Color(0.92, 0.95, 0.98),
		"max_speed": 66.0,
		"accel_low": 28.0,
		"accel_high": 10.4,
		"max_lateral": 12.8,
		"steer_resp": 8.2,
		"high_speed_steer": 0.84,
		"armor_hits": 0,
		"nitro_bonus": 0.12,
		"wheel_x_f": 0.80, "wheel_x_r": 0.82, "wheel_z_f": -1.44, "wheel_z_r": 1.16, "wheel_r": 0.34,
		"dims": {"zf": -2.36, "zr": 2.16, "hw": 0.95, "y_low": 0.17, "y_hood": 0.60, "y_roof": 1.14, "y_deck": 0.80},
		"stat_speed": 0.76, "stat_accel": 0.82, "stat_handling": 0.94, "stat_nitro": 0.76, "stat_durability": 0.38,
	},
	"titan_suv": {
		"id": "titan_suv",
		"name": "Titan SUV",
		"tagline": "Reinforced All-Terrain Cruiser",
		"rarity": Rarity.RARE,
		"price": 1600,
		"mesh_kind": ProceduralVehicleMeshes.VehicleKind.PLAYER_TITAN_SUV,
		"paint_color": Color(0.16, 0.44, 0.34),
		"rim_color": Color(0.70, 0.74, 0.78),
		"max_speed": 64.5,
		"accel_low": 23.5,
		"accel_high": 9.8,
		"max_lateral": 10.9,
		"steer_resp": 6.4,
		"high_speed_steer": 0.76,
		"armor_hits": 1,
		"nitro_bonus": 0.06,
		"wheel_x_f": 0.88, "wheel_x_r": 0.88, "wheel_z_f": -1.50, "wheel_z_r": 1.48, "wheel_r": 0.44,
		"dims": {"zf": -2.40, "zr": 2.40, "hw": 1.04, "y_low": 0.32, "y_hood": 1.10, "y_roof": 1.84, "y_deck": 1.66},
		"stat_speed": 0.71, "stat_accel": 0.67, "stat_handling": 0.68, "stat_nitro": 0.66, "stat_durability": 0.92,
	},
	"thunder_x": {
		"id": "thunder_x",
		"name": "Thunder X",
		"tagline": "High-Acceleration Electric Hypercar",
		"rarity": Rarity.EPIC,
		"price": 1800,
		"mesh_kind": ProceduralVehicleMeshes.VehicleKind.PLAYER_THUNDER_X,
		"paint_color": Color(0.46, 0.14, 0.94),
		"rim_color": Color(0.42, 0.90, 1.0),
		"max_speed": 69.5,
		"accel_low": 31.0,
		"accel_high": 12.6,
		"max_lateral": 11.6,
		"steer_resp": 7.1,
		"high_speed_steer": 0.78,
		"armor_hits": 0,
		"nitro_bonus": 0.22,
		"wheel_x_f": 0.82, "wheel_x_r": 0.85, "wheel_z_f": -1.46, "wheel_z_r": 1.40, "wheel_r": 0.34,
		"dims": {"zf": -2.36, "zr": 2.28, "hw": 0.99, "y_low": 0.17, "y_hood": 0.68, "y_roof": 1.16, "y_deck": 0.86},
		"stat_speed": 0.86, "stat_accel": 0.94, "stat_handling": 0.80, "stat_nitro": 0.90, "stat_durability": 0.45,
	},
	"shadow_zx": {
		"id": "shadow_zx",
		"name": "Shadow ZX",
		"tagline": "Stealth Interceptor Wedge Coupe",
		"rarity": Rarity.EPIC,
		"price": 2100,
		"mesh_kind": ProceduralVehicleMeshes.VehicleKind.PLAYER_SHADOW_ZX,
		"paint_color": Color(0.14, 0.17, 0.24),
		"rim_color": Color(0.86, 0.22, 0.26),
		"max_speed": 69.0,
		"accel_low": 27.5,
		"accel_high": 11.6,
		"max_lateral": 12.2,
		"steer_resp": 7.6,
		"high_speed_steer": 0.81,
		"armor_hits": 0,
		"nitro_bonus": 0.16,
		"wheel_x_f": 0.81, "wheel_x_r": 0.83, "wheel_z_f": -1.40, "wheel_z_r": 1.38, "wheel_r": 0.34,
		"dims": {"zf": -2.32, "zr": 2.16, "hw": 0.98, "y_low": 0.18, "y_hood": 0.70, "y_roof": 1.18, "y_deck": 0.84},
		"stat_speed": 0.85, "stat_accel": 0.84, "stat_handling": 0.87, "stat_nitro": 0.82, "stat_durability": 0.52,
	},
	"rough_rider": {
		"id": "rough_rider",
		"name": "Rough Rider",
		"tagline": "Armored Rally Raid Truck",
		"rarity": Rarity.EPIC,
		"price": 2500,
		"mesh_kind": ProceduralVehicleMeshes.VehicleKind.PLAYER_ROUGH_RIDER,
		"paint_color": Color(0.90, 0.62, 0.12),
		"rim_color": Color(0.30, 0.33, 0.38),
		"max_speed": 65.5,
		"accel_low": 24.0,
		"accel_high": 10.2,
		"max_lateral": 10.8,
		"steer_resp": 6.4,
		"high_speed_steer": 0.76,
		"armor_hits": 1,
		"nitro_bonus": 0.08,
		"wheel_x_f": 0.88, "wheel_x_r": 0.88, "wheel_z_f": -1.48, "wheel_z_r": 1.46, "wheel_r": 0.44,
		"dims": {"zf": -2.36, "zr": 2.34, "hw": 1.04, "y_low": 0.33, "y_hood": 1.08, "y_roof": 1.82, "y_deck": 1.12},
		"stat_speed": 0.74, "stat_accel": 0.70, "stat_handling": 0.67, "stat_nitro": 0.68, "stat_durability": 0.96,
	},
	"inferno_x": {
		"id": "inferno_x",
		"name": "Inferno X",
		"tagline": "Supercharged Muscle-Track Coupe",
		"rarity": Rarity.EPIC,
		"price": 2900,
		"mesh_kind": ProceduralVehicleMeshes.VehicleKind.PLAYER_INFERNO_X,
		"paint_color": Color(0.95, 0.24, 0.08),
		"rim_color": Color(0.96, 0.76, 0.28),
		"max_speed": 70.5,
		"accel_low": 29.5,
		"accel_high": 12.2,
		"max_lateral": 11.4,
		"steer_resp": 6.9,
		"high_speed_steer": 0.77,
		"armor_hits": 0,
		"nitro_bonus": 0.20,
		"wheel_x_f": 0.82, "wheel_x_r": 0.84, "wheel_z_f": -1.40, "wheel_z_r": 1.40, "wheel_r": 0.34,
		"dims": {"zf": -2.28, "zr": 2.24, "hw": 0.99, "y_low": 0.19, "y_hood": 0.78, "y_roof": 1.28, "y_deck": 0.92},
		"stat_speed": 0.89, "stat_accel": 0.90, "stat_handling": 0.77, "stat_nitro": 0.88, "stat_durability": 0.58,
	},
	"vortex_gt": {
		"id": "vortex_gt",
		"name": "Vortex GT",
		"tagline": "Futuristic Streamlined Hyper-Tourer",
		"rarity": Rarity.LEGENDARY,
		"price": 3400,
		"mesh_kind": ProceduralVehicleMeshes.VehicleKind.PLAYER_VORTEX_GT,
		"paint_color": Color(0.12, 0.62, 0.98),
		"rim_color": Color(0.94, 0.96, 1.0),
		"max_speed": 71.5,
		"accel_low": 29.5,
		"accel_high": 12.8,
		"max_lateral": 12.1,
		"steer_resp": 7.5,
		"high_speed_steer": 0.80,
		"armor_hits": 0,
		"nitro_bonus": 0.24,
		"wheel_x_f": 0.81, "wheel_x_r": 0.83, "wheel_z_f": -1.42, "wheel_z_r": 1.40, "wheel_r": 0.34,
		"dims": {"zf": -2.34, "zr": 2.36, "hw": 0.98, "y_low": 0.18, "y_hood": 0.72, "y_roof": 1.20, "y_deck": 0.86},
		"stat_speed": 0.93, "stat_accel": 0.90, "stat_handling": 0.86, "stat_nitro": 0.92, "stat_durability": 0.55,
	},
	"phantom_rs": {
		"id": "phantom_rs",
		"name": "Phantom RS",
		"tagline": "Aerodynamic Prototype Supercar",
		"rarity": Rarity.LEGENDARY,
		"price": 4000,
		"mesh_kind": ProceduralVehicleMeshes.VehicleKind.PLAYER_PHANTOM_RS,
		"paint_color": Color(0.86, 0.88, 0.94),
		"rim_color": Color(0.24, 0.82, 1.0),
		"max_speed": 72.5,
		"accel_low": 30.5,
		"accel_high": 13.2,
		"max_lateral": 12.4,
		"steer_resp": 7.8,
		"high_speed_steer": 0.82,
		"armor_hits": 0,
		"nitro_bonus": 0.22,
		"wheel_x_f": 0.83, "wheel_x_r": 0.85, "wheel_z_f": -1.44, "wheel_z_r": 1.42, "wheel_r": 0.34,
		"dims": {"zf": -2.38, "zr": 2.30, "hw": 1.00, "y_low": 0.17, "y_hood": 0.66, "y_roof": 1.14, "y_deck": 0.84},
		"stat_speed": 0.96, "stat_accel": 0.93, "stat_handling": 0.90, "stat_nitro": 0.90, "stat_durability": 0.54,
	},
	"monster_torque": {
		"id": "monster_torque",
		"name": "Monster Torque",
		"tagline": "Oversized Heavy Off-Road Titan",
		"rarity": Rarity.LEGENDARY,
		"price": 4600,
		"mesh_kind": ProceduralVehicleMeshes.VehicleKind.PLAYER_MONSTER_TORQUE,
		"paint_color": Color(0.18, 0.76, 0.24),
		"rim_color": Color(0.95, 0.78, 0.20),
		"max_speed": 67.0,
		"accel_low": 27.0,
		"accel_high": 11.2,
		"max_lateral": 11.0,
		"steer_resp": 6.6,
		"high_speed_steer": 0.76,
		"armor_hits": 2,
		"nitro_bonus": 0.14,
		"wheel_x_f": 0.96, "wheel_x_r": 0.96, "wheel_z_f": -1.50, "wheel_z_r": 1.50, "wheel_r": 0.58,
		"dims": {"zf": -2.42, "zr": 2.34, "hw": 1.06, "y_low": 0.68, "y_hood": 1.42, "y_roof": 2.14, "y_deck": 1.44},
		"stat_speed": 0.78, "stat_accel": 0.82, "stat_handling": 0.70, "stat_nitro": 0.78, "stat_durability": 1.00,
	},
}


static func get_spec(vehicle_id: String) -> Dictionary:
	if _specs.has(vehicle_id):
		return _specs[vehicle_id]
	return _specs["apex_blue"]


static func get_all_ids() -> Array[String]:
	return VEHICLE_ORDER.duplicate()


static func get_rarity_info(rarity_val: int) -> Dictionary:
	if _rarity_meta.has(rarity_val):
		return _rarity_meta[rarity_val]
	return _rarity_meta[Rarity.COMMON]


static func get_upgraded_stats(vehicle_id: String, upgrades: Dictionary) -> Dictionary:
	var base: Dictionary = get_spec(vehicle_id)
	var eng_lv: int = clampi(int(upgrades.get("engine", 0)), 0, 5)
	var trans_lv: int = clampi(int(upgrades.get("transmission", 0)), 0, 5)
	var hand_lv: int = clampi(int(upgrades.get("handling", 0)), 0, 5)
	var nitro_lv: int = clampi(int(upgrades.get("nitro", 0)), 0, 5)
	var armor_lv: int = clampi(int(upgrades.get("armor", 0)), 0, 5)

	var armor_bonus: int = 0
	if armor_lv >= 5:
		armor_bonus = 2
	elif armor_lv >= 2:
		armor_bonus = 1

	return {
		"max_speed": float(base["max_speed"]) + float(trans_lv) * 2.0,
		"accel_low": float(base["accel_low"]) * (1.0 + float(eng_lv) * 0.05),
		"accel_high": float(base["accel_high"]) * (1.0 + float(eng_lv) * 0.05),
		"max_lateral": float(base["max_lateral"]) * (1.0 + float(hand_lv) * 0.032),
		"steer_resp": float(base["steer_resp"]) * (1.0 + float(hand_lv) * 0.04),
		"high_speed_steer": minf(0.92, float(base["high_speed_steer"]) + float(hand_lv) * 0.015),
		"nitro_bonus": float(base["nitro_bonus"]) + float(nitro_lv) * 0.08,
		"nitro_drain_mult": maxf(0.68, 1.0 - float(nitro_lv) * 0.055),
		"armor_hits": mini(3, int(base["armor_hits"]) + armor_bonus),
		# Normalized UI ratings (0..1)
		"stat_speed": minf(1.0, float(base["stat_speed"]) + float(trans_lv) * 0.04),
		"stat_accel": minf(1.0, float(base["stat_accel"]) + float(eng_lv) * 0.04),
		"stat_handling": minf(1.0, float(base["stat_handling"]) + float(hand_lv) * 0.04),
		"stat_nitro": minf(1.0, float(base["stat_nitro"]) + float(nitro_lv) * 0.05),
		"stat_durability": minf(1.0, float(base["stat_durability"]) + float(armor_lv) * 0.08),
	}


static func set_vehicle_price(vehicle_id: String, new_price: int) -> void:
	if _specs.has(vehicle_id):
		_specs[vehicle_id]["price"] = maxi(0, new_price)
