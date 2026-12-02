extends RefCounted

## Pure adaptation of already-authorized native data. This module does not fetch
## arbitrary viewers, call DBG debug_snapshot, or derive economics from v06 fees.
const STANDARD_CONTENT := preload("res://resources/content/alpha01/alpha01_content_manifest.tres")
const WIRE = preload("v076_commodity_wire.gd")
const INVENTORY = preload("v076_commodity_inventory_transaction.gd")
const FACILITY_NATIVE_FIELDS := [
	"slot_id", "facility_id", "facility_generation", "slot_generation", "owner_id", "facility_type",
	"industry_id", "region_id", "region_revision", "rank", "damage_revision",
]
const PROFILE_FIELDS := ["storage_capacity_quanta", "throughput_numerator", "throughput_denominator", "source_ref"]
const FACILITY_FIELDS := [
	"slot_id", "facility_id", "facility_generation", "slot_generation", "owner_id", "facility_type",
	"industry_id", "region_id", "region_revision", "rank", "damage_revision",
	"storage_capacity_quanta", "throughput_numerator", "throughput_denominator", "profile_source_ref",
]
const WAREHOUSE_PROFILE_FIELDS := ["capacity_quanta", "ingress_rate_numerator", "egress_rate_numerator", "rate_denominator", "source_ref"]
const WAREHOUSE_FIELDS := [
	"slot_id", "facility_id", "facility_generation", "slot_generation", "owner_id", "facility_type",
	"industry_id", "region_id", "region_revision", "rank", "damage_revision",
	"capacity_quanta", "ingress_rate_numerator", "egress_rate_numerator", "rate_denominator", "profile_source_ref",
]
# Explicit candidate unit conversion only: units/minute at 20 world ticks/sec.
const WAREHOUSE_RATE_DENOMINATOR := 1200
const ROUTE_FIELDS := ["route_id", "source_facility_id", "demand_facility_id", "product_id", "capacity_quanta_per_tick", "source_ref"]


# Resolve the standard card's unit rate from the same published selection that
# supplies the track. A native SKU identifies a family across its three levels.
static func standard_installation_terms(commodity_id: String, level: int, industry_id: String) -> Dictionary:
	if not commodity_id.begins_with("commodity.") or not commodity_id.ends_with(".rank_1") or level < 1 or level > 3:
		return {}
	var family := commodity_id.trim_suffix(".rank_1")
	if not STANDARD_CONTENT.card_family_ids.has(family):
		return {}
	var ranked_id := "%s.rank_%d" % [family, level]
	var card: Dictionary = STANDARD_CONTENT.card_catalog.call("card_snapshot", ranked_id)
	var machine: Dictionary = card.get("machine", {})
	var effect: Dictionary = machine.get("effect_payload", {})
	if machine.get("card_id") != ranked_id or machine.get("family_id") != family or machine.get("rank") != level \
			or machine.get("category_id") != "commodity" or machine.get("effect_kind") != "install_commodity_rate" \
			or machine.get("target_kind") != "same_industry_factory_or_market" or machine.get("industry_id") != industry_id:
		return {}
	var product := str(effect.get("product_id", ""))
	var rate: Variant = effect.get("rate_per_minute")
	if product.is_empty() or effect.get("industry_id") != industry_id or STANDARD_CONTENT.product_catalog.call("industry_for_product", product) != industry_id \
			or effect.get("valid_facility_kinds") != ["factory", "market"] or effect.get("persistence") != "until_facility_destroyed" \
			or typeof(rate) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(rate)) or float(rate) <= 0 or float(rate) != floorf(float(rate)):
		return {}
	return {"commodity_id": commodity_id, "product_id": product, "primary_color": industry_id, "level": level,
		"units_per_minute": int(rate), "ranked_card_id": ranked_id}


# A facility's work limit is a rate. Storage, installed quantity and completed
# deliveries are separate facts and do not enter this read.
static func standard_work_multiplier_bps(region: Dictionary) -> int:
	if region.get("region_integrity_status") != "known":
		return -1
	var solar: Variant = region.get("solar_efficiency_multiplier_bps")
	var integrity: Variant = region.get("region_integrity_basis_points")
	var effective: Variant = region.get("facility_efficiency_multiplier_bps")
	if typeof(solar) != TYPE_INT or solar not in [10000, 20000] or not WIRE.integer(integrity, 0, 10000):
		return -1
	if not WIRE.integer(effective, 0, 20000) or effective != int(solar) * int(integrity) / 10000:
		return -1
	return int(effective)


static func standard_facility_work_terms(slot: Dictionary, region: Dictionary) -> Dictionary:
	var kind: Variant = slot.get("facility_type")
	var rank: Variant = slot.get("rank")
	if slot.get("occupancy") != "occupied" or kind not in ["factory", "market"] or not WIRE.integer(rank, 1, 4):
		return {}
	if not WIRE.identifier(slot.get("facility_id")) or slot.facility_id in ["facility.public", "facility.unoccupied"] \
			or not WIRE.identifier(slot.get("region_id")) or slot.region_id != region.get("region_id"):
		return {}
	var multiplier := standard_work_multiplier_bps(region)
	var family := "facility.%s.%s" % [kind, slot.get("industry_id", "")]
	if multiplier < 0 or not STANDARD_CONTENT.card_family_ids.has(family):
		return {}
	var definition_id := "%s.rank_%d" % [family, rank]
	var card: Dictionary = STANDARD_CONTENT.card_catalog.call("card_snapshot", definition_id)
	var machine: Dictionary = card.get("machine", {})
	var effect: Dictionary = machine.get("effect_payload", {})
	if machine.get("card_id") != definition_id or machine.get("family_id") != family or machine.get("rank") != rank \
			or machine.get("effect_kind") != "build_upgrade_or_repair_facility" or effect.get("facility_kind") != kind \
			or effect.get("card_rank") != rank or effect.get("industry_id") != slot.get("industry_id"):
		return {}
	var field := "production_capacity_units_per_minute" if kind == "factory" else "demand_capacity_units_per_minute"
	var base: Variant = effect.get(field)
	if typeof(base) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(base)) or float(base) <= 0 or float(base) != floorf(float(base)):
		return {}
	return {"ranked_card_id": definition_id, "base_units_per_minute": int(base),
		"effective_milliunits_per_minute": int(base) * multiplier / 10}


# Rates here describe installed work on the live site. A delivered quantity
# comes from the allocation owner after settlement.
static func bind_standard_work_rates(placements: Array, slots: Array, regions: Array, actor: String) -> void:
	if placements.is_empty():
		return
	var by_site := {}
	for row: Dictionary in placements:
		row.erase("site_rate_milliunits_per_minute")
		var id: String = row.facility_id
		if not by_site.has(id):
			by_site[id] = []
		by_site[id].append(row)
	var region_by_id := {}
	for region: Dictionary in regions:
		region_by_id[region.region_id] = region
	for site: Dictionary in slots:
		var id: Variant = site.get("facility_id")
		if site.get("owner_id") != actor or not WIRE.identifier(id) or not by_site.has(id):
			continue
		var region: Dictionary = region_by_id.get(site.get("region_id"), {})
		var terms := standard_facility_work_terms(site, region)
		if terms.is_empty():
			continue
		var mode := "production" if site.facility_type == "factory" else "demand"
		var entries: Array = by_site[id].filter(func(row: Dictionary) -> bool:
			return row.region_id == site.region_id and row.slot_id == site.slot_id and row.mode == mode
		)
		var total_base := 0
		for row: Dictionary in entries:
			total_base += int(row.units_per_minute)
		if total_base <= 0:
			continue
		# The shared capacity scales all installed cards proportionally before
		# the standard location multiplier (sunlight and regional integrity).
		var share_bps := mini(10000, int(terms.base_units_per_minute) * 10000 / total_base)
		var local_bps := int(region.facility_efficiency_multiplier_bps)
		for row: Dictionary in entries:
			var capped_milli := int(row.units_per_minute) * 1000 * share_bps / 10000
			row["site_rate_milliunits_per_minute"] = capped_milli * local_bps / 10000


static func native_commodity_rows(viewer_id: String, native_cards: Array) -> Dictionary:
	if not WIRE.identifier(viewer_id) or native_cards.size() > 5:
		return WIRE.outcome(false, "invalid_commodity_source_viewer")
	var rows: Array = []
	var seen: Dictionary = {}
	for card in native_cards:
		if not INVENTORY.valid_native_card(card, viewer_id) or seen.has(card.instance_id):
			return WIRE.outcome(false, "native_commodity_source_not_owner_authorized")
		seen[card.instance_id] = true
		rows.append(card.duplicate(true))
	return WIRE.outcome(true, "native_commodity_source_adapted", {"cards": rows})


static func occupied_facility_fact(native_slot: Dictionary, explicit_profile: Dictionary) -> Dictionary:
	if not WIRE.pure(native_slot) or native_slot.get("occupancy") != "occupied" \
			or not WIRE.closed(explicit_profile, PROFILE_FIELDS):
		return WIRE.outcome(false, "invalid_facility_source_or_explicit_profile")
	var fact: Dictionary = {}
	for field in FACILITY_NATIVE_FIELDS:
		if not native_slot.has(field):
			return WIRE.outcome(false, "missing_native_facility_identity")
		fact[field] = native_slot[field]
	fact["storage_capacity_quanta"] = explicit_profile.storage_capacity_quanta
	fact["throughput_numerator"] = explicit_profile.throughput_numerator
	fact["throughput_denominator"] = explicit_profile.throughput_denominator
	fact["profile_source_ref"] = explicit_profile.source_ref
	if not valid_facility_fact(fact):
		return WIRE.outcome(false, "invalid_adapted_facility_fact")
	return WIRE.outcome(true, "native_facility_source_adapted", {"facility": fact})


static func warehouse_buffer_fact(native_slot: Dictionary, explicit_profile: Dictionary) -> Dictionary:
	if not WIRE.pure(native_slot) or native_slot.get("occupancy") != "occupied" \
			or not WIRE.closed(explicit_profile, WAREHOUSE_PROFILE_FIELDS):
		return WIRE.outcome(false, "invalid_warehouse_source_or_explicit_profile")
	var fact: Dictionary = {}
	for field in FACILITY_NATIVE_FIELDS:
		if not native_slot.has(field):
			return WIRE.outcome(false, "missing_native_warehouse_identity")
		fact[field] = native_slot[field]
	for field in ["capacity_quanta", "ingress_rate_numerator", "egress_rate_numerator", "rate_denominator"]:
		fact[field] = explicit_profile[field]
	fact["profile_source_ref"] = explicit_profile.source_ref
	if not valid_warehouse_buffer_fact(fact):
		return WIRE.outcome(false, "invalid_adapted_warehouse_buffer_fact")
	return WIRE.outcome(true, "native_warehouse_buffer_source_adapted", {"warehouse_buffer": fact})


static func valid_warehouse_buffer_fact(fact: Variant) -> bool:
	if not WIRE.closed(fact, WAREHOUSE_FIELDS):
		return false
	for field in ["slot_id", "facility_id", "owner_id", "industry_id", "region_id", "profile_source_ref"]:
		if not WIRE.identifier(fact[field]):
			return false
	for field in ["facility_generation", "slot_generation", "region_revision", "damage_revision"]:
		if not WIRE.integer(fact[field], 0, 1000000):
			return false
	return fact.facility_type == "warehouse" and WIRE.integer(fact.rank, 1, 4) \
		and WIRE.integer(fact.capacity_quanta, 1, 1100000) \
		and WIRE.integer(fact.ingress_rate_numerator, 0, 550000) \
		and WIRE.integer(fact.egress_rate_numerator, 0, 550000) \
		and WIRE.integer(fact.rate_denominator, WAREHOUSE_RATE_DENOMINATOR, WAREHOUSE_RATE_DENOMINATOR)


static func valid_facility_fact(fact: Variant) -> bool:
	if not WIRE.closed(fact, FACILITY_FIELDS):
		return false
	for field in ["slot_id", "facility_id", "owner_id", "industry_id", "region_id", "profile_source_ref"]:
		if not WIRE.identifier(fact[field]):
			return false
	for field in ["facility_generation", "slot_generation", "region_revision", "rank", "damage_revision", "storage_capacity_quanta", "throughput_numerator"]:
		if not WIRE.integer(fact[field], 0, 1000000):
			return false
	return fact.facility_type in ["factory", "market"] \
		and WIRE.integer(fact.throughput_denominator, 1, 1000000) \
		and fact.throughput_numerator <= fact.throughput_denominator and fact.rank > 0


static func valid_route_fact(route: Variant) -> bool:
	return WIRE.closed(route, ROUTE_FIELDS) and WIRE.identifier(route.route_id) \
		and WIRE.identifier(route.source_facility_id) and WIRE.identifier(route.demand_facility_id) \
		and WIRE.identifier(route.product_id) and WIRE.identifier(route.source_ref) \
		and WIRE.integer(route.capacity_quanta_per_tick, 0, 1000000)


static func installation_binding(facility: Dictionary) -> Dictionary:
	var binding: Dictionary = {}
	for field in FACILITY_NATIVE_FIELDS:
		binding[field] = facility[field]
	return binding
