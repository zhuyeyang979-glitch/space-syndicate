extends Control
class_name V076LocalPlaytestHubSurface

# Presentation only. The composition/router owns process, scene and profile
# choices. This surface does not read or write game state, saves or progress.
signal route_requested(route: String)
signal close_requested()

const ROUTES := ["standard", "combat_feedback", "economic_save", "warehouse_practice"]
const GUI_SUCCESSOR_ROUTE := "economic_save_gui_successor"
const ACCENT := Color("#38bdf8")
const DEFAULT_STATUS := "首次试玩可选标准或战斗反馈候选，从第一章开始；第四章须先完成前三章。"

@onready var _standard_button: Button = %StandardRouteButton
@onready var _combat_button: Button = %CombatFeedbackRouteButton
@onready var _save_button: Button = %EconomicSaveRouteButton
@onready var _gui_save_button: Button = %EconomicSaveGuiSuccessorRouteButton
@onready var _gui_save_card: Control = %EconomicSaveGuiSuccessorRouteCard
@onready var _warehouse_button: Button = %WarehouseRouteButton
@onready var _close_button: Button = %HubCloseButton
@onready var _scroll: ScrollContainer = %HubRouteScroll
@onready var _status: Label = %HubStatus

var _pending_route := ""


func _available_routes() -> Array:
	var routes: Array = ROUTES.duplicate()
	if OS.get_environment("V076_HUB_QA_ROUTE") == GUI_SUCCESSOR_ROUTE:
		routes.insert(3, GUI_SUCCESSOR_ROUTE)
	return routes


func _ready() -> void:
	_gui_save_card.visible = OS.get_environment("V076_HUB_QA_ROUTE") == GUI_SUCCESSOR_ROUTE
	for route in _available_routes():
		var button := get_route_button(route)
		button.pressed.connect(_request_route.bind(route))
		_style_button(button)
	_close_button.pressed.connect(_close)
	_style_button(_close_button)
	_wire_focus_chain()
	if is_visible_in_tree():
		call_deferred("_focus_first_action")


func get_route_button(route: String) -> Button:
	match route:
		"standard":
			return _standard_button
		"combat_feedback":
			return _combat_button
		"economic_save":
			return _save_button
		"economic_save_gui_successor":
			return _gui_save_button
		"warehouse_practice":
			return _warehouse_button
	return null


func show_hub(player_message: String = "") -> void:
	_pending_route = ""
	show()
	if not is_node_ready():
		return
	_status.text = _player_message(player_message)
	_refresh_buttons()
	_scroll.scroll_vertical = 0
	call_deferred("_focus_first_action")


func finish_route_request(player_message: String = "") -> void:
	_pending_route = ""
	if not is_node_ready():
		return
	_status.text = _player_message(player_message)
	_refresh_buttons()


func set_route_busy_message(player_message: String) -> void:
	# The host may report a started child process without re-enabling routes.
	# Only finish_route_request clears the pending route after that game exits.
	if is_node_ready() and not _pending_route.is_empty():
		_status.text = _player_message(player_message)


func public_view_snapshot() -> Dictionary:
	return {
		"schema": "v076.local_playtest_hub_presentation.v1",
		"visible": is_visible_in_tree(),
		"route_ids": _available_routes(),
		"pending_route": _pending_route,
		"status_text": _status.text if is_node_ready() else "",
		"reads_game_state": false,
		"writes_progress": false,
		"warehouse_midrun_save_supported": false,
		"combat_midrun_save_supported": false,
		"combat_progress_shared_with_standard": true,
	}


func _player_message(message: String) -> String:
	return message.strip_edges().left(500) if not message.strip_edges().is_empty() else DEFAULT_STATUS


func _request_route(route: String) -> void:
	if not is_visible_in_tree() or not _pending_route.is_empty() or not _available_routes().has(route):
		return
	var button := get_route_button(route)
	if button == null or button.disabled:
		return
	_pending_route = route
	_status.text = "正在打开：" + button.text
	_refresh_buttons()
	route_requested.emit(route)


func _refresh_buttons() -> void:
	for route in _available_routes():
		get_route_button(route).disabled = not _pending_route.is_empty()
	_close_button.disabled = not _pending_route.is_empty()
	_wire_focus_chain()


func _wire_focus_chain() -> void:
	var controls: Array[Control] = [_standard_button, _combat_button, _save_button, _warehouse_button, _close_button]
	if OS.get_environment("V076_HUB_QA_ROUTE") == GUI_SUCCESSOR_ROUTE:
		controls.insert(3, _gui_save_button)
	for index in range(controls.size()):
		controls[index].focus_next = controls[(index + 1) % controls.size()].get_path()
		controls[index].focus_previous = controls[(index + controls.size() - 1) % controls.size()].get_path()


func _focus_first_action() -> void:
	if is_visible_in_tree() and _pending_route.is_empty():
		_standard_button.grab_focus()


func _close() -> void:
	if _pending_route.is_empty():
		close_requested.emit()


func _style_button(button: Button) -> void:
	# Same palette and state treatment as V076ChapterSelectionPanel.
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color("#f8fafc"))
	button.add_theme_color_override("font_disabled_color", Color("#94a3b8"))
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#08101f").lerp(ACCENT, 0.16 if state != "disabled" else 0.04)
		style.border_color = ACCENT.lightened(0.18) if state == "hover" else ACCENT if state != "disabled" else Color("#475569")
		style.set_border_width_all(1)
		style.set_corner_radius_all(6)
		button.add_theme_stylebox_override(state, style)