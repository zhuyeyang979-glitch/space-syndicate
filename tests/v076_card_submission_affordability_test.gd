extends SceneTree

const RuntimeOwner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const CombatOwner := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const AssetCore := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const DbgCore := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")

class ReleaseFailRuntime:
	extends "res://scripts/v075_runtime/v075_runtime_owner.gd"
	var release_call_count := 0
	var fail_on_release := 0

	func remove_queued_action(actor_id: String, action_id: String) -> Dictionary:
		release_call_count += 1
		if fail_on_release > 0 and release_call_count == fail_on_release:
			return {"accepted": false, "reason_code": "injected_second_release_failure"}
		return super.remove_queued_action(actor_id, action_id)

var _checks := 0
var _failures: Array[String] = []
var _faults: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	# Real RuntimeOwner + CombatOwner, real track acquisition and natural DBG
	# reshuffle/draw. Controlled asset amounts below are separate valid AssetCore
	# fixtures; they do not claim a headed human/UI proof or alter a live owner.
	var host := Node.new()
	root.add_child(host)
	var runtime := ReleaseFailRuntime.new()
	var combat := CombatOwner.new()
	host.add_child(runtime)
	host.add_child(combat)
	runtime.set_process(false)
	runtime.runtime_fault.connect(func(receipt: Dictionary) -> void:
		_faults.append(receipt.duplicate(true))
	)
	_expect(bool(runtime.bind_combat_owner(combat).get("accepted", false)), "real combat owner binds")
	var started := runtime.start_new_game(4, 900626424, true, false, {
		"map_seed": 900626424,
		"region_count": 30,
		"geography_complexity": "SIMPLE",
		"land_ocean_profile": "BALANCED",
	})
	_expect(bool(started.get("accepted", false)), "real 4-player 30-region fixture starts")
	if not bool(started.get("accepted", false)):
		_finish()
		return
	runtime.set_process(false)
	var actor := runtime.local_player_id()
	var acquired: Array[String] = []
	var before_purchase := _facts(runtime, actor)
	var purchased := runtime.acquire_track_item(actor, "track.card.00000000")
	_expect(bool(purchased.get("accepted", false)), "one real initial technology track card is purchased to personal discard")
	for card_variant in _facts(runtime, actor).get("discard", []) as Array:
		var card := card_variant as Dictionary
		var card_id := str(card.get("instance_id", ""))
		if not _has_card(before_purchase.get("discard", []) as Array, card_id):
			acquired.append(card_id)
	_expect(acquired.size() == 1, "one allowed production acquisition allocates one real purchased DBG identity")
	# The production track capability permits one acquisition per actor/batch.
	# Two additional same-color cost fixtures reuse the supported DBG authority
	# lane from v076_dbg_maintenance_expiry_test; these are explicitly controlled
	# test cards, not additional real UI/track acquisitions in this window.
	var fixture_dbg := (runtime.get("_dbg_by_player") as Dictionary).get(actor) as RefCounted
	var life_spec := fixture_dbg.call("card_definition_for_active_profile", "facility.market.life.rank_1") as Dictionary
	for index in range(2):
		var before_fixture := _facts(runtime, actor)
		var fixture_intent := fixture_dbg.call("create_authority_intent", "request.affordability.life.fixture.%d" % index, DbgCore.ACTION_ACCEPT_PURCHASE, {"purchase_receipt_id": "track.purchase.affordability.life.fixture.%d" % index, "card_spec": life_spec}) as Dictionary
		var fixture_receipt := fixture_dbg.call("apply_intent", fixture_intent) as Dictionary
		_expect(bool(fixture_receipt.get("success", false)), "supported DBG authority allocates a controlled life-cost fixture")
		for card_variant in _facts(runtime, actor).get("discard", []) as Array:
			var card := card_variant as Dictionary
			var card_id := str(card.get("instance_id", ""))
			if not _has_card(before_fixture.get("discard", []) as Array, card_id):
				acquired.append(card_id)
	runtime.call("_clear_v075_submission_caches")
	runtime.call("_invalidate_v075_snapshot_caches")
	_expect(acquired.size() == 3, "one real purchase and two controlled cost fixtures allocate three distinct DBG identities")
	if acquired.size() != 3:
		_finish()
		return
	var reshuffle_observed := false
	for _batch in range(12):
		var hand := _facts(runtime, actor).get("hand", []) as Array
		if _all_in_hand(hand, acquired):
			break
		var cycled := _natural_batch(runtime, actor)
		reshuffle_observed = reshuffle_observed or bool(cycled.get("reshuffle_observed", false))
		_expect(bool(cycled.get("accepted", false)), "starter actions advance a natural production batch")
		if not bool(cycled.get("accepted", false)):
			break
	_expect(reshuffle_observed, "real purchase and controlled cost fixtures return through natural discard reshuffle")
	_expect(_all_in_hand(_facts(runtime, actor).get("hand", []) as Array, acquired), "the same real purchased card and controlled fixture identities are naturally drawn to hand")
	if not _all_in_hand(_facts(runtime, actor).get("hand", []) as Array, acquired):
		_finish()
		return
	var technology_id := acquired[0]
	var life_one_id := acquired[1]
	var life_two_id := acquired[2]
	var tech_card := runtime.call("_card_for_queued_action", actor, technology_id) as Dictionary
	_expect(str(tech_card.get("definition_id", "")) == "facility.market.technology.rank_1", "real failing purchase keeps its definition identity")
	var tech_option := _option(runtime, actor, technology_id)
	var life_one_option := _option(runtime, actor, life_one_id)
	var life_two_option := _option(runtime, actor, life_two_id)
	_expect(not tech_option.is_empty() and not life_one_option.is_empty() and not life_two_option.is_empty(), "purchased cards have real legal facility targets")
	if tech_option.is_empty() or life_one_option.is_empty() or life_two_option.is_empty():
		_finish()
		return

	_set_asset_fixture(runtime, actor, 0, 0)
	var before_unaffordable := _ownership(runtime, actor)
	var rejected := _queue(runtime, actor, tech_option)
	_expect(not bool(rejected.get("accepted", true)) and str(rejected.get("reason_code", "")) == "full_queue_unaffordable", "zero technology rejects the standard paid card before card escrow")
	_expect(_ownership(runtime, actor) == before_unaffordable, "unaffordable queue changes no asset, DBG, or pending queue state")
	var scan_legal := runtime.legal_card_actions(actor)
	var scan_before := _ownership(runtime, actor)
	var scan_started := Time.get_ticks_usec()
	var scan_result := runtime.call("_auto_available_actions", actor, [], scan_legal) as Array
	var scan_elapsed := Time.get_ticks_usec() - scan_started
	_expect(_ownership(runtime, actor) == scan_before, "large target-option affordability scan is read-only")
	_expect((runtime.get("_v075_ai_submission_asset_preview_cache") as Dictionary).is_empty(), "advisory affordability cache drains after each AI option scan")
	print("V076_CARD_SUBMISSION_AFFORDABILITY_SCAN|candidate_count=%d|affordable_count=%d|elapsed_usec=%d" % [scan_legal.size(), scan_result.size(), scan_elapsed])
	var private_map := runtime.call("_v075_submission_asset_affordability_by_card", actor) as Dictionary
	_expect(not bool((private_map.get(technology_id, {}) as Dictionary).get("accepted", true)), "owner-private UI affordance uses the same authoritative rejection")

	_set_asset_fixture(runtime, actor, 1, 1)
	var original_asset_state := (runtime.get("_asset_state") as Dictionary).duplicate(true)
	_expect(_card_affordability(runtime, actor, life_two_id).get("accepted") == true, "second life card is affordable before the first is queued")
	var first := _queue(runtime, actor, life_one_option)
	_expect(bool(first.get("accepted", false)), "one available life asset allows one standard life card")
	_expect((runtime.get("_asset_state") as Dictionary) == original_asset_state, "queueing reserves only card escrow and does not pre-reserve six-color assets")
	var before_second := _ownership(runtime, actor)
	var second := _queue(runtime, actor, life_two_option)
	_expect(not bool(second.get("accepted", true)) and str(second.get("reason_code", "")) == "full_queue_unaffordable", "cost of the first escrowed card counts against a second same-color card")
	_expect(_ownership(runtime, actor) == before_second, "cumulative-cost rejection preserves the existing queued card and second hand card")
	var rollback_tech := _queue(runtime, actor, tech_option)
	_expect(bool(rollback_tech.get("accepted", false)), "independent colors remain affordable together")
	_set_asset_fixture(runtime, actor, 0, 0)
	var before_release_failure := _ownership(runtime, actor)
	var phase_before_release_failure := runtime.phase()
	var errors_before_release_failure := int(runtime.debug_snapshot().get("runtime_error_count", -1))
	var emitted_snapshots: Array = []
	var snapshot_collector := func(snapshot: Dictionary) -> void:
		emitted_snapshots.append(snapshot.duplicate(true))
	runtime.state_changed.connect(snapshot_collector)
	runtime.release_call_count = 0
	runtime.fail_on_release = 2
	var failed_release := runtime.call("_v075_release_unaffordable_deadline_actions", actor) as Dictionary
	runtime.fail_on_release = 0
	runtime.state_changed.disconnect(snapshot_collector)
	_expect(not bool(failed_release.get("accepted", true)) and str(failed_release.get("reason_code", "")) == "deadline_card_release_failed", "injected second card-release failure rejects reconciliation")
	_expect(_ownership(runtime, actor) == before_release_failure and runtime.phase() == phase_before_release_failure and int(runtime.debug_snapshot().get("runtime_error_count", -1)) == errors_before_release_failure, "release rollback restores DBG zones, queued order, phase, and fault count")
	_expect(not emitted_snapshots.is_empty() and (emitted_snapshots[-1] as Dictionary).get("queued_actions", []) == ((runtime.get("_queued_by_player") as Dictionary).get(actor, []) as Array), "final emitted snapshot restores original queue after an intermediate release")
	_set_asset_fixture(runtime, actor, 1, 1)
	_expect(bool(runtime.remove_queued_action(actor, str((rollback_tech.get("binding", {}) as Dictionary).get("action_id", ""))).get("accepted", false)), "restored technology card can be removed through its live action identity")

	# The owner reserves six-color assets at Lock. Before Lock a queued card counts toward the planned cost.
	var assets_before_withdrawal := (runtime.get("_asset_state") as Dictionary).duplicate(true)
	var blocked := _card_affordability(runtime, actor, life_two_id)
	_expect(blocked.get("accepted") == false and blocked.get("reason_code") == "full_queue_unaffordable",
		"the player projection marks the second life card unaffordable while the first is queued")
	_expect(bool(runtime.remove_queued_action(actor, str((first.get("binding", {}) as Dictionary).get("action_id", ""))).get("accepted", false)), "accepted life card releases through the existing exact-once owner")
	_expect(_card_affordability(runtime, actor, life_two_id).get("accepted") == true,
		"withdrawing the first life card immediately restores the same second card's affordability")
	_expect(runtime.get("_asset_state") == assets_before_withdrawal, "withdrawal recalculates the queue budget without changing six-color assets")
	var retry := _queue(runtime, actor, life_two_option)
	var binding := retry.get("binding", {}) as Dictionary
	_expect(retry.get("accepted") == true and binding.get("card_instance_id") == life_two_id
		and binding.get("target_slot_id") == life_two_option.get("target_slot_id") and retry.get("queue_size") == 1,
		"the previously rejected second life card is accepted for its original target")
	var cleanup := runtime.remove_queued_action(actor, str(binding.get("action_id", "")))
	_expect(cleanup.get("accepted") == true and runtime.get("_asset_state") == assets_before_withdrawal
		and ((runtime.get("_queued_by_player") as Dictionary).get(actor, []) as Array).is_empty(),
		"removing the second life card restores the empty queue for the technology lock check")

	var technology_queue := _queue(runtime, actor, tech_option)
	_expect(bool(technology_queue.get("accepted", false)), "one technology asset admits the natural purchased technology card")
	var zero_option := _zero_cost_option(runtime, actor)
	_expect(not zero_option.is_empty(), "a real zero-cost starter remains available")
	if zero_option.is_empty():
		_finish()
		return
	_expect(bool(_queue(runtime, actor, zero_option).get("accepted", false)), "zero-cost starter remains queueable after a paid card")
	var original_queue := (runtime.get("_queued_by_player") as Dictionary).duplicate(true)
	var unknown_queue := original_queue.duplicate(true)
	(unknown_queue.get(actor, []) as Array).append({"action_id": "action.unknown.identity", "card_instance_id": "dbg.missing", "card_definition_id": "facility.market.technology.rank_1"})
	runtime.set("_queued_by_player", unknown_queue)
	var before_unknown := _ownership(runtime, actor)
	var unknown_result := runtime.call("_v075_release_unaffordable_deadline_actions", actor) as Dictionary
	_expect(not bool(unknown_result.get("accepted", true)) and str(unknown_result.get("reason_code", "")) == "submission_card_identity_invalid", "unknown queued identity fails closed before deadline release")
	_expect(_ownership(runtime, actor) == before_unknown, "unknown identity returns before any valid card is released")
	runtime.set("_queued_by_player", original_queue)

	_spend_one_technology_through_asset_core(runtime, actor)
	var failed_lock_before := _ownership(runtime, actor)
	var failed_lock := runtime.lock_player_submission(actor)
	_expect(not bool(failed_lock.get("accepted", true)) and str(failed_lock.get("reason_code", "")) == "full_queue_unaffordable", "lock-time authority still rejects a queue made unaffordable by an independent direct action")
	_expect(_ownership(runtime, actor) == failed_lock_before, "failed manual lock preserves pending cards for pre-lock editing")
	for player_id in runtime.player_ids():
		if player_id != actor:
			_expect(bool(runtime.lock_player_submission(player_id).get("accepted", false)), "other real seats lock their legal empty queues")
	runtime.set("_clock_msec", int(runtime.get("_submission_deadline_msec")))
	runtime.call("_process_submission")
	_expect(runtime.phase() != "failed" and runtime.phase() != "submission", "authoritative deadline advances the game instead of freezing or failing")
	var after_deadline := _facts(runtime, actor)
	_expect(_has_card(after_deadline.get("hand", []) as Array, technology_id) and not _has_card(after_deadline.get("committed_escrow", []) as Array, technology_id), "deadline returns the unaffordable purchased instance to its own hand")
	var remaining := (runtime.get("_queued_by_player") as Dictionary).get(actor, []) as Array
	_expect(remaining.size() == 1 and str((remaining[0] as Dictionary).get("card_instance_id", "")) == str(zero_option.get("card_instance_id", "")), "deadline retains the affordable starter in original queue order")
	var spent_assets := (runtime.get("_asset_state") as Dictionary).get("players", {}) as Dictionary
	_expect(int(((spent_assets.get(actor, {}) as Dictionary).get("assets", {}) as Dictionary).get("technology", -1)) == 0, "deadline does not grant or refund spent assets")
	_expect(_faults.is_empty() and int(runtime.debug_snapshot().get("runtime_error_count", -1)) == 0, "real RuntimeOwner emits no gameplay fault")
	host.queue_free()
	_finish()


func _natural_batch(runtime: Node, actor: String) -> Dictionary:
	var queued := 0
	var seen_cards := {}
	for option_variant in runtime.legal_card_actions(actor):
		var option := option_variant as Dictionary
		var card_id := str(option.get("card_instance_id", ""))
		var card := runtime.call("_card_for_queued_action", actor, card_id) as Dictionary
		if card.is_empty() or seen_cards.has(card_id) or int(card.get("primary_asset_cost", -1)) != 0:
			continue
		if bool(_queue(runtime, actor, option).get("accepted", false)):
			seen_cards[card_id] = true
			queued += 1
		if queued == 1:
			break
	if queued == 0:
		return {"accepted": false, "reason_code": "zero_cost_starter_missing"}
	# Reuse the existing personal-lifecycle test's explicit DBG cycling lane for
	# remaining starters. This keeps the public victory fixture bounded while
	# drawing purchased identities through real shuffle and refill authority.
	var dbg := (runtime.get("_dbg_by_player") as Dictionary).get(actor) as RefCounted
	for card_variant in (_facts(runtime, actor).get("hand", []) as Array).duplicate(true):
		var card := card_variant as Dictionary
		if int(card.get("primary_asset_cost", -1)) != 0:
			continue
		var card_id := str(card.get("instance_id", ""))
		var intent := dbg.call("create_intent", "request.affordability.cycle.%d.%s" % [int(runtime.get("_batch_number")), card_id.sha256_text().left(12)], actor, DbgCore.ACTION_PLAY_CARD, {"instance_id": card_id}, DbgCore.DECISION_PLAYER_EXPLICIT) as Dictionary
		var cycled := dbg.call("apply_intent", intent) as Dictionary
		if not bool(cycled.get("success", false)):
			return {"accepted": false, "reason_code": "natural_dbg_cycle_failed"}
	runtime.call("_clear_v075_submission_caches")
	for player_id in runtime.player_ids():
		if not bool(runtime.lock_player_submission(player_id).get("accepted", false)):
			return {"accepted": false, "reason_code": "natural_lock_failed"}
	var guard := 0
	while runtime.phase() == "resolving" and guard < 24:
		guard += 1
		if not bool(runtime.resolve_next_action().get("accepted", false)):
			return {"accepted": false, "reason_code": "natural_resolution_failed"}
	# ACTION_COMPLETE_BATCH owns refill/shuffle. End-maintenance merely closes
	# the editing window. Read the exact authoritative completion receipt which
	# production deck presentation also consumes; do not infer from UI/pile sizes.
	var complete_request_id := "intent.dbg.complete.%s.%d" % [actor, int(runtime.get("_batch_number"))]
	var complete_state := (dbg.call("core_authority_snapshot") as Dictionary).get("state", {}) as Dictionary
	var complete_receipt := (complete_state.get("receipt_journal", {}) as Dictionary).get(complete_request_id, {}) as Dictionary
	var reshuffled := bool(complete_receipt.get("success", false)) and int(complete_receipt.get("reshuffle_count", 0)) > 0
	if runtime.phase() == "maintenance":
		for player_id in runtime.player_ids():
			var finished := runtime.finish_maintenance(player_id) as Dictionary
			reshuffled = reshuffled or int(finished.get("reshuffle_count", 0)) > 0
			if not bool(finished.get("success", finished.get("accepted", false))):
				return {"accepted": false, "reason_code": "natural_maintenance_failed"}
	return {"accepted": runtime.phase() == "submission", "reshuffle_observed": reshuffled}


func _set_asset_fixture(runtime: Node, actor: String, life: int, technology: int) -> void:
	var current := runtime.get("_asset_state") as Dictionary
	var initial := {}
	for player_id in runtime.player_ids():
		var colors := _zero_colors()
		if player_id == actor:
			colors["life"] = life
			colors["technology"] = technology
		initial[player_id] = colors
	var fixture := AssetCore.create_state(str(current.get("batch_id", "")), runtime.player_ids(), runtime.get("_hidden_order") as Array, initial, {}, int(runtime.get("_opened_at_msec")))
	_expect(bool(AssetCore.validation_report(fixture).get("valid", false)), "controlled affordability fixture is a valid authoritative AssetCore state")
	runtime.set("_asset_state", fixture)
	runtime.call("_sync_asset_balances")
	runtime.call("_clear_v075_submission_caches")
	runtime.call("_invalidate_v075_snapshot_caches")


func _spend_one_technology_through_asset_core(runtime: Node, actor: String) -> void:
	var state := runtime.get("_asset_state") as Dictionary
	var cost := _zero_colors()
	cost["technology"] = 1
	var request := {
		"schema_version": AssetCore.SCHEMA_VERSION,
		"contract_id": AssetCore.PRIVATE_DIRECT_ACTION_RESERVATION_REQUEST_ID,
		"reservation_id": "reservation.private.direct.action.affordability",
		"request_id": "request.affordability.direct",
		"owner_player_id": actor,
		"source_instance_id": "source.affordability.direct",
		"source_generation": 1,
		"asset_snapshot_revision": int(state.get("revision", 0)),
		"asset_cost_by_color": cost,
		"purpose": "private_direct_action",
		"request_fingerprint": "affordability.direct".sha256_text(),
	}
	request["reservation_request_fingerprint"] = AssetCore._fingerprint(request)
	var prepared := AssetCore.prepare_private_direct_action_asset_reservation(state, request)
	_expect(bool(prepared.get("accepted", false)), "real AssetCore independently reserves a technology asset after public card queue")
	if not bool(prepared.get("accepted", false)):
		return
	var settlement := {
		"schema_version": AssetCore.SCHEMA_VERSION,
		"contract_id": AssetCore.PRIVATE_DIRECT_ACTION_SETTLEMENT_INTENT_ID,
		"settlement_intent_id": "settlement.affordability.direct",
		"reservation_id": request.get("reservation_id"),
		"request_id": request.get("request_id"),
		"owner_player_id": actor,
		"source_instance_id": request.get("source_instance_id"),
		"action": "commit",
		"asset_cost_by_color": cost,
		"full_reservation_release": false,
		"effect_receipt_id": "effect.affordability.direct",
	}
	settlement["settlement_fingerprint"] = AssetCore._fingerprint(settlement)
	var committed := AssetCore.commit_private_direct_action_asset_reservation(prepared.get("state", {}) as Dictionary, settlement)
	_expect(bool(committed.get("accepted", false)), "real AssetCore consumes the independent action's technology cost")
	if bool(committed.get("accepted", false)):
		runtime.set("_asset_state", (committed.get("state", {}) as Dictionary).duplicate(true))
		runtime.call("_sync_asset_balances")
		runtime.call("_clear_v075_submission_caches")
		runtime.call("_invalidate_v075_snapshot_caches")


func _card_affordability(runtime: Node, actor: String, card_id: String) -> Dictionary:
	var snapshot := runtime.call("player_snapshot", actor) as Dictionary
	var per_card := snapshot.get("submission_asset_affordability_by_card", {}) as Dictionary
	return per_card.get(card_id, {}) as Dictionary


func _queue(runtime: Node, actor: String, option: Dictionary) -> Dictionary:
	return runtime.queue_card_action(actor, str(option.get("card_instance_id", "")), str(option.get("target_slot_id", "")), {})


func _option(runtime: Node, actor: String, card_id: String) -> Dictionary:
	for value in runtime.legal_card_actions(actor):
		var option := value as Dictionary
		if str(option.get("card_instance_id", "")) == card_id:
			return option.duplicate(true)
	return {}


func _zero_cost_option(runtime: Node, actor: String) -> Dictionary:
	for value in runtime.legal_card_actions(actor):
		var option := value as Dictionary
		var card := runtime.call("_card_for_queued_action", actor, str(option.get("card_instance_id", ""))) as Dictionary
		if not card.is_empty() and int(card.get("primary_asset_cost", -1)) == 0:
			return option.duplicate(true)
	return {}


func _facts(runtime: Node, actor: String) -> Dictionary:
	return (runtime.call("_dbg_projection", actor) as Dictionary).get("facts", {}) as Dictionary


func _ownership(runtime: Node, actor: String) -> Dictionary:
	var dbg := (runtime.get("_dbg_by_player") as Dictionary).get(actor) as RefCounted
	return {
		"assets": (runtime.get("_asset_state") as Dictionary).duplicate(true),
		"queues": (runtime.get("_queued_by_player") as Dictionary).duplicate(true),
		"dbg": dbg.call("core_authority_snapshot"),
	}


func _has_card(cards: Array, card_id: String) -> bool:
	for value in cards:
		if str((value as Dictionary).get("instance_id", "")) == card_id:
			return true
	return false


func _all_in_hand(hand: Array, ids: Array[String]) -> bool:
	for card_id in ids:
		if not _has_card(hand, card_id):
			return false
	return true


func _zero_colors() -> Dictionary:
	var result := {}
	for color in AssetCore.COLORS:
		result[color] = 0
	return result


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _finish() -> void:
	print("V076_CARD_SUBMISSION_AFFORDABILITY_TEST|status=%s|passed=%d|total=%d|faults=%d|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, _faults.size(), JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)
