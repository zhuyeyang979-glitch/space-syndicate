extends SceneTree

# Isolated real AssetCore behavior only. This does not drive Main or claim
# natural gameplay, chapter completion, animation or performance acceptance.
const Core := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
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

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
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
	var public_result := Core.settle_next_action(state, "action.public.fixture", "success")
	_expect(bool(public_result.get("accepted", false)), "public action resolves once with both private missions pending")
	state = public_result.get("state", {}) as Dictionary
	var source := var_to_bytes(state)
	var refresh := Core.refresh_assets_after_batch(state)
	_expect(not bool(refresh.get("accepted", true)) and refresh.get("reason_code") == "reservation_settlement_incomplete", "batch refresh waits for actual private settlement instead of restoring resources early")
	_expect(var_to_bytes(state) == source, "blocked refresh never mutates reservations, resources or frozen GDP")
	var consumed := Core.commit_private_direct_action_asset_reservation(state, _settlement(false))
	_expect(bool(consumed.get("accepted", false)), "military can consume its preserved reservation after public resolution")
	state = consumed.get("state", {}) as Dictionary
	var assets_after_consume := (((state.get("players") as Dictionary).get(LOCAL) as Dictionary).get("assets") as Dictionary).duplicate(true)
	_expect(assets_after_consume == _colors(1), "public2 and private2 debit exactly four of five existing assets")
	var replay := Core.commit_private_direct_action_asset_reservation(state, _settlement(false))
	_expect(bool(replay.get("accepted", false)) and bool(replay.get("replayed", false)) and (((replay.get("state") as Dictionary).get("players") as Dictionary).get(LOCAL) as Dictionary).get("assets") == assets_after_consume, "replayed native consumption cannot debit military cost twice")
	var released := Core.release_monster_skill_asset_reservation(state, _settlement(true))
	_expect(bool(released.get("accepted", false)), "existing monster reservation releases through its native contract")
	state = released.get("state", {}) as Dictionary
	refresh = Core.refresh_assets_after_batch(state)
	_expect(bool(refresh.get("accepted", false)), "only actual private settlement permits one original frozen-GDP refresh")
	state = refresh.get("state", {}) as Dictionary
	_expect((((state.get("players") as Dictionary).get(LOCAL) as Dictionary).get("assets") as Dictionary) == _colors(2), "debit plus unchanged frozen snapshot gives one earned asset and no artificial refund")
	_expect(not bool(Core.refresh_assets_after_batch(state).get("accepted", true)), "the same completed public batch cannot refresh a second time")
	state = _reserved_state()
	var deadline := int((state.get("window") as Dictionary).get("deadline_ms", 0))
	var expired := core.close_expired_window(state, authority.issue(deadline + 1), {LOCAL: _colors(0), OTHER: _colors(0)}, [LOCAL, OTHER])
	_expect(bool(expired.get("accepted", false)), "genuine deadline also closes an unsubmitted public queue")
	state = expired.get("state", {}) as Dictionary
	reservations = ((state.get("players") as Dictionary).get(LOCAL) as Dictionary).get("reservations") as Dictionary
	_expect(reservations.has(PRIVATE) and reservations.has(MONSTER) and reservations.size() == 2 and Core._state_error(state).is_empty(), "automatic empty lock retains both private reservations and valid state")
	_finish()

func _reserved_state() -> Dictionary:
	var state := Core.create_state(BATCH, [LOCAL, OTHER], [LOCAL, OTHER], {LOCAL: _colors(5), OTHER: _colors(0)})
	var military := _reservation(false, int(state.get("revision", 0)))
	var reserved := Core.prepare_private_direct_action_asset_reservation(state, military)
	_expect(bool(reserved.get("accepted", false)), "real military reservation is prepared through its native contract")
	state = reserved.get("state", {}) as Dictionary
	var monster := _reservation(true, int(state.get("revision", 0)))
	reserved = Core.prepare_monster_skill_asset_reservation(state, monster)
	_expect(bool(reserved.get("accepted", false)), "existing private monster reservation is prepared through its native contract")
	return reserved.get("state", {}) as Dictionary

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
	print("V076_PRIVATE_PUBLIC_RESERVATION_LOCK_TEST|checks=%d|failures=%d|natural_gameplay=false|visual_acceptance=false" % [_checks, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)