extends RefCounted

## Explicit E-only candidate parameters. This profile is not historical balance
## authority, activation authority, an asset writer, or a player Save importer.
const WIRE = preload("v076_commodity_wire.gd")
const PROFILE_ID := "commodity_chain_candidate_v1"
const COLORS := ["life", "energy", "industry", "technology", "commerce", "shipping"]
const NATIVE_DEFINITION_FIELDS := ["commodity_id", "primary_color", "level"]
const QUANTITY_SCALE := 1000
const THROUGHPUT_SCALE := 1000
const TICKS_PER_SECOND := 20
const GDP_WINDOW_TICKS := 1200
const MAX_CATCHUP_TICKS := 200
const FACTORY_CAPACITY_UNITS_PER_RANK := 20
const SAME_REGION_ROUTE_CAPACITY_QUANTA_PER_TICK := 300
const PROVISIONAL_REASON := "commodity_chain_candidate_v1: E-only unapproved integration parameters; no formal acceptance"
const SOURCE_REF := "E-only:commodity_chain_candidate_v1:provisional_explicit_parameters"


static func build_runtime_config(native_commodity_definitions: Array) -> Dictionary:
	if native_commodity_definitions.is_empty():
		return WIRE.outcome(false, "candidate_profile_requires_native_commodity_definitions")
	var seen: Dictionary = {}
	var seen_colors: Dictionary = {}
	var products: Array = []
	var definitions: Array = []
	for native in native_commodity_definitions:
		if not WIRE.closed(native, NATIVE_DEFINITION_FIELDS) \
				or not WIRE.identifier(native.commodity_id) \
				or not native.commodity_id.begins_with("commodity.") \
				or not native.commodity_id.ends_with(".rank_1") \
				or native.primary_color not in COLORS or not WIRE.integer(native.level, 1, 1) \
				or seen.has(native.commodity_id):
			return WIRE.outcome(false, "candidate_profile_native_definition_invalid")
		seen[native.commodity_id] = true
		seen_colors[native.primary_color] = true
		# Product identity stays the actual native rank-one source definition ID.
		# Native merges retain that ID and change the independent level field.
		products.append({
			"product_id": native.commodity_id, "primary_color": native.primary_color,
			"sale_gdp_numerator": 1, "sale_gdp_denominator": 1,
			"source_ref": SOURCE_REF,
		})
		for level in [1, 2, 3]:
			definitions.append({
				"commodity_id": native.commodity_id, "product_id": native.commodity_id,
				"primary_color": native.primary_color, "level": level,
				"production_numerator": QUANTITY_SCALE * level,
				"demand_numerator": QUANTITY_SCALE * level,
				"rate_denominator": TICKS_PER_SECOND, "source_ref": SOURCE_REF,
			})
	if seen_colors.size() != COLORS.size():
		return WIRE.outcome(false, "candidate_profile_requires_all_six_native_colors")
	var config := {
		"schema": "v076.commodity_isolated_config.v1", "execution_route": PROFILE_ID,
		"colors": COLORS.duplicate(), "quantity_scale": QUANTITY_SCALE,
		"throughput_scale": THROUGHPUT_SCALE, "max_catchup_ticks": MAX_CATCHUP_TICKS,
		"gdp_window_ticks": GDP_WINDOW_TICKS,
		"allocation_policy": "rotating_route_priority_provisional_v1",
		"installation_policy": "consume_card_release_on_invalid_provisional_v1",
		"facility_invalidated_stock_policy": "discard_isolated_provisional_v1",
		"provisional_reason": PROVISIONAL_REASON,
		"commodity_definitions": definitions, "products": products,
	}
	return WIRE.outcome(true, "candidate_profile_prepared", {
		"config": config,
		"facility_profile": facility_profile(1, THROUGHPUT_SCALE, THROUGHPUT_SCALE),
	})


static func facility_profile(rank: int, throughput_numerator: int, throughput_denominator: int) -> Dictionary:
	if rank < 1 or rank > 4 or throughput_denominator != THROUGHPUT_SCALE \
			or throughput_numerator < 0 or throughput_numerator > throughput_denominator:
		return {}
	return {
		"storage_capacity_quanta": rank * FACTORY_CAPACITY_UNITS_PER_RANK * QUANTITY_SCALE,
		"throughput_numerator": throughput_numerator,
		"throughput_denominator": throughput_denominator,
		"source_ref": SOURCE_REF,
	}
