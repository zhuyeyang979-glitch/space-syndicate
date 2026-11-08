extends "res://tests/v076_natural_local_army_military_witness_suffix_diagnostic_capture.gd"

# Only report persistence differs from the frozen real-gameplay parent.
# Its input dispatches, deadlines, objectives, recovery checks and cleanup remain.
const BE_PARENTS := {
	"tests/v076_natural_local_army_window_recovery_capture.gd": "CFDD452F45DD6F7E42DBF3AF4D63CC6F3EEA523774C95D2868E0EA3D6FA4B38B",
	"tests/v076_natural_local_army_initial_pause_ready_capture.gd": "1295130B50FFE86ED2B3F78C07F266F766FA65880770C65A9800A268D1CBB9EC",
	"tests/v076_natural_local_army_military_witness_diagnostic_only_capture.gd": "09C89CDD7EE16A5220C50FC97BE3DEA872F460E0851A32F97A0527B11D02BAD6",
	"tests/v076_natural_local_army_military_witness_suffix_diagnostic_capture.gd": "5F158BDB16322AD4049DAB364DD3A588272301EB849B026F419734E7C38362BF",
}

func _run() -> void:
	for path: String in BE_PARENTS:
		if FileAccess.get_sha256("res://" + path).to_upper() != str(BE_PARENTS[path]):
			_fail("bounded exporter requires unchanged frozen gameplay parent: " + path)
			await _finish()
			return
	await super._run()

func _fourth_auxiliary_chunk_document(key: String, total: int, offset: int, index: int, items: Array) -> Dictionary:
	var document := super._fourth_auxiliary_chunk_document(key, total, offset, index, items)
	document["source_manifest_schema"] = "V076NaturalLocalArmyWindowBoundedRecoveryV2"
	return document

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
	if _finished:
		return
	if _chapter_status != "PASS" and _failures.is_empty():
		_fail("required local mission/window/recovery closure incomplete")
	_finished = true
	if process_frame.is_connected(_x_on_frame):
		process_frame.disconnect(_x_on_frame)
	for path: String in _x_sources:
		if FileAccess.get_sha256("res://" + path).to_upper() != str(_x_sources[path]):
			_fail("selected source changed: " + path)
	var report := {"schema": "V076NaturalLocalArmyWindowRecoveryV1", "status": "PASS" if _failures.is_empty() else "FAIL",
		"main_scene": MAIN_SCENE, "actual_driver_sha256": FileAccess.get_sha256("res://tests/v076_natural_local_army_window_recovery_capture.gd"),
		"actual_source_bindings": _x_sources, "actual_default_flags": X_FLAGS, "window": _chapter_visual_size,
		"scope": "one real local paid mission, real window controls, same-world public action",
		"wall_limit_seconds": 600, "phase_limit_seconds": 90, "growth_batch_limit": 12, "nonempty_batch_limit_total": 13,
		"actual_nonempty_batches": _fourth_batch_count, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec,
		"natural_gameplay": true, "fixture_progress": 0, "direct_gameplay_commands": 0, "authority_writes": 0,
		"checks": _chapter_checks, "passed_checks": _chapter_passed_checks, "actual_full_native_completions": _fourth_completions,
		"native_source_proofs": _fourth_source_evidence, "actual_owner_private_lifecycle": _fourth_lifecycle,
		"private_acknowledgements": _fourth_private_acks, "episode": _x_episode, "view_operations": _x_view_rows,
		"all_normal_pointer_rows": _input_trace, "all_embedded_pointer_rows": _fourth_modal_pointer, "reopen_keyboard_rows": _x_keys,
		"same_world_recovery": _x_recovery, "private_wait_measurements": _fourth_private_waits,
		"automatic_focus_observations": _x_focus_rows, "actual_focus_cue_count": _x_focus_cue_count,
		"focus_rows_omitted": _x_focus_omitted, "protected_manual_popup_cue_count": _x_protected_cue_count,
		"natural_auto_focus_overlap_covered": _x_protected_cue_count > 0,
		"actual_stills": _x_stills, "runtime_faults": _fourth_runtime_faults, "failures": _failures,
		"second_military_goal_executed": false, "os_focus_acceptance": false, "fluency_acceptance": false, "human_fun_proven": false}
	report["schema"] = "V076NaturalLocalArmyWindowBoundedRecoveryV2"
	report["actual_driver_sha256"] = FileAccess.get_sha256(get_script().resource_path)
	report["frozen_gameplay_driver_sha256"] = BE_PARENTS["tests/v076_natural_local_army_window_recovery_capture.gd"]
	report["actual_experimental_flags"] = {"V076_SCREEN_PROJECTION_STEPS": OS.get_environment("V076_SCREEN_PROJECTION_STEPS"),
		"V076_MILITARY_CLAIM_SCOPED_WITHDRAWAL": OS.get_environment("V076_MILITARY_CLAIM_SCOPED_WITHDRAWAL")}
	report["bounded_export"] = {"report_only": true, "source_arrays_mutated": false,
		"gameplay_inputs_or_assertions_changed": false, "each_file_max_bytes": MAX_REPORT_BYTES,
		"total_auxiliary_file_limit": 64, "rows_omitted": 0, "paged_fields": []}
	var text := JSON.stringify(_json_safe(report)) + "\n"
	# Replace report fields only. Every original runtime/input array remains intact.
	# Existing paginator fails closed on oversized rows or incomplete readback.
	for field: String in ["all_normal_pointer_rows", "actual_owner_private_lifecycle",
			"private_acknowledgements", "all_embedded_pointer_rows", "native_source_proofs",
			"automatic_focus_observations", "private_wait_measurements", "view_operations",
			"reopen_keyboard_rows", "runtime_faults"]:
		if text.to_utf8_buffer().size() <= MAX_REPORT_BYTES:
			break
		var source_value: Variant = report.get(field)
		if not source_value is Array:
			_fail("bounded recovery export field is not an Array: " + field)
			break
		var reference := _fourth_write_auxiliary_array(field, source_value as Array)
		if not bool(reference.get("accepted", false)):
			_fail("complete bounded recovery persistence failed: " + field + ": " + str(reference.get("reason")))
			break
		report[field] = reference
		((report["bounded_export"] as Dictionary)["paged_fields"] as Array).append(field)
		text = JSON.stringify(_json_safe(report)) + "\n"
	report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	report["failures"] = _failures
	text = JSON.stringify(_json_safe(report)) + "\n"
	if text.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		_fail("bounded recovery main still exceeds 192KiB; no oversized file written")
	elif _capture_root.is_empty():
		_fail("bounded recovery manifest has no validated capture root")
	elif FileAccess.file_exists(_capture_root.path_join("manifest.json")) \
			or DirAccess.dir_exists_absolute(_capture_root.path_join("manifest.json")):
		_fail("bounded recovery refuses to overwrite an existing manifest")
	else:
		var output_path := _capture_root.path_join("manifest.json")
		var output := FileAccess.open(output_path, FileAccess.WRITE)
		if output == null:
			_fail("bounded recovery manifest write unavailable")
		else:
			output.store_string(text)
			output.flush()
			var write_error := output.get_error()
			output.close()
			var read := FileAccess.open(output_path, FileAccess.READ)
			if write_error != OK or read == null:
				_fail("bounded recovery manifest persistence failed")
			else:
				var actual_bytes := read.get_length()
				var actual_text := read.get_as_text()
				read.close()
				if actual_bytes != text.to_utf8_buffer().size() or actual_bytes > MAX_REPORT_BYTES \
						or actual_text != text or FileAccess.get_sha256(output_path) != text.sha256_text():
					_fail("complete-byte bounded manifest readback differs")
	print("%s|status=%s|checks=%d|passed=%d|native=%d|finish=%d" % [X_MARKER, "PASS" if _failures.is_empty() else "FAIL", _chapter_checks, _chapter_passed_checks, _fourth_completions.size(), _x_finish_count])
	if is_instance_valid(_application):
		current_scene = null
		_application.queue_free()
		await _frames(4)
	quit(0 if _failures.is_empty() else 1)
