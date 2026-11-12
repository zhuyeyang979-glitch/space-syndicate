extends "res://tests/v076_natural_terminal_flow_contract_v4_20261014.gd"

const TERMINAL_STORAGE := "e:/spacesyndicatedata"
const TerminalObserver := preload("res://tests/v076_terminal_presentation_observer.gd")
const TERMINAL_DRAIN_SAMPLE_LIMIT := 160

var _terminal_drain_rows: Array[Dictionary] = []
var _terminal_menu_witness: Dictionary = {}
var _next_drain_sample_msec := 0


func _loop_capture_root_is_allowed() -> bool:
	var storage := OS.get_environment("SPACE_SYNDICATE_STORAGE_ROOT").replace("\\", "/").simplify_path().trim_suffix("/").to_lower()
	var destination := _capture_root.replace("\\", "/").simplify_path().trim_suffix("/").to_lower()
	return storage == TERMINAL_STORAGE and destination.begins_with(TERMINAL_STORAGE + "/evidence/")


func _loop_observe(stage: String) -> void:
	super._loop_observe(stage)
	if stage == "final_settlement":
		_take_terminal_drain_sample()
		process_frame.connect(_sample_terminal_drain)
	elif stage == "final_settlement_modal_visible":
		process_frame.disconnect(_sample_terminal_drain)
		_take_terminal_drain_sample()


func _sample_terminal_drain() -> void:
	if Time.get_ticks_msec() >= _next_drain_sample_msec and _terminal_drain_rows.size() < TERMINAL_DRAIN_SAMPLE_LIMIT - 1:
		_take_terminal_drain_sample()


func _take_terminal_drain_sample() -> void:
	var now := Time.get_ticks_msec()
	_next_drain_sample_msec = now + 5000
	var theater := _screen.get("_pending_final_settlement_last_theater_debug") as Dictionary
	var row := TerminalObserver.count_sample(_screen)
	row["wall_msec"] = now - _started_msec
	for key: String in ["arrangement_drained", "card_table_drained", "component_drained", "director_drained"]:
		row[key] = theater.get(key)
	_terminal_drain_rows.append(row)


func _loop_click(
	control: Control,
	purpose: String,
	require_pressed: bool = true,
	card_id: String = "",
	target: Dictionary = {},
	purchase_source: Dictionary = {},
	purchase_receipt_start: int = -1
) -> bool:
	var before := _loop_receipts.size()
	var accepted := await super._loop_click(
		control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start
	)
	if purpose == "normal_terminal_menu" and accepted:
		var menu := _application.get_node("CommercialMenuLifecycleApplicationFlowController")
		var lobby := _application.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
		var new_run: Button
		if is_instance_valid(lobby):
			new_run = lobby.call("get_action_button", "new_run") as Button
		_terminal_menu_witness = {
			"runtime_phase": _flow.call("runtime_phase"), "controller": menu.call("debug_snapshot"),
			"controller_loaded_sha256": (menu.get_script() as Script).source_code.sha256_text(),
			"new_run_visible": is_instance_valid(new_run) and new_run.is_visible_in_tree(),
			"new_run_disabled": not is_instance_valid(new_run) or new_run.disabled,
			"receipt_index_before_menu": before, "receipt_index_after_menu": _loop_receipts.size(),
		}
	return accepted


func _finish() -> void:
	if process_frame.is_connected(_sample_terminal_drain):
		process_frame.disconnect(_sample_terminal_drain)
	if not _loop_capture_root_is_allowed() or DisplayServer.get_name() == "headless":
		_capture_root = ""
	elif not _terminal_drain_rows.is_empty():
		_write_json_evidence(_capture_root.path_join("terminal-menu-witness.json"), {
			"menu": _terminal_menu_witness, "theater_samples": _terminal_drain_rows,
		})
	await super._finish()
