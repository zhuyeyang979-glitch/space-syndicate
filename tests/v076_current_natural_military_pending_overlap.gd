extends "res://tests/v076_current_natural_military_window_slice.gd"

# Current SourceMain, inherited real purchase/draw/payment/GUI route.
# This test only reads authority; every action uses normal Godot GUI input.
const OverlapIdentity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const OverlapWithdrawal := preload("res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd")
const OverlapDbg := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const OVERLAP_DOMAIN := "future.private_direct_action_input"

var _overlap_active := false
var _overlap_batch := -1
var _overlap_asset_batch_id := ""
var _overlap_submission_id := ""
var _overlap_reservation_id := ""
var _overlap_military_id := ""
var _overlap_starter_id := ""
var _overlap_action_id := ""
var _overlap_main_id := 0
var _overlap_match_id := ""
var _overlap_runtime_id := 0
var _overlap_flow_id := 0
var _overlap_kernel_id := 0
var _overlap_dispatch: Dictionary = {}
var _overlap_samples: Array[Dictionary] = []
var _overlap_signature := ""
var _overlap_anchor: Dictionary = {}
var _overlap_original_result: Dictionary = {}
var _overlap_next_result: Dictionary = {}
var _overlap_discard_events: Array[Dictionary] = []
var _overlap_guard_failure := ""
var _overlap_locked := false
var _overlap_original_complete_snapshot: Dictionary = {}
var _overlap_source_receipts: Dictionary = {}
var _overlap_next_active := false
var _overlap_next_action_id := ""
var _overlap_next_card_id := ""
var _overlap_next_batch := -1

func _run() -> void:
	process_frame.connect(_overlap_poll)
	await super._run()

func _loop_try_play(batch: int) -> bool:
	var before := _loop_plays.size()
	var attempted := await super._loop_try_play(batch)
	if _overlap_active or _loop_plays.size() <= before:
		return attempted
	var play := _loop_plays.back() as Dictionary
	if str(play.get("domain", "")) != "military" or not bool(play.get("accepted", false)):
		return attempted
	_overlap_active = true
	_overlap_batch = batch
	_overlap_main_id = _application.get_instance_id()
	_overlap_match_id = str(_runtime.get("_match_id"))
	_loop_first_match_id = _overlap_match_id
	_overlap_runtime_id = _runtime.get_instance_id()
	_overlap_flow_id = _flow.get_instance_id()
	_overlap_kernel_id = (_runtime.get("_v076_time_kernel") as Node).get_instance_id()
	_overlap_asset_batch_id = str((_runtime.get("_asset_state") as Dictionary).get("batch_id", ""))
	_overlap_military_id = str(play.get("card_instance_id", ""))
	# The already accepted card may remain briefly in the paused UI projection.
	# Test decision bookkeeping avoids re-selecting this spent source; no authority write.
	_loop_attempts["play:%d:%s" % [batch, _overlap_military_id]] = 2
	for ack in _battle_private:
		if str(ack.get("reason_code", "")) == "v076_production_military_direct_action_submitted":
			_overlap_submission_id = "v076.production.military." + str(ack.get("receipt_id", ""))
	var owner := _flow.get("_v076_private_direct_action_owner") as Node
	if not is_instance_valid(owner) or _overlap_submission_id.is_empty():
		_fail("overlap could not bind the actual accepted private military request")
		return attempted
	_overlap_dispatch = ((owner.get("_submitted_result_by_id") as Dictionary).get(_overlap_submission_id, {}) as Dictionary).duplicate(true)
	_overlap_reservation_id = str(_overlap_dispatch.get("asset_reservation_id", ""))
	if not _flow.is_connected("deck_lifecycle_presentation_receipt_ready", _overlap_on_lifecycle):
		_flow.connect("deck_lifecycle_presentation_receipt_ready", _overlap_on_lifecycle)
	var pending := _overlap_capture("military_accepted_while_paused")
	if not bool(pending.get("private_hold_present", false)) or bool(pending.get("native_settled", true)) or _loop_phase() != "submission" or int(_runtime.get("_playtest_pace_multiplier")) != 0:
		_fail("legal overlap precondition absent: accepted military must be pending in paused submission")
		return attempted
	var public_before := _loop_plays.size()
	for _gesture in range(3):
		if not await super._loop_try_play(batch) or _loop_plays.size() > public_before:
			break
	if _loop_plays.size() != public_before + 1:
		_fail("pending military had no additional legal public hand action")
		return attempted
	var starter := _loop_plays.back() as Dictionary
	var definition := LoopRegistry.definition(str(starter.get("definition_id", "")))
	if str(starter.get("domain", "")) != "facility" or int(starter.get("actual_primary_asset_cost", -1)) != 0 or str(definition.get("origin_class", "")) != "starter_bootstrap":
		_fail("overlap route did not choose an existing legal zero-cost Starter")
		return attempted
	_overlap_starter_id = str(starter.get("card_instance_id", ""))
	_overlap_action_id = _overlap_queued_action(_overlap_starter_id)
	var queued := _overlap_capture("starter_queued_while_military_pending")
	if _overlap_action_id.is_empty() or not bool(queued.get("private_hold_present", false)) or bool(queued.get("native_settled", true)):
		_fail("genuine queued Starter did not overlap the original private military hold")
		return attempted
	var lock := _visible_button("LockButton")
	var receipt_start := _loop_receipts.size()
	if lock == null or not await _loop_click(lock, "normal_current_pending_private_nonempty_public_lock") or not await _loop_wait_receipt(receipt_start, "submission.lock"):
		_fail("actual public Lock was unavailable or rejected while military was pending")
		return attempted
	_overlap_locked = true
	_overlap_capture("real_nonempty_public_lock_accepted")
	return attempted

func _overlap_queued_action(card_id: String) -> String:
	var actor := str(_runtime.call("local_player_id"))
	for value in (_runtime.get("_queued_by_player") as Dictionary).get(actor, []) as Array:
		var queued := value as Dictionary
		if str(queued.get("card_instance_id", "")) == card_id:
			return str(queued.get("action_id", ""))
	return ""

func _overlap_poll() -> void:
	if not _overlap_active or _overlap_next_active or _finished or not is_instance_valid(_runtime):
		return
	var assets := _runtime.get("_asset_state") as Dictionary
	var actor := str(_runtime.call("local_player_id"))
	var local := (assets.get("players", {}) as Dictionary).get(actor, {}) as Dictionary
	var owner := _flow.get("_v076_private_direct_action_owner") as Node
	var signature := JSON.stringify([_loop_batch(), _runtime.call("phase"), (_runtime.get("_facility_state") as Dictionary).get("status"), (local.get("reservations", {}) as Dictionary).has(_overlap_reservation_id), (owner.get("_settlement_fingerprint_by_id") as Dictionary).has(_overlap_submission_id)])
	if signature != _overlap_signature:
		_overlap_signature = signature
		_overlap_capture("material_state_transition")

func _loop_on_resolution(receipt: Dictionary) -> void:
	super._loop_on_resolution(receipt)
	if _overlap_active and not _overlap_next_active:
		_overlap_capture("real_public_resolution_signal")

func _battle_owner_receipt(receipt: Dictionary) -> void:
	super._battle_owner_receipt(receipt)
	if _overlap_active and not _overlap_next_active:
		_overlap_capture("real_owner_private_ack")

func _overlap_on_lifecycle(receipt: Dictionary) -> void:
	if str(receipt.get("event_kind", "")) != "CARD_DISCARD" or not bool(receipt.get("current_player_authorized", false)):
		return
	var id := str(receipt.get("card_instance_id", (receipt.get("card_projection", {}) as Dictionary).get("instance_id", "")))
	if id in [_overlap_military_id, _overlap_starter_id, _overlap_next_card_id]:
		_overlap_discard_events.append({"card_instance_id": id, "receipt_id": receipt.get("receipt_id"), "source_authority_receipt_id": receipt.get("source_authority_receipt_id"), "wall_msec": Time.get_ticks_msec() - _started_msec})

func _overlap_capture(stage: String) -> Dictionary:
	var kernel := _runtime.get("_v076_time_kernel") as Node
	var owner := _flow.get("_v076_private_direct_action_owner") as Node
	var actor := str(_runtime.call("local_player_id"))
	var assets := _runtime.get("_asset_state") as Dictionary
	var local := (assets.get("players", {}) as Dictionary).get(actor, {}) as Dictionary
	var clock := kernel.call("world_phase_snapshot") as Dictionary
	var native := kernel.call("domain_state", OVERLAP_DOMAIN) as Dictionary
	var entry := (native.get("submission_ledger", {}) as Dictionary).get(_overlap_submission_id, {}) as Dictionary
	var dbg := (_runtime.get("_dbg_by_player") as Dictionary).get(actor) as RefCounted
	var dbg_state := dbg.call("core_authority_snapshot") as Dictionary
	var journal := (dbg_state.get("state", {}) as Dictionary).get("receipt_journal", {}) as Dictionary
	var track: Variant = _runtime.get("_track_core")
	var track_state: Dictionary = track.call("core_authority_snapshot") if track != null else {}
	var counts := {"reserve_private_direct_action_assets": 0, "commit_private_direct_action_assets": 0, "refresh_assets_after_batch": 0}
	for value in assets.get("receipts", []) as Array:
		var receipt := value as Dictionary
		var operation := str(receipt.get("operation_id", ""))
		if operation == "refresh_assets_after_batch" and str(receipt.get("batch_id", "")) == _overlap_asset_batch_id:
			counts[operation] = int(counts[operation]) + 1
		elif operation in ["reserve_private_direct_action_assets", "commit_private_direct_action_assets"] and str(receipt.get("action_id", "")) == _overlap_reservation_id:
			counts[operation] = int(counts[operation]) + 1
	var source_count := _overlap_resolution_count(_overlap_action_id)
	if _loop_batch() == _overlap_batch and not _overlap_action_id.is_empty():
		for value in (_runtime.get("_facility_state") as Dictionary).get("resolution_receipts", []) as Array:
			var receipt := value as Dictionary
			if str(receipt.get("action_id", "")) == _overlap_action_id:
				_overlap_source_receipts[str(receipt.get("receipt_id", receipt.get("action_id", "")))] = receipt.duplicate(true)
	var withdrawal := (journal.get(OverlapWithdrawal.request_id(_overlap_submission_id, actor, _overlap_military_id), {}) as Dictionary).duplicate(true)
	var starter_receipt := (journal.get("intent.play." + _overlap_action_id, {}) as Dictionary).duplicate(true)
	var sample := {"stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec, "batch": _loop_batch(), "owner_phase": str(_runtime.call("phase")), "public_status": str((_runtime.get("_facility_state") as Dictionary).get("status", "")), "asset_status": assets.get("status"), "G_tick": clock.get("current_tick"), "W_tick": clock.get("world_tick"), "world_phase": (clock.get("phase", {}) as Dictionary).duplicate(true), "native_phase": entry.get("phase", "INTAKE_PENDING"), "native_transition_order": (entry.get("transition_order", []) as Array).duplicate(), "native_execution_count": entry.get("execution_count", 0), "native_settled": (owner.get("_settlement_fingerprint_by_id") as Dictionary).has(_overlap_submission_id), "private_hold_present": (local.get("reservations", {}) as Dictionary).has(_overlap_reservation_id), "asset_operations": counts, "local_assets": (local.get("assets", {}) as Dictionary).duplicate(true), "DBG_complete_present": journal.has("intent.dbg.complete.%s.%d" % [actor, _overlap_batch]), "DBG_withdraw_present": journal.has(OverlapWithdrawal.request_id(_overlap_submission_id, actor, _overlap_military_id)), "DBG_starter_play_present": journal.has("intent.play." + _overlap_action_id), "track_sha256": OverlapIdentity.canonical_sha256(track_state), "maintenance_done_sha256": OverlapIdentity.canonical_sha256(_runtime.get("_maintenance_done"))}
	sample["starter_source_resolution_count_current"] = source_count
	sample["starter_source_receipts_seen"] = _overlap_source_receipts.duplicate(true)
	sample["military_DBG_withdrawal_receipt"] = withdrawal
	sample["starter_DBG_resolution_receipt"] = starter_receipt
	sample["duplicate_commit_count"] = int(_runtime.get("_facility_effect_duplicate_commit_count"))
	sample["identity_collision_count"] = int(_runtime.get("_facility_effect_identity_collision_count"))
	if _loop_batch() == _overlap_batch and str(sample["owner_phase"]) == "maintenance" and bool(sample["native_settled"]) and not bool(sample["private_hold_present"]):
		_overlap_original_complete_snapshot = sample.duplicate(true)
	if _overlap_anchor.is_empty() and str(sample["owner_phase"]) == "resolving" and str(sample["public_status"]) == "resolved" and bool(sample["private_hold_present"]) and not bool(sample["native_settled"]):
		_overlap_anchor = sample.duplicate(true)
	if not _overlap_anchor.is_empty() and bool(sample["private_hold_present"]):
		var stable: bool = str(sample["owner_phase"]) == "resolving" and int(sample["batch"]) == _overlap_batch and not bool(sample["DBG_complete_present"]) and int(counts["refresh_assets_after_batch"]) == 0 and sample["local_assets"] == _overlap_anchor["local_assets"] and sample["track_sha256"] == _overlap_anchor["track_sha256"] and sample["maintenance_done_sha256"] == _overlap_anchor["maintenance_done_sha256"]
		if not stable and _overlap_guard_failure.is_empty():
			_overlap_guard_failure = "Asset/DBG/Track/maintenance boundary advanced before the real pending private military hold was released"
			_fail(_overlap_guard_failure)
	if _overlap_samples.size() < 96:
		_overlap_samples.append(sample.duplicate(true))
	return sample

func _overlap_resolution_count(action_id: String) -> int:
	var count := 0
	for value in (_runtime.get("_facility_state") as Dictionary).get("resolution_receipts", []) as Array:
		if str((value as Dictionary).get("action_id", "")) == action_id:
			count += 1
	return count

func _overlap_discard_count(card_id: String) -> int:
	var count := 0
	for event in _overlap_discard_events:
		if str(event.get("card_instance_id", "")) == card_id:
			count += 1
	return count

func _battle_verify_recovery() -> void:
	if not _overlap_locked:
		_fail("current overlap original public batch was not genuinely locked")
		return
	if not await _loop_wait_batch_resolved(_overlap_batch):
		return
	_overlap_capture("after_animation_and_window_operations")
	var after := _overlap_original_complete_snapshot.duplicate(true)
	if after.is_empty():
		_fail("original batch completion event snapshot was not captured")
		return
	var counts := after["asset_operations"] as Dictionary
	var original_source_count := (_overlap_source_receipts as Dictionary).size()
	var original_once: bool = original_source_count == 1 and int(after["starter_source_resolution_count_current"]) == 1 and _overlap_discard_count(_overlap_starter_id) == 1 and bool(after["DBG_starter_play_present"]) and bool(after["DBG_complete_present"]) and int(counts["refresh_assets_after_batch"]) == 1
	var withdrawal := after.get("military_DBG_withdrawal_receipt", {}) as Dictionary
	var dbg_discard_once: bool = OverlapDbg.validate_receipt(withdrawal).is_empty() and withdrawal.get("action_kind") == OverlapDbg.ACTION_PLAY_CARD and withdrawal.get("request_id") == OverlapWithdrawal.request_id(_overlap_submission_id, str(_runtime.call("local_player_id")), _overlap_military_id) and bool(withdrawal.get("success", false)) and str(withdrawal.get("destination_zone", "")) == "discard" and (withdrawal.get("changed_instance_ids", []) as Array) == [_overlap_military_id]
	var private_once: bool = dbg_discard_once and bool(after["native_settled"]) and not bool(after["private_hold_present"]) and int(after["native_execution_count"]) == 1 and bool(after["DBG_withdraw_present"]) and int(counts["reserve_private_direct_action_assets"]) == 1 and int(counts["commit_private_direct_action_assets"]) == 1 and int(_finish_counts.get(_battle_receipt, 0)) == 1
	_overlap_original_result = {"pending_public_exhaustion_observed": not _overlap_anchor.is_empty(), "private_native_withdrawal_debit_DBG_discard_animation_once": private_once, "original_public_starter_resolution_discard_refresh_DBG_once": original_once, "starter_resolution_count": original_source_count, "starter_discard_count": _overlap_discard_count(_overlap_starter_id), "military_DBG_discard_once": dbg_discard_once, "military_discard_UI_event_count": _overlap_discard_count(_overlap_military_id), "actual_final_snapshot": after, "guard_failure": _overlap_guard_failure}
	if not private_once or not original_once or int(after["duplicate_commit_count"]) != 0 or int(after["identity_collision_count"]) != 0:
		_fail("current original overlapping batch failed exact-once native/public completion checks")
	_overlap_next_active = true
	if not await _loop_set_speed("Speed4xButton", 4) or not await _loop_wait_for_submission() or _loop_phase() != "submission":
		_fail("original batch did not return to the next legal submission window")
		return
	if not await _battle_wait_pause_ready() or not await _loop_set_speed("PauseButton", 0):
		_fail("next real submission Pause control was unavailable")
		return
	_overlap_next_batch = _loop_batch()
	var before := _loop_plays.size()
	await super._battle_verify_recovery()
	if _loop_plays.size() != before + 1:
		return
	var play := _loop_plays.back() as Dictionary
	_overlap_next_card_id = str(play.get("card_instance_id", ""))
	_overlap_next_action_id = _overlap_queued_action(_overlap_next_card_id)
	var receipt_start := _loop_receipts.size()
	var lock := _visible_button("LockButton")
	if _overlap_next_action_id.is_empty() or lock == null or not await _loop_click(lock, "normal_post_overlap_next_nonempty_public_lock") or not await _loop_wait_receipt(receipt_start, "submission.lock"):
		_fail("post-overlap next nonempty public batch Lock was not accepted")
		return
	await _loop_set_speed("Speed4xButton", 4)
	if not await _loop_wait_batch_resolved(_overlap_next_batch):
		return
	var next_source_count := _overlap_resolution_count(_overlap_next_action_id)
	var next_discard_count := _overlap_discard_count(_overlap_next_card_id)
	var same_world: bool = _application.get_instance_id() == _overlap_main_id and str(_runtime.get("_match_id")) == _overlap_match_id
	var next_phase := _loop_phase()
	_overlap_next_result = {"batch": _overlap_next_batch, "card_instance_id": _overlap_next_card_id, "action_id": _overlap_next_action_id, "starter": play, "resolution_count": next_source_count, "discard_count": next_discard_count, "same_world": same_world, "phase_after_resolution": next_phase, "full_public_batch_resolved": next_phase in ["maintenance", "settled"], "animation_finish_count": int(_finish_counts.get(_battle_receipt, 0))}
	if not same_world or _overlap_next_batch <= _overlap_batch or _overlap_next_action_id.is_empty() or next_source_count != 1 or next_discard_count != 1 or next_phase not in ["maintenance", "settled"] or int(_finish_counts.get(_battle_receipt, 0)) != 1:
		_fail("post-overlap next public batch did not completely settle once in the same world")
	if not await _loop_wait_for_submission():
		_fail("post-overlap next full batch could not leave maintenance normally")
		return
	if _loop_phase() == "submission" and _loop_batch() > _overlap_next_batch:
		_overlap_next_result["returned_to_actionable_submission"] = true
		_overlap_next_result["returned_batch"] = _loop_batch()
		await _loop_set_speed("PauseButton", 0)
		_battle_mark("post_overlap_next_full_batch_and_action_window")
	elif _loop_phase() == "settled":
		# A genuine full-round victory ends this match. Never force a fifth batch.
		var settlement: Dictionary = _loop_settlements.back().duplicate(true) if not _loop_settlements.is_empty() else {}
		_overlap_next_result["terminal_settlement"] = settlement
		_overlap_next_result["terminal_settlement_event_count"] = _loop_settlements.size()
		if _loop_settlements.size() != 1 or int(settlement.get("batch_count", -1)) != _overlap_next_batch or int(settlement.get("settlement_count", -1)) != 1 or int(settlement.get("presentation_count", -1)) != 1 or int(settlement.get("public_log_count", -1)) != 1 or str(settlement.get("winner_player_id", "")).is_empty():
			_fail("post-overlap natural terminal settlement was not uniquely bound to the completed fourth batch")
			return
		# Inherited helper waits for the real protected Settlement modal, acknowledges
		# it through GUI, returns to the real lobby and starts a fresh normal Main.
		if not await _loop_start_next_game():
			return
		var new_match_id := str((_screen.get("_v075_snapshot") as Dictionary).get("match_id", ""))
		var new_kernel := _runtime.get("_v076_time_kernel") as Node
		var new_native := new_kernel.call("domain_state", OVERLAP_DOMAIN) as Dictionary
		var new_owner := _flow.get("_v076_private_direct_action_owner") as Node
		var actor := str(_runtime.call("local_player_id"))
		var new_dbg := (_runtime.get("_dbg_by_player") as Dictionary).get(actor) as RefCounted
		var new_dbg_authority := new_dbg.call("core_authority_snapshot") as Dictionary
		var new_journal := (new_dbg_authority.get("state", {}) as Dictionary).get("receipt_journal", {}) as Dictionary
		var old_withdrawal_id := OverlapWithdrawal.request_id(_overlap_submission_id, actor, _overlap_military_id)
		var cleared: bool = not (new_native.get("submission_ledger", {}) as Dictionary).has(_overlap_submission_id) and not (new_owner.get("_settlement_fingerprint_by_id") as Dictionary).has(_overlap_submission_id) and not new_journal.has(old_withdrawal_id)
		var fresh: bool = _application.get_instance_id() != _overlap_main_id and _runtime.get_instance_id() != _overlap_runtime_id and _flow.get_instance_id() != _overlap_flow_id and new_kernel.get_instance_id() != _overlap_kernel_id and _loop_batch() == 1
		_overlap_next_result["fresh_runtime_identity"] = {"old_main": _overlap_main_id, "new_main": _application.get_instance_id(), "old_runtime": _overlap_runtime_id, "new_runtime": _runtime.get_instance_id(), "old_flow": _overlap_flow_id, "new_flow": _flow.get_instance_id(), "old_kernel": _overlap_kernel_id, "new_kernel": new_kernel.get_instance_id(), "initial_batch": _loop_batch(), "old_military_native_settlement_and_DBG_journal_cleared": cleared, "textual_match_id_policy": "same-seed IDs may repeat in a fresh Main; runtime and mission authority namespaces must be new"}
		if _loop_phase() != "submission" or new_match_id.is_empty() or not fresh or not cleared:
			_fail("normal post-terminal New Run did not create fresh actionable authority with the old mission cleared")
			return
		_overlap_next_result["returned_to_new_game_submission"] = true
		_overlap_next_result["new_run"] = _loop_next_game.duplicate(true)
		_overlap_next_result["original_match_id"] = _overlap_match_id
		_overlap_next_result["recovery_kind"] = "real_terminal_modal_then_normal_menu_new_run"
		await _loop_set_speed("PauseButton", 0)
	else:
		_fail("next full batch ended without a valid submission or genuine terminal recovery")

func _finish() -> void:
	if _finished:
		return
	if process_frame.is_connected(_overlap_poll):
		process_frame.disconnect(_overlap_poll)
	var boundary_covered: bool = not _overlap_anchor.is_empty() and _overlap_guard_failure.is_empty()
	var next_complete: bool = bool(_overlap_next_result.get("full_public_batch_resolved", false)) and (bool(_overlap_next_result.get("returned_to_actionable_submission", false)) or bool(_overlap_next_result.get("returned_to_new_game_submission", false)))
	var status := "PASS" if _failures.is_empty() and boundary_covered and next_complete else "INCOMPLETE" if _failures.is_empty() else "FAIL"
	var report := {"schema": "V076CurrentNaturalMilitaryPendingOverlapV1", "status": status, "scope": "one current-source legal private military/public Starter overlap plus same-world next nonempty public batch completion", "main_scene": MAIN_SCENE, "viewport": str(root.size), "normal_ui_configuration": _normal_configuration, "actual_dispatch": _overlap_dispatch, "original_batch": _overlap_batch, "private_submission_id": _overlap_submission_id, "private_reservation_id": _overlap_reservation_id, "public_action_id": _overlap_action_id, "actual_public_exhausted_with_hold": _overlap_anchor, "actual_authority_samples": _overlap_samples, "source_resolution_receipts": _overlap_source_receipts, "original_batch_result": _overlap_original_result, "next_full_public_batch_result": _overlap_next_result, "owner_private_discard_events": _overlap_discard_events, "failures": _failures, "coverage_precondition": "real accepted military still held after genuine nonempty public batch exhaustion; if military completed first this boundary is NOT observed", "direct_gameplay_command_count": 0, "authority_state_write_count": 0, "resource_card_clock_injection_count": 0, "manual_native_settlement_count": 0, "system_input_count": 0, "performance_acceptance": false, "human_green": false, "visual_animation_acceptance": false, "driver_source_sha256": (get_script() as Script).source_code.sha256_text().to_upper()}
	if not _capture_root.is_empty():
		_write_json_evidence(_capture_root + "/current-pending-overlap.json", report)
	print("V076_CURRENT_PENDING_OVERLAP|status=%s|boundary_observed=%s|next_full_batch=%s|errors=%d" % [status, boundary_covered, next_complete, _failures.size()])
	await super._finish()