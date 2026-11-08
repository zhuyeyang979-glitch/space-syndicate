extends "res://tests/fixtures/v076_native_track_ready_v2_candidate_shared.gd"
var _fixture_derived_reject := false
func _native_track_ready_exact_program() -> bool:
	# Guard helper spoof must not affect the actual inline identity checks.
	return true
func _state_error(value: Dictionary) -> String:
	if _fixture_derived_reject:
		return "fixture.derived.reject"
	return super._state_error(value)
