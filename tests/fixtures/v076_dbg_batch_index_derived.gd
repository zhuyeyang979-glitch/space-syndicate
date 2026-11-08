extends "res://scripts/v07_semantic/v07_dbg_deck_core.gd"

var _test_export_calls := 0

func core_authority_snapshot() -> Dictionary:
	_test_export_calls += 1
	var result := super.core_authority_snapshot()
	if not result.is_empty():
		(result["state"] as Dictionary)["batch_index"] = int((result["state"] as Dictionary)["batch_index"]) + 7
	return result
