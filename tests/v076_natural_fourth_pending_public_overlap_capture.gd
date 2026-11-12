extends "res://tests/v076_natural_fourth_chapter_capture.gd"

# E-only review candidate. Root owns MCP write/readback and guarded engine runs.
# Preserve the original fourth driver; insert one real GUI Starter/lock while
# the accepted private military reservation and unit are still genuinely live.
# No clock/resource/card injection, direct gameplay call, or manual settlement.
const MilitaryWithdrawalIdentity := preload("res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd")
const ChapterPublicationReady := preload("res://tests/v076_natural_chapter_publication_ready_helper.gd")
const OVERLAP_PRIVATE_DOMAIN := "future.private_direct_action_input"

var _overlap_active := false
var _overlap_validated := false
var _overlap_batch := -1
var _overlap_submission_id := ""
var _overlap_reservation_id := ""
var _overlap_military_card_id := ""
var _overlap_starter_card_id := ""
var _overlap_public_action_id := ""
var _overlap_main_id := 0
var _overlap_match_id := ""
var _overlap_private_dispatch: Dictionary = {}
var _overlap_starter_play: Dictionary = {}
var _overlap_dispatch_snapshot: Dictionary = {}
var _overlap_public_exhausted_snapshot: Dictionary = {}
var _overlap_withdrawn_snapshot: Dictionary = {}
var _overlap_last_sample: Dictionary = {}
var _overlap_samples: Array[Dictionary] = []
var _overlap_discard_events: Array[Dictionary] = []
var _overlap_result: Dictionary = {}
var _overlap_guard_failure := ""


var _overlap_startup_readiness: Array[Dictionary] = []
var _overlap_post_goal_target_readiness: Array[Dictionary] = []


func _loop_set_speed(name: String, multiplier: int) -> bool:
	if name == "PauseButton" and multiplier == 0 and is_instance_valid(_application):
		var loading := _application.get_node_or_null("V075NewGameLoadingOverlay") as Control
		if is_instance_valid(loading) and loading.is_visible_in_tree():
			var context := _loop_pause_context()
			var phase := str(context.get("phase", ""))
			var started := Time.get_ticks_msec()
			var deadline := mini(_deadline_msec, started + mini(_loop_phase_budget_ms, 20000))
			var before := _overlap_loading_readiness_snapshot(loading, phase, deadline)
			var ready := await _loop_wait_first_pause_ready(deadline, context)
			_overlap_startup_readiness.append({
				"before": before,
				"after": _overlap_loading_readiness_snapshot(loading, phase, deadline),
				"wait_msec": Time.get_ticks_msec() - started,
				"ready": is_instance_valid(ready),
			})
			if not is_instance_valid(ready):
				_fail("fourth Pause remained blocked by startup readiness within its existing deadline")
				return false
	return await super._loop_set_speed(name, multiplier)


func _overlap_loading_readiness_snapshot(loading: Control, phase: String, deadline: int) -> Dictionary:
	var present := is_instance_valid(loading)
	return {
		"loader": loading.call("debug_snapshot") if present else {},
		"first_playable_scheduled": loading.get("_first_playable_scheduled") if present else false,
		"stored_first_playable_snapshot": present and not (loading.get("_first_playable_snapshot") as Dictionary).is_empty(),
		"pending_new_game_intent": present and not (loading.get("_pending_new_game_intent") as Dictionary).is_empty(),
		"publication": ChapterPublicationReady.observe(self, phase, deadline),
	}


func _loop_click(control: Control, purpose: String, require_pressed: bool = true, card_id: String = "", target: Dictionary = {}, purchase_source: Dictionary = {}, purchase_receipt_start: int = -1) -> bool:
	var clicked := await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)
	if not clicked or purpose != "normal_facility_target" or str(_chapter_coordinator.get("_status")) != "completed_continuing":
		return clicked
	var before := _overlap_target_readiness_snapshot(card_id, target)
	var batch := _loop_batch()
	var started := Time.get_ticks_msec()
	var deadline := mini(_deadline_msec, started + mini(_loop_phase_budget_ms, 10000))
	# Let the Screen finish publishing the existing target lease before the
	# parent checks Confirm. The parent still owns the gesture and receipt.
	while Time.get_ticks_msec() < deadline:
		if _loop_card_lease(card_id, target, true) and _visible_button("CurrentActionConfirmButton") != null:
			break
		if _loop_phase() != "submission" or _loop_batch() != batch or str(_screen.get("_selected_card_id")) != card_id or not _fourth_runtime_faults.is_empty():
			break
		var held := _screen.get("_v076_facility_target_context") as Dictionary
		if held.is_empty() and not bool(_screen.call("_v076_facility_publication_busy")):
			break
		await process_frame
	_overlap_post_goal_target_readiness.append({
		"before": before,
		"after": _overlap_target_readiness_snapshot(card_id, target),
		"wait_msec": Time.get_ticks_msec() - started,
	})
	return clicked


func _overlap_target_readiness_snapshot(card_id: String, target: Dictionary) -> Dictionary:
	var confirm := _screen.find_child("CurrentActionConfirmButton", true, false) as Button
	var reason := _screen.get("_current_action_reason") as Label
	var publication := _flow.call("projection_publication_snapshot") as Dictionary
	var steps := _screen.call("screen_projection_steps_snapshot") as Dictionary
	return {
		"selected_card_id": str(_screen.get("_selected_card_id")),
		"expected_card_id": card_id,
		"target_slot_id": str(target.get("target_slot_id", "")),
		"held_target": (_screen.get("_v076_facility_target_context") as Dictionary).duplicate(true),
		"publication_busy": bool(_screen.call("_v076_facility_publication_busy")),
		"publication_fault": str(publication.get("fault_reason", "")),
		"screen_input_hold": bool(steps.get("input_hold", false)),
		"resume_scheduled": bool(_screen.get("_v076_facility_target_resume_scheduled")),
		"exact_lease_matches": _loop_card_lease(card_id, target, true),
		"confirm_enabled": is_instance_valid(confirm) and confirm.is_visible_in_tree() and not confirm.disabled,
		"disabled_reason": reason.text if is_instance_valid(reason) else "",
	}


func _chapter_bind_main() -> bool:
	if not super._chapter_bind_main():
		return false
	if not _flow.is_connected("deck_lifecycle_presentation_receipt_ready", _overlap_on_lifecycle):
		_flow.connect("deck_lifecycle_presentation_receipt_ready", _overlap_on_lifecycle)
	return true


func _loop_try_play(batch: int) -> bool:
	var before := _loop_plays.size()
	var attempted := await super._loop_try_play(batch)
	if _overlap_active or _loop_plays.size() <= before:
		return attempted
	var military := _loop_plays.back() as Dictionary
	if str(military.get("domain", "")) != "military" or not bool(military.get("accepted", false)):
		return attempted
	_overlap_active = true
	_overlap_batch = batch
	_overlap_main_id = _application.get_instance_id()
	_overlap_match_id = str(_runtime.get("_match_id"))
	_overlap_military_card_id = str(military.get("card_instance_id", ""))
	_overlap_submission_id = "v076.production.military." + _fourth_active_gui_intent_id
	var private_owner := _flow.get("_v076_private_direct_action_owner") as Node
	if not _chapter_expect(is_instance_valid(private_owner), "overlap uses the real scene-owned private input owner"):
		return false
	_overlap_private_dispatch = ((private_owner.get("_submitted_result_by_id") as Dictionary).get(_overlap_submission_id, {}) as Dictionary).duplicate(true)
	_overlap_reservation_id = str(_overlap_private_dispatch.get("asset_reservation_id", ""))
	_overlap_dispatch_snapshot = _overlap_observe("accepted_military_before_public_gui")
	if not _chapter_expect(bool(_overlap_private_dispatch.get("accepted", false)) and bool(_overlap_dispatch_snapshot.get("private_hold_present", false)) and not bool(_overlap_dispatch_snapshot.get("native_settled", true)) and int(_runtime.get("_playtest_pace_multiplier")) == 0 and str(_runtime.call("phase")) == "submission", "real accepted military is still reserved and unwithdrawn in the paused submission"):
		return false
	var starter_before := _loop_plays.size()
	# The original fourth selector now scores only actual legal free Starters:
	# its military role has already been satisfied by the genuine dispatch.
	for gesture in range(3):
		if not await super._loop_try_play(batch):
			break
		if _loop_plays.size() > starter_before:
			break
	if not _chapter_expect(_loop_plays.size() == starter_before + 1, "pending-private overlap accepts exactly one real additional GUI hand action"):
		return false
	_overlap_starter_play = (_loop_plays.back() as Dictionary).duplicate(true)
	_overlap_starter_card_id = str(_overlap_starter_play.get("card_instance_id", ""))
	var definition := LoopRegistry.definition(str(_overlap_starter_play.get("definition_id", "")))
	if not _chapter_expect(str(_overlap_starter_play.get("domain", "")) == "facility" and int(_overlap_starter_play.get("actual_primary_asset_cost", -1)) == 0 and str(definition.get("origin_class", "")) == "starter_bootstrap", "overlap public action is an existing legal zero-cost Starter"):
		return false
	var actor := str(_runtime.call("local_player_id"))
	for value in (_runtime.get("_queued_by_player") as Dictionary).get(actor, []) as Array:
		var queued := value as Dictionary
		if str(queued.get("card_instance_id", "")) == _overlap_starter_card_id:
			_overlap_public_action_id = str(queued.get("action_id", ""))
	var before_lock := _overlap_observe("starter_gui_accepted_before_lock")
	if not _chapter_expect(not _overlap_public_action_id.is_empty() and bool(before_lock.get("private_hold_present", false)) and not bool(before_lock.get("native_settled", true)), "the nonempty queued Starter overlaps the same still-live military hold"):
		return false
	var receipt_start := _loop_receipts.size()
	var lock := _visible_button("LockButton")
	if lock == null or not await _loop_click(lock, "normal_fourth_pending_private_nonempty_public_lock") or not await _loop_wait_receipt(receipt_start, "submission.lock"):
		_fail("pending-private public overlap could not lock through the real Main GUI")
		return false
	_overlap_observe("actual_nonempty_public_lock_accepted")
	return attempted


func _loop_on_resolution(receipt: Dictionary) -> void:
	super._loop_on_resolution(receipt)
	if _overlap_active and _loop_batch() == _overlap_batch:
		_overlap_observe("actual_public_resolution_signal")


func _overlap_on_lifecycle(receipt: Dictionary) -> void:
	if not _overlap_active or str(receipt.get("event_kind", "")) != "CARD_DISCARD" or not bool(receipt.get("current_player_authorized", false)):
		return
	var id := str(receipt.get("card_instance_id", (receipt.get("card_projection", {}) as Dictionary).get("instance_id", "")))
	if id not in [_overlap_military_card_id, _overlap_starter_card_id]:
		return
	_overlap_discard_events.append({"card_instance_id": id, "receipt_id": receipt.get("receipt_id"), "source_authority_receipt_id": receipt.get("source_authority_receipt_id"), "source_public_receipt_id": receipt.get("source_public_receipt_id"), "receipt_fingerprint": receipt.get("receipt_fingerprint"), "wall_msec": Time.get_ticks_msec() - _started_msec})


func _overlap_snapshot(stage: String) -> Dictionary:
	var kernel := _runtime.get("_v076_time_kernel") as Node
	var private_owner := _flow.get("_v076_private_direct_action_owner") as Node
	if not is_instance_valid(kernel) or not is_instance_valid(private_owner):
		return {"stage": stage, "valid": false}
	var clock := kernel.call("world_phase_snapshot") as Dictionary
	var native := kernel.call("domain_state", OVERLAP_PRIVATE_DOMAIN) as Dictionary
	var entry := (native.get("submission_ledger", {}) as Dictionary).get(_overlap_submission_id, {}) as Dictionary
	var assets := _runtime.get("_asset_state") as Dictionary
	var actor := str(_runtime.call("local_player_id"))
	var local_assets := (assets.get("players", {}) as Dictionary).get(actor, {}) as Dictionary
	var reservations := local_assets.get("reservations", {}) as Dictionary
	var dbg := (_runtime.get("_dbg_by_player") as Dictionary).get(actor) as RefCounted
	var dbg_authority: Dictionary = dbg.call("core_authority_snapshot") if dbg != null else {}
	var journal := (dbg_authority.get("state", {}) as Dictionary).get("receipt_journal", {}) as Dictionary
	var completion_id := "intent.dbg.complete.%s.%d" % [actor, _overlap_batch]
	var track: Variant = _runtime.get("_track_core")
	var track_authority: Dictionary = track.call("core_authority_snapshot") if track != null else {}
	var native_settled := (private_owner.get("_settlement_fingerprint_by_id") as Dictionary).has(_overlap_submission_id)
	var operation_counts := {"reserve_private_direct_action_assets": 0, "commit_private_direct_action_assets": 0, "refresh_assets_after_batch": 0}
	for value in assets.get("receipts", []) as Array:
		var receipt := value as Dictionary
		var operation := str(receipt.get("operation_id", ""))
		if operation == "refresh_assets_after_batch" and str(receipt.get("batch_id", "")) == str(assets.get("batch_id", "")):
			operation_counts[operation] = int(operation_counts[operation]) + 1
		elif operation in ["reserve_private_direct_action_assets", "commit_private_direct_action_assets"] and str(receipt.get("action_id", "")) == _overlap_reservation_id:
			operation_counts[operation] = int(operation_counts[operation]) + 1
	return {"valid": bool(clock.get("valid", false)), "stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec, "batch": _loop_batch(), "owner_phase": str(_runtime.call("phase")), "public_status": str((_runtime.get("_facility_state") as Dictionary).get("status", "")), "asset_status": str(assets.get("status", "")), "G_tick": int(clock.get("current_tick", -1)), "W_tick": int(clock.get("world_tick", -1)), "frozen_tick_total": int(clock.get("frozen_tick_total", -1)), "world_phase": (clock.get("phase", {}) as Dictionary).duplicate(true), "native_phase": str(entry.get("phase", "INTAKE_PENDING")), "native_transition_order": (entry.get("transition_order", []) as Array).duplicate(), "native_execution_count": int(entry.get("execution_count", 0)), "native_settled": native_settled, "private_hold_present": reservations.has(_overlap_reservation_id), "reserved_cost": (reservations.get(_overlap_reservation_id, {}) as Dictionary).duplicate(true), "local_assets": (local_assets.get("assets", {}) as Dictionary).duplicate(true), "asset_operations": operation_counts, "DBG_complete_present": journal.has(completion_id), "DBG_complete_sha256": FourthIdentity.canonical_sha256(journal.get(completion_id, {})), "DBG_withdraw_present": journal.has(MilitaryWithdrawalIdentity.request_id(_overlap_submission_id, actor, _overlap_military_card_id)), "DBG_starter_play_present": journal.has("intent.play." + _overlap_public_action_id), "track_sha256": FourthIdentity.canonical_sha256(track_authority), "maintenance_done_sha256": FourthIdentity.canonical_sha256(_runtime.get("_maintenance_done"))}


func _overlap_observe(stage: String) -> Dictionary:
	var sample := _overlap_snapshot(stage)
	if _overlap_public_exhausted_snapshot.is_empty() and str(sample.get("owner_phase", "")) == "resolving" and str(sample.get("public_status", "")) == "resolved" and bool(sample.get("private_hold_present", false)) and not bool(sample.get("native_settled", true)):
		_overlap_public_exhausted_snapshot = sample.duplicate(true)
	if not _overlap_public_exhausted_snapshot.is_empty() and bool(sample.get("private_hold_present", false)):
		var anchor := _overlap_public_exhausted_snapshot
		var invariants: bool = str(sample.get("owner_phase", "")) == "resolving" and int(sample.get("batch", -1)) == _overlap_batch and not bool(sample.get("DBG_complete_present", true)) and int((sample.get("asset_operations", {}) as Dictionary).get("refresh_assets_after_batch", -1)) == 0 and sample.get("track_sha256") == anchor.get("track_sha256") and sample.get("maintenance_done_sha256") == anchor.get("maintenance_done_sha256") and sample.get("local_assets") == anchor.get("local_assets")
		if not invariants and _overlap_guard_failure.is_empty():
			_overlap_guard_failure = "resolved public batch crossed Asset/DBG/Track/maintenance/submission boundary while actual private military hold remained"
			_fail(_overlap_guard_failure)
	if bool(sample.get("native_settled", false)) and not bool(sample.get("private_hold_present", true)) and _overlap_withdrawn_snapshot.is_empty():
		_overlap_withdrawn_snapshot = sample.duplicate(true)
	var signature := {"owner_phase": sample.get("owner_phase"), "public_status": sample.get("public_status"), "native_phase": sample.get("native_phase"), "native_settled": sample.get("native_settled"), "private_hold_present": sample.get("private_hold_present"), "world_phase_kind": (sample.get("world_phase", {}) as Dictionary).get("kind", ""), "DBG_complete_present": sample.get("DBG_complete_present")}
	if stage != "private_wait_process_frame" or signature != _overlap_last_sample:
		if _overlap_samples.size() < 96:
			_overlap_samples.append(sample.duplicate(true))
		_overlap_last_sample = signature
	return sample


func _fourth_wait_for_private_goal() -> bool:
	var started := Time.get_ticks_usec()
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + clampi(int(_loop_argument("--loop-private-seconds", "120")), 30, 180) * 1000)
	var frame_spans: Array[int] = []
	var maximum_frame := 0
	var long_frames := 0
	var last_frame := Time.get_ticks_usec()
	while Time.get_ticks_msec() < deadline and _failures.is_empty():
		_overlap_observe("private_wait_process_frame")
		var status := str(_chapter_coordinator.get("_status"))
		if status == "completed":
			_fourth_record_private_wait(started, frame_spans, maximum_frame, long_frames, true)
			return _overlap_validate_native_boundary()
		var input_owner := _flow.get("_v076_private_direct_action_owner") as Node
		if is_instance_valid(input_owner) and input_owner.has_method("completed_local_military_chapter_capture_diagnostic"):
			var diagnostic := input_owner.call("completed_local_military_chapter_capture_diagnostic", _overlap_submission_id) as Dictionary
			if not diagnostic.is_empty():
				_fourth_native_capture_diagnostic = diagnostic.duplicate(true)
				if not bool(diagnostic.get("valid", false)):
					_fail("actual overlap military native chapter witness rejected: " + str(diagnostic.get("reason_code", "unknown")))
					return false
		if status == "failed" or not _fourth_runtime_faults.is_empty() or str(_runtime.call("phase")) == "failed":
			_fail("actual Main failed before pending-private/public-overlap withdrawal")
			return false
		await process_frame
		var now := Time.get_ticks_usec()
		var span := now - last_frame
		maximum_frame = maxi(maximum_frame, span)
		long_frames += 1 if span > 100000 else 0
		if frame_spans.size() < 20000:
			frame_spans.append(span)
		last_frame = now
	_fourth_record_private_wait(started, frame_spans, maximum_frame, long_frames, false)
	_overlap_observe("pending_private_overlap_timeout")
	_fail("real pending private military/public batch overlap did not reach native withdrawal within bounded time")
	return false


func _overlap_validate_native_boundary() -> bool:
	var after := _overlap_observe("actual_native_goal_and_original_batch_boundary")
	var completion := ((_chapter_snapshot().get("objective", {}) as Dictionary).get("completion", {}) as Dictionary)
	var witness := completion.get("military_native_witness", {}) as Dictionary
	var consumption := witness.get("asset_consumption", {}) as Dictionary
	var source_count := 0
	# The production public signal deliberately omits private source action IDs.
	# Join the local prebound source against the real native batch journal, not
	# an anonymous public projection, without changing or re-signing either.
	var native_batch := _runtime.get("_facility_state") as Dictionary
	for receipt_variant in native_batch.get("resolution_receipts", []) as Array:
		var receipt := receipt_variant as Dictionary
		if str(receipt.get("action_id", "")) == _overlap_public_action_id:
			source_count += 1
	var starter_discard_count := 0
	for receipt in _overlap_discard_events:
		if str(receipt.get("card_instance_id", "")) == _overlap_starter_card_id:
			starter_discard_count += 1
	var counts := after.get("asset_operations", {}) as Dictionary
	var valid_overlap := _overlap_active and not _overlap_public_exhausted_snapshot.is_empty() and _overlap_guard_failure.is_empty()
	var clock_continued := valid_overlap and int(after.get("G_tick", -1)) > int(_overlap_public_exhausted_snapshot.get("G_tick", -1)) and int(after.get("W_tick", -1)) > int(_overlap_public_exhausted_snapshot.get("W_tick", -1))
	var native_once: bool = str(witness.get("submission_id", "")) == _overlap_submission_id and witness.get("execution_count") == 1 and witness.get("withdrawal_intent_count") == 1 and str(consumption.get("outcome", "")) == "consumed" and bool(after.get("native_settled", false)) and not bool(after.get("private_hold_present", true)) and bool(after.get("DBG_withdraw_present", false)) and int(counts.get("reserve_private_direct_action_assets", -1)) == 1 and int(counts.get("commit_private_direct_action_assets", -1)) == 1
	var public_once: bool = source_count == 1 and starter_discard_count == 1 and bool(after.get("DBG_starter_play_present", false))
	var original_batch_completed: bool = _application.get_instance_id() == _overlap_main_id and str(_runtime.get("_match_id")) == _overlap_match_id and int(after.get("batch", -1)) == _overlap_batch and str(after.get("owner_phase", "")) == "maintenance" and bool(after.get("DBG_complete_present", false)) and int(counts.get("refresh_assets_after_batch", -1)) == 1 and str((after.get("world_phase", {}) as Dictionary).get("kind", "")) == "maintenance"
	_overlap_result = {"same_main_instance_id": _overlap_main_id, "same_match_id": _overlap_match_id, "original_batch": _overlap_batch, "private_submission_id": _overlap_submission_id, "private_reservation_id": _overlap_reservation_id, "military_card_instance_id": _overlap_military_card_id, "starter_card_instance_id": _overlap_starter_card_id, "starter_public_action_id": _overlap_public_action_id, "actual_dispatch": _overlap_private_dispatch, "actual_starter_play": _overlap_starter_play, "pending_public_overlap_observed": valid_overlap, "G_and_W_advanced_after_public_exhaustion": clock_continued, "native_execution_withdrawal_asset_debit_once": native_once, "public_starter_source_and_DBG_discard_once": public_once, "original_batch_maintenance_once_after_hold_release": original_batch_completed, "starter_public_resolution_count": source_count, "starter_owner_private_discard_count": starter_discard_count, "guard_failure": _overlap_guard_failure, "final_authority_snapshot": after}
	if not _chapter_expect(valid_overlap, "actual final public resolution overlaps a still-live private military hold") or not _chapter_expect(clock_continued, "G and W both progress after public exhaustion until native withdrawal") or not _chapter_expect(native_once, "the actual private hold disappears after one native execution/withdrawal and one asset debit") or not _chapter_expect(public_once, "the real Starter source resolves and enters DBG discard exactly once") or not _chapter_expect(original_batch_completed, "the original public batch reaches maintenance once after native hold release"):
		return false
	_overlap_validated = true
	_fourth_batch_count += 1
	_chapter_record("fourth_actual_pending_private_public_overlap_maintenance")
	return true


func _finish() -> void:
	if _finished:
		return
	if _chapter_status == "PASS" and not _overlap_validated:
		_fail("natural overlap driver cannot pass without real pending-private/public-boundary proof")
	if not _capture_root.is_empty():
		var report := {"schema": "V076NaturalFourthPendingPublicOverlapCaptureV1", "status": "PASS" if _chapter_status == "PASS" and _overlap_validated and _failures.is_empty() else "FAIL", "evidence_class": "PRODUCTION_MAIN_PENDING_PRIVATE_NONEMPTY_PUBLIC_OVERLAP_NORMAL_POINTER_AUTOMATION", "base_driver": "res://tests/v076_natural_fourth_chapter_capture.gd", "natural_gameplay_automation": true, "direct_gameplay_command_count": 0, "direct_authority_state_write_count": 0, "clock_resource_card_injection_count": 0, "manual_native_settlement_count": 0, "human_green": false, "production_green": false, "actual_overlap_result": _overlap_result, "startup_readiness": _overlap_startup_readiness, "post_goal_target_readiness": _overlap_post_goal_target_readiness, "actual_dispatch_pending_snapshot": _overlap_dispatch_snapshot, "actual_public_exhausted_with_hold_snapshot": _overlap_public_exhausted_snapshot, "actual_withdrawn_hold_absent_snapshot": _overlap_withdrawn_snapshot, "actual_authority_samples": _overlap_samples, "actual_owner_private_source_discard_events": _overlap_discard_events, "same_world_post_withdrawal_operation": _fourth_post_goal_public_step, "failures": _failures}
		var path := _capture_root.path_join("pending-private-public-overlap-manifest.json")
		if FileAccess.file_exists(path):
			_fail("refusing to overwrite natural overlap manifest")
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("natural overlap manifest cannot be saved to guarded E evidence")
			else:
				output.store_string(JSON.stringify(_json_safe(report)) + "\n")
				output.close()
	print("V076_NATURAL_PRIVATE_PUBLIC_OVERLAP|native_overlap_validated=%s|chapter_status=%s|failures=%d|root=%s" % [_overlap_validated, _chapter_status, _failures.size(), _capture_root])
	await super._finish()
