extends "res://tests/fixtures/v076_central_same_apply_widget_candidate.gd"

var _derived_sanitize_count: int = 0

func _sanitize_state(data: Dictionary) -> Dictionary:
	_derived_sanitize_count += 1
	return super._sanitize_state(data)