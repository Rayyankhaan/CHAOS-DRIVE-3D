class_name MissionsOverlay
extends Control

## Displays the 3 active rotating session missions, live progress bars,
## coin rewards, claimed status, and rotating mission refresh button.

signal closed
signal ui_click

var _mission_manager: MissionManager = null
var _save_manager: SaveManager = null

@onready var _coins_label: Label = $CenterBox/Card/VBox/HeaderRow/CoinsBadge/CoinsLabel
@onready var _btn_close: Button = $CenterBox/Card/VBox/HeaderRow/BtnClose
@onready var _btn_rotate: Button = $CenterBox/Card/VBox/FooterRow/BtnRotate
@onready var _slots_box: VBoxContainer = $CenterBox/Card/VBox/MissionsList


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RacingUITheme.apply_to_overlay(self, $CenterBox/Card/VBox/HeaderRow/TitleLabel)
	_btn_close.pressed.connect(func() -> void:
		ui_click.emit()
		visible = false
		closed.emit()
	)
	_btn_rotate.pressed.connect(func() -> void:
		ui_click.emit()
		if _mission_manager != null:
			_mission_manager.rotate_completed_missions()
			_refresh()
	)


func initialize(mission_mgr: MissionManager, save_mgr: SaveManager) -> void:
	_mission_manager = mission_mgr
	_save_manager = save_mgr
	_mission_manager.missions_updated.connect(func() -> void:
		if visible:
			_refresh()
	)


func open_missions() -> void:
	visible = true
	_refresh()


func _refresh() -> void:
	if _mission_manager == null:
		return
	if _save_manager != null:
		_coins_label.text = "%d" % _save_manager.total_coins

	var items: Array[Dictionary] = _mission_manager.get_missions_display()
	var slot_nodes: Array[Node] = _slots_box.get_children()
	for i in range(slot_nodes.size()):
		var panel: PanelContainer = slot_nodes[i] as PanelContainer
		if i >= items.size():
			panel.visible = false
			continue
		panel.visible = true
		var data: Dictionary = items[i]
		var title_lbl: Label = panel.get_node("VBox/TopRow/TitleLabel")
		var reward_lbl: Label = panel.get_node("VBox/TopRow/RewardLabel")
		var bar: ProgressBar = panel.get_node("VBox/ProgressBar")
		var prog_lbl: Label = panel.get_node("VBox/BottomRow/ProgLabel")
		var status_lbl: Label = panel.get_node("VBox/BottomRow/StatusLabel")

		var prog: float = float(data["progress"])
		var target: float = maxf(1.0, float(data["target"]))
		var completed: bool = bool(data["completed"])

		title_lbl.text = str(data["title"])
		reward_lbl.text = "+%d COINS" % int(data["reward"])
		bar.value = clampf((prog / target) * 100.0, 0.0, 100.0)
		prog_lbl.text = "%d / %d" % [int(prog), int(target)]

		if completed:
			status_lbl.text = "COMPLETED & CLAIMED ✓"
			status_lbl.add_theme_color_override("font_color", Color(0.24, 0.94, 0.62))
		else:
			status_lbl.text = "IN PROGRESS"
			status_lbl.add_theme_color_override("font_color", Color(0.45, 0.84, 1.0))

	var any_done: bool = _mission_manager.has_completed_slots()
	_btn_rotate.disabled = not any_done
	_btn_rotate.text = "ROTATE COMPLETED MISSIONS" if any_done else "COMPLETE A MISSION TO ROTATE"
