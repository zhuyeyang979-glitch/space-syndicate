extends RefCounted
class_name V075RegionIntegrityStandardPolicyV1

const SCHEMA_VERSION := 1
const CONTRACT_ID := "V075RegionIntegrityStandardPolicyV1"
const BASIS_POINTS := 10000
const BASE_FACILITY_GDP_MILLI := 1000


static func enrich_region_solar_rows(
	base_rows: Array,
	integrity_projection: Dictionary
) -> Dictionary:
	if str(integrity_projection.get("status", "")) != "ready":
		return _reject("region_integrity_projection_not_ready")
	var integrity_by_region := {}
	for value in integrity_projection.get("regions", []) as Array:
		if not (value is Dictionary):
			return _reject("region_integrity_row_not_dictionary")
		var row := value as Dictionary
		var region_id := str(row.get("region_id", ""))
		if region_id.is_empty() or integrity_by_region.has(region_id):
			return _reject("region_integrity_identity_invalid")
		integrity_by_region[region_id] = row
	var seen := {}
	var result: Array = []
	for value in base_rows:
		if not (value is Dictionary):
			return _reject("region_solar_row_not_dictionary")
		var base := (value as Dictionary).duplicate(true)
		var region_id := str(base.get("region_id", ""))
		if region_id.is_empty() or seen.has(region_id):
			return _reject("region_solar_identity_invalid")
		seen[region_id] = true
		if not integrity_by_region.has(region_id):
			return _reject("region_integrity_row_missing")
		var integrity := integrity_by_region.get(region_id, {}) as Dictionary
		var solar_bp_value: Variant = base.get("solar_efficiency_multiplier_bps")
		if typeof(solar_bp_value) != TYPE_INT:
			return _reject("solar_efficiency_basis_points_invalid")
		var solar_bp := int(solar_bp_value)
		if solar_bp < 0 or solar_bp > 20000:
			return _reject("solar_efficiency_basis_points_invalid")
		var status := str(integrity.get("retained_status", ""))
		base["region_integrity_status"] = status
		base["region_integrity_reason_code"] = str(
			integrity.get("retained_reason_code", "")
		)
		base["region_integrity_current_hp"] = integrity.get(
			"retained_current_hp"
		)
		base["region_integrity_max_hp"] = integrity.get("retained_max_hp")
		base["region_integrity_basis_points"] = integrity.get(
			"retained_integrity_basis_points"
		)
		base["retained_destroyed_slot_count"] = int(
			integrity.get("retained_destroyed_slot_count", 0)
		)
		base["occupied_facility_count"] = int(
			integrity.get("occupied_facility_count", 0)
		)
		base["solar_facility_efficiency_multiplier"] = (
			float(solar_bp) / float(BASIS_POINTS)
		)
		var effective_bp := 0
		if status == "known":
			var current_value: Variant = integrity.get("retained_current_hp")
			var max_value: Variant = integrity.get("retained_max_hp")
			var integrity_bp_value: Variant = integrity.get(
				"retained_integrity_basis_points"
			)
			if (
				typeof(current_value) != TYPE_INT
				or typeof(max_value) != TYPE_INT
				or typeof(integrity_bp_value) != TYPE_INT
			):
				return _reject("known_region_integrity_fields_invalid")
			var current_hp := int(current_value)
			var max_hp := int(max_value)
			var integrity_bp := int(integrity_bp_value)
			if (
				max_hp <= 0
				or current_hp < 0
				or current_hp > max_hp
				or integrity_bp < 0
				or integrity_bp > BASIS_POINTS
			):
				return _reject("known_region_integrity_fields_invalid")
			effective_bp = _scaled_basis_points(solar_bp, integrity_bp)
		elif status == "empty":
			if int(integrity.get("occupied_facility_count", -1)) != 0:
				return _reject("empty_region_has_occupied_facility")
		elif status != "unknown":
			return _reject("region_integrity_status_invalid")
		base["facility_efficiency_multiplier_bps"] = effective_bp
		base["facility_efficiency_multiplier"] = (
			float(effective_bp) / float(BASIS_POINTS)
		)
		result.append(base)
	if seen.size() != integrity_by_region.size():
		return _reject("region_integrity_coverage_mismatch")
	return {
		"accepted": true,
		"reason_code": "region_integrity_solar_rows_enriched",
		"rows": result,
	}


static func completed_standard_gdp_milli(
	actor_id: String,
	player_ids: Array,
	facility_slots: Array,
	enriched_region_rows: Array,
	zero_colors: Dictionary
) -> Dictionary:
	if actor_id.is_empty() or not player_ids.has(actor_id):
		return _reject("standard_gdp_actor_invalid")
	var row_by_region := {}
	for value in enriched_region_rows:
		if not (value is Dictionary):
			return _reject("standard_gdp_region_row_not_dictionary")
		var row := value as Dictionary
		var region_id := str(row.get("region_id", ""))
		if region_id.is_empty() or row_by_region.has(region_id):
			return _reject("standard_gdp_region_identity_invalid")
		row_by_region[region_id] = row
	var result := zero_colors.duplicate(true)
	for value in facility_slots:
		if not (value is Dictionary):
			return _reject("standard_gdp_facility_not_dictionary")
		var slot := value as Dictionary
		if str(slot.get("occupancy", "")) != "occupied":
			continue
		if str(slot.get("owner_id", "")) != actor_id:
			continue
		var region_id := str(slot.get("region_id", ""))
		var color := str(slot.get("industry_id", ""))
		if not row_by_region.has(region_id) or not result.has(color):
			return _reject("standard_gdp_facility_binding_invalid")
		var row := row_by_region.get(region_id, {}) as Dictionary
		if str(row.get("region_integrity_status", "")) != "known":
			return _reject("standard_gdp_region_integrity_unknown")
		var effective_value: Variant = row.get(
			"facility_efficiency_multiplier_bps"
		)
		if typeof(effective_value) != TYPE_INT:
			return _reject("standard_gdp_effective_basis_points_invalid")
		var effective_bp := int(effective_value)
		if effective_bp < 0 or effective_bp > 20000:
			return _reject("standard_gdp_effective_basis_points_invalid")
		var gdp_milli := int(floor(
			float(BASE_FACILITY_GDP_MILLI * effective_bp)
			/ float(BASIS_POINTS)
		))
		result[color] = int(result.get(color, 0)) + gdp_milli
	return {
		"accepted": true,
		"reason_code": "standard_region_integrity_gdp_ready",
		"gdp_milli": result,
	}


static func contract_report() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"contract_id": CONTRACT_ID,
		"basis_points": BASIS_POINTS,
		"base_facility_gdp_milli": BASE_FACILITY_GDP_MILLI,
		"rounding": "floor_after_fixed_point_composition",
		"gameplay_owner_count": 0,
		"gameplay_write_count": 0,
		"rng_draw_count": 0,
		"commodity_connection_count": 0,
		"production_approved": true,
	}


static func _scaled_basis_points(multiplier_bp: int, integrity_bp: int) -> int:
	return int(floor(
		float(multiplier_bp * integrity_bp) / float(BASIS_POINTS)
	))


static func _reject(reason_code: String) -> Dictionary:
	return {
		"accepted": false,
		"reason_code": reason_code,
		"rows": [],
		"gdp_milli": {},
	}
