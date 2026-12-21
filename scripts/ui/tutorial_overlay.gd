class_name TutorialOverlay
extends Control

## Interactive 7-step first-time driving & progression tutorial
## with animated visual hint badge, skip, and replay support.

signal finished(launch_game: bool)
signal ui_click

const STEPS: Array[Dictionary] = [
	{
		"badge": "◀   ▶",
		"title": "1. STEERING",
		"body": "Tap the LEFT and RIGHT touch pads on mobile—or press A / D or Arrow keys on Windows—to weave smoothly across all three highway lanes.",
		"color": Color(0.24, 0.86, 1.0),
	},
	{
		"badge": "GAS  |  BRAKE",
		"title": "2. ACCELERATE & BRAKE",
		"body": "Hold GAS (W / Up) to push top speed and earn higher survival points. Hold BRAKE (S / Down) to slow down safely before tight traffic.",
		"color": Color(0.18, 0.92, 0.56),
	},
	{
		"badge": "⚠  DODGE",
		"title": "3. AVOID TRAFFIC & HAZARDS",
		"body": "Watch for warning banners ahead! Dodge traffic, roadblocks, construction zones, and moving barriers. Graze close past cars for Near-Miss combos!",
		"color": Color(0.98, 0.42, 0.24),
	},
	{
		"badge": "⚡ COINS",
		"title": "4. COLLECT COINS & RAMPS",
		"body": "Grab golden lightning coins along the highway and hit Stunt Ramps for airborne jumps, mid-air coin arcs, and big Stunt Airtime bonuses!",
		"color": Color(1.0, 0.84, 0.24),
	},
	{
		"badge": "🔥 NITRO",
		"title": "5. ACTIVATE NITRO BOOST",
		"body": "Driving and near-misses charge your Nitro meter. Once at 25% or higher, tap NITRO (or press Shift) to unleash blistering boost speed!",
		"color": Color(0.28, 0.90, 1.0),
	},
	{
		"badge": "★ MISSIONS",
		"title": "6. MISSIONS & DAILY CHALLENGE",
		"body": "Complete 3 rotating session missions and today's Daily Challenge to earn bonus coins automatically. Rotate completed missions for fresh rewards!",
		"color": Color(0.76, 0.36, 1.0),
	},
	{
		"badge": "🏆 GARAGE & WORLDS",
		"title": "7. UNLOCK CARS & WORLDS",
		"body": "Visit the Garage to unlock 12 distinct cars, customize paints/rims/body kits, and upgrade performance—or unlock 5 thrilling highway worlds!",
		"color": Color(1.0, 0.84, 0.24),
	},
]

var _save_manager: SaveManager = null
var _step_idx: int = 0
var _launch_after: bool = false
var _anim_time: float = 0.0

@onready var _step_counter: Label = $CenterBox/Card/VBox/HeaderRow/StepCounter
@onready var _btn_skip: Button = $CenterBox/Card/VBox/HeaderRow/BtnSkip
@onready var _visual_badge_panel: PanelContainer = $CenterBox/Card/VBox/VisualBadge
@onready var _visual_badge_label: Label = $CenterBox/Card/VBox/VisualBadge/BadgeLabel
@onready var _title_label: Label = $CenterBox/Card/VBox/TitleLabel
@onready var _body_label: Label = $CenterBox/Card/VBox/BodyLabel
@onready var _btn_prev: Button = $CenterBox/Card/VBox/NavRow/BtnPrev
@onready var _btn_next: Button = $CenterBox/Card/VBox/NavRow/BtnNext


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RacingUITheme.apply_to_overlay(self, _title_label)
	_btn_skip.pressed.connect(func() -> void:
		ui_click.emit()
		_complete_tutorial()
	)
	_btn_prev.pressed.connect(func() -> void:
		ui_click.emit()
		if _step_idx > 0:
			_step_idx -= 1
			_refresh_step()
	)
	_btn_next.pressed.connect(func() -> void:
		ui_click.emit()
		if _step_idx < STEPS.size() - 1:
			_step_idx += 1
			_refresh_step()
		else:
			_complete_tutorial()
	)


func initialize(save_mgr: SaveManager) -> void:
	_save_manager = save_mgr


func open_tutorial(launch_game_on_finish: bool) -> void:
	_launch_after = launch_game_on_finish
	_step_idx = 0
	visible = true
	_refresh_step()


func _process(delta: float) -> void:
	if visible:
		_anim_time += delta * 4.0
		var s: float = 1.0 + sin(_anim_time) * 0.05
		_visual_badge_panel.scale = Vector2(s, s)
		_visual_badge_panel.pivot_offset = _visual_badge_panel.size * 0.5


func _refresh_step() -> void:
	var st: Dictionary = STEPS[_step_idx]
	var col: Color = st["color"]
	_step_counter.text = "STEP %d OF %d" % [_step_idx + 1, STEPS.size()]
	_visual_badge_label.text = str(st["badge"])
	_visual_badge_label.add_theme_color_override("font_color", col)
	_title_label.text = str(st["title"])
	_title_label.add_theme_color_override("font_color", col)
	_body_label.text = str(st["body"])

	var sb := _visual_badge_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = col

	_btn_prev.disabled = (_step_idx == 0)
	_btn_next.text = "START DRIVING!" if (_step_idx == STEPS.size() - 1 and _launch_after) else ("DONE" if _step_idx == STEPS.size() - 1 else "NEXT  ▶")


func _complete_tutorial() -> void:
	finish_tutorial(_launch_after)


func finish_tutorial(launch_game: bool = false) -> void:
	visible = false
	if _save_manager != null and not _save_manager.tutorial_completed:
		_save_manager.tutorial_completed = true
		_save_manager.notify_settings_updated(true)
	finished.emit(launch_game)
