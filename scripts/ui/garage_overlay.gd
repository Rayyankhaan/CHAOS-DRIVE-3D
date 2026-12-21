class_name GarageOverlay
extends Control

## Ultimate Garage Showroom with 12 procedural cars, rarity badges,
## live 3D paint/wheel/body customization, Level 1-5 upgrades, and collection milestones.

signal closed
signal vehicle_equipped(vehicle_id: String)
signal vehicle_unlocked(vehicle_name: String, rarity: int)
signal upgrade_purchased(cat_id: String, new_level: int)
signal ui_click

enum GarageTab {
	STATS,
	PAINT,
	RIMS,
	BODY,
	UPGRADE,
}

var _save_manager: SaveManager = null
var _vehicle_ids: Array[String] = []
var _browse_index: int = 0
var _active_tab: int = GarageTab.STATS
var _paint_mats: Dictionary = {}
var _rim_mats: Dictionary = {}
var _glb_root: Node3D = null
var _glb_cache: Dictionary = {}
var _row_style: StyleBoxFlat
var _tab_active_style: StyleBoxFlat
var _tab_idle_style: StyleBoxFlat
var _cam_target_pos: Vector3 = Vector3(3.05, 2.35, 5.15)
var _cam_target_fov: float = 44.0

@onready var _preview_viewport: SubViewport = $CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport
@onready var _preview_cam: Camera3D = $CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/PreviewCam
@onready var _car_pivot: Node3D = $CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot
@onready var _body_mesh: MeshInstance3D = $CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot/BodyMesh
@onready var _glass_mesh: MeshInstance3D = $CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot/GlassMesh
@onready var _trim_mesh: MeshInstance3D = $CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot/TrimMesh
@onready var _hl_mesh: MeshInstance3D = $CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot/HeadlightMesh
@onready var _tl_mesh: MeshInstance3D = $CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot/TaillightMesh
@onready var _cosmetic_nodes: Dictionary = {
	"splitter": $CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot/SplitterMesh,
	"spoiler": $CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot/SpoilerMesh,
	"skirts": $CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot/SkirtsMesh,
	"diffuser": $CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot/DiffuserMesh,
	"hood": $CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot/HoodMesh,
	"decal": $CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot/DecalMesh,
}
@onready var _wheel_nodes: Array[Node3D] = [
	$CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot/WheelFL,
	$CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot/WheelFR,
	$CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot/WheelRL,
	$CenterBox/Card/VBox/BodyRow/LeftCol/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/CarPivot/WheelRR,
]

@onready var _collection_label: Label = $CenterBox/Card/VBox/HeaderRow/CollectionBadge/CollectionLabel
@onready var _coins_label: Label = $CenterBox/Card/VBox/HeaderRow/CoinsBadge/CoinsLabel
@onready var _btn_close: Button = $CenterBox/Card/VBox/HeaderRow/BtnClose
@onready var _slogan_label: Label = $CenterBox/Card/VBox/SloganLabel
@onready var _milestone_toast: Label = $CenterBox/Card/VBox/MilestoneToast

@onready var _car_name_label: Label = $CenterBox/Card/VBox/BodyRow/LeftCol/NameRow/CarNameLabel
@onready var _rarity_badge: PanelContainer = $CenterBox/Card/VBox/BodyRow/LeftCol/NameRow/RarityBadge
@onready var _rarity_label: Label = $CenterBox/Card/VBox/BodyRow/LeftCol/NameRow/RarityBadge/RarityLabel
@onready var _car_tag_label: Label = $CenterBox/Card/VBox/BodyRow/LeftCol/CarTagLabel
@onready var _btn_prev: Button = $CenterBox/Card/VBox/BodyRow/LeftCol/NavActionRow/BtnPrev
@onready var _btn_next: Button = $CenterBox/Card/VBox/BodyRow/LeftCol/NavActionRow/BtnNext
@onready var _car_index_label: Label = $CenterBox/Card/VBox/BodyRow/LeftCol/NavActionRow/CarIndexLabel
@onready var _btn_action: Button = $CenterBox/Card/VBox/BodyRow/LeftCol/NavActionRow/BtnAction

@onready var _tab_buttons: Array[Button] = [
	$CenterBox/Card/VBox/BodyRow/RightCol/TabBar/TabStats,
	$CenterBox/Card/VBox/BodyRow/RightCol/TabBar/TabPaint,
	$CenterBox/Card/VBox/BodyRow/RightCol/TabBar/TabRims,
	$CenterBox/Card/VBox/BodyRow/RightCol/TabBar/TabBody,
	$CenterBox/Card/VBox/BodyRow/RightCol/TabBar/TabUpgrade,
]
@onready var _stats_view: VBoxContainer = $CenterBox/Card/VBox/BodyRow/RightCol/StatsView
@onready var _status_label: Label = $CenterBox/Card/VBox/BodyRow/RightCol/StatsView/StatusLabel
@onready var _speed_lbl: Label = $CenterBox/Card/VBox/BodyRow/RightCol/StatsView/SpeedLbl
@onready var _accel_lbl: Label = $CenterBox/Card/VBox/BodyRow/RightCol/StatsView/AccelLbl
@onready var _handling_lbl: Label = $CenterBox/Card/VBox/BodyRow/RightCol/StatsView/HandlingLbl
@onready var _nitro_lbl: Label = $CenterBox/Card/VBox/BodyRow/RightCol/StatsView/NitroLbl
@onready var _durability_lbl: Label = $CenterBox/Card/VBox/BodyRow/RightCol/StatsView/DurabilityLbl
@onready var _bar_speed: ProgressBar = $CenterBox/Card/VBox/BodyRow/RightCol/StatsView/SpeedBar
@onready var _bar_accel: ProgressBar = $CenterBox/Card/VBox/BodyRow/RightCol/StatsView/AccelBar
@onready var _bar_handling: ProgressBar = $CenterBox/Card/VBox/BodyRow/RightCol/StatsView/HandlingBar
@onready var _bar_nitro: ProgressBar = $CenterBox/Card/VBox/BodyRow/RightCol/StatsView/NitroBar
@onready var _bar_durability: ProgressBar = $CenterBox/Card/VBox/BodyRow/RightCol/StatsView/DurabilityBar
@onready var _milestones_label: Label = $CenterBox/Card/VBox/BodyRow/RightCol/StatsView/MilestonesLabel

@onready var _list_scroll: ScrollContainer = $CenterBox/Card/VBox/BodyRow/RightCol/ListScroll
@onready var _list_box: VBoxContainer = $CenterBox/Card/VBox/BodyRow/RightCol/ListScroll/ListBox


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vehicle_ids = VehicleCatalog.get_all_ids()
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_build_styles()
	RacingUITheme.apply_to_overlay(self, $CenterBox/Card/VBox/HeaderRow/TitleLabel)

	_glass_mesh.material_override = VehicleMaterialLibrary.get_glass_material()
	_trim_mesh.material_override = VehicleMaterialLibrary.get_trim_material()
	_hl_mesh.material_override = VehicleMaterialLibrary.get_headlight_material()
	_tl_mesh.material_override = VehicleMaterialLibrary.get_taillight_material()

	_btn_close.pressed.connect(func() -> void:
		ui_click.emit()
		close_garage()
	)
	_btn_prev.pressed.connect(func() -> void:
		ui_click.emit()
		_step_browse(-1)
	)
	_btn_next.pressed.connect(func() -> void:
		ui_click.emit()
		_step_browse(1)
	)
	_btn_action.pressed.connect(_on_action_pressed)

	for i in range(_tab_buttons.size()):
		var tab_idx: int = i
		_tab_buttons[i].pressed.connect(func() -> void:
			ui_click.emit()
			_set_tab(tab_idx)
		)


func _build_styles() -> void:
	_row_style = StyleBoxFlat.new()
	_row_style.bg_color = Color(0.08, 0.12, 0.21, 0.92)
	_row_style.border_color = Color(0.24, 0.56, 0.88, 0.45)
	_row_style.set_border_width_all(1)
	_row_style.set_corner_radius_all(10)
	_row_style.content_margin_left = 12.0
	_row_style.content_margin_right = 12.0
	_row_style.content_margin_top = 8.0
	_row_style.content_margin_bottom = 8.0

	_tab_active_style = StyleBoxFlat.new()
	_tab_active_style.bg_color = Color(0.08, 0.48, 0.96, 1.0)
	_tab_active_style.border_color = Color(0.55, 0.86, 1.0, 1.0)
	_tab_active_style.set_border_width_all(2)
	_tab_active_style.set_corner_radius_all(10)

	_tab_idle_style = StyleBoxFlat.new()
	_tab_idle_style.bg_color = Color(0.08, 0.13, 0.22, 0.92)
	_tab_idle_style.border_color = Color(0.24, 0.56, 0.86, 0.50)
	_tab_idle_style.set_border_width_all(1)
	_tab_idle_style.set_corner_radius_all(10)


func initialize(save_mgr: SaveManager) -> void:
	_save_manager = save_mgr
	_save_manager.coins_changed.connect(func(_c: int) -> void:
		if visible:
			_refresh_ui()
	)
	_save_manager.collection_milestone_claimed.connect(func(m: Dictionary) -> void:
		_milestone_toast.text = "★ COLLECTION MILESTONE (%d CARS): +%d COINS & %s! ★" % [
			int(m["count"]),
			int(m["coin_reward"]),
			str(m["bonus_label"]),
		]
		_milestone_toast.visible = true
	)


func open_garage() -> void:
	_milestone_toast.visible = false
	_slogan_label.text = BrandTextCatalog.pick_garage_slogan()
	if _save_manager != null:
		var idx: int = _vehicle_ids.find(_save_manager.selected_vehicle)
		_browse_index = idx if idx >= 0 else 0
	visible = true
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_set_tab(GarageTab.STATS)
	_play_car_entry_pop()


func close_garage() -> void:
	visible = false
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	closed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	if _car_pivot != null:
		_car_pivot.rotate_y(delta * 0.65)
	if _preview_cam != null:
		_preview_cam.position = _preview_cam.position.lerp(_cam_target_pos, 1.0 - exp(-6.0 * delta))
		_preview_cam.look_at(Vector3(0.0, 0.58, 0.0), Vector3.UP)
		_preview_cam.fov = lerpf(_preview_cam.fov, _cam_target_fov, 1.0 - exp(-6.0 * delta))


func _play_car_entry_pop() -> void:
	if _car_pivot == null:
		return
	_car_pivot.scale = Vector3(0.88, 0.88, 0.88)
	var tw: Tween = create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_car_pivot, "scale", Vector3.ONE, 0.28)


func _show_garage_toast(msg: String, col: Color = Color(0.28, 0.96, 0.62)) -> void:
	_milestone_toast.text = msg
	_milestone_toast.add_theme_color_override("font_color", col)
	_milestone_toast.visible = true


func _step_browse(dir: int) -> void:
	if _vehicle_ids.is_empty():
		return
	_browse_index = posmod(_browse_index + dir, _vehicle_ids.size())
	_play_car_entry_pop()
	_refresh_ui()


func _set_tab(tab_idx: int) -> void:
	_active_tab = tab_idx
	for i in range(_tab_buttons.size()):
		_tab_buttons[i].add_theme_stylebox_override("normal", _tab_active_style if i == tab_idx else _tab_idle_style)
	_stats_view.visible = (tab_idx == GarageTab.STATS)
	_list_scroll.visible = (tab_idx != GarageTab.STATS)
	match tab_idx:
		GarageTab.STATS:
			_slogan_label.text = BrandTextCatalog.pick_garage_slogan()
			_cam_target_pos = Vector3(3.05, 2.35, 5.15)
			_cam_target_fov = 44.0
		GarageTab.PAINT:
			_slogan_label.text = "CUSTOMIZE YOUR RIDE."
			_cam_target_pos = Vector3(2.85, 2.15, 4.45)
			_cam_target_fov = 40.0
		GarageTab.RIMS:
			_slogan_label.text = "CUSTOMIZE YOUR RIDE."
			_cam_target_pos = Vector3(3.25, 1.15, 3.65)
			_cam_target_fov = 36.0
		GarageTab.BODY:
			_slogan_label.text = "BUILT FOR SPEED. EVERY CAR HAS A STORY."
			_cam_target_pos = Vector3(-2.75, 2.05, 4.55)
			_cam_target_fov = 42.0
		GarageTab.UPGRADE:
			_slogan_label.text = "POWER UP YOUR RIDE."
			_cam_target_pos = Vector3(2.55, 2.55, 4.75)
			_cam_target_fov = 43.0
	_refresh_ui()


func _refresh_ui() -> void:
	if _save_manager == null or _vehicle_ids.is_empty():
		return

	var vid: String = _vehicle_ids[_browse_index]
	var spec: Dictionary = VehicleCatalog.get_spec(vid)
	var unlocked: bool = _save_manager.is_vehicle_unlocked(vid)
	var equipped: bool = (_save_manager.selected_vehicle == vid)
	var price: int = int(spec["price"])
	var rarity_info: Dictionary = VehicleCatalog.get_rarity_info(int(spec["rarity"]))
	var rarity_col: Color = rarity_info["color"]

	_collection_label.text = "COLLECTION: %d / %d" % [_save_manager.unlocked_vehicles.size(), _vehicle_ids.size()]
	_coins_label.text = "%d" % _save_manager.total_coins
	_car_index_label.text = "%d / %d" % [_browse_index + 1, _vehicle_ids.size()]
	_car_name_label.text = str(spec["name"]).to_upper()
	_car_tag_label.text = str(spec["tagline"])

	_rarity_label.text = str(rarity_info["label"])
	_rarity_label.add_theme_color_override("font_color", rarity_col)
	var rb := _rarity_badge.get_theme_stylebox("panel") as StyleBoxFlat
	if rb != null:
		rb.border_color = rarity_col

	if equipped:
		_status_label.text = "EQUIPPED"
		_status_label.add_theme_color_override("font_color", Color(0.24, 0.94, 0.62))
		_btn_action.text = "SELECTED"
		_btn_action.disabled = true
	elif unlocked:
		_status_label.text = "UNLOCKED"
		_status_label.add_theme_color_override("font_color", Color(0.35, 0.85, 1.0))
		_btn_action.text = "SELECT CAR"
		_btn_action.disabled = false
	else:
		_status_label.text = "LOCKED  —  %d COINS" % price
		_status_label.add_theme_color_override("font_color", Color(1.0, 0.80, 0.25))
		var can_afford: bool = _save_manager.total_coins >= price
		_btn_action.text = ("UNLOCK (%d)" % price) if can_afford else ("NEED %d" % price)
		_btn_action.disabled = not can_afford

	_update_preview_car(vid, spec)

	if _active_tab == GarageTab.STATS:
		_refresh_stats_tab(vid, spec)
	else:
		_rebuild_list_tab(vid, spec, unlocked)


func _refresh_stats_tab(vid: String, spec: Dictionary) -> void:
	var upgrades: Dictionary = _save_manager.get_vehicle_upgrades(vid)
	var upg: Dictionary = VehicleCatalog.get_upgraded_stats(vid, upgrades)

	_speed_lbl.text = "TOP SPEED  (%d km/h)" % int(roundf(float(upg["max_speed"]) * 3.6))
	_accel_lbl.text = "ACCELERATION  (Lv.%d)" % _save_manager.get_upgrade_level(vid, "engine")
	_handling_lbl.text = "HANDLING  (Lv.%d)" % _save_manager.get_upgrade_level(vid, "handling")
	_nitro_lbl.text = "NITRO SYSTEM  (Lv.%d)" % _save_manager.get_upgrade_level(vid, "nitro")
	_durability_lbl.text = "DURABILITY  (%d Hit Shield)" % int(upg["armor_hits"])

	_bar_speed.value = float(upg["stat_speed"]) * 100.0
	_bar_accel.value = float(upg["stat_accel"]) * 100.0
	_bar_handling.value = float(upg["stat_handling"]) * 100.0
	_bar_nitro.value = float(upg["stat_nitro"]) * 100.0
	_bar_durability.value = float(upg["stat_durability"]) * 100.0

	var lines: Array[String] = []
	for m in CustomizationCatalog.COLLECTION_MILESTONES:
		var done: bool = _save_manager.is_milestone_claimed(str(m["id"]))
		var tag: String = "CLAIMED ✓" if done else ("%d/%d" % [_save_manager.unlocked_vehicles.size(), int(m["count"])])
		lines.append("• %d Cars: +%d Coins & %s [%s]" % [int(m["count"]), int(m["coin_reward"]), str(m["bonus_label"]), tag])
	_milestones_label.text = "\n".join(lines)


func _rebuild_list_tab(vid: String, spec: Dictionary, unlocked: bool) -> void:
	for ch in _list_box.get_children():
		ch.queue_free()

	if not unlocked:
		var lock_lbl := Label.new()
		lock_lbl.text = "Unlock %s (%d coins) to customize paints, rims, body parts, and upgrades." % [str(spec["name"]), int(spec["price"])]
		lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		lock_lbl.add_theme_color_override("font_color", Color(1.0, 0.80, 0.28))
		lock_lbl.add_theme_font_size_override("font_size", 16)
		_list_box.add_child(lock_lbl)
		return

	match _active_tab:
		GarageTab.PAINT:
			_populate_paint_rows(vid, spec)
		GarageTab.RIMS:
			_populate_rim_rows(vid)
		GarageTab.BODY:
			_populate_body_rows(vid)
		GarageTab.UPGRADE:
			_populate_upgrade_rows(vid, spec)


func _populate_paint_rows(vid: String, spec: Dictionary) -> void:
	var cur_paint: String = _save_manager.get_vehicle_paint(vid)
	for pid in CustomizationCatalog.PAINT_ORDER:
		var p: Dictionary = CustomizationCatalog.PAINTS[pid]
		var price: int = int(p["price"])
		var owned: bool = _save_manager.is_paint_unlocked(pid)
		var equipped: bool = (cur_paint == pid)
		var swatch_col: Color = spec["paint_color"] if pid == "default" else (p["color"] as Color)

		var btn_txt: String
		var disabled: bool = false
		if equipped:
			btn_txt = "EQUIPPED"
			disabled = true
		elif owned:
			btn_txt = "APPLY"
		else:
			btn_txt = "BUY %d" % price
			disabled = (_save_manager.total_coins < price)

		_add_option_row(
			"%s (%s)" % [str(p["name"]), str(p["finish"])],
			"Free" if price == 0 else ("%d Coins" % price),
			swatch_col,
			btn_txt,
			disabled,
			func() -> void:
				ui_click.emit()
				if _save_manager.unlock_and_equip_paint(vid, pid):
					_refresh_ui()
		)


func _populate_rim_rows(vid: String) -> void:
	var cur_rim: String = _save_manager.get_vehicle_rim(vid)
	for rid in CustomizationCatalog.RIM_ORDER:
		var r: Dictionary = CustomizationCatalog.RIMS[rid]
		var price: int = int(r["price"])
		var owned: bool = _save_manager.is_rim_unlocked(rid)
		var equipped: bool = (cur_rim == rid)

		var btn_txt: String
		var disabled: bool = false
		if equipped:
			btn_txt = "EQUIPPED"
			disabled = true
		elif owned:
			btn_txt = "APPLY"
		else:
			btn_txt = "BUY %d" % price
			disabled = (_save_manager.total_coins < price)

		_add_option_row(
			str(r["name"]),
			"Factory" if price == 0 else ("%d Coins" % price),
			r["color"],
			btn_txt,
			disabled,
			func() -> void:
				ui_click.emit()
				if _save_manager.unlock_and_equip_rim(vid, rid):
					_refresh_ui()
		)


func _populate_body_rows(vid: String) -> void:
	var cur_parts: Dictionary = _save_manager.get_vehicle_body_parts(vid)
	for cat in CustomizationCatalog.BODY_CATEGORIES:
		var opts: Array = CustomizationCatalog.BODY_OPTIONS[cat]
		var cur_opt: String = str(cur_parts.get(cat, str(opts[0]["id"])))
		for o in opts:
			var oid: String = str(o["id"])
			var price: int = int(o["price"])
			var owned: bool = _save_manager.is_body_part_unlocked(cat, oid)
			var equipped: bool = (cur_opt == oid)

			var btn_txt: String
			var disabled: bool = false
			if equipped:
				btn_txt = "EQUIPPED"
				disabled = true
			elif owned:
				btn_txt = "EQUIP"
			else:
				btn_txt = "BUY %d" % price
				disabled = (_save_manager.total_coins < price)

			_add_option_row(
				"%s: %s" % [cat.capitalize(), str(o["name"])],
				"Included" if price == 0 else ("%d Coins" % price),
				Color(0.28, 0.72, 1.0),
				btn_txt,
				disabled,
				func() -> void:
					ui_click.emit()
					if _save_manager.unlock_and_equip_body_part(vid, cat, oid):
						_refresh_ui()
			)


func _populate_upgrade_rows(vid: String, _spec: Dictionary) -> void:
	var cur_upgrades: Dictionary = _save_manager.get_vehicle_upgrades(vid)
	var cur_stats: Dictionary = VehicleCatalog.get_upgraded_stats(vid, cur_upgrades)

	for u in CustomizationCatalog.UPGRADE_CATEGORIES:
		var cid: String = str(u["id"])
		var lv: int = _save_manager.get_upgrade_level(vid, cid)
		var is_max: bool = (lv >= CustomizationCatalog.MAX_UPGRADE_LEVEL)
		var cost: int = CustomizationCatalog.get_upgrade_cost(lv)

		var preview_upg: Dictionary = cur_upgrades.duplicate(true)
		preview_upg[cid] = mini(CustomizationCatalog.MAX_UPGRADE_LEVEL, lv + 1)
		var next_stats: Dictionary = VehicleCatalog.get_upgraded_stats(vid, preview_upg)

		var delta_txt: String = _format_upgrade_delta(cid, cur_stats, next_stats, is_max)
		var btn_txt: String = "MAXED" if is_max else ("UPGRADE (%d)" % cost)
		var disabled: bool = is_max or (_save_manager.total_coins < cost)

		_add_option_row(
			"%s  [Lv. %d / %d]" % [str(u["name"]), lv, CustomizationCatalog.MAX_UPGRADE_LEVEL],
			delta_txt,
			Color(0.22, 0.92, 0.62) if is_max else Color(1.0, 0.82, 0.24),
			btn_txt,
			disabled,
			func() -> void:
				ui_click.emit()
				if _save_manager.upgrade_vehicle_stat(vid, cid):
					var new_lv: int = _save_manager.get_upgrade_level(vid, cid)
					var upg_msg: String = "POWER UP YOUR RIDE!"
					match cid:
						"engine":
							upg_msg = "MAXIMUM POWER!" if new_lv >= CustomizationCatalog.MAX_UPGRADE_LEVEL else "ENGINE UPGRADED!  (Lv.%d)" % new_lv
						"transmission":
							upg_msg = "MAXIMUM POWER!" if new_lv >= CustomizationCatalog.MAX_UPGRADE_LEVEL else "TRANSMISSION UPGRADED!  (Lv.%d)" % new_lv
						"handling":
							upg_msg = "HANDLING IMPROVED!  (Lv.%d)" % new_lv
						"nitro":
							upg_msg = "NITRO ENHANCED!  (Lv.%d)" % new_lv
						"armor":
							upg_msg = "ARMOR UPGRADED!  (Lv.%d)" % new_lv
					_show_garage_toast(upg_msg, BrandTextCatalog.COLOR_CYAN_ACCENT)
					upgrade_purchased.emit(cid, new_lv)
					_refresh_ui()
		)


func _format_upgrade_delta(cid: String, cur_s: Dictionary, nxt_s: Dictionary, is_max: bool) -> String:
	match cid:
		"transmission":
			var c_kmh: int = int(roundf(float(cur_s["max_speed"]) * 3.6))
			var n_kmh: int = int(roundf(float(nxt_s["max_speed"]) * 3.6))
			return ("%d km/h (MAX)" % c_kmh) if is_max else ("%d -> %d km/h" % [c_kmh, n_kmh])
		"engine":
			return ("Accel %.1f (MAX)" % float(cur_s["accel_low"])) if is_max else ("Accel %.1f -> %.1f" % [float(cur_s["accel_low"]), float(nxt_s["accel_low"])])
		"handling":
			return ("Grip %.1f (MAX)" % float(cur_s["max_lateral"])) if is_max else ("Grip %.1f -> %.1f" % [float(cur_s["max_lateral"]), float(nxt_s["max_lateral"])])
		"nitro":
			var c_n: int = int(roundf(float(cur_s["stat_nitro"]) * 100.0))
			var n_n: int = int(roundf(float(nxt_s["stat_nitro"]) * 100.0))
			return ("Nitro %d%% (MAX)" % c_n) if is_max else ("Nitro %d%% -> %d%%" % [c_n, n_n])
		_:
			var c_a: int = int(cur_s["armor_hits"])
			var n_a: int = int(nxt_s["armor_hits"])
			return ("Shield %d Hit(s)" % c_a) if is_max else ("Shield %d -> %d Hit(s)" % [c_a, n_a])


func _add_option_row(
		title_txt: String,
		sub_txt: String,
		swatch_col: Color,
		btn_txt: String,
		btn_disabled: bool,
		on_click: Callable
) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _row_style)
	panel.custom_minimum_size = Vector2(0, 52)
	_list_box.add_child(panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	panel.add_child(hbox)

	var swatch := ColorRect.new()
	swatch.color = swatch_col
	swatch.custom_minimum_size = Vector2(16, 32)
	hbox.add_child(swatch)

	var vcol := VBoxContainer.new()
	vcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(vcol)

	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.add_theme_font_size_override("font_size", 15)
	vcol.add_child(t_lbl)

	var s_lbl := Label.new()
	s_lbl.text = sub_txt
	s_lbl.add_theme_color_override("font_color", Color(0.68, 0.82, 0.96))
	s_lbl.add_theme_font_size_override("font_size", 13)
	vcol.add_child(s_lbl)

	var btn := Button.new()
	btn.text = btn_txt
	btn.disabled = btn_disabled
	btn.custom_minimum_size = Vector2(132, 38)
	btn.add_theme_font_size_override("font_size", 14)
	btn.pressed.connect(on_click)
	hbox.add_child(btn)
	RacingUITheme.enhance_button(btn, false)


func _update_preview_car(vid: String, spec: Dictionary) -> void:
	var kind: int = int(spec["mesh_kind"])
	var use_vgt_glb: bool = (vid == "velocity_gt")
	var use_other_glb: bool = VehicleGlbHelper.has_glb(vid)
	var active_glb: bool = false
	var paint_id: String = _save_manager.get_vehicle_paint(vid)
	var rim_id: String = _save_manager.get_vehicle_rim(vid)
	var body_parts: Dictionary = _save_manager.get_vehicle_body_parts(vid)
	if use_vgt_glb:
		for k in _glb_cache:
			var cn: Node3D = _glb_cache[k] as Node3D
			if cn != null:
				cn.visible = false
		var glb_info: Dictionary = VelocityGTGlbHelper.attach_or_update(
			_car_pivot,
			_glb_root,
			paint_id,
			spec["paint_color"],
			rim_id,
			spec["rim_color"]
		)
		_glb_root = glb_info.get("root", null)
		active_glb = (_glb_root != null)
	elif use_other_glb:
		if _glb_root != null:
			_glb_root.visible = false
		var info: Dictionary = VehicleGlbHelper.attach_or_update(_car_pivot, _glb_cache, vid)
		active_glb = (info.get("root", null) != null)
	else:
		if _glb_root != null:
			_glb_root.visible = false
		for k in _glb_cache:
			var cn: Node3D = _glb_cache[k] as Node3D
			if cn != null:
				cn.visible = false

	_body_mesh.visible = not active_glb
	_glass_mesh.visible = not active_glb
	_trim_mesh.visible = not active_glb
	_hl_mesh.visible = not active_glb
	_tl_mesh.visible = not active_glb
	for wn in _wheel_nodes:
		wn.visible = not active_glb
	var meshes: Dictionary = ProceduralVehicleMeshes.get_vehicle_meshes(kind)

	_body_mesh.mesh = meshes["body"]
	_glass_mesh.mesh = meshes["glass"]
	_trim_mesh.mesh = meshes["trim"]
	_hl_mesh.mesh = meshes["headlights"]
	_tl_mesh.mesh = meshes["taillights"]

	_body_mesh.material_override = VehicleMaterialLibrary.get_paint_material(paint_id, spec["paint_color"])

	var tire_mat: Material = VehicleMaterialLibrary.get_tire_material()
	var rotor_mat: Material = VehicleMaterialLibrary.get_rotor_material()
	var caliper_mat: Material = VehicleMaterialLibrary.get_caliper_material()
	var rim_col: Color = spec["rim_color"] if rim_id == "default" else Color(CustomizationCatalog.RIMS.get(rim_id, {}).get("color", spec["rim_color"]))
	var rim_mat: Material = VehicleMaterialLibrary.get_rim_material(rim_col)
	var tire_mesh: ArrayMesh = meshes["tire"]
	var is_heavy: bool = (kind == ProceduralVehicleMeshes.VehicleKind.PLAYER_ROUGH_RIDER or kind == ProceduralVehicleMeshes.VehicleKind.PLAYER_TITAN_SUV)
	var is_monster: bool = (kind == ProceduralVehicleMeshes.VehicleKind.PLAYER_MONSTER_TORQUE)
	var rim_mesh: ArrayMesh = meshes["rim"] if rim_id == "default" else ProceduralVehicleMeshes.get_custom_rim_mesh(rim_id, is_heavy, is_monster)

	var wxf: float = float(spec["wheel_x_f"])
	var wxr: float = float(spec["wheel_x_r"])
	var wzf: float = float(spec["wheel_z_f"])
	var wzr: float = float(spec["wheel_z_r"])
	var wr: float = float(spec["wheel_r"])
	var positions: Array[Vector3] = [
		Vector3(-wxf, wr, wzf),
		Vector3(wxf, wr, wzf),
		Vector3(-wxr, wr, wzr),
		Vector3(wxr, wr, wzr),
	]
	var rim_surfs: int = rim_mesh.get_surface_count()
	for i in range(_wheel_nodes.size()):
		var wn: Node3D = _wheel_nodes[i]
		wn.position = positions[i]
		var tire_inst: MeshInstance3D = wn.get_node("TireMesh")
		var rim_inst: MeshInstance3D = wn.get_node("RimMesh")
		tire_inst.mesh = tire_mesh
		tire_inst.material_override = tire_mat
		rim_inst.mesh = rim_mesh
		rim_inst.material_override = null
		rim_inst.set_surface_override_material(0, rim_mat)
		if rim_surfs >= 2:
			rim_inst.set_surface_override_material(1, rotor_mat)
		if rim_surfs >= 3:
			rim_inst.set_surface_override_material(2, caliper_mat)

	var dims: Dictionary = spec.get("dims", {})
	var trim_mat: Material = VehicleMaterialLibrary.get_trim_material()
	var decal_mat: Material = VehicleMaterialLibrary.get_decal_material(paint_id, spec["paint_color"])
	for cat in _cosmetic_nodes:
		var mi: MeshInstance3D = _cosmetic_nodes[cat]
		var variant: String = str(body_parts.get(cat, "stock"))
		var cmesh: ArrayMesh = ProceduralVehicleMeshes.get_body_cosmetic_mesh(kind, cat, variant, dims)
		mi.mesh = cmesh
		mi.visible = (cmesh != null)
		if cmesh != null:
			mi.material_override = decal_mat if cat == "decal" else trim_mat


func _get_paint_mat_by_id(paint_id: String, fallback_col: Color) -> StandardMaterial3D:
	var key: String = "%s_%s" % [paint_id, fallback_col.to_html(false)]
	if not _paint_mats.has(key):
		_paint_mats[key] = CustomizationCatalog.build_paint_material(paint_id, fallback_col)
	return _paint_mats[key]


func _get_decal_mat(paint_id: String, fallback_col: Color) -> StandardMaterial3D:
	var base_col: Color = fallback_col if paint_id == "default" else Color(CustomizationCatalog.PAINTS.get(paint_id, {}).get("color", fallback_col))
	var bright: bool = base_col.get_luminance() > 0.55
	var dkey: String = "decal_" + ("dark" if bright else "light")
	if not _paint_mats.has(dkey):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.08, 0.10, 0.14) if bright else Color(0.95, 0.96, 0.98)
		m.roughness = 0.22
		m.metallic = 0.25
		_paint_mats[dkey] = m
	return _paint_mats[dkey]


func _get_rim_mat(col: Color) -> StandardMaterial3D:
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


func _on_action_pressed() -> void:
	if _save_manager == null or _vehicle_ids.is_empty():
		return
	ui_click.emit()
	var vid: String = _vehicle_ids[_browse_index]
	var spec: Dictionary = VehicleCatalog.get_spec(vid)
	var price: int = int(spec["price"])

	if _save_manager.is_vehicle_unlocked(vid):
		if _save_manager.select_vehicle(vid):
			_show_garage_toast("%s EQUIPPED!" % str(spec["name"]).to_upper(), BrandTextCatalog.COLOR_ELECTRIC_BLUE)
			_play_car_entry_pop()
			vehicle_equipped.emit(vid)
			_refresh_ui()
	else:
		if _save_manager.unlock_vehicle(vid, price):
			var r_tier: int = int(spec["rarity"])
			_show_garage_toast("%s — %s!" % [BrandTextCatalog.get_vehicle_acquire_title(r_tier), str(spec["name"]).to_upper()], BrandTextCatalog.COLOR_LEGENDARY_GOLD)
			_play_car_entry_pop()
			vehicle_unlocked.emit(str(spec["name"]), r_tier)
			vehicle_equipped.emit(vid)
			_refresh_ui()
