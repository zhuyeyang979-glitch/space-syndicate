extends SceneTree

# Focused construction comparison only. It reads actual captured rows and runs
# isolated exact method bodies; it does not start Main, change authority, or
# claim that Main's long frames have been solved.
const ARTIFACT_ROOT := "E:/SpaceSyndicateData/development/20261002/ai-observation-scope/event-projection-400"
const BASELINE_SHA := "BEAC66D61EBE6210BB966EC2DDC63C0BA09274B6D9C313C254B836B8309AB237"
const CANDIDATE_SHA := "4F558407CF116F46DD7D64431BC2FD80C8E47A8219E16EC62AF878E3ADA0A937"
const DEFAULT_INPUT := "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/combat-animation-20260930/natural-mission-bound-withdraw-390/manifest.json"
var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, reason: String) -> void:
	if not condition:
		_failures.append(reason)

func _method(source: String) -> String:
	var start: int = source.find("func _ai_public_action_feed_entry(")
	if start < 0:
		return ""
	var end: int = source.find("\nfunc ", start + 1)
	return source.substr(start, end - start) if end >= 0 else source.substr(start)

func _instance(method_body: String) -> RefCounted:
	var script := GDScript.new()
	script.source_code = "extends RefCounted\n\n" + method_body
	if script.reload() != OK:
		_failures.append("isolated exact method body did not parse")
		return null
	return script.new() as RefCounted

func _legacy_tail(entries: Array[Dictionary]) -> void:
	while entries.size() > 10:
		entries.pop_front()

func _candidate_tail(entries: Array[Dictionary]) -> void:
	if entries.size() > 10:
		entries.assign(entries.slice(entries.size() - 10))

func _run() -> void:
	var input_path: String = DEFAULT_INPUT
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--input-json="):
			input_path = argument.trim_prefix("--input-json=").replace("\\", "/")
	_check(input_path.to_lower().begins_with("e:/") and not ".." in input_path, "actual input must be an E path")
	var original_path: String = ARTIFACT_ROOT + "/screen-BEAC-original.gd"
	var candidate_path: String = ARTIFACT_ROOT + "/screen-safe-two-hunks.gd"
	_check(FileAccess.get_sha256(original_path).to_upper() == BASELINE_SHA, "baseline source SHA mismatch")
	_check(FileAccess.get_sha256(candidate_path).to_upper() == CANDIDATE_SHA, "candidate source SHA mismatch")
	var original_body: String = _method(FileAccess.get_file_as_string(original_path))
	var candidate_body: String = _method(FileAccess.get_file_as_string(candidate_path))
	_check(not original_body.is_empty() and not candidate_body.is_empty(), "exact method extraction failed")
	var original: RefCounted = _instance(original_body)
	var candidate: RefCounted = _instance(candidate_body)
	var input_value: Variant = JSON.parse_string(FileAccess.get_file_as_string(input_path))
	_check(input_value is Dictionary, "actual JSON input is not a dictionary")
	var rows: Array[Dictionary] = []
	var groups: Array[String] = []
	if input_value is Dictionary:
		var input: Dictionary = input_value as Dictionary
		var arrangement: Variant = input.get("v076_public_action_arrangement")
		if arrangement is Dictionary:
			input = arrangement as Dictionary
		for field in ["ai_public_action_receipts", "application_receipts", "public_cues"]:
			var values: Variant = input.get(field)
			if values is Array:
				groups.append(field)
				for value in values:
					if value is Dictionary:
						rows.append(value as Dictionary)
	_check(not rows.is_empty(), "no actual captured rows found")
	var real_count: int = rows.size()
	var real_with_id: int = 0
	for row in rows:
		real_with_id += int(row.has("receipt_id"))
	var typed_row: Dictionary[String, Variant] = {"receipt_id": "typed-row", "status": "RESOLVED", "public_card": true}
	typed_row.make_read_only()
	rows.append(typed_row)
	for id_value in [null, "", 0, false, {"display_only": true}]:
		rows.append({"receipt_id": id_value, "status": "RESOLVED"})
	rows.append({"status": "PASS", "direct_action_public_effect": true})
	var rendered: Array[Dictionary] = []
	if original != null and candidate != null:
		for index in range(rows.size()):
			var row: Dictionary = rows[index]
			var before: PackedByteArray = var_to_bytes(row)
			var old_result: Dictionary = original.call("_ai_public_action_feed_entry", row)
			var new_result: Dictionary = candidate.call("_ai_public_action_feed_entry", row)
			_check(var_to_bytes(old_result) == var_to_bytes(new_result), "feed output bytes differ at row %d" % index)
			_check(var_to_bytes(row) == before, "input changed at row %d" % index)
			rendered.append(old_result)
	var tail_case_count: int = 0
	if not rendered.is_empty():
		for count in [0, 1, 9, 10, 11, real_count, 2000]:
			var old_entries: Array[Dictionary] = []
			for index in range(count):
				old_entries.append(rendered[index % rendered.size()])
			var new_entries: Array[Dictionary] = old_entries.duplicate(false)
			var old_alias: Array[Dictionary] = old_entries
			var new_alias: Array[Dictionary] = new_entries
			_legacy_tail(old_entries)
			_candidate_tail(new_entries)
			_check(var_to_bytes(old_entries) == var_to_bytes(new_entries), "tail result differs for count %d" % count)
			_check(var_to_bytes(old_alias) == var_to_bytes(new_alias), "array alias result differs for count %d" % count)
			tail_case_count += 1
	var original_usec: int = 0
	var candidate_usec: int = 0
	if original != null and candidate != null:
		var started: int = Time.get_ticks_usec()
		for _repeat in range(100):
			for index in range(real_count):
				original.call("_ai_public_action_feed_entry", rows[index])
		original_usec = Time.get_ticks_usec() - started
		started = Time.get_ticks_usec()
		for _repeat in range(100):
			for index in range(real_count):
				candidate.call("_ai_public_action_feed_entry", rows[index])
		candidate_usec = Time.get_ticks_usec() - started
	var report: Dictionary = {"schema": "V076ScreenDisplayConstructionFocusedPairV1", "status": "PASS" if _failures.is_empty() else "FAIL",
		"actual_input_path": input_path, "actual_input_sha256": FileAccess.get_sha256(input_path), "actual_row_groups": groups,
		"actual_row_count": real_count, "actual_rows_with_receipt_id": real_with_id, "total_row_cases": rows.size(), "tail_cases": tail_case_count,
		"baseline_source_sha256": BASELINE_SHA, "candidate_source_sha256": CANDIDATE_SHA,
		"focused_actual_row_repeats": 100, "focused_baseline_usec": original_usec, "focused_candidate_usec": candidate_usec,
		"authority_or_receipt_or_ui_writes": false, "main_started": false, "whole_main_performance_verified": false, "failures": _failures}
	var output_path: String = "%s/display-pair-%d-%d.json" % [ARTIFACT_ROOT, OS.get_process_id(), Time.get_ticks_usec()]
	var file: FileAccess = FileAccess.open(output_path, FileAccess.WRITE)
	_check(file != null, "report open failed")
	if file != null:
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
	print("V076_SCREEN_DISPLAY_CONSTRUCTION_PAIR|status=%s|rows=%d|tail_cases=%d|report=%s" % ["PASS" if _failures.is_empty() else "FAIL", real_count, tail_case_count, output_path])
	quit(0 if _failures.is_empty() else 1)
