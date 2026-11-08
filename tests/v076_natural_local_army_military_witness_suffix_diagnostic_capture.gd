extends "res://tests/v076_natural_local_army_military_witness_diagnostic_only_capture.gd"

# E-only diagnostic draft. The frozen witness leaf and all original gameplay
# inputs, deadlines, source pins and assertions remain unchanged.
const SF_MARKER := "V076_NATURAL_MILITARY_SUFFIX_END_ONLY_DIAGNOSTIC"
var _sf_captured := false


func _finish() -> void:
	if not _finished and not _sf_captured:
		_sf_captured = true
		var evidence: Dictionary = {
			"schema": "V076MilitarySuffixEndOnlyDiagnosticV1",
			"classification": "DIAGNOSTIC_ONLY",
			"diagnostic_state": "BLOCKED",
			"sampling_scope": "one existing getter call immediately before the original finish",
			"per_frame_getter_calls_added": 0, "authority_writes": 0,
			"input_or_budget_changes": false, "timings_may_nest_do_not_sum": true,
			"wall_msec": Time.get_ticks_msec() - _started_msec,
			"current_gui_intent_id": _fourth_active_gui_intent_id,
			"original_failures": _failures.duplicate(),
			"getter_call_count": 0,
		}
		var input_owner: Node
		if is_instance_valid(_flow):
			input_owner = _flow.get("_v076_private_direct_action_owner") as Node
		if is_instance_valid(input_owner) and is_instance_valid(_runtime) \
				and input_owner.get_parent() == _flow \
				and input_owner.get_script() == load("res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd") \
				and input_owner.get("_facility_damage_intent_owner") == _runtime \
				and bool(input_owner.get("_configured")) \
				and input_owner.has_method("private_damage_plan_performance_snapshot"):
			var sample_value: Variant = input_owner.call("private_damage_plan_performance_snapshot")
			evidence["getter_call_count"] = 1
			if sample_value is Dictionary:
				evidence["diagnostic_state"] = "CAPTURED"
				evidence["native_input_owner_instance_id"] = input_owner.get_instance_id()
				evidence["raw_flat_native_performance"] = (sample_value as Dictionary).duplicate(true)
				evidence["current_submission_identity_not_claimed_by_statistics"] = true
				evidence["statistics_scope"] = "the native getter's retained latest sample, not a new per-intent measurement"
			else:
				evidence["blocker"] = "existing native performance getter returned an unknown shape"
		else:
			evidence["blocker"] = "the actual configured InputOwner binding or existing getter is unavailable"
		var reference: Dictionary = {"classification": "DIAGNOSTIC_ONLY", "diagnostic_state": evidence.get("diagnostic_state"),
			"getter_call_count": evidence.get("getter_call_count"), "per_frame_getter_calls_added": 0}
		if not _capture_root.is_empty() and _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
			var path: String = _capture_root.path_join("military-suffix-end-only-diagnostic.json")
			var expected: String = JSON.stringify(_json_safe(evidence), "\t") + "\n"
			if expected.to_utf8_buffer().size() <= MAX_REPORT_BYTES:
				_write_json_evidence(path, evidence)
				var read: FileAccess = FileAccess.open(path, FileAccess.READ)
				reference["path"] = path
				reference["sha256"] = FileAccess.get_sha256(path).to_upper()
				reference["complete_byte_readback_equal"] = read != null and read.get_as_text() == expected
			else:
				reference["persistence_blocker"] = "diagnostic exceeds the unchanged parent report-byte bound"
		else:
			reference["persistence_blocker"] = "the parent's validated current E evidence root is unavailable"
		_x_recovery["military_suffix_end_only_diagnostic"] = reference
		print("%s|classification=DIAGNOSTIC_ONLY|state=%s|getters=%d" % [SF_MARKER, str(evidence.get("diagnostic_state")), int(evidence.get("getter_call_count"))])
	await super._finish()
