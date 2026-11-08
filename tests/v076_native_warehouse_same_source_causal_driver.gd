extends SceneTree

## Guarded test entry ONLY. Detached model, not an independent gameplay demo.
## Root must invoke via invoke_local_development.ps1 with E-only outputs.
const PAIR = preload("res://tests/v076_native_warehouse_same_source_causal_candidate.gd")
const MAX_INPUT_BYTES := 8388608
const MAX_MANIFEST_BYTES := 1048576
const REQUIRED := [
	"tests/v076_native_warehouse_same_source_causal_candidate.gd",
	"scripts/v076/economy/v076_native_commodity_save_section_candidate.gd",
	"scripts/v076/economy/v076_commodity_runtime_core.gd",
	"scripts/v076/economy/v076_commodity_runtime_config.gd",
	"scripts/v076/economy/v076_commodity_inventory_transaction.gd",
	"scripts/v076/economy/v076_commodity_native_source_adapter.gd",
	"scripts/v076/economy/v076_commodity_wire.gd",
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args: Dictionary = _arguments()
	var root: String = str(args.get("warehouse-pair-report-root", "")).replace("\\", "/").trim_suffix("/")
	if not _e_path(root):
		printerr("PAIR_FAIL report root must explicitly be E:/SpaceSyndicateData/development or evidence")
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(root) != OK:
		printerr("PAIR_FAIL E report root cannot create")
		quit(2)
		return
	var report_path: String = root.path_join("native-warehouse-same-source-causal.json")
	if FileAccess.file_exists(report_path):
		printerr("PAIR_FAIL fresh report file required; existing evidence preserved")
		quit(2)
		return
	var gate: Dictionary = _source_gate(args)
	var report: Dictionary = {}
	if gate.get("accepted") != true:
		report = {"accepted": false, "reason_code": "current_source_closure_gate_failed", "model_only": true}
	else:
		var path: String = str(args.get("warehouse-pair-input-path", "")).replace("\\", "/")
		var sha: String = str(args.get("warehouse-pair-input-sha256", "")).to_upper()
		if not _e_path(path) or not _sha(sha) or not FileAccess.file_exists(path) or FileAccess.get_sha256(path).to_upper() != sha:
			report = {"accepted": false, "reason_code": "explicit_real_input_path_digest_rejected", "model_only": true}
		else:
			var file := FileAccess.open(path, FileAccess.READ)
			if file == null:
				report = {"accepted": false, "reason_code": "real_input_open_failed", "model_only": true}
			elif file.get_length() <= 0 or file.get_length() > MAX_INPUT_BYTES:
				report = {"accepted": false, "reason_code": "real_input_size_limit", "model_only": true}
				file.close()
			else:
				var length: int = file.get_length()
				var bytes: PackedByteArray = file.get_buffer(length)
				file.close()
				# bytes_to_var does not deserialize objects (no with_objects API).
				var payload: Variant = bytes_to_var(bytes)
				if bytes.size() != length or typeof(payload) != TYPE_DICTIONARY:
					report = {"accepted": false, "reason_code": "real_input_not_bounded_dictionary", "model_only": true}
				else:
					var ticks_a: int = int(args.get("warehouse-pair-phase-a-ticks", "500"))
					var ticks_b: int = int(args.get("warehouse-pair-phase-b-ticks", "500"))
					var model = PAIR.new()
					report = model.run_pair(payload, ticks_a, ticks_b)
					report["input_file_sha256"] = sha
					report["input_file_bytes"] = length
	report["source_gate"] = gate
	report["standalone_engine_run_is_model_only"] = true
	report["FPS_or_visual_validation"] = false
	var output := FileAccess.open(report_path, FileAccess.WRITE)
	if output == null:
		printerr("PAIR_FAIL E report write failed")
		quit(2)
		return
	output.store_string(JSON.stringify(report, "\t"))
	output.close()
	var accepted: bool = report.get("accepted") == true
	print("NATIVE_PAIR_MODEL ", "PASS" if accepted else "FAIL", " reason=", str(report.get("reason_code")), " checks=", str(report.get("check_count", 0)), " report_sha256=", FileAccess.get_sha256(report_path))
	quit(0 if accepted else 1)

func _arguments() -> Dictionary:
	var result: Dictionary = {}
	for value: String in OS.get_cmdline_user_args():
		if value.begins_with("--") and value.contains("="):
			var split: int = value.find("=")
			result[value.substr(2, split - 2)] = value.substr(split + 1)
	return result

func _source_gate(args: Dictionary) -> Dictionary:
	var path: String = str(args.get("warehouse-pair-source-manifest-path", "")).replace("\\", "/")
	var expected: String = str(args.get("warehouse-pair-source-manifest-sha256", "")).to_upper()
	if not _e_path(path) or not _sha(expected) or not FileAccess.file_exists(path) or FileAccess.get_sha256(path).to_upper() != expected:
		return {"accepted": false, "reason_code": "manifest_explicit_E_path_digest_required"}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"accepted": false, "reason_code": "manifest_open_failed"}
	var size: int = file.get_length()
	file.close()
	if size <= 0 or size > MAX_MANIFEST_BYTES:
		return {"accepted": false, "reason_code": "manifest_bounded_size_failed"}
	var rows: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(rows) != TYPE_ARRAY or rows.is_empty() or rows.size() > 1000:
		return {"accepted": false, "reason_code": "manifest_array_shape_failed"}
	var seen: Dictionary = {}
	var errors: Array = []
	for value in rows:
		if typeof(value) != TYPE_DICTIONARY:
			return {"accepted": false, "reason_code": "manifest_row_shape_failed"}
		var row: Dictionary = value
		var resource: String = str(row.get("path", "")).replace("\\", "/")
		var digest: String = str(row.get("sha256", "")).to_upper()
		if resource.is_empty() or resource.begins_with("/") or resource.contains(":") or resource.contains("..") or seen.has(resource) or not _sha(digest):
			return {"accepted": false, "reason_code": "manifest_relative_identity_or_digest_failed"}
		seen[resource] = true
		var actual: String = FileAccess.get_sha256("res://" + resource).to_upper()
		if actual != digest:
			errors.append({"path": resource, "expected": digest, "actual": actual})
	var own_path: String = str(get_script().resource_path).trim_prefix("res://")
	for resource: String in REQUIRED + [own_path]:
		if not seen.has(resource):
			errors.append({"path": resource, "reason": "required_current_dependency_missing"})
	return {"accepted": errors.is_empty(), "manifest_sha256": expected, "source_count": rows.size(), "mismatches": errors, "old134_PASS_inherited": false}

func _e_path(path: String) -> bool:
	var normalized: String = path.replace("\\", "/").to_lower()
	return path.is_absolute_path() and not normalized.contains("..") and (normalized.begins_with("e:/spacesyndicatedata/development/") or normalized.begins_with("e:/spacesyndicatedata/evidence/"))

func _sha(value: String) -> bool:
	if value.length() != 64:
		return false
	for index in range(value.length()):
		if value.substr(index, 1) not in "0123456789ABCDEF":
			return false
	return true