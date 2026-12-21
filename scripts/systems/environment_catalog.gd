class_name EnvironmentCatalog
extends RefCounted

## Configurable catalog of all 5 playable worlds:
## Metro Rush, Neon District, Desert Fury, Frozen Pass, and Coastal Chaos.

const ENV_ORDER: Array[String] = [
	"metro_rush",
	"neon_district",
	"desert_fury",
	"frozen_pass",
	"coastal_chaos",
]

static var _specs: Dictionary = {
	"metro_rush": {
		"id": "metro_rush",
		"name": "Metro Rush",
		"description": "Sunlit 3-lane urban expressway lined with skyscrapers and highway gantries.",
		"difficulty": "1 / 5  EASY",
		"price": 0,
		"accent_color": Color(0.22, 0.74, 1.0),
		"sky_top": Color(0.08, 0.30, 0.72),
		"sky_horizon": Color(0.88, 0.94, 1.0),
		"ground_horizon": Color(0.72, 0.82, 0.92),
		"fog_color": Color(0.68, 0.80, 0.92),
		"fog_density": 0.0030,
		"light_color": Color(1.0, 0.97, 0.92),
		"light_energy": 1.25,
		"ambient_energy": 0.72,
		"weather": "clear",
		"ambient_audio": "res://assets/audio/ambient_metro.wav",
		"traffic_speed_mult": 1.0,
	},
	"neon_district": {
		"id": "neon_district",
		"name": "Neon District",
		"description": "Midnight cyber-metropolis with glowing neon tunnels, rain-slick asphalt, and laser gates.",
		"difficulty": "3 / 5  MEDIUM-HARD",
		"price": 400,
		"accent_color": Color(0.85, 0.28, 0.96),
		"sky_top": Color(0.02, 0.03, 0.10),
		"sky_horizon": Color(0.24, 0.14, 0.46),
		"ground_horizon": Color(0.08, 0.06, 0.18),
		"fog_color": Color(0.14, 0.09, 0.28),
		"fog_density": 0.0042,
		"light_color": Color(0.68, 0.80, 1.0),
		"light_energy": 0.78,
		"ambient_energy": 0.55,
		"weather": "rain",
		"ambient_audio": "res://assets/audio/ambient_neon.wav",
		"traffic_speed_mult": 1.06,
	},
	"desert_fury": {
		"id": "desert_fury",
		"name": "Desert Fury",
		"description": "Scorching red-rock canyon highway swept by golden sand dunes and dust storms.",
		"difficulty": "3 / 5  MEDIUM",
		"price": 750,
		"accent_color": Color(0.96, 0.62, 0.14),
		"sky_top": Color(0.78, 0.36, 0.12),
		"sky_horizon": Color(1.0, 0.84, 0.52),
		"ground_horizon": Color(0.82, 0.56, 0.32),
		"fog_color": Color(0.94, 0.72, 0.46),
		"fog_density": 0.0038,
		"light_color": Color(1.0, 0.86, 0.68),
		"light_energy": 1.38,
		"ambient_energy": 0.78,
		"weather": "sandstorm",
		"ambient_audio": "res://assets/audio/ambient_desert.wav",
		"traffic_speed_mult": 1.04,
	},
	"frozen_pass": {
		"id": "frozen_pass",
		"name": "Frozen Pass",
		"description": "High-altitude alpine pass with snowstorms, mountain tunnels, and slippery ice patches.",
		"difficulty": "4 / 5  HARD",
		"price": 1100,
		"accent_color": Color(0.42, 0.92, 1.0),
		"sky_top": Color(0.22, 0.44, 0.72),
		"sky_horizon": Color(0.90, 0.96, 1.0),
		"ground_horizon": Color(0.75, 0.86, 0.94),
		"fog_color": Color(0.80, 0.90, 0.97),
		"fog_density": 0.0046,
		"light_color": Color(0.92, 0.96, 1.0),
		"light_energy": 1.15,
		"ambient_energy": 0.85,
		"weather": "snowfall",
		"ambient_audio": "res://assets/audio/ambient_snow.wav",
		"traffic_speed_mult": 1.08,
	},
	"coastal_chaos": {
		"id": "coastal_chaos",
		"name": "Coastal Chaos",
		"description": "Sunset ocean-side highway with palm cliffs, shimmering waves, and elevated sea bridges.",
		"difficulty": "5 / 5  EXTREME",
		"price": 1500,
		"accent_color": Color(0.98, 0.44, 0.52),
		"sky_top": Color(0.16, 0.16, 0.46),
		"sky_horizon": Color(1.0, 0.64, 0.48),
		"ground_horizon": Color(0.76, 0.44, 0.46),
		"fog_color": Color(0.94, 0.58, 0.48),
		"fog_density": 0.0032,
		"light_color": Color(1.0, 0.78, 0.58),
		"light_energy": 1.32,
		"ambient_energy": 0.76,
		"weather": "fog",
		"ambient_audio": "res://assets/audio/ambient_coastal.wav",
		"traffic_speed_mult": 1.12,
	},
}


static func get_spec(env_id: String) -> Dictionary:
	if _specs.has(env_id):
		return _specs[env_id]
	return _specs["metro_rush"]


static func get_all_ids() -> Array[String]:
	return ENV_ORDER.duplicate()


static func set_environment_price(env_id: String, new_price: int) -> void:
	if _specs.has(env_id):
		_specs[env_id]["price"] = maxi(0, new_price)
