class_name BrandTextCatalog
extends RefCounted

## Centralized branding strings, world slogans, color palette tokens,
## and anti-repeat randomized live gameplay message selector.

const COLOR_NAVY_BG: Color = Color(0.04, 0.07, 0.14, 0.94)
const COLOR_ELECTRIC_BLUE: Color = Color(0.12, 0.56, 1.0, 1.0)
const COLOR_CYAN_ACCENT: Color = Color(0.24, 0.90, 1.0, 1.0)
const COLOR_EPIC_PURPLE: Color = Color(0.76, 0.36, 1.0, 1.0)
const COLOR_LEGENDARY_GOLD: Color = Color(1.0, 0.84, 0.24, 1.0)
const COLOR_DANGER_ORANGE: Color = Color(0.98, 0.36, 0.18, 1.0)
const COLOR_SUCCESS_GREEN: Color = Color(0.24, 0.94, 0.62, 1.0)

const MAIN_MENU_SLOGANS: Array[String] = [
	"RULE THE ROAD.",
	"NO BRAKES. NO FEAR. JUST CHAOS.",
	"YOUR ROAD. YOUR RULES.",
	"READY FOR THE RIDE?",
]

const GARAGE_SLOGANS: Array[String] = [
	"PICK YOUR BEAST.",
	"BUILT FOR SPEED.",
	"YOUR NEXT LEGEND STARTS HERE.",
	"CUSTOMIZE YOUR RIDE.",
	"POWER UP YOUR RIDE.",
	"EVERY CAR HAS A STORY.",
]

const WORLD_SELECTOR_SLOGANS: Array[String] = [
	"FIVE WORLDS. ZERO LIMITS.",
	"CHOOSE YOUR BATTLEFIELD.",
	"CONQUER THE ROAD.",
	"DANGER IS EVERYWHERE.",
]

const WORLD_SLOGANS: Dictionary = {
	"metro_rush": "THE CITY NEVER SLEEPS.",
	"neon_district": "CHASE THE LIGHTS. ESCAPE THE CHAOS.",
	"desert_fury": "ONLY THE STRONG SURVIVE THE HEAT.",
	"frozen_pass": "ONE SLIP. GAME OVER.",
	"coastal_chaos": "THE ROAD ENDS. THE CHAOS DOESN'T.",
}

const GAME_OVER_SLOGANS: Array[String] = [
	"THE ROAD WON THIS TIME.",
	"CHAOS NEVER STOPS.",
	"ONE MORE RUN?",
	"GET BACK OUT THERE.",
	"YOUR NEXT RECORD IS WAITING.",
]

const LIVE_POOLS: Dictionary = {
	"near_miss": [
		"THAT WAS CLOSE!",
		"DANGER BONUS!",
		"TOO CLOSE FOR COMFORT!",
		"FEARLESS DRIVING!",
	],
	"nitro": [
		"NITRO ACTIVATED!",
		"FEEL THE SPEED!",
		"FULL THROTTLE!",
		"UNLEASH THE POWER!",
	],
	"speed": [
		"SPEED DEMON!",
		"LIGHTNING FAST!",
		"NO LIMITS!",
		"MAXIMUM VELOCITY!",
	],
	"coins": [
		"CASH IN!",
		"NICE CATCH!",
		"COIN STREAK!",
		"BONUS COLLECTED!",
	],
	"events": [
		"TRAFFIC JAM AHEAD!",
		"ROADBLOCK DETECTED!",
		"DANGER ZONE!",
		"STUNT ZONE AHEAD!",
		"SURVIVE THE CHAOS!",
	],
}

static var _last_indices: Dictionary = {}


static func pick_message(pool_key: String) -> String:
	var pool: Array = LIVE_POOLS.get(pool_key, [])
	if pool.is_empty():
		return ""
	return _pick_non_repeating("live_" + pool_key, pool)


static func pick_menu_slogan() -> String:
	return _pick_non_repeating("menu", MAIN_MENU_SLOGANS)


static func pick_garage_slogan() -> String:
	return _pick_non_repeating("garage", GARAGE_SLOGANS)


static func pick_world_selector_slogan() -> String:
	return _pick_non_repeating("worlds", WORLD_SELECTOR_SLOGANS)


static func pick_game_over_slogan() -> String:
	return _pick_non_repeating("gameover", GAME_OVER_SLOGANS)


static func get_world_slogan(env_id: String) -> String:
	return str(WORLD_SLOGANS.get(env_id, "RULE THE ROAD."))


static func _pick_non_repeating(bucket: String, items: Array) -> String:
	if items.size() <= 1:
		return str(items[0]) if not items.is_empty() else ""
	var prev_idx: int = int(_last_indices.get(bucket, -1))
	var idx: int = randi() % items.size()
	if idx == prev_idx:
		idx = (idx + 1 + (randi() % (items.size() - 1))) % items.size()
	_last_indices[bucket] = idx
	return str(items[idx])


static func get_vehicle_acquire_title(rarity: int) -> String:
	match rarity:
		VehicleCatalog.Rarity.RARE:
			return "RARE VEHICLE ACQUIRED!"
		VehicleCatalog.Rarity.EPIC:
			return "EPIC VEHICLE ACQUIRED!"
		VehicleCatalog.Rarity.LEGENDARY:
			return "LEGENDARY VEHICLE ACQUIRED!"
		_:
			return "NEW CAR UNLOCKED!"


static func style_headline_label(lbl: Label, col: Color = Color.WHITE, outline_px: int = 4) -> void:
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.09, 0.92))
	lbl.add_theme_constant_override("outline_size", outline_px)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.65))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
