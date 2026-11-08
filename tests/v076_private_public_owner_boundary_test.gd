extends SceneTree

# Isolated component fixture, not Main or natural gameplay. Public actions and
# private reservation requests are fixture inputs to real native Core APIs.
# Military travel/execution and CombatOwner monster safe-boundary drain are not
# covered: the injected monster hold is released through real AssetCore first.
# Owner resolve/complete, AssetCore, TrackCore, DBG and Kernel are never mocked.
const RuntimeOwner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Core := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const TrackCore := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const DbgCore := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const BatchCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const FacilityCore := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Kernel := preload("res://scripts/v076/simulation/v076_deterministic_kernel.gd")
const PrivateReducer := preload("res://scripts/v076/direct_action/v076_private_direct_action_reducer_v1.gd")
const LOCAL := "player.local"
const OTHER := "player.other"
const THIRD := "player.third"
const PLAYERS := [LOCAL, OTHER, THIRD]
const MATCH := "fixture.private.public.owner"
const BATCH := "batch.fixture.private.public.owner.0001"
const ACTION := "action.public.fixture"
const PRIVATE := "reservation.private.direct.action.fixture"
const MONSTER := "reservation.monster.skill.fixture"

class TrustedTime extends RefCounted:
	# Fixture authority for native public-lock attestation lookup, not a Main clock.
	var ledger: Dictionary = {}
	func issue(at: int) -> Dictionary:
		var value := {"schema_version": 1, "interface_id": Core.TIME_ATTESTATION_INTERFACE_ID, "attestation_id": "time.owner.boundary.%d" % at, "observed_at_ms": at}
		value["attestation_fingerprint"] = Core._fingerprint(value)
		ledger[value.get("attestation_id")] = value.duplicate(true)
		return value
	func authoritative_time_attestation_v1(id: String) -> Dictionary:
		return (ledger.get(id, {}) as Dictionary).duplicate(true)

class BoundaryOwner extends RuntimeOwner:
	var presentation_emits := 0
	var solar_updates := 0
	func install(assets: Dictionary, public_batch: Dictionary, track: RefCounted, decks: Dictionary) -> void:
		_match_id = MATCH
		_local_player_id = LOCAL
		_player_ids.assign(PLAYERS)
		_batch_number = 1
		_phase = "submission"
		_asset_state = assets.duplicate(true)
		_facility_state = public_batch.duplicate(true)
		_track_core = track
		_dbg_by_player = decks.duplicate()
		_sync_asset_balances()
	func install_native_asset_result(result: Dictionary) -> void:
		_asset_state = (result.get("state", {}) as Dictionary).duplicate(true)
		_sync_asset_balances()
	func _emit_local_state() -> void:
		presentation_emits += 1
	func _update_region_solar() -> void:
		solar_updates += 1

class TickConsumer extends RefCounted:
	var owner: BoundaryOwner
	var kernel: Node
	var consumed: Array[Dictionary] = []
	var acknowledgements: Array[Dictionary] = []
	func on_tick(tick: int) -> void:
		var result := owner.consume_v076_committed_tick(tick)
		consumed.append(result.duplicate(true))
		if not bool(result.get("accepted", false)):
			kernel.call("halt_failed_tick_consumer", "fixture_owner_rejected_tick")
			return
		var ack := kernel.call("acknowledge_committed_tick", Callable(self, "on_tick"), tick) as Dictionary
		acknowledgements.append(ack.duplicate(true))
		if not bool(ack.get("accepted", false)):
			kernel.call("halt_failed_tick_consumer", "fixture_ack_rejected")

var _checks := 0
var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_military_wait()
	_test_no_military()
	print("V076_PRIVATE_PUBLIC_OWNER_BOUNDARY_TEST|checks=%d|failures=%d|component_fixture=true|native_military_timeline=false|combat_safe_boundary=false|natural_gameplay=false" % [_checks, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)

func _test_military_wait() -> void:
	var fixture := _fixture(true)
	if fixture.is_empty():
		return
	var owner := fixture.get("owner") as BoundaryOwner
	var kernel := fixture.get("kernel") as Node
	var consumer := fixture.get("consumer") as TickConsumer
	var public_before := var_to_bytes(owner.get("_facility_state"))
	var before := _authority_bytes(fixture)
	_expect(not ((kernel.call("world_phase_snapshot") as Dictionary).get("phase", {}) as Dictionary).is_empty(), "public resolving starts with its real world-clock freeze")
	owner.call("_complete_batch_resolution")
	_expect(_authority_bytes(fixture) == before and owner.presentation_emits == 0 and owner.solar_updates == 0, "pending military entry guard performs no completion work")
	for expected_tick in [1, 2]:
		_advance(fixture, expected_tick)
		_expect(str(owner.get("_phase")) == "resolving" and _authority_bytes(fixture) == before, "committed tick %d waits without Asset/Track/DBG/public mutation" % expected_tick)
		var waiting_clock := kernel.call("world_phase_snapshot") as Dictionary
		_expect((waiting_clock.get("phase", {}) as Dictionary).is_empty() and int(waiting_clock.get("world_tick", -1)) == expected_tick, "exhausted public resolution releases world time for native private commands while Owner keeps waiting")
		_expect(((kernel.get("_world_time") as Dictionary).get("completed_phases", {}) as Dictionary).size() == 1, "only the original resolving clock phase closes once while pending")
		_expect(owner.presentation_emits == 0 and owner.solar_updates == 0 and int(owner.get("_v076_deck_lifecycle_receipt_count")) == 0, "pending military performs no refresh presentation, solar update or draw emission")
	var assets := owner.get("_asset_state") as Dictionary
	var released := Core.release_monster_skill_asset_reservation(assets, _settlement(true))
	_expect(bool(released.get("accepted", false)), "component-injected monster hold settles through the actual Core release API")
	if not bool(released.get("accepted", false)):
		_dispose(fixture)
		return
	owner.install_native_asset_result(released)
	before = _authority_bytes(fixture)
	_advance(fixture, 3)
	_expect(str(owner.get("_phase")) == "resolving" and _authority_bytes(fixture) == before, "military alone still blocks completion after monster release")
	_expect(_local_assets(owner) == _colors(3) and _reservations(owner).has(PRIVATE), "pending military cost is neither spent nor refunded by waiting")
	var consumed := Core.commit_private_direct_action_asset_reservation(owner.get("_asset_state") as Dictionary, _settlement(false))
	_expect(bool(consumed.get("accepted", false)), "military fixture settles through actual private-direct-action Core commit")
	if not bool(consumed.get("accepted", false)):
		_dispose(fixture)
		return
	owner.install_native_asset_result(consumed)
	_expect(_local_assets(owner) == _colors(1) and _reservations(owner).is_empty(), "public2 plus military2 debits exactly four existing assets")
	var replay := Core.commit_private_direct_action_asset_reservation(owner.get("_asset_state") as Dictionary, _settlement(false))
	_expect(bool(replay.get("accepted", false)) and bool(replay.get("replayed", false)) and var_to_bytes(replay.get("state")) == var_to_bytes(owner.get("_asset_state")), "native military settlement replay cannot debit twice")
	_advance(fixture, 4)
	_assert_completed(fixture, 2)
	_expect(var_to_bytes(owner.get("_facility_state")) == public_before, "same resolved public batch never replays its final action while waiting or completing")
	_expect(consumer.consumed.size() == 4 and consumer.acknowledgements.size() == 4, "each pending and completing Kernel tick reaches and acknowledges the actual Owner consumer")
	before = _authority_bytes(fixture)
	var emitted := owner.presentation_emits
	var lifecycle_count := int(owner.get("_v076_deck_lifecycle_receipt_count"))
	owner.call("_complete_batch_resolution")
	_expect(_authority_bytes(fixture) == before and owner.presentation_emits == emitted and int(owner.get("_v076_deck_lifecycle_receipt_count")) == lifecycle_count, "maintenance reentry cannot refresh, commit Track, refill DBG or reemit draw")
	_dispose(fixture)

func _test_no_military() -> void:
	var fixture := _fixture(false)
	if fixture.is_empty():
		return
	var owner := fixture.get("owner") as BoundaryOwner
	var public_before := var_to_bytes(owner.get("_facility_state"))
	_advance(fixture, 1)
	_assert_completed(fixture, 4)
	_expect(var_to_bytes(owner.get("_facility_state")) == public_before, "zero-private case completes on its first eligible tick without public action replay")
	var before := _authority_bytes(fixture)
	owner.call("_complete_batch_resolution")
	_expect(_authority_bytes(fixture) == before and owner.solar_updates == 1, "zero-private completion also remains exactly once")
	_dispose(fixture)

func _fixture(with_private: bool) -> Dictionary:
	var assets := Core.create_state(BATCH, PLAYERS, PLAYERS, {LOCAL: _colors(5), OTHER: _colors(0), THIRD: _colors(0)})
	if with_private:
		var reserved := Core.prepare_private_direct_action_asset_reservation(assets, _reservation(false, int(assets.get("revision", 0))))
		_expect(bool(reserved.get("accepted", false)), "native military reservation preparation succeeds")
		if not bool(reserved.get("accepted", false)):
			return {}
		assets = reserved.get("state", {}) as Dictionary
		reserved = Core.prepare_monster_skill_asset_reservation(assets, _reservation(true, int(assets.get("revision", 0))))
		_expect(bool(reserved.get("accepted", false)), "native monster reservation preparation succeeds")
		if not bool(reserved.get("accepted", false)):
			return {}
		assets = reserved.get("state", {}) as Dictionary
	var core := Core.new()
	var clock := TrustedTime.new()
	_expect(bool(core.bind_time_attestation_authority(clock).get("bound", false)), "native public-lock attestation authority binds")
	var slot := FacilityCore.build_empty_slot("region.fixture", 0, "factory", "industry", 0)
	var binding := Core.build_target_binding("target.binding.public", [str(slot.get("slot_id", ""))], 1)
	var cost := _colors(2)
	cost["any"] = 0
	var asset_action := Core.build_prebound_action(ACTION, "normal_card", "card.public.fixture", 0, "facility.paid.fixture", binding, "facility.build_new", cost, _colors(0))
	for index in range(PLAYERS.size()):
		var actor_id := str(PLAYERS[index])
		var queue: Array = [asset_action] if actor_id == LOCAL else []
		var lock := core.lock_player_queue(assets, Core.build_lock_intent("intent.lock.%s" % actor_id, BATCH, actor_id, index + 1, queue), _colors(Core.DEFAULT_GDP_MILLI_PER_ASSET) if actor_id == LOCAL else _colors(0), clock.issue(index + 1), PLAYERS)
		_expect(bool(lock.get("accepted", false)), "native public lock accepts %s with preserved private holds" % actor_id)
		if not bool(lock.get("accepted", false)):
			return {}
		assets = lock.get("state", {}) as Dictionary
	var public_settlement := Core.settle_next_action(assets, ACTION, "success")
	_expect(bool(public_settlement.get("accepted", false)), "native Asset public action settles once")
	if not bool(public_settlement.get("accepted", false)):
		return {}
	assets = public_settlement.get("state", {}) as Dictionary
	var facility_action := FacilityCore.build_new_action(ACTION, "card.public.fixture", LOCAL, 0, slot, _colors(2), "standard", 2)
	var public_locked := BatchCore.lock_batch(BATCH, PLAYERS, PLAYERS, {LOCAL: [facility_action], OTHER: [], THIRD: []}, [slot])
	var public_resolved := BatchCore.resolve_next(public_locked)
	_expect(bool(public_resolved.get("accepted", false)), "native public Batch/Facility resolution succeeds")
	if not bool(public_resolved.get("accepted", false)):
		return {}
	var public_batch := public_resolved.get("state", {}) as Dictionary
	_expect(str(public_batch.get("status", "")) == "resolved" and (public_batch.get("resolution_receipts", []) as Array).size() == 1, "fixture installs a genuinely resolved one-action public batch")
	var track := TrackCore.new()
	_expect(bool(track.start_match(PLAYERS, 76076001, {"match_instance_id": MATCH}).get("accepted", false)), "actual TrackCore starts with a legal three-player roster")
	var decks: Dictionary = {}
	for index in range(PLAYERS.size()):
		var actor_id := str(PLAYERS[index])
		var dbg := DbgCore.new()
		_expect(bool(dbg.initialize(actor_id, 76076100 + index).get("initialized", false)), "actual DBG initializes %s" % actor_id)
		var hand := ((dbg.player_projection(actor_id).get("facts", {}) as Dictionary).get("hand", []) as Array).duplicate(true)
		for card_variant in hand:
			var card_id := str((card_variant as Dictionary).get("instance_id", ""))
			var played := dbg.apply_intent(dbg.create_intent("intent.play.%s.%s" % [actor_id, card_id], actor_id, DbgCore.ACTION_PLAY_CARD, {"instance_id": card_id}, "player_explicit"))
			_expect(bool(played.get("success", false)), "actual DBG plays its own allocated starter instance before boundary")
		decks[actor_id] = dbg
	var owner := BoundaryOwner.new()
	owner.install(assets, public_batch, track, decks)
	var kernel := Kernel.new()
	_expect(bool(kernel.configure(76076076).get("accepted", false)), "actual Kernel configures")
	_expect(bool(kernel.register_domain(PrivateReducer.DOMAIN_ID, PrivateReducer.initial_state(), PrivateReducer).get("accepted", false)), "actual Kernel registers the production private direct-action reducer")
	_expect(bool(owner.enable_v076_world_time(kernel).get("accepted", false)), "actual Owner binds actual Kernel and each DBG maintenance clock")
	_expect(bool(kernel.enter_world_phase(MATCH, BATCH, "resolving").get("accepted", false)), "actual Kernel enters this batch resolution phase")
	owner.set("_phase", "resolving")
	var consumer := TickConsumer.new()
	consumer.owner = owner
	consumer.kernel = kernel
	var callback := Callable(consumer, "on_tick")
	kernel.tick_committed.connect(callback)
	_expect(bool(kernel.require_tick_consumer_ack(callback).get("accepted", false)), "actual Kernel requires the unique synchronous Owner consumer acknowledgement")
	return {"owner": owner, "kernel": kernel, "consumer": consumer, "track": track, "decks": decks}

func _advance(fixture: Dictionary, expected_tick: int) -> void:
	var kernel := fixture.get("kernel") as Node
	var result := kernel.call("advance_ticks", 1) as Dictionary
	_expect(bool(result.get("accepted", false)) and int(result.get("advanced_tick_count", 0)) == 1 and int(kernel.call("current_tick")) == expected_tick, "actual Kernel commits tick %d without halting" % expected_tick)

func _assert_completed(fixture: Dictionary, expected_assets: int) -> void:
	var owner := fixture.get("owner") as BoundaryOwner
	var kernel := fixture.get("kernel") as Node
	_expect(str(owner.get("_phase")) == "maintenance" and str(((kernel.call("world_phase_snapshot") as Dictionary).get("phase", {}) as Dictionary).get("kind", "")) == "maintenance", "original completion enters actual Owner/Kernel maintenance")
	_expect(bool((owner.get("_asset_state") as Dictionary).get("refresh_applied", false)) and _local_assets(owner) == _colors(expected_assets), "actual AssetCore applies the original frozen GDP once")
	var track := fixture.get("track") as RefCounted
	var track_state := (track.call("core_authority_snapshot") as Dictionary).get("authority_state", {}) as Dictionary
	_expect(int((track_state.get("batch_boundary_state", {}) as Dictionary).get("completed_batch_count", 0)) == 1, "actual Track commits exactly one native completed-batch receipt")
	_expect(bool((track.call("authoritative_receipt_v1", "intent.track.batch_boundary.1") as Dictionary).get("accepted", false)), "Track boundary has its actual accepted receipt")
	for actor_variant in PLAYERS:
		var actor_id := str(actor_variant)
		var dbg := (fixture.get("decks") as Dictionary).get(actor_id) as RefCounted
		var state := (dbg.call("core_authority_snapshot") as Dictionary).get("state", {}) as Dictionary
		var receipt := (state.get("receipt_journal", {}) as Dictionary).get("intent.dbg.complete.%s.1" % actor_id, {}) as Dictionary
		var facts := (dbg.call("player_projection", actor_id) as Dictionary).get("facts", {}) as Dictionary
		_expect(bool(receipt.get("success", false)) and int(receipt.get("refill_count", 0)) == 5 and (facts.get("hand", []) as Array).size() == 5, "actual DBG complete receipt refills %s through the original Owner chain" % actor_id)
	_expect(owner.solar_updates == 1 and int(owner.get("_v076_deck_lifecycle_receipt_count")) >= 1, "original completion updates solar once and emits a native-linked local draw")

func _authority_bytes(fixture: Dictionary) -> PackedByteArray:
	var owner := fixture.get("owner") as BoundaryOwner
	var decks: Dictionary = {}
	for actor_variant in PLAYERS:
		var dbg := (fixture.get("decks") as Dictionary).get(actor_variant) as RefCounted
		decks[actor_variant] = dbg.call("core_authority_snapshot")
	return var_to_bytes({"assets": owner.get("_asset_state"), "public_batch": owner.get("_facility_state"), "track": (fixture.get("track") as RefCounted).call("core_authority_snapshot"), "decks": decks})

func _local_assets(owner: BoundaryOwner) -> Dictionary:
	return (((owner.get("_asset_state") as Dictionary).get("players", {}) as Dictionary).get(LOCAL, {}) as Dictionary).get("assets", {}) as Dictionary

func _reservations(owner: BoundaryOwner) -> Dictionary:
	return (((owner.get("_asset_state") as Dictionary).get("players", {}) as Dictionary).get(LOCAL, {}) as Dictionary).get("reservations", {}) as Dictionary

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

func _dispose(fixture: Dictionary) -> void:
	(fixture.get("kernel") as Node).free()
	(fixture.get("owner") as Node).free()

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
