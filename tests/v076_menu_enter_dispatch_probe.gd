extends SceneTree

const MAIN := preload("res://scenes/main.tscn")

class KeyTap extends Node:
	var sink: Callable
	func _input(event: InputEvent) -> void:
		if event is InputEventKey and (event as InputEventKey).keycode == KEY_ENTER:
			sink.call("input", event)

var _main: Node
var _screen: Control
var _flow: Node
var _menu: Node
var _coach: Node
var _header: Button
var _coach_next: Button
var _trace: Array[Dictionary] = []
var _failures: Array[String] = []
var _recording := false

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_main = MAIN.instantiate()
	root.add_child(_main)
	await _frames(10)
	_screen = _main.get_node("V075GameScreen") as Control
	_flow = _main.get_node("V075RuntimeComposition")
	_menu = _main.get_node("CommercialMenuLifecycleApplicationFlowController")
	_coach = _screen.get_node("V073PlaytestCoachMarks")
	_header = _screen.get_node("RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow/CommercialMenuButton") as Button
	_coach_next = _coach.find_child("CoachNext", true, false) as Button
	var tap := KeyTap.new()
	tap.sink = _key_event
	root.add_child(tap)
	tap.set_process_input(true)
	_header.gui_input.connect(_key_event.bind("menu.gui"))
	_coach_next.gui_input.connect(_key_event.bind("coach.gui"))
	for item in [[_header, "menu"], [_coach_next, "coach"]]:
		var button := item[0] as Button
		var label := str(item[1])
		button.button_down.connect(_record.bind(label + ".down"))
		button.button_up.connect(_record.bind(label + ".up"))
		button.pressed.connect(_record.bind(label + ".pressed"))
	root.gui_focus_changed.connect(func(control: Control) -> void:
		_record("focus_changed", {"target": str(control.get_path()) if control != null else ""})
	)
	_coach.connect("coach_mark_shown", func(mark: String) -> void:
		_record("coach.step", {"mark": mark})
	)
	var lobby := _screen.find_child("MainMenuPlanetLobbyPanel", true, false)
	var new_run := lobby.call("get_action_button", "new_run") as Button
	var inactive := lobby.call("get_action_button", "continue") as Button
	var status := lobby.get_node("%MainMenuLobbyStatus") as Label
	_expect(is_instance_valid(inactive) and inactive.disabled and not inactive.is_visible_in_tree(), "Cold cover omits the unavailable live table action")
	_expect(lobby.tr(status.text) == lobby.tr("席位 3-8｜真人对 AI"), "Standard cover identifies the solo table format")
	_expect((lobby as Control).tooltip_text.is_empty() and not new_run.tooltip_text.is_empty(), "Cover artwork stays quiet while New Game retains action help")
	_expect(new_run.has_focus(), "cold lobby gives keyboard focus to its visible New Game button")
	if not new_run.has_focus():
		_finish()
		return
	var credits := lobby.call("get_action_button", "credits") as Button
	for _step in range(12):
		if credits.has_focus():
			break
		await _tap_key(KEY_TAB)
	_expect(credits.has_focus(), "Credits is reachable from New Game with Tab")
	if not credits.has_focus():
		_finish()
		return
	await _enter()
	await _frames(3)
	_expect(_main.find_child("CreditsTabs", true, false).is_visible_in_tree(), "Enter opens the visible credits page")
	await _tap_key(KEY_ESCAPE)
	await _frames(3)
	lobby = _screen.find_child("MainMenuPlanetLobbyPanel", true, false)
	credits = lobby.call("get_action_button", "credits") as Button
	_expect(credits.has_focus(), "Escape returns keyboard focus to the Credits button that opened the page")
	_menu.call("open_root_menu")
	await _frames(3)
	await _enter()
	await _frames(3)
	(_screen.find_child("SeedInput", true, false) as LineEdit).text = "900626427"
	_select("PlayerCountOption", "3")
	_select("GeographyComplexityOption", "SIMPLE")
	_select("LandOceanProfileOption", "BALANCED")
	(_screen.find_child("RegionCountSpinBox", true, false) as SpinBox).value = 8
	var start := _screen.find_child("StartConfiguredButton", true, false) as Button
	start.grab_focus()
	await _enter()
	var loading := _main.get_node("V075NewGameLoadingOverlay")
	var ready := false
	for _frame in range(240):
		if bool((_flow.call("local_snapshot") as Dictionary).get("match_started", false)) and not bool(loading.call("is_loading")):
			ready = true
			break
		await process_frame
	if not ready:
		_failures.append("real configured setup did not reach its first playable frame")
		_finish()
		return
	await _frames(12)
	_recording = true
	_record("before_close_to_table")
	_expect(bool(_menu.call("close_to_table")), "the retained close-to-table boundary succeeds")
	await _frames(3)
	_record("ready")
	var coach_before := _coach.call("debug_snapshot") as Dictionary
	_expect(bool(coach_before.get("active", false)), "coach is genuinely active for this probe")
	var pause_before := int((_menu.call("debug_snapshot") as Dictionary).get("pause_open_count", 0))
	_header.grab_focus()
	_record("menu.grab_focus")
	await process_frame
	_record("before_menu_enter")
	_expect(_header.has_focus(), "the table Menu owns focus immediately before Enter")
	await _enter()
	await _frames(3)
	_record("after_menu_enter")
	var menu_after := _menu.call("debug_snapshot") as Dictionary
	var coach_after := _coach.call("debug_snapshot") as Dictionary
	_expect(bool(menu_after.get("menu_visible", false)) and int(menu_after.get("pause_open_count", 0)) == pause_before + 1, "one real Enter opens the table pause menu exactly once")
	_expect(int(coach_after.get("current_index", -1)) == int(coach_before.get("current_index", -1)), "Menu Enter does not advance the coach")
	if bool(menu_after.get("menu_visible", false)):
		_menu.call("close_to_table")
		await _frames(3)
	_coach_next.grab_focus()
	var own_before := int((_coach.call("debug_snapshot") as Dictionary).get("current_index", -1))
	_record("before_coach_enter")
	await _enter()
	await _frames(3)
	_record("after_coach_enter")
	var own_after := int((_coach.call("debug_snapshot") as Dictionary).get("current_index", -1))
	_expect(own_after == own_before + 1, "one real Enter on CoachNext advances exactly one teaching step")
	var focused := root.gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
	await process_frame
	_expect(root.gui_get_focus_owner() == null, "the teaching fallback probe genuinely has no focused control")
	var fallback_before := int((_coach.call("debug_snapshot") as Dictionary).get("current_index", -1))
	_record("before_unfocused_coach_enter")
	await _enter()
	await _frames(3)
	_record("after_unfocused_coach_enter")
	var fallback_after := int((_coach.call("debug_snapshot") as Dictionary).get("current_index", -1))
	_expect(fallback_after == fallback_before + 1, "unfocused Enter retains the single-step teaching shortcut")
	_finish()

func _select(node_name: String, metadata: String) -> void:
	var option := _screen.find_child(node_name, true, false) as OptionButton
	for index in range(option.item_count):
		if str(option.get_item_metadata(index)) == metadata:
			option.select(index)
			return
	_failures.append("public setup metadata is missing: " + node_name)

func _key_event(first: Variant, second: Variant) -> void:
	var label := str(first) if first is String else str(second)
	var event := second as InputEvent if first is String else first as InputEvent
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_ENTER:
		var key := event as InputEventKey
		_record(label, {"pressed": key.pressed, "echo": key.echo, "ui_accept": key.is_action("ui_accept"), "window_id": key.window_id})

func _record(label: String, extra: Dictionary = {}) -> void:
	if not _recording:
		return
	var focused := root.gui_get_focus_owner()
	var coach := _coach.call("debug_snapshot") as Dictionary
	var menu := _menu.call("debug_snapshot") as Dictionary
	var row := {"event": label, "frame": Engine.get_process_frames(), "focus": str(focused.get_path()) if focused != null else "", "coach_index": coach.get("current_index", -1), "coach_active": coach.get("active", false), "coach_suspended": coach.get("suspended", false), "menu_visible": menu.get("menu_visible", false), "pause_opens": menu.get("pause_open_count", 0), "header_disabled": _header.disabled, "header_focus_mode": _header.focus_mode, "header_action_mode": _header.action_mode, "header_visible": _header.is_visible_in_tree(), "window_focused": root.has_focus()}
	row.merge(extra)
	_trace.append(row)

func _enter() -> void:
	await _tap_key(KEY_ENTER)

func _tap_key(code: Key) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	await process_frame
	var up := InputEventKey.new()
	up.keycode = code
	up.physical_keycode = code
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame

func _frames(count: int) -> void:
	for _index in range(count):
		await process_frame

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)

func _finish() -> void:
	var report := {"schema": "V076MenuEnterDispatchProbeV1", "status": "PASS" if _failures.is_empty() else "FAIL", "failures": _failures, "trace": _trace, "natural_gameplay": false, "human_green": false}
	print("V076_MENU_ENTER_DISPATCH_PROBE|" + JSON.stringify(report))
	quit(0 if _failures.is_empty() else 1)
