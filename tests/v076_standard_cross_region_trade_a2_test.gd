extends SceneTree

const TradeAuthority := preload("res://scripts/v076/economy/v076_standard_trade_authority.gd")
const InstallBridge := preload("res://scripts/v076/economy/v076_commodity_install_authority_bridge.gd")
const V073_OWNER_PATH := "res://scripts/v073_runtime/v073_sample_runtime_owner.gd"
const RoutePublicSnapshot := preload("res://scripts/viewmodels/optional_route_public_snapshot.gd")
const COMPOSITION_SCENE := "res://scenes/runtime/V075RuntimeComposition.tscn"
const SCREEN_SCENE := "res://scenes/ui/v075/V075SampleGameScreen.tscn"

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)


func _run() -> void:
	if OS.get_cmdline_user_args().has("--goods-map-ui"):
		await _test_bilingual_ui_and_dual_map_projection("zh_Hans")
		await _test_bilingual_ui_and_dual_map_projection("en")
		print("GOODS_MAP_UI_ONLY|", JSON.stringify({"checks":_checks, "failures":_failures}))
		quit(0 if _failures.is_empty() else 1)
		return
	_test_independent_quote_rng_and_tiers()
	_test_market_before_factory_transit_and_negative_controls()
	await _test_four_seat_seed_900626427_and_exact_once_batch()
	await _test_four_seat_seed_900626427_natural_08_to_11_trade()
	_test_cash_participant_a2_exact_math_and_idempotency()
	_test_in_transit_checkpoint_across_price_revision_and_replay()
	await _test_bilingual_ui_and_dual_map_projection("zh_Hans")
	await _test_bilingual_ui_and_dual_map_projection("en")
	TranslationServer.set_locale("zh_Hans")
	print("V076_STANDARD_CROSS_REGION_TRADE_A2_TEST|%s" % JSON.stringify({
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"checks": _checks,
		"failures": _failures,
	}))
	quit(0 if _failures.is_empty() else 1)


func _test_independent_quote_rng_and_tiers() -> void:
	var a := TradeAuthority.new()
	var b := TradeAuthority.new()
	var c := TradeAuthority.new()
	var ra: Dictionary = a.begin("sess.rng.a", 900626427, "map.rev.1")
	var rb: Dictionary = b.begin("sess.rng.b", 900626427, "map.rev.1")
	var rc: Dictionary = c.begin("sess.rng.c", 900626424, "map.rev.1")
	_expect(bool(ra.get("accepted", false)) and bool(rb.get("accepted", false)) and bool(rc.get("accepted", false)), "quote authorities initialize cleanly")
	var ma: Dictionary = a.public_market_snapshot()
	var mb: Dictionary = b.public_market_snapshot()
	var mc: Dictionary = c.public_market_snapshot()
	_expect(ma == mb, "same seed yields byte-identical initial public market quotes")
	_expect(ma.quotes_by_product != mc.quotes_by_product, "distinct match seed yields distinct independent market quotes")
	_expect(int(ma.price_min_cents) == 100 and int(ma.price_max_cents) == 600 and int(ma.currency_scale) == 100, "default price bounds are 100..600 cents and 100c = 1 credit")
	_expect((ma.quotes_by_product as Dictionary).size() == 12, "all 12 published alpha01 standard commodities receive quotes")
	for product_id: String in ma.quotes_by_product:
		var q: Dictionary = ma.quotes_by_product[product_id]
		var p := int(q.get("price_cents", 0))
		_expect(p >= 100 and p <= 600, "quote for %s stays in 100..600 cents: %d" % [product_id, p])
	var bad := TradeAuthority.new()
	_expect(not bool(bad.begin("sess.bad", 1, "map", {"min_cents": 0, "max_cents": 600}).get("accepted", true)), "invalid zero price bound rejected")
	var fixed := TradeAuthority.new()
	var fixed_ok: Dictionary = fixed.begin("sess.fixed", 900626427, "map", {
		"min_cents": 250, "max_cents": 250,
		"tiers": [{"label": "test_250", "weight": 1, "min_cents": 250, "max_cents": 250, "volatility_cents": 0}],
	})
	_expect(bool(fixed_ok.get("accepted", false)) and fixed.product_price_cents("梦境香氛") == 250, "configurable tier policy supports exact 250c unit pricing")


func _test_cash_participant_a2_exact_math_and_idempotency() -> void:
	var cash: RefCounted = _new_cash_participant("player.seller")
	var quote0: Dictionary = cash.normal_card_cash_quote_v1()
	var card_price: int = int(quote0.cash_price)
	_expect(int(quote0.credits_remaining) == 24 and cash.remainder_cents_v1() == 0 and card_price == int(cash.get("NORMAL_CARD_PURCHASE_CASH_PRICE")), "starts at 24 credits, 0 remainder cents, and authoritative card price")
	var receipt1 := _signed_receipt("std.sale.test.0001", "player.seller", "region.007", "region.010", 1, 250, 40)
	var out1: Dictionary = cash.apply_commodity_sale_receipt_v1(receipt1)
	_expect(bool(out1.accepted) and not bool(out1.replayed) and int(out1.credits_after) == 26 and int(out1.remainder_cents_after) == 50, "24 credits + 0c + 250c sale => 26 credits + 50c remainder")
	_expect(int(cash.normal_card_cash_quote_v1().credits_remaining) == 26 and cash.remainder_cents_v1() == 50, "live quote reflects 26 available credits and 50 remainder cents")

	# Replay exact same receipt => exact-once no-op
	var replay1: Dictionary = cash.apply_commodity_sale_receipt_v1(receipt1)
	_expect(bool(replay1.accepted) and bool(replay1.replayed) and int(cash.normal_card_cash_quote_v1().credits_remaining) == 26 and cash.remainder_cents_v1() == 50, "replaying same receipt never double-credits cash or remainder")

	# Tampered payload with same receipt_id => fail-closed collision
	var tampered := receipt1.duplicate(true)
	tampered["gross_cents"] = 500
	tampered["receipt_fingerprint"] = "tampered.fp"
	var col: Dictionary = cash.apply_commodity_sale_receipt_v1(tampered)
	_expect(not bool(col.accepted) and str(col.reason_code) == "sale_receipt_collision" and int(cash.normal_card_cash_quote_v1().credits_remaining) == 26 and cash.remainder_cents_v1() == 50, "receipt_id payload collision fails closed without mutating balance")

	# Normal card purchase debits authoritative NORMAL_CARD_PURCHASE_CASH_PRICE and preserves 50c remainder
	var prep: Dictionary = cash.prepare_acquisition_v1({"participant_role": "cash", "transaction_id": "tx.buy.1"})
	var comm: Dictionary = cash.commit_prepared_acquisition_v1(str(prep.reservation_id), {"receipt_fingerprint": "fp.buy.1"})
	var expected_after_buy: int = 26 - card_price
	_expect(bool(comm.accepted) and int(cash.normal_card_cash_quote_v1().credits_remaining) == expected_after_buy and cash.remainder_cents_v1() == 50, "buying normal card debits authoritative card price while preserving 50c remainder")

	# Second 250c sale carries 50c + 250c = 300c => +3 credits, 0 remainder
	var receipt2 := _signed_receipt("std.sale.test.0002", "player.seller", "region.007", "region.010", 1, 250, 80)
	var out2: Dictionary = cash.apply_commodity_sale_receipt_v1(receipt2)
	_expect(bool(out2.accepted) and int(out2.credits_after) == expected_after_buy + 3 and int(out2.remainder_cents_after) == 0, "post-buy credits + 50c + 250c => +3 credits and 0c remainder")


func _test_market_before_factory_transit_and_negative_controls() -> void:
	var sites: Dictionary = {
		"fac.08": {"slot_id": "slot.08", "facility_id": "fac.08", "facility_generation": 1, "slot_generation": 1, "owner_id": "player.0", "facility_type": "factory", "industry_id": "commerce", "region_id": "region.007", "region_revision": 1, "rank": 1, "damage_revision": 0},
		"mkt.11": {"slot_id": "slot.11", "facility_id": "mkt.11", "facility_generation": 1, "slot_generation": 1, "owner_id": "player.0", "facility_type": "market", "industry_id": "commerce", "region_id": "region.010", "region_revision": 1, "rank": 1, "damage_revision": 0},
		"mkt.far": {"slot_id": "slot.far", "facility_id": "mkt.far", "facility_generation": 1, "slot_generation": 1, "owner_id": "player.1", "facility_type": "market", "industry_id": "commerce", "region_id": "region.015", "region_revision": 1, "rank": 1, "damage_revision": 0},
	}
	var lookup := func(fid: String) -> Dictionary:
		return (sites.get(fid, {}) as Dictionary).duplicate(true)
	var trade := TradeAuthority.new()
	var policy := {
		"min_cents": 250, "max_cents": 250,
		"tiers": [{"label": "fixed_250", "weight": 1, "min_cents": 250, "max_cents": 250, "volatility_cents": 0}],
	}
	_expect(bool(trade.begin("sess.mbf", 900626427, "map.fp", policy).get("accepted", false)), "trade authority starts with 250c tier")

	var work_by_inst: Dictionary = {
		"inst.mkt.11": {"owner_id": "player.0", "facility_id": "mkt.11", "region_id": "region.010", "commodity_id": "commodity.dream_fragrance.rank_1", "mode": "demand", "total_milliunits": 0, "remainder": 0},
	}
	# Step 1: Market before factory (ticks 1..3) -> accrues demand backlog, 0 sales, 0 GDP, 0 flows
	for t in range(1, 4):
		var due: Array = trade.advance_world_tick(t, work_by_inst, {"inst.mkt.11": 500}, [], lookup)
		_expect(due.is_empty(), "market before factory emits no sales at tick %d" % t)
	var dbg1: Dictionary = trade.debug_snapshot()
	_expect(int(dbg1.demand_pool_milliunits.get("inst.mkt.11", 0)) == 1500 and int(dbg1.in_transit_count) == 0 and (trade.region_commodity_gdp_cents() as Dictionary).is_empty(), "market-before-factory accrues 1500 milliunits backlog with 0 shipments and 0 GDP")

	# Step 2: Negative control - non-adjacent market (no direct route passed) + unrouted factory does not hoard
	work_by_inst["inst.fac.08"] = {"owner_id": "player.0", "facility_id": "fac.08", "region_id": "region.007", "commodity_id": "commodity.dream_fragrance.rank_1", "mode": "production", "total_milliunits": 0, "remainder": 0}
	var no_route_due: Array = trade.advance_world_tick(4, work_by_inst, {"inst.fac.08": 1500}, [], lookup)
	_expect(no_route_due.is_empty() and int(trade.debug_snapshot().supply_pool_milliunits.get("inst.fac.08", 0)) == 0, "unrouted factory creates no sale and hoards no phantom inventory")

	# Step 3: Direct route 08 -> 11 activates; factory produces 1000 milliunits at tick 5 -> dispatches shipment arriving at tick 25
	var direct_route := RouteNetworkRuntimeController.direct_route_candidate("region.007", "region.010", ["region.010"], "map.fp")
	var direct_pairs := [{"supply_installation_id": "inst.fac.08", "demand_installation_id": "inst.mkt.11", "commodity_id": "commodity.dream_fragrance.rank_1", "product_id": "梦境香氛", "route": direct_route}]
	var due5: Array = trade.advance_world_tick(5, work_by_inst, {"inst.fac.08": 1000}, direct_pairs, lookup)
	_expect(due5.is_empty() and int(trade.debug_snapshot().in_transit_count) == 1, "cross-region dispatch enters transit for 20 ticks before settling")
	_expect((trade.public_actual_flow_snapshot().rows as Array).is_empty(), "in-transit shipment does not publish premature public map flow")

	# Still in transit at tick 24
	var due24: Array = trade.advance_world_tick(24, work_by_inst, {}, direct_pairs, lookup)
	_expect(due24.is_empty() and int(trade.debug_snapshot().in_transit_count) == 1, "shipment remains in transit at tick 24")

	# Arrives at tick 25 => 1 whole unit settled at 250 cents!
	var due25: Array = trade.advance_world_tick(25, work_by_inst, {}, direct_pairs, lookup)
	_expect(due25.size() == 1 and int(due25[0].units) == 1 and int(due25[0].unit_price_cents) == 250 and int(due25[0].gross_cents) == 250, "shipment arrives at tick 25 with 1 unit at 250c")
	var rec1: Dictionary = trade.record_settled_sale_receipt(due25[0], 24, 0, 26, 50)
	_expect(bool(rec1.accepted) and not bool(rec1.replayed) and int(trade.region_commodity_gdp_cents().get("region.010", 0)) == 250, "Region 11 (region.010) records exact +250c commodity GDP")
	var rec1_replay: Dictionary = trade.record_settled_sale_receipt(due25[0], 24, 0, 26, 50)
	_expect(bool(rec1_replay.accepted) and bool(rec1_replay.replayed) and int(trade.region_commodity_gdp_cents().get("region.010", 0)) == 250, "replaying sale receipt does not double-count Region 11 GDP")
	var flow_snap: Dictionary = trade.public_actual_flow_snapshot()
	_expect(bool(flow_snap.available) and int(flow_snap.public_revision) == 1 and (flow_snap.rows as Array).size() == 1, "settled trade publishes exactly one public flow row")
	var row0: Dictionary = flow_snap.rows[0]
	_expect(str(row0.from_region_id) == "region.007" and str(row0.to_region_id) == "region.010" and str(row0.commodity_id) == "梦境香氛" and str(row0.route_id) == "direct:region.007>region.010", "public flow row names exact 08->11 route and Dream Fragrance product")
	for forbidden: String in RoutePublicSnapshot.FORBIDDEN_KEYS:
		_expect(not row0.has(forbidden), "public flow row omits forbidden key: " + forbidden)

	# Step 4: Negative control - market destroyed while shipment is in transit => expires with 0 sales
	var due26: Array = trade.advance_world_tick(26, work_by_inst, {"inst.fac.08": 1000, "inst.mkt.11": 1000}, direct_pairs, lookup)
	_expect(due26.is_empty() and int(trade.debug_snapshot().in_transit_count) == 1, "second shipment enters transit")
	sites.erase("mkt.11")
	var due46: Array = trade.advance_world_tick(46, work_by_inst, {}, direct_pairs, lookup)
	_expect(due46.is_empty() and int(trade.debug_snapshot().expired_shipment_count) == 1 and int(trade.region_commodity_gdp_cents().get("region.010", 0)) == 250, "destroying destination market mid-transit cancels arrival with 0 cash and 0 GDP")


func _test_in_transit_checkpoint_across_price_revision_and_replay() -> void:
	var sites: Dictionary = {
		"fac.08": {"slot_id": "slot.08", "facility_id": "fac.08", "facility_generation": 1, "slot_generation": 1, "owner_id": "player.0", "facility_type": "factory", "industry_id": "commerce", "region_id": "region.007", "region_revision": 1, "rank": 1, "damage_revision": 0},
		"mkt.11": {"slot_id": "slot.11", "facility_id": "mkt.11", "facility_generation": 1, "slot_generation": 1, "owner_id": "player.0", "facility_type": "market", "industry_id": "commerce", "region_id": "region.010", "region_revision": 1, "rank": 1, "damage_revision": 0},
	}
	var lookup := func(fid: String) -> Dictionary:
		return (sites.get(fid, {}) as Dictionary).duplicate(true)
	var work_by_inst: Dictionary = {
		"inst.fac.08": {"owner_id": "player.0", "facility_id": "fac.08", "region_id": "region.007", "commodity_id": "commodity.dream_fragrance.rank_1", "mode": "production", "total_milliunits": 1000, "remainder": 0},
		"inst.mkt.11": {"owner_id": "player.0", "facility_id": "mkt.11", "region_id": "region.010", "commodity_id": "commodity.dream_fragrance.rank_1", "mode": "demand", "total_milliunits": 1000, "remainder": 0},
	}
	var direct_pairs: Array = [{
		"supply_installation_id": "inst.fac.08",
		"demand_installation_id": "inst.mkt.11",
		"commodity_id": "commodity.dream_fragrance.rank_1",
		"product_id": "梦境香氛",
		"route": {"route_id": "direct:region.007>region.010", "mode_tags": ["direct"], "ordered_region_ids": ["region.007", "region.010"]},
	}]

	var trade := TradeAuthority.new()
	var started: Dictionary = trade.begin("sess.cp.transit", 900626427, "map.fp.cp")
	_expect(bool(started.get("accepted", false)), "in-transit checkpoint trade authority starts with seed 900626427")
	var cash: RefCounted = _new_cash_participant("player.0")
	var init_price := int(trade.product_price_cents("梦境香氛"))
	var init_rev := int(trade.public_market_snapshot().get("price_revision", 0))
	_expect(init_price == 406 and init_rev == 1, "seed 900626427 Dream Fragrance starts at 406c rev 1 (got %d rev %d)" % [init_price, init_rev])

	# Step 1: Dispatch 1 whole unit at tick 590 (arrives at tick 610, crossing tick 600 revision boundary)
	var due590: Array = trade.advance_world_tick(590, work_by_inst, {"inst.fac.08": 1000, "inst.mkt.11": 1000}, direct_pairs, lookup)
	var dbg590: Dictionary = trade.debug_snapshot()
	_expect(due590.is_empty() and int(dbg590.get("in_transit_count", 0)) == 1 and int(dbg590.get("price_revision", 0)) == 1, "shipment is in transit at tick 590 before price revision")

	# Step 2: Capture checkpoint while shipment is in transit (before tick 600 price revision)
	var cp_trade: Dictionary = trade.capture_checkpoint()
	var cp_cash: Dictionary = cash.call("capture_checkpoint_v1") as Dictionary
	var rng_at_cp: Dictionary = (dbg590.get("quote_rng", {}) as Dictionary).duplicate(true)
	var shipments_at_cp: Array = (dbg590.get("in_transit_shipments", []) as Array).duplicate(true)

	# Step 3 (Run 1): Advance ticks 591..610 across tick 600 dynamic price revision -> settle at arrival active quote
	var due_run1: Array = []
	var price_at_600 := 0
	var rev_at_600 := 0
	for tick in range(591, 611):
		var due: Array = trade.advance_world_tick(tick, work_by_inst, {}, direct_pairs, lookup)
		if tick == 600:
			price_at_600 = int(trade.product_price_cents("梦境香氛"))
			rev_at_600 = int(trade.public_market_snapshot().get("price_revision", 0))
			_expect(due.is_empty() and int(trade.debug_snapshot().get("in_transit_count", 0)) == 1, "shipment remains in transit across tick 600 revision")
		if not due.is_empty():
			due_run1.append_array(due)
	_expect(rev_at_600 == 2 and price_at_600 == 439, "tick 600 revises seed 900626427 Dream Fragrance from 406c to 439c rev 2 (got %d rev %d)" % [price_at_600, rev_at_600])
	_expect(due_run1.size() == 1, "Run 1 settles exactly one shipment at tick 610")
	var r1: Dictionary = due_run1[0] as Dictionary if not due_run1.is_empty() else {}
	_expect(
		int(r1.get("unit_price_cents", 0)) == price_at_600
		and int(r1.get("gross_cents", 0)) == price_at_600
		and int(r1.get("price_revision", 0)) == 2
		and int(r1.get("dispatch_world_tick", 0)) == 590
		and int(r1.get("settled_world_tick", 0)) == 610,
		"Run 1 receipt records arrival-time revised price (439c), revision 2, dispatch 590, settled 610"
	)
	var cash_run1: Dictionary = cash.call("apply_commodity_sale_receipt_v1", r1) as Dictionary
	var gdp_run1: Dictionary = trade.record_settled_sale_receipt(r1, int(cash_run1.get("credits_before", -1)), int(cash_run1.get("remainder_cents_before", -1)), int(cash_run1.get("credits_after", -1)), int(cash_run1.get("remainder_cents_after", -1)))
	var rng_after_run1: Dictionary = (trade.debug_snapshot().get("quote_rng", {}) as Dictionary).duplicate(true)
	_expect(bool(cash_run1.get("accepted", false)) and not bool(cash_run1.get("replayed", true)) and int(cash_run1.get("credits_after", -1)) == 28 and int(cash_run1.get("remainder_cents_after", -1)) == 39, "Run 1 credits seller 24+0c -> 28+39c")
	_expect(bool(gdp_run1.get("accepted", false)) and not bool(gdp_run1.get("replayed", true)) and int(trade.region_commodity_gdp_cents().get("region.010", 0)) == 439, "Run 1 records Region 11 GDP = 439c")

	# Advance across tick 1200 (price_revision = 3) and replay Run 1 receipt -> must use original receipt amount and remain exact-once no-op
	trade.advance_world_tick(1200, work_by_inst, {}, direct_pairs, lookup)
	_expect(int(trade.public_market_snapshot().get("price_revision", 0)) == 3, "tick 1200 advances live market quote to revision 3")
	var cash_replay_r1: Dictionary = cash.call("apply_commodity_sale_receipt_v1", r1) as Dictionary
	var gdp_replay_r1: Dictionary = trade.record_settled_sale_receipt(r1, 24, 0, 28, 39)
	_expect(bool(cash_replay_r1.get("accepted", false)) and bool(cash_replay_r1.get("replayed", false)) and int((cash.call("normal_card_cash_quote_v1") as Dictionary).get("credits_remaining", -1)) == 28 and int(cash.call("remainder_cents_v1")) == 39, "replaying Run 1 receipt after rev 3 keeps original 28+39c without re-pricing")
	_expect(bool(gdp_replay_r1.get("accepted", false)) and bool(gdp_replay_r1.get("replayed", false)) and int(trade.region_commodity_gdp_cents().get("region.010", 0)) == 439, "replaying Run 1 receipt after rev 3 keeps Region 11 GDP at 439c")

	# Step 4: Restore in-transit checkpoint (tick 590) and verify every state field rolled back cleanly
	var restored_trade: Dictionary = trade.restore_checkpoint(cp_trade)
	var restored_cash: Dictionary = cash.call("rollback_v1", cp_cash) as Dictionary
	_expect(bool(restored_trade.get("accepted", false)) and bool(restored_cash.get("accepted", false)), "trade and cash checkpoints restore cleanly to tick 590")
	var dbg_restored: Dictionary = trade.debug_snapshot()
	_expect((dbg_restored.get("quote_rng", {}) as Dictionary) == rng_at_cp, "restored quote_rng state and draw_count match tick 590 checkpoint")
	_expect(int(dbg_restored.get("price_revision", 0)) == 1 and int(trade.product_price_cents("梦境香氛")) == 406, "restored quote reverts to 406c revision 1")
	_expect(int(dbg_restored.get("in_transit_count", 0)) == 1 and (dbg_restored.get("in_transit_shipments", []) as Array) == shipments_at_cp, "restored in-transit shipment matches tick 590 checkpoint")
	_expect(int((cash.call("normal_card_cash_quote_v1") as Dictionary).get("credits_remaining", -1)) == 24 and int(cash.call("remainder_cents_v1")) == 0, "restored seller balance reverts to 24 credits and 0 remainder cents")
	_expect(int(trade.region_commodity_gdp_cents().get("region.010", 0)) == 0 and int(dbg_restored.get("settled_receipt_count", -1)) == 0 and int(dbg_restored.get("public_flow_row_count", -1)) == 0, "restored Region 11 GDP, dedup ledger, and public flow rows revert cleanly to zero")
	_expect(((cash.call("capture_checkpoint_v1") as Dictionary).get("applied_sale_receipts", {}) as Dictionary).is_empty(), "restored cash sale receipt dedup ledger is empty")

	# Step 5 (Run 2): Replay identical ticks 591..610 -> assert byte-identical settlement, RNG, cash, GDP, and dedup replay
	var due_run2: Array = []
	for tick in range(591, 611):
		var due: Array = trade.advance_world_tick(tick, work_by_inst, {}, direct_pairs, lookup)
		if not due.is_empty():
			due_run2.append_array(due)
	_expect(due_run2.size() == 1 and (due_run2[0] as Dictionary) == r1, "Run 2 replay after checkpoint restore yields byte-identical sale receipt")
	var r2: Dictionary = due_run2[0] as Dictionary if not due_run2.is_empty() else {}
	var cash_run2: Dictionary = cash.call("apply_commodity_sale_receipt_v1", r2) as Dictionary
	var gdp_run2: Dictionary = trade.record_settled_sale_receipt(r2, int(cash_run2.get("credits_before", -1)), int(cash_run2.get("remainder_cents_before", -1)), int(cash_run2.get("credits_after", -1)), int(cash_run2.get("remainder_cents_after", -1)))
	var rng_after_run2: Dictionary = (trade.debug_snapshot().get("quote_rng", {}) as Dictionary).duplicate(true)
	_expect(bool(cash_run2.get("accepted", false)) and not bool(cash_run2.get("replayed", true)) and int(cash_run2.get("credits_after", -1)) == 28 and int(cash_run2.get("remainder_cents_after", -1)) == 39, "Run 2 fresh settlement produces identical 28+39c seller balance")
	_expect(bool(gdp_run2.get("accepted", false)) and not bool(gdp_run2.get("replayed", true)) and int(trade.region_commodity_gdp_cents().get("region.010", 0)) == 439, "Run 2 fresh settlement produces identical Region 11 GDP = 439c")
	_expect(rng_after_run2 == rng_after_run1, "Run 2 post-settlement quote_rng matches Run 1 identically")
	var cash_dup2: Dictionary = cash.call("apply_commodity_sale_receipt_v1", r2) as Dictionary
	var gdp_dup2: Dictionary = trade.record_settled_sale_receipt(r2, 24, 0, 28, 39)
	_expect(bool(cash_dup2.get("accepted", false)) and bool(cash_dup2.get("replayed", false)) and bool(gdp_dup2.get("accepted", false)) and bool(gdp_dup2.get("replayed", false)), "Run 2 duplicate receipt replay remains exact-once on both cash and GDP")
	print("IN_TRANSIT_CHECKPOINT_REPLAY|" + JSON.stringify({
		"checkpoint_tick": 590,
		"price_revision_tick": 600,
		"settled_tick": int(r2.get("settled_world_tick", 0)),
		"price_before_revision_cents": init_price,
		"price_at_arrival_cents": int(r2.get("unit_price_cents", 0)),
		"price_revision": int(r2.get("price_revision", 0)),
		"rng_at_checkpoint": rng_at_cp,
		"rng_after_run1": rng_after_run1,
		"rng_after_run2": rng_after_run2,
		"receipt_identical": r2 == r1,
		"credits_after": int(cash_run2.get("credits_after", -1)),
		"remainder_after": int(cash_run2.get("remainder_cents_after", -1)),
		"region_11_gdp_cents": int(trade.region_commodity_gdp_cents().get("region.010", 0)),
	}))


func _test_four_seat_seed_900626427_and_exact_once_batch() -> void:
	var composition := (load(COMPOSITION_SCENE) as PackedScene).instantiate()
	root.add_child(composition)
	await process_frame
	var started: Dictionary = composition.call("submit_intent", composition.call("issue_intent", "new_game.start", {
		"player_count": 4,
		"seed": 900626427,
		"map_seed": 900626427,
		"region_count": 16,
		"geography_complexity": "STANDARD",
		"land_ocean_profile": "BALANCED",
	}))
	_expect(bool(started.get("accepted", false)), "4-seat seed 900626427 starts cleanly through real V075RuntimeComposition")
	if not bool(started.get("accepted", false)):
		composition.queue_free()
		await process_frame
		return
	var owner := composition.get_node("V075RuntimeOwner")
	var local_id := str(owner.call("local_player_id"))
	var snap: Dictionary = owner.call("player_snapshot", local_id)
	var trade_pub: Dictionary = snap.get("standard_trade_public", {})
	var quotes: Dictionary = (trade_pub.get("public_market_snapshot", {}) as Dictionary).get("quotes_by_product", {})
	_expect(bool(trade_pub.get("available", false)) and quotes.has("梦境香氛"), "4-seat seed 900626427 exposes public standard market quotes including Dream Fragrance")
	var df_price := int((quotes.get("梦境香氛", {}) as Dictionary).get("price_cents", 0))
	_expect(df_price >= 100 and df_price <= 600, "Dream Fragrance initial quote on seed 900626427 is in 100..600c: %d" % df_price)
	var own_quotes: Dictionary = snap.get("v076_own_track_purchase_quotes", {})
	_expect(int(own_quotes.get("credits_remaining", -1)) == 24 and int(own_quotes.get("remainder_cents", -1)) == 0, "local player starts at 24 credits and 0 remainder cents")

	# Verify atomic exact-once owner settlement batch (cash + Region 11 GDP together, and replay idempotency)
	var receipt := _signed_receipt("std.sale.owner.0001", local_id, "region.007", "region.010", 1, 250, 20)
	var b1: Dictionary = owner.call("apply_standard_sale_receipt_batch", [receipt])
	_expect(bool(b1.get("accepted", false)) and int(b1.get("applied_count", 0)) == 1 and int(b1.get("replayed_count", 0)) == 0, "owner applies first sale batch atomically")
	var snap_after: Dictionary = owner.call("player_snapshot", local_id)
	var own_after: Dictionary = snap_after.get("v076_own_track_purchase_quotes", {})
	var gdp_after: Dictionary = (snap_after.get("standard_trade_public", {}) as Dictionary).get("region_commodity_gdp_cents", {})
	_expect(int(own_after.get("credits_remaining", -1)) == 26 and int(own_after.get("remainder_cents", -1)) == 50 and int(gdp_after.get("region.010", -1)) == 250, "atomic owner batch yields 26 credits + 50c remainder and Region 11 GDP = 250c")

	# Replay exact same receipt batch => zero duplicate balance or GDP change
	var b2: Dictionary = owner.call("apply_standard_sale_receipt_batch", [receipt])
	_expect(bool(b2.get("accepted", false)) and int(b2.get("applied_count", 0)) == 0 and int(b2.get("replayed_count", 0)) == 1, "replayed owner batch reports exact-once replay")
	var snap_replay: Dictionary = owner.call("player_snapshot", local_id)
	var own_replay: Dictionary = snap_replay.get("v076_own_track_purchase_quotes", {})
	var gdp_replay: Dictionary = (snap_replay.get("standard_trade_public", {}) as Dictionary).get("region_commodity_gdp_cents", {})
	_expect(int(own_replay.get("credits_remaining", -1)) == 26 and int(own_replay.get("remainder_cents", -1)) == 50 and int(gdp_replay.get("region.010", -1)) == 250, "replayed batch leaves both seller balance and Region 11 GDP unchanged")

	# Public privacy check: rival snapshot never gets local player's cash/sales
	var rival_id := ""
	for pid in owner.get("_player_ids") as Array:
		if str(pid) != local_id:
			rival_id = str(pid)
			break
	if not rival_id.is_empty():
		var rival_snap: Dictionary = owner.call("player_snapshot", rival_id)
		_expect(not rival_snap.has("standard_goods_own_sales"), "rival snapshot does not receive local owner sales")
		var rival_flow: Dictionary = (rival_snap.get("standard_trade_public", {}) as Dictionary).get("public_flow_snapshot", {})
		_expect((rival_flow.get("rows", []) as Array).size() == 1, "rival still sees public anonymous flow row")
		_expect(not JSON.stringify(rival_flow).contains(local_id), "public flow row never leaks seller player ID")

	composition.queue_free()
	await process_frame

func _start_four_seat_trade(composition: Node) -> Dictionary:
	return composition.call("submit_intent", composition.call("issue_intent", "new_game.start", {
		"player_count": 4,
		"seed": 900626427,
		"map_seed": 900626427,
		"region_count": 16,
		"geography_complexity": "STANDARD",
		"land_ocean_profile": "BALANCED",
	}))


func _test_four_seat_seed_900626427_natural_08_to_11_trade(composition: Node = null, inspect_sale := Callable()) -> void:
	var owns_composition := composition == null
	if owns_composition:
		composition = (load(COMPOSITION_SCENE) as PackedScene).instantiate()
		root.add_child(composition)
		await process_frame
	var started: Dictionary = await _start_four_seat_trade(composition)
	_expect(bool(started.get("accepted", false)), "natural 08->11 run starts cleanly")
	if not bool(started.get("accepted", false)):
		if owns_composition:
			composition.queue_free()
			await process_frame
		return
	var owner := composition.get_node("V075RuntimeOwner")
	var kernel := composition.get_node("V076DeterministicKernel")
	var local_id := str(owner.call("local_player_id"))

	# R1: Claim Dream Fragrance #1, build Commerce Factory in Region 08 (region.007), build Commerce Market in Region 11 (region.010)
	var snap1: Dictionary = owner.call("player_snapshot", local_id)
	var df_price := int((((snap1.get("standard_trade_public", {}) as Dictionary).get("public_market_snapshot", {}) as Dictionary).get("quotes_by_product", {}) as Dictionary).get("梦境香氛", {}).get("price_cents", 0))
	_expect(df_price >= 100 and df_price <= 600, "natural run quotes Dream Fragrance in 100..600c (%d)" % df_price)
	var claim1 := _claim_track_def(composition, snap1, "commodity.dream_fragrance.rank_1")
	_expect(bool(claim1.get("accepted", false)), "R1 claims Dream Fragrance #1 from shared supply")
	var fac_r08 := _queue_hand_build(composition, owner, local_id, "starter.facility.factory.commerce.rank_1", "region.007", "factory", "commerce")
	var mkt_r11 := _queue_hand_build(composition, owner, local_id, "starter.facility.market.commerce.rank_1", "region.010", "market", "commerce")
	_expect(bool(fac_r08.get("accepted", false)) and bool(mkt_r11.get("accepted", false)), "R1 queues Commerce Factory in Region 08 and Commerce Market in Region 11")
	_advance_to_next_submission(composition, owner, kernel, 2)

	# R2: Claim Dream Fragrance #2, install #1 in Region 08 Factory
	var snap2: Dictionary = owner.call("player_snapshot", local_id)
	var claim2 := _claim_track_def(composition, snap2, "commodity.dream_fragrance.rank_1")
	_expect(bool(claim2.get("accepted", false)), "R2 claims Dream Fragrance #2 from shared supply")
	snap2 = owner.call("player_snapshot", local_id)
	var inst_fac := _queue_commodity_install_in(composition, snap2, "region.007", "production", "commodity.dream_fragrance.rank_1")
	_expect(bool(inst_fac.get("accepted", false)), "R2 queues Dream Fragrance production install in Region 08 factory")
	var inst_mkt_r2 := _queue_commodity_install_in(composition, snap2, "region.010", "demand", "commodity.dream_fragrance.rank_1")
	_advance_to_next_submission(composition, owner, kernel, 3)

	# R3: Install #2 in Region 11 Market (if not already installable in R2)
	if not bool(inst_mkt_r2.get("accepted", false)):
		var snap3: Dictionary = owner.call("player_snapshot", local_id)
		var inst_mkt_r3 := _queue_commodity_install_in(composition, snap3, "region.010", "demand", "commodity.dream_fragrance.rank_1")
		_expect(bool(inst_mkt_r3.get("accepted", false)), "R3 queues Dream Fragrance demand install in Region 11 market")
		_advance_to_next_submission(composition, owner, kernel, 4)

	# Now both Region 08 Factory and Region 11 Market have Dream Fragrance installed!
	# Advance real 20Hz world ticks until the first real cross-region trade produces, transits, arrives, and settles.
	var before_snap: Dictionary = owner.call("player_snapshot", local_id)
	var credits_before := int((before_snap.get("v076_own_track_purchase_quotes", {}) as Dictionary).get("credits_remaining", -1))
	var rem_before := int((before_snap.get("v076_own_track_purchase_quotes", {}) as Dictionary).get("remainder_cents", -1))
	var settled_sale: Dictionary = {}
	var saw_transit := false
	for _t in range(400):
		var adv: Dictionary = kernel.call("advance_ticks", 1)
		if not bool(adv.get("accepted", false)):
			break
		var core: Object = owner.get("_v076_commodity_core")
		if core != null and core.has_method("trade_debug_snapshot"):
			var tdbg: Dictionary = core.call("trade_debug_snapshot")
			if int(tdbg.get("in_transit_count", 0)) > 0:
				saw_transit = true
		var sales: Array = (owner.call("player_snapshot", local_id) as Dictionary).get("standard_goods_own_sales", [])
		if not sales.is_empty():
			settled_sale = sales[0]
			break
	var after_snap: Dictionary = owner.call("player_snapshot", local_id)
	var credits_after := int((after_snap.get("v076_own_track_purchase_quotes", {}) as Dictionary).get("credits_remaining", -1))
	var rem_after := int((after_snap.get("v076_own_track_purchase_quotes", {}) as Dictionary).get("remainder_cents", -1))
	var r11_gdp := int(((after_snap.get("standard_trade_public", {}) as Dictionary).get("region_commodity_gdp_cents", {}) as Dictionary).get("region.010", 0))
	var flow_rows: Array = (((after_snap.get("standard_trade_public", {}) as Dictionary).get("public_flow_snapshot", {}) as Dictionary).get("rows", []) as Array)
	_expect(saw_transit, "natural 08->11 trade passes through real in-transit state before settlement")
	_expect(not settled_sale.is_empty(), "natural 4-seat seed 900626427 completes a real 08->11 trade")
	if not settled_sale.is_empty():
		var gross := int(settled_sale.get("gross_cents", 0))
		var expected_total := credits_before * 100 + rem_before + gross
		_expect(str(settled_sale.from_region_id) == "region.007" and str(settled_sale.to_region_id) == "region.010" and str(settled_sale.product_id) == "梦境香氛", "settled trade is region.007 -> region.010 Dream Fragrance")
		_expect(int(settled_sale.units) >= 1 and int(settled_sale.milliunits) == int(settled_sale.units) * 1000 and gross == int(settled_sale.units) * int(settled_sale.unit_price_cents), "settled trade uses exact whole-unit 1000-milliunit math")
		_expect(credits_after == expected_total / 100 and rem_after == expected_total % 100, "seller credits+remainder match exact Option A2 carry-over")
		_expect(r11_gdp >= gross and r11_gdp > 0, "Region 11 commodity GDP increases by exact gross cents")
		_expect(not flow_rows.is_empty() and str(flow_rows[0].route_id) == "direct:region.007>region.010", "public flow snapshot publishes direct:region.007>region.010")
		var replay_receipt := _reconstruct_settled_receipt(str(owner.get("_v076_commodity_session")), local_id, settled_sale)
		var replay_batch: Dictionary = owner.call("apply_standard_sale_receipt_batch", [replay_receipt])
		var replay_snap: Dictionary = owner.call("player_snapshot", local_id)
		var replay_credits := int((replay_snap.get("v076_own_track_purchase_quotes", {}) as Dictionary).get("credits_remaining", -1))
		var replay_rem := int((replay_snap.get("v076_own_track_purchase_quotes", {}) as Dictionary).get("remainder_cents", -1))
		var replay_r11_gdp := int(((replay_snap.get("standard_trade_public", {}) as Dictionary).get("region_commodity_gdp_cents", {}) as Dictionary).get("region.010", 0))
		_expect(bool(replay_batch.get("accepted", false)) and int(replay_batch.get("applied_count", -1)) == 0 and int(replay_batch.get("replayed_count", -1)) == 1, "replaying real natural 08->11 receipt is exact-once no-op")
		_expect(replay_credits == credits_after and replay_rem == rem_after and replay_r11_gdp == r11_gdp, "replaying real natural 08->11 receipt preserves seller credits, remainder, and Region 11 GDP")
		print("NATURAL_08_TO_11_TRADE|" + JSON.stringify({
			"from_region_id": settled_sale.from_region_id,
			"to_region_id": settled_sale.to_region_id,
			"product_id": settled_sale.product_id,
			"units": settled_sale.units,
			"unit_price_cents": settled_sale.unit_price_cents,
			"gross_cents": gross,
			"credits_before": credits_before,
			"remainder_before": rem_before,
			"credits_after": credits_after,
			"remainder_after": rem_after,
			"region_11_gdp_cents": r11_gdp,
			"public_flow_rows": flow_rows.size(),
		}))
		if inspect_sale.is_valid():
			await inspect_sale.call(flow_rows[0] if not flow_rows.is_empty() else {})
	if owns_composition:
		composition.queue_free()
		await process_frame


func _claim_track_def(comp: Node, snap: Dictionary, def_id: String) -> Dictionary:
	var own_track: Array = (snap.get("unified_track", {}) as Dictionary).get("viewer_private_facts", {}).get("own_segment_items", [])
	for item: Dictionary in own_track:
		if str(item.get("card_definition_id", "")) == def_id and bool(item.get("claimable", false)):
			return comp.call("submit_intent", comp.call("issue_intent", "track.acquire", {"source_instance_id": str(item.instance_id)})) as Dictionary
	return {"accepted": false, "reason_code": "track_def_not_found"}


func _queue_hand_build(comp: Node, owner: Node, actor: String, def_id: String, region_id: String, facility_type: String, industry_id: String) -> Dictionary:
	var snap: Dictionary = owner.call("player_snapshot", actor)
	var hand: Array = (snap.get("personal_dbg", {}) as Dictionary).get("facts", {}).get("hand", [])
	var card_id := ""
	for card: Dictionary in hand:
		if str(card.get("definition_id", "")) == def_id:
			card_id = str(card.instance_id)
			break
	if card_id.is_empty():
		return {"accepted": false, "reason_code": "hand_card_not_found"}
	var resolved: Dictionary = comp.call("resolve_map_target", card_id, region_id, facility_type, industry_id, "BUILD_NEW")
	if not bool(resolved.get("accepted", false)):
		return resolved
	var binding: Dictionary = (resolved.get("binding", {}) as Dictionary).duplicate(true)
	return comp.call("submit_intent", comp.call("issue_intent", "card.queue", {
		"card_instance_id": card_id,
		"target_slot_id": str(binding.get("target_slot_id", "")),
		"target_binding": binding,
	})) as Dictionary


func _queue_commodity_install_in(comp: Node, snap: Dictionary, region_id: String, mode: String, commodity_id: String) -> Dictionary:
	for opt: Dictionary in snap.get("commodity_install_actions", []) as Array:
		if str(opt.get("target_region_id", "")) == region_id and str(opt.get("commodity_mode", "")) == mode and str(opt.get("commodity_id", "")) == commodity_id:
			return comp.call("submit_intent", comp.call("issue_intent", "commodity.queue", {
				"card_instance_id": str(opt.card_instance_id),
				"target_slot_id": str(opt.target_slot_id),
				"commodity_mode": mode,
			})) as Dictionary
	return {"accepted": false, "reason_code": "commodity_install_option_not_found"}


func _advance_to_next_submission(comp: Node, owner: Node, kernel: Node, target_batch: int) -> void:
	if str(owner.get("_phase")) == "submission":
		comp.call("submit_intent", comp.call("issue_intent", "submission.lock", {}))
	var guard := 0
	while not (str(owner.get("_phase")) == "submission" and int(owner.get("_batch_number")) >= target_batch) and guard < 2500:
		if str(owner.get("_phase")) == "maintenance":
			comp.call("submit_intent", comp.call("issue_intent", "maintenance.finish", {}))
		var adv: Dictionary = kernel.call("advance_ticks", 1)
		if not bool(adv.get("accepted", false)):
			break
		guard += 1


func _test_bilingual_ui_and_dual_map_projection(locale: String) -> void:
	TranslationServer.set_locale(locale)
	var flow_stub := Node.new()
	var screen := (load(SCREEN_SCENE) as PackedScene).instantiate() as Control
	screen.set("_v075_flow", flow_stub)
	root.add_child(screen)
	for _i in range(3):
		await process_frame
	var board := screen.get("_planet_board") as SpaceSyndicatePlanetBoard
	var maps: Array = [board.get_embedded_map_view(), board.fullscreen_map_view]
	var districts := [
		{"region_id": "region.007", "name": "区域 08", "center": Vector2(420.0, 360.0), "polygon": PackedVector2Array([Vector2(360, 320), Vector2(480, 320), Vector2(480, 400), Vector2(360, 400)])},
		{"region_id": "region.010", "name": "区域 11", "center": Vector2(680.0, 420.0), "polygon": PackedVector2Array([Vector2(620, 380), Vector2(740, 380), Vector2(740, 460), Vector2(620, 460)])},
	]
	for view: Control in maps:
		view.call("set_map", districts, 1400.0, 950.0, -1, [Color.WHITE])
	var viewer := "player.local"
	screen.set("_viewer_player_id", viewer)
	var base_snap := {
		"ruleset_id": "v0.7.5",
		"match_id": "match.ui.a2." + locale,
		"viewer_id": viewer,
		"phase": "submission",
		"batch_number": 2,
		"batch_id": "batch.002",
		"unified_track": {"viewer_actor_id": viewer, "viewer_private_facts": {"own_segment_items": []}},
		"v076_own_track_purchase_quotes": {
			"schema_version": "v076.own_track_purchase_quotes.v1",
			"viewer_id": viewer,
			"credits_remaining": 24,
			"remainder_cents": 0,
			"quotes_by_source_id": {},
		},
		"standard_goods_placements": [
			{"installation_id": "inst.mkt.11", "facility_id": "mkt.11", "slot_id": "slot.11", "region_id": "region.010", "mode": "demand", "commodity_id": "commodity.dream_fragrance.rank_1", "product_id": "梦境香氛", "level": 1, "units_per_minute": 10, "site_rate_milliunits_per_minute": 10000, "work_total_milliunits": 2000},
		],
		"standard_trade_public": {
			"available": true,
			"public_market_snapshot": {
				"visibility_scope": "public",
				"available": true,
				"price_revision": 1,
				"currency_scale": 100,
				"quotes_by_product": {"梦境香氛": {"product_id": "梦境香氛", "commodity_id": "commodity.dream_fragrance.rank_1", "price_cents": 250, "price_revision": 1}},
			},
			"public_flow_snapshot": {
				"available": true,
				"public_revision": 1,
				"selected_commodity_id": "",
				"rows": [{
					"flow_event_id": "commodity-flow-event-0000000001-0001",
					"public_revision": 1,
					"commodity_id": "梦境香氛",
					"from_region_id": "region.007",
					"to_region_id": "region.010",
					"flow_kind": "market_sale",
					"display_label": "已售出",
					"route_id": "direct:region.007>region.010",
					"transport_modes": ["direct"],
					"delivered_units_band": "low",
					"capacity_limited": false,
					"congested": false,
					"last_active_world_effective": 12.5,
					"activity_state": "current_tick",
					"ambient_one_hop": false,
					"low_emphasis": false,
				}],
			},
			"route_geometry_by_route_id": {
				"direct:region.007>region.010": {"ordered_region_ids": ["region.007", "region.010"], "transport_modes": ["direct"]},
			},
			"region_commodity_gdp_cents": {"region.010": 250},
			"world_effective_seconds": 12.5,
		},
	}
	screen.set("_v075_snapshot", base_snap)
	screen.call("_refresh_track_cash_heading", base_snap)
	var heading := screen.find_child("TrackTitle", true, false) as Label
	var expected_24 := "Shared supply · Cash 24" if locale == "en" else "统一卡牌轨 · 现金 24"
	_expect(heading.text == expected_24, "[%s] zero remainder preserves integer cash heading: got '%s'" % [locale, heading.text])

	# Update to 26 credits + 50 remainder cents
	(base_snap.v076_own_track_purchase_quotes as Dictionary)["credits_remaining"] = 26
	(base_snap.v076_own_track_purchase_quotes as Dictionary)["remainder_cents"] = 50
	screen.call("_refresh_track_cash_heading", base_snap)
	var expected_2650 := "Shared supply · Cash 26.50" if locale == "en" else "统一卡牌轨 · 现金 26.50"
	_expect(heading.text == expected_2650, "[%s] nonzero remainder displays 26.50 cash heading: got '%s'" % [locale, heading.text])

	# Region 11 popup displays commodity GDP + public quote price in current locale
	screen.call("_set_public_region_copy", {"region_id": "region.010", "display_name": "区域 11", "terrain_class": "ocean", "sunlit": false, "solar_efficiency_multiplier_bps": 10000, "neighbor_region_ids": ["region.007"], "occupied_facility_count": 1, "potential_facility_slot_count": 3, "public_facilities": [], "dto_fingerprint": "fp.11"})
	var body_text: String = (screen.get("_region_popup_body") as RichTextLabel).text
	var expected_gdp := "Commodity GDP" if locale == "en" else "商品 GDP"
	var expected_quote := "Quote 2.50 (250c)" if locale == "en" else "公开价 2.50（250 分）"
	_expect(body_text.contains(expected_gdp) and body_text.contains("2.50") and body_text.contains(expected_quote), "[%s] Region 11 popup shows commodity GDP and public quote: %s" % [locale, body_text])

	# Sync map flow overlay to both embedded and fullscreen maps
	screen.call("_sync_standard_trade_map_surface", base_snap)
	var popup := (board.get_node("%GoodsFlowMenu") as MenuButton).get_popup()
	popup.index_pressed.emit(1)
	for view: Control in maps:
		var markers: Array = view.get("trade_route_markers")
		_expect(markers.size() == 1 and str(markers[0].from_region_id) == "region.007" and str(markers[0].to_region_id) == "region.010" and str(markers[0].product) == "梦境香氛", "[%s] map renders settled 08->11 Dream Fragrance flow" % locale)
	var catalog := preload("res://resources/presentation/alpha01_card_illustration_catalog.tres")
	var product_ids := {}
	var asset_paths := {}
	var other_popup := (board.get_node("%FullscreenGoodsFlowMenu") as MenuButton).get_popup()
	_expect(popup.item_count == 14 and other_popup.item_count == 14, "[%s] both filters offer twelve goods and two scopes" % locale)
	for menu: PopupMenu in [popup, other_popup]:
		_expect(menu.get_item_icon(0) == null and menu.get_item_icon(1) == null, "[%s] scope rows do not impersonate a commodity" % locale)
	var dedicated_fragrance := catalog.texture_for_key(&"icon.commodity.dream_fragrance")
	var fragrance_card_art := catalog.texture_for_key(catalog.presentation_key_for_card("commodity.dream_fragrance.rank_1"))
	_expect(dedicated_fragrance != null and dedicated_fragrance.resource_path == "res://assets/art/ui/goods/dream_fragrance.svg" and fragrance_card_art != null and fragrance_card_art != dedicated_fragrance,
		"[%s] Dream Fragrance uses its dedicated icon while preserving original card art" % locale)
	for item in range(2, mini(popup.item_count, other_popup.item_count)):
		var card_id := str(popup.get_item_metadata(item))
		var icon := popup.get_item_icon(item)
		var expected := catalog.commodity_icon_for_id(card_id)
		var card_art := catalog.texture_for_key(catalog.presentation_key_for_card(card_id))
		var family_id := card_id.trim_suffix(".rank_1")
		var dedicated := catalog.texture_for_key(StringName("icon." + family_id))
		_expect(dedicated != null and expected == dedicated and expected.resource_path.begins_with("res://assets/art/ui/goods/") and card_art != null and expected != card_art,
			"[%s] %s menu icon uses its dedicated 18px artwork distinct from card face" % [locale, card_id])
		_expect(icon != null and icon == expected and other_popup.get_item_icon(item) == expected,
			"[%s] both maps use canonical icon for %s" % [locale, card_id])
		_expect(card_id.begins_with("commodity.") and card_id.ends_with(".rank_1") and other_popup.get_item_metadata(item) == card_id,
			"[%s] maps share the stable commodity identity %s" % [locale, card_id])
		_expect(not popup.get_item_text(item).is_empty() and popup.get_item_text(item) == other_popup.get_item_text(item)
			and not popup.is_item_disabled(item) and not other_popup.is_item_disabled(item),
			"[%s] labelled, selectable commodity in both filters" % locale)
		product_ids[card_id] = true
		if icon != null:
			asset_paths[icon.resource_path] = true
	_expect(product_ids.size() == 12 and asset_paths.size() == 12, "[%s] twelve independent assets for twelve families" % locale)
	var df_idx := -1
	var other_idx := -1
	for i in range(2, popup.item_count):
		match str(popup.get_item_metadata(i)):
			"commodity.dream_fragrance.rank_1": df_idx = i
			"commodity.titanium_shell_clam.rank_1": other_idx = i
	_expect(df_idx >= 2 and other_idx >= 2, "[%s] goods flow menu lists Dream Fragrance and Titanium Shell Clam" % locale)
	popup.index_pressed.emit(other_idx)
	for view: Control in maps:
		_expect((view.get("trade_route_markers") as Array).is_empty(), "[%s] filtering to unrelated good hides 08->11 marker" % locale)
	popup.index_pressed.emit(df_idx)
	for view: Control in maps:
		_expect((view.get("trade_route_markers") as Array).size() == 1, "[%s] filtering to Dream Fragrance shows 08->11 marker on both maps" % locale)
	var expected_detail := "Region 08 → Region 11 · Low volume" if locale == "en" else "区域 08 → 区域 11 · 低货量"
	for menu: PopupMenu in [popup, other_popup]:
		menu.about_to_popup.emit()
		_expect(menu.item_count == 15 and menu.get_item_text(14) == expected_detail and menu.is_item_separator(14),
			"[%s] one public route, directed endpoints and disclosed volume band" % locale)
	var narrow_line := "08 → 11 · Low volume" if locale == "en" else "08 → 11 · 低货量"
	for button: MenuButton in [board.get_node("%GoodsFlowMenu"), board.get_node("%FullscreenGoodsFlowMenu")]:
		_expect(button.text.contains(narrow_line) and button.icon == dedicated_fragrance and button.get_theme_constant("icon_max_width") == 18,
			"[%s] directed volume and 18px dedicated icon are visible with the menu closed" % locale)
	(board.get_node("%GoodsFlowMenu") as MenuButton).show_popup()
	popup.set_focused_item(other_idx)
	_expect(popup.visible, "[%s] current route report remains open during the next public delivery" % locale)
	var updated := base_snap.duplicate(true)
	var report: Dictionary = updated.standard_trade_public.public_flow_snapshot
	report.public_revision = 2
	report.rows[0].public_revision = 2
	report.rows[0].flow_event_id = "commodity-flow-event-0000000002-0001"
	report.rows[0].delivered_units_band = "medium"
	screen.call("_sync_standard_trade_map_surface", updated)
	var revised_line := "08 → 11 · Medium volume" if locale == "en" else "08 → 11 · 中货量"
	for button: MenuButton in [board.get_node("%GoodsFlowMenu"), board.get_node("%FullscreenGoodsFlowMenu")]:
		_expect(button.text.contains(revised_line), "[%s] replacement public report updates despite unchanged count" % locale)
	var medium_detail := "Region 08 → Region 11 · Medium volume" if locale == "en" else "区域 08 → 区域 11 · 中货量"
	_expect(popup.visible and popup.get_item_text(14) == medium_detail and popup.get_focused_item() == other_idx,
		"[%s] open report updates without moving keyboard focus" % locale)
	popup.hide()
	var marker := (load("res://scenes/ui/map/PlanetRouteMarker.tscn") as PackedScene).instantiate() as SpaceSyndicatePlanetRouteMarker
	root.add_child(marker)
	marker.configure(maps[0].trade_route_markers[0])
	_expect(marker.product_icon.texture == popup.get_item_icon(df_idx) and marker.product_icon.texture == dedicated_fragrance and marker.product_icon.custom_minimum_size == Vector2.ONE * 18 and marker.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"[%s] public route and menu share the 18px Dream Fragrance icon without intercepting map input" % locale)
	marker.configure({"product": "钛壳贝", "compact": true})
	_expect(marker.product_icon.visible and marker.product_icon.texture == catalog.commodity_icon_for_id("钛壳贝") and marker.product_icon.texture == catalog.texture_for_key(&"icon.commodity.titanium_shell_clam") and marker.product_icon.texture == popup.get_item_icon(other_idx) and marker.product_icon.custom_minimum_size == Vector2.ONE * 18,
		"[%s] other commodities share their dedicated 18px icons across map markers and menus" % locale)
	for invalid_id in ["unreported", "supply_demand.near_land_supply.rank_1", "未知商品"]:
		marker.configure({"product": invalid_id, "compact": true})
		_expect(not marker.product_icon.visible and marker.product_label.visible and marker.product_label.text == marker.tr(invalid_id, "deck_zones"),
			"[%s] unknown or noncommodity retains text fallback without icon: %s" % [locale, invalid_id])
	marker.queue_free()
	var embedded := maps[0] as SpaceSyndicatePlanetMapView
	var expanded := maps[1] as SpaceSyndicatePlanetMapView
	var original_center := embedded._view_center_m
	expanded._view_zoom = 1.2
	expanded._target_view_zoom = 1.2
	embedded._pan_view(Vector2(57, 33))
	var dragged_center := embedded._view_center_m
	board.open_fullscreen_map()
	_expect(not is_equal_approx(original_center.x, dragged_center.x) and not is_equal_approx(original_center.y, dragged_center.y)
		and expanded._view_center_m.is_equal_approx(dragged_center) and expanded._target_view_zoom == 1.2,
		"[%s] opening retains both dragged coordinates and the large map's own zoom" % locale)
	var original_small_zoom := embedded._target_view_zoom
	expanded._pan_view(Vector2(-44, -25))
	var return_center := expanded._view_center_m
	board.close_fullscreen_map()
	_expect(embedded._view_center_m.is_equal_approx(return_center) and not return_center.is_equal_approx(dragged_center)
		and embedded._target_view_zoom == original_small_zoom,
		"[%s] returning retains the new direction and the small map's own zoom" % locale)
	popup.index_pressed.emit(0)
	for view: Control in maps:
		_expect((view.get("trade_route_markers") as Array).is_empty(), "[%s] hiding goods flow clears both maps" % locale)

	for menu: PopupMenu in [popup, other_popup]:
		menu.about_to_popup.emit()
		_expect(menu.item_count == 14, "[%s] hidden state clears public route details" % locale)
	maps.clear()
	screen.set("_v075_flow", null)
	flow_stub.free()
	screen.queue_free()
	for _i in range(4):
		await process_frame


func _new_cash_participant(actor_id: String) -> RefCounted:
	var script_res := load(V073_OWNER_PATH) as GDScript
	var participant := script_res.get_script_constant_map().get("CashParticipant") as GDScript
	return participant.new(actor_id) as RefCounted


func _reconstruct_settled_receipt(session_id: String, seller_id: String, sale: Dictionary) -> Dictionary:
	var wire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
	var r := {
		"schema_version": "v076.standard_sale_receipt.v1",
		"receipt_id": str(sale.get("receipt_id", "")),
		"session_id": session_id,
		"shipment_id": str(sale.get("shipment_id", "")),
		"dispatch_world_tick": int(sale.get("dispatch_world_tick", 0)),
		"settled_world_tick": int(sale.get("settled_world_tick", 0)),
		"price_revision": int(sale.get("price_revision", 1)),
		"seller_id": seller_id,
		"from_region_id": str(sale.get("from_region_id", "")),
		"to_region_id": str(sale.get("to_region_id", "")),
		"commodity_id": str(sale.get("commodity_id", "")),
		"product_id": str(sale.get("product_id", "")),
		"route_id": str(sale.get("route_id", "")),
		"transport_modes": ["direct"],
		"units": int(sale.get("units", 0)),
		"milliunits": int(sale.get("milliunits", 0)),
		"unit_price_cents": int(sale.get("unit_price_cents", 0)),
		"gross_cents": int(sale.get("gross_cents", 0)),
	}
	r["receipt_fingerprint"] = wire.fingerprint(r)
	return r


func _signed_receipt(receipt_id: String, seller_id: String, from_r: String, to_r: String, units: int, unit_price: int, tick: int) -> Dictionary:
	var wire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
	var r := {
		"schema_version": "v076.standard_sale_receipt.v1",
		"receipt_id": receipt_id,
		"session_id": "sess.test",
		"shipment_id": "ship." + receipt_id,
		"dispatch_world_tick": maxi(0, tick - 20),
		"settled_world_tick": tick,
		"price_revision": 1,
		"seller_id": seller_id,
		"from_region_id": from_r,
		"to_region_id": to_r,
		"commodity_id": "commodity.dream_fragrance.rank_1",
		"product_id": "梦境香氛",
		"route_id": "direct:%s>%s" % [from_r, to_r],
		"transport_modes": ["direct"],
		"units": units,
		"milliunits": units * 1000,
		"unit_price_cents": unit_price,
		"gross_cents": units * unit_price,
	}
	r["receipt_fingerprint"] = wire.fingerprint(r)
	return r
