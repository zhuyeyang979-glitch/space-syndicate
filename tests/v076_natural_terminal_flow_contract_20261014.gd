extends "res://tests/v076_natural_loop_playability_capture.gd"

# Additive terminal semantics observer only. Original GUI route, strategy,
# seed, cards, costs, targets, authority and all loop assertions stay intact.
# This driver is separate from the unchanged performance A/B driver.
var _terminal_contract_rows: Array[Dictionary] = []
var _terminal_source_hashes: Dictionary = {}
var _terminal_authority_seen := false
var _terminal_modal_seen := false
var _terminal_ack_before_seen := false
var _terminal_ack_after_seen := false
var _terminal_next_main_seen := false
var _terminal_old_main_id := 0
var _terminal_contract_failures: Array[String] = []


func _loop_bind_main() -> bool:
	var bound: bool = super._loop_bind_main()
	if bound and _terminal_source_hashes.is_empty():
		_terminal_source_hashes = {
			"sample_stage": "first_real_Main_binding",
			"wall_msec": Time.get_ticks_msec() - _started_msec,
			"flow": _terminal_script_source_fact(_flow),
			"owner": _terminal_script_source_fact(_runtime),
			"screen": _terminal_script_source_fact(_screen),
			"experiment_flags": {
				"V076_GUI_MAINTENANCE_FINISH_PROJECTION_QUEUE": OS.get_environment("V076_GUI_MAINTENANCE_FINISH_PROJECTION_QUEUE"),
				"V076_GUI_ACQUIRE_PROJECTION_QUEUE": OS.get_environment("V076_GUI_ACQUIRE_PROJECTION_QUEUE"),
				"V076_AI_DBG_CARD_REUSE": OS.get_environment("V076_AI_DBG_CARD_REUSE"),
				"SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE": OS.get_environment("SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE")
			},
			"expected_source_hash_required": false,
			"restricted_main_script_read": false
		}
		_write_json_evidence("%s/terminal-loaded-source.json" % _capture_root, _terminal_source_hashes)
	return bound


func _terminal_script_source_fact(node: Node) -> Dictionary:
	if not is_instance_valid(node):
		return {"valid": false, "reason": "node_missing"}
	var source_script: Variant = node.get_script()
	if not source_script is GDScript:
		return {"valid": false, "reason": "native_gdscript_missing"}
	var source_path: String = (source_script as GDScript).resource_path
	if source_path not in [
		"res://scripts/v075_runtime/v075_application_flow.gd",
		"res://scripts/v075_runtime/v075_runtime_owner.gd",
		"res://scripts/ui/v075/v075_sample_game_screen.gd"
	]:
		return {"valid": false, "reason": "unexpected_source_path", "path": source_path}
	var source_code: String = (source_script as GDScript).source_code
	return {
		"valid": true, "path": source_path, "node_instance_id": node.get_instance_id(),
		"loaded_source_sha256": source_code.sha256_text().to_upper(),
		"loaded_source_utf8_byte_count": source_code.to_utf8_buffer().size(),
		"disk_source_sha256": FileAccess.get_sha256(source_path).to_upper(),
		"hashes_recorded_without_base_hash_assertion": true,
		"writes_authority": false
	}


func _terminal_contract_fail(message: String) -> void:
	_terminal_contract_failures.append(message)
	_fail("terminal flow contract: " + message)


func _loop_observe(stage: String) -> void:
	super._loop_observe(stage)
	if stage == "final_settlement":
		_terminal_authority_seen = true
		_terminal_old_main_id = _application.get_instance_id()
		_terminal_record(stage, false)
	elif stage == "final_settlement_modal_visible":
		_terminal_modal_seen = true
		_terminal_record(stage, true)
	elif stage == "second_game_genesis":
		_terminal_next_main_seen = true
		_terminal_record(stage, false)


func _loop_click(
	control: Control,
	purpose: String,
	require_pressed: bool = true,
	card_id: String = "",
	target: Dictionary = {},
	purchase_source: Dictionary = {},
	purchase_receipt_start: int = -1
) -> bool:
	if purpose == "normal_settlement_acknowledge":
		_terminal_ack_before_seen = true
		if not _terminal_record("before_settlement_acknowledge", true):
			return false
	var delivered: bool = await super._loop_click(
		control, purpose, require_pressed, card_id, target,
		purchase_source, purchase_receipt_start
	)
	if purpose == "normal_settlement_acknowledge":
		_terminal_ack_after_seen = true
		if not _terminal_record("after_settlement_acknowledge", true):
			return false
	return delivered


func _terminal_record(stage: String, require_drained: bool) -> bool:
	var errors: Array[String] = []
	var publication: Dictionary = {}
	var owner_phase := "unavailable"
	var owner_batch := -1
	var chapter_contract: Variant = null
	var final_settlement: Dictionary = {}
	var clock_identity: Dictionary = {}
	var world_phase: Dictionary = {}
	var kernel: Node = null
	var pending_tick_consumer: Variant = null
	var pending_event_kinds: Array[String] = []
	if is_instance_valid(_flow) and _flow.has_method("projection_publication_snapshot"):
		publication = _flow.call("projection_publication_snapshot") as Dictionary
		kernel = _flow.get("_v076_kernel") as Node
		var fifo: Variant = _flow.get("_v076_projection_fifo")
		if fifo is Array:
			for entry: Variant in fifo:
				if entry is Dictionary:
					pending_event_kinds.append(str((entry as Dictionary).get("kind", "unknown")))
				else:
					pending_event_kinds.append("malformed")
	if is_instance_valid(_runtime):
		owner_phase = str(_runtime.call("phase"))
		owner_batch = int(_runtime.get("_batch_number"))
		chapter_contract = _runtime.get("_v076_chapter_start_contract")
		var settlement_value: Variant = _runtime.get("_final_settlement")
		if settlement_value is Dictionary:
			final_settlement = (settlement_value as Dictionary).duplicate(true)
	if is_instance_valid(kernel):
		clock_identity = kernel.call("authority_clock_identity_snapshot") as Dictionary
		world_phase = kernel.call("world_phase_snapshot") as Dictionary
		pending_tick_consumer = kernel.get("_tick_consumer_pending")
	var main_id := _application.get_instance_id() if is_instance_valid(_application) else 0
	var match_id := str(_runtime.get("_match_id")) if is_instance_valid(_runtime) else ""
	var snapshot_phase := _loop_phase()
	var overlay := _screen.find_child("SettlementOverlay", true, false) as Control if is_instance_valid(_screen) else null
	var terminal_stage := stage != "second_game_genesis"
	if _loop_mode != "full_loop" or _loop_strategy != "economy" or _loop_players != 4:
		errors.append("requires original full_loop/economy/4-player configuration")
	if not chapter_contract is Dictionary or not (chapter_contract as Dictionary).is_empty():
		errors.append("standard terminal run requires empty chapter contract")
	if terminal_stage:
		if owner_phase != "settled" or snapshot_phase != "settled":
			errors.append("actual Owner and presented phase must both be settled")
		if final_settlement.is_empty():
			errors.append("actual Owner FinalSettlement is missing")
		if owner_batch < _loop_players:
			errors.append("terminal before original complete major-round minimum")
	if stage == "second_game_genesis":
		if owner_phase != "submission" or snapshot_phase != "submission":
			errors.append("new Main has not reached real initial submission")
		if main_id == 0 or _terminal_old_main_id == 0 or main_id == _terminal_old_main_id:
			errors.append("new game did not create a distinct Main identity")
	if publication.is_empty():
		errors.append("native Flow publication snapshot missing")
	if require_drained:
		if typeof(publication.get("pending")) != TYPE_BOOL or bool(publication.get("pending", true)):
			errors.append("terminal Flow projection barrier remains pending")
		if typeof(publication.get("capture_active")) != TYPE_BOOL or bool(publication.get("capture_active", true)):
			errors.append("terminal capture remains active")
		if typeof(publication.get("pending_event_count")) != TYPE_INT or int(publication.get("pending_event_count", -1)) != 0:
			errors.append("terminal FIFO is not empty")
		if typeof(publication.get("barrier_retained_elapsed_us")) != TYPE_INT or int(publication.get("barrier_retained_elapsed_us", -1)) != 0:
			errors.append("terminal barrier retains clock debt")
		if typeof(publication.get("fault_reason")) != TYPE_STRING or not str(publication.get("fault_reason", "missing")).is_empty():
			errors.append("terminal Flow publication fault present")
		if _loop_settlements.size() != 1:
			errors.append("requires exactly one real final-settlement presentation receipt")
		if typeof(pending_tick_consumer) != TYPE_BOOL or bool(pending_tick_consumer):
			errors.append("terminal Kernel consumer remains pending")
	var row := {
		"stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec,
		"require_drained": require_drained, "accepted": errors.is_empty(),
		"main_instance_id": main_id, "owner_match_id": match_id,
		"owner_phase": owner_phase, "presented_phase": snapshot_phase,
		"owner_batch": owner_batch, "standard_chapter_contract_empty": chapter_contract is Dictionary and (chapter_contract as Dictionary).is_empty(),
		"kernel_clock_identity": clock_identity, "kernel_world_phase": world_phase,
		"kernel_world_batch_id": str((world_phase.get("phase", {}) as Dictionary).get("batch_id", "")),
		"kernel_tick_consumer_pending": pending_tick_consumer,
		"flow_publication": publication, "pending_event_kinds": pending_event_kinds,
		"actual_owner_final_settlement": final_settlement,
		"final_presentation_receipt_count": _loop_settlements.size(),
		"settlement_modal_visible": overlay != null and overlay.is_visible_in_tree(),
		"errors": errors, "writes_authority": false,
		"sampling": "stage-only native scalar/terminal reads; not frame profiling"
	}
	_terminal_contract_rows.append(row)
	if not _capture_root.is_empty():
		_write_json_evidence("%s/terminal-flow-contract-progress.json" % _capture_root, {
			"schema": "V076NaturalTerminalFlowContractProgressV1",
			"rows": _terminal_contract_rows, "failures": _terminal_contract_failures
		})
	for message: String in errors:
		_terminal_contract_fail(message)
	return errors.is_empty()


func _finish() -> void:
	if _finished:
		return
	if not _terminal_authority_seen:
		_terminal_contract_fail("real settled terminal was not observed; terminal coverage FAIL")
	if not _terminal_modal_seen:
		_terminal_contract_fail("real terminal modal was not observed")
	if not _terminal_ack_before_seen or not _terminal_ack_after_seen:
		_terminal_contract_fail("real settlement acknowledgement before/after was not observed")
	if not _terminal_next_main_seen:
		_terminal_contract_fail("real second-game Main submission was not observed")
	var terminal_pass := _loop_status == "PASS" and _failures.is_empty() and _terminal_contract_failures.is_empty()
	var report := {
		"schema": "V076NaturalTerminalFlowContractV1",
		"status": "PASS" if terminal_pass else "FAIL",
		"terminal_authority_seen": _terminal_authority_seen,
		"terminal_modal_seen": _terminal_modal_seen,
		"acknowledgement_before_seen": _terminal_ack_before_seen,
		"acknowledgement_after_seen": _terminal_ack_after_seen,
		"second_game_main_seen": _terminal_next_main_seen,
		"rows": _terminal_contract_rows, "terminal_failures": _terminal_contract_failures,
		"all_driver_failures": _failures, "normal_configuration": _normal_configuration,
		"loaded_and_disk_source_identity_at_initial_Main": _terminal_source_hashes,
		"mode": _loop_mode, "strategy": _loop_strategy, "next_game": _loop_next_game,
		"pixel_readback_count": _loop_still_images.size(),
		"performance_comparison": false, "writes_authority": false,
		"direct_gameplay_command_count": 0, "human_green": false,
		"parent_loop_driver": "res://tests/v076_natural_loop_playability_capture.gd"
	}
	if not _capture_root.is_empty():
		_write_json_evidence("%s/terminal-flow-contract.json" % _capture_root, report)
	print("V076_NATURAL_TERMINAL_FLOW_CONTRACT|status=%s|terminal_seen=%s|rows=%d|pixels=%d|next_main=%s|failures=%s" % [
		report["status"], str(_terminal_authority_seen), _terminal_contract_rows.size(),
		_loop_still_images.size(), str(_terminal_next_main_seen), JSON.stringify(_terminal_contract_failures)
	])
	await super._finish()