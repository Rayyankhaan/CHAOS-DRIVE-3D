class_name MissionManager
extends Node

## Manages 3 active rotating missions per session, live run progress tracking,
## duplicate-safe coin rewards, and persistent completion/claim state.

signal missions_updated
signal mission_completed(mission_info: Dictionary)

const ACTIVE_SLOT_COUNT: int = 3

const MISSION_POOL: Array[Dictionary] = [
	{"id": "dist_1000", "title": "Drive 1,000 m in one run", "type": "run_distance", "target": 1000.0, "reward": 120},
	{"id": "coins_30", "title": "Collect 30 coins", "type": "total_coins", "target": 30.0, "reward": 150},
	{"id": "nearmiss_5", "title": "Perform 5 near-misses", "type": "total_near_misses", "target": 5.0, "reward": 140},
	{"id": "nitro_3", "title": "Activate nitro 3 times", "type": "total_nitro", "target": 3.0, "reward": 130},
	{"id": "survive_90", "title": "Survive for 90 seconds", "type": "run_survival", "target": 90.0, "reward": 160},
	{"id": "nocrash_1500", "title": "Avoid crashes for 1,500 m", "type": "run_distance", "target": 1500.0, "reward": 220},
	{"id": "coins_run_15", "title": "Collect 15 coins in one run", "type": "run_coins", "target": 15.0, "reward": 135},
	{"id": "ramps_3", "title": "Launch off 3 stunt ramps", "type": "total_ramps", "target": 3.0, "reward": 140},
	{"id": "nearmiss_run_6", "title": "6 near-misses in one run", "type": "run_near_misses", "target": 6.0, "reward": 180},
]

var _save_manager: SaveManager = null
var _active_slots: Array[Dictionary] = []
var _run_time_sec: float = 0.0
var _run_coins: int = 0
var _run_near_misses: int = 0


func initialize(save_mgr: SaveManager) -> void:
	_save_manager = save_mgr
	_load_or_init_slots()


func _load_or_init_slots() -> void:
	_active_slots.clear()
	if _save_manager != null and not _save_manager.active_missions.is_empty():
		for item in _save_manager.active_missions:
			if item is Dictionary and _find_template(str(item.get("id", ""))).size() > 0:
				var tid: String = str(item["id"])
				var tmpl: Dictionary = _find_template(tid)
				var completed: bool = bool(item.get("completed", false))
				var claimed: bool = bool(item.get("claimed", false))
				var prog: float = float(item.get("progress", 0.0))
				if completed and not claimed:
					# Safety recovery: award unclaimed completion once
					claimed = true
					if _save_manager != null:
						_save_manager.add_coins(int(tmpl["reward"]), false, false)
				_active_slots.append({
					"id": tid,
					"progress": minf(prog, float(tmpl["target"])),
					"completed": completed,
					"claimed": claimed,
				})

	while _active_slots.size() < ACTIVE_SLOT_COUNT:
		_active_slots.append(_next_rotating_slot())

	_sync_to_save(true)
	missions_updated.emit()


func _find_template(mission_id: String) -> Dictionary:
	for tmpl in MISSION_POOL:
		if str(tmpl["id"]) == mission_id:
			return tmpl
	return {}


func _next_rotating_slot() -> Dictionary:
	var cursor: int = _save_manager.mission_rotation_cursor if _save_manager != null else 0
	var used_ids: Array[String] = []
	for s in _active_slots:
		used_ids.append(str(s["id"]))

	for offset in range(MISSION_POOL.size()):
		var idx: int = (cursor + offset) % MISSION_POOL.size()
		var candidate_id: String = str(MISSION_POOL[idx]["id"])
		if not used_ids.has(candidate_id):
			if _save_manager != null:
				_save_manager.mission_rotation_cursor = (idx + 1) % MISSION_POOL.size()
			return {
				"id": candidate_id,
				"progress": 0.0,
				"completed": false,
				"claimed": false,
			}

	var fallback: Dictionary = MISSION_POOL[cursor % MISSION_POOL.size()]
	if _save_manager != null:
		_save_manager.mission_rotation_cursor = (cursor + 1) % MISSION_POOL.size()
	return {
		"id": str(fallback["id"]),
		"progress": 0.0,
		"completed": false,
		"claimed": false,
	}


func start_run() -> void:
	_run_time_sec = 0.0
	_run_coins = 0
	_run_near_misses = 0

	# Reset per-run mission progress for incomplete single-run missions
	for slot in _active_slots:
		if bool(slot["completed"]):
			continue
		var tmpl: Dictionary = _find_template(str(slot["id"]))
		var mtype: String = str(tmpl.get("type", ""))
		if mtype.begins_with("run_"):
			slot["progress"] = 0.0

	_sync_to_save(false)
	missions_updated.emit()


func update_run(delta: float, distance_m: float) -> void:
	_run_time_sec += delta
	var changed: bool = false

	for i in range(_active_slots.size()):
		var slot: Dictionary = _active_slots[i]
		if bool(slot["completed"]):
			continue
		var tmpl: Dictionary = _find_template(str(slot["id"]))
		var mtype: String = str(tmpl.get("type", ""))
		var target: float = float(tmpl["target"])

		if mtype == "run_distance":
			if distance_m > float(slot["progress"]):
				slot["progress"] = minf(distance_m, target)
				changed = true
		elif mtype == "run_survival":
			if _run_time_sec > float(slot["progress"]):
				slot["progress"] = minf(_run_time_sec, target)
				changed = true

		if float(slot["progress"]) >= target:
			_complete_slot(i)
			changed = true

	if changed:
		missions_updated.emit()


func record_coin_collected(amount: int = 1) -> void:
	_run_coins += amount
	_advance_missions_by_type("total_coins", float(amount), false)
	_advance_missions_by_type("run_coins", float(_run_coins), true)


func record_near_miss() -> void:
	_run_near_misses += 1
	_advance_missions_by_type("total_near_misses", 1.0, false)
	_advance_missions_by_type("run_near_misses", float(_run_near_misses), true)


func record_nitro_activated() -> void:
	_advance_missions_by_type("total_nitro", 1.0, false)


func record_ramp_jump() -> void:
	_advance_missions_by_type("total_ramps", 1.0, false)


func _advance_missions_by_type(mtype: String, value: float, is_absolute: bool) -> void:
	var changed: bool = false
	for i in range(_active_slots.size()):
		var slot: Dictionary = _active_slots[i]
		if bool(slot["completed"]):
			continue
		var tmpl: Dictionary = _find_template(str(slot["id"]))
		if str(tmpl.get("type", "")) != mtype:
			continue
		var target: float = float(tmpl["target"])
		var new_prog: float = value if is_absolute else (float(slot["progress"]) + value)
		slot["progress"] = minf(new_prog, target)
		changed = true
		if float(slot["progress"]) >= target:
			_complete_slot(i)
	if changed:
		missions_updated.emit()


func _complete_slot(slot_idx: int) -> void:
	var slot: Dictionary = _active_slots[slot_idx]
	if bool(slot["completed"]) or bool(slot["claimed"]):
		return

	var tmpl: Dictionary = _find_template(str(slot["id"]))
	var reward: int = int(tmpl.get("reward", 100))
	slot["completed"] = true
	slot["claimed"] = true
	slot["progress"] = float(tmpl["target"])

	if _save_manager != null:
		_save_manager.add_coins(reward, false, true)
	_sync_to_save(true)

	mission_completed.emit({
		"id": slot["id"],
		"title": tmpl["title"],
		"reward": reward,
	})


func rotate_completed_missions() -> int:
	var rotated_count: int = 0
	for i in range(_active_slots.size()):
		if bool(_active_slots[i]["completed"]) and bool(_active_slots[i]["claimed"]):
			_active_slots[i] = _next_rotating_slot()
			rotated_count += 1
	if rotated_count > 0:
		_sync_to_save(true)
		missions_updated.emit()
	return rotated_count


func has_completed_slots() -> bool:
	for slot in _active_slots:
		if bool(slot["completed"]):
			return true
	return false


func get_missions_display() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot in _active_slots:
		var tmpl: Dictionary = _find_template(str(slot["id"]))
		if tmpl.is_empty():
			continue
		out.append({
			"id": slot["id"],
			"title": tmpl["title"],
			"progress": float(slot["progress"]),
			"target": float(tmpl["target"]),
			"reward": int(tmpl["reward"]),
			"completed": bool(slot["completed"]),
			"claimed": bool(slot["claimed"]),
		})
	return out


func finalize_run() -> void:
	_sync_to_save(true)


func _sync_to_save(save_disk: bool) -> void:
	if _save_manager == null:
		return
	_save_manager.active_missions = _active_slots.duplicate(true)
	if save_disk:
		_save_manager.save_all()
