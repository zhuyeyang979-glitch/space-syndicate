extends SceneTree

# Isolated component contract only. All quantities/prices/policies below are
# explicit synthetic fixtures, not globally approved production defaults.
# Core has no seed/RNG port: MATCH names the deterministic fixture only.
# Free five means card storage slots; no actual cash, AssetCore or Scene is wired.
# This driver is static preparation; parse/runtime validation is still required.
const Core := preload("res://scripts/v076/economy/v076_commodity_runtime_core.gd")
const A := "owner.alpha"
const B := "owner.beta"
const MATCH := "match.fixture.seed900626424"
const LIFE_ID := "commodity.deep_sea_fungal_mat.rank_1"
const TECH_ID := "commodity.living_chip.rank_1"
const REF := "explicit_test_fixture_only"
var checks := 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var c: Object = Core.new()
	var s := "session.fixture.main"
	_ok(_call(c, "begin_session", [s, MATCH, [A, B], _config(), 0]), "begin")
	for owner in [A, B]:
		var v := _private(c, s, owner)
		_expect(int(v.inventory.opening_count) == 0 and int(v.inventory.owned_count) == 0, "zero opening")
		_expect(int(v.inventory.free_slots) == 5, "five empty commodity-card slots per owner")
		_expect(_sum(v.gdp_totals_milli) == 0 and (v.stocks as Array).is_empty(), "no proxy stock/GDP")
	_ok(_call(c, "sync_inventory", [s, A, 1, 1, _cards(A)]), "A sync")
	_ok(_call(c, "sync_inventory", [s, B, 1, 1, _cards(B)]), "B sync")
	_ok(_call(c, "replace_facts", [s, 1, 0, _facts(), _routes()]), "facts")
	var overflow := _cards(A)
	overflow.append(_card(A, 99, LIFE_ID, "life", 1))
	_reject(c, s, "sync_inventory", [s, A, 1, 2, overflow], "capacity overflow")
	var bad := _cards(A)
	(bad[0] as Dictionary).source_track_instance_ids = ["duplicate", "duplicate"]
	_reject(c, s, "sync_inventory", [s, A, 1, 2, bad], "real Native9 provenance uniqueness")
	_reject(c, s, "reserve_install", [s, "wrong.owner", A, _id(A, 0), "fixture.f03", "production"], "other owner factory")
	_reject(c, s, "reserve_install", [s, "wrong.color", A, _id(A, 2), "fixture.f01", "production"], "different color factory")
	_reject(c, s, "reserve_install", [s, "wrong.market.color", A, _id(A, 2), "fixture.f02", "demand"], "different color market")
	_reject(c, s, "reserve_install", [s, "wrong.mode", A, _id(A, 0), "fixture.f02", "production"], "production requires factory")
	var reserve := _call(c, "reserve_install", [s, "request.escrow", A, _id(A, 0), "fixture.f01", "production"])
	_ok(reserve, "reserve")
	var rid := str(reserve.reservation_id)
	_transition(reserve, false, true, false, "reserve lock")
	var binding := reserve.target_binding as Dictionary
	var native_keys := ["slot_id", "facility_id", "facility_generation", "slot_generation", "owner_id", "facility_type", "industry_id", "region_id", "region_revision", "rank", "damage_revision"]
	native_keys.sort()
	var got_keys := (binding.facility as Dictionary).keys()
	got_keys.sort()
	_expect(var_to_bytes(got_keys) == var_to_bytes(native_keys), "target is exact Native11")
	_inventory(_private(c, s, A).inventory, 4, 1, 0, "reserved")
	_replay(c, s, "reserve_install", [s, "request.escrow", A, _id(A, 0), "fixture.f01", "production"], "same reservation")
	_reject(c, s, "reserve_install", [s, "request.escrow", A, _id(A, 0), "fixture.f02", "demand"], "same request changed payload")
	_reject(c, s, "reserve_install", [s, "request.other", A, _id(A, 0), "fixture.f01", "production"], "held card cannot reserve twice")
	var released := _call(c, "release_install", [s, rid])
	_ok(released, "release")
	_transition(released, true, false, false, "release unlock")
	_inventory(_private(c, s, A).inventory, 5, 0, 0, "released")
	_replay(c, s, "release_install", [s, rid], "release once")
	_reject(c, s, "commit_install", [s, rid], "released hold cannot install")
	_reject(c, s, "reserve_install", [s, "request.escrow", A, _id(A, 0), "fixture.f01", "production"], "terminal release request cannot revive")
	_install(c, s, A, 0, "fixture.f01", "production", "request.production")
	_install(c, s, B, 0, "fixture.f04", "demand", "request.demand")
	_inventory(_private(c, s, A).inventory, 4, 0, 1, "installed")
	var old_cards := _cards(A)
	var sync_again := _call(c, "sync_inventory", [s, A, 1, 2, old_cards])
	_expect(sync_again.has("accepted"), "consumed snapshot re-send has explicit outcome")
	_inventory(_private(c, s, A).inventory, 4, 0, 1, "consumed source cannot resurrect")
	var paused := _call(c, "advance_world", [s, 100, 0, 1])
	_ok(paused, "raw clock advances while world freezes")
	_expect(int(paused.advanced_world_ticks) == 0 and int(paused.produced_quanta) == 0 and int(paused.sold_quanta) == 0, "freeze has zero business flow")
	_expect((paused.sale_receipts as Array).is_empty(), "freeze emits no sale")
	var first := _call(c, "advance_world", [s, 101, 1, 1])
	_ok(first, "first world tick")
	_expect(int(first.produced_quanta) == 4 and int(first.sold_quanta) == 1, "rank1 ID with Native level2 uses level2 rate")
	_sales(first.sale_receipts, 1, "first sale")
	_expect(_sum(_private(c, s, A).gdp_totals_milli) == 7 and _sum(_private(c, s, B).gdp_totals_milli) == 0, "GDP belongs to seller, not buyer")
	_replay(c, s, "advance_world", [s, 101, 1, 1], "duplicate tick does not resell")
	_reject(c, s, "advance_world", [s, 102, 4, 1], "world delta exceeds raw delta")
	_reject(c, s, "advance_world", [s, 110, 10, 1], "catchup bound")
	_reject(c, s, "advance_world", [s, 102, 2, 99], "facts revision mismatch")
	_reject(c, s, "replace_facts", [s, 2, 2, _facts(), _routes()], "cannot revise unseen world time")
	_privacy(c, s)
	_law_missing_factory()
	_target_changed_release()
	_partitions()
	_rollback_and_lock()
	_new_session_reset()
	print("V076CommodityIsolatedCoreContract %s checks=%d failures=%d" % ["PASS" if failures.is_empty() else "FAIL", checks, failures.size()])
	for failure in failures:
		print("FAIL " + failure)
	quit(0 if failures.is_empty() else 1)

func _law_missing_factory() -> void:
	var c := _setup("session.fixture.no_factory")
	var facts := _facts()
	facts.remove_at(0)
	_ok(_call(c, "replace_facts", ["session.fixture.no_factory", 2, 0, facts, []]), "remove A factory")
	_reject(c, "session.fixture.no_factory", "reserve_install", ["session.fixture.no_factory", "no.own.factory", A, _id(A, 1), "fixture.f01", "production"], "missing factory target cannot authorize production")

func _target_changed_release() -> void:
	var s := "session.fixture.changed_target"
	var c := _setup(s)
	var r := _call(c, "reserve_install", [s, "target.change", A, _id(A, 0), "fixture.f01", "production"])
	_ok(r, "reserve target")
	var facts := _facts()
	(facts[0] as Dictionary).facility_generation = 2
	(facts[0] as Dictionary).slot_generation = 2
	_ok(_call(c, "replace_facts", [s, 2, 0, facts, _routes()]), "target generation changes")
	var result := _call(c, "commit_install", [s, str(r.reservation_id)])
	_expect(not bool(result.accepted) and result.has("release_receipt"), "invalidated target rejects and explicitly releases")
	_inventory(_private(c, s, A).inventory, 5, 0, 0, "invalid target returned card")
	var before := _cp(c, s)
	_call(c, "commit_install", [s, str(r.reservation_id)])
	_expect(var_to_bytes(before) == var_to_bytes(_cp(c, s)), "invalidated commit cannot release twice")

func _partitions() -> void:
	var s := "session.fixture.partitions"
	var bulk := _setup(s, 3)
	var step := _setup(s, 3)
	var split := _setup(s, 3)
	for c in [bulk, step, split]:
		_install(c, s, A, 0, "fixture.f01", "production", "p")
		_install(c, s, B, 0, "fixture.f04", "demand", "d")
		_ok(_call(c, "advance_world", [s, 100, 0, 1]), "partition freeze")
	var all := _call(bulk, "advance_world", [s, 106, 6, 1])
	_ok(all, "bulk six ticks")
	_expect(int(all.produced_quanta) == 8 and int(all.sold_quanta) == 2, "rational remainder survives tick boundaries")
	for tick in range(1, 7):
		_ok(_call(step, "advance_world", [s, 100 + tick, tick, 1]), "single tick")
	for tick in [2, 3, 6]:
		_ok(_call(split, "advance_world", [s, 100 + tick, tick, 1]), "irregular partition")
	_replay(split, s, "advance_world", [s, 106, 6, 1], "duplicate partition boundary")
	for owner in [A, B]:
		var expected := var_to_bytes(_private(bulk, s, owner))
		_expect(expected == var_to_bytes(_private(step, s, owner)) and expected == var_to_bytes(_private(split, s, owner)), "partition private DTO exact bytes")
		_conservation(_private(bulk, s, owner))
	_expect(_sum(_private(bulk, s, A).gdp_totals_milli) == 14, "two one-quanta receipts credit fourteen milli")
	var expected_state := (_cp(bulk, s).state as Dictionary).duplicate(true)
	expected_state.erase("last_clock_result")
	for c in [step, split]:
		var other_state := (_cp(c, s).state as Dictionary).duplicate(true)
		other_state.erase("last_clock_result")
		_expect(var_to_bytes(expected_state) == var_to_bytes(other_state), "semantic state equal; only documented last-call diagnostic excluded")
		_expect(var_to_bytes(_cp(bulk, s).inventory) == var_to_bytes(_cp(c, s).inventory), "inventory ledger exactly equal")
		_expect(var_to_bytes(_call(bulk, "public_snapshot", [s])) == var_to_bytes(_call(c, "public_snapshot", [s])), "public DTO exactly equal")

func _rollback_and_lock() -> void:
	var s := "session.fixture.rollback"
	var c := _setup(s)
	_install(c, s, B, 0, "fixture.f04", "demand", "d")
	var before_reserve := _cp(c, s)
	var r := _call(c, "reserve_install", [s, "r", A, _id(A, 0), "fixture.f01", "production"])
	_ok(r, "rollback hold")
	var pending := _cp(c, s)
	var rid := str(r.reservation_id)
	_ok(_call(c, "commit_install", [s, rid]), "rollback install")
	var sold := _call(c, "advance_world", [s, 101, 1, 1])
	_ok(sold, "rollback sale")
	var after_sale := _cp(c, s)
	var splice := after_sale.duplicate(true)
	splice.inventory = pending.inventory.duplicate(true)
	_expect(var_to_bytes(splice) != var_to_bytes(after_sale), "stitch mutation is real")
	_reject(c, s, "restore_checkpoint", [s, splice], "economic/card checkpoint stitch")
	for field in ["world_tick", "gdp_milli"]:
		var changed := after_sale.duplicate(true)
		_expect(_tamper_first(changed.state, field), "actual checkpoint field exists: " + field)
		_reject(c, s, "restore_checkpoint", [s, changed], "checkpoint " + field + " forgery")
	var stranger := _setup(s)
	_reject(stranger, s, "restore_checkpoint", [s, after_sale], "new Core cannot import prior instance checkpoint")
	_ok(_call(c, "restore_checkpoint", [s, pending]), "restore held card")
	_inventory(_private(c, s, A).inventory, 4, 1, 0, "hold rollback")
	_ok(_call(c, "commit_install", [s, rid]), "same commit re-executes once after rollback")
	var again := _call(c, "advance_world", [s, 101, 1, 1])
	_expect(var_to_bytes(sold.sale_receipts) == var_to_bytes(again.sale_receipts), "same tick reproduces one same receipt after rollback")
	_expect(_sum(_private(c, s, A).gdp_totals_milli) == 7, "rollback GDP is not doubled")
	_ok(_call(c, "restore_checkpoint", [s, before_reserve]), "restore before request journal")
	var repeat_request := _call(c, "reserve_install", [s, "r", A, _id(A, 0), "fixture.f01", "production"])
	_ok(repeat_request, "same request fresh on restored branch")
	_expect(not bool(repeat_request.replayed), "rolled-back journal cannot suppress request")
	_ok(_call(c, "commit_install", [s, str(repeat_request.reservation_id)]), "restored branch install")
	_ok(_call(c, "advance_world", [s, 101, 1, 1]), "restored branch sale")
	_ok(_call(c, "lock_gdp", [s, "batch.lock", A]), "GDP lock")
	var locked: Array = (_private(c, s, A).locks as Array).duplicate(true)
	_expect(not locked.is_empty(), "lock visible to owner")
	var lock_checkpoint := _cp(c, s)
	_ok(_call(c, "advance_world", [s, 103, 3, 1]), "world continues during GDP lock")
	_expect(_sum(_private(c, s, A).gdp_totals_milli) == 21, "live receipt GDP continues")
	_expect(var_to_bytes(locked) == var_to_bytes(_private(c, s, A).locks), "frozen lock remains unchanged")
	for gate in [[false, 0], [true, 1]]:
		var before := _cp(c, s)
		var deferred := _call(c, "complete_batch", [s, "batch.lock", A, gate[0], gate[1]])
		_expect(not bool(deferred.get("released_once", false)) and var_to_bytes(before) == var_to_bytes(_cp(c, s)), "batch release waits for public and private completion")
	var completed := _call(c, "complete_batch", [s, "batch.lock", A, true, 0])
	_ok(completed, "batch release")
	_expect(bool(completed.get("released_once", false)) and not completed.has("native_transition"), "readonly GDP release exactly once, no new native writer")
	_expect(_sum(completed.get("frozen_gdp_milli", {}) as Dictionary) == 7 and _sum(_private(c, s, A).completed_gdp_milli) == 21, "release carries frozen GDP while private completed window remains live")
	_replay(c, s, "complete_batch", [s, "batch.lock", A, true, 0], "GDP restore output once")
	_ok(_call(c, "restore_checkpoint", [s, lock_checkpoint]), "rollback locked batch")
	_expect(var_to_bytes(locked) == var_to_bytes(_private(c, s, A).locks), "rollback restores active lock")
	_ok(_call(c, "complete_batch", [s, "batch.lock", A, true, 0]), "completion re-executes on restored branch")
	_expect(_sum(_private(c, s, A).completed_gdp_milli) == 7, "rollback completion cannot double GDP")
	_privacy(c, s)

func _new_session_reset() -> void:
	var s := "session.fixture.reset.old"
	var c := _setup(s)
	_install(c, s, A, 0, "fixture.f01", "production", "same.request")
	_install(c, s, B, 0, "fixture.f04", "demand", "same.demand")
	_ok(_call(c, "advance_world", [s, 1, 1, 1]), "old session sale")
	var old_checkpoint := _cp(c, s)
	var fresh := "session.fixture.reset.new"
	_ok(_call(c, "begin_session", [fresh, MATCH, [A, B], _config(), 0]), "same fixture seed/match, new session")
	for owner in [A, B]:
		var v := _private(c, fresh, owner)
		_expect(int(v.inventory.opening_count) == 0 and int(v.inventory.owned_count) == 0 and int(v.inventory.free_slots) == 5, "new session resets inventory")
		_expect(_sum(v.gdp_totals_milli) == 0 and _sum(v.completed_gdp_milli) == 0 and (v.sale_receipts as Array).is_empty() and (v.locks as Array).is_empty(), "new session resets all economic ledgers")
	_reject(c, fresh, "restore_checkpoint", [fresh, old_checkpoint], "prior-session checkpoint cannot import")
	_ok(_call(c, "sync_inventory", [fresh, A, 1, 1, _cards(A)]), "same source cards on new session")
	_ok(_call(c, "sync_inventory", [fresh, B, 1, 1, _cards(B)]), "same buyer cards on new session")
	_ok(_call(c, "replace_facts", [fresh, 1, 0, _facts(), _routes()]), "same facts new session")
	_install(c, fresh, A, 0, "fixture.f01", "production", "same.request")
	_install(c, fresh, B, 0, "fixture.f04", "demand", "same.demand")
	var result := _call(c, "advance_world", [fresh, 1, 1, 1])
	_ok(result, "same tick executes on new session")
	_expect(not bool(result.replayed) and int(result.sold_quanta) == 1, "old dedupe ledger cannot suppress new session")
	_replay(c, fresh, "advance_world", [fresh, 1, 1, 1], "new session duplicate still dedupes")

func _setup(s: String, denominator: int = 1) -> Object:
	var c: Object = Core.new()
	_ok(_call(c, "begin_session", [s, MATCH, [A, B], _config(denominator), 0]), "fixture begin")
	for owner in [A, B]:
		_ok(_call(c, "sync_inventory", [s, owner, 1, 1, _cards(owner)]), "fixture inventory")
	_ok(_call(c, "replace_facts", [s, 1, 0, _facts(), _routes()]), "fixture facts")
	return c

func _install(c: Object, s: String, owner: String, card_index: int, facility: String, mode: String, request: String) -> void:
	var r := _call(c, "reserve_install", [s, request, owner, _id(owner, card_index), facility, mode])
	_ok(r, "valid same-owner/color " + mode)
	_expect(not bool(r.replayed), "new installation request not replay")
	var committed := _call(c, "commit_install", [s, str(r.get("reservation_id", ""))])
	_ok(committed, "install")
	_transition(committed, true, true, true, "consume commodity card only")
	_replay(c, s, "commit_install", [s, str(r.get("reservation_id", ""))], "install once")

func _private(c: Object, s: String, owner: String) -> Dictionary:
	var v := _call(c, "private_snapshot", [s, owner])
	_ok(v, "private snapshot")
	return v

func _cp(c: Object, s: String) -> Dictionary:
	var out := _call(c, "capture_checkpoint", [s])
	_ok(out, "capture")
	return (out.get("checkpoint", {}) as Dictionary).duplicate(true)

func _reject(c: Object, s: String, method: String, args: Array, label: String) -> void:
	var before := _cp(c, s)
	var out := _call(c, method, args)
	_expect(not bool(out.get("accepted", true)) and not str(out.get("reason_code", "")).is_empty(), label + " rejects")
	_expect(var_to_bytes(before) == var_to_bytes(_cp(c, s)), label + " state neutral")

func _replay(c: Object, s: String, method: String, args: Array, label: String) -> void:
	var before := _cp(c, s)
	var out := _call(c, method, args)
	_ok(out, label)
	_expect(bool(out.get("replayed", false)) and not out.has("native_transition"), label + " no repeat transition")
	_expect(var_to_bytes(before) == var_to_bytes(_cp(c, s)), label + " exact authority bytes")

func _inventory(v: Dictionary, available: int, escrow: int, installed: int, label: String) -> void:
	_expect(int(v.available_count) == available and int(v.escrow_count) == escrow and int(v.installed_count) == installed, label + " card counts")
	_expect(int(v.owned_count) == available + escrow and int(v.free_slots) == 5 - available - escrow, label + " capacity counts escrow")
	_expect(int(v.opening_count) + int(v.acquired_count) == int(v.owned_count) + int(v.installed_count) + int(v.external_removed_count), label + " card conservation")

func _conservation(v: Dictionary) -> void:
	for raw in v.stocks as Array:
		var stock := raw as Dictionary
		var produced := int(stock.produced_quanta)
		var available := int(stock.available_quanta)
		var sold := int(stock.sold_quanta)
		var destroyed := int(stock.destroyed_quanta)
		_expect(mini(mini(produced, available), mini(sold, destroyed)) >= 0 and produced == available + sold + destroyed, "SKU physical conservation; sale consumption counted once")

func _sales(receipts: Array, count: int, label: String) -> void:
	_expect(receipts.size() == count, label + " receipt count")
	for raw in receipts:
		var receipt := raw as Dictionary
		_expect(receipt.seller_owner_id == A and receipt.buyer_owner_id == B and receipt.source_facility_id == "fixture.f01" and receipt.demand_facility_id == "fixture.f04", label + " cross-owner seller attribution")
		_expect(int(receipt.quantity_quanta) == 1 and int(receipt.gdp_milli) == 7, label + " actual quantity/price")
		_expect(not str(receipt.sale_id).is_empty(), label + " identity")

func _privacy(c: Object, s: String) -> void:
	var before := _cp(c, s)
	var pub := _call(c, "public_snapshot", [s])
	var public_keys := pub.keys()
	public_keys.sort()
	_expect(var_to_bytes(public_keys) == var_to_bytes(["accepted", "reason_code", "replayed", "schema", "world_tick"]), "public whitelist contains no owner economic data")
	for owner in [A, B]:
		var v := _private(c, s, owner)
		for raw in v.inventory.cards as Array:
			_expect((raw as Dictionary).owner_player_id == owner, "viewer sees only own Native card")
		for raw in v.stocks as Array:
			_expect((raw as Dictionary).owner_id == owner, "viewer sees only own stock")
		for raw in v.sale_receipts as Array:
			var sale := raw as Dictionary
			_expect(sale.seller_owner_id == owner and not sale.has("buyer_owner_id") and not sale.has("route_id") and not sale.has("demand_facility_id"), "viewer-relative sale privacy")
		_conservation(v)
		(v.inventory.cards as Array).clear()
		(v.stocks as Array).clear()
	_expect(var_to_bytes(before) == var_to_bytes(_cp(c, s)), "private/public outputs detached and reads authority-neutral")
	var unknown := _call(c, "private_snapshot", [s, "unknown.owner"])
	_expect(not bool(unknown.get("accepted", true)), "unknown viewer fails closed")

func _transition(out: Dictionary, expected_lock: bool, next_lock: bool, remove: bool, label: String) -> void:
	var transition := out.get("native_transition", {}) as Dictionary
	_expect(not transition.is_empty() and transition.expected_locked == expected_lock and transition.next_locked == next_lock and transition.remove == remove, label)

func _call(c: Object, method: String, args: Array) -> Dictionary:
	var out: Variant = c.callv(method, args)
	if not (out is Dictionary):
		_expect(false, method + " returns Dictionary")
		return {}
	return out as Dictionary

func _ok(out: Dictionary, label: String) -> void:
	_expect(bool(out.get("accepted", false)) and typeof(out.get("reason_code")) == TYPE_STRING and typeof(out.get("replayed")) == TYPE_BOOL, label)

func _sum(values: Dictionary) -> int:
	var total := 0
	for value in values.values():
		total += int(value)
	return total

func _tamper_first(value: Variant, field: String) -> bool:
	if value is Dictionary:
		var dict := value as Dictionary
		if dict.has(field) and typeof(dict[field]) == TYPE_INT:
			dict[field] = int(dict[field]) + 1
			return true
		for child in dict.values():
			if _tamper_first(child, field):
				return true
	elif value is Array:
		for child in value as Array:
			if _tamper_first(child, field):
				return true
	return false

func _expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error(label)

func _id(owner: String, index: int) -> String:
	return "secret.card.%s.%02d" % [owner, index]

func _card(owner: String, index: int, commodity: String, color: String, level: int) -> Dictionary:
	var tracks: Array = []
	var claims: Array = []
	for n in range(level):
		tracks.append("track.fixture.%s.%02d.%d" % [owner, index, n])
		claims.append("claim.fixture.%s.%02d.%d" % [owner, index, n])
	return {"instance_id": _id(owner, index), "owner_player_id": owner, "commodity_id": commodity, "primary_color": color, "level": level, "locked": false, "available_from_batch_id": 1, "source_track_instance_ids": tracks, "claim_receipt_ids": claims}

func _cards(owner: String) -> Array:
	return [_card(owner, 0, LIFE_ID, "life", 2 if owner == A else 1), _card(owner, 1, LIFE_ID, "life", 1), _card(owner, 2, TECH_ID, "technology", 1), _card(owner, 3, LIFE_ID, "life", 1), _card(owner, 4, LIFE_ID, "life", 1)]

func _facts() -> Array:
	var result: Array = []
	for item in [["fixture.f01", A, "factory", "region.01"], ["fixture.f02", A, "market", "region.02"], ["fixture.f03", B, "factory", "region.03"], ["fixture.f04", B, "market", "region.04"]]:
		result.append({"slot_id": "slot." + str(item[0]), "facility_id": item[0], "facility_generation": 1, "slot_generation": 1, "owner_id": item[1], "facility_type": item[2], "industry_id": "life", "region_id": item[3], "region_revision": 1, "rank": 1, "damage_revision": 0, "storage_capacity_quanta": 1000, "throughput_numerator": 1, "throughput_denominator": 1, "profile_source_ref": REF})
	return result

func _routes() -> Array:
	return [{"route_id": "fixture.route.01", "source_facility_id": "fixture.f01", "demand_facility_id": "fixture.f04", "product_id": "fixture.product.life", "capacity_quanta_per_tick": 1, "source_ref": REF}]

func _config(denominator: int = 1) -> Dictionary:
	var definitions: Array = []
	var products: Array = []
	for item in [[LIFE_ID, "life"], [TECH_ID, "technology"]]:
		var product := "fixture.product." + str(item[1])
		products.append({"product_id": product, "primary_color": item[1], "sale_gdp_numerator": 7, "sale_gdp_denominator": 1, "source_ref": REF})
		for level in range(1, 4):
			definitions.append({"commodity_id": item[0], "product_id": product, "primary_color": item[1], "level": level, "production_numerator": 2 * level, "demand_numerator": level, "rate_denominator": denominator, "source_ref": REF})
	return {"schema": "v076.commodity_isolated_config.v1", "execution_route": "isolated_only", "colors": ["life", "technology"], "quantity_scale": 1, "throughput_scale": 1, "max_catchup_ticks": 8, "gdp_window_ticks": 64, "allocation_policy": "rotating_route_priority_provisional_v1", "installation_policy": "consume_card_release_on_invalid_provisional_v1", "facility_invalidated_stock_policy": "discard_isolated_provisional_v1", "provisional_reason": REF, "commodity_definitions": definitions, "products": products}
