extends SceneTree

const Track := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const TRACK_PATH := "res://scripts/v07_semantic/v07_unified_card_track_core.gd"
const TRACK_SHA := "F7D746F92E14DE1FD3A91C5F8114F1D065F7DB749D9A20BECA014B7B1CE73472"
const MARKER := "V076_TRACK_PREPARE_FULL_FALLBACK_V4_DONE"
var _checks: int = 0
var _failures: Array[String] = []
var _rows: Array[Dictionary] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var source_bound: bool = FileAccess.get_sha256(TRACK_PATH).to_upper() == TRACK_SHA
	_expect(source_bound, "actual installed safe Track complete source binding")
	if source_bound:
		_test_disabled_scope()
	var report_path: String = OS.get_environment("V076_TRACK_PREPARE_SAFE_REPORT_PATH")
	if report_path.is_empty():
		report_path = "E:/SpaceSyndicateData/development/20261002/native-track-prepare-full-fallback-v4/runtime-report.json"
	var report: Dictionary = {"schema": "v076.track_prepare_full_fallback.v4", "pass": _failures.is_empty(), "checks": _checks, "failures": _failures, "source_sha256": TRACK_SHA, "rows": _rows, "scope": "Actual Track initialize and scoped getter/reflection/direct actual-rule mutation. Complete state bytes preserved, all actual rules restored synchronously. No Main or authority tick.", "NOT_COVERED": ["Natural frame performance", "Real purchase selection", "Asset/Facility dynamic mutation runtime"]}
	var output: FileAccess = FileAccess.open(report_path, FileAccess.WRITE)
	_expect(output != null, "explicit E output writable")
	if output != null:
		output.store_string(JSON.stringify(report, "\t", true) + "\n")
		output.close()
	print(MARKER + " " + JSON.stringify({"pass": _failures.is_empty(), "checks": _checks, "failures": _failures, "rows": _rows, "report_path": report_path}, "", true))
	quit(0 if _failures.is_empty() else 1)

func _test_disabled_scope() -> void:
	var track: RefCounted = Track.new()
	var roster: Array = ["safe.alpha", "safe.beta", "safe.gamma", "safe.delta"]
	var initialized: Dictionary = track.call("initialize", roster, 900626424)
	_expect(bool(initialized.get("accepted", false)), "actual Track formal initialization accepted")
	var state: Dictionary = track.get("_state") as Dictionary
	var state_before: PackedByteArray = var_to_bytes(state)
	_expect(not state.is_empty() and str(track.call("_state_error", state)).is_empty() and bool(track.call("is_configured")), "original complete state validator and corrected whole-ready agree")
	track.set("_v076_prepare_read_scope_enabled", true)
	var scope: Dictionary = track.call("_v076_issue_prepare_read_scope") as Dictionary
	_expect(scope.is_empty() and not bool(track.call("_v076_prepare_scope_matches", scope)), "reflective enabled flag cannot issue reusable scope")
	var fake: Dictionary = {"snapshot": state.duplicate(true), "live_state": state, "state_witness": var_to_bytes(state).hex_encode()}
	fake.make_read_only()
	track.set("_v076_prepare_read_record", fake)
	_expect(not bool(track.call("_v076_prepare_scope_matches", fake)), "reflective record and readonly scope cannot inject trusted validation")
	track.set("_v076_prepare_read_record", {})
	var fields: Array = track.get("STATE_FIELDS") as Array
	var saved: Array = fields.duplicate(true)
	var changed: Array = saved.duplicate(true)
	changed.append("fixture.required.extra")
	var actual_before: PackedByteArray = _actual_constant_bytes(track, "STATE_FIELDS")
	fields.assign(changed)
	var applied: bool = actual_before != _actual_constant_bytes(track, "STATE_FIELDS")
	var original: bool = str(track.call("_state_error", state)).is_empty()
	var ready: bool = bool(track.call("is_configured"))
	var matches: bool = bool(track.call("_v076_prepare_scope_matches", scope))
	var injected_matches: bool = bool(track.call("_v076_prepare_scope_matches", fake))
	fields.assign(saved)
	_expect(applied and not original and not ready, "actual dynamic rule mutation retains original full-validator rejection")
	_expect(not matches and not injected_matches and (track.call("_v076_issue_prepare_read_scope") as Dictionary).is_empty(), "mutated actual policy cannot open old same-call scope")
	_expect(actual_before == _actual_constant_bytes(track, "STATE_FIELDS") and state_before == var_to_bytes(track.get("_state")), "actual policy and full authority state restored exactly")
	_expect(str(track.call("_state_error", state)).is_empty() and bool(track.call("is_configured")), "restored rules retain complete whole-ready policy validation")
	_expect((track.call("_v076_issue_prepare_read_scope") as Dictionary).is_empty() and not bool(track.call("_v076_prepare_scope_matches", fake)), "restoration never reenables disabled scope")
	_rows.append({"actual_policy_mutation_applied": applied, "original_current_validation": original, "whole_ready": ready, "scope_matches": matches, "injected_scope_matches": injected_matches, "complete_authority_bytes_preserved": state_before == var_to_bytes(track.get("_state"))})
	track = null

func _actual_constant_bytes(track: RefCounted, name: String) -> PackedByteArray:
	var constants: Dictionary = (track.get_script() as Script).get_script_constant_map()
	for key: Variant in constants:
		if str(key) == name:
			return var_to_bytes(constants[key])
	return PackedByteArray()

func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
