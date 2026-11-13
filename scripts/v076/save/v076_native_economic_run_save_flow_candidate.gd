extends "res://scripts/v075_runtime/v075_application_flow.gd"

# Explicit local candidate only. Standard Main and ruleset persistence remain unchanged.
# Authority: current user save/resume delegation, 2026-10-04.
# Save-only pause buffer preserves earned elapsed input; no extra Tick or remainder reset.
const SaveWire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const SaveCodec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const SaveProfile := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const SAVE_SCHEMA := "V076NativeEconomicRunCandidateV1"
const SAVE_SCOPE := "native_economic_run_candidate"
const BUNDLE_FIELDS := ["schema", "scope", "source_fingerprint", "genesis_parameters",
	"flow_state", "owner_state", "kernel_snapshot", "kernel_snapshot_sha256"]
const FLOW_FIELDS := ["schema", "intent_sequence", "session_sequence",
	"last_published_session_id", "new_game_publication_count", "ruleset_activation_count",
	"ruleset_published_activation_count", "pending_elapsed_us", "decision_held_elapsed_us",
	"gated_pending_elapsed_us", "projection_barrier_elapsed_us", "save_held_elapsed_us",
	"save_held_gated_elapsed_us", "resume_multiplier", "track_receipt_forward_count",
	"last_track_receipt_id", "private_skill_issue_count", "private_skill_submit_count",
	"private_skill_owner_receipt_count", "private_military_receipt_count"]
const PRIVATE_EMPTY_FIELDS := ["_submission_fingerprint_by_id", "_submitted_result_by_id",
	"_settlement_fingerprint_by_id", "_damage_settlement_by_id",
	"_intake_settlement_fingerprint_by_id", "_intake_settlement_result_by_id",
	"_intake_settlement_order", "_chapter_military_witnesses", "_chapter_military_witness_order",
	"_private_damage_context"]
signal candidate_save_ready(bundle: Dictionary)
signal candidate_save_operation_changed(receipt: Dictionary)

var _candidate_genesis_parameters: Dictionary = {}
var _candidate_save_requested := false
var _candidate_save_emitted := false
var _candidate_save_source_fingerprint := ""
var _candidate_save_paused := false
var _candidate_save_held_elapsed_us := 0
var _candidate_save_held_gated_elapsed_us := 0
var _candidate_resume_multiplier := 1
var _candidate_restore_poisoned := false
var _candidate_restore_staging := false
var _candidate_pause_transfer_witness: Dictionary = {}


func _execute_new_game_transaction(parameters: Dictionary) -> Dictionary:
	var result := super._execute_new_game_transaction(parameters)
	if result.get("accepted") == true:
		_candidate_genesis_parameters = parameters.duplicate(true)
	return result


func candidate_save_eligibility_reason() -> String:
	if not _candidate_native_parameters_valid(_candidate_genesis_parameters):
		return "candidate_native_standard_run_required"
	if str(_runtime_owner.call("phase")) != "submission":
		return "candidate_save_requires_submission_phase"
	return ""


func candidate_request_save(source_fingerprint: String) -> Dictionary:
	if _candidate_restore_poisoned:
		return _candidate_result(false, "candidate_restore_failed_requires_fresh_scene")
	if _candidate_save_requested:
		return _candidate_result(false, "candidate_save_already_requested")
	if source_fingerprint.length() != 64 or not source_fingerprint.is_valid_hex_number(false):
		return _candidate_result(false, "candidate_source_fingerprint_invalid")
	var eligibility_reason := candidate_save_eligibility_reason()
	if not eligibility_reason.is_empty():
		return _candidate_result(false, eligibility_reason)
	if not _runtime_owner.has_method("candidate_save_boundary_reason"):
		return _candidate_result(false, "candidate_save_owner_surface_missing")
	var boundary_reason := str(_runtime_owner.call("candidate_save_boundary_reason"))
	if not boundary_reason.is_empty() and boundary_reason not in [
		"save_waits_for_owner_tick_continuation", "save_waits_for_owned_worker_or_projection",
		"save_waits_for_batch_maintenance"]:
		return _candidate_result(false, boundary_reason)
	var private_reason := _candidate_private_boundary_reason()
	if not private_reason.is_empty():
		return _candidate_result(false, private_reason)
	_candidate_save_source_fingerprint = source_fingerprint
	_candidate_save_requested = true
	_candidate_save_emitted = false
	if not _candidate_save_paused:
		_candidate_resume_multiplier = maxi(1, _playtest_pace_multiplier)
	if _effective_playtest_pace_multiplier == 0 and not _candidate_save_paused:
		# Advance only naturally earned render elapsed through the original engine.
		# A partial Tick is never rounded up, cleared, or manually injected.
		_set_playtest_pacing(1)
	var requested := _candidate_result(true, "candidate_save_waiting_for_committed_tick")
	requested["pending"] = true
	candidate_save_operation_changed.emit(requested)
	return requested


func _on_v076_tick_committed(tick: int) -> void:
	super._on_v076_tick_committed(tick)
	_candidate_try_pause_after_committed_tick()


func _process(delta: float) -> void:
	if _candidate_restore_poisoned or _candidate_restore_staging:
		return
	if _candidate_save_requested and _candidate_save_paused:
		# Keep original asynchronous ACK and presentation drainage. Pace zero
		# prevents new elapsed; save-held input is outside the original advance loop.
		super._process(delta)
		_candidate_emit_ready_at_complete_boundary()
		return
	super._process(delta)
	# The existing pending-consumer continuation can finish outside tick_committed.
	_candidate_try_pause_after_committed_tick()
	_candidate_emit_ready_at_complete_boundary()


func _candidate_try_pause_after_committed_tick() -> void:
	if not _candidate_save_requested or _candidate_save_paused:
		return
	if _v076_ai_pending_tick > 0 or not _v076_ai_pending_fault.is_empty():
		return
	if not _v076_production_ready or not _v076_monster_production_ready:
		return
	var remainder: Variant = _v076_kernel.get("_elapsed_remainder_us")
	if typeof(remainder) != TYPE_INT or remainder != 0:
		return # Retain a partial Tick until the original clock commits it.
	var reason := str(_runtime_owner.call("candidate_save_boundary_reason"))
	if not reason.is_empty():
		return
	var before_total := _candidate_total_elapsed_us()
	var before_gated := _v076_gated_pending_elapsed_us + _candidate_save_held_gated_elapsed_us
	# Transfer, never discard, every earned microsecond and its gated subset.
	# The base while loop naturally exits after the current committed callback.
	_candidate_save_held_elapsed_us = _v076_pending_elapsed_us
	_candidate_save_held_gated_elapsed_us = _v076_gated_pending_elapsed_us
	_v076_pending_elapsed_us = 0
	_v076_gated_pending_elapsed_us = 0
	_candidate_save_paused = true
	var paused := _set_playtest_pacing(0)
	var after_total := _candidate_total_elapsed_us()
	var after_gated := _v076_gated_pending_elapsed_us + _candidate_save_held_gated_elapsed_us
	_candidate_pause_transfer_witness = {"before_total_us": before_total, "after_total_us": after_total,
		"before_gated_us": before_gated, "after_gated_us": after_gated,
		"conserved": before_total == after_total and before_gated == after_gated,
		"kernel_remainder_us": remainder}
	if before_total != after_total or before_gated != after_gated:
		_candidate_save_requested = false
		candidate_save_operation_changed.emit(_candidate_result(false, "candidate_elapsed_transfer_not_conserved"))
		return # Keep the complete failed boundary for review; never clear input.
	if paused.get("accepted") != true:
		_candidate_restore_elapsed_buffer()
		_candidate_save_paused = false
		_candidate_save_requested = false
		candidate_save_operation_changed.emit(_candidate_result(false, "candidate_save_pause_rejected"))


func _candidate_emit_ready_at_complete_boundary() -> void:
	if not _candidate_save_requested or not _candidate_save_paused or _candidate_save_emitted:
		return
	if _v076_ai_pending_tick > 0 or _v076_projection_barrier_active() or not _v076_ai_buffered_inputs.is_empty():
		return
	var captured := candidate_capture_run(_candidate_save_source_fingerprint)
	if captured.get("accepted") != true:
		# A naturally completed Tick is required. Failed authority is retained.
		if str(captured.get("reason_code", "")) in ["snapshot_requires_tick_boundary", "tick_consumer_not_committed"]:
			return
		_candidate_save_requested = false
		candidate_save_operation_changed.emit(_candidate_result(false, str(captured.get("reason_code", "candidate_capture_failed"))))
		return
	_candidate_save_emitted = true
	candidate_save_ready.emit((captured["bundle"] as Dictionary).duplicate(true))


func candidate_capture_run(source_fingerprint: String) -> Dictionary:
	if not _candidate_save_paused or _effective_playtest_pace_multiplier != 0:
		return _candidate_result(false, "candidate_save_requires_explicit_pause")
	var reason := _candidate_complete_boundary_reason()
	if not reason.is_empty():
		return _candidate_result(false, reason)
	var owner_capture := _runtime_owner.call("save_candidate_capture_state") as Dictionary
	if owner_capture.get("accepted") != true:
		return _candidate_result(false, str(owner_capture.get("reason_code", owner_capture.get("reason", "candidate_owner_capture_failed"))))
	var kernel_capture := _v076_kernel.call("capture_snapshot") as Dictionary
	if kernel_capture.get("accepted") != true:
		return _candidate_result(false, str(kernel_capture.get("reason", "candidate_kernel_capture_failed")))
	var state := _candidate_flow_state()
	var bundle := {"schema": SAVE_SCHEMA, "scope": SAVE_SCOPE,
		"source_fingerprint": source_fingerprint,
		"genesis_parameters": _candidate_genesis_parameters.duplicate(true),
		"flow_state": state, "owner_state": (owner_capture["state"] as Dictionary).duplicate(true),
		"kernel_snapshot": (kernel_capture["snapshot"] as Dictionary).duplicate(true),
		"kernel_snapshot_sha256": str(kernel_capture["snapshot_sha256"])}
	var validation := _candidate_bundle_reason(bundle, source_fingerprint)
	if not validation.is_empty():
		return _candidate_result(false, validation)
	return {"accepted": true, "reason_code": "candidate_complete_run_captured", "bundle": bundle}


func candidate_finish_save(receipt: Dictionary) -> void:
	_candidate_save_requested = false
	_candidate_save_emitted = false
	candidate_save_operation_changed.emit(receipt.duplicate(true))


func candidate_cancel_save() -> void:
	_candidate_save_requested = false
	_candidate_save_emitted = false
	# Remain paused: the player decides when the retained input may continue.
	candidate_save_operation_changed.emit(_candidate_result(true, "candidate_save_cancelled_pause_retained"))


func submit_intent(intent: Dictionary) -> Dictionary:
	var kind := str(intent.get("intent_kind", ""))
	if _candidate_restore_poisoned:
		return _publish_receipt(_reject(str(intent.get("intent_id", "")), kind, "candidate_restore_failed_requires_fresh_scene"))
	if _candidate_restore_staging:
		return _reject(str(intent.get("intent_id", "")), kind, "candidate_same_run_restore_in_progress")
	if _candidate_save_requested:
		return _publish_receipt(_reject(str(intent.get("intent_id", "")), kind, "candidate_save_waiting_for_safe_boundary"))
	return super.submit_intent(intent)


func _set_playtest_pacing(multiplier: int) -> Dictionary:
	var result := super._set_playtest_pacing(multiplier)
	# Release saved credit only after the original pace owner actually applies it.
	if result.get("accepted") == true and multiplier > 0 and _candidate_save_paused:
		_candidate_restore_elapsed_buffer()
		_candidate_save_paused = false
	return result


func _start_fast_forward_to_next_decision(parameters: Dictionary) -> Dictionary:
	var result := super._start_fast_forward_to_next_decision(parameters)
	if result.get("accepted") == true and _candidate_save_paused:
		_candidate_restore_elapsed_buffer()
		_candidate_save_paused = false
	return result


func _candidate_restore_elapsed_buffer() -> void:
	_v076_pending_elapsed_us += _candidate_save_held_elapsed_us
	_v076_gated_pending_elapsed_us += _candidate_save_held_gated_elapsed_us
	_candidate_save_held_elapsed_us = 0
	_candidate_save_held_gated_elapsed_us = 0


func candidate_restore_run(bundle: Dictionary, expected_source_fingerprint: String) -> Dictionary:
	if not _composition_ready or str(_runtime_owner.call("phase")) != "idle" or _session_sequence != 0:
		return _candidate_result(false, "candidate_restore_requires_fresh_scene")
	var shape_reason := _candidate_bundle_reason(bundle, expected_source_fingerprint)
	if not shape_reason.is_empty():
		return _candidate_result(false, shape_reason)
	if not _runtime_owner.has_method("candidate_prepare_identity_for_restore") or not _runtime_owner.has_method("restore_candidate_apply_state"):
		return _candidate_result(false, "candidate_restore_owner_surface_missing")
	var flow_state := bundle["flow_state"] as Dictionary
	var owner_state := bundle["owner_state"] as Dictionary
	var preparation := _runtime_owner.call("candidate_prepare_identity_for_restore", owner_state.get("identity", {})) as Dictionary
	if preparation.get("accepted") != true:
		return _candidate_result(false, str(preparation.get("reason_code", "candidate_restore_identity_rejected")))
	# This fresh candidate scene is staged privately. Original validated genesis
	# establishes all native handlers/ports/unique ACK bindings before import.
	var flow_blocked := is_blocking_signals()
	var owner_blocked := _runtime_owner.is_blocking_signals()
	var ruleset_blocked := _ruleset_owner.is_blocking_signals()
	set_block_signals(true)
	_runtime_owner.set_block_signals(true)
	_ruleset_owner.set_block_signals(true)
	_candidate_restore_staging = true
	_session_sequence = int(flow_state["session_sequence"]) - 1
	var started := _start_new_game(bundle["genesis_parameters"] as Dictionary)
	if started.get("accepted") != true:
		return _candidate_restore_failed("candidate_restore_genesis_rejected")
	var genesis_deadline := Time.get_ticks_msec() + 30000
	while true:
		var genesis_reason := _candidate_genesis_complete_reason(started, owner_state)
		if genesis_reason.is_empty():
			break
		if genesis_reason != "candidate_restore_genesis_pending" or Time.get_ticks_msec() >= genesis_deadline:
			return _candidate_restore_failed(genesis_reason)
		await get_tree().process_frame # Original owners finish their own work.
	if _last_published_session_id != str(flow_state["last_published_session_id"]):
		return _candidate_restore_failed("candidate_restore_session_identity_mismatch")
	var trusted_config := _runtime_owner.call("candidate_trusted_native_config") as Dictionary
	if trusted_config.is_empty():
		return _candidate_restore_failed("candidate_restore_native_config_unavailable")
	var owner_import := _runtime_owner.call("restore_candidate_apply_state", owner_state,
		trusted_config) as Dictionary
	if owner_import.get("accepted") != true:
		return _candidate_restore_failed(str(owner_import.get("reason_code", owner_import.get("reason", "candidate_restore_owner_rejected"))))
	var kernel_import := _v076_kernel.call("restore_snapshot",
		bundle["kernel_snapshot"], bundle["kernel_snapshot_sha256"]) as Dictionary
	if kernel_import.get("accepted") != true:
		return _candidate_restore_failed(str(kernel_import.get("reason", "candidate_restore_kernel_rejected")))
	_candidate_apply_flow_state(flow_state)
	_candidate_genesis_parameters = (bundle["genesis_parameters"] as Dictionary).duplicate(true)
	_candidate_save_source_fingerprint = expected_source_fingerprint
	_candidate_save_paused = true
	_set_playtest_pacing(0)
	_runtime_owner.set_block_signals(owner_blocked)
	_ruleset_owner.set_block_signals(ruleset_blocked)
	set_block_signals(flow_blocked)
	_candidate_restore_staging = false
	# Rebuild only viewer-authorized presentation after every authority section
	# has passed; never replay historical actions or private receipts to the UI.
	var snapshot := _runtime_owner.call("player_snapshot", _runtime_owner.call("local_player_id")) as Dictionary
	_publish_v076_complete_snapshot(snapshot)
	return _candidate_result(true, "candidate_same_run_restored_paused")


func _candidate_genesis_complete_reason(started: Dictionary, owner_state: Dictionary) -> String:
	if not _v076_failed_genesis_hold_reason.is_empty() or str(_runtime_owner.call("phase")) == "failed":
		return "candidate_restore_genesis_failed"
	if _new_game_transaction_in_progress or _new_game_transaction_stage != "idle" \
			or not _v076_production_ready or not _v076_monster_production_ready:
		return "candidate_restore_genesis_pending"
	var map_receipt := _runtime_owner.call("map_genesis_receipt") as Dictionary
	if map_receipt.get("accepted") != true:
		return "candidate_restore_genesis_pending"
	if str(started.get("match_id", "")) != str((owner_state.get("identity", {}) as Dictionary).get("match_id", "")):
		return "candidate_restore_genesis_match_mismatch"
	if str(started.get("map_fingerprint", "")) != str((owner_state.get("identity", {}) as Dictionary).get("map_fingerprint", "")):
		return "candidate_restore_genesis_map_mismatch"
	var kernel := _v076_kernel.call("capture_snapshot") as Dictionary
	if kernel.get("accepted") != true:
		return "candidate_restore_genesis_pending"
	var snapshot := kernel["snapshot"] as Dictionary
	if int(snapshot.get("current_tick", -1)) != 0 or not (snapshot.get("pending_commands", []) as Array).is_empty():
		return "candidate_restore_genesis_already_advanced"
	if str(_runtime_owner.call("phase")) != "submission":
		return "candidate_restore_genesis_pending"
	return ""


func _candidate_restore_failed(reason: String) -> Dictionary:
	_candidate_restore_poisoned = true
	_effective_playtest_pace_multiplier = 0
	_playtest_pace_multiplier = 0
	# Never publish a partly imported scene. The controller offers a fresh scene.
	return _candidate_result(false, reason)


func _candidate_flow_state() -> Dictionary:
	var identity := _ruleset_owner.call("identity_snapshot") as Dictionary
	return {"schema": "V076NativeRunCandidateFlowStateV1",
		"intent_sequence": _intent_sequence, "session_sequence": _session_sequence,
		"last_published_session_id": _last_published_session_id,
		"new_game_publication_count": _new_game_publication_count,
		"ruleset_activation_count": int(identity.get("activation_count", 0)),
		"ruleset_published_activation_count": int(identity.get("published_activation_count", 0)),
		"pending_elapsed_us": _v076_pending_elapsed_us,
		"decision_held_elapsed_us": _v076_decision_held_elapsed_us,
		"gated_pending_elapsed_us": _v076_gated_pending_elapsed_us,
		"projection_barrier_elapsed_us": _v076_projection_barrier_elapsed_us,
		"save_held_elapsed_us": _candidate_save_held_elapsed_us,
		"save_held_gated_elapsed_us": _candidate_save_held_gated_elapsed_us,
		"resume_multiplier": _candidate_resume_multiplier,
		"track_receipt_forward_count": _track_presentation_receipt_forward_count,
		"last_track_receipt_id": _last_track_presentation_receipt_id,
		"private_skill_issue_count": _private_skill_issue_count,
		"private_skill_submit_count": _private_skill_submit_count,
		"private_skill_owner_receipt_count": _private_skill_owner_receipt_count,
		"private_military_receipt_count": _v076_private_military_receipt_count}


func _candidate_apply_flow_state(state: Dictionary) -> void:
	_intent_sequence = state["intent_sequence"]
	_session_sequence = state["session_sequence"]
	_last_published_session_id = state["last_published_session_id"]
	_new_game_publication_count = state["new_game_publication_count"]
	_ruleset_owner.set("_activation_count", state["ruleset_activation_count"])
	_ruleset_owner.set("_last_session_id", state["last_published_session_id"])
	_ruleset_owner.set("_published_activation_count", state["ruleset_published_activation_count"])
	_v076_pending_elapsed_us = state["pending_elapsed_us"]
	_v076_decision_held_elapsed_us = state["decision_held_elapsed_us"]
	_v076_gated_pending_elapsed_us = state["gated_pending_elapsed_us"]
	_v076_projection_barrier_elapsed_us = state["projection_barrier_elapsed_us"]
	_candidate_save_held_elapsed_us = state["save_held_elapsed_us"]
	_candidate_save_held_gated_elapsed_us = state["save_held_gated_elapsed_us"]
	_candidate_resume_multiplier = state["resume_multiplier"]
	_track_presentation_receipt_forward_count = state["track_receipt_forward_count"]
	_last_track_presentation_receipt_id = state["last_track_receipt_id"]
	_private_skill_issue_count = state["private_skill_issue_count"]
	_private_skill_submit_count = state["private_skill_submit_count"]
	_private_skill_owner_receipt_count = state["private_skill_owner_receipt_count"]
	_v076_private_military_receipt_count = state["private_military_receipt_count"]


func _candidate_complete_boundary_reason() -> String:
	if _new_game_transaction_in_progress or not _v076_failed_genesis_hold_reason.is_empty():
		return "candidate_new_game_transaction_not_complete"
	if _v076_ai_pending_tick != 0 or not _v076_ai_pending_fault.is_empty() or _v076_private_tick_active or _v076_batch_runtime_active:
		return "candidate_tick_consumer_pending"
	if _v076_projection_barrier_active() or not _v076_ai_buffered_inputs.is_empty():
		return "candidate_publication_pending"
	var private_reason := _candidate_private_boundary_reason()
	if not private_reason.is_empty():
		return private_reason
	return str(_runtime_owner.call("candidate_save_boundary_reason"))


func _candidate_private_boundary_reason() -> String:
	if not _v076_military_actor_by_submission.is_empty():
		return "candidate_military_history_not_supported"
	for field in PRIVATE_EMPTY_FIELDS:
		var value: Variant = _v076_private_direct_action_owner.get(field)
		if not (value is Dictionary or value is Array) or not value.is_empty():
			return "candidate_private_action_history_not_supported"
	var cursor: Variant = _v076_production_adapter.get("_monster_receipt_drain_cursor")
	if not cursor is Dictionary or not cursor.is_empty() or str(_v076_production_adapter.get("_monster_receipt_drain_fault")) != "":
		return "candidate_monster_receipt_drain_not_complete"
	return ""


func _candidate_total_elapsed_us() -> int:
	return _v076_pending_elapsed_us + _v076_decision_held_elapsed_us + _candidate_save_held_elapsed_us + _v076_projection_barrier_elapsed_us


func _candidate_bundle_reason(bundle: Dictionary, source_fingerprint: String) -> String:
	if not SaveWire.closed(bundle, BUNDLE_FIELDS):
		return "candidate_run_bundle_shape_invalid"
	if bundle["schema"] != SAVE_SCHEMA or bundle["scope"] != SAVE_SCOPE or bundle["source_fingerprint"] != source_fingerprint:
		return "candidate_run_bundle_identity_mismatch"
	if not _candidate_native_parameters_valid(bundle["genesis_parameters"]):
		return "candidate_native_standard_run_required"
	if not bundle["owner_state"] is Dictionary or not bundle["kernel_snapshot"] is Dictionary:
		return "candidate_run_sections_invalid"
	if typeof(bundle["kernel_snapshot_sha256"]) != TYPE_STRING or SaveCodec.fingerprint(bundle["kernel_snapshot"]) != bundle["kernel_snapshot_sha256"]:
		return "candidate_kernel_snapshot_hash_mismatch"
	var owner: Dictionary = bundle["owner_state"]
	if not owner.get("lifecycle") is Dictionary or not owner.get("native") is Dictionary 			or not (owner["native"] as Dictionary).get("state") is Dictionary:
		return "candidate_owner_clock_sections_invalid"
	var kernel_tick: Variant = (bundle["kernel_snapshot"] as Dictionary).get("current_tick")
	var owner_tick: Variant = (owner["lifecycle"] as Dictionary).get("last_committed_tick")
	var native_tick: Variant = ((owner["native"] as Dictionary)["state"] as Dictionary).get("current_tick")
	if not SaveWire.integer(kernel_tick, 0) or not SaveWire.integer(owner_tick, 0) 			or not SaveWire.integer(native_tick, 0) or kernel_tick != owner_tick or owner_tick != native_tick:
		return "candidate_committed_clock_mismatch"
	if not bundle["flow_state"] is Dictionary or not SaveWire.closed(bundle["flow_state"], FLOW_FIELDS):
		return "candidate_flow_state_shape_invalid"
	var state := bundle["flow_state"] as Dictionary
	if state["schema"] != "V076NativeRunCandidateFlowStateV1" or typeof(state["last_published_session_id"]) != TYPE_STRING or typeof(state["last_track_receipt_id"]) != TYPE_STRING:
		return "candidate_flow_state_identity_invalid"
	for field in FLOW_FIELDS:
		if field in ["schema", "last_published_session_id", "last_track_receipt_id"]:
			continue
		if not SaveWire.integer(state[field], 0, 9007199254740991):
			return "candidate_flow_cursor_invalid"
	if int(state["session_sequence"]) < 1 or int(state["new_game_publication_count"]) < 1 or int(state["resume_multiplier"]) not in [1, 2, 4]:
		return "candidate_flow_session_invalid"
	if int(state["gated_pending_elapsed_us"]) > int(state["pending_elapsed_us"]) or int(state["save_held_gated_elapsed_us"]) > int(state["save_held_elapsed_us"]):
		return "candidate_elapsed_subset_invalid"
	if state["last_published_session_id"] != "session.v075.sample.%06d" % int(state["session_sequence"]):
		return "candidate_flow_session_identity_invalid"
	return ""


func _candidate_native_parameters_valid(value: Variant) -> bool:
	return value is Dictionary and SaveWire.pure(value) \
		and value.get("standard_economic_mode") == SaveProfile.PROFILE_ID \
		and value.get("chapter_start_contract", {}) is Dictionary \
		and (value.get("chapter_start_contract", {}) as Dictionary).is_empty()


func candidate_pause_snapshot() -> Dictionary:
	return {"schema": "V076NativeRunCandidatePauseStateV1", "save_requested": _candidate_save_requested,
		"save_paused": _candidate_save_paused, "restore_poisoned": _candidate_restore_poisoned,
		"restore_staging": _candidate_restore_staging,
		"pending_elapsed_us": _v076_pending_elapsed_us,
		"gated_pending_elapsed_us": _v076_gated_pending_elapsed_us,
		"decision_held_elapsed_us": _v076_decision_held_elapsed_us,
		"save_held_elapsed_us": _candidate_save_held_elapsed_us,
		"save_held_gated_elapsed_us": _candidate_save_held_gated_elapsed_us,
		"total_earned_elapsed_us": _candidate_total_elapsed_us(),
		"pause_transfer_witness": _candidate_pause_transfer_witness.duplicate(true),
		"runtime_phase": str(_runtime_owner.call("phase"))}


func _candidate_result(accepted: bool, reason: String) -> Dictionary:
	return {"accepted": accepted, "reason_code": reason, "scope": SAVE_SCOPE,
		"changes_rules": false, "writes_default_main": false}
