extends Node

## Detached UTF-8 and Store IO only. No Main, Flow, Owner or restore is created.
const Store := preload("res://scripts/v076/save/v076_native_run_file_store_candidate.gd")
const LegacyCodec := preload("res://scripts/v076/save/v076_candidate_legacy_authority_codec.gd")
const Codec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const Wire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const PROFILE_PREFIX := "E:/SpaceSyndicateData/profiles/ae850e00e6a28132/validation/store-utf8-precheck-preparation-20261017-001/boundary-"
const ARTIFACT_BASE := "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/store-utf8-precheck-preparation-20261017-001/execution-001/boundary-artifacts"
const SOURCE_PATHS := [
	"res://scripts/v076/save/v076_native_run_file_store_candidate.gd",
	"res://scripts/v076/save/v076_candidate_legacy_authority_codec.gd",
	"res://scripts/v076/simulation/v076_authority_state_codec.gd",
	"res://scripts/v076/economy/v076_commodity_wire.gd",
	"res://scripts/tools/v076/v076_native_store_utf8_boundary_bench.gd",
	"res://tests/v076_native_store_utf8_boundary_test.gd",
	"res://scenes/candidates/V076NativeStoreUtf8BoundaryBench.tscn",
]
@export var auto_run: bool = true
@export var disk_cases_enabled: bool = false
@export var artifact_root: String = ARTIFACT_BASE
signal completed(report: Dictionary)

var last_report: Dictionary = {}
var _running: bool = false
var _finished: bool = false
var _checks: Array[Dictionary] = []
var _failures: Array[String] = []
var _vectors: Array[Dictionary] = []
var _invalid_vectors: Array[Dictionary] = []
var _disk_rows: Array[Dictionary] = []
var _disk_summary: Dictionary = {}
var _profile_guard: Dictionary = {"status": "NOT_REQUESTED", "accepted": false}
var _run_root: String = ""
var _store: RefCounted
var _store_script: Script
var _known_namespace: Dictionary = {}
var _next_section: Dictionary = {}
var _source_fp: String = ""
var _started_usec: int = 0

func _ready() -> void:
	if auto_run:
		call_deferred("_auto_run")

func _auto_run() -> void:
	await run()

func run() -> Dictionary:
	if _finished:
		return last_report.duplicate(true)
	if _running:
		return {"status": "FAIL", "failures": ["bench_reentry"], "disk_cases_enabled": disk_cases_enabled}
	_running = true
	_started_usec = Time.get_ticks_usec()
	await get_tree().process_frame
	if not _prepare_artifacts():
		return _finish()
	_store_script = load("res://scripts/v076/save/v076_native_run_file_store_candidate.gd") as Script
	var helper_available: bool = false
	if _store_script != null:
		for method: Dictionary in _store_script.get_script_method_list():
			if str(method.get("name", "")) == "_strict_utf8_bytes_valid":
				helper_available = true
	if not _check(helper_available, "Store_strict_helper_available"):
		return _finish()
	_run_vectors()
	if _failures.is_empty() and disk_cases_enabled:
		await _run_disk_cases()
	return _finish()

func _run_vectors() -> void:
	for value in range(256):
		_vector("single_%02x" % value, PackedByteArray([value]), value <= 0x7f)
	var positives: Array[Dictionary] = [
		{"id": "empty", "hex": ""},
		{"id": "ascii_nul", "hex": "00"},
		{"id": "ascii_max", "hex": "7f"},
		{"id": "two_min", "hex": "c280"},
		{"id": "two_first_max_tail", "hex": "c2bf"},
		{"id": "two_last_min_tail", "hex": "df80"},
		{"id": "two_max", "hex": "dfbf"},
		{"id": "three_min", "hex": "e0a080"},
		{"id": "three_e0_max", "hex": "e0bfbf"},
		{"id": "three_e1_min", "hex": "e18080"},
		{"id": "three_ec_max", "hex": "ecbfbf"},
		{"id": "before_surrogate_min", "hex": "ed8080"},
		{"id": "before_surrogate_max", "hex": "ed9fbf"},
		{"id": "after_surrogate_min", "hex": "ee8080"},
		{"id": "bmp_noncharacter", "hex": "efbfbf"},
		{"id": "valid_replacement_scalar", "hex": "efbfbd"},
		{"id": "bom_is_valid_utf8", "hex": "efbbbf"},
		{"id": "four_min", "hex": "f0908080"},
		{"id": "four_f0_max", "hex": "f0bfbfbf"},
		{"id": "four_f1_min", "hex": "f1808080"},
		{"id": "four_f3_max", "hex": "f3bfbfbf"},
		{"id": "four_f4_min", "hex": "f4808080"},
		{"id": "unicode_scalar_max", "hex": "f48fbfbf"},
		{"id": "mixed_valid_scalars", "hex": "41c280e0a080ed9fbfee8080efbfbdf0908080f48fbfbf42"},
	]
	for row: Dictionary in positives:
		var raw: PackedByteArray = str(row["hex"]).hex_decode()
		_vector(str(row["id"]), raw, true)
		if raw.size() < 2 or str(row["id"]) == "mixed_valid_scalars":
			continue
		for length in range(1, raw.size()):
			_vector(str(row["id"]) + "_truncated_%d" % length, raw.slice(0, length), false)
		for position in range(1, raw.size()):
			for bad in [0x00, 0x7f, 0xc0, 0xff]:
				var changed: PackedByteArray = raw.duplicate()
				changed[position] = int(bad)
				_vector(str(row["id"]) + "_bad_cont_%d_%02x" % [position, int(bad)], changed, false)
	var negatives: Array[Dictionary] = [
		{"id": "overlong_two_low", "hex": "c080"},
		{"id": "overlong_two_high", "hex": "c1bf"},
		{"id": "overlong_three_low", "hex": "e08080"},
		{"id": "overlong_three_high", "hex": "e09fbf"},
		{"id": "overlong_four_low", "hex": "f0808080"},
		{"id": "overlong_four_high", "hex": "f08fbfbf"},
		{"id": "surrogate_first", "hex": "eda080"},
		{"id": "surrogate_last", "hex": "edbfbf"},
		{"id": "cesu_surrogate_pair", "hex": "eda0bdedb880"},
		{"id": "above_unicode_first", "hex": "f4908080"},
		{"id": "above_unicode_last", "hex": "f4bfbfbf"},
		{"id": "forbidden_f5", "hex": "f5808080"},
		{"id": "forbidden_f7", "hex": "f7bfbfbf"},
		{"id": "forbidden_five_byte", "hex": "f888808080"},
		{"id": "forbidden_six_byte", "hex": "fc8480808080"},
		{"id": "forbidden_fe", "hex": "fe808080808080"},
		{"id": "forbidden_ff", "hex": "ff80808080808080"},
		{"id": "orphan_after_valid", "hex": "c28080"},
		{"id": "orphan_inside_ascii", "hex": "418042"},
		{"id": "invalid_tail_after_valid", "hex": "41c280e0a080f4908080"},
	]
	for row: Dictionary in negatives:
		_vector(str(row["id"]), str(row["hex"]).hex_decode(), false)

func _vector(id: String, raw: PackedByteArray, expected: bool) -> void:
	if not _failures.is_empty():
		return
	var observed: Variant = _store_script.call("_strict_utf8_bytes_valid", raw)
	var passed: bool = typeof(observed) == TYPE_BOOL and observed == expected
	var row: Dictionary = {"id": id, "hex": raw.hex_encode(), "expected": expected,
		"actual_type": typeof(observed), "accepted": observed == true, "passed": passed}
	_vectors.append(row)
	_check(passed, "vector_" + id)
	if not expected:
		_invalid_vectors.append({"id": id, "bytes": raw.duplicate()})

func _run_disk_cases() -> void:
	var profile: String = ProjectSettings.globalize_path("user://").replace("\\", "/").trim_suffix("/")
	var accepted: bool = profile.to_lower().begins_with(PROFILE_PREFIX.to_lower()) and _safe_e_path(profile)
	_profile_guard = {"status": "ACCEPTED" if accepted else "REJECTED", "accepted": accepted,
		"expected_prefix": PROFILE_PREFIX, "actual_path_utf8_hex": profile.to_utf8_buffer().hex_encode(),
		"actual_path_sha256": profile.sha256_text()}
	if not _check(accepted, "disk_profile_matches_exact_boundary_prefix_and_no_links"):
		return
	_store = Store.new()
	if not _check(str(_store.call("_path_reason", Store.SAVE_PATH)).is_empty()
		and str(_store.call("_path_reason", Store.TEMP_PATH)).is_empty(), "actual_Store_path_guards_accept_profile"):
		return
	var fresh: Dictionary = _namespace_snapshot()
	if not _check(fresh.get("ok") == true and fresh.get("directory_exists") == false, "fresh_Store_namespace_absent"):
		return
	_known_namespace = fresh.duplicate(true)
	_disk_summary["executed"] = true
	_source_fp = "V076NativeStoreUtf8BoundaryDetachedSourceV1".sha256_text()
	var section: Dictionary = {"schema": "V076StoreUtf8DetachedFixtureV1", "scope": "detached_file_io_only",
		"case_id": "replacement_scalar_roundtrip", "text": String.chr(0xfffd) + String.chr(0x1f642),
		"counter": 1, "sequence": [0, 1, 2], "enabled": true, "nothing": null}
	var section_before: PackedByteArray = var_to_bytes(section)
	var validation: Dictionary = LegacyCodec.validate(section)
	if not _check(validation.get("valid") == true and Wire.pure(section), "synthetic_section_is_legal_detached_pure_data"):
		return
	var written: Dictionary = _store.call("candidate_write_run", section, _source_fp) as Dictionary
	if not _check(written.get("accepted") == true and written.get("reason_code") == "native_section_saved",
		"actual_Store_first_valid_write"):
		return
	var read: Dictionary = _store.call("candidate_read_run", _source_fp) as Dictionary
	var first_bytes: PackedByteArray = read.get("bytes", PackedByteArray()) as PackedByteArray
	if not _check(read.get("accepted") == true and read.get("reason_code") == "native_section_read"
		and var_to_bytes(read.get("bundle")) == section_before and var_to_bytes(section) == section_before,
		"actual_Store_read_preserves_replacement_scalar_and_all_typed_bytes"):
		return
	if not _check(_persist("positive-first-save.bin", first_bytes), "first_synthetic_save_full_bytes_retained"):
		return
	_disk_summary["valid_replacement_scalar_roundtrip"] = true
	_next_section = section.duplicate(true)
	_next_section["counter"] = 2
	var next_before: PackedByteArray = var_to_bytes(_next_section)
	var replaced: Dictionary = _store.call("candidate_write_run", _next_section, _source_fp) as Dictionary
	var second: Dictionary = _store.call("candidate_read_run", _source_fp) as Dictionary
	var second_bytes: PackedByteArray = second.get("bytes", PackedByteArray()) as PackedByteArray
	var previous: String = Store.PREVIOUS_PREFIX + str(read.get("file_fingerprint", ""))
	if not _check(replaced.get("accepted") == true and replaced.get("reason_code") == "native_section_saved"
		and second.get("accepted") == true and var_to_bytes(second.get("bundle")) == next_before
		and var_to_bytes(_next_section) == next_before
		and FileAccess.get_file_as_bytes(previous) == first_bytes
		and not FileAccess.file_exists(Store.TEMP_PATH), "actual_Store_second_write_preserves_first_previous_backup"):
		return
	if not _check(_persist("positive-second-save.bin", second_bytes), "second_synthetic_save_full_bytes_retained"):
		return
	_known_namespace = _namespace_snapshot()
	if not _check(_known_namespace.get("ok") == true and (_known_namespace.get("files", []) as Array).size() == 2,
		"owned_namespace_contains_only_second_save_and_first_backup"):
		return
	_disk_summary["valid_second_write_and_previous"] = true
	var scalar_json: Dictionary = Codec.serialize({"probe": String.chr(0xfffd)})
	var scalar_bytes: PackedByteArray = str(scalar_json.get("serialized", "")).to_utf8_buffer()
	if not _check(scalar_json.get("valid") == true and scalar_bytes.hex_encode().contains("efbfbd"),
		"valid_EF_BF_BD_present_in_canonical_JSON_fixture"):
		return
	if not _fixture_write(Store.SAVE_PATH, scalar_bytes):
		return
	if not _expect_rejection("valid_replacement_semantic_reject", false, "section_envelope_fields_invalid", scalar_bytes.hex_encode()):
		return
	_disk_summary["valid_EF_BF_BD_reaches_semantic_validation"] = true
	var index: int = 0
	for row: Dictionary in _invalid_vectors:
		if not _failures.is_empty():
			return
		var raw: PackedByteArray = row["bytes"] as PackedByteArray
		if not _fixture_write(Store.SAVE_PATH, raw):
			return
		if not _expect_rejection("invalid_read_%04d" % index, false, "section_file_bytes_invalid", raw.hex_encode()):
			return
		if not _expect_rejection("corrupt_destination_write_%04d" % index, true, "existing_destination_not_owned_valid_section", raw.hex_encode()):
			return
		index += 1
		if index % 16 == 0:
			await get_tree().process_frame
	_disk_summary["invalid_read_count"] = index
	_disk_summary["corrupt_destination_write_count"] = index
	if not _fixture_write(Store.TEMP_PATH, "owned synthetic pending sentinel\n".to_utf8_buffer()):
		return
	var last: Dictionary = _invalid_vectors[_invalid_vectors.size() - 1]
	var last_raw: PackedByteArray = last["bytes"] as PackedByteArray
	if not _expect_rejection("invalid_read_preserves_nonempty_pending", false, "section_file_bytes_invalid", last_raw.hex_encode()):
		return
	_disk_summary["nonempty_pending_read_preserved"] = true
	_disk_summary["all_invalid_vectors_exercised_through_real_Store"] = index == _invalid_vectors.size()

func _expect_rejection(id: String, write_case: bool, expected_reason: String, raw_hex: String) -> bool:
	var before: Dictionary = _namespace_snapshot()
	if not _check(before.get("ok") == true and _same_namespace(before, _known_namespace), id + "_owned_namespace_before"):
		return false
	var section_before: PackedByteArray = var_to_bytes(_next_section)
	var result: Dictionary = {}
	if write_case:
		result = _store.call("candidate_write_run", _next_section, _source_fp) as Dictionary
	else:
		result = _store.call("candidate_read_run", _source_fp) as Dictionary
	var after: Dictionary = _namespace_snapshot()
	var before_bytes: PackedByteArray = var_to_bytes(before)
	var after_bytes: PackedByteArray = var_to_bytes(after)
	var saved_before: bool = _persist(id + "-before.bin", before_bytes)
	var saved_after: bool = _persist(id + "-after.bin", after_bytes)
	var equal: bool = before.get("ok") == true and after.get("ok") == true and before_bytes == after_bytes
	_disk_rows.append({"id": id, "operation": "corrupt_destination_write" if write_case else "read",
		"fixture_hex": raw_hex, "accepted": result.get("accepted") == true,
		"reason_code": str(result.get("reason_code", "")), "expected_reason": expected_reason,
		"namespace_equal": equal, "before_sha256": _sha(before_bytes), "after_sha256": _sha(after_bytes),
		"before_artifact": id + "-before.bin", "after_artifact": id + "-after.bin"})
	if not _check(saved_before and saved_after, id + "_full_before_after_bytes_retained"):
		return false
	if not _check(result.get("accepted") == false and result.get("reason_code") == expected_reason, id + "_exact_rejection"):
		return false
	if not _check(equal, id + "_complete_names_and_bytes_unchanged"):
		return false
	if not _check(_store.get("_busy") == false and var_to_bytes(_next_section) == section_before, id + "_caller_and_Store_busy_unchanged"):
		return false
	return true

func _fixture_write(path: String, bytes: PackedByteArray) -> bool:
	if not _check(path in [Store.SAVE_PATH, Store.TEMP_PATH], "fixture_target_is_exact_Store_owned_path"):
		return false
	var before: Dictionary = _namespace_snapshot()
	if not _check(before.get("ok") == true and _same_namespace(before, _known_namespace), "fixture_refuses_namespace_drift"):
		return false
	if not _check(str(_store.call("_path_reason", path)).is_empty(), "fixture_rechecks_actual_Store_path_guard"):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if not _check(file != null, "owned_synthetic_fixture_open"):
		return false
	file.store_buffer(bytes)
	file.flush()
	var error: Error = file.get_error()
	file.close()
	if not _check(error == OK and FileAccess.get_file_as_bytes(path) == bytes, "owned_synthetic_fixture_complete_readback"):
		return false
	_known_namespace = _namespace_snapshot()
	return _check(_known_namespace.get("ok") == true, "owned_synthetic_fixture_namespace_available")

func _namespace_snapshot() -> Dictionary:
	var absolute: String = ProjectSettings.globalize_path(Store.SAVE_PATH).get_base_dir()
	if not _safe_e_path(absolute):
		return {"ok": false, "reason": "namespace_root_path_invalid"}
	var snapshot: Dictionary = {"ok": true, "directory_exists": DirAccess.dir_exists_absolute(absolute), "files": [], "directories": []}
	if snapshot["directory_exists"] == false:
		return snapshot
	var directory: DirAccess = DirAccess.open(absolute)
	if directory == null:
		return {"ok": false, "reason": "namespace_directory_unavailable"}
	directory.include_hidden = true
	var directories: PackedStringArray = directory.get_directories()
	directories.sort()
	snapshot["directories"] = Array(directories)
	if not directories.is_empty():
		snapshot["ok"] = false
		snapshot["reason"] = "unexpected_namespace_directory"
		return snapshot
	var names: PackedStringArray = directory.get_files()
	names.sort()
	var files: Array[Dictionary] = []
	for name: String in names:
		var path: String = absolute.path_join(name)
		if directory.is_link(name):
			return {"ok": false, "reason": "namespace_link_forbidden", "name": name}
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		if file == null:
			return {"ok": false, "reason": "namespace_file_unavailable", "name": name}
		var length: int = file.get_length()
		var bytes: PackedByteArray = file.get_buffer(length)
		file.close()
		if bytes.size() != length:
			return {"ok": false, "reason": "namespace_short_read", "name": name}
		files.append({"name": name, "bytes": bytes})
	snapshot["files"] = files
	return snapshot

func _same_namespace(left: Dictionary, right: Dictionary) -> bool:
	return var_to_bytes(left) == var_to_bytes(right)

func _prepare_artifacts() -> bool:
	var base: String = artifact_root.replace("\\", "/").trim_suffix("/")
	if not _check((base == ARTIFACT_BASE or base.begins_with(ARTIFACT_BASE + "/")) and _safe_e_path(base), "artifact_root_inside_authorized_E_scope"):
		return false
	var created: Error = DirAccess.make_dir_recursive_absolute(base)
	if not _check(created in [OK, ERR_ALREADY_EXISTS] and _safe_e_path(base), "artifact_root_ready_no_links"):
		return false
	_run_root = base.path_join("run-%d-%d-%d" % [OS.get_process_id(), int(Time.get_unix_time_from_system()), Time.get_ticks_usec()])
	if not _check(not DirAccess.dir_exists_absolute(_run_root) and not FileAccess.file_exists(_run_root), "new_append_only_run_directory"):
		_run_root = ""
		return false
	return _check(DirAccess.make_dir_absolute(_run_root) == OK and _safe_e_path(_run_root), "append_only_run_directory_created")

func _safe_e_path(path: String) -> bool:
	var value: String = path.replace("\\", "/").trim_suffix("/")
	if not value.is_absolute_path() or not value.begins_with("E:/SpaceSyndicateData/") or value.contains("..") or value.contains("//") or value.substr(3).contains(":"):
		return false
	var cursor: String = "E:/"
	for part: String in value.substr(3).split("/", false):
		var directory: DirAccess = DirAccess.open(cursor)
		if directory == null or directory.is_link(part) or part.is_empty() or part.contains(":"):
			return false
		if not directory.dir_exists(part) and not directory.file_exists(part):
			return true
		cursor = cursor.path_join(part)
	return true

func _persist(name: String, bytes: PackedByteArray) -> bool:
	if _run_root.is_empty() or name.get_file() != name or name.contains(".."):
		return false
	var path: String = _run_root.path_join(name)
	if not _safe_e_path(path) or FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(bytes)
	file.flush()
	var error: Error = file.get_error()
	file.close()
	return error == OK and FileAccess.get_file_as_bytes(path) == bytes

func _check(passed: bool, label: String) -> bool:
	_checks.append({"check": label, "passed": passed})
	if not passed:
		_failures.append(label)
	return passed

func _sha(bytes: PackedByteArray) -> String:
	var hash: HashingContext = HashingContext.new()
	if hash.start(HashingContext.HASH_SHA256) != OK or hash.update(bytes) != OK:
		return ""
	return hash.finish().hex_encode()

func _finish() -> Dictionary:
	var sources: Array[Dictionary] = []
	for path: String in SOURCE_PATHS:
		sources.append({"path": path, "sha256": FileAccess.get_sha256(path)})
	last_report = {"schema": "V076NativeStoreUtf8BoundaryReportV1",
		"scope": "strict_utf8_vectors_and_detached_store_only",
		"status": "PASS" if _failures.is_empty() else "FAIL", "pid": OS.get_process_id(),
		"mode": "headless_disk" if disk_cases_enabled else "vectors",
		"disk_cases_enabled": disk_cases_enabled, "profile_guard": _profile_guard.duplicate(true),
		"check_count": _checks.size(), "checks": _checks.duplicate(true), "failures": _failures.duplicate(),
		"vector_count": _vectors.size(), "vectors": _vectors.duplicate(true),
		"invalid_vector_count": _invalid_vectors.size(), "disk": _disk_summary.duplicate(true),
		"disk_cases": _disk_rows.duplicate(true), "source_files": sources,
		"artifact_root": _run_root, "report_path": _run_root.path_join("report.json") if not _run_root.is_empty() else "",
		"report_persisted": not _run_root.is_empty(), "duration_usec": Time.get_ticks_usec() - _started_usec,
		"synthetic_fixture_only": true, "external_Writer_files_used": false, "namespace_files_deleted": false,
		"main_created": false, "owner_imported": false, "kernel_restored": false,
		"source_qualification_claimed": false, "default_save_enabled": false, "formal_green_claimed": false}
	var report_bytes: PackedByteArray = (JSON.stringify(last_report, "\t") + "\n").to_utf8_buffer()
	if not _persist("report.json", report_bytes):
		_failures.append("final_report_complete_byte_persistence_failed")
		last_report["status"] = "FAIL"
		last_report["failures"] = _failures.duplicate()
		last_report["report_persisted"] = false
	_running = false
	_finished = true
	print("STORE_UTF8_BOUNDARY_BENCH|status=%s|mode=%s|checks=%d|failures=%d" % [
		str(last_report["status"]), str(last_report["mode"]), int(last_report["check_count"]), _failures.size()])
	completed.emit(last_report.duplicate(true))
	return last_report.duplicate(true)
