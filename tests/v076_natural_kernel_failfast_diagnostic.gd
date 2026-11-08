extends "res://tests/v076_natural_pending_ack_capture.gd"
## Diagnoses fatal production failures while preserving the inherited natural
## Main inputs and all their time budgets. This wrapper is never FPS acceptance.
const FAULT_PARENT_SHA256 := "71F8249B36709D91249D7262CFA094775A43AF946D67E555D763A2E16A504157"
const FAULT_PARENT_PATH := "res://tests/v076_natural_pending_ack_capture.gd"
const FAULT_COMMAND_ROW_LIMIT := 32
var _fault_probe_enabled: bool = false
var _fault_dumped: bool = false
var _fault_report_path: String = ""
var _fault_source_bindings: Dictionary = {}

func _run() -> void:
	var evidence_root: String = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not evidence_root.to_lower().begins_with("e:/") or not evidence_root.is_absolute_path():
		push_error("V076 failfast requires original absolute E: V076_COMBAT_CAPTURE_ROOT")
		quit(1)
		return
	_fault_report_path = evidence_root + "/kernel-fatal.json"
	var actual_parent: String = FileAccess.get_sha256(FAULT_PARENT_PATH).to_upper()
	_fault_source_bindings["parent"] = {"path": FAULT_PARENT_PATH, "expected_sha256": FAULT_PARENT_SHA256, "actual_sha256": actual_parent}
	if actual_parent != FAULT_PARENT_SHA256:
		_fault_setup_failure("parent_source_binding_changed")
		return
	for source: Array in [
		["res://scripts/v075_runtime/v075_runtime_owner.gd", "V076_NATURAL_FAULT_EXPECTED_OWNER_SHA256"],
		["res://scripts/v075_runtime/v075_application_flow.gd", "V076_NATURAL_FAULT_EXPECTED_FLOW_SHA256"],
	]:
		var path: String = str(source[0])
		var expected: String = OS.get_environment(str(source[1])).to_upper()
		var actual: String = FileAccess.get_sha256(path).to_upper()
		_fault_source_bindings[path] = {"expected_sha256": expected, "actual_sha256": actual}
		if expected.length() != 64 or actual != expected:
			_fault_setup_failure("production_source_binding_changed:" + path)
			return
	_fault_source_bindings["kernel"] = {
		"path": "res://scripts/v076/simulation/v076_deterministic_kernel.gd",
		"actual_sha256": FileAccess.get_sha256("res://scripts/v076/simulation/v076_deterministic_kernel.gd").to_upper(),
	}
	_fault_probe_enabled = true
	await super._run()

func _process(_delta: float) -> bool:
	if not _fault_probe_enabled or _fault_dumped or not is_instance_valid(_flow):
		return false
	# Normal frames read at most three primitive failure fields. No snapshots,
	# hashing, ledger scans, source reads, pixel capture or authority calls.
	var clear_reason: String = str(_flow.get("_v076_retained_elapsed_clear_reason"))
	var ai_fault: String = str(_flow.get("_v076_ai_pending_fault"))
	var kernel: Node = _flow.get("_v076_kernel") as Node
	var consumer_failure: String = str(kernel.get("_world_consumer_failure")) if is_instance_valid(kernel) else ""
	if clear_reason == "kernel_advance_failed" or not ai_fault.is_empty() or not consumer_failure.is_empty():
		_fault_dumped = true
		_fault_probe_enabled = false
		_fault_capture_once(kernel, clear_reason, ai_fault, consumer_failure)
		quit(1)
	return false

func _fault_setup_failure(reason: String) -> void:
	_fault_dumped = true
	_fault_store_report({
		"schema": "V076NaturalKernelFatalReadOnlyReportV1",
		"status": "FAIL_NO_FPS",
		"trigger": "wrapper_source_or_setup_failure",
		"reason": reason,
		"source_bindings": _fault_source_bindings,
		"natural_gameplay_accepted": false,
		"human_green": false, "production_green": false, "fps_acceptance": false,
		"writes_authority": false,
	})
	quit(1)

func _fault_capture_once(kernel: Node, clear_reason: String, ai_fault: String, consumer_failure: String) -> void:
	var owner: Node = _runtime if is_instance_valid(_runtime) else _flow.get("_runtime_owner") as Node
	var world: Dictionary = kernel.get("_world_time") as Dictionary if is_instance_valid(kernel) else {}
	var clock_phase: Dictionary = world.get("phase", {}) as Dictionary
	var current_tick: int = int(kernel.get("_current_tick")) if is_instance_valid(kernel) else -1
	var next_world_tick: int = current_tick + 1 - int(world.get("frozen_tick_total", 0)) - (1 if not clock_phase.is_empty() else 0) if not world.is_empty() else current_tick + 1
	var due_rows: Array[Dictionary] = []
	var due_total: int = 0
	if is_instance_valid(kernel):
		for command_variant: Variant in kernel.get("_pending_commands") as Array:
			if not (command_variant is Dictionary):
				continue
			var command: Dictionary = command_variant as Dictionary
			if int(command.get("scheduled_tick", 0)) > next_world_tick:
				continue
			due_total += 1
			if due_rows.size() < FAULT_COMMAND_ROW_LIMIT:
				due_rows.append(_fault_command_row(command, kernel, owner))
	var report: Dictionary = {
		"schema": "V076NaturalKernelFatalReadOnlyReportV1",
		"status": "FAIL_NO_FPS",
		"trigger": "kernel_advance_failed" if clear_reason == "kernel_advance_failed" else "ai_pending_fault" if not ai_fault.is_empty() else "kernel_consumer_failure",
		"source_bindings": _fault_source_bindings,
		"wall_msec": Time.get_ticks_msec() - _started_msec,
		"process_frame": Engine.get_process_frames(),
		"natural_inputs_inherited_unchanged": true,
		"original_input_budget_unchanged": true,
		"authoritative_initial_setup_injected": false,
		"normal_frame_primitive_failure_reads_max": 3,
		"fatal_capture_count": 1,
		"writes_authority": false, "calls_settle_or_authorize": false,
		"calls_advance_or_ack": false, "calls_human_lock": false,
		"raw_private_actor_or_card_identity_written": false,
		"natural_gameplay_accepted": false,
		"human_green": false, "production_green": false, "fps_acceptance": false,
		"kernel": {
			"current_tick": current_tick,
			"world_tick": world.get("world_tick", -1),
			"next_staged_world_tick": next_world_tick,
			"frozen_tick_total": world.get("frozen_tick_total", 0),
			"elapsed_remainder_us": kernel.get("_elapsed_remainder_us") if is_instance_valid(kernel) else null,
			"last_rejection": kernel.get("_last_rejection") if is_instance_valid(kernel) else "",
			"rejection_count": kernel.get("_rejection_count") if is_instance_valid(kernel) else 0,
			"tick_consumer_failure": consumer_failure,
			"tick_consumer_pending": kernel.get("_tick_consumer_pending") if is_instance_valid(kernel) else false,
			"tick_consumer_active": kernel.get("_tick_consumer_active") if is_instance_valid(kernel) else false,
			"tick_consumer_acknowledged": kernel.get("_tick_consumer_acknowledged") if is_instance_valid(kernel) else false,
			"pending_nonce": kernel.get("_tick_consumer_pending_nonce") if is_instance_valid(kernel) else -1,
			"advancing": kernel.get("_advancing") if is_instance_valid(kernel) else false,
			"clock_phase_kind": clock_phase.get("kind", ""),
			"clock_phase_expired": clock_phase.get("expired", false),
			"clock_boundary_sha256": str(clock_phase.get("boundary_id", "")).sha256_text(),
		},
		"flow": {
			"retained_elapsed_clear_reason": clear_reason,
			"pending_tick": _flow.get("_v076_ai_pending_tick"),
			"pending_nonce": _flow.get("_v076_ai_pending_nonce"),
			"ai_pending_fault": ai_fault,
			"private_phase_cursor": _flow.get("_v076_private_phase_cursor"),
			"private_ordered_index": _flow.get("_v076_private_ordered_index"),
			"private_ordered_count": (_flow.get("_v076_private_ordered_ids") as Array).size(),
			"private_runtime_started": _flow.get("_v076_private_runtime_started"),
			"private_runtime_ai_lane": _flow.get("_v076_private_runtime_ai_lane"),
			"private_waiting_for_plan": _flow.get("_v076_private_waiting_for_plan"),
			"projection_capture_active": _flow.get("_v076_projection_capture_active"),
			"projection_fifo_count": (_flow.get("_v076_projection_fifo") as Array).size(),
			"projection_fault": _flow.get("_v076_projection_barrier_fault"),
			"retained_elapsed_us": _flow.get("_v076_pending_elapsed_us"),
			"decision_held_elapsed_us": _flow.get("_v076_decision_held_elapsed_us"),
			"buffered_input_count": (_flow.get("_v076_ai_buffered_inputs") as Array).size(),
		},
		"owner": _fault_owner_primitives(owner),
		"pending_due_command_total": due_total,
		"pending_due_command_rows_limit": FAULT_COMMAND_ROW_LIMIT,
		"pending_due_command_rows_omitted": maxi(0, due_total - due_rows.size()),
		"pending_due_commands": due_rows,
		"coverage": "diagnostic fatal state only; original natural input loop stopped at actual failure, no completion or smoothness claim",
	}
	_fault_store_report(report)

func _fault_owner_primitives(owner: Node) -> Dictionary:
	if not is_instance_valid(owner):
		return {"present": false}
	var cursor: Dictionary = owner.get("_v076_ai_pending_state") as Dictionary
	return {
		"present": true, "phase": owner.get("_phase"),
		"batch_number": owner.get("_batch_number"), "clock_msec": owner.get("_clock_msec"),
		"last_committed_tick": owner.get("_v076_last_committed_tick"),
		"ai_pending_lane_active": owner.get("_v076_ai_pending_lane_active"),
		"ai_cursor_step": cursor.get("step", ""),
		"ai_cursor_actor_index": cursor.get("actor_index", -1),
		"ai_cursor_action_iteration": cursor.get("action_index", -1),
		"military_source_claim_count": (owner.get("_v076_production_military_submission_by_uid") as Dictionary).size(),
		"military_reservation_record_count": (owner.get("_v076_production_asset_reservations") as Dictionary).size(),
	}

func _fault_command_row(command: Dictionary, kernel: Node, owner: Node) -> Dictionary:
	var payload: Dictionary = command.get("payload", {}) as Dictionary
	var submission_id: String = str(payload.get("submission_id", ""))
	var domain: String = str(command.get("domain_id", ""))
	var private_entry: Dictionary = {}
	if domain == "future.private_direct_action_input":
		var domains: Dictionary = kernel.get("_domain_states") as Dictionary
		var private_state: Dictionary = domains.get(domain, {}) as Dictionary
		private_entry = (private_state.get("submission_ledger", {}) as Dictionary).get(submission_id, {}) as Dictionary
	var root_payload: Dictionary = private_entry.get("root_payload", payload) as Dictionary
	var action: Dictionary = root_payload.get("action_payload", {}) as Dictionary
	var reservation_id: String = str(action.get("asset_reservation_id", ""))
	var reservation: Dictionary = {}
	var actor_asset: Dictionary = {}
	var claim: Dictionary = {}
	if is_instance_valid(owner):
		reservation = (owner.get("_v076_production_asset_reservations") as Dictionary).get(reservation_id, {}) as Dictionary
		actor_asset = ((owner.get("_asset_state") as Dictionary).get("players", {}) as Dictionary).get(str(command.get("actor_id", "")), {}) as Dictionary
		claim = (owner.get("_v076_production_military_submission_by_uid") as Dictionary).get(int(action.get("military_unit_uid", 0)), {}) as Dictionary
	var reserved_receipt: Dictionary = reservation.get("reservation_receipt", {}) as Dictionary
	var eta: Dictionary = action.get("eta_receipt", {}) as Dictionary
	var mission: Dictionary = action.get("mission_lock", {}) as Dictionary
	var command_id: String = str(command.get("command_id", ""))
	var source_id: String = str(action.get("card_instance_id", ""))
	return {
		"domain_id": domain, "command_type": command.get("command_type", ""),
		"domain_priority": command.get("domain_priority", -1),
		"scheduled_tick": command.get("scheduled_tick", -1),
		"producer_sequence": command.get("producer_sequence", -1),
		"command_id_sha256": command_id.sha256_text(), "command_id_length": command_id.length(),
		"actor_id_sha256": str(command.get("actor_id", "")).sha256_text(),
		"payload_schema_version": payload.get("schema_version", -1),
		"action_kind": root_payload.get("action_kind", ""),
		"submission_id_sha256": submission_id.sha256_text(), "submission_id_length": submission_id.length(),
		"submission_tick": root_payload.get("submission_tick", -1),
		"dispatch_delay_ticks": root_payload.get("dispatch_delay_ticks", -1),
		"request_fingerprint_length": str(root_payload.get("request_fingerprint", "")).length(),
		"payload_fingerprint_length": str(root_payload.get("payload_fingerprint", "")).length(),
		"expected_prior_phase": payload.get("expected_prior_phase", ""),
		"expected_prior_transition_fingerprint": payload.get("expected_prior_transition_fingerprint", ""),
		"actual_prior_phase": private_entry.get("phase", ""),
		"actual_prior_transition_fingerprint": private_entry.get("last_transition_fingerprint", ""),
		"expected_root_payload_fingerprint": payload.get("root_payload_fingerprint", ""),
		"actual_root_payload_fingerprint": private_entry.get("root_payload_fingerprint", ""),
		"military_source_id_sha256": source_id.sha256_text(), "military_source_id_length": source_id.length(),
		"military_catalog_id_sha256": str(action.get("catalog_card_id", "")).sha256_text(),
		"mission_kind": action.get("mission_kind", ""),
		"mission_lock_schema": mission.get("schema_version", -1),
		"mission_task_kind": mission.get("task_kind", ""),
		"mission_region_damage_budget": mission.get("region_strike_damage_budget", -1),
		"mission_monster_damage": mission.get("monster_damage", -1),
		"route_fingerprint_length": str(action.get("route_sha256", "")).length(),
		"eta_ticks": eta.get("eta_ticks", -1),
		"profile_fingerprint_length": str(eta.get("profile_fingerprint_sha256", "")).length(),
		"asset_reservation_id_sha256": reservation_id.sha256_text(), "asset_reservation_id_length": reservation_id.length(),
		"asset_commit_intent_length": ("settlement.commit." + reservation_id).length() if not reservation_id.is_empty() else 0,
		"asset_release_intent_length": ("settlement.release." + reservation_id).length() if not reservation_id.is_empty() else 0,
		"asset_reservation_outcome": reservation.get("outcome", ""),
		"asset_reserved_cost_by_color": reserved_receipt.get("reserved_asset_cost_by_color", {}),
		"actor_assets_by_color": actor_asset.get("assets", {}),
		"actor_reserved_totals_by_color": actor_asset.get("reserved_totals", {}),
		"source_claim_exists": not claim.is_empty(),
		"source_claim_submission_sha256": str(claim.get("submission_id", "")).sha256_text(),
	}

func _fault_store_report(report: Dictionary) -> void:
	var directory_error: Error = DirAccess.make_dir_recursive_absolute(_fault_report_path.get_base_dir())
	var output: FileAccess = FileAccess.open(_fault_report_path, FileAccess.WRITE) if directory_error in [OK, ERR_ALREADY_EXISTS] else null
	if output == null:
		push_error("V076 failfast failed to save E: fatal report")
		return
	output.store_string(JSON.stringify(report, "\t", true) + "\n")
	output.close()
	print("V076_NATURAL_KERNEL_FAILFAST|status=FAIL_NO_FPS|report=%s" % _fault_report_path)
