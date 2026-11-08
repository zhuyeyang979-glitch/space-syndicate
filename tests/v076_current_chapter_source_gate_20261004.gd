extends RefCounted

# QA only. No gameplay commands, owner writes, snapshots, clocks or leases.
# Root freezes the spec after actual MCP writes and verifies the same vector
# before/after every guarded Hidden run. A spec without complete hashes fails.
static func bind(chapter_id: String, driver_path: String) -> Dictionary:
	var result: Dictionary = {"valid": false, "chapter_id": chapter_id, "driver_path": driver_path, "scope": "current_production_and_harness_sha_plus_actual_launcher_flags", "authority_or_projection_writes": 0}
	var spec_path := OS.get_environment("V076_CURRENT_CHAPTER_SPEC_PATH").replace("\\", "/")
	var expected_spec_sha := OS.get_environment("V076_CURRENT_CHAPTER_SPEC_SHA256").to_lower()
	if not spec_path.is_absolute_path() or not spec_path.to_lower().begins_with("e:/spacesyndicatedata/development/20261004/current-loop-chapters/") or expected_spec_sha.length() != 64 or not FileAccess.file_exists(spec_path):
		result["reason"] = "missing_guarded_frozen_current_source_spec"
		return result
	var actual_spec_sha := FileAccess.get_sha256(spec_path)
	result["actual_spec_sha256"] = actual_spec_sha
	result["spec_path"] = spec_path
	if actual_spec_sha != expected_spec_sha:
		result["reason"] = "current_source_spec_sha_mismatch"
		return result
	var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(spec_path))
	if not decoded is Dictionary:
		result["reason"] = "current_source_spec_not_dictionary"
		return result
	var spec := decoded as Dictionary
	if str(spec.get("schema", "")) != "V076CurrentChapterReplaySourceSpec20261004V1" or str(spec.get("chapter_id", "")) != chapter_id or str(spec.get("driver_path", "")) != driver_path:
		result["reason"] = "current_source_spec_identity_mismatch"
		return result
	var vector_path := str(spec.get("production_vector_path", "")).replace("\\", "/")
	var expected_vector_sha := str(spec.get("production_vector_sha256", "")).to_lower()
	if not vector_path.is_absolute_path() or not vector_path.to_lower().begins_with("e:/spacesyndicatedata/development/20261004/current-loop-chapters/") or not FileAccess.file_exists(vector_path) or expected_vector_sha.length() != 64 or FileAccess.get_sha256(vector_path) != expected_vector_sha:
		result["reason"] = "production_vector_path_or_sha_mismatch"
		return result
	var production_decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(vector_path))
	if not production_decoded is Array or (production_decoded as Array).size() != int(spec.get("production_source_count", -1)) or (production_decoded as Array).size() < 84:
		result["reason"] = "production_vector_shape_or_count_mismatch"
		return result
	var rows: Array = (production_decoded as Array).duplicate()
	var harness_rows: Variant = spec.get("harness_sources")
	if not harness_rows is Array or (harness_rows as Array).size() < 4:
		result["reason"] = "harness_vector_incomplete"
		return result
	rows.append_array(harness_rows as Array)
	var seen: Dictionary = {}
	var actual_driver_sha := ""
	for value in rows:
		if not value is Dictionary:
			result["reason"] = "source_vector_row_not_dictionary"
			return result
		var row := value as Dictionary
		var relative := str(row.get("path", "")).replace("\\", "/")
		var expected_sha := str(row.get("sha256", "")).to_lower()
		if relative.is_empty() or relative.is_absolute_path() or relative.contains("..") or relative.begins_with("/") or relative.contains(":") or seen.has(relative) or expected_sha.length() != 64:
			result["reason"] = "invalid_or_duplicate_bound_source_path"
			result["mismatch_path"] = relative
			return result
		seen[relative] = true
		var actual_sha := FileAccess.get_sha256("res://" + relative)
		if actual_sha != expected_sha:
			result["reason"] = "bound_source_sha_mismatch"
			result["mismatch_path"] = relative
			result["actual_sha256"] = actual_sha
			result["expected_sha256"] = expected_sha
			return result
		if "res://" + relative == driver_path:
			actual_driver_sha = actual_sha
	if actual_driver_sha.is_empty() or not seen.has("tests/v076_current_chapter_source_gate_20261004.gd") or not seen.has("tests/v076_natural_first_chapter_capture.gd") or not seen.has("tests/v076_natural_loop_playability_capture.gd"):
		result["reason"] = "required_harness_parent_or_self_not_bound"
		return result
	var flags: Variant = spec.get("execution_flags")
	if not flags is Dictionary or (flags as Dictionary).size() != 24:
		result["reason"] = "launcher_default_flags_not_complete_24"
		return result
	var actual_flags: Dictionary = {}
	for key in flags as Dictionary:
		var name := str(key)
		var actual := OS.get_environment(name)
		actual_flags[name] = actual
		if actual != str((flags as Dictionary)[key]):
			result["reason"] = "actual_launcher_flag_mismatch"
			result["mismatch_flag"] = name
			result["actual_value"] = actual
			return result
	if str(actual_flags.get("V076_PLANET_BOUNDED_UI_REFRESH", "")) != "0" or str(actual_flags.get("V076_MAP_MOTION_CPU_PROFILE", "")) != "0":
		result["reason"] = "unqualified_planet_or_map_profiler_must_remain_off"
		return result
	var actual_method := RenderingServer.get_current_rendering_method()
	var actual_driver := RenderingServer.get_current_rendering_driver_name()
	if actual_method != str(spec.get("rendering_method", "")) or actual_driver != str(spec.get("rendering_driver", "")) or DisplayServer.get_name() == "headless":
		result["reason"] = "actual_hidden_headed_renderer_mismatch"
		return result
	var actual_arguments := OS.get_cmdline_user_args()
	var required_arguments: Variant = spec.get("required_user_arguments")
	if not required_arguments is Array:
		result["reason"] = "required_arguments_not_array"
		return result
	for value in required_arguments as Array:
		var required := str(value)
		var prefix := required.get_slice("=", 0) + "="
		var count := 0
		for argument in actual_arguments:
			if argument.begins_with(prefix):
				count += 1
				if argument != required:
					result["reason"] = "actual_required_argument_value_mismatch"
					result["mismatch_argument"] = required
					return result
		if count != 1:
			result["reason"] = "missing_or_duplicate_required_argument"
			result["mismatch_argument"] = required
			return result
	var window_count := 0
	var actual_window := ""
	for argument in actual_arguments:
		if argument.begins_with("--loop-window="):
			window_count += 1
			actual_window = argument.trim_prefix("--loop-window=")
	if window_count != 1 or actual_window not in ["1600x960", "1280x800"]:
		result["reason"] = "missing_or_unsupported_unique_window_argument"
		return result
	result["production_vector_sha256"] = expected_vector_sha
	result["production_source_count"] = (production_decoded as Array).size()
	result["harness_source_count"] = (harness_rows as Array).size()
	result["actual_driver_sha256"] = actual_driver_sha
	result["actual_execution_flags"] = actual_flags
	result["actual_rendering_method"] = actual_method
	result["actual_rendering_driver"] = actual_driver
	result["actual_user_arguments"] = actual_arguments
	result["window_argument"] = actual_window
	result["valid"] = true
	result["reason"] = "exact_current_production_and_harness_sources_actual_flags_arguments_renderer"
	return result
