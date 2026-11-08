extends RefCounted

const WIRE = preload("v076_commodity_wire.gd")
const SCHEMA := "v076.commodity_isolated_config.v1"
const FIELDS := [
	"schema", "execution_route", "colors", "quantity_scale", "throughput_scale", "max_catchup_ticks",
	"gdp_window_ticks", "allocation_policy", "installation_policy", "facility_invalidated_stock_policy", "provisional_reason",
	"commodity_definitions", "products",
]
const DEFINITION_FIELDS := [
	"commodity_id", "product_id", "primary_color", "level", "production_numerator",
	"demand_numerator", "rate_denominator", "source_ref",
]
const PRODUCT_FIELDS := [
	"product_id", "primary_color", "sale_gdp_numerator", "sale_gdp_denominator", "source_ref",
]

var colors: Array = []
var quantity_scale: int = 0
var throughput_scale: int = 0
var max_catchup_ticks: int = 0
var gdp_window_ticks: int = 0
var definitions: Dictionary = {}
var products: Dictionary = {}
var config_fingerprint: String = ""
var _dto: Dictionary = {}


func configure(dto: Dictionary) -> Dictionary:
	var validation := validate(dto)
	if not validation.accepted:
		return validation
	colors = dto.colors.duplicate()
	quantity_scale = dto.quantity_scale
	throughput_scale = dto.throughput_scale
	max_catchup_ticks = dto.max_catchup_ticks
	gdp_window_ticks = dto.gdp_window_ticks
	definitions = {}
	products = {}
	for product in dto.products:
		products[product.product_id] = product.duplicate(true)
	for definition in dto.commodity_definitions:
		definitions[definition_key(definition.commodity_id, definition.level)] = definition.duplicate(true)
	_dto = dto.duplicate(true)
	config_fingerprint = WIRE.fingerprint(_dto)
	return WIRE.outcome(true, "isolated_configuration_loaded", {"config_fingerprint": config_fingerprint})


func to_dto() -> Dictionary:
	return _dto.duplicate(true)


func definition_for(commodity_id: String, level: int) -> Dictionary:
	return (definitions.get(definition_key(commodity_id, level), {}) as Dictionary).duplicate(true)


static func definition_key(commodity_id: String, level: int) -> String:
	return WIRE.fingerprint([commodity_id, level])


static func validate(dto: Dictionary) -> Dictionary:
	if not WIRE.closed(dto, FIELDS) or dto.schema != SCHEMA:
		return WIRE.outcome(false, "invalid_config_shape")
	if dto.execution_route not in ["isolated_only", "commodity_chain_candidate_v1"]:
		return WIRE.outcome(false, "formal_execution_route_not_enabled")
	if dto.execution_route == "commodity_chain_candidate_v1":
		if not WIRE.identifier(dto.provisional_reason):
			return WIRE.outcome(false, "candidate_route_requires_explicit_policy_metadata")
		if not dto.provisional_reason.begins_with("commodity_chain_candidate_v1:"):
			return WIRE.outcome(false, "candidate_route_requires_explicit_policy_metadata")
	if not WIRE.string_list(dto.colors) or not WIRE.integer(dto.quantity_scale, 1) \
			or not WIRE.integer(dto.throughput_scale, 1, 1000000) \
			or not WIRE.integer(dto.max_catchup_ticks, 1, 10000) \
			or not WIRE.integer(dto.gdp_window_ticks, 1, 1000000):
		return WIRE.outcome(false, "invalid_explicit_fixed_point_config")
	if dto.allocation_policy != "rotating_route_priority_provisional_v1" \
			or dto.installation_policy != "consume_card_release_on_invalid_provisional_v1" \
			or dto.facility_invalidated_stock_policy != "discard_isolated_provisional_v1" \
			or not WIRE.identifier(dto.provisional_reason):
		return WIRE.outcome(false, "provisional_policy_must_be_explicit")
	if typeof(dto.products) != TYPE_ARRAY or dto.products.is_empty() \
			or typeof(dto.commodity_definitions) != TYPE_ARRAY or dto.commodity_definitions.is_empty():
		return WIRE.outcome(false, "missing_explicit_commodity_definitions")
	var product_map: Dictionary = {}
	for product in dto.products:
		if not WIRE.closed(product, PRODUCT_FIELDS) or not WIRE.identifier(product.product_id) \
				or product.primary_color not in dto.colors or not WIRE.identifier(product.source_ref) \
				or not WIRE.integer(product.sale_gdp_numerator, 0, 1000000) \
				or not WIRE.integer(product.sale_gdp_denominator, 1, 1000000) \
				or product_map.has(product.product_id):
			return WIRE.outcome(false, "invalid_product_definition")
		product_map[product.product_id] = product
	var seen: Dictionary = {}
	for definition in dto.commodity_definitions:
		if not WIRE.closed(definition, DEFINITION_FIELDS) \
				or not WIRE.identifier(definition.commodity_id) \
				or not product_map.has(definition.product_id) \
				or definition.primary_color != product_map[definition.product_id].primary_color \
				or not WIRE.integer(definition.level, 1, 3) \
				or not WIRE.integer(definition.production_numerator, 0, 1000000) \
				or not WIRE.integer(definition.demand_numerator, 0, 1000000) \
				or not WIRE.integer(definition.rate_denominator, 1, 1000000) \
				or not WIRE.identifier(definition.source_ref):
			return WIRE.outcome(false, "invalid_commodity_definition")
		var key := definition_key(definition.commodity_id, definition.level)
		if seen.has(key):
			return WIRE.outcome(false, "duplicate_commodity_and_level_definition")
		seen[key] = true
	return WIRE.outcome(true, "explicit_config_valid")
