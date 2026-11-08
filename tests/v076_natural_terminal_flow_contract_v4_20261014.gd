extends "res://tests/v076_natural_loop_playability_capture.gd"

# Additive terminal semantics observer only. Original GUI route, strategy,
# seed, cards, costs, targets, authority and all loop assertions stay intact.
# This driver is separate from the unchanged performance A/B driver.
var _terminal_contract_rows: Array[Dictionary] = []
var _terminal_source_hashes: Dictionary = {}
var _terminal_second_ready_seen := false
var _terminal_first_legal_action_seen := false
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


# Reuse the same bounded real GUI pause readiness used by all four passing
# military scalar cases. Only zero-down failures may retry; no pace intent,
# button signal emission, clock writes or gameplay compensation is introduced.
func _terminal_wait_pause_ready() -> bool:
	var wait_end := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	for attempt in range(12):
		var button := _visible_button("PauseButton")
		var coach := _screen.find_child("CoachRoot", true, false) as Control
		while Time.get_ticks_msec() < wait_end and ((is_instance_valid(coach) and coach.is_visible_in_tree()) or not is_instance_valid(button) or not _loop_control_live(button)):
			await process_frame
			button = _visible_button("PauseButton")
			coach = _screen.find_child("CoachRoot", true, false) as Control
		if Time.get_ticks_msec() >= wait_end:
			_input_trace.append({"purpose": "pause_test_only_wait_timeout", "attempt": attempt + 1, "coach_visible": is_instance_valid(coach) and coach.is_visible_in_tree(), "button_path": str(button.get_path()) if is_instance_valid(button) else "", "button_rect": _json_safe(button.get_global_rect()) if is_instance_valid(button) else {}, "hover_path": str(root.gui_get_hovered_control().get_path()) if is_instance_valid(root.gui_get_hovered_control()) else "", "wall_msec": Time.get_ticks_msec() - _started_msec})
			return false
		var before := button.get_global_rect()
		var id_before := button.get_instance_id()
		_push_mouse_motion(before.get_center(), Vector2.ZERO)
		await _frames(3)
		var hover := root.gui_get_hovered_control()
		var live := is_instance_valid(button) and _loop_control_live(button)
		var after := button.get_global_rect() if live else Rect2()
		var leased := live and button.get_instance_id() == id_before and before.is_equal_approx(after) and is_instance_valid(hover) and (hover == button or button.is_ancestor_of(hover))
		var hover_path := str(hover.get_path()) if is_instance_valid(hover) else ""
		# A second frame must retain the same lease; no button event is sent here.
		await process_frame
		hover = root.gui_get_hovered_control()
		leased = leased and is_instance_valid(button) and _loop_control_live(button) and after.is_equal_approx(button.get_global_rect()) and is_instance_valid(hover) and (hover == button or button.is_ancestor_of(hover))
		_input_trace.append({"purpose": "pause_test_only_gui_lease_probe", "attempt": attempt + 1, "coach_visible": is_instance_valid(coach) and coach.is_visible_in_tree(), "leased": leased, "button_path": str(button.get_path()) if is_instance_valid(button) else "", "hover_path": hover_path, "hover_path_after_stable_frame": str(hover.get_path()) if is_instance_valid(hover) else "", "rect_before": _json_safe(before), "rect_after": _json_safe(after), "wall_msec": Time.get_ticks_msec() - _started_msec})
		if leased:
			return true
		await _frames(4)
	return false

func _loop_set_speed(name: String, multiplier: int) -> bool:
	if name != "PauseButton":
		return await super._loop_set_speed(name, multiplier)
	var wait_end := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	for attempt in range(12):
		if Time.get_ticks_msec() >= wait_end:
			break
		var pace := _screen.get("_pacing_state") as Dictionary
		if int(pace.get("effective_multiplier", -1)) == multiplier:
			return true
		if not await _terminal_wait_pause_ready():
			return false
		var button := _visible_button(name)
		var trace_start := _input_trace.size()
		var delivered := await _loop_click(button, "normal_%s" % name)
		pace = _screen.get("_pacing_state") as Dictionary
		if int(pace.get("effective_multiplier", -1)) == multiplier:
			return true
		if delivered:
			var receipt_end := mini(_deadline_msec, Time.get_ticks_msec() + 20000)
			while Time.get_ticks_msec() < receipt_end:
				pace = _screen.get("_pacing_state") as Dictionary
				if int(pace.get("effective_multiplier", -1)) == multiplier:
					return true
				await process_frame
			return false
		# Retry only a pre-down failure. Any observed press or dispatched release
		# terminates retry; there is no compensation intent or repeated button call.
		var no_down := _input_trace.size() == trace_start
		if _input_trace.size() > trace_start:
			var last := _input_trace.back() as Dictionary
			no_down = str(last.get("purpose", "")) == "normal_%s" % name and int(last.get("mouse_down", 0)) == 0 and int(last.get("button_down", 0)) == 0 and int(last.get("pressed", 0)) == 0 and not bool(last.get("mouse_release_dispatched", false))
		_input_trace.append({"purpose": "pause_test_only_zero_down_retry_decision", "attempt": attempt + 1, "retry_permitted": no_down, "wall_msec": Time.get_ticks_msec() - _started_msec})
		if not no_down:
			return false
		await _frames(4)
	_input_trace.append({"purpose": "pause_test_only_click_budget_exhausted", "max_attempts": 12, "wall_msec": Time.get_ticks_msec() - _started_msec})
	return false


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


func _loop_start_next_game() -> bool:
	if not await super._loop_start_next_game():
		return false
	if not await _loop_set_speed("PauseButton", 0) or not await _terminal_wait_new_game_ready():
		_terminal_contract_fail("new Main did not pause and naturally drain its existing publication")
		return false
	_terminal_second_ready_seen = _terminal_record("second_game_ready", true)
	if not _terminal_second_ready_seen:
		return false
	# Only harness bookkeeping is reset: new Main may legitimately reuse card IDs.
	_loop_attempts = {}
	var before := _loop_plays.size()
	for attempt in range(5):
		if not await _loop_try_play(_loop_batch()):
			break
		if _loop_plays.size() > before:
			break
	if _loop_plays.size() != before + 1:
		_terminal_contract_fail("new Main GUI did not accept exactly one first legal card")
		return false
	var action := _loop_plays.back() as Dictionary
	var definition := LoopRegistry.definition(str(action.get("definition_id", "")))
	var local_id := str(_runtime.get("_local_player_id"))
	var queues := _runtime.get("_queued_by_player") as Dictionary
	var local_queue := queues.get(local_id, []) as Array
	var receipt_ok := false
	for value: Variant in action.get("actual_receipts", []) as Array:
		if value is Dictionary and str(value.get("intent_kind", "")) == "card.queue" and value.get("accepted") == true:
			receipt_ok = true
	var queue_matches := local_queue.size() == 1 and local_queue[0] is Dictionary and str(local_queue[0].get("card_instance_id", "")) == str(action.get("card_instance_id", ""))
	if action.get("accepted") != true or not receipt_ok or definition.get("origin_class") != LoopRegistry.ORIGIN_STARTER or int(definition.get("primary_asset_cost", -1)) != 0 or int(action.get("actual_primary_asset_cost", -1)) != 0 or not queue_matches:
		_terminal_contract_fail("first new-Main action is not a real accepted zero-cost Starter with queue1")
		return false
	if not await _terminal_wait_new_game_ready():
		_terminal_contract_fail("first new-Main card publication did not naturally drain")
		return false
	_terminal_first_legal_action_seen = _terminal_record("first_legal_action", true)
	if _terminal_first_legal_action_seen:
		_terminal_contract_rows.back()["first_action_evidence"] = {"accepted_gui_action": action.duplicate(true), "starter_definition": definition, "local_queue": local_queue.duplicate(true), "no_lock_or_resolution_requested": true, "harness_attempt_keys_reset_only": true}
	return _terminal_first_legal_action_seen


func _terminal_wait_new_game_ready() -> bool:
	var limit := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	while Time.get_ticks_msec() < limit:
		var publication := _flow.call("projection_publication_snapshot") as Dictionary
		if not str(publication.get("fault_reason", "missing")).is_empty():
			return false
		if publication.get("pending") == false and publication.get("capture_active") == false and int(publication.get("pending_event_count", -1)) == 0:
			return true
		await process_frame
	return false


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
	var terminal_stage := stage not in ["second_game_genesis", "second_game_ready", "first_legal_action"]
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
	if stage in ["second_game_genesis", "second_game_ready", "first_legal_action"]:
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
	if not _terminal_second_ready_seen or not _terminal_first_legal_action_seen:
		_terminal_contract_fail("new Main readiness and first accepted Starter coverage missing")
	var terminal_pass := _loop_status == "PASS" and _failures.is_empty() and _terminal_contract_failures.is_empty()
	var report := {
		"schema": "V076NaturalTerminalFlowContractV1",
		"status": "PASS" if terminal_pass else "FAIL",
		"terminal_authority_seen": _terminal_authority_seen,
		"terminal_modal_seen": _terminal_modal_seen,
		"acknowledgement_before_seen": _terminal_ack_before_seen,
		"acknowledgement_after_seen": _terminal_ack_after_seen,
		"second_game_main_seen": _terminal_next_main_seen,
		"second_game_ready_seen": _terminal_second_ready_seen,
		"first_legal_action_seen": _terminal_first_legal_action_seen,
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