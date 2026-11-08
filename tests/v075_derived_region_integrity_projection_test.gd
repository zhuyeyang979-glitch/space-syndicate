extends SceneTree

const IntegrityProjection := preload(
	"res://scripts/v075/region/v075_derived_region_integrity_projection_v1.gd"
)

const REGION := "region.alpha"

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_contract_and_purity()
	_test_mixed_rank_projection()
	_test_overkill_recomputed_from_committed_state()
	_test_duplicate_receipt_is_idempotent()
	_test_rebuild_replaces_tombstone()
	_test_build_boundary()
	_test_upgrade_boundary()
	_test_repair_boundary()
	_test_empty_and_incomplete_history()
	_test_destroyed_facility_live_retained_difference()
	_test_multiple_destroyed_generations()
	_finish()


func _test_contract_and_purity() -> void:
	var contract := IntegrityProjection.contract_report()
	_expect(
		int(contract.get("gameplay_owner_count", -1)) == 0
			and int(contract.get("gameplay_write_count", -1)) == 0
			and int(contract.get("main_connection_count", -1)) == 0
			and int(contract.get("gdp_connection_count", -1)) == 1
			and int(contract.get("ui_connection_count", -1)) == 1
			and bool(contract.get("production_approved", false)),
		"approved projection keeps zero authority and declares its GDP/UI consumers"
	)
	_expect(
		contract.get("max_hp_by_rank") == {1: 4, 2: 8, 3: 12, 4: 16},
		"candidate reads the frozen facility combat HP profile"
	)


func _test_mixed_rank_projection() -> void:
	var slots := [
		_slot("factory", "life", 1, 2),
		_slot("market", "commerce", 4, 2),
	]
	var before := slots.duplicate(true)
	var result := IntegrityProjection.project(slots, {}, [REGION], true)
	var row := _region(result)
	_expect(slots == before, "projection does not mutate facility authority input")
	_expect(
		str(result.get("status", "")) == "ready"
			and int(row.get("live_current_hp", -1)) == 16
			and int(row.get("live_max_hp", -1)) == 20
			and int(row.get("live_integrity_basis_points", -1)) == 8000
			and int(row.get("retained_integrity_basis_points", -1)) == 8000,
		"rank I plus rank IV damage is summed as 16 of 20"
	)


func _test_overkill_recomputed_from_committed_state() -> void:
	var receipt := _destroyed_receipt("factory", "life", 4, 9, 3, "overkill")
	var result := IntegrityProjection.project(
		[_empty_slot("factory", "life")],
		{"intent.overkill": receipt},
		[REGION],
		true
	)
	var row := _region(result)
	_expect(
		str(row.get("live_status", "")) == "empty"
			and row.get("live_integrity_basis_points") == null
			and int(row.get("retained_current_hp", -1)) == 0
			and int(row.get("retained_max_hp", -1)) == 4
			and int(row.get("retained_integrity_basis_points", -1)) == 0,
		"overkill request 9 is recomputed from the committed empty slot and 4 max HP tombstone"
	)


func _test_duplicate_receipt_is_idempotent() -> void:
	var receipt := _destroyed_receipt("factory", "life", 4, 9, 3, "same")
	var result := IntegrityProjection.project(
		[_empty_slot("factory", "life")],
		[receipt, receipt.duplicate(true)],
		[REGION],
		true
	)
	var row := _region(result)
	_expect(
		int(row.get("retained_max_hp", -1)) == 4
			and int(row.get("retained_destroyed_slot_count", -1)) == 1,
		"replayed receipt fingerprint contributes one tombstone"
	)


func _test_rebuild_replaces_tombstone() -> void:
	var receipt := _destroyed_receipt("factory", "life", 4, 4, 3, "old")
	var before_slots := [_empty_slot("factory", "life")]
	var after_slots := [_slot("factory", "life", 1, 0)]
	var result := IntegrityProjection.project_transition(
		before_slots,
		[receipt],
		after_slots,
		[receipt],
		[REGION],
		true
	)
	var row := _region(result)
	_expect(
		int(row.get("retained_current_hp", -1)) == 4
			and int(row.get("retained_max_hp", -1)) == 4
			and int(row.get("retained_destroyed_slot_count", -1)) == 0
			and _has_discontinuity(result, "rebuild_replaced_destroyed_contribution"),
		"current occupied rebuild replaces the old slot tombstone without a second HP pool"
	)


func _test_build_boundary() -> void:
	var before_slots := [
		_slot("market", "commerce", 4, 8),
		_empty_slot("factory", "life"),
	]
	var after_slots := [
		_slot("market", "commerce", 4, 8),
		_slot("factory", "life", 1, 0),
	]
	var before := IntegrityProjection.project(before_slots, {}, [REGION], true)
	var after := IntegrityProjection.project_transition(
		before_slots, {}, after_slots, {}, [REGION], true
	)
	_expect(
		int(_region(before).get("live_integrity_basis_points", -1)) == 5000
			and int(_region(after).get("live_integrity_basis_points", -1)) == 6000
			and _has_discontinuity(after, "build_increased_integrity"),
		"new full rank I changes 8/16 to 12/20 and is reported, not hidden"
	)


func _test_upgrade_boundary() -> void:
	var before_slots := [_slot("factory", "life", 1, 2)]
	var after_slots := [_slot("factory", "life", 2, 2)]
	var before := IntegrityProjection.project(before_slots, {}, [REGION], true)
	var after := IntegrityProjection.project_transition(
		before_slots, {}, after_slots, {}, [REGION], true
	)
	_expect(
		int(_region(before).get("live_integrity_basis_points", -1)) == 5000
			and int(_region(after).get("live_integrity_basis_points", -1)) == 7500
			and _has_discontinuity(after, "upgrade_increased_max_and_current"),
		"rank upgrade keeps damage points and exposes the 50 to 75 percent jump"
	)


func _test_repair_boundary() -> void:
	var before_slots := [_slot("market", "commerce", 4, 8)]
	var after_slots := [_slot("market", "commerce", 4, 4)]
	var after := IntegrityProjection.project_transition(
		before_slots, {}, after_slots, {}, [REGION], true
	)
	_expect(
		int(_region(after).get("live_current_hp", -1)) == 12
			and int(_region(after).get("live_integrity_basis_points", -1)) == 7500
			and _has_discontinuity(after, "repair_increased_integrity"),
		"existing repair result changes 8/16 to 12/16 without a second repair command"
	)


func _test_empty_and_incomplete_history() -> void:
	var empty := [_empty_slot("factory", "life")]
	var known := IntegrityProjection.project(empty, {}, [REGION], true)
	var unknown := IntegrityProjection.project(empty, {}, [REGION], false)
	var known_row := _region(known)
	var unknown_row := _region(unknown)
	_expect(
		str(known_row.get("retained_status", "")) == "empty"
			and known_row.get("retained_integrity_basis_points") == null,
		"complete empty region is empty with no fabricated percentage"
	)
	_expect(
		str(unknown_row.get("retained_status", "")) == "unknown"
			and str(unknown_row.get("retained_reason_code", ""))
				== "history_journal_incomplete"
			and unknown_row.get("retained_current_hp") == null
			and unknown_row.get("retained_max_hp") == null,
		"incomplete journal plus empty slot is unknown rather than silently full"
	)


func _test_destroyed_facility_live_retained_difference() -> void:
	var before_slots := [
		_slot("factory", "life", 1, 3),
		_slot("market", "commerce", 4, 0),
	]
	var after_slots := [
		_empty_slot("factory", "life"),
		_slot("market", "commerce", 4, 0),
	]
	var receipt := _destroyed_receipt("factory", "life", 4, 1, 7, "destroy")
	var before := IntegrityProjection.project(before_slots, {}, [REGION], true)
	var after := IntegrityProjection.project_transition(
		before_slots, {}, after_slots, [receipt], [REGION], true
	)
	var after_row := _region(after)
	_expect(
		int(_region(before).get("live_integrity_basis_points", -1)) == 8500
			and int(after_row.get("live_integrity_basis_points", -1)) == 10000
			and int(after_row.get("retained_integrity_basis_points", -1)) == 8000
			and _has_discontinuity(after, "destroyed_contribution_retained"),
		"destruction exposes live hidden healing while retained falls from 85 to 80 percent"
	)


func _test_multiple_destroyed_generations() -> void:
	var old_receipt := _destroyed_receipt("factory", "life", 4, 4, 2, "gen1")
	var new_receipt := _destroyed_receipt("factory", "life", 8, 8, 9, "gen2")
	var destroyed := IntegrityProjection.project(
		[_empty_slot("factory", "life")],
		[new_receipt, old_receipt],
		[REGION],
		true
	)
	_expect(
		int(_region(destroyed).get("retained_max_hp", -1)) == 8,
		"highest bridge revision supplies the latest destroyed slot generation"
	)
	var occupied := IntegrityProjection.project(
		[_slot("factory", "life", 1, 0)],
		[new_receipt, old_receipt],
		[REGION],
		true
	)
	_expect(
		int(_region(occupied).get("retained_max_hp", -1)) == 4
			and int(_region(occupied).get("retained_destroyed_slot_count", -1)) == 0,
		"current occupied generation supersedes all older tombstones"
	)


func _slot(
	facility_type: String,
	industry_id: String,
	rank: int,
	damage_points: int
) -> Dictionary:
	return {
		"region_id": REGION,
		"facility_type": facility_type,
		"industry_id": industry_id,
		"occupancy": "occupied",
		"rank": rank,
		"damage_points": damage_points,
		"facility_id": "facility.%s.%s" % [facility_type, industry_id],
	}


func _empty_slot(facility_type: String, industry_id: String) -> Dictionary:
	return {
		"region_id": REGION,
		"facility_type": facility_type,
		"industry_id": industry_id,
		"occupancy": "empty",
	}


func _destroyed_receipt(
	facility_type: String,
	industry_id: String,
	max_hp: int,
	applied_damage: int,
	bridge_revision: int,
	suffix: String
) -> Dictionary:
	return {
		"accepted": true,
		"facility_destroyed": true,
		"region_id": REGION,
		"facility_type": facility_type,
		"industry_id": industry_id,
		"facility_max_hp": max_hp,
		"applied_damage": applied_damage,
		"bridge_revision_after": bridge_revision,
		"receipt_fingerprint": ("receipt.%s" % suffix).sha256_text(),
	}


func _region(projection: Dictionary) -> Dictionary:
	for row_variant in projection.get("regions", []) as Array:
		var row := row_variant as Dictionary
		if str(row.get("region_id", "")) == REGION:
			return row
	return {}


func _has_discontinuity(projection: Dictionary, kind: String) -> bool:
	for item_variant in projection.get("lifecycle_discontinuities", []) as Array:
		if str((item_variant as Dictionary).get("kind", "")) == kind:
			return true
	return false


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		return
	_failures.append(message)
	push_error("V075_DERIVED_REGION_INTEGRITY_PROJECTION_TEST_FAIL|%s" % message)


func _finish() -> void:
	var status := "PASS" if _failures.is_empty() else "FAIL"
	print(
		"V075_DERIVED_REGION_INTEGRITY_PROJECTION_TEST|status=%s|checks=%d|failures=%d"
		% [status, _checks, _failures.size()]
	)
	quit(0 if _failures.is_empty() else 1)
