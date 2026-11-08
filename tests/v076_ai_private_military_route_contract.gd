extends "res://tests/v076_production_military_composition_test.gd"
## Qualified native composition fixture only. Explicit registered card/assets/
## facility setup below is NOT natural purchase/DBG gameplay or FPS evidence.
const EXPECTED_PARENT_SHA := "A5F4947B7793F6C091739C494DD2D68273C477BF9C532CA650B1D3E3E583AB30"
var _route_cases: Array = []
var _route_report_path := ""

func _run() -> void:
	_route_report_path = OS.get_environment("V076_AI_PRIVATE_MILITARY_REPORT_PATH")
	if _route_report_path.is_empty() or not _route_report_path.replace("\\", "/").begins_with("E:/"):
		push_error("Require explicit E: V076_AI_PRIVATE_MILITARY_REPORT_PATH")
		quit(1)
		return
	_expect(FileAccess.get_sha256("res://tests/v076_production_military_composition_test.gd").to_upper() == EXPECTED_PARENT_SHA, "exact inherited fixture helper source")
	for source in [
		["res://scripts/v075_runtime/v075_runtime_owner.gd", "V076_AI_PRIVATE_MILITARY_OWNER_SHA256"],
		["res://scripts/v075_runtime/v075_application_flow.gd", "V076_AI_PRIVATE_MILITARY_FLOW_SHA256"],
	]:
		var expected: String = OS.get_environment(str(source[1])).to_upper()
		_expect(expected.length() == 64 and FileAccess.get_sha256(str(source[0])).to_upper() == expected, "actual selected complete source binding " + str(source[0]))
	if not _failures.is_empty():
		_route_finish()
		return
	var old_ai: String = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING")
	for mode: String in ["sync", "pending"]:
		OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "1" if mode == "pending" else "0")
		await _route_case(mode)
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", old_ai)
	_route_finish()

func _route_case(mode: String) -> void:
	var packed: PackedScene = load(COMPOSITION_PATH) as PackedScene
	_expect(packed != null, mode + " real production composition exists")
	if packed == null:
		return
	var flow: Node = packed.instantiate()
	root.add_child(flow)
	await process_frame
	await process_frame
	flow.set_process(false) # Own component only; no desktop input or other scene.
	var started: Dictionary = flow.call("_start_new_game", {
		"player_count": 4, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD",
		"land_ocean_profile": "BALANCED",
	})
	_expect(started.get("accepted") == true, mode + " registered standard genesis accepted")
	var owner: Node = flow.get_node("V075RuntimeOwner")
	var kernel: Node = flow.get_node("V076DeterministicKernel")
	var direct: Node = flow.get_node("V076PrivateDirectActionInputOwnerV1")
	var ids: Array = owner.call("player_ids")
	var local_id: String = str(owner.call("local_player_id"))
	var actor: String = str(ids[1])
	_expect(actor != local_id and ids.has(actor), mode + " actual non-local actor from authoritative roster")
	_expect((flow.get("_v076_military_actor_by_submission") as Dictionary).is_empty(), mode + " fresh native display router empty")
	_expect(_install_assets(owner).get("accepted") == true, mode + " explicit existing positive-asset fixture accepted")
	var enemy: Dictionary = _install_enemy_facility(owner, actor, "", "facility.fixture.ai.private." + mode, local_id)
	var card: Dictionary = _install_military_card(owner, actor)
	_expect(enemy.get("accepted") == true and card.get("accepted") == true, mode + " registered existing enemy facility and military fixture accepted")
	owner.call("_clear_v075_submission_caches")
	owner.call("_invalidate_v075_snapshot_caches")
	var card_id: String = str(card.get("card_instance_id", ""))
	var legal: Array = owner.call("_auto_legal_actions", actor)
	var candidate: Dictionary = _first_region_option(legal, card_id)
	_expect(not candidate.is_empty(), mode + " actual native own-card target option is legal")
	if candidate.is_empty():
		flow.queue_free()
		await process_frame
		return
	var private_acks: Array = []
	var events: Array = []
	flow.owner_private_receipt_ready.connect(func(receipt: Dictionary) -> void:
		if receipt.get("schema") == "V076OwnerPrivateMilitaryApplicationReceiptV1":
			private_acks.append(receipt.duplicate(true))
	)
	flow.public_resolution_ready.connect(func(receipt: Dictionary) -> void:
		if str(receipt.get("event_kind", "")).begins_with("military_"):
			events.append(receipt.duplicate(true))
	)
	var before_last: Dictionary = (flow.get("_last_receipt") as Dictionary).duplicate(true)
	var before_roots: int = (kernel.call("root_commands") as Array).size()
	var foreign := Node.new()
	var foreign_rejection: Dictionary = flow.call("submit_v076_ai_military_direct_action", foreign, actor, candidate)
	_expect(foreign_rejection.get("accepted") == false, mode + " foreign source cannot claim the native AI consumer")
	foreign.free()
	var manual_human_rejection: Dictionary = flow.call("submit_v076_ai_military_direct_action", owner, local_id, candidate)
	_expect(manual_human_rejection.get("accepted") == false, mode + " AI bridge cannot impersonate manually controlled local human")
	owner.set("_ai_submission_started", true) # Qualified negative fixture boundary.
	var wrong_actor: Dictionary = flow.call("submit_v076_ai_military_direct_action", owner, str(ids[2]), candidate)
	_expect(wrong_actor.get("accepted") == false, mode + " another roster actor cannot borrow bound owner/card target")
	var changed: Dictionary = candidate.duplicate(true)
	changed["candidate_fingerprint"] = "0".repeat(64)
	var stale_rejection: Dictionary = flow.call("submit_v076_ai_military_direct_action", owner, actor, changed)
	_expect(stale_rejection.get("accepted") == false, mode + " corrupted exact option fingerprint rejected")
	_expect((kernel.call("root_commands") as Array).size() == before_roots, mode + " rejected source/actor/target adds no root")
	_expect((flow.get("_v076_military_actor_by_submission") as Dictionary).is_empty(), mode + " rejected authorization authors no private display route")
	var asset_before_zero: Dictionary = (owner.get("_asset_state") as Dictionary).duplicate(true)
	_route_install_zero_color(owner, actor, str(card.get("primary_color", "")))
	owner.call("_clear_v075_submission_caches")
	var zero_candidate: Dictionary = _first_region_option(owner.call("_auto_legal_actions", actor), card_id)
	_expect(not zero_candidate.is_empty(), mode + " zero-asset fixture still authorizes source and bound target before cost commit")
	var zero_before: PackedByteArray = var_to_bytes(owner.get("_asset_state"))
	var zero_rejection: Dictionary = flow.call("submit_v076_ai_military_direct_action", owner, actor, zero_candidate)
	_expect(zero_rejection.get("accepted") == false and zero_rejection.get("reason_code") == "available_unreserved_assets_insufficient", mode + " zero asset reaches native reservation and rejects actual dispatch")
	_expect(var_to_bytes(owner.get("_asset_state")) == zero_before, mode + " failed private reservation leaves complete native asset state unchanged")
	_expect((owner.get("_v076_production_military_submission_by_uid") as Dictionary).is_empty(), mode + " failed native reservation releases claimed source")
	_expect((kernel.call("root_commands") as Array).size() == before_roots, mode + " failed reservation adds no root")
	_expect((flow.get("_v076_military_actor_by_submission") as Dictionary).is_empty(), mode + " failed dispatch creates no ACK route")
	# Restore exact pre-negative fixture authority, never award an action.
	owner.set("_asset_state", asset_before_zero)
	owner.call("_sync_asset_balances")
	owner.call("_clear_v075_submission_caches")
	owner.set("_ai_submission_started", false)
	_expect(flow.get("_last_receipt") == before_last and private_acks.is_empty(), mode + " internal AI rejections do not touch human private feedback")
	var unknown_actor: String = str(flow.call("_v076_military_submission_actor", "unknown.fixture.submission"))
	var unknown_ack: Dictionary = flow.call("_publish_owner_private_military_receipt", "unknown.fixture.submission", unknown_actor, {"accepted": true})
	_expect(unknown_actor.is_empty() and unknown_ack.get("receipt_scope") == "owner_private_redacted", mode + " unknown submission display routing fails closed")
	_expect(flow.get("_last_receipt") == before_last and private_acks.is_empty(), mode + " unknown ACK never emits human signal or overwrites status")
	var before_assets: Dictionary = _actor_assets(owner, actor)
	var before_batch: int = int(owner.get("_batch_number"))
	var wall_started: int = Time.get_ticks_msec()
	var max_process_usec: int = 0
	var saw_pending_cursor := false
	var submitted := false
	var locked := false
	for unused in range(800):
		var at: int = Time.get_ticks_usec()
		flow.call("_process", 0.05)
		max_process_usec = maxi(max_process_usec, Time.get_ticks_usec() - at)
		saw_pending_cursor = saw_pending_cursor or int(flow.get("_v076_ai_pending_tick")) > 0 or not (owner.get("_v076_ai_pending_state") as Dictionary).is_empty()
		var direct_debug: Dictionary = direct.call("debug_snapshot")
		submitted = int(direct_debug.get("submission_count", 0)) >= 1
		locked = bool((owner.get("_locked_by_player") as Dictionary).get(actor, false))
		if submitted and locked and int(flow.get("_v076_ai_pending_tick")) == 0 and not bool(flow.call("_v076_projection_barrier_active")):
			break
		if Time.get_ticks_msec() - wall_started > 90000 or str(owner.call("phase")) == "failed":
			break
		await process_frame
	_expect(submitted, mode + " original real AI preference and commit submits a private military action")
	_expect(locked, mode + " actual AI continues to original public submission lock")
	if mode == "pending":
		_expect(saw_pending_cursor, mode + " actual native committed-tick AI cursor was exercised")
	var commands: Array = kernel.call("root_commands")
	var military_commands: Array = []
	for value in commands:
		var command: Dictionary = value as Dictionary
		if command.get("domain_id") == "future.private_direct_action_input" and command.get("actor_id") == actor:
			military_commands.append(command.duplicate(true))
	_expect(military_commands.size() == 1, mode + " one selected military card produces exactly one private root")
	var submission_id := ""
	if military_commands.size() == 1:
		var command: Dictionary = military_commands[0]
		var payload: Dictionary = command.get("payload", {}) as Dictionary
		submission_id = str(payload.get("submission_id", ""))
		_expect(int(command.get("scheduled_tick", -1)) == int(payload.get("submission_tick", -2)) + 1, mode + " command retains original private-domain next-tick coordinate")
		var prefix := "v076.production.military.ai.military."
		var suffix: String = submission_id.trim_prefix(prefix)
		var opaque := RegEx.new()
		opaque.compile("^[0-9a-f]{64}$")
		_expect(submission_id.begins_with(prefix) and opaque.search(suffix) != null, mode + " public-correlated submission ID is a 64-hex opaque hash")
		_expect(not submission_id.contains(actor) and not submission_id.contains(card_id), mode + " opaque source ID does not embed actor/card identity")
		_expect(str(flow.call("_v076_military_submission_actor", submission_id)) == actor, mode + " display ACK router retains actual authorized AI actor")
		var action_payload: Dictionary = payload.get("action_payload", {}) as Dictionary
		var native_reservation_id: String = str(action_payload.get("asset_reservation_id", ""))
		_expect(not native_reservation_id.is_empty() and ("settlement.commit.%s" % native_reservation_id).length() <= 160, mode + " actual native ROOT reservation yields bounded commit settlement ID")
		_expect(not native_reservation_id.is_empty() and ("settlement.release.%s" % native_reservation_id).length() <= 160, mode + " actual native ROOT reservation yields bounded rollback settlement ID")
	var queue: Array = (owner.get("_queued_by_player") as Dictionary).get(actor, []) as Array
	var public_military_count := 0
	for value in queue:
		if (value as Dictionary).get("action_domain") == "military":
			public_military_count += 1
	_expect(public_military_count == 0, mode + " AI military occupies no anonymous public action slot")
	var available_view: Dictionary = AssetBatchCore.monster_skill_available_asset_view(owner.get("_asset_state") as Dictionary, actor)
	var color: String = str(card.get("primary_color", ""))
	var cost: int = int(card.get("cost", 0))
	_expect(int((available_view.get("own_available_assets", {}) as Dictionary).get(color, -1)) == int(before_assets.get(color, -2)) - cost, mode + " native available budget deducts the existing private reservation exactly once")
	var available: Array = owner.call("_auto_available_actions", actor, queue, legal)
	var repeated := false
	for value in available:
		repeated = repeated or str((value as Dictionary).get("card_instance_id", "")) == card_id
	_expect(not repeated, mode + " stale same-source options cannot redispatch a claimed military card")
	_expect((owner.call("_v075_combat_asset_reserve_by_color", actor, queue, legal) as Dictionary).get(color) == 0, mode + " spent military option does not starve future choices through stale advisory reserve")
	var drain_before: Dictionary = flow.call("terminal_drain_snapshot")
	_expect(drain_before.get("valid") == true and drain_before.get("drained") == false, mode + " actual terminal gate waits while the native private mission is unresolved")
	var duplicate_attempt: Dictionary = flow.call("submit_v076_ai_military_direct_action", owner, actor, candidate)
	_expect(duplicate_attempt.get("accepted") == false, mode + " dispatched source cannot gain a second in-flight dispatch")
	_expect((kernel.call("root_commands") as Array).size() == commands.size(), mode + " duplicate attempt adds no new root")
	var settlement_steps := 0
	var wait_stop_reason := "iteration_cap"
	for unused in range(1800):
		settlement_steps += 1
		if int((direct.call("debug_snapshot") as Dictionary).get("settlement_count", 0)) >= 1:
			wait_stop_reason = "native_settlement_observed"
			break
		if Time.get_ticks_msec() - wall_started > 90000 or str(owner.call("phase")) == "failed":
			wait_stop_reason = "wall_budget" if str(owner.call("phase")) != "failed" else "owner_failed"
			break
		var at: int = Time.get_ticks_usec()
		flow.call("_process", 0.05)
		max_process_usec = maxi(max_process_usec, Time.get_ticks_usec() - at)
		await process_frame
	# Publication FIFO may still hold complete public consequences after ACK.
	for unused in range(256):
		if not bool(flow.call("_v076_projection_barrier_active")):
			break
		flow.call("_process", 0.0)
		await process_frame
	var end_diagnostic: Dictionary = _route_end_diagnostic(flow, owner, kernel, direct, submission_id, actor, card_id)
	var after: Dictionary = direct.call("debug_snapshot")
	_expect(int(after.get("settlement_count", 0)) == 1 and int(after.get("damage_settlement_count", 0)) == 1, mode + " native withdrawal and typed damage settle exactly once")
	_expect(int(after.get("public_batch_entry_count", -1)) == 0 and int(after.get("shared_sushi_track_resolution_count", -1)) == 0, mode + " native military enters neither public batch nor supply track")
	_expect((owner.call("_card_in_hand", actor, card_id) as Dictionary).is_empty(), mode + " original source is consumed only after withdrawal")
	_expect((owner.get("_v076_production_military_submission_by_uid") as Dictionary).is_empty(), mode + " successful native withdrawal clears source claim")
	var witness: Dictionary = (owner.call("debug_snapshot") as Dictionary).get("v076_last_asset_consequence_witness", {}) as Dictionary
	_expect(witness.get("owner_player_id") == actor and witness.get("outcome") == "consumed", mode + " exact asset consequence binds actual AI owner")
	_expect(int((witness.get("asset_delta_by_color", {}) as Dictionary).get(color, 0)) == -cost and int(witness.get("asset_debit_count", 0)) == 1, mode + " existing asset core consumes authored military cost once")
	if int(owner.get("_batch_number")) == before_batch:
		_expect(int(_actor_assets(owner, actor).get(color, -1)) == int(before_assets.get(color, -2)) - cost, mode + " same-batch final asset quantity is not inflated")
	_expect(private_acks.is_empty(), mode + " AI intake and withdrawal ACKs never impersonate local private UI receipts")
	_expect(_count_presentation_kind(events, "military_region_assault") == 1 and _count_presentation_kind(events, "military_withdrawn") == 1, mode + " actual public attack and withdrawal consequences each emit once")
	for value in events:
		var text: String = JSON.stringify(value)
		_expect(not text.contains(actor) and not text.contains(card_id), mode + " public consequence contains no actor/card private identity")
	_expect(_presentation_damage(events, "military_region_assault") > 0, mode + " authoritative enemy facility receives the existing military profile damage")
	var before_replay: PackedByteArray = var_to_bytes(owner.get("_asset_state"))
	var replay: Dictionary = direct.call("settle_completed_submission", submission_id) as Dictionary if int(after.get("settlement_count", 0)) == 1 else {"accepted": false, "reason": "test_replay_not_run_before_native_completion"}
	_expect(replay.get("accepted") == true and replay.get("duplicate") == true, mode + " native completion replay uses existing exact-once outcome")
	_expect(var_to_bytes(owner.get("_asset_state")) == before_replay, mode + " replay cannot charge/refund native assets again")
	var actor_after_replay: String = str(flow.call("_v076_military_submission_actor", submission_id))
	flow.call("_publish_owner_private_military_receipt", submission_id, actor_after_replay, replay)
	_expect(private_acks.is_empty(), mode + " completed AI replay cannot leak through local ACK publishing")
	_route_cases.append({
		"mode": mode, "scope": "qualified_native_composition_fixture",
		"natural_gameplay": false, "human_green": false, "production_green": false,
		"selected_registered_military_cards": 1, "private_root_count": military_commands.size(),
		"public_military_slot_count": public_military_count,
		"original_ai_lock_reached": locked, "actual_pending_cursor_seen": saw_pending_cursor,
		"native_settlement_count": after.get("settlement_count"),
		"native_damage_settlement_count": after.get("damage_settlement_count"),
		"local_military_ack_count": private_acks.size(),
		"authoritative_damage": _presentation_damage(events, "military_region_assault"),
		"diagnostic_process_max_usec": max_process_usec,
		"not_frame_fluency_evidence": true, "elapsed_msec": Time.get_ticks_msec() - wall_started,
		"settlement_loop_steps": settlement_steps, "wait_stop_reason": wait_stop_reason,
		"pre_replay_diagnostic": end_diagnostic,
		"replay_reason": replay.get("reason", ""),
	})
	flow.queue_free()
	await process_frame
	await process_frame

func _route_end_diagnostic(flow: Node, owner: Node, kernel: Node, direct: Node, submission_id: String, actor: String, card_id: String) -> Dictionary:
	# One bounded terminal diagnostic only. Never polled every production event.
	var state: Dictionary = kernel.call("domain_state", "future.private_direct_action_input")
	var entry: Dictionary = (state.get("submission_ledger", {}) as Dictionary).get(submission_id, {}) as Dictionary
	var payload: Dictionary = entry.get("root_payload", {}) as Dictionary
	var action: Dictionary = payload.get("action_payload", {}) as Dictionary
	var reservation_id: String = str(action.get("asset_reservation_id", ""))
	var reservation: Dictionary = (owner.get("_v076_production_asset_reservations") as Dictionary).get(reservation_id, {}) as Dictionary
	var mission: Dictionary = entry.get("mission_receipt", {}) as Dictionary
	var asset_players: Dictionary = (owner.get("_asset_state") as Dictionary).get("players", {}) as Dictionary
	var assets: Dictionary = asset_players.get(actor, {}) as Dictionary
	var cursor: Dictionary = owner.get("_v076_ai_pending_state") as Dictionary
	return {
		"global_tick": kernel.call("current_tick"),
		"private_domain_clock": kernel.call("command_tick", "future.private_direct_action_input"),
		"owner_clock_msec": owner.get("_clock_msec"), "owner_phase": owner.call("phase"),
		"owner_batch": owner.get("_batch_number"),
		"local_submission_locked": (owner.get("_locked_by_player") as Dictionary).get(str(owner.call("local_player_id"))),
		"owner_submission_deadline_msec": owner.get("_submission_deadline_msec"),
		"effective_pacing": flow.get("_effective_playtest_pace_multiplier"),
		"pending_elapsed_us": flow.get("_v076_pending_elapsed_us"),
		"decision_held_elapsed_us": flow.get("_v076_decision_held_elapsed_us"),
		"flow_ai_pending_tick": flow.get("_v076_ai_pending_tick"),
		"flow_ai_fault": flow.get("_v076_ai_pending_fault"),
		"flow_projection_fault": flow.get("_v076_projection_barrier_fault"),
		"flow_projection_fifo_count": (flow.get("_v076_projection_fifo") as Array).size(),
		"flow_private_cursor": flow.get("_v076_private_phase_cursor"),
		"flow_private_active": flow.get("_v076_private_tick_active"),
		"flow_private_waiting_plan": flow.get("_v076_private_waiting_for_plan"),
		"owner_ai_cursor_step": cursor.get("step", ""),
		"native_mission_phase": entry.get("phase", ""),
		"native_root_submission_tick": payload.get("submission_tick"),
		"native_dispatch_delay_ticks": payload.get("dispatch_delay_ticks"),
		"native_arrival_tick": entry.get("arrival_tick"),
		"native_execution_tick": entry.get("execution_tick"),
		"native_withdrawal_tick": entry.get("withdrawal_tick"),
		"native_mission_outcome": mission.get("outcome", ""),
		"native_mission_reason": mission.get("reason_code", ""),
		"native_damage_input_count": (mission.get("facility_damage_intents", []) as Array).size(),
		"native_private_damage_context_present": not (direct.get("_private_damage_context") as Dictionary).is_empty(),
		"native_private_damage_performance": direct.call("private_damage_plan_performance_snapshot"),
		"native_source_still_in_hand": not (owner.call("_card_in_hand", actor, card_id) as Dictionary).is_empty(),
		"native_source_claim_count": (owner.get("_v076_production_military_submission_by_uid") as Dictionary).size(),
		"native_asset_reservation_outcome": reservation.get("outcome", ""),
		"native_asset_reservation_exists": (assets.get("reservations", {}) as Dictionary).has(reservation_id),
		"native_assets_life": (assets.get("assets", {}) as Dictionary).get("life"),
		"native_reserved_life": (assets.get("reserved_totals", {}) as Dictionary).get("life"),
		"native_kernel_consumer_failure": (kernel.call("debug_snapshot") as Dictionary).get("tick_consumer_failure", ""),
	}


func _route_install_zero_color(owner: Node, actor: String, color: String) -> void:
	var current: Dictionary = owner.get("_asset_state")
	var ids: Array = owner.call("player_ids")
	var amounts := {}
	for id in ids:
		amounts[str(id)] = _actor_assets(owner, str(id))
	var actor_amounts: Dictionary = amounts[actor] as Dictionary
	actor_amounts[color] = 0
	var state: Dictionary = AssetBatchCore.create_state(str(current.get("batch_id", "")), ids, current.get("submission_hidden_lead_order", []) as Array, amounts, {}, int(current.get("opened_at_ms", 0)), int(current.get("gdp_milli_per_asset", 1000)))
	_expect(not state.is_empty(), "explicit negative fixture asset state is native valid")
	owner.set("_asset_state", state)
	owner.call("_sync_asset_balances")

func _route_finish() -> void:
	var status := "PASS" if _failures.is_empty() else "FAIL"
	var report := {
		"schema": "V076AIPrivateMilitaryRouteQualifiedComponentReportV1",
		"status": status, "checks": _checks, "failures": _failures,
		"cases": _route_cases, "natural_gameplay": false,
		"human_green": false, "production_green": false,
		"authoritative_initial_setup": "explicit pre-existing registered helper fixture; assets/card/facility injected in isolated test only",
		"fps_acceptance_claim": false,
	}
	DirAccess.make_dir_recursive_absolute(_route_report_path.get_base_dir())
	var f := FileAccess.open(_route_report_path, FileAccess.WRITE)
	if f == null:
		push_error("Could not write explicit E: route contract report")
		quit(1)
		return
	f.store_string(JSON.stringify(report, "\t", true))
	f.close()
	print("V076_AI_PRIVATE_MILITARY_ROUTE_CONTRACT|status=%s|checks=%d|failures=%s" % [status, _checks, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)
