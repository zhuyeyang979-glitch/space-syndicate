extends "res://tests/v076_natural_combat_publication_ledger_profile.gd"

# Same natural inputs/capture until the existing post-combat check completes.
# The extension uses normal pointer buttons only; no clock/debt/authority writes.
const DEBT_OBSERVATION_MSEC := 30000
const PAUSED_DISPLAY_DEADLINE_MSEC := 15000
const FINAL_MATCH_DEADLINE_MSEC := 180000
var _debt_recovery_report: Dictionary = {}
var _debt_final_receipts: Array[Dictionary] = []


func _verify_post_combat_operation() -> void:
	await super._verify_post_combat_operation()
	if not _failures.is_empty() or not is_instance_valid(_flow):
		return
	var kernel := _flow.get("_v076_kernel") as Node
	if not is_instance_valid(kernel) or not kernel.has_method("presentation_authority_guard_snapshot"):
		_fail("debt recovery requires the actual bound production Kernel")
		return
	var pause := _visible_button("PauseButton")
	var pause_received := await _click_button(pause, "natural_post_capture_pause_for_display_drain")
	var paused_balance_before := _recovery_balance()
	var paused_tick_before := int(kernel.call("current_tick"))
	var paused_clock_before := int(_runtime.get("_clock_msec"))
	var paused_world_before := int((_flow.get("_v076_kernel").get("_world_time") as Dictionary).get("world_tick", -1))
	var drain_deadline := Time.get_ticks_msec() + PAUSED_DISPLAY_DEADLINE_MSEC
	while bool((_flow.call("projection_publication_snapshot") as Dictionary).get("pending", true)) and Time.get_ticks_msec() < drain_deadline:
		await process_frame
	var paused_publication := _flow.call("projection_publication_snapshot") as Dictionary
	var guard_before := kernel.call("presentation_authority_guard_snapshot") as Dictionary
	var owner_before := _recovery_owner_bytes()
	await _frames(12)
	var guard_after := kernel.call("presentation_authority_guard_snapshot") as Dictionary
	var owner_after := _recovery_owner_bytes()
	var paused_balance_after := _recovery_balance()
	var paused_ok: bool = pause_received and int((_flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) == 0 and not bool(paused_publication.get("pending", true)) and int(paused_publication.get("pending_event_count", -1)) == 0 and paused_balance_before == paused_balance_after and int(kernel.call("current_tick")) == paused_tick_before and int(_runtime.get("_clock_msec")) == paused_clock_before and bool(guard_before.get("valid", false)) and guard_before == guard_after and owner_before == owner_after
	_debt_recovery_report["pause"] = {"real_pointer_received": pause_received, "display_fifo_drained": not bool(paused_publication.get("pending", true)), "publication": paused_publication, "balance_before_usec": paused_balance_before, "balance_after_usec": paused_balance_after, "tick_before": paused_tick_before, "tick_after": int(kernel.call("current_tick")), "clock_before": paused_clock_before, "clock_after": int(_runtime.get("_clock_msec")), "world_tick_diagnostic_before": paused_world_before, "guard_before": guard_before, "guard_after": guard_after, "owner_before_sha256": _recovery_hash(owner_before), "owner_after_sha256": _recovery_hash(owner_after), "authority_rng_guard_reads_only_after_pause": true, "passed": paused_ok}
	if not paused_ok:
		_fail("natural pause must drain display while preserving authority, RNG and earned time debt")
		return
	if not _episodes.is_empty():
		var id := str(_episodes.back().get("receipt_id", ""))
		var records := _surface.get("_combat_observatory_windows") as Dictionary
		var previous := records.get(id, {}) as Dictionary
		var panel: Variant = previous.get("panel")
		var stage: Variant = previous.get("attack_stage")
		var closed := bool(_surface.call("close_combat_observatory_window", id))
		await _frames(3)
		var reopened := bool(_surface.call("reopen_combat_observatory_window", id))
		await _frames(3)
		var now := (_surface.get("_combat_observatory_windows") as Dictionary).get(id, {}) as Dictionary
		var window_ok: bool = closed and reopened and is_same(panel, now.get("panel")) and is_same(stage, now.get("attack_stage")) and int(_finish_counts.get(id, 0)) == 1 and _recovery_owner_bytes() == owner_before and _recovery_balance() == paused_balance_after
		_debt_recovery_report["paused_window"] = {"receipt_id": id, "closed": closed, "reopened": reopened, "same_panel_stage": is_same(panel, now.get("panel")) and is_same(stage, now.get("attack_stage")), "finish_count": int(_finish_counts.get(id, 0)), "public_view_controls_on_natural_receipt": true, "passed": window_ok}
		if not window_ok:
			_fail("paused natural window reopen must retain receipt identity and exact-once result")
			return
	var play := _visible_button("Speed1xButton")
	var resumed := await _click_button(play, "natural_post_capture_resume_one_times_for_debt")
	var observation_started := Time.get_ticks_msec()
	var before := _recovery_row(kernel)
	var observed: Array[Dictionary] = [before]
	var next_sample := observation_started + 1000
	var last_nonterminal := before
	while Time.get_ticks_msec() < observation_started + DEBT_OBSERVATION_MSEC:
		await process_frame
		if str(_runtime.get("_phase")) in ["settled", "failed"]:
			break
		if Time.get_ticks_msec() >= next_sample:
			last_nonterminal = _recovery_row(kernel)
			observed.append(last_nonterminal)
			next_sample = Time.get_ticks_msec() + 1000
	var decreased: bool = int(last_nonterminal.get("unsubmitted_elapsed_usec", 0)) < int(before.get("unsubmitted_elapsed_usec", 0))
	var empty_remainder: bool = int(last_nonterminal.get("unsubmitted_elapsed_usec", -1)) >= 0 and int(last_nonterminal.get("unsubmitted_elapsed_usec", -1)) < 50000 and str(last_nonterminal.get("phase", "")) not in ["settled", "failed"]
	var catchup_ok: bool = resumed and (decreased or int(before.get("unsubmitted_elapsed_usec", -1)) < 50000) and empty_remainder
	_debt_recovery_report["resume"] = {"real_pointer_received": resumed, "multiplier": 1, "observation_msec": DEBT_OBSERVATION_MSEC, "before": before, "last_nonterminal": last_nonterminal, "samples": observed, "negative_nonterminal_debt_slope_observed": decreased, "debt_reduced_below_one_tick_without_terminal_clear": empty_remainder, "passed": catchup_ok}
	if not catchup_ok:
		_fail("candidate cannot catch up retained elapsed at one-times speed without terminal debt clear")
		return
	# Only after true catch-up, continue the existing legal normal strategy.
	# This is a whole-match extension, separate from matched episode timing.
	var final_callback := func(receipt: Dictionary) -> void: _debt_final_receipts.append(receipt.duplicate(true))
	_flow.connect("final_settlement_presented", final_callback)
	var final_deadline := Time.get_ticks_msec() + FINAL_MATCH_DEADLINE_MSEC
	var next_drive := Time.get_ticks_msec()
	while str(_runtime.get("_phase")) not in ["settled", "failed"] and Time.get_ticks_msec() < final_deadline:
		await process_frame
		if Time.get_ticks_msec() >= next_drive:
			await _drive_normal_actions()
			next_drive = Time.get_ticks_msec() + 1000
	var terminal: bool = str(_runtime.get("_phase")) == "settled"
	var final_drain_deadline := Time.get_ticks_msec() + PAUSED_DISPLAY_DEADLINE_MSEC
	while bool((_flow.call("projection_publication_snapshot") as Dictionary).get("pending", true)) and Time.get_ticks_msec() < final_drain_deadline:
		await process_frame
	var terminal_guard := kernel.call("presentation_authority_guard_snapshot") as Dictionary
	_debt_recovery_report["final"] = {"phase": str(_runtime.get("_phase")), "settled": terminal, "delivered_settlement_count": _debt_final_receipts.size(), "settlement_receipts": _debt_final_receipts, "publication": _flow.call("projection_publication_snapshot"), "authority_guard": terminal_guard, "owner_authority_sha256": _recovery_hash(_recovery_owner_bytes()), "same_natural_match_after_two_attack_episodes": true, "cross_mode_final_equality_proven": false}
	if not terminal or _debt_final_receipts.size() != 1:
		_fail("whole match must reach one actual terminal settlement after nonterminal catchup")
		return
	await _verify_terminal_menu_recovery()
	_debt_recovery_report["final"]["terminal_menu_recovery"] = _post_operation.duplicate(true)


func _recovery_balance() -> int:
	var elapsed := _flow.call("retained_elapsed_snapshot") as Dictionary
	var publication := _flow.call("projection_publication_snapshot") as Dictionary
	# gated pending is a subset, never count twice.
	return int(elapsed.get("pending_elapsed_us", 0)) + int(elapsed.get("decision_held_elapsed_us", 0)) + int(publication.get("barrier_retained_elapsed_us", 0))


func _recovery_row(kernel: Node) -> Dictionary:
	return {"wall_msec": Time.get_ticks_msec() - _started_msec, "unsubmitted_elapsed_usec": _recovery_balance(), "kernel_tick": int(kernel.call("current_tick")), "clock_msec": int(_runtime.get("_clock_msec")), "phase": str(_runtime.get("_phase")), "publication": _flow.call("projection_publication_snapshot"), "elapsed": _flow.call("retained_elapsed_snapshot")}


func _recovery_hash(bytes: PackedByteArray) -> String:
	var hashing := HashingContext.new()
	if hashing.start(HashingContext.HASH_SHA256) != OK or hashing.update(bytes) != OK:
		return ""
	return hashing.finish().hex_encode()

func _recovery_owner_bytes() -> PackedByteArray:
	var dbg := {}
	for actor in (_runtime.get("_dbg_by_player") as Dictionary).keys():
		dbg[actor] = ((_runtime.get("_dbg_by_player") as Dictionary)[actor] as RefCounted).call("core_authority_snapshot")
	var track := _runtime.get("_track_core") as RefCounted
	return var_to_bytes({"map": _runtime.get("_map_genesis_receipt"), "sun": _runtime.get("_current_sun_direction"), "asset": _runtime.get("_asset_state"), "facility": _runtime.get("_facility_state"), "solar": _runtime.get("_solar_state"), "region_sunlit": _runtime.get("_region_sunlit"), "batch": _runtime.get("_batch_number"), "queued": _runtime.get("_queued_by_player"), "locks": _runtime.get("_locked_by_player"), "track": track.get("_state"), "dbg": dbg, "clock": _runtime.get("_clock_msec")})


func _finish() -> void:
	if _finished:
		return
	# Read bounded stage counters only after attack and recovery timing is complete.
	if not _capture_root.is_empty() and is_instance_valid(_runtime) and _runtime.has_method("v076_consume_stage_performance_snapshot"):
		_write_json_evidence("%s/natural-consume-stages.json" % _capture_root, {
			"schema": "V076PostTimingConsumeStagesV1",
			"observation_after_attack_and_recovery_measurements": true,
			"capture_inputs_changed": false,
			"authority_writes": 0,
			"stages": _runtime.call("v076_consume_stage_performance_snapshot"),
		})
	if not _capture_root.is_empty():
		_debt_recovery_report["scope"] = "natural_same_inputs_until_post_capture_then_real_pointer_pause_resume_and_legal_whole_match"
		_debt_recovery_report["pixel_readback_count"] = 0
		_debt_recovery_report["authority_debt_clock_writes"] = 0
		_debt_recovery_report["capture_inputs_changed"] = false
		_debt_recovery_report["status"] = "PASS" if _failures.is_empty() else "FAIL"
		_write_json_evidence("%s/natural-debt-recovery.json" % _capture_root, _debt_recovery_report)
	await super._finish()