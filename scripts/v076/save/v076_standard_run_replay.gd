extends RefCounted
## Standard slots replay accepted gameplay through the same authority that created it.
## Private domain hashes only compare state. They are never projected into a player view.
const Archive := preload("res://scripts/v076/save/v076_standard_run_archive.gd")
const CLOCK_FIELDS := {"pending": "_v076_pending_elapsed_us", "gated": "_v076_gated_pending_elapsed_us",
	"held": "_v076_decision_held_elapsed_us", "projection": "_v076_projection_barrier_elapsed_us"}
var genesis: Dictionary = {}
var actions: Array = []
var start_cursor := 0
var restore_trade_id := ""
var restoring := false
# Only the current local replay target is exposed to the loading screen.
# It is never serialized and contains no actions, receipts or match state.
var restore_target_tick := -1
var unavailable := ""
var _replayed_outcome: Dictionary = {}
# Private, opt-in timings from the last successful restore; excluded from the save and receipts.
var last_restore_timing_us: Dictionary = {}

func observe_issue(tick: int, cursor: int) -> void:
	if not restoring and not genesis.is_empty():
		if actions.size() < Archive.MAX_ACTIONS:
			actions.append({"tick": tick, "issued": cursor})
		else:
			unavailable = "standard_save_history_limit"

func observe(flow: Node, intent: Dictionary, tick: int, result: Dictionary, issued_before_apply: int) -> void:
	var accepted := bool(result.get("accepted", result.get("success", false)))
	if restoring:
		_replayed_outcome = {"accepted": accepted, "reason": str(result.get("reason_code", ""))}
		return
	var kind: String = intent.intent_kind
	if kind == "new_game.start" and result.get("accepted") == true:
		genesis.clear()
		actions.clear()
		unavailable = ""
		var owner = flow.get("_runtime_owner")
		if str(owner.get("_v076_commodity_session")).begins_with("standard.placement.") and owner.get("_v076_chapter_start_contract").is_empty():
			genesis = intent.duplicate(true)
			start_cursor = issued_before_apply
	elif not genesis.is_empty() and kind in Archive.ACTIONS:
		if actions.size() >= Archive.MAX_ACTIONS:
			unavailable = "standard_save_history_limit"
		else:
			actions.append({"tick": tick, "intent": intent.duplicate(true),
				"accepted": accepted, "reason": str(result.get("reason_code", ""))})
	elif not genesis.is_empty() and kind in ["sample.accelerate", "ui.pacing.fast_forward_next_decision"]:
		unavailable = "standard_save_unsupported_pacing"

func capture(flow: Node, view: Variant = {}) -> Dictionary:
	if genesis.is_empty() or not unavailable.is_empty() or restoring:
		return {"accepted": false, "reason_code": unavailable if not unavailable.is_empty() else "standard_game_required"}
	# The manual continuation publishes its final maintenance receipt asynchronously.
	# Its journal cannot reconstruct that boundary in a later process.
	if flow.get("_v076_manual_macro_enabled") == true:
		return {"accepted": false, "reason_code": "standard_save_manual_continuation"}
	if not _quiet(flow):
		return {"accepted": false, "reason_code": "standard_save_publication_pending"}
	var kernel = flow.get("_v076_kernel")
	var owner = flow.get("_runtime_owner")
	if owner.phase() != "submission":
		return {"accepted": false, "reason_code": "standard_save_submission_required"}
	var clock: Dictionary = {"remainder": kernel.get("_elapsed_remainder_us")}
	for key: String in CLOCK_FIELDS:
		clock[key] = flow.get(CLOCK_FIELDS[key])
	var record := {"schema": "v075.standard_run.replay.v1", "genesis": genesis.duplicate(true),
		"trade_id": str(owner.get("_v076_commodity_session")).trim_prefix("standard.placement."),
		"actions": actions.duplicate(true), "tick": kernel.current_tick(), "clock": clock,
		"cursors": {"boot_intent":start_cursor, "session": flow.get("_session_sequence"), "match": owner.get("_match_sequence"), "intent": flow.get("_intent_sequence")},
		"witness": witness(flow)}
	if view is Dictionary and not view.is_empty():
		if not Archive.valid_view(view):
			return {"accepted":false, "reason_code":"standard_save_view_invalid"}
		record["view"] = view.duplicate(true)
	if record.witness.is_empty():
		return {"accepted": false, "reason_code": "standard_save_unstable_domain"}
	return Archive.save_run(record)

func _quiet(flow: Node) -> bool:
	return not flow.call("_v076_projection_barrier_active") and int(flow.get("_v076_ai_pending_tick")) == 0 \
		and not flow.get("_v076_manual_macro_active") and flow.get("_v076_ai_buffered_inputs").is_empty() \
		and str(flow.get("_v076_ai_pending_fault")).is_empty() and str(flow.get("_v076_projection_barrier_fault")).is_empty()

static func _digest(value: Variant) -> String:
	return JSON.stringify(value, "", true, true).sha256_text()

func witness(flow: Node) -> Dictionary:
	var owner = flow.get("_runtime_owner")
	var placement = owner.get("_v076_commodity_core")
	if placement == null or not str(owner.get("_v076_commodity_session")).begins_with("standard.placement."):
		return {}
	var track: Dictionary = owner.get("_track_core").save_state_v1()
	if track.is_empty():
		return {}
	var hands := {}
	var wallets := {}
	for actor: String in owner.get("_player_ids"):
		var deck: Dictionary = owner.get("_dbg_by_player")[actor].to_save_state()
		if deck.is_empty():
			return {}
		hands[actor] = deck.get("state_fingerprint", "")
		if str(hands[actor]).is_empty():
			return {}
		wallets[actor] = owner.get("_cash_by_player")[actor].capture_checkpoint_v1()
	var timeline := {}
	for key: String in ["_match_id", "_phase", "_batch_number", "_clock_msec", "_submission_deadline_msec",
			"_queued_by_player", "_locked_by_player", "_hidden_order", "_public_history", "_region_sunlit",
			"_ai_submission_started", "_public_progress_points", "_final_settlement",
			"_submission_identity_sequence", "_victory_qualification_latched", "_solar_state",
			"_v075_acquisition_opportunities", "_v075_acquisition_last_combat_opportunity",
			"_v075_acquisition_facility_count", "_v075_acquisition_monster_count",
			"_v075_acquisition_military_count", "_v075_acquisition_facility_since_combat"]:
		timeline[key] = owner.get(key)
	return {"kernel": flow.get("_v076_kernel").state_fingerprint(),
		"map": str(owner.get("_map_genesis_receipt").get("map_fingerprint", "")),
		"lifecycle": _digest(timeline), "hands": _digest(hands), "wallets": _digest(wallets),
		"track": _digest(track), "assets": _digest(owner.get("_asset_state")), "facilities": _digest(owner.get("_facility_state")),
		"trade": _digest(placement.trade.capture_checkpoint()),
		"goods": _digest([placement.inventory.capture_state(), placement.requests, placement.work_by_installation,
			owner.get("_v076_commodity_bridge").get("_holds"), placement.fresh_claims, placement.raw_tick, placement.work_tick, placement.get("_due_sale_receipts")]),
		"combat": owner.get("_combat_owner").presentation_authority_guard_snapshot().get("state_sha256", "")}

func restore(flow: Node, record: Dictionary) -> Dictionary:
	if restoring or flow.call("runtime_phase") != "idle" or not Archive.valid_record(record):
		return {"accepted": false, "reason_code": "standard_restore_requires_fresh_lobby"}
	last_restore_timing_us.clear()
	var measure := bool(flow.get_meta(&"measure_standard_restore_timing", false))
	var setup_start := Time.get_ticks_usec() if measure else 0
	restoring = true
	var owner = flow.get("_runtime_owner")
	var kernel = flow.get("_v076_kernel")
	var had_process := flow.is_processing()
	flow.set_process(false)
	flow.set_block_signals(true)
	flow.set("_session_sequence", record.cursors.session - 1)
	owner.set("_match_sequence", record.cursors.match - 1)
	flow.set("_intent_sequence", record.cursors.boot_intent)
	restore_trade_id = record.trade_id
	var started: Dictionary = flow.call("_submit_standard_replay_intent", record.genesis)
	restore_trade_id = ""
	var reason := "" if started.get("accepted") == true else "standard_restore_genesis_rejected"
	if reason.is_empty() and not str(owner.get("_v076_commodity_session")).begins_with("standard.placement."):
		reason = "standard_restore_mode_mismatch"
	var replay_start := Time.get_ticks_usec() if measure else 0
	var was_coalesced := bool(owner.get("_projection_emit_coalesced"))
	if reason.is_empty():
		# Signals are blocked during private reconstruction, so intermediate local
		# snapshots are never observed; publish one fresh complete snapshot at end.
		owner.set("_projection_emit_coalesced", true)
	if reason.is_empty():
		restore_target_tick = record.tick
	var index := 0
	var frame_started := Time.get_ticks_msec()
	while reason.is_empty():
		if Time.get_ticks_msec() - frame_started >= 12:
			await flow.get_tree().process_frame
			frame_started = Time.get_ticks_msec()
		if flow.call("_v076_projection_barrier_active"):
			if not str(flow.get("_v076_projection_barrier_fault")).is_empty():
				reason = "standard_restore_publication_failed"
			else:
				flow.call("_drain_one_v076_projection_event")
			continue
		var tick: int = kernel.current_tick()
		if index < record.actions.size() and record.actions[index].tick == tick:
			var row: Dictionary = record.actions[index]
			if row.has("issued"):
				if int(flow.get("_intent_sequence")) + 1 != row.issued:
					reason = "standard_restore_issue_order_mismatch"
				else:
					flow.set("_intent_sequence", row.issued)
				index += 1
				continue
			_replayed_outcome = {}
			flow.call("_submit_standard_replay_intent", row.intent)
			if _replayed_outcome.get("accepted") != row.accepted or _replayed_outcome.get("reason") != row.reason:
				reason = "standard_restore_action_mismatch"
			index += 1
		elif tick < record.tick:
			var stepped: Dictionary = kernel.advance_ticks(1)
			if stepped.get("accepted") != true or kernel.current_tick() != tick + 1:
				reason = "standard_restore_tick_rejected"
		else:
			break
	if reason.is_empty() and record.clock.remainder > 0:
		var sub_tick: Dictionary = kernel.advance_elapsed_us(record.clock.remainder)
		if sub_tick.get("accepted") != true or kernel.current_tick() != record.tick:
			reason = "standard_restore_subtick_mismatch"
	owner.set("_projection_emit_coalesced", was_coalesced)
	owner.set("_projection_emit_pending", false)
	var verify_start := Time.get_ticks_usec() if measure else 0
	if reason.is_empty():
		var actual := witness(flow)
		for key: String in record.witness:
			if actual.get(key) != record.witness[key]:
				reason = "standard_restore_state_mismatch_" + key
				break
		if actual.size() != record.witness.size() or index != record.actions.size() or flow.get("_intent_sequence") != record.cursors.intent:
			reason = "standard_restore_incomplete"
	if reason.is_empty():
		for key: String in CLOCK_FIELDS:
			flow.set(CLOCK_FIELDS[key], record.clock[key])
		start_cursor = record.cursors.boot_intent
		genesis = record.genesis.duplicate(true)
		actions = record.actions.duplicate(true)
		unavailable = ""
	flow.set_block_signals(false)
	restore_target_tick = -1
	restoring = false
	if not reason.is_empty():
		# No transient match was exposed. The menu discards this private reconstruction.
		unavailable = reason
		return {"accepted": false, "reason_code": reason, "discard_staged_match": true}
	var view_start := Time.get_ticks_usec() if measure else 0
	flow.set_process(had_process)
	var presented := started.duplicate(true)
	presented["standard_resume_view"] = record.get("view", {"planet":true, "guide_active":false, "guide_completed":false, "guide_index":-1})
	flow.emit_signal("receipt_ready", presented)
	flow.call("_publish_v076_complete_snapshot", owner.player_snapshot(owner.local_player_id()))
	if measure:
		last_restore_timing_us = {"setup_us": replay_start - setup_start,
			"replay_us": verify_start - replay_start, "verify_us": view_start - verify_start,
			"publish_us": Time.get_ticks_usec() - view_start}
	return {"accepted": true, "reason_code": "standard_run_restored"}
