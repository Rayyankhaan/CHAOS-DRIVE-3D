class_name EnvironmentSelector
extends Control

## World selection screen with live 3D rotating diorama preview, environment
## descriptions, difficulty rating, per-world best distance, and coin unlocks.

signal closed
signal environment_selected(env_id: String)
signal world_unlocked(env_name: String, accent: Color)
signal ui_click

var _save_manager: SaveManager = null
var _env_ids: Array[String] = []
var _browse_index: int = 0
var _preview_segment: RoadSegment = null

@onready var _preview_viewport: SubViewport = $CenterBox/Card/VBox/BodyRow/PreviewFrame/SubViewportContainer/PreviewViewport
@onready var _preview_world_env: WorldEnvironment = $CenterBox/Card/VBox/BodyRow/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/PreviewWorldEnv
@onready var _preview_light: DirectionalLight3D = $CenterBox/Card/VBox/BodyRow/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/PreviewLight
@onready var _preview_pivot: Node3D = $CenterBox/Card/VBox/BodyRow/PreviewFrame/SubViewportContainer/PreviewViewport/Stage/DioramaPivot

@onready var _coins_label: Label = $CenterBox/Card/VBox/HeaderRow/CoinsBadge/CoinsLabel
@onready var _btn_close: Button = $CenterBox/Card/VBox/HeaderRow/BtnClose
@onready var _btn_prev: Button = $CenterBox/Card/VBox/NavRow/BtnPrev
@onready var _btn_next: Button = $CenterBox/Card/VBox/NavRow/BtnNext
@onready var _index_label: Label = $CenterBox/Card/VBox/NavRow/WorldIndexLabel

@onready var _world_name_label: Label = $CenterBox/Card/VBox/BodyRow/InfoCol/WorldNameLabel
@onready var _world_slogan_label: Label = $CenterBox/Card/VBox/BodyRow/InfoCol/WorldSloganLabel
@onready var _slogan_label: Label = $CenterBox/Card/VBox/SloganLabel
@onready var _difficulty_label: Label = $CenterBox/Card/VBox/BodyRow/InfoCol/DifficultyLabel
@onready var _desc_label: Label = $CenterBox/Card/VBox/BodyRow/InfoCol/DescLabel
@onready var _best_dist_label: Label = $CenterBox/Card/VBox/BodyRow/InfoCol/BestDistLabel
@onready var _status_label: Label = $CenterBox/Card/VBox/BodyRow/InfoCol/StatusLabel
@onready var _btn_action: Button = $CenterBox/Card/VBox/BodyRow/InfoCol/BtnAction


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_env_ids = EnvironmentCatalog.get_all_ids()
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	RacingUITheme.apply_to_overlay(self, $CenterBox/Card/VBox/HeaderRow/TitleLabel)

	var seg_scene: PackedScene = load("res://scenes/environment/road_segment.tscn") as PackedScene
	_preview_segment = seg_scene.instantiate() as RoadSegment
	_preview_pivot.add_child(_preview_segment)

	_btn_close.pressed.connect(func() -> void:
		ui_click.emit()
		close_selector()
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


func initialize(save_mgr: SaveManager) -> void:
	_save_manager = save_mgr
	_save_manager.coins_changed.connect(func(_c: int) -> void:
		if visible:
			_refresh_ui()
	)


func open_selector() -> void:
	_slogan_label.text = BrandTextCatalog.pick_world_selector_slogan()
	if _save_manager != null:
		var idx: int = _env_ids.find(_save_manager.selected_environment)
		_browse_index = idx if idx >= 0 else 0
	visible = true
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_refresh_ui()


func close_selector() -> void:
	visible = false
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	closed.emit()


func _process(_delta: float) -> void:
	if visible and _preview_pivot != null:
		_preview_pivot.rotation.y = sin(Time.get_ticks_msec() * 0.0005) * 0.25


func _step_browse(dir: int) -> void:
	if _env_ids.is_empty():
		return
	_browse_index = posmod(_browse_index + dir, _env_ids.size())
	_refresh_ui()


func _refresh_ui() -> void:
	if _save_manager == null or _env_ids.is_empty():
		return

	var eid: String = _env_ids[_browse_index]
	var spec: Dictionary = EnvironmentCatalog.get_spec(eid)
	var unlocked: bool = _save_manager.is_environment_unlocked(eid)
	var equipped: bool = (_save_manager.selected_environment == eid)
	var price: int = int(spec["price"])
	var best_d: float = _save_manager.get_environment_best_distance(eid)
	var best_s: int = _save_manager.get_environment_best_score(eid)
	var accent: Color = spec["accent_color"]

	_coins_label.text = "%d" % _save_manager.total_coins
	_index_label.text = "%d / %d" % [_browse_index + 1, _env_ids.size()]
	_world_name_label.text = str(spec["name"]).to_upper()
	_world_name_label.add_theme_color_override("font_color", accent)
	_world_slogan_label.text = "\"%s\"" % BrandTextCatalog.get_world_slogan(eid)
	_difficulty_label.text = "DIFFICULTY: %s" % str(spec["difficulty"])
	_desc_label.text = str(spec["description"])
	_best_dist_label.text = "BEST DISTANCE: %d m   |   BEST SCORE: %d" % [int(best_d), best_s]

	if equipped:
		_status_label.text = "SELECTED WORLD"
		_status_label.add_theme_color_override("font_color", Color(0.24, 0.94, 0.62))
		_btn_action.text = "SELECTED"
		_btn_action.disabled = true
	elif unlocked:
		_status_label.text = "UNLOCKED"
		_status_label.add_theme_color_override("font_color", Color(0.35, 0.85, 1.0))
		_btn_action.text = "SELECT WORLD"
		_btn_action.disabled = false
	else:
		_status_label.text = "LOCKED  —  %d COINS" % price
		_status_label.add_theme_color_override("font_color", Color(1.0, 0.80, 0.25))
		var can_afford: bool = _save_manager.total_coins >= price
		_btn_action.text = ("UNLOCK  (%d COINS)" % price) if can_afford else ("NEED %d COINS" % price)
		_btn_action.disabled = not can_afford

	_update_preview_world(eid, spec)


func _update_preview_world(eid: String, spec: Dictionary) -> void:
	if _preview_segment != null:
		_preview_segment.set_environment(eid)
		_preview_segment.randomize_scenery(true)

	if _preview_world_env != null and _preview_world_env.environment != null:
		var env: Environment = _preview_world_env.environment
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var psm := env.sky.sky_material as ProceduralSkyMaterial
			psm.sky_top_color = spec["sky_top"]
			psm.sky_horizon_color = spec["sky_horizon"]
			psm.ground_horizon_color = spec["ground_horizon"]
		env.fog_light_color = spec["fog_color"]

	if _preview_light != null:
		_preview_light.light_color = spec["light_color"]
		_preview_light.light_energy = float(spec["light_energy"])


func _on_action_pressed() -> void:
	if _save_manager == null or _env_ids.is_empty():
		return
	ui_click.emit()
	var eid: String = _env_ids[_browse_index]
	var spec: Dictionary = EnvironmentCatalog.get_spec(eid)
	var price: int = int(spec["price"])

	if _save_manager.is_environment_unlocked(eid):
		if _save_manager.select_environment(eid):
			environment_selected.emit(eid)
			_refresh_ui()
	else:
		if _save_manager.unlock_environment(eid, price):
			var accent: Color = spec.get("accent_color", BrandTextCatalog.COLOR_ELECTRIC_BLUE)
			_slogan_label.text = "NEW TERRITORY UNLOCKED!  CONQUER THE ROAD."
			world_unlocked.emit(str(spec["name"]).to_upper(), accent)
			environment_selected.emit(eid)
			_refresh_ui()
