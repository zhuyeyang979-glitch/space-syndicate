extends "res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd"
class_name V075RegionIntegrityPlanetPresentationAdapterV1

const CONTRACT_ID := "V075RegionIntegrityPlanetPresentationAdapterV1"


func build_map_snapshot(
	map_genesis_receipt: Variant,
	public_projection: Dictionary,
	selected_card_instance_id: String = "",
	selected_region_id: String = ""
) -> MapPresentationSnapshot:
	var snapshot := super.build_map_snapshot(
		map_genesis_receipt,
		public_projection,
		selected_card_instance_id,
		selected_region_id
	)
	if snapshot == null:
		return null
	var decorated := decorate_districts(
		snapshot.districts,
		public_projection.get("region_solar", null)
	)
	if not bool(decorated.get("accepted", false)):
		return null
	snapshot.districts = (decorated.get("districts", []) as Array).duplicate(true)
	return snapshot


static func decorate_districts(
	districts: Array,
	region_solar_value: Variant
) -> Dictionary:
	var preview_without_runtime := region_solar_value == null
	var solar_by_region := {}
	if not preview_without_runtime:
		if not (region_solar_value is Array):
			return _reject("region_solar_not_array")
		for value in region_solar_value as Array:
			if not (value is Dictionary):
				return _reject("region_solar_row_not_dictionary")
			var row := value as Dictionary
			var region_id := str(row.get("region_id", ""))
			if region_id.is_empty() or solar_by_region.has(region_id):
				return _reject("region_solar_identity_invalid")
			solar_by_region[region_id] = row
	var result: Array = []
	var seen := {}
	for value in districts:
		if not (value is Dictionary):
			return _reject("district_not_dictionary")
		var district := (value as Dictionary).duplicate(true)
		var region_id := str(district.get("region_id", ""))
		if region_id.is_empty() or seen.has(region_id):
			return _reject("district_identity_invalid")
		seen[region_id] = true
		if preview_without_runtime:
			district["region_integrity_status"] = "empty"
			district["hp"] = 0
			district["max_hp"] = 0
			district["region_integrity_basis_points"] = null
			district["retained_destroyed_slot_count"] = 0
			district["products"] = ["日照" if bool(district.get("sunlit", false)) else "暗面"]
			result.append(district)
			continue
		if not solar_by_region.has(region_id):
			return _reject("district_region_solar_missing")
		var solar := solar_by_region.get(region_id, {}) as Dictionary
		var status := str(solar.get("region_integrity_status", ""))
		if status not in ["known", "empty", "unknown"]:
			return _reject("district_region_integrity_status_invalid")
		district["sunlit"] = bool(solar.get("sunlit", false))
		district["facility_efficiency_multiplier"] = float(
			solar.get("facility_efficiency_multiplier", 0.0)
		)
		district["solar_efficiency_multiplier_bps"] = int(
			solar.get("solar_efficiency_multiplier_bps", 0)
		)
		district["region_integrity_status"] = status
		district["hp"] = int(solar.get("region_integrity_current_hp", 0))
		district["max_hp"] = int(solar.get("region_integrity_max_hp", 0))
		district["region_integrity_basis_points"] = solar.get(
			"region_integrity_basis_points"
		)
		district["retained_destroyed_slot_count"] = int(
			solar.get("retained_destroyed_slot_count", 0)
		)
		var solar_label := "日照" if bool(district.get("sunlit", false)) else "暗面"
		if status == "known":
			district["products"] = [
				"%s｜实际 ×%.2f" % [
					solar_label,
					float(district.get("facility_efficiency_multiplier", 0.0)),
				]
			]
		elif status == "unknown":
			district["products"] = ["%s｜待同步" % solar_label]
		else:
			district["products"] = [solar_label]
		result.append(district)
	if not preview_without_runtime and seen.size() != solar_by_region.size():
		return _reject("district_region_solar_coverage_mismatch")
	return {
		"accepted": true,
		"reason_code": "region_integrity_districts_decorated",
		"districts": result,
	}


func debug_snapshot() -> Dictionary:
	var result := super.debug_snapshot()
	result["region_integrity_adapter_contract_id"] = CONTRACT_ID
	result["region_integrity_ui_connected"] = true
	result["gameplay_owner_count"] = 0
	result["gameplay_write_count"] = 0
	return result


static func _reject(reason_code: String) -> Dictionary:
	return {
		"accepted": false,
		"reason_code": reason_code,
		"districts": [],
	}
