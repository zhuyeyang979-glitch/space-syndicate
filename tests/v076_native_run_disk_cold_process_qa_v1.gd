extends SceneTree

const Driver := preload("res://scripts/v076/save/v076_native_run_disk_cold_qa_driver_v1.gd")
const QUALIFICATION_ROOT := "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/native-save-qualified-cold-20261016T031803Z"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var mode: String = _argument("--cold-mode", "inspect")
	var artifact_root: String = _argument("--cold-artifact-root", "").replace("\\", "/")
	var qualification_path: String = _argument(
		"--cold-qualification-record", QUALIFICATION_ROOT.path_join("QUALIFICATION-APPROVAL-R3.json")
	).replace("\\", "/")
	var writer_report_path: String = _argument("--cold-writer-report", "").replace("\\", "/")
	var writer_process_result_path: String = _argument("--cold-writer-process-result", "").replace("\\", "/")
	var failures: Array[String] = []
	if mode not in ["writer", "reader", "inspect"]:
		failures.append("cold_mode_must_be_writer_reader_or_inspect")
	if not _absolute_e_path(artifact_root):
		failures.append("cold_artifact_root_must_be_absolute_e_path")
	if not _absolute_e_path(qualification_path):
		failures.append("cold_qualification_record_must_be_absolute_e_path")
	if mode == "reader" and writer_report_path.is_empty():
		failures.append("reader_requires_cold_writer_report")
	if not writer_report_path.is_empty() and not _absolute_e_path(writer_report_path):
		failures.append("cold_writer_report_must_be_absolute_e_path")
	if mode == "reader" and writer_process_result_path.is_empty():
		failures.append("reader_requires_cold_writer_process_result")
	if not writer_process_result_path.is_empty() and not _absolute_phase_e_path(writer_process_result_path):
		failures.append("cold_writer_process_result_must_be_absolute_current_phase_e_path")
	if not failures.is_empty():
		await _finish({"status": "FAIL", "mode": mode, "failures": failures}, mode)
		return

	var driver := Driver.new()
	driver.auto_run = false
	driver.mode = mode
	driver.artifact_root = artifact_root
	driver.qualification_record_path = qualification_path
	driver.expected_writer_report_path = writer_report_path
	driver.expected_writer_process_result_path = writer_process_result_path
	root.add_child(driver)
	var report: Dictionary = await driver.run()
	await _finish(report, mode, driver)


func _argument(flag: String, fallback: String) -> String:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	for index in range(arguments.size()):
		var argument: String = arguments[index]
		if argument.begins_with(flag + "="):
			return argument.substr(flag.length() + 1)
		if argument == flag:
			if index + 1 < arguments.size() and not arguments[index + 1].begins_with("--"):
				return arguments[index + 1]
			return ""
	return fallback


func _absolute_e_path(path: String) -> bool:
	if not path.is_absolute_path() or not path.to_lower().begins_with("e:/"):
		return false
	if path.contains("//") or path.substr(3).contains(":"):
		return false
	for segment in path.substr(3).split("/", false):
		if segment in [".", ".."]:
			return false
	return path.length() > 3


func _absolute_phase_e_path(path: String) -> bool:
	return _absolute_e_path(path) and path.to_lower().begins_with(
		QUALIFICATION_ROOT.to_lower() + "/"
	)


func _public_summary(report: Dictionary, mode: String) -> Dictionary:
	var checks: Variant = report.get("checks", [])
	var check_count: int = int(report.get("check_count", 0))
	if not report.has("check_count"):
		if checks is Array:
			check_count = checks.size()
		elif typeof(checks) == TYPE_INT:
			check_count = int(checks)
	var failures: Array[String] = []
	var raw_failures: Variant = report.get("failures", [])
	if raw_failures is Array:
		for raw_failure in raw_failures:
			var failure_code := ""
			if typeof(raw_failure) == TYPE_STRING:
				failure_code = str(raw_failure)
			if (
				not failure_code.is_empty()
				and failure_code.is_valid_identifier()
				and failure_code.length() <= 96
				and not (failure_code.length() == 64 and failure_code.is_valid_hex_number())
			):
				failures.append(failure_code)
			else:
				failures.append("failure_details_retained_in_report")
	elif raw_failures != null:
		failures.append("failure_details_retained_in_report")
	var difference_paths: Array[String] = []
	var comparisons: Variant = report.get("comparisons", [])
	var comparison_rows: Array = []
	if comparisons is Array:
		comparison_rows = comparisons as Array
	elif comparisons is Dictionary:
		comparison_rows.append(comparisons as Dictionary)
	for row_value in comparison_rows:
		if not (row_value is Dictionary):
			continue
		var row: Dictionary = row_value as Dictionary
		var raw_differences: Variant = row.get("differences", [])
		if not (raw_differences is Array):
			continue
		var differences: Array = raw_differences as Array
		for difference_value in differences:
			if not (difference_value is Dictionary):
				continue
			var difference: Dictionary = difference_value as Dictionary
			var path_value: Variant = difference.get("path", "")
			if typeof(path_value) == TYPE_STRING:
				var path: String = str(path_value)
				if not path.is_empty() and not difference_paths.has(path):
					difference_paths.append(path)
	return {
		"schema": str(report.get("schema", "V076NativeDiskColdQASummaryV1")),
		"status": str(report.get("status", "FAIL")),
		"mode": mode,
		"pid": OS.get_process_id(),
		"check_count": check_count,
		"report_path": str(report.get("report_path", "")),
		"failures": failures,
		"difference_paths": difference_paths,
	}


func _finish(report: Dictionary, mode: String, driver: Node = null) -> void:
	var status: String = str(report.get("status", "FAIL"))
	print("NATIVE_DISK_COLD_QA|status=%s|mode=%s" % [status, mode])
	print(JSON.stringify(_public_summary(report, mode)))
	if is_instance_valid(driver):
		driver.queue_free()
	await process_frame
	await process_frame
	quit(0 if status == "PASS" else 1)
