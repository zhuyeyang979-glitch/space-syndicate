extends RefCounted
class_name V075DerivedRegionIntegrityProjectionV1

const FacilityDamageBridge := preload(
	"res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd"
)

const SCHEMA_VERSION := 1
const CONTRACT_ID := "V075DerivedRegionIntegrityProjectionV1"
const PROJECTION_REVISION := 1


static func project(
	facility_slots: Array,
	damage_receipt_journal: Variant,
	runtime_region_ids: Array,
	history_journal_complete: bool
) -> Dictionary:
	var region_ids: Array[String] = []
	var region_set := {}
	for id_variant in runtime_region_ids:
		var region_id := str(id_variant)
		if region_id.is_empty() or region_id.strip_edges() != region_id:
			return _invalid("runtime_region_id_invalid")
		if region_set.has(region_id):
			return _invalid("runtime_region_id_duplicate")
		region_set[region_id] = true
		region_ids.append(region_id)
	region_ids.sort()

	var slot_by_key := {}
	var occupied_by_key := {}
	var empty_count_by_region := {}
	var accumulators := {}
	for region_id in region_ids:
		empty_count_by_region[region_id] = 0
		accumulators[region_id] = {
			"live_current_hp": 0,
			"live_max_hp": 0,
			"occupied_facility_count": 0,
		}
	for slot_variant in facility_slots:
		if not (slot_variant is Dictionary):
			return _invalid("facility_slot_not_dictionary")
		var slot := slot_variant as Dictionary
		var region_id := str(slot.get("region_id", ""))
		if not region_set.has(region_id):
			return _invalid("facility_slot_region_unknown")
		var facility_type := str(slot.get("facility_type", ""))
		var industry_id := str(slot.get("industry_id", ""))
		if facility_type.is_empty() or industry_id.is_empty():
			return _invalid("facility_slot_identity_invalid")
		var key := _slot_key(region_id, facility_type, industry_id)
		if slot_by_key.has(key):
			return _invalid("facility_slot_identity_duplicate")
		slot_by_key[key] = slot.duplicate(true)
		var occupancy := str(slot.get("occupancy", ""))
		if occupancy == "empty":
			empty_count_by_region[region_id] = int(
				empty_count_by_region.get(region_id, 0)
			) + 1
			continue
		if occupancy != "occupied":
			return _invalid("facility_slot_occupancy_invalid")
		var rank := int(slot.get("rank", 0))
		var max_hp := int(FacilityDamageBridge.FACILITY_MAX_HP_BY_RANK.get(rank, 0))
		var damage := int(slot.get("damage_points", -1))
		if max_hp <= 0 or damage < 0 or damage >= max_hp:
			return _invalid("occupied_facility_hp_invalid")
		var current_hp := max_hp - damage
		occupied_by_key[key] = slot.duplicate(true)
		var accumulator := accumulators.get(region_id, {}) as Dictionary
		accumulator["live_current_hp"] = int(
			accumulator.get("live_current_hp", 0)
		) + current_hp
		accumulator["live_max_hp"] = int(
			accumulator.get("live_max_hp", 0)
		) + max_hp
		accumulator["occupied_facility_count"] = int(
			accumulator.get("occupied_facility_count", 0)
		) + 1
		accumulators[region_id] = accumulator

	var journal_result := _latest_destroyed_receipts(
		damage_receipt_journal,
		region_set
	)
	if not bool(journal_result.get("valid", false)):
		return _invalid(str(journal_result.get(
			"reason_code",
			"damage_receipt_journal_invalid"
		)))
	var destroyed_by_key := journal_result.get("destroyed_by_key", {}) as Dictionary
	var retained_by_region := {}
	for region_id in region_ids:
		var accumulator := accumulators.get(region_id, {}) as Dictionary
		retained_by_region[region_id] = {
			"current_hp": int(accumulator.get("live_current_hp", 0)),
			"max_hp": int(accumulator.get("live_max_hp", 0)),
			"destroyed_slot_count": 0,
		}
	for key_variant in destroyed_by_key.keys():
		var key := str(key_variant)
		if occupied_by_key.has(key) or not slot_by_key.has(key):
			continue
		var current_slot := slot_by_key.get(key, {}) as Dictionary
		if str(current_slot.get("occupancy", "")) != "empty":
			continue
		var receipt := destroyed_by_key.get(key, {}) as Dictionary
		var region_id := str(receipt.get("region_id", ""))
		var retained := retained_by_region.get(region_id, {}) as Dictionary
		retained["max_hp"] = int(retained.get("max_hp", 0)) + int(
			receipt.get("facility_max_hp", 0)
		)
		retained["destroyed_slot_count"] = int(
			retained.get("destroyed_slot_count", 0)
		) + 1
		retained_by_region[region_id] = retained

	var regions: Array = []
	for region_id in region_ids:
		var accumulator := accumulators.get(region_id, {}) as Dictionary
		var live_current := int(accumulator.get("live_current_hp", 0))
		var live_max := int(accumulator.get("live_max_hp", 0))
		var retained := retained_by_region.get(region_id, {}) as Dictionary
		var retained_current := int(retained.get("current_hp", 0))
		var retained_max := int(retained.get("max_hp", 0))
		var retained_unknown := (
			not history_journal_complete
			and int(empty_count_by_region.get(region_id, 0)) > 0
		)
		var row := {
			"region_id": region_id,
			"live_status": "known" if live_max > 0 else "empty",
			"live_current_hp": live_current,
			"live_max_hp": live_max,
			"live_integrity_basis_points": (
				_integrity_basis_points(live_current, live_max)
				if live_max > 0
				else null
			),
			"retained_status": (
				"unknown"
				if retained_unknown
				else ("known" if retained_max > 0 else "empty")
			),
			"retained_reason_code": (
				"history_journal_incomplete" if retained_unknown else ""
			),
			"retained_current_hp": null if retained_unknown else retained_current,
			"retained_max_hp": null if retained_unknown else retained_max,
			"retained_integrity_basis_points": (
				null
				if retained_unknown or retained_max <= 0
				else _integrity_basis_points(retained_current, retained_max)
			),
			"occupied_facility_count": int(
				accumulator.get("occupied_facility_count", 0)
			),
			"retained_destroyed_slot_count": int(
				retained.get("destroyed_slot_count", 0)
			),
			"lifecycle_discontinuities": [],
		}
		regions.append(row)

	var result := {
		"schema_version": SCHEMA_VERSION,
		"contract_id": CONTRACT_ID,
		"status": "ready",
		"reason_code": "derived_region_integrity_projection_ready",
		"history_journal_complete": history_journal_complete,
		"projection_revision": PROJECTION_REVISION,
		"regions": regions,
		"lifecycle_discontinuities": [],
		"transition_from_fingerprint": "",
		"gameplay_owner_count": 0,
		"gameplay_write_count": 0,
		"projection_fingerprint": "",
	}
	result["projection_fingerprint"] = _fingerprint_without(
		result,
		"projection_fingerprint"
	)
	return result


static func project_transition(
	before_slots: Array,
	before_journal: Variant,
	after_slots: Array,
	after_journal: Variant,
	runtime_region_ids: Array,
	history_journal_complete: bool
) -> Dictionary:
	var before := project(
		before_slots,
		before_journal,
		runtime_region_ids,
		history_journal_complete
	)
	if str(before.get("status", "")) != "ready":
		return before
	var after := project(
		after_slots,
		after_journal,
		runtime_region_ids,
		history_journal_complete
	)
	if str(after.get("status", "")) != "ready":
		return after

	var before_map_result := _slot_map(before_slots)
	var after_map_result := _slot_map(after_slots)
	var before_destroyed_result := _latest_destroyed_receipts(
		before_journal,
		_region_set(runtime_region_ids)
	)
	var after_destroyed_result := _latest_destroyed_receipts(
		after_journal,
		_region_set(runtime_region_ids)
	)
	if (
		not bool(before_map_result.get("valid", false))
		or not bool(after_map_result.get("valid", false))
		or not bool(before_destroyed_result.get("valid", false))
		or not bool(after_destroyed_result.get("valid", false))
	):
		return _invalid("transition_inputs_invalid")
	var before_map := before_map_result.get("slots", {}) as Dictionary
	var after_map := after_map_result.get("slots", {}) as Dictionary
	var before_destroyed := before_destroyed_result.get(
		"destroyed_by_key",
		{}
	) as Dictionary
	var after_destroyed := after_destroyed_result.get(
		"destroyed_by_key",
		{}
	) as Dictionary
	var keys: Array[String] = []
	for key_variant in before_map.keys():
		keys.append(str(key_variant))
	for key_variant in after_map.keys():
		var key := str(key_variant)
		if key not in keys:
			keys.append(key)
	keys.sort()

	var discontinuities: Array = []
	for key in keys:
		var before_slot := before_map.get(key, {}) as Dictionary
		var after_slot := after_map.get(key, {}) as Dictionary
		var before_occupied := str(before_slot.get("occupancy", "")) == "occupied"
		var after_occupied := str(after_slot.get("occupancy", "")) == "occupied"
		var kind := ""
		if not before_occupied and after_occupied:
			kind = (
				"rebuild_replaced_destroyed_contribution"
				if before_destroyed.has(key)
				else "build_increased_integrity"
			)
		elif before_occupied and after_occupied:
			var before_rank := int(before_slot.get("rank", 0))
			var after_rank := int(after_slot.get("rank", 0))
			var before_damage := int(before_slot.get("damage_points", 0))
			var after_damage := int(after_slot.get("damage_points", 0))
			if after_rank > before_rank:
				kind = "upgrade_increased_max_and_current"
			elif after_damage < before_damage:
				kind = "repair_increased_integrity"
		elif before_occupied and not after_occupied and after_destroyed.has(key):
			kind = "destroyed_contribution_retained"
		if kind.is_empty():
			continue
		var region_id := str(
			after_slot.get("region_id", before_slot.get("region_id", ""))
		)
		discontinuities.append({
			"kind": kind,
			"region_id": region_id,
			"slot_key": key,
			"before_live_integrity_basis_points": _region_metric(
				before,
				region_id,
				"live_integrity_basis_points"
			),
			"after_live_integrity_basis_points": _region_metric(
				after,
				region_id,
				"live_integrity_basis_points"
			),
			"before_retained_integrity_basis_points": _region_metric(
				before,
				region_id,
				"retained_integrity_basis_points"
			),
			"after_retained_integrity_basis_points": _region_metric(
				after,
				region_id,
				"retained_integrity_basis_points"
			),
		})

	var next := after.duplicate(true)
	next["transition_from_fingerprint"] = str(
		before.get("projection_fingerprint", "")
	)
	next["lifecycle_discontinuities"] = discontinuities.duplicate(true)
	var regions := next.get("regions", []) as Array
	for index in range(regions.size()):
		var row := regions[index] as Dictionary
		var kinds: Array[String] = []
		for item_variant in discontinuities:
			var item := item_variant as Dictionary
			if str(item.get("region_id", "")) == str(row.get("region_id", "")):
				kinds.append(str(item.get("kind", "")))
		row["lifecycle_discontinuities"] = kinds
		regions[index] = row
	next["regions"] = regions
	next["projection_fingerprint"] = ""
	next["projection_fingerprint"] = _fingerprint_without(
		next,
		"projection_fingerprint"
	)
	return next


static func contract_report() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"contract_id": CONTRACT_ID,
		"projection_revision": PROJECTION_REVISION,
		"max_hp_by_rank": FacilityDamageBridge.FACILITY_MAX_HP_BY_RANK.duplicate(true),
		"gameplay_owner_count": 0,
		"gameplay_write_count": 0,
		"main_connection_count": 0,
		"gdp_connection_count": 1,
		"ui_connection_count": 1,
		"retained_history_attestation_required": true,
		"production_approved": true,
	}


static func _latest_destroyed_receipts(
	journal: Variant,
	region_set: Dictionary
) -> Dictionary:
	var rows: Array = []
	if journal is Dictionary:
		for value_variant in (journal as Dictionary).values():
			rows.append(value_variant)
	elif journal is Array:
		rows = (journal as Array).duplicate(true)
	else:
		return {
			"valid": false,
			"reason_code": "damage_receipt_journal_not_collection",
		}
	var seen_fingerprints := {}
	var destroyed_by_key := {}
	for receipt_variant in rows:
		if not (receipt_variant is Dictionary):
			return {
				"valid": false,
				"reason_code": "damage_receipt_not_dictionary",
			}
		var receipt := receipt_variant as Dictionary
		if not bool(receipt.get("accepted", false)) or not bool(
			receipt.get("facility_destroyed", false)
		):
			continue
		var fingerprint := str(receipt.get("receipt_fingerprint", ""))
		if fingerprint.is_empty():
			return {
				"valid": false,
				"reason_code": "destroyed_receipt_fingerprint_missing",
			}
		if seen_fingerprints.has(fingerprint):
			continue
		seen_fingerprints[fingerprint] = true
		var region_id := str(receipt.get("region_id", ""))
		if not region_set.has(region_id):
			return {
				"valid": false,
				"reason_code": "destroyed_receipt_region_unknown",
			}
		var facility_type := str(receipt.get("facility_type", ""))
		var industry_id := str(receipt.get("industry_id", ""))
		var max_hp := int(receipt.get("facility_max_hp", 0))
		var revision := int(receipt.get("bridge_revision_after", -1))
		if facility_type.is_empty() or industry_id.is_empty() or max_hp <= 0 or revision < 0:
			return {
				"valid": false,
				"reason_code": "destroyed_receipt_fields_invalid",
			}
		var key := _slot_key(region_id, facility_type, industry_id)
		if destroyed_by_key.has(key):
			var existing := destroyed_by_key.get(key, {}) as Dictionary
			var existing_revision := int(existing.get("bridge_revision_after", -1))
			if revision == existing_revision:
				return {
					"valid": false,
					"reason_code": "destroyed_receipt_revision_ambiguous",
				}
			if revision < existing_revision:
				continue
		destroyed_by_key[key] = receipt.duplicate(true)
	return {
		"valid": true,
		"reason_code": "destroyed_receipt_journal_valid",
		"destroyed_by_key": destroyed_by_key,
	}


static func _slot_map(slots: Array) -> Dictionary:
	var result := {}
	for slot_variant in slots:
		if not (slot_variant is Dictionary):
			return {"valid": false, "slots": {}}
		var slot := slot_variant as Dictionary
		var key := _slot_key(
			str(slot.get("region_id", "")),
			str(slot.get("facility_type", "")),
			str(slot.get("industry_id", ""))
		)
		if result.has(key):
			return {"valid": false, "slots": {}}
		result[key] = slot.duplicate(true)
	return {"valid": true, "slots": result}


static func _region_set(runtime_region_ids: Array) -> Dictionary:
	var result := {}
	for id_variant in runtime_region_ids:
		result[str(id_variant)] = true
	return result


static func _region_metric(
	projection: Dictionary,
	region_id: String,
	field: String
) -> Variant:
	for row_variant in projection.get("regions", []) as Array:
		var row := row_variant as Dictionary
		if str(row.get("region_id", "")) == region_id:
			return row.get(field)
	return null


static func _slot_key(
	region_id: String,
	facility_type: String,
	industry_id: String
) -> String:
	return "%s|%s|%s" % [region_id, facility_type, industry_id]


static func _integrity_basis_points(current_hp: int, max_hp: int) -> int:
	if max_hp <= 0:
		return 0
	return clampi(roundi(float(current_hp) * 10000.0 / float(max_hp)), 0, 10000)


static func _invalid(reason_code: String) -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"contract_id": CONTRACT_ID,
		"status": "invalid",
		"reason_code": reason_code,
		"gameplay_owner_count": 0,
		"gameplay_write_count": 0,
		"regions": [],
		"lifecycle_discontinuities": [],
		"projection_fingerprint": "",
	}


static func _fingerprint_without(value: Dictionary, field: String) -> String:
	var copy := value.duplicate(true)
	copy.erase(field)
	return JSON.stringify(copy, "", true).sha256_text()
