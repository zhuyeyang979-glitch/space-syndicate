extends SceneTree

# Controlled pure authority contracts. Canonical L1 warehouse capacities/rates
# come from V074WarehouseRuntimePolicy; tiny factory/capacity stress facts below
# are explicit component fixtures, never new game rules or natural-run proof.
const CORE := preload("res://scripts/v076/economy/v076_commodity_runtime_core.gd")
const SOURCE := preload("res://scripts/v076/economy/v076_commodity_native_source_adapter.gd")
const WIRE := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const WAREHOUSE_POLICY := preload("res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd")
const A := "owner.warehouse.alpha"
const B := "owner.warehouse.beta"
const SESSION := "session.warehouse.contract"
const MATCH := "match.warehouse.contract"
const ITEM := "commodity.deep_sea_fungal_mat.rank_1"
const OTHER := "commodity.fixture.life_second.rank_1"
const PRODUCT := "fixture.product.life.main"
const OTHER_PRODUCT := "fixture.product.life.second"
const FACTORY := "facility.fixture.factory"
const MARKET := "facility.fixture.market"
const WAREHOUSE := "facility.fixture.warehouse"
const REF := "fixture:warehouse_contract_only"
var checks: int = 0
var failures: Array[String] = []
var comparisons: Dictionary = {}

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_source_boundary()
	_balanced_no_bonus()
	_delayed_demand_tradeoff()
	_shared_ingress_and_fractional_partition()
	_shared_egress()
	_capacity_and_source_generation()
	_factory_deletion_keeps_real_warehouse_stock()
	_checkpoint_and_privacy()
	_bounded_recent_history()
	print("V076_WAREHOUSE_BUFFER_CORE|status=%s|checks=%d|failures=%d" % ["PASS" if failures.is_empty() else "FAIL", checks, failures.size()])
	print("V076_WAREHOUSE_BUFFER_COMPARISONS|" + JSON.stringify(comparisons))
	for failure in failures:
		print("FAIL " + failure)
	quit(0 if failures.is_empty() else 1)

func _source_boundary() -> void:
	var slot := _native(WAREHOUSE, A, "warehouse")
	slot["occupancy"] = "occupied"
	var native: Dictionary = WAREHOUSE_POLICY.runtime_facts(1, "dark")
	_expect(native.capacity == 200 and native.ingress_throughput == 50 and native.egress_throughput == 50, "canonical L1 warehouse dark facts")
	var profile := {"capacity_quanta": native.capacity * 1000, "ingress_rate_numerator": native.ingress_throughput * 1000,
		"egress_rate_numerator": native.egress_throughput * 1000, "rate_denominator": 1200, "source_ref": REF}
	var adapted: Dictionary = SOURCE.warehouse_buffer_fact(slot, profile)
	_ok(adapted, "canonical warehouse adaptation")
	_expect(adapted.warehouse_buffer.capacity_quanta == 200000 and adapted.warehouse_buffer.rate_denominator == 1200, "explicit units/minute to 20 Hz fixed point")
	for value in ["50000", 50000.0, true, -1, 550001]:
		var invalid := profile.duplicate(true)
		invalid.ingress_rate_numerator = value
		_expect(not SOURCE.warehouse_buffer_fact(slot, invalid).accepted, "warehouse rates retain exact integer boundary: " + str(value))
	for value in [20, 60, 1199, 1200.0, true]:
		var invalid := profile.duplicate(true)
		invalid.rate_denominator = value
		_expect(not SOURCE.warehouse_buffer_fact(slot, invalid).accepted, "wrong candidate clock denominator rejects: " + str(value))
	var extra := profile.duplicate(true)
	extra["invented_income_multiplier"] = 2
	_expect(not SOURCE.warehouse_buffer_fact(slot, extra).accepted, "unknown warehouse profile field rejects")
	var wrong := slot.duplicate(true)
	wrong.facility_type = "factory"
	_expect(not SOURCE.warehouse_buffer_fact(wrong, profile).accepted, "factory cannot masquerade as warehouse")
	var c: Object = _setup(true, 2000, true)
	var invalid_warehouse := _warehouse()
	invalid_warehouse.owner_id = "unknown.owner"
	_reject(c, "replace_facts", [SESSION, 2, 0, _facts(2000), _routes(true), [invalid_warehouse]], "foreign warehouse owner")
	invalid_warehouse = _warehouse()
	invalid_warehouse.slot_id = "slot." + FACTORY
	_reject(c, "replace_facts", [SESSION, 2, 0, _facts(2000), _routes(true), [invalid_warehouse]], "warehouse slot identity collision")
	var cross_region := _warehouse()
	cross_region.region_id = "region.other"
	_reject(c, "replace_facts", [SESSION, 2, 0, _facts(2000), _routes(true), [cross_region]], "new warehouse route cannot invent cross-region logistics")
	var unlinked: Object = _setup(false, 2000)
	var other_owner := _warehouse()
	other_owner.owner_id = B
	_ok(_call(unlinked, "replace_facts", [SESSION, 2, 0, _facts(2000), [], [other_owner]]), "another owner's valid warehouse facts can exist")
	var flow := _call(unlinked, "advance_world", [SESSION, 3, 3, 2])
	_ok(flow, "owner boundary flow")
	_expect(flow.transferred_quanta == 0 and (_private(unlinked, B).stocks as Array).is_empty(), "factory cannot transfer into rival warehouse")

func _balanced_no_bonus() -> void:
	var without: Object = _setup(false, 2000, true)
	var with_buffer: Object = _setup(true, 2000, true)
	var plain := _call(without, "advance_world", [SESSION, 4, 4, 1])
	var buffered := _call(with_buffer, "advance_world", [SESSION, 4, 4, 1])
	_ok(plain, "balanced no warehouse")
	_ok(buffered, "balanced warehouse")
	_expect(plain.produced_quanta == 200 and plain.sold_quanta == 200, "balanced actual 50-quanta production/demand per tick")
	_expect(var_to_bytes(plain.sale_receipts) == var_to_bytes(buffered.sale_receipts), "balanced warehouse does not alter direct sale identities or quantities")
	_expect(buffered.transferred_quanta == 0 and _stock(with_buffer, WAREHOUSE).is_empty(), "balanced flow does not create fictitious warehouse stock")
	_expect(_gdp(without) == _gdp(with_buffer) and _gdp(with_buffer) == 200, "warehouse grants no sale bonus")
	_conserve(without)
	_conserve(with_buffer)
	comparisons["balanced"] = {"without_gdp_milli": _gdp(without), "with_gdp_milli": _gdp(with_buffer), "warehouse_transfer_quanta": buffered.transferred_quanta}

func _delayed_demand_tradeoff() -> void:
	var without: Object = _setup(false, 200)
	var with_buffer: Object = _setup(true, 200)
	var plain := _call(without, "advance_world", [SESSION, 12, 12, 1])
	var buffered := _call(with_buffer, "advance_world", [SESSION, 12, 12, 1])
	_ok(plain, "delayed market no warehouse")
	_ok(buffered, "delayed market warehouse")
	_expect(plain.produced_quanta == 200 and plain.sold_quanta == 0, "small fixture factory reaches physical cap without market")
	_expect(buffered.produced_quanta == 600 and buffered.transferred_quanta == 500, "canonical 50/min ingress stores 500 quanta across twelve ticks")
	_expect(_stock(with_buffer, FACTORY).available_quanta == 100 and _stock(with_buffer, WAREHOUSE).available_quanta == 500, "factory and warehouse are distinct real inventories")
	_expect(_gdp(without) == 0 and _gdp(with_buffer) == 0, "delayed inventory and transfer earn zero GDP")
	for c in [without, with_buffer]:
		_install(c, B, 1, MARKET, "demand", "later.real.demand")
		var facts := _facts(200)
		facts[0].throughput_numerator = 0
		_ok(_call(c, "replace_facts", [SESSION, 2, 12, facts, _routes(c == with_buffer), [_warehouse()] if c == with_buffer else []]), "stop new production, existing warehouse stock remains physical")
	var no_sale := _call(without, "advance_world", [SESSION, 18, 18, 2])
	var warehouse_sale := _call(with_buffer, "advance_world", [SESSION, 18, 18, 2])
	_ok(no_sale, "real delayed orders no buffer")
	_ok(warehouse_sale, "real delayed orders with buffer")
	_expect(no_sale.sold_quanta == 200 and warehouse_sale.sold_quanta == 350, "buffer recovers additional real orders after delayed demand")
	var warehouse_sold: int = 0
	for row in warehouse_sale.sale_receipts:
		if row.source_facility_id == WAREHOUSE:
			warehouse_sold += row.quantity_quanta
			_expect(row.quantity_quanta <= 42 and row.gdp_milli == row.quantity_quanta and row.seller_owner_id == A and row.buyer_owner_id == B, "warehouse egress limits actual cross-owner sale")
	_expect(warehouse_sold == 250 and _stock(with_buffer, WAREHOUSE).available_quanta == 250, "six ticks consume only actual 50/min egress, not infinite backlog")
	_expect(_gdp(with_buffer) == 350 and _gdp(without) == 200, "only actual delayed sales generate GDP")
	_conserve(without)
	_conserve(with_buffer)
	comparisons["delayed_demand"] = {"without_produced_quanta": plain.produced_quanta, "with_produced_quanta": buffered.produced_quanta,
		"transferred_quanta": buffered.transferred_quanta, "without_later_sales_quanta": no_sale.sold_quanta,
		"with_later_sales_quanta": warehouse_sale.sold_quanta, "remaining_warehouse_quanta": 250,
		"fixture_factory_capacity_quanta": 200, "canonical_warehouse_capacity_quanta": 200000, "canonical_ingress_egress_units_per_minute": 50}

func _shared_ingress_and_fractional_partition() -> void:
	var bulk: Object = _setup(true, 2000, false, true)
	var step: Object = _setup(true, 2000, false, true)
	var split: Object = _setup(true, 2000, false, true)
	var all := _call(bulk, "advance_world", [SESSION, 3, 3, 1])
	_ok(all, "two SKU bulk")
	for tick in range(1, 4):
		_ok(_call(step, "advance_world", [SESSION, tick, tick, 1]), "two SKU single tick")
	for tick in [1, 3]:
		_ok(_call(split, "advance_world", [SESSION, tick, tick, 1]), "two SKU irregular partition")
	_expect(all.produced_quanta == 300 and all.transferred_quanta == 125 and all.sold_quanta == 0, "50/min shared ingress across two SKU, exact fractional carry")
	var count: int = 0
	for stock in _private(bulk, A).stocks:
		if stock.facility_id == WAREHOUSE and stock.available_quanta > 0:
			count += 1
	_expect(count == 2, "shared ingress rotates fairly between SKU instead of starving one")
	var expected := _checkpoint(bulk).state as Dictionary
	expected.erase("last_clock_result")
	for c in [step, split]:
		var actual := _checkpoint(c).state as Dictionary
		actual.erase("last_clock_result")
		_expect(var_to_bytes(expected) == var_to_bytes(actual), "fractional ingress/egress and physical ledgers are partition independent")
		_expect(var_to_bytes(_private(bulk, A)) == var_to_bytes(_private(c, A)), "owner projected inventory independent of tick partition")
		_conserve(c)
	_replay(step, "advance_world", [SESSION, 3, 3, 1], "repeat world tick does not transfer again")
	_expect((_private(bulk, A).warehouse_rates as Array)[0].ingress_remainder == 0, "fractional remainder is bounded and exact after three ticks")

func _shared_egress() -> void:
	var c: Object = _setup(true, 2000, false, true)
	_ok(_call(c, "advance_world", [SESSION, 6, 6, 1]), "two SKU warehousing before orders")
	_install(c, B, 1, MARKET, "demand", "big.main.demand")
	_install(c, B, 2, MARKET, "demand", "second.demand")
	var facts := _facts(2000)
	facts[0].throughput_numerator = 0
	# Remove only direct routes, retaining authorized warehouse->same-region market.
	var routes := _routes(true, true)
	var warehouse_routes: Array = []
	for row in routes:
		if row.source_facility_id == WAREHOUSE:
			warehouse_routes.append(row)
	_ok(_call(c, "replace_facts", [SESSION, 2, 6, facts, warehouse_routes, [_warehouse()]]), "two SKU explicit warehouse-only sale routes")
	var out := _call(c, "advance_world", [SESSION, 9, 9, 2])
	_ok(out, "shared warehouse egress")
	_expect(out.sold_quanta == 125, "50/min egress is shared across products and routes")
	for row in out.sale_receipts:
		_expect(row.source_facility_id == WAREHOUSE and row.gdp_milli == row.quantity_quanta, "shared egress still uses real sale receipts")
	_conserve(c)

func _capacity_and_source_generation() -> void:
	var c: Object = _setup(true, 2000)
	var tiny := _warehouse()
	tiny.capacity_quanta = 60
	_ok(_call(c, "replace_facts", [SESSION, 2, 0, _facts(2000), _routes(true), [tiny]]), "explicit component-only sixty-quanta capacity")
	var flow := _call(c, "advance_world", [SESSION, 3, 3, 2])
	_ok(flow, "limited warehouse flow")
	_expect(flow.transferred_quanta == 60 and _stock(c, WAREHOUSE).available_quanta == 60, "warehouse capacity shared and physically binding")
	var shrunk := tiny.duplicate(true)
	shrunk.capacity_quanta = 25
	_ok(_call(c, "replace_facts", [SESSION, 3, 3, _facts(2000), _routes(true), [shrunk]]), "authorized capacity shrink")
	var old_stock := _stock(c, WAREHOUSE)
	_expect(old_stock.available_quanta == 25 and old_stock.destroyed_quanta == 35 and _gdp(c) == 0, "capacity loss destroys only overflow without income")
	var rebuilt := _warehouse()
	rebuilt.facility_generation = 2
	rebuilt.slot_generation = 2
	rebuilt.profile_source_ref = REF + ":generation2"
	_ok(_call(c, "replace_facts", [SESSION, 4, 3, _facts(2000), _routes(true), [rebuilt]]), "new authoritative warehouse generation")
	_expect(_stock(c, WAREHOUSE, 1).available_quanta == 0 and _stock(c, WAREHOUSE, 1).destroyed_quanta == 60, "removed generation cannot carry or resell old inventory")
	var next := _call(c, "advance_world", [SESSION, 4, 4, 4])
	_ok(next, "new generation transfer")
	_expect(next.transferred_quanta == 41 and next.transfer_receipts[0].warehouse_generation == 2, "new source profile resets fractional carry and receipt generation")
	_expect(_stock(c, WAREHOUSE, 2).received_quanta == 41, "new warehouse generation starts a distinct SKU ledger")
	var snapshot := _checkpoint(c)
	_expect(c.call("_validate_state", snapshot.state), "valid generation change is fully state validated")
	_conserve(c)

func _factory_deletion_keeps_real_warehouse_stock() -> void:
	var c: Object = _setup(true, 2000)
	_ok(_call(c, "advance_world", [SESSION, 3, 3, 1]), "real stored inventory before factory loss")
	var facts := _facts(2000)
	facts.remove_at(0)
	var warehouse_routes: Array = []
	for row in _routes(true):
		if row.source_facility_id == WAREHOUSE:
			warehouse_routes.append(row)
	_ok(_call(c, "replace_facts", [SESSION, 2, 3, facts, warehouse_routes, [_warehouse()]]), "factory destroyed while warehouse survives")
	_expect(_stock(c, FACTORY).available_quanta == 0 and _stock(c, FACTORY).destroyed_quanta == 25, "factory loss destroys only its remaining physical stock")
	_expect(_stock(c, WAREHOUSE).available_quanta == 125, "surviving warehouse does not rely on destroyed producer generation")
	_install(c, B, 1, MARKET, "demand", "post.factory.loss.demand")
	var sale := _call(c, "advance_world", [SESSION, 6, 6, 2])
	_ok(sale, "surviving warehouse real order")
	_expect(sale.produced_quanta == 0 and sale.sold_quanta == 125 and _stock(c, WAREHOUSE).available_quanta == 0, "only stored goods complete demand after producer loss")
	_expect(_gdp(c) == 125 and (_private(c, A).completed_gdp_milli as Dictionary).life == 125, "real warehouse sale reaches completed GDP")
	_expect(c.call("_validate_state", _checkpoint(c).state), "destroyed source historical ledgers remain valid")
	_conserve(c)

func _checkpoint_and_privacy() -> void:
	var c: Object = _setup(true, 2000)
	var before := _checkpoint(c)
	var first := _call(c, "advance_world", [SESSION, 3, 3, 1])
	_ok(first, "checkpoint real transfers")
	var captured := _checkpoint(c)
	_expect(c.call("_validate_state", captured.state), "captured full warehouse state validates")
	var external: Object = _setup(true, 2000)
	_reject(external, "restore_checkpoint", [SESSION, captured], "another Core cannot import warehouse private checkpoint")
	var old_shape := captured.duplicate(true)
	old_shape.schema = "v076.commodity_isolated_checkpoint.v1"
	_reject(c, "restore_checkpoint", [SESSION, old_shape], "unissued old snapshot schema cannot masquerade as current warehouse checkpoint")
	for field in ["received_quanta", "transferred_quanta", "quantity_quanta", "ingress_remainder"]:
		var altered := (captured.state as Dictionary).duplicate(true)
		_expect(_tamper(altered, field), "actual state field exists: " + field)
		_expect(not c.call("_validate_state", altered), "closed state rejects broken physical/remainder/receipt ledger: " + field)
	_replay(c, "advance_world", [SESSION, 3, 3, 1], "same clock cannot duplicate transfer receipts or counts")
	_ok(_call(c, "restore_checkpoint", [SESSION, before]), "valid same-instance rollback remains supported")
	var again := _call(c, "advance_world", [SESSION, 3, 3, 1])
	_expect(var_to_bytes(first) == var_to_bytes(again), "rollback reexecutes exact deterministic transfer receipts, no double credit")
	_expect(var_to_bytes(captured) == var_to_bytes(_checkpoint(c)), "same-instance rollback/reexecution restores exact state and inventory")
	var owner := _private(c, A)
	var rival := _private(c, B)
	_expect(not (owner.warehouse_buffers as Array).is_empty() and (rival.warehouse_buffers as Array).is_empty(), "private warehouse facts are owner scoped")
	_expect(not (owner.transfer_receipts as Array).is_empty() and (rival.transfer_receipts as Array).is_empty() and (rival.stocks as Array).is_empty(), "rival cannot read private warehouse quantity/history")
	var pub := _call(c, "public_snapshot", [SESSION])
	var keys := pub.keys()
	keys.sort()
	_expect(var_to_bytes(keys) == var_to_bytes(["accepted", "reason_code", "replayed", "schema", "world_tick"]), "public economy remains clock-only whitelist")
	var checkpoint_before := _checkpoint(c)
	owner.stocks[0].available_quanta = -999
	owner.warehouse_buffers[0].capacity_quanta = 999
	owner.transfer_receipts.clear()
	_expect(var_to_bytes(checkpoint_before) == var_to_bytes(_checkpoint(c)), "private warehouse output remains detached/read-only to authority")
	_expect(not _call(c, "private_snapshot", [SESSION, "unknown.owner"]).accepted, "unknown warehouse viewer fails closed")
	_conserve(c)

func _bounded_recent_history() -> void:
	var c: Object = _setup(true, 2000)
	var out := _call(c, "advance_world", [SESSION, 200, 200, 1])
	_ok(out, "two hundred actual transfers")
	_expect(out.transfer_receipt_count == 200 and (out.transfer_receipts as Array).size() == 64, "bulk result exposes actual count and bounded recent receipts")
	var private := _private(c, A)
	_expect((private.transfer_receipts as Array).size() == 64 and _stock(c, WAREHOUSE).received_quanta == 8333, "lifetime stock counters survive bounded diagnostic history")
	var cp := _checkpoint(c)
	_expect((cp.state.transfer_receipts as Array).size() == 64 and (cp.state.last_clock_result.transfer_receipts as Array).size() == 64, "checkpoint contains no unbounded transfer history")
	_expect(c.call("_validate_state", cp.state), "bounded receipt window still validates complete physical conservation")
	_conserve(c)
	comparisons["bounded_history"] = {"actual_transfer_count": out.transfer_receipt_count, "recent_receipt_count": 64, "lifetime_received_quanta": 8333}

func _setup(with_warehouse: bool, factory_capacity: int, demand_now: bool = false, second_product: bool = false) -> Object:
	var c: Object = CORE.new()
	_ok(_call(c, "begin_session", [SESSION, MATCH, [A, B], _config(), 0]), "new warehouse fixture session")
	for owner in [A, B]:
		_ok(_call(c, "sync_inventory", [SESSION, owner, 1, 1, _cards(owner)]), "fixture Native9 card inventory")
	_ok(_call(c, "replace_facts", [SESSION, 1, 0, _facts(factory_capacity), _routes(with_warehouse, second_product), [_warehouse()] if with_warehouse else []]), "explicit native facilities/routes/buffers")
	_install(c, A, 0, FACTORY, "production", "fixture.production")
	if second_product:
		_install(c, A, 2, FACTORY, "production", "fixture.second.production")
	if demand_now:
		_install(c, B, 0, MARKET, "demand", "fixture.immediate.demand")
	return c

func _native(id: String, owner: String, type: String) -> Dictionary:
	return {"slot_id": "slot." + id, "facility_id": id, "facility_generation": 1, "slot_generation": 1,
		"owner_id": owner, "facility_type": type, "industry_id": "life", "region_id": "region.fixture.same",
		"region_revision": 1, "rank": 1, "damage_revision": 0}

func _facts(capacity: int) -> Array:
	var facts: Array = []
	for row in [[FACTORY, A, "factory"], [MARKET, B, "market"]]:
		var fact := _native(row[0], row[1], row[2])
		fact.merge({"storage_capacity_quanta": capacity, "throughput_numerator": 1000, "throughput_denominator": 1000, "profile_source_ref": REF})
		facts.append(fact)
	return facts

func _warehouse() -> Dictionary:
	var fact := _native(WAREHOUSE, A, "warehouse")
	var native: Dictionary = WAREHOUSE_POLICY.runtime_facts(1, "dark")
	fact.merge({"capacity_quanta": native.capacity * 1000, "ingress_rate_numerator": native.ingress_throughput * 1000,
		"egress_rate_numerator": native.egress_throughput * 1000, "rate_denominator": 1200, "profile_source_ref": REF})
	return fact

func _routes(with_warehouse: bool, second_product: bool = false) -> Array:
	var rows: Array = []
	for source in [FACTORY, WAREHOUSE] if with_warehouse else [FACTORY]:
		for product in [PRODUCT, OTHER_PRODUCT] if second_product else [PRODUCT]:
			rows.append({"route_id": "fixture.route." + WIRE.fingerprint([source, product]), "source_facility_id": source,
				"demand_facility_id": MARKET, "product_id": product, "capacity_quanta_per_tick": 300, "source_ref": REF})
	return rows

func _config() -> Dictionary:
	var products: Array = []
	var definitions: Array = []
	for row in [[ITEM, PRODUCT], [OTHER, OTHER_PRODUCT]]:
		products.append({"product_id": row[1], "primary_color": "life", "sale_gdp_numerator": 1, "sale_gdp_denominator": 1, "source_ref": REF})
		for level in [1, 2, 3]:
			definitions.append({"commodity_id": row[0], "product_id": row[1], "primary_color": "life", "level": level,
				"production_numerator": 1000 * level, "demand_numerator": 1000 * level, "rate_denominator": 20, "source_ref": REF})
	return {"schema": "v076.commodity_isolated_config.v1", "execution_route": "isolated_only", "colors": ["life"], "quantity_scale": 1000,
		"throughput_scale": 1000, "max_catchup_ticks": 200, "gdp_window_ticks": 1200,
		"allocation_policy": "rotating_route_priority_provisional_v1", "installation_policy": "consume_card_release_on_invalid_provisional_v1",
		"facility_invalidated_stock_policy": "discard_isolated_provisional_v1", "provisional_reason": REF,
		"commodity_definitions": definitions, "products": products}

func _cards(owner: String) -> Array:
	var cards: Array = []
	for index in range(3):
		var level: int = 3 if index == 1 else 1
		var id: String = "fixture.card.%s.%d" % [owner, index]
		var tracks: Array = []
		var claims: Array = []
		for n in range(level):
			tracks.append("fixture.track.%s.%d" % [id, n])
			claims.append("fixture.claim.%s.%d" % [id, n])
		cards.append({"instance_id": id, "owner_player_id": owner, "commodity_id": OTHER if index == 2 else ITEM, "primary_color": "life",
			"level": level, "locked": false, "available_from_batch_id": 1, "source_track_instance_ids": tracks, "claim_receipt_ids": claims})
	return cards

func _install(c: Object, owner: String, index: int, facility: String, mode: String, request: String) -> void:
	var reserved := _call(c, "reserve_install", [SESSION, request, owner, "fixture.card.%s.%d" % [owner, index], facility, mode])
	_ok(reserved, "reserve real fixture commodity card")
	_ok(_call(c, "commit_install", [SESSION, reserved.get("reservation_id", "")]), "consume once into explicit fixture installation")

func _stock(c: Object, facility: String, generation: int = 1) -> Dictionary:
	for stock in _private(c, A).stocks:
		if stock.facility_id == facility and stock.facility_generation == generation:
			return stock
	return {}

func _private(c: Object, owner: String) -> Dictionary:
	return _call(c, "private_snapshot", [SESSION, owner])

func _gdp(c: Object) -> int:
	return int((_private(c, A).gdp_totals_milli as Dictionary).life)

func _checkpoint(c: Object) -> Dictionary:
	var result := _call(c, "capture_checkpoint", [SESSION])
	_ok(result, "capture issued checkpoint")
	return (result.get("checkpoint", {}) as Dictionary).duplicate(true)

func _conserve(c: Object) -> void:
	var produced: int = 0
	var available: int = 0
	var sold: int = 0
	var destroyed: int = 0
	var received: int = 0
	var transferred: int = 0
	for stock in _private(c, A).stocks:
		_expect(stock.produced_quanta + stock.received_quanta == stock.available_quanta + stock.sold_quanta + stock.destroyed_quanta + stock.transferred_quanta, "each SKU/facility generation physical conservation")
		produced += stock.produced_quanta
		available += stock.available_quanta
		sold += stock.sold_quanta
		destroyed += stock.destroyed_quanta
		received += stock.received_quanta
		transferred += stock.transferred_quanta
	_expect(received == transferred and produced == available + sold + destroyed, "transfer is closed double-entry, total real goods conserved")
	_expect(c.call("_validate_state", _checkpoint(c).state), "whole physical authority state validates")

func _call(c: Object, method: String, args: Array) -> Dictionary:
	var result: Variant = c.callv(method, args)
	if result is Dictionary:
		return result
	_expect(false, method + " must return Dictionary")
	return {}

func _reject(c: Object, method: String, args: Array, label: String) -> void:
	var before := _checkpoint(c)
	var result := _call(c, method, args)
	_expect(not result.get("accepted", true) and not str(result.get("reason_code", "")).is_empty(), label + " rejects")
	_expect(var_to_bytes(before) == var_to_bytes(_checkpoint(c)), label + " is authority-neutral")

func _replay(c: Object, method: String, args: Array, label: String) -> void:
	var before := _checkpoint(c)
	var result := _call(c, method, args)
	_ok(result, label)
	_expect(result.get("replayed", false), label + " explicitly reports replay")
	_expect(var_to_bytes(before) == var_to_bytes(_checkpoint(c)), label + " changes no authority")

func _tamper(value: Variant, field: String) -> bool:
	if value is Dictionary:
		if value.has(field) and typeof(value[field]) == TYPE_INT:
			value[field] = 1200 if field == "ingress_remainder" else int(value[field]) + 1
			return true
		for child in value.values():
			if _tamper(child, field):
				return true
	elif value is Array:
		for child in value:
			if _tamper(child, field):
				return true
	return false

func _ok(result: Dictionary, label: String) -> void:
	_expect(result.get("accepted", false), label + " accepted")

func _expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error(label)
