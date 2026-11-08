extends SceneTree

const BatchCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const FacilityCore := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Reference := preload("res://tests/support/v075_facility_projection_reference.gd")
const WARM_PAIRS := 2
const MEASURED_PAIRS := 5

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var input_path := OS.get_environment("V075_FACILITY_PERF_INPUT")
	var input := FileAccess.open(input_path, FileAccess.READ)
	if input == null:
		printerr("V075_FACILITY_PERF_INPUT must name a captured native PublicAction Batch state")
		quit(1)
		return
	var data_variant: Variant = input.get_var(false)
	input.close()
	if not data_variant is Dictionary:
		printerr("Captured facility input is not a Dictionary")
		quit(1)
		return
	var data := data_variant as Dictionary
	if str(data.get("evidence_class", "")) != "CAPTURED_NATURAL_MAIN_PUBLIC_ACTION_BATCH_PERFORMANCE_INPUT":
		printerr("Captured facility input has no natural Main provenance")
		quit(1)
		return
	var state := data.get("public_action_batch_state", {}) as Dictionary
	var viewer := str(data.get("viewer_id", ""))
	if state.is_empty() or viewer.is_empty() or not bool(BatchCore.validation_report(state).get("valid", false)):
		printerr("Captured PublicAction Batch state fails its unchanged full validation")
		quit(1)
		return
	if not (state.get("player_ids", []) as Array).has(viewer):
		printerr("Captured viewer is not a valid participant")
		quit(1)
		return
	var before_bytes := var_to_bytes(state)
	var substate := state.get("facility_substate", {}) as Dictionary
	# Each candidate call below repeats full parent validation. No validator
	# result is cached across calls, and the native state is never modified.
	for _warm in range(WARM_PAIRS):
		var reference := Reference.player_projection(state, viewer)
		var candidate := BatchCore.player_projection(state, viewer)
		if reference != candidate or var_to_bytes(reference) != var_to_bytes(candidate):
			_failures.append("Warm pair changed the unchanged sealed viewer DTO")
	var rows: Array[Dictionary] = []
	var reference_total_usec := 0
	var candidate_total_usec := 0
	var full_validation_total_usec := 0
	var facility_validation_total_usec := 0
	for pair_index in range(MEASURED_PAIRS):
		var reference_started_usec := Time.get_ticks_usec()
		var reference := Reference.player_projection(state, viewer)
		var reference_usec := Time.get_ticks_usec() - reference_started_usec
		var candidate_started_usec := Time.get_ticks_usec()
		var candidate := BatchCore.player_projection(state, viewer)
		var candidate_usec := Time.get_ticks_usec() - candidate_started_usec
		# Supporting measurements are outside both paired projection timers.
		var full_started_usec := Time.get_ticks_usec()
		var full_report := BatchCore.validation_report(state)
		var full_usec := Time.get_ticks_usec() - full_started_usec
		var facility_started_usec := Time.get_ticks_usec()
		var facility_report := FacilityCore.validation_report(substate)
		var facility_usec := Time.get_ticks_usec() - facility_started_usec
		var dictionary_equal := reference == candidate
		var bytes_equal := var_to_bytes(reference) == var_to_bytes(candidate)
		var state_equal := before_bytes == var_to_bytes(state)
		if reference.is_empty() or candidate.is_empty():
			_failures.append("Pair %d returned an empty valid viewer projection" % pair_index)
		if not dictionary_equal or not bytes_equal:
			_failures.append("Pair %d changed the sealed viewer DTO" % pair_index)
		if not state_equal:
			_failures.append("Pair %d mutated the captured authority state" % pair_index)
		if not bool(full_report.get("valid", false)) or not bool(facility_report.get("valid", false)):
			_failures.append("Pair %d failed unchanged full validators" % pair_index)
		rows.append({
			"pair": pair_index + 1,
			"reference_usec": reference_usec,
			"candidate_usec": candidate_usec,
			"full_parent_validation_usec": full_usec,
			"facility_validation_usec": facility_usec,
			"dictionary_equal": dictionary_equal,
			"sealed_dto_bytes_equal": bytes_equal,
			"authority_state_bytes_unchanged": state_equal,
			"reference_projection_native_sha256": _native_sha(reference),
			"candidate_projection_native_sha256": _native_sha(candidate),
		})
		reference_total_usec += reference_usec
		candidate_total_usec += candidate_usec
		full_validation_total_usec += full_usec
		facility_validation_total_usec += facility_usec
	var report := {
		"schema": "V075CapturedFacilityProjectionValidationPerformanceBenchV1",
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"evidence_class": "ISOLATED_READ_ONLY_CAPTURED_PUBLIC_ACTION_BATCH_PROJECTION_COMPARISON",
		"natural_gameplay": false,
		"scope": "Same captured native input, full validation every invocation; reference repeats child validation, candidate reuses it only within the synchronous parent call. No Main, Owner, Flow, UI, commands, or world-time simulation.",
		"input_path": input_path,
		"input_sha256": FileAccess.get_sha256(input_path),
		"viewer_id": viewer,
		"batch_id": str(state.get("batch_id", "")),
		"status_at_capture": str(state.get("status", "")),
		"authority_state_fingerprint": str(state.get("state_fingerprint", "")),
		"authority_state_native_sha256": before_bytes.hex_encode().sha256_text(),
		"authority_state_bytes_unchanged": before_bytes == var_to_bytes(state),
		"authority_queue_count": (state.get("authority_queue", []) as Array).size(),
		"facility_slot_count": (substate.get("facility_slots", {}) as Dictionary).size(),
		"warm_pairs": WARM_PAIRS,
		"measured_pairs": MEASURED_PAIRS,
		"reference_total_usec": reference_total_usec,
		"candidate_total_usec": candidate_total_usec,
		"reference_mean_usec": float(reference_total_usec) / MEASURED_PAIRS,
		"candidate_mean_usec": float(candidate_total_usec) / MEASURED_PAIRS,
		"full_parent_validation_mean_usec": float(full_validation_total_usec) / MEASURED_PAIRS,
		"facility_validation_mean_usec": float(facility_validation_total_usec) / MEASURED_PAIRS,
		"timing_note": "Paired synchronous projection calls only. Supporting full-parent and child validation measurements are independent inclusive calls, not additive pipeline components. Native byte witnesses are comparison witnesses, not replacements for Core canonical hashes.",
		"public_action_core_sha256": FileAccess.get_sha256("res://scripts/v075/runtime/v075_public_action_batch_core.gd"),
		"facility_core_sha256": FileAccess.get_sha256("res://scripts/v074/facility/v074_facility_runtime_core.gd"),
		"pairs": rows,
		"failures": _failures,
	}
	var report_path := OS.get_environment("V075_FACILITY_PERF_REPORT")
	if not report_path.is_empty():
		var output := FileAccess.open(report_path, FileAccess.WRITE)
		if output == null:
			printerr("Cannot write facility performance report: %s" % report_path)
			quit(1)
			return
		output.store_string(JSON.stringify(report, "\t"))
		output.close()
	for failure in _failures:
		printerr(failure)
	print("V075CapturedFacilityProjectionValidationPerformanceBench %s reference_mean_usec=%.1f candidate_mean_usec=%.1f pairs=%d" % [report.get("status"), report.get("reference_mean_usec"), report.get("candidate_mean_usec"), MEASURED_PAIRS])
	quit(0 if _failures.is_empty() else 1)


func _native_sha(value: Dictionary) -> String:
	return var_to_bytes(value).hex_encode().sha256_text()
