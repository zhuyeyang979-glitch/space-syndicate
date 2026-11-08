extends RefCounted

## Pure adaptation of already-authorized native data. This module does not fetch
## arbitrary viewers, call DBG debug_snapshot, or derive economics from v06 fees.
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
