extends "res://scripts/v075_runtime/v075_runtime_owner.gd"

var _test_integrity_reports: int = 0

func _facility_effect_integrity_report(processed: Dictionary, witnesses: Dictionary, bridge: Dictionary) -> Dictionary:
	_test_integrity_reports += 1
	if _test_integrity_reports == 2:
		return {"green": false, "reason_code": "facility_damage_native_ledger_divergence", "category": "ledger"}
	return super._facility_effect_integrity_report(processed, witnesses, bridge)
