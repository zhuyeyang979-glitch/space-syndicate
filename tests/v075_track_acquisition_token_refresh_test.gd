extends SceneTree

# Automated integration fixture. This is not natural-input or visual acceptance.
# All acquisitions use the formal composition/Flow and unchanged initial supply.
const COMPOSITION := preload("res://scenes/runtime/V075RuntimeComposition.tscn")
const TRACK_CORE := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const MATCH_SEED := 900626424
const FIXTURE_CLASS := "formal_composition_normal_genesis_track_token_regression"

var _checks := 0
var _failures: Array[String] = []
var _purchase_receipts: Array = []
var _token_ids: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var flow := COMPOSITION.instantiate()
	root.add_child(flow)
	await process_frame
	var composition_debug := flow.call("debug_snapshot") as Dictionary
	_expect(bool(composition_debug.get("composition_ready", false)), "formal composition is bound")
	var started := _submit(flow, "new_game.start", {
		"player_count": 4, "seed": MATCH_SEED, "map_seed": MATCH_SEED,
		"region_count": 16, "geography_complexity": "STANDARD",
		"land_ocean_profile": "BALANCED",
	})
	_expect(bool(started.get("accepted", false)), "normal 4p/16-region genesis commits: %s" % JSON.stringify(started))
	if not bool(started.get("accepted", false)):
		_finish(flow)
		return
	var runtime := flow.get_node("V075RuntimeOwner")
	var actor_id := str(runtime.call("local_player_id"))
	var core := runtime.get("_track_core") as RefCounted
	var port := runtime.get("_track_port") as RefCounted
	var dbg_by_player := runtime.get("_dbg_by_player") as Dictionary
	var dbg := dbg_by_player.get(actor_id) as RefCounted
	var cash_by_player := runtime.get("_cash_by_player") as Dictionary
	var cash := cash_by_player.get(actor_id) as RefCounted
	_expect(core != null and port != null and dbg != null and cash != null, "live track, acquisition port and real inventory/cash authorities are bound")
	if core == null or port == null or dbg == null or cash == null:
		_finish(flow)
		return
	var commodities := _claimable_commodities(core, actor_id)
	_expect(commodities.size() >= 3, "normal public local supply provides two purchases and a live reuse target")
	if commodities.size() < 3:
		_finish(flow)
		return
	var before_debug := runtime.call("debug_snapshot") as Dictionary
	var batch_number := int(before_debug.get("batch_number", -1))
	_expect(str(before_debug.get("phase", "")) == "submission", "purchases start in normal submission phase")
	var before_state := _authority_state(core)
	var before_inventory := _inventory_state(dbg)
	var before_cash := cash.call("capture_checkpoint_v1") as Dictionary
	var before_commits := (dbg.call("capture_checkpoint_v1") as Dictionary).get("commit_receipts", {}) as Dictionary
	var before_journal := port.call("capture_receipt_journal_v1") as Dictionary
	var first_id := str((commodities[0] as Dictionary).get("instance_id", ""))
	var second_id := str((commodities[1] as Dictionary).get("instance_id", ""))
	var third_id := str((commodities[2] as Dictionary).get("instance_id", ""))
	var first_source := core.call("visible_source_identity_v1", actor_id, first_id) as Dictionary
	var first_source_fingerprint := str(core.call("_intent_source_fingerprint", actor_id))
	_expect(not first_source.is_empty() and first_id != second_id, "first and second targets are distinct real visible instances")

	# Consecutive synchronous Flow submissions, with no phase/time/state injection.
	var first := _submit(flow, "track.acquire", {"source_instance_id": first_id})
	_purchase_receipts.append(first.duplicate(true))
	_expect(bool(first.get("accepted", false)), "first public free commodity purchase commits: %s" % JSON.stringify(first))
	var after_first := _authority_state(core)
	var first_record := _new_acquisition_record(before_state, after_first)
	_expect(not first_record.is_empty(), "first acquisition adds one authority journal record")
	_expect(_acquisition_count(after_first) == _acquisition_count(before_state) + 1, "first acquisition is recorded once")
	_expect(not _track_has(after_first, first_id), "first source leaves the live shared track")
	_expect(_claimable_has(core, actor_id, second_id), "second target remains live and claimable after the first purchase")
	var second := _submit(flow, "track.acquire", {"source_instance_id": second_id})
	_purchase_receipts.append(second.duplicate(true))
	_expect(bool(second.get("accepted", false)), "second same-batch public free commodity purchase commits: %s" % JSON.stringify(second))
	var after_second := _authority_state(core)
	var second_record := _new_acquisition_record(after_first, after_second)
	_expect(not second_record.is_empty(), "second acquisition adds one separate authority journal record")
	_expect(_acquisition_count(after_second) == _acquisition_count(before_state) + 2, "exactly two acquisition ledger records exist")
	var first_capability := str(first_record.get("consumed_capability_id", ""))
	var second_capability := str(second_record.get("consumed_capability_id", ""))
	var first_authorization := str(first_record.get("consumed_authorization_id", ""))
	var second_authorization := str(second_record.get("consumed_authorization_id", ""))
	_token_ids = [first_capability, second_capability]
	_expect(not first_capability.is_empty() and first_capability != second_capability, "two real purchases consume different capability IDs")
	_expect(not first_authorization.is_empty() and first_authorization != second_authorization, "two real purchases consume different authorization IDs")
	_expect(not _track_has(after_second, first_id) and not _track_has(after_second, second_id) and _track_has(after_second, third_id), "only the two purchased source instances leave the track")
	_expect(_track_size(after_second) == _track_size(before_state) - 2, "two purchases leave exactly two shared-track vacancies")
	var after_debug := runtime.call("debug_snapshot") as Dictionary
	_expect(int(after_debug.get("batch_number", -2)) == batch_number and str(after_debug.get("phase", "")) == "submission", "both purchases complete in the same normal action window")
	var after_inventory := _inventory_state(dbg)
	_expect((after_inventory.get("commodity_inventory", []) as Array).size() == (before_inventory.get("commodity_inventory", []) as Array).size() + 2, "real commodity inventory receives exactly two items")
	_expect((after_inventory.get("commodity_claim_history", []) as Array).size() == (before_inventory.get("commodity_claim_history", []) as Array).size() + 2, "real inventory history records each claim once")
	var after_commits := (dbg.call("capture_checkpoint_v1") as Dictionary).get("commit_receipts", {}) as Dictionary
	_expect(after_commits.size() == before_commits.size() + 2, "inventory participant finalizes exactly two reservations")
	_expect((cash.call("capture_checkpoint_v1") as Dictionary) == before_cash, "free commodity claims preserve the real cash authority")
	var after_journal := port.call("capture_receipt_journal_v1") as Dictionary
	var journal_rows := after_journal.get("composite_receipts", []) as Array
	_expect(journal_rows.size() == (before_journal.get("composite_receipts", []) as Array).size() + 2, "formal acquisition port commits exactly two composite receipts")
	for record in [first_record, second_record]:
		_expect(_once_finalized(journal_rows, str((record as Dictionary).get("request_id", ""))), "each request has one commodity participant commit with finalize_count=1")

	if first_record.is_empty() or second_record.is_empty():
		_finish(flow)
		return
	# Reconstitute the exact first intent from its actual consumed IDs and original
	# live source/fingerprint. Never assume the issuer's ID naming implementation.
	var original_auth := _authorization(runtime, actor_id, first_source, first_record)
	var original_intent := core.call("build_visible_acquisition_intent_v1", str(first_record.get("request_id", "")), actor_id, TRACK_CORE.ACTION_CLAIM_VISIBLE_COMMODITY, first_source, original_auth, int(first_record.get("source_revision", -1))) as Dictionary
	original_intent["source_core_fingerprint"] = first_source_fingerprint
	original_intent["intent_fingerprint"] = TRACK_CORE.fingerprint(original_intent, "intent_fingerprint")
	_expect(str(original_intent.get("intent_fingerprint", "")) == str(first_record.get("intent_fingerprint", "")), "reconstituted request/token matches the exact originally committed fingerprint")
	var before_replay := _authority_state(core)
	var inventory_before_replay := dbg.call("capture_checkpoint_v1") as Dictionary
	var original_receipt := core.call("authoritative_receipt_v1", str(first_record.get("request_id", ""))) as Dictionary
	var replay := core.call("apply_intent_v1", original_intent) as Dictionary
	_expect(replay == original_receipt and bool(replay.get("accepted", false)), "exact original request returns its cached receipt")
	_expect(_authority_state(core) == before_replay and (dbg.call("capture_checkpoint_v1") as Dictionary) == inventory_before_replay, "exact replay does not mutate track or credit inventory again")
	var original_port_receipt := _journal_receipt(journal_rows, str(first_record.get("request_id", "")))
	var port_replay := port.call("transact_v1", original_intent) as Dictionary
	_expect(port_replay == original_port_receipt, "formal transaction port also returns the original cached composite receipt")
	_expect(_authority_state(core) == before_replay and (dbg.call("capture_checkpoint_v1") as Dictionary) == inventory_before_replay and (port.call("capture_receipt_journal_v1") as Dictionary) == after_journal, "port replay preserves authority, inventory and receipt journal")

	# A new request for another real live source cannot reuse a consumed token.
	var third_source := core.call("visible_source_identity_v1", actor_id, third_id) as Dictionary
	var reused_auth := _authorization(runtime, actor_id, third_source, first_record)
	var reused_intent := core.call("build_visible_acquisition_intent_v1", "request.test.track.consumed_token_reuse", actor_id, TRACK_CORE.ACTION_CLAIM_VISIBLE_COMMODITY, third_source, reused_auth) as Dictionary
	_expect(not third_source.is_empty() and not reused_intent.is_empty(), "reuse rejection checks a valid new request for a still-live third source")
	var reused := core.call("apply_intent_v1", reused_intent) as Dictionary
	_expect(not bool(reused.get("accepted", true)) and str(reused.get("reason_code", "")) == "capability_already_consumed", "fresh request reusing the first consumed capability is rejected")
	var port_reuse := port.call("transact_v1", reused_intent) as Dictionary
	_expect(not bool(port_reuse.get("accepted", true)) and str(port_reuse.get("reason_code", "")) == "capability_already_consumed", "formal acquisition port preserves consumed-token rejection")
	_expect(_authority_state(core) == before_replay and (dbg.call("capture_checkpoint_v1") as Dictionary) == inventory_before_replay and (cash.call("capture_checkpoint_v1") as Dictionary) == before_cash and (port.call("capture_receipt_journal_v1") as Dictionary) == after_journal, "consumed-token rejection leaves all authorities and receipt ledgers unchanged")
	_finish(flow)


func _submit(flow: Node, kind: String, parameters: Dictionary) -> Dictionary:
	var intent := flow.call("issue_intent", kind, parameters) as Dictionary
	return flow.call("submit_intent", intent) as Dictionary


func _authority_state(core: RefCounted) -> Dictionary:
	return ((core.call("core_authority_v1") as Dictionary).get("authority_state", {}) as Dictionary).duplicate(true)


func _inventory_state(dbg: RefCounted) -> Dictionary:
	return ((dbg.call("core_authority_snapshot") as Dictionary).get("state", {}) as Dictionary).duplicate(true)


func _claimable_commodities(core: RefCounted, actor_id: String) -> Array:
	var projection := core.call("player_projection_v1", actor_id) as Dictionary
	var own_items := (projection.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array
	var result: Array = []
	for variant in own_items:
		var item := variant as Dictionary
		if str(item.get("card_kind", "")) == "commodity_card" and bool(item.get("claimable", false)):
			result.append(item.duplicate(true))
	return result


func _claimable_has(core: RefCounted, actor_id: String, instance_id: String) -> bool:
	for variant in _claimable_commodities(core, actor_id):
		if str((variant as Dictionary).get("instance_id", "")) == instance_id:
			return true
	return false


func _new_acquisition_record(before: Dictionary, after: Dictionary) -> Dictionary:
	var prior := before.get("processed_requests", {}) as Dictionary
	var processed := after.get("processed_requests", {}) as Dictionary
	var result: Dictionary = {}
	for key in processed.keys():
		var record := processed.get(key, {}) as Dictionary
		if not prior.has(key) and str(record.get("action_id", "")) == TRACK_CORE.ACTION_CLAIM_VISIBLE_COMMODITY:
			if not result.is_empty():
				return {}
			result = record.duplicate(true)
			result["request_id"] = str(key)
	return result


func _acquisition_count(state: Dictionary) -> int:
	var result := 0
	for variant in (state.get("processed_requests", {}) as Dictionary).values():
		if str((variant as Dictionary).get("action_id", "")) == TRACK_CORE.ACTION_CLAIM_VISIBLE_COMMODITY:
			result += 1
	return result


func _track_has(state: Dictionary, instance_id: String) -> bool:
	for variant in (state.get("track_state", {}) as Dictionary).get("items", []) as Array:
		if str((variant as Dictionary).get("instance_id", "")) == instance_id:
			return true
	return false


func _track_size(state: Dictionary) -> int:
	return ((state.get("track_state", {}) as Dictionary).get("items", []) as Array).size()


func _authorization(runtime: Node, actor_id: String, source: Dictionary, record: Dictionary) -> Dictionary:
	var routers := runtime.get("_acquisition_routers") as Dictionary
	var inventory_router := routers.get("commodity_slot") as RefCounted
	return TRACK_CORE.seal_viewer_segment_authorization_v1({
		"schema_version": TRACK_CORE.SCHEMA_VERSION,
		"capability_id": str(record.get("consumed_capability_id", "")),
		"authorization_id": str(record.get("consumed_authorization_id", "")),
		"authorization_authority_id": str(runtime.call("_runtime_track_authorization_authority_id")),
		"authorized_actor_id": actor_id,
		"authorized_source_identity_id": str(source.get("source_identity_id", "")),
		"authorized_source_instance_id": str(source.get("source_instance_id", "")),
		"authorized_segment_owner_id": actor_id,
		"source_track_revision": int(source.get("source_track_revision", -1)),
		"inventory_authority_id": str(inventory_router.call("acquisition_authority_id_v1")),
		"cash_authority_id": "authority.none",
	})


func _journal_receipt(rows: Array, request_id: String) -> Dictionary:
	for variant in rows:
		var receipt := variant as Dictionary
		if str(receipt.get("request_id", "")) == request_id:
			return receipt.duplicate(true)
	return {}


func _once_finalized(rows: Array, request_id: String) -> bool:
	var matches := 0
	for variant in rows:
		var receipt := variant as Dictionary
		if str(receipt.get("request_id", "")) != request_id:
			continue
		matches += 1
		var commits := receipt.get("participant_commits", []) as Array
		if not bool(receipt.get("accepted", false)) or not bool(receipt.get("external_participants_finalized", false)) or commits.size() != 1:
			return false
		var commit := commits[0] as Dictionary
		if str(commit.get("participant_role", "")) != "commodity_slot" or int(commit.get("finalize_count", -1)) != 1:
			return false
	return matches == 1


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error("V075 TRACK ACQUISITION TOKEN REFRESH: %s" % message)


func _finish(flow: Node) -> void:
	flow.free()
	print("V075_TRACK_ACQUISITION_TOKEN_REFRESH|status=%s|fixture_class=%s|passed=%d|total=%d|seed=%d|players=4|regions=16|natural_gameplay=false|production_green=false|human_green=false|receipts=%s|consumed_capability_ids=%s|details=%s" % ["PASS" if _failures.is_empty() else "FAIL", FIXTURE_CLASS, _checks - _failures.size(), _checks, MATCH_SEED, JSON.stringify(_purchase_receipts), JSON.stringify(_token_ids), JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)
