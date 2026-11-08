extends SceneTree

# Isolated real AssetCore lifecycle. Byte parity is checked against the frozen
# legacy constructors, not just against two getters sharing the new builder.
# No natural match, whole-frame performance or visual acceptance is claimed.
const Core := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const Legacy := preload("res://tests/support/v076_same_call_asset_batch_projection_reference.gd")
const LOCAL := "player.local"
const OTHER := "player.other"
const BATCH := "batch.private-public-lock.fixture"
const PRIVATE := "reservation.private.direct.action.fixture"
const MONSTER := "reservation.monster.skill.fixture"

class TrustedTime extends RefCounted:
	var ledger: Dictionary = {}
	var sequence := 0
	func issue(at: int) -> Dictionary:
		sequence += 1
		var result := {"schema_version": 1, "interface_id": Core.TIME_ATTESTATION_INTERFACE_ID, "attestation_id": "time.lock.fixture.%d" % sequence, "observed_at_ms": at}
		result["attestation_fingerprint"] = Core._fingerprint(result)
		ledger[result.get("attestation_id")] = result.duplicate(true)
		return result
	func authoritative_time_attestation_v1(id: String) -> Dictionary:
		return (ledger.get(id, {}) as Dictionary).duplicate(true)

var _checks := 0
var _failures: Array[String] = []
var _phase_rows: Array[Dictionary] = []
var _negative_rows: Array[Dictionary] = []
var _counted: RefCounted

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_counted = _make_counted_core()
	if _counted == null:
		_finish()
		return
	var core := Core.new()
	var authority := TrustedTime.new()
	_expect(bool(core.bind_time_attestation_authority(authority).get("bound", false)), "real core binds actual lookup-backed clock attestation")
	var state := _reserved_state()
	if state.is_empty():
		_finish()
		return
	var before := var_to_bytes(state)
	var binding := Core.build_target_binding("target.binding.public", ["facility.slot.public"], 1)
	var cost := _colors(2)
	cost["any"] = 0
	var action := Core.build_prebound_action("action.public.fixture", "normal_card", "card.public.fixture", 0, "facility.paid.fixture", binding, "facility.build_new", cost, _colors(0))
	var intent := Core.build_lock_intent("intent.public.lock.local", BATCH, LOCAL, 1, [action])
	var local_lock := core.lock_player_queue(state, intent, _colors(Core.DEFAULT_GDP_MILLI_PER_ASSET), authority.issue(1), [LOCAL, OTHER])
	_expect(bool(local_lock.get("accepted", false)), "ordinary full-cost nonempty public lock accepts only remaining unreserved assets")
	_expect(var_to_bytes(state) == before, "locking detaches its result and preserves source state")
	state = local_lock.get("state", {}) as Dictionary
	if state.is_empty():
		_finish()
		return
	_checkpoint(state, "public_local_locked")
	_negative_matrix(state)
	var local := (state.get("players") as Dictionary).get(LOCAL) as Dictionary
	var reservations := local.get("reservations") as Dictionary
	_expect(reservations.has(PRIVATE) and reservations.get(PRIVATE) == _colors(2), "public lock retains the exact pending military cost")
	_expect(reservations.has(MONSTER) and reservations.get(MONSTER) == _colors(1), "public lock also retains the existing private monster reservation")
	_expect(reservations.has("action.public.fixture") and reservations.size() == 3, "public action and both private reservations coexist separately")
	_expect(local.get("reserved_totals") == _colors(5) and local.get("assets") == _colors(5), "full lock neither debits nor refunds either private cost")
	_expect(Core._state_error(state).is_empty(), "combined public/private reservation state remains canonical")
	var other_lock := core.lock_player_queue(state, Core.build_lock_intent("intent.public.lock.other", BATCH, OTHER, 2, []), _colors(0), authority.issue(2), [LOCAL, OTHER])
	_expect(bool(other_lock.get("accepted", false)), "opponent normal empty lock finalizes the same public authority queue")
	state = other_lock.get("state", {}) as Dictionary
	_checkpoint(state, "public_all_locked")
	_poison_public_queue(state)
	var public_result := Core.settle_next_action(state, "action.public.fixture", "success")
	_expect(bool(public_result.get("accepted", false)), "public action resolves once with both private missions pending")
	state = public_result.get("state", {}) as Dictionary
	_checkpoint(state, "public_settled_private_pending")
	var source := var_to_bytes(state)
	var refresh := Core.refresh_assets_after_batch(state)
	_expect(not bool(refresh.get("accepted", true)) and refresh.get("reason_code") == "reservation_settlement_incomplete", "batch refresh waits for actual private settlement instead of restoring resources early")
	_expect(var_to_bytes(state) == source, "blocked refresh never mutates reservations, resources or frozen GDP")
	var consumed := Core.commit_private_direct_action_asset_reservation(state, _settlement(false))
	_expect(bool(consumed.get("accepted", false)), "military can consume its preserved reservation after public resolution")
	state = consumed.get("state", {}) as Dictionary
	_checkpoint(state, "private_direct_consumed")
	var assets_after_consume := (((state.get("players") as Dictionary).get(LOCAL) as Dictionary).get("assets") as Dictionary).duplicate(true)
	_expect(assets_after_consume == _colors(1), "public2 and private2 debit exactly four of five existing assets")
	var replay := Core.commit_private_direct_action_asset_reservation(state, _settlement(false))
	_expect(bool(replay.get("accepted", false)) and bool(replay.get("replayed", false)) and (((replay.get("state") as Dictionary).get("players") as Dictionary).get(LOCAL) as Dictionary).get("assets") == assets_after_consume, "replayed native consumption cannot debit military cost twice")
	var released := Core.release_monster_skill_asset_reservation(state, _settlement(true))
	_expect(bool(released.get("accepted", false)), "existing monster reservation releases through its native contract")
	state = released.get("state", {}) as Dictionary
	_checkpoint(state, "monster_released")
	refresh = Core.refresh_assets_after_batch(state)
	_expect(bool(refresh.get("accepted", false)), "only actual private settlement permits one original frozen-GDP refresh")
	state = refresh.get("state", {}) as Dictionary
	_checkpoint(state, "assets_refreshed")
	_expect((((state.get("players") as Dictionary).get(LOCAL) as Dictionary).get("assets") as Dictionary) == _colors(2), "debit plus unchanged frozen snapshot gives one earned asset and no artificial refund")
	_expect(not bool(Core.refresh_assets_after_batch(state).get("accepted", true)), "the same completed public batch cannot refresh a second time")
	state = _reserved_state()
	var deadline := int((state.get("window") as Dictionary).get("deadline_ms", 0))
	var expired := core.close_expired_window(state, authority.issue(deadline + 1), {LOCAL: _colors(0), OTHER: _colors(0)}, [LOCAL, OTHER])
	_expect(bool(expired.get("accepted", false)), "genuine deadline also closes an unsubmitted public queue")
	state = expired.get("state", {}) as Dictionary
	_checkpoint(state, "deadline_empty_lock_private_pending")
	reservations = ((state.get("players") as Dictionary).get(LOCAL) as Dictionary).get("reservations") as Dictionary
	_expect(reservations.has(PRIVATE) and reservations.has(MONSTER) and reservations.size() == 2 and Core._state_error(state).is_empty(), "automatic empty lock retains both private reservations and valid state")
	_finish()

func _reserved_state() -> Dictionary:
	var state := Core.create_state(BATCH, [LOCAL, OTHER], [LOCAL, OTHER], {LOCAL: _colors(5), OTHER: _colors(0)})
	_checkpoint(state, "initial")
	var military := _reservation(false, int(state.get("revision", 0)))
	var reserved := Core.prepare_private_direct_action_asset_reservation(state, military)
	_expect(bool(reserved.get("accepted", false)), "real military reservation is prepared through its native contract")
	state = reserved.get("state", {}) as Dictionary
	_checkpoint(state, "private_direct_reserved")
	var monster := _reservation(true, int(state.get("revision", 0)))
	reserved = Core.prepare_monster_skill_asset_reservation(state, monster)
	_expect(bool(reserved.get("accepted", false)), "existing private monster reservation is prepared through its native contract")
	state = reserved.get("state", {}) as Dictionary
	_checkpoint(state, "both_private_reserved")
	return state

func _reservation(monster: bool, revision: int) -> Dictionary:
	var result := {"schema_version": 1, "contract_id": Core.MONSTER_SKILL_RESERVATION_REQUEST_ID if monster else Core.PRIVATE_DIRECT_ACTION_RESERVATION_REQUEST_ID, "reservation_id": MONSTER if monster else PRIVATE, "request_id": "request.monster.fixture" if monster else "request.military.fixture", "owner_player_id": LOCAL, "source_instance_id": "card.monster.fixture" if monster else "card.military.fixture", "source_generation": 1, "asset_snapshot_revision": revision, "asset_cost_by_color": _colors(1 if monster else 2), "purpose": "monster_private_instant_skill" if monster else "private_direct_action", "request_fingerprint": "a".repeat(64)}
	result["reservation_request_fingerprint"] = Core._fingerprint(result)
	return result

func _settlement(monster: bool) -> Dictionary:
	var result := {"schema_version": 1, "contract_id": Core.MONSTER_SKILL_SETTLEMENT_INTENT_ID if monster else Core.PRIVATE_DIRECT_ACTION_SETTLEMENT_INTENT_ID, "settlement_intent_id": "settlement.release.monster.fixture" if monster else "settlement.consume.military.fixture", "reservation_id": MONSTER if monster else PRIVATE, "request_id": "request.monster.fixture" if monster else "request.military.fixture", "owner_player_id": LOCAL, "source_instance_id": "card.monster.fixture" if monster else "card.military.fixture", "action": "release" if monster else "commit", "asset_cost_by_color": _colors(1 if monster else 2), "full_reservation_release": monster, "effect_receipt_id": "effect.receipt.monster.fixture" if monster else "effect.receipt.military.fixture"}
	result["settlement_fingerprint"] = Core._fingerprint(result)
	return result

func _colors(industry: int) -> Dictionary:
	return {"life": 0, "energy": 0, "industry": industry, "technology": 0, "commerce": 0, "shipping": 0}

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _finish() -> void:
	print("V076_SAME_CALL_ASSET_BATCH_PROJECTION_TEST|checks=%d|failures=%d|natural_gameplay=false|visual_acceptance=false" % [_checks, _failures.size()])
	print("SAME_CALL_ASSET_BATCH_PHASES|" + JSON.stringify(_phase_rows))
	print("SAME_CALL_ASSET_BATCH_NEGATIVES|" + JSON.stringify(_negative_rows))
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _make_counted_core() -> RefCounted:
	# Instrument only an in-memory test clone, leaving production state and code
	# untouched. The counter measures complete _state_error entries, not time.
	var source := FileAccess.get_file_as_string("res://scripts/v07_semantic/v07_asset_batch_core.gd").replace("\r\n", "\n")
	var audit_anchor := "static func _state_error(value: Variant) -> String:\n"
	_expect(source.count(audit_anchor) == 1, "test instrumentation has one exact state-audit anchor")
	_expect(source.count("class_name V07AssetBatchCore") == 1, "test clone has one exact class-name anchor")
	if source.count(audit_anchor) != 1 or source.count("class_name V07AssetBatchCore") != 1:
		return null
	source = source.replace("class_name V07AssetBatchCore", "static var _same_call_test_audits := 0")
	source = source.replace(audit_anchor, audit_anchor + "\t_same_call_test_audits += 1\n")
	source += "\n\nstatic func same_call_test_reset_audits() -> void:\n\t_same_call_test_audits = 0\n\n\nstatic func same_call_test_audits() -> int:\n\treturn _same_call_test_audits\n"
	var script := GDScript.new()
	script.source_code = source
	var reload_result := script.reload()
	_expect(reload_result == OK, "instrumented native Core compiles in memory")
	return script.new() as RefCounted if reload_result == OK else null


func _checkpoint(state: Dictionary, label: String) -> void:
	_expect(not state.is_empty() and Core._state_error(state).is_empty(), label + " is native canonical state")
	if state.is_empty() or not Core._state_error(state).is_empty():
		return
	var source_before := var_to_bytes(state)
	var asset_authority_before := var_to_bytes(Core.asset_core_authority(state))
	var batch_authority_before := var_to_bytes(Core.batch_core_authority(state))
	for viewer: String in [LOCAL, OTHER]:
		var asset_before: Dictionary = Legacy._legacy_asset_view_contract(state, viewer, Core.ASSET_PLAYER_PROJECTION_ID)
		var batch_before: Dictionary = Legacy._legacy_batch_view_contract(state, viewer, Core.BATCH_PLAYER_PROJECTION_ID)
		var bundle := Core.asset_batch_player_projection(state, viewer)
		_expect(bundle.keys() == ["six_color_assets", "card_batch"], label + " bundle exposes exactly the two original projections")
		var asset := bundle.get("six_color_assets", {}) as Dictionary
		var batch := bundle.get("card_batch", {}) as Dictionary
		_expect(var_to_bytes(asset) == var_to_bytes(asset_before), label + " " + viewer + " asset DTO bytes equal frozen legacy")
		_expect(var_to_bytes(batch) == var_to_bytes(batch_before), label + " " + viewer + " batch DTO bytes equal frozen legacy")
		_expect(var_to_bytes(Core.asset_player_projection(state, viewer)) == var_to_bytes(asset_before), label + " individual asset API retains exact legacy bytes")
		_expect(var_to_bytes(Core.batch_player_projection(state, viewer)) == var_to_bytes(batch_before), label + " individual batch API retains exact legacy bytes")
		_expect(var_to_bytes(Core.asset_ai_observation(state, viewer)) == var_to_bytes(Legacy._legacy_asset_view_contract(state, viewer, Core.ASSET_AI_OBSERVATION_ID)), label + " asset AI API retains exact legacy bytes")
		_expect(var_to_bytes(Core.batch_ai_observation(state, viewer)) == var_to_bytes(Legacy._legacy_batch_view_contract(state, viewer, Core.BATCH_AI_OBSERVATION_ID)), label + " batch AI API retains exact legacy bytes")
		_expect(asset.get("viewer_id") == viewer and batch.get("viewer_id") == viewer, label + " both DTOs retain requested viewer")
		_expect(asset.get("state_revision") == state.get("revision") and batch.get("state_revision") == state.get("revision"), label + " both DTOs read this same revision")
		var player := (state.get("players") as Dictionary).get(viewer) as Dictionary
		_expect(asset.get("own_exact_assets") == player.get("assets") and batch.get("own_reserved_costs") == player.get("reservations"), label + " exposes only this viewer's native private resources")
		if viewer == OTHER:
			_expect(not (asset.get("own_reservations") as Dictionary).has(PRIVATE) and not (batch.get("own_reserved_costs") as Dictionary).has(MONSTER), label + " rival DTO never receives local private holds")
		for public_row: Dictionary in batch.get("anonymous_public_queue", []) as Array:
			_expect(not public_row.has("actor_id") and not public_row.has("owner_player_id") and not public_row.has("lock_fingerprint"), label + " anonymous public queue retains privacy")
		_counted.call("same_call_test_reset_audits")
		var counted_asset := _counted.call("asset_player_projection", state, viewer) as Dictionary
		var counted_batch := _counted.call("batch_player_projection", state, viewer) as Dictionary
		var individual_audits := int(_counted.call("same_call_test_audits"))
		_counted.call("same_call_test_reset_audits")
		var counted_bundle := _counted.call("asset_batch_player_projection", state, viewer) as Dictionary
		var bundled_audits := int(_counted.call("same_call_test_audits"))
		_expect(individual_audits == 2 and bundled_audits == 1, label + " two standalone reads audit twice; same-call bundle audits once")
		_expect(var_to_bytes(counted_asset) == var_to_bytes(asset_before) and var_to_bytes(counted_batch) == var_to_bytes(batch_before) and var_to_bytes(counted_bundle) == var_to_bytes(bundle), label + " counter instrumentation preserves projection bytes")
		_phase_rows.append({"phase": label, "viewer": viewer, "revision": state.get("revision"), "individual_state_audits": individual_audits, "bundle_state_audits": bundled_audits, "asset_fingerprint": asset.get("projection_fingerprint"), "batch_fingerprint": batch.get("projection_fingerprint")})
		var batch_reservations_before := var_to_bytes(batch.get("own_reserved_costs"))
		(asset.get("own_reservations") as Dictionary).clear()
		_expect(var_to_bytes(batch.get("own_reserved_costs")) == batch_reservations_before, label + " the two sealed DTOs do not alias private reservations")
		(asset.get("own_exact_assets") as Dictionary)["industry"] = 999
		(batch.get("own_reserved_costs") as Dictionary).clear()
		_expect(var_to_bytes(state) == source_before, label + " mutating returned DTOs never changes authority")
		_expect(var_to_bytes(Core.asset_batch_player_projection(state, viewer).get("six_color_assets")) == var_to_bytes(asset_before), label + " later read detaches asset output")
		_expect(var_to_bytes(Core.asset_batch_player_projection(state, viewer).get("card_batch")) == var_to_bytes(batch_before), label + " later read detaches batch output")
	_expect(var_to_bytes(state) == source_before and var_to_bytes(Core.asset_core_authority(state)) == asset_authority_before and var_to_bytes(Core.batch_core_authority(state)) == batch_authority_before, label + " leaves all authoritative bytes, receipts and event order unchanged")
	_expect(Core.asset_batch_player_projection(state, "").is_empty() and Core.asset_batch_player_projection(state, "player.unknown").is_empty(), label + " unknown/empty viewers fail closed")
	_expect(Core._player_view_contracts(state, LOCAL, "", "").is_empty() and Core._player_view_contracts(state, LOCAL, "poison.asset", Core.BATCH_PLAYER_PROJECTION_ID).is_empty() and Core._player_view_contracts(state, LOCAL, Core.ASSET_PLAYER_PROJECTION_ID, "poison.batch").is_empty(), label + " directly callable internal entry rejects empty/unknown contract selectors")


func _negative_matrix(state: Dictionary) -> void:
	_negative({}, "empty_state")
	var bad := state.duplicate(true)
	bad.erase("players")
	_negative(bad, "missing_state_fields")
	bad = state.duplicate(true)
	bad["extra_private_field"] = {"secret": 1}
	_negative(bad, "extra_state_fields")
	bad = state.duplicate(true)
	bad["balance_profile_fingerprint"] = "a".repeat(64)
	_negative(bad, "wrong_profile_seal")
	bad = state.duplicate(true)
	(((bad.get("players") as Dictionary).get(OTHER) as Dictionary).get("assets") as Dictionary)["industry"] = Core.ASSET_CAP + 1
	_negative(bad, "invalid_rival_asset_cap")
	bad = state.duplicate(true)
	(((bad.get("players") as Dictionary).get(OTHER) as Dictionary).get("assets") as Dictionary)["industry"] = 1.5
	_negative(bad, "invalid_rival_asset_type")
	bad = state.duplicate(true)
	(((bad.get("players") as Dictionary).get(LOCAL) as Dictionary).get("reserved_totals") as Dictionary)["industry"] = 0
	_negative(bad, "private_reservation_total_mismatch")
	bad = state.duplicate(true)
	((bad.get("receipts") as Array)[0] as Dictionary)["receipt_fingerprint"] = "a".repeat(64)
	_negative(bad, "poisoned_native_receipt_seal")
	bad = state.duplicate(true)
	(bad.get("receipts") as Array).pop_front()
	_negative(bad, "missing_receipt_history")
	bad = state.duplicate(true)
	var ledger := bad.get("intent_receipt_ledger") as Dictionary
	var ledger_key: Variant = ledger.keys()[0]
	(ledger.get(ledger_key) as Dictionary)["intent_fingerprint"] = "a".repeat(64)
	_negative(bad, "poisoned_intent_receipt_ledger")
	bad = state.duplicate(true)
	var original_id := str((bad.get("seen_intent_ids") as Array)[0])
	var substituted_id := "intent.same-call.forged.substitution"
	(bad.get("seen_intent_ids") as Array)[0] = substituted_id
	ledger = bad.get("intent_receipt_ledger") as Dictionary
	var entry := (ledger.get(original_id) as Dictionary).duplicate(true)
	ledger.erase(original_id)
	entry["intent_id"] = substituted_id
	for receipt: Dictionary in bad.get("receipts") as Array:
		if receipt.get("receipt_id") != entry.get("receipt_id"):
			continue
		receipt["intent_id"] = substituted_id
		receipt.erase("receipt_fingerprint")
		receipt["receipt_fingerprint"] = Core._fingerprint(receipt)
		entry["receipt_fingerprint"] = receipt.get("receipt_fingerprint")
	ledger[substituted_id] = entry
	_negative(bad, "coordinated_resealed_receipt_and_ledger_substitution")
	bad = state.duplicate(true)
	var node := RefCounted.new()
	(((bad.get("players") as Dictionary).get(OTHER) as Dictionary).get("assets") as Dictionary)["industry"] = node
	_negative(bad, "non_pure_rival_object")
	# A fresh call must inspect the same dictionary after mutation even when its
	# revision and identity are unchanged. No cross-request cache is permitted.
	bad = state.duplicate(true)
	_expect(not Core.asset_batch_player_projection(bad, LOCAL).is_empty(), "same-object probe first reads valid native authority")
	var revision: Variant = bad.get("revision")
	(((bad.get("players") as Dictionary).get(OTHER) as Dictionary).get("assets") as Dictionary)["industry"] = Core.ASSET_CAP + 1
	_expect(bad.get("revision") == revision, "same-object poison preserves revision")
	_negative(bad, "same_object_same_revision_next_request")


func _poison_public_queue(state: Dictionary) -> void:
	var bad := state.duplicate(true)
	var queue := bad.get("authority_queue") as Array
	_expect(not queue.is_empty(), "public queue poison uses an actual native locked action")
	if queue.is_empty():
		return
	((queue[0] as Dictionary).get("public") as Dictionary)["owner_player_id"] = LOCAL
	_negative(bad, "poisoned_public_anonymity")
	bad = state.duplicate(true)
	bad["resolution_cursor"] = (bad.get("authority_queue") as Array).size()
	_negative(bad, "resolution_cursor_without_settlement")


func _negative(state: Dictionary, label: String) -> void:
	_expect(not Core._state_error(state).is_empty(), label + " invalid fixture is actually rejected by full native validator")
	var source_before := var_to_bytes(state)
	for viewer: String in [LOCAL, OTHER, "player.unknown"]:
		_expect(Legacy._legacy_asset_view_contract(state, viewer, Core.ASSET_PLAYER_PROJECTION_ID).is_empty() and Legacy._legacy_batch_view_contract(state, viewer, Core.BATCH_PLAYER_PROJECTION_ID).is_empty(), label + " legacy getters reject for every viewer")
		_expect(Core.asset_player_projection(state, viewer).is_empty() and Core.batch_player_projection(state, viewer).is_empty(), label + " individual getters retain full rejection")
		_expect(Core.asset_batch_player_projection(state, viewer).is_empty(), label + " combined public API fails closed")
		_expect(Core._player_view_contracts(state, viewer, Core.ASSET_PLAYER_PROJECTION_ID, Core.BATCH_PLAYER_PROJECTION_ID).is_empty(), label + " directly callable internal entry cannot bypass validator")
		_counted.call("same_call_test_reset_audits")
		_expect((_counted.call("asset_batch_player_projection", state, viewer) as Dictionary).is_empty(), label + " instrumented bundle also rejects")
		var audits := int(_counted.call("same_call_test_audits"))
		_expect(audits == 1, label + " negative call performs one actual full-state audit")
		_negative_rows.append({"case": label, "viewer": viewer, "state_audits": audits})
	_expect(var_to_bytes(state) == source_before, label + " rejecting read leaves poisoned source unchanged")
