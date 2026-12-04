extends RefCounted

## Option A2 standard-match commodity quote, direct cross-region transit,
## exact-once region commodity GDP ledger, and sanitized public flow projection.
## Pure integer authority; never touches kernel, deck, map, combat, or supply RNG.

const DOMAIN_RNG := preload("res://scripts/v076/simulation/v076_domain_rng.gd")
const STANDARD_CONTENT := preload("res://resources/content/alpha01/alpha01_content_manifest.tres")
const WIRE := preload("res://scripts/v076/economy/v076_commodity_wire.gd")

const QUOTE_RNG_DOMAIN_ID := "standard.commodity.market_quote.v1"
const MILLIUNITS_PER_UNIT := 1000
const CENTS_PER_CREDIT := 100
const DEFAULT_PRICE_MIN_CENTS := 100
const DEFAULT_PRICE_MAX_CENTS := 600
const QUOTE_REVISION_INTERVAL_TICKS := 600
const DIRECT_TRANSIT_TICKS := 20
const MAX_MARKET_BACKLOG_MILLIUNITS := 20000
const MAX_FLOW_HISTORY := 64
const MAX_OWNER_SALE_HISTORY := 64

const DEFAULT_PRICE_TIERS := [
	{"label": "基础消费", "weight": 36, "min_cents": 100, "max_cents": 200, "volatility_cents": 15},
	{"label": "成长商品", "weight": 32, "min_cents": 210, "max_cents": 340, "volatility_cents": 25},
	{"label": "奢侈品", "weight": 22, "min_cents": 350, "max_cents": 480, "volatility_cents": 35},
	{"label": "战略稀缺", "weight": 10, "min_cents": 490, "max_cents": 600, "volatility_cents": 45},
]

var _session_id: String = ""
var _session_tag: String = ""
var _match_seed: int = 0
var _map_revision: String = ""
var _quote_rng: RefCounted = null
var _price_min_cents: int = DEFAULT_PRICE_MIN_CENTS
var _price_max_cents: int = DEFAULT_PRICE_MAX_CENTS
var _price_tiers: Array = []
var _price_revision: int = 0
var _next_quote_revision_tick: int = QUOTE_REVISION_INTERVAL_TICKS
var _quotes_by_product: Dictionary = {}
var _product_order: Array = []
var _last_world_tick: int = 0

var _supply_pool_milliunits: Dictionary = {}
var _demand_pool_milliunits: Dictionary = {}
var _in_transit_shipments: Array = []
var _next_shipment_sequence: int = 0
var _next_sale_sequence: int = 0
var _expired_shipment_count: int = 0

var _applied_receipt_fingerprints: Dictionary = {}
var _region_commodity_gdp_cents: Dictionary = {}
var _public_flow_revision: int = 0
var _public_flow_rows: Array = []
var _owner_sales_by_actor: Dictionary = {}


func begin(session_id: String, match_seed: int, map_revision: String = "", price_policy: Dictionary = {}) -> Dictionary:
	if not _session_id.is_empty() or not WIRE.identifier(session_id):
		return WIRE.outcome(false, "standard_trade_authority_registration_invalid")
	var policy := _resolve_price_policy(price_policy)
	if not bool(policy.get("accepted", false)):
		return policy
	var catalog := _standard_catalog_entries()
	if catalog.is_empty():
		return WIRE.outcome(false, "standard_trade_catalog_missing")
	var rng := DOMAIN_RNG.new()
	var configured: Dictionary = rng.configure(match_seed, QUOTE_RNG_DOMAIN_ID)
	if not bool(configured.get("accepted", false)):
		return WIRE.outcome(false, "standard_trade_quote_rng_invalid")
	_session_id = session_id
	_session_tag = WIRE.fingerprint([session_id]).left(12)
	_match_seed = match_seed
	_map_revision = map_revision
	_quote_rng = rng
	_price_min_cents = int(policy.min_cents)
	_price_max_cents = int(policy.max_cents)
	_price_tiers = (policy.tiers as Array).duplicate(true)
	_price_revision = 1
	_next_quote_revision_tick = QUOTE_REVISION_INTERVAL_TICKS
	_last_world_tick = 0
	_quotes_by_product.clear()
	_product_order.clear()
	_supply_pool_milliunits.clear()
	_demand_pool_milliunits.clear()
	_in_transit_shipments.clear()
	_next_shipment_sequence = 0
	_next_sale_sequence = 0
	_expired_shipment_count = 0
	_applied_receipt_fingerprints.clear()
	_region_commodity_gdp_cents.clear()
	_public_flow_revision = 0
	_public_flow_rows.clear()
	_owner_sales_by_actor.clear()
	for entry: Dictionary in catalog:
		var product_id := str(entry.product_id)
		var tier := _pick_tier_from_rng()
		var min_c := clampi(int(tier.min_cents), _price_min_cents, _price_max_cents)
		var max_c := clampi(int(tier.max_cents), min_c, _price_max_cents)
		var price_cents := int(_quote_rng.randi_range(min_c, max_c))
		_product_order.append(product_id)
		_quotes_by_product[product_id] = {
			"product_id": product_id,
			"commodity_id": str(entry.commodity_id),
			"industry_id": str(entry.industry_id),
			"tier_label": str(tier.label),
			"volatility_cents": int(tier.volatility_cents),
			"price_cents": price_cents,
			"price_revision": _price_revision,
		}
	return WIRE.outcome(true, "standard_trade_authority_ready", {
		"price_revision": _price_revision,
		"product_count": _product_order.size(),
	})


func _resolve_price_policy(price_policy: Dictionary) -> Dictionary:
	if price_policy.is_empty():
		return {
			"accepted": true,
			"min_cents": DEFAULT_PRICE_MIN_CENTS,
			"max_cents": DEFAULT_PRICE_MAX_CENTS,
			"tiers": DEFAULT_PRICE_TIERS.duplicate(true),
		}
	var min_c: Variant = price_policy.get("min_cents", DEFAULT_PRICE_MIN_CENTS)
	var max_c: Variant = price_policy.get("max_cents", DEFAULT_PRICE_MAX_CENTS)
	if typeof(min_c) != TYPE_INT or typeof(max_c) != TYPE_INT or int(min_c) < 1 or int(max_c) < int(min_c) or int(max_c) > 100000:
		return WIRE.outcome(false, "standard_trade_price_bounds_invalid")
	var tiers_raw: Variant = price_policy.get("tiers", DEFAULT_PRICE_TIERS)
	if typeof(tiers_raw) != TYPE_ARRAY or (tiers_raw as Array).is_empty():
		return WIRE.outcome(false, "standard_trade_price_tiers_invalid")
	var normalized_tiers: Array = []
	var total_weight := 0
	for item in tiers_raw as Array:
		if typeof(item) != TYPE_DICTIONARY:
			return WIRE.outcome(false, "standard_trade_price_tier_entry_invalid")
		var row: Dictionary = item
		var weight: Variant = row.get("weight")
		var tmin: Variant = row.get("min_cents")
		var tmax: Variant = row.get("max_cents")
		var vol: Variant = row.get("volatility_cents", 0)
		var label: Variant = row.get("label", "tier")
		if typeof(weight) != TYPE_INT or int(weight) <= 0 or typeof(tmin) != TYPE_INT or typeof(tmax) != TYPE_INT \
				or typeof(vol) != TYPE_INT or int(vol) < 0 or typeof(label) != TYPE_STRING or str(label).is_empty() \
				or int(tmin) < int(min_c) or int(tmax) > int(max_c) or int(tmax) < int(tmin):
			return WIRE.outcome(false, "standard_trade_price_tier_values_invalid")
		total_weight += int(weight)
		normalized_tiers.append({
			"label": str(label),
			"weight": int(weight),
			"min_cents": int(tmin),
			"max_cents": int(tmax),
			"volatility_cents": int(vol),
		})
	if total_weight <= 0:
		return WIRE.outcome(false, "standard_trade_price_tier_weights_invalid")
	return {"accepted": true, "min_cents": int(min_c), "max_cents": int(max_c), "tiers": normalized_tiers}


func _standard_catalog_entries() -> Array:
	var entries: Array = []
	if STANDARD_CONTENT == null or STANDARD_CONTENT.card_catalog == null:
		return entries
	var families: Array = []
	for family_variant in STANDARD_CONTENT.card_family_ids:
		var family := str(family_variant)
		if family.begins_with("commodity."):
			families.append(family)
	families.sort()
	for family: String in families:
		var commodity_id := family + ".rank_1"
		var card: Dictionary = STANDARD_CONTENT.card_catalog.call("card_snapshot", commodity_id)
		var machine: Dictionary = card.get("machine", {})
		var effect: Dictionary = machine.get("effect_payload", {})
		var product_id := str(effect.get("product_id", ""))
		var industry_id := str(machine.get("industry_id", ""))
		if product_id.is_empty() or industry_id.is_empty():
			continue
		entries.append({"commodity_id": commodity_id, "product_id": product_id, "industry_id": industry_id})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.product_id) < str(b.product_id)
	)
	return entries


func _pick_tier_from_rng() -> Dictionary:
	var total_weight := 0
	for tier: Dictionary in _price_tiers:
		total_weight += int(tier.weight)
	var roll := int(_quote_rng.randi_range(1, maxi(1, total_weight)))
	var cumulative := 0
	for tier: Dictionary in _price_tiers:
		cumulative += int(tier.weight)
		if roll <= cumulative:
			return tier
	return _price_tiers[0]


func _advance_market_quotes() -> void:
	if _quote_rng == null or _product_order.is_empty():
		return
	_price_revision += 1
	for product_id: String in _product_order:
		var quote: Dictionary = _quotes_by_product[product_id]
		var vol := int(quote.get("volatility_cents", 0))
		var current := int(quote.get("price_cents", _price_min_cents))
		var delta := int(_quote_rng.randi_range(-vol, vol)) if vol > 0 else 0
		quote["price_cents"] = clampi(current + delta, _price_min_cents, _price_max_cents)
		quote["price_revision"] = _price_revision


func product_price_cents(product_id: String) -> int:
	if not _quotes_by_product.has(product_id):
		return 0
	return int((_quotes_by_product[product_id] as Dictionary).get("price_cents", 0))


func public_market_snapshot() -> Dictionary:
	var quotes := {}
	for product_id: String in _product_order:
		var row: Dictionary = _quotes_by_product[product_id]
		quotes[product_id] = {
			"product_id": str(row.product_id),
			"commodity_id": str(row.commodity_id),
			"industry_id": str(row.industry_id),
			"tier_label": str(row.tier_label),
			"price_cents": int(row.price_cents),
			"price_revision": int(row.price_revision),
		}
	return {
		"visibility_scope": "public",
		"available": not _session_id.is_empty(),
		"price_revision": _price_revision,
		"currency_scale": CENTS_PER_CREDIT,
		"price_min_cents": _price_min_cents,
		"price_max_cents": _price_max_cents,
		"quote_rng_domain_id": QUOTE_RNG_DOMAIN_ID,
		"quotes_by_product": quotes,
	}


func advance_world_tick(
	work_tick: int,
	work_by_installation: Dictionary,
	fresh_claims: Dictionary,
	direct_pairs: Array,
	lookup_site: Callable
) -> Array:
	if _session_id.is_empty() or not lookup_site.is_valid():
		return []
	_last_world_tick = work_tick
	while work_tick >= _next_quote_revision_tick:
		_advance_market_quotes()
		_next_quote_revision_tick += QUOTE_REVISION_INTERVAL_TICKS

	# Identify live direct pairs whose facilities are intact and priced > 0.
	var live_pairs: Array = []
	var routed_factories: Dictionary = {}
	for pair_variant in direct_pairs:
		if typeof(pair_variant) != TYPE_DICTIONARY:
			continue
		var pair: Dictionary = pair_variant
		var sup_id := str(pair.get("supply_installation_id", ""))
		var dem_id := str(pair.get("demand_installation_id", ""))
		var product_id := str(pair.get("product_id", ""))
		if not work_by_installation.has(sup_id) or not work_by_installation.has(dem_id):
			continue
		var price_cents := product_price_cents(product_id)
		if price_cents <= 0:
			continue
		var sup: Dictionary = work_by_installation[sup_id]
		var dem: Dictionary = work_by_installation[dem_id]
		if not _installation_site_intact(sup, "factory", lookup_site) \
				or not _installation_site_intact(dem, "market", lookup_site):
			continue
		routed_factories[sup_id] = true
		var enriched := pair.duplicate(true)
		enriched["price_cents"] = price_cents
		live_pairs.append(enriched)

	# Ingest real work claims. Markets accrue bounded unmet demand backlog even
	# before a factory exists; factories only stage supply when a live direct route exists.
	for installation_id: String in fresh_claims:
		if not work_by_installation.has(installation_id):
			continue
		var work: Dictionary = work_by_installation[installation_id]
		var due := int(fresh_claims[installation_id])
		if due <= 0:
			continue
		if work.mode == "demand":
			if _installation_site_intact(work, "market", lookup_site):
				var cur_dem := int(_demand_pool_milliunits.get(installation_id, 0))
				_demand_pool_milliunits[installation_id] = mini(MAX_MARKET_BACKLOG_MILLIUNITS, cur_dem + due)
		elif work.mode == "production":
			if routed_factories.has(installation_id) and _installation_site_intact(work, "factory", lookup_site):
				var cur_sup := int(_supply_pool_milliunits.get(installation_id, 0))
				_supply_pool_milliunits[installation_id] = mini(MAX_MARKET_BACKLOG_MILLIUNITS, cur_sup + due)
			else:
				_supply_pool_milliunits.erase(installation_id)

	# Prune supply/demand pools for destroyed or unrouted factories.
	for sup_key: String in _supply_pool_milliunits.keys():
		if not routed_factories.has(sup_key):
			_supply_pool_milliunits.erase(sup_key)
	for dem_key: String in _demand_pool_milliunits.keys():
		if not work_by_installation.has(dem_key) \
				or not _installation_site_intact(work_by_installation[dem_key], "market", lookup_site):
			_demand_pool_milliunits.erase(dem_key)

	# Deterministically allocate whole units (1,000 milliunits = 1 unit) and dispatch.
	live_pairs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := int(a.get("price_cents", 0))
		var pb := int(b.get("price_cents", 0))
		if pa != pb:
			return pa > pb
		var da := int((a.get("route", {}) as Dictionary).get("actual_distance", 1))
		var db := int((b.get("route", {}) as Dictionary).get("actual_distance", 1))
		if da != db:
			return da < db
		var ra := str((a.get("route", {}) as Dictionary).get("route_id", ""))
		var rb := str((b.get("route", {}) as Dictionary).get("route_id", ""))
		if ra != rb:
			return ra < rb
		if str(a.supply_installation_id) != str(b.supply_installation_id):
			return str(a.supply_installation_id) < str(b.supply_installation_id)
		return str(a.demand_installation_id) < str(b.demand_installation_id)
	)
	for pair: Dictionary in live_pairs:
		var sup_id := str(pair.supply_installation_id)
		var dem_id := str(pair.demand_installation_id)
		var sup_units := int(_supply_pool_milliunits.get(sup_id, 0)) / MILLIUNITS_PER_UNIT
		var dem_units := int(_demand_pool_milliunits.get(dem_id, 0)) / MILLIUNITS_PER_UNIT
		var units := mini(sup_units, dem_units)
		if units <= 0:
			continue
		var milli := units * MILLIUNITS_PER_UNIT
		_supply_pool_milliunits[sup_id] = int(_supply_pool_milliunits[sup_id]) - milli
		_demand_pool_milliunits[dem_id] = int(_demand_pool_milliunits[dem_id]) - milli
		var sup: Dictionary = work_by_installation[sup_id]
		var dem: Dictionary = work_by_installation[dem_id]
		var route: Dictionary = pair.route
		var distance := maxi(0, int(route.get("actual_distance", 1)))
		var transit_ticks := 0 if distance == 0 else DIRECT_TRANSIT_TICKS * distance
		var modes: Array = []
		for mode_v in route.get("mode_tags", []):
			modes.append(str(mode_v))
		_next_shipment_sequence += 1
		_in_transit_shipments.append({
			"shipment_id": "std.ship.%s.%08d" % [_session_tag, _next_shipment_sequence],
			"dispatch_world_tick": work_tick,
			"arrival_world_tick": work_tick + transit_ticks,
			"seller_id": str(sup.owner_id),
			"demand_owner_id": str(dem.owner_id),
			"source_installation_id": sup_id,
			"demand_installation_id": dem_id,
			"source_facility_id": str(sup.facility_id),
			"demand_facility_id": str(dem.facility_id),
			"from_region_id": str(sup.region_id),
			"to_region_id": str(dem.region_id),
			"commodity_id": str(pair.commodity_id),
			"product_id": str(pair.product_id),
			"route_id": str(route.get("route_id", "")),
			"transport_modes": modes,
			"units": units,
			"milliunits": milli,
		})

	# Check arrived shipments and emit due sale receipts (not yet credited until atomic owner apply).
	var still_in_transit: Array = []
	var due_receipts: Array = []
	for shipment_variant in _in_transit_shipments:
		var shipment: Dictionary = shipment_variant
		if int(shipment.arrival_world_tick) > work_tick:
			still_in_transit.append(shipment)
			continue
		var dest_site: Dictionary = lookup_site.call(str(shipment.demand_facility_id))
		if dest_site.is_empty() or dest_site.get("facility_type") != "market" \
				or dest_site.get("region_id") != shipment.to_region_id:
			_expired_shipment_count += 1
			continue
		var unit_price_cents := product_price_cents(str(shipment.product_id))
		if unit_price_cents <= 0:
			_expired_shipment_count += 1
			continue
		var units := int(shipment.units)
		var gross_cents := units * unit_price_cents
		_next_sale_sequence += 1
		var receipt := {
			"schema_version": "v076.standard_sale_receipt.v1",
			"receipt_id": "std.sale.%s.%08d" % [_session_tag, _next_sale_sequence],
			"session_id": _session_id,
			"shipment_id": str(shipment.shipment_id),
			"dispatch_world_tick": int(shipment.dispatch_world_tick),
			"settled_world_tick": work_tick,
			"price_revision": _price_revision,
			"seller_id": str(shipment.seller_id),
			"from_region_id": str(shipment.from_region_id),
			"to_region_id": str(shipment.to_region_id),
			"commodity_id": str(shipment.commodity_id),
			"product_id": str(shipment.product_id),
			"route_id": str(shipment.route_id),
			"transport_modes": (shipment.transport_modes as Array).duplicate(),
			"units": units,
			"milliunits": int(shipment.milliunits),
			"unit_price_cents": unit_price_cents,
			"gross_cents": gross_cents,
		}
		receipt["receipt_fingerprint"] = WIRE.fingerprint(receipt)
		due_receipts.append(receipt)
	_in_transit_shipments = still_in_transit
	return due_receipts


func record_settled_sale_receipt(
	receipt: Dictionary,
	credits_before: int = -1,
	remainder_before: int = -1,
	credits_after: int = -1,
	remainder_after: int = -1
) -> Dictionary:
	var valid := validate_sale_receipt(receipt)
	if not bool(valid.get("accepted", false)):
		return valid
	var receipt_id := str(receipt.receipt_id)
	var fp := str(receipt.receipt_fingerprint)
	if _applied_receipt_fingerprints.has(receipt_id):
		if str(_applied_receipt_fingerprints[receipt_id]) == fp:
			return WIRE.replay(WIRE.outcome(true, "standard_sale_receipt_already_recorded", {
				"receipt_id": receipt_id,
				"region_gdp_cents": int(_region_commodity_gdp_cents.get(str(receipt.to_region_id), 0)),
			}))
		return WIRE.outcome(false, "standard_sale_receipt_collision", {"receipt_id": receipt_id})
	_applied_receipt_fingerprints[receipt_id] = fp
	var dest_region := str(receipt.to_region_id)
	var gross_cents := int(receipt.gross_cents)
	var prev_gdp := int(_region_commodity_gdp_cents.get(dest_region, 0))
	var next_gdp := prev_gdp + gross_cents
	_region_commodity_gdp_cents[dest_region] = next_gdp

	_public_flow_revision += 1
	for row_variant in _public_flow_rows:
		(row_variant as Dictionary)["activity_state"] = "recent"
	var flow_event_id := "commodity-flow-event-%010d-0001" % _public_flow_revision
	var settled_seconds := float(int(receipt.settled_world_tick)) * 0.05
	var modes: Array = []
	for mode_v in receipt.transport_modes:
		modes.append(str(mode_v))
	_public_flow_rows.append({
		"flow_event_id": flow_event_id,
		"public_revision": _public_flow_revision,
		"commodity_id": str(receipt.product_id),
		"from_region_id": str(receipt.from_region_id),
		"to_region_id": dest_region,
		"flow_kind": "market_sale",
		"display_label": "已售出",
		"route_id": str(receipt.route_id),
		"transport_modes": modes,
		"delivered_units_band": _delivered_units_band(float(int(receipt.units))),
		"capacity_limited": false,
		"congested": false,
		"last_active_world_effective": settled_seconds,
		"activity_state": "current_tick",
		"ambient_one_hop": false,
		"low_emphasis": false,
	})
	while _public_flow_rows.size() > MAX_FLOW_HISTORY:
		_public_flow_rows.pop_front()

	var seller_id := str(receipt.seller_id)
	if not _owner_sales_by_actor.has(seller_id):
		_owner_sales_by_actor[seller_id] = []
	var own_list: Array = _owner_sales_by_actor[seller_id]
	own_list.append({
		"receipt_id": receipt_id,
		"shipment_id": str(receipt.shipment_id),
		"dispatch_world_tick": int(receipt.dispatch_world_tick),
		"settled_world_tick": int(receipt.settled_world_tick),
		"price_revision": int(receipt.price_revision),
		"from_region_id": str(receipt.from_region_id),
		"to_region_id": dest_region,
		"commodity_id": str(receipt.commodity_id),
		"product_id": str(receipt.product_id),
		"route_id": str(receipt.route_id),
		"units": int(receipt.units),
		"milliunits": int(receipt.milliunits),
		"unit_price_cents": int(receipt.unit_price_cents),
		"gross_cents": gross_cents,
		"credits_before": credits_before,
		"remainder_cents_before": remainder_before,
		"credits_after": credits_after,
		"remainder_cents_after": remainder_after,
		"region_gdp_cents_before": prev_gdp,
		"region_gdp_cents_after": next_gdp,
	})
	while own_list.size() > MAX_OWNER_SALE_HISTORY:
		own_list.pop_front()
	return WIRE.outcome(true, "standard_sale_receipt_recorded", {
		"receipt_id": receipt_id,
		"region_gdp_cents": next_gdp,
		"public_flow_revision": _public_flow_revision,
	})


static func validate_sale_receipt(receipt: Variant) -> Dictionary:
	if typeof(receipt) != TYPE_DICTIONARY:
		return WIRE.outcome(false, "standard_sale_receipt_not_dictionary")
	var row: Dictionary = receipt
	if str(row.get("schema_version", "")) != "v076.standard_sale_receipt.v1":
		return WIRE.outcome(false, "standard_sale_receipt_schema_invalid")
	for key in ["receipt_id", "session_id", "shipment_id", "seller_id", "from_region_id", "to_region_id", "commodity_id", "product_id", "route_id", "receipt_fingerprint"]:
		if not WIRE.identifier(row.get(key)):
			return WIRE.outcome(false, "standard_sale_receipt_field_invalid")
	for key in ["dispatch_world_tick", "settled_world_tick", "price_revision"]:
		if not WIRE.integer(row.get(key), 0):
			return WIRE.outcome(false, "standard_sale_receipt_tick_invalid")
	var units: Variant = row.get("units")
	var milli: Variant = row.get("milliunits")
	var price_c: Variant = row.get("unit_price_cents")
	var gross_c: Variant = row.get("gross_cents")
	if not WIRE.integer(units, 1) or not WIRE.integer(milli, MILLIUNITS_PER_UNIT) \
			or not WIRE.integer(price_c, 1) or not WIRE.integer(gross_c, 1) \
			or int(milli) != int(units) * MILLIUNITS_PER_UNIT \
			or int(gross_c) != int(units) * int(price_c):
		return WIRE.outcome(false, "standard_sale_receipt_amounts_invalid")
	if not WIRE.string_list(row.get("transport_modes", [])):
		return WIRE.outcome(false, "standard_sale_receipt_modes_invalid")
	var unsigned := row.duplicate(true)
	unsigned.erase("receipt_fingerprint")
	if WIRE.fingerprint(unsigned) != str(row.receipt_fingerprint):
		return WIRE.outcome(false, "standard_sale_receipt_fingerprint_mismatch")
	return WIRE.outcome(true, "standard_sale_receipt_valid")


func public_actual_flow_snapshot(commodity_id: String = "") -> Dictionary:
	var filter := commodity_id.strip_edges()
	var rows: Array = []
	for row_variant in _public_flow_rows:
		var row: Dictionary = row_variant
		if not filter.is_empty() and str(row.get("commodity_id", "")) != filter:
			continue
		var copy := row.duplicate(true)
		copy["activity_state"] = "current_tick" if int(round(float(copy.last_active_world_effective) * 20.0)) == _last_world_tick else "recent"
		rows.append(copy)
	return {
		"available": not _session_id.is_empty(),
		"public_revision": _public_flow_revision,
		"selected_commodity_id": filter,
		"rows": rows,
	}


func route_geometry_by_route_id() -> Dictionary:
	var geometry := {}
	for row_variant in _public_flow_rows:
		var row: Dictionary = row_variant
		var route_id := str(row.get("route_id", ""))
		var from_id := str(row.get("from_region_id", ""))
		var to_id := str(row.get("to_region_id", ""))
		if route_id.is_empty() or from_id == to_id or geometry.has(route_id):
			continue
		var modes: Array = (row.get("transport_modes", []) as Array).duplicate()
		if modes == ["direct"] and route_id == "direct:%s>%s" % [from_id, to_id]:
			geometry[route_id] = {
				"ordered_region_ids": [from_id, to_id],
				"transport_modes": ["direct"],
			}
	return geometry


func region_commodity_gdp_cents() -> Dictionary:
	return _region_commodity_gdp_cents.duplicate(true)


func owner_sales_snapshot(actor_id: String) -> Array:
	if not _owner_sales_by_actor.has(actor_id):
		return []
	return (_owner_sales_by_actor[actor_id] as Array).duplicate(true)


func debug_snapshot() -> Dictionary:
	return {
		"session_id": _session_id,
		"match_seed": _match_seed,
		"price_revision": _price_revision,
		"quote_rng": _quote_rng.snapshot() if _quote_rng != null else {},
		"supply_pool_milliunits": _supply_pool_milliunits.duplicate(true),
		"demand_pool_milliunits": _demand_pool_milliunits.duplicate(true),
		"in_transit_count": _in_transit_shipments.size(),
		"in_transit_shipments": _in_transit_shipments.duplicate(true),
		"settled_receipt_count": _applied_receipt_fingerprints.size(),
		"expired_shipment_count": _expired_shipment_count,
		"public_flow_revision": _public_flow_revision,
		"public_flow_row_count": _public_flow_rows.size(),
		"region_commodity_gdp_cents": _region_commodity_gdp_cents.duplicate(true),
		"world_effective_seconds": float(_last_world_tick) * 0.05,
	}


func capture_checkpoint() -> Dictionary:
	var flow_copy: Array = []
	for row_v in _public_flow_rows:
		var row: Dictionary = (row_v as Dictionary).duplicate(true)
		row["last_active_world_tick"] = int(round(float(row.get("last_active_world_effective", 0.0)) * 20.0))
		row.erase("last_active_world_effective")
		flow_copy.append(row)
	return {
		"session_id": _session_id,
		"session_tag": _session_tag,
		"match_seed": _match_seed,
		"map_revision": _map_revision,
		"quote_rng": _quote_rng.snapshot() if _quote_rng != null else {},
		"price_min_cents": _price_min_cents,
		"price_max_cents": _price_max_cents,
		"price_tiers": _price_tiers.duplicate(true),
		"price_revision": _price_revision,
		"next_quote_revision_tick": _next_quote_revision_tick,
		"quotes_by_product": _quotes_by_product.duplicate(true),
		"product_order": _product_order.duplicate(),
		"last_world_tick": _last_world_tick,
		"supply_pool_milliunits": _supply_pool_milliunits.duplicate(true),
		"demand_pool_milliunits": _demand_pool_milliunits.duplicate(true),
		"in_transit_shipments": _in_transit_shipments.duplicate(true),
		"next_shipment_sequence": _next_shipment_sequence,
		"next_sale_sequence": _next_sale_sequence,
		"expired_shipment_count": _expired_shipment_count,
		"applied_receipt_fingerprints": _applied_receipt_fingerprints.duplicate(true),
		"region_commodity_gdp_cents": _region_commodity_gdp_cents.duplicate(true),
		"public_flow_revision": _public_flow_revision,
		"public_flow_rows": flow_copy,
		"owner_sales_by_actor": _owner_sales_by_actor.duplicate(true),
	}


func restore_checkpoint(packet: Dictionary) -> Dictionary:
	if packet.is_empty():
		return WIRE.outcome(true, "standard_trade_checkpoint_empty")
	if str(packet.get("session_id", "")) != _session_id:
		return WIRE.outcome(false, "standard_trade_checkpoint_session_mismatch")
	var rng := DOMAIN_RNG.new()
	var rng_snap: Dictionary = packet.get("quote_rng", {})
	if not rng_snap.is_empty():
		var cfg: Dictionary = rng.configure(int(packet.get("match_seed", 0)), QUOTE_RNG_DOMAIN_ID)
		if not bool(cfg.get("accepted", false)):
			return WIRE.outcome(false, "standard_trade_checkpoint_rng_config_failed")
		var res: Dictionary = rng.restore(rng_snap)
		if not bool(res.get("accepted", false)):
			return WIRE.outcome(false, "standard_trade_checkpoint_rng_restore_failed")
		_quote_rng = rng
	_session_tag = str(packet.get("session_tag", _session_tag))
	_match_seed = int(packet.get("match_seed", _match_seed))
	_map_revision = str(packet.get("map_revision", _map_revision))
	_price_min_cents = int(packet.get("price_min_cents", DEFAULT_PRICE_MIN_CENTS))
	_price_max_cents = int(packet.get("price_max_cents", DEFAULT_PRICE_MAX_CENTS))
	_price_tiers = (packet.get("price_tiers", DEFAULT_PRICE_TIERS) as Array).duplicate(true)
	_price_revision = int(packet.get("price_revision", 0))
	_next_quote_revision_tick = int(packet.get("next_quote_revision_tick", QUOTE_REVISION_INTERVAL_TICKS))
	_quotes_by_product = (packet.get("quotes_by_product", {}) as Dictionary).duplicate(true)
	_product_order = (packet.get("product_order", []) as Array).duplicate()
	_last_world_tick = int(packet.get("last_world_tick", 0))
	_supply_pool_milliunits = (packet.get("supply_pool_milliunits", {}) as Dictionary).duplicate(true)
	_demand_pool_milliunits = (packet.get("demand_pool_milliunits", {}) as Dictionary).duplicate(true)
	_in_transit_shipments = (packet.get("in_transit_shipments", []) as Array).duplicate(true)
	_next_shipment_sequence = int(packet.get("next_shipment_sequence", 0))
	_next_sale_sequence = int(packet.get("next_sale_sequence", 0))
	_expired_shipment_count = int(packet.get("expired_shipment_count", 0))
	_applied_receipt_fingerprints = (packet.get("applied_receipt_fingerprints", {}) as Dictionary).duplicate(true)
	_region_commodity_gdp_cents = (packet.get("region_commodity_gdp_cents", {}) as Dictionary).duplicate(true)
	_public_flow_revision = int(packet.get("public_flow_revision", 0))
	_public_flow_rows.clear()
	for row_v in packet.get("public_flow_rows", []) as Array:
		var row: Dictionary = (row_v as Dictionary).duplicate(true)
		var tick_v := int(row.get("last_active_world_tick", 0))
		row.erase("last_active_world_tick")
		row["last_active_world_effective"] = float(tick_v) * 0.05
		_public_flow_rows.append(row)
	_owner_sales_by_actor = (packet.get("owner_sales_by_actor", {}) as Dictionary).duplicate(true)
	return WIRE.outcome(true, "standard_trade_checkpoint_restored")


func _installation_site_intact(work: Dictionary, expected_type: String, lookup_site: Callable) -> bool:
	var site: Dictionary = lookup_site.call(str(work.get("facility_id", "")))
	return not site.is_empty() \
		and site.get("facility_id") == work.get("facility_id") \
		and site.get("owner_id") == work.get("owner_id") \
		and site.get("region_id") == work.get("region_id") \
		and site.get("facility_type") == expected_type


static func _delivered_units_band(units: float) -> String:
	if units < 1.0:
		return "trace"
	if units <= 5.0:
		return "low"
	if units <= 20.0:
		return "medium"
	if units <= 50.0:
		return "high"
	return "bulk"
