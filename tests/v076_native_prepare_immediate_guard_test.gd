extends SceneTree
const Native := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const CANDIDATE_SHA := "60C15D379EDDE69E5DD325165D1502E668E788AFBD82C4BC86581DE9A6BFCC0B"
const BASE_PATH := "res://scripts/v07_semantic/v07_unified_card_track_core.gd"
const SHARED_PATH := "res://scripts/v074/track/v074_shared_sushi_track_core.gd"
class GuardSpoofDerived extends "res://scripts/v07_semantic/v07_unified_card_track_core.gd":
	var ready_calls := 0
	var spoof_guard_calls := 0
	func is_configured() -> bool:
		ready_calls += 1
		return true
	func _native_track_ready_exact_program() -> bool:
		spoof_guard_calls += 1
		return true
	func _v076_prepare_immediate_readiness_reuse_safe() -> bool:
		spoof_guard_calls += 1
		return true
var checks := 0
var failures: Array[String] = []
var report_path := ""
func _init() -> void:
	call_deferred("_run")
func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
func _worker_guard(core: RefCounted) -> bool:
	return bool(core.call("_v076_prepare_immediate_readiness_reuse_safe"))
func _run() -> void:
	report_path = OS.get_environment("V076_AI_NATIVE_GUARD_REPORT_PATH")
	if report_path.is_empty() or not report_path.replace("\\", "/").begins_with("E:/"):
		push_error("Require explicit E: V076_AI_NATIVE_GUARD_REPORT_PATH")
		quit(1)
		return
	_check(FileAccess.get_sha256(BASE_PATH).to_upper() == CANDIDATE_SHA, "actual candidate Native source binding")
	if not failures.is_empty():
		_finish()
		return
	var core := Native.new()
	_check(bool(core.call("_v076_prepare_immediate_readiness_reuse_safe")), "actual approved native main program guard")
	var rejected: Dictionary = core.call("prepare_visible_acquisition_v1", {})
	_check(not bool(rejected.get("accepted", false)) and str(rejected.get("reason_code", "")) == "core_not_configured", "empty core remains rejected at original boundary")
	_check((core.get("_state") as Dictionary).is_empty(), "empty rejection does not mutate native authority")
	var derived := GuardSpoofDerived.new()
	var derived_result: Dictionary = derived.call("prepare_visible_acquisition_v1", {})
	_check(not bool(derived_result.get("accepted", false)), "derived invalid intent rejected")
	_check(derived.ready_calls == 2, "malicious derived retains both original readiness calls")
	_check(derived.spoof_guard_calls == 0, "inline builtin program gate never invokes derived spoof helper")
	var thread := Thread.new()
	var thread_error := thread.start(_worker_guard.bind(core))
	_check(thread_error == OK, "worker guard thread starts")
	if thread_error == OK:
		_check(thread.wait_to_finish() == false, "worker guard falls back without source loading")
	var base_script: Script = load(BASE_PATH) as Script
	var base_source: String = base_script.source_code
	base_script.source_code = base_source + "\n# source-only negative guard mutation\n"
	_check(not bool(core.call("_v076_prepare_immediate_readiness_reuse_safe")), "current actual Base source mutation disables reuse")
	base_script.source_code = base_source
	_check(bool(core.call("_v076_prepare_immediate_readiness_reuse_safe")), "Base source restored exactly")
	var shared_script: Script = load(SHARED_PATH) as Script
	var shared_source: String = shared_script.source_code
	shared_script.source_code = shared_source + "\n# source-only negative guard mutation\n"
	_check(not bool(core.call("_v076_prepare_immediate_readiness_reuse_safe")), "current actual Shared source mutation disables reuse")
	shared_script.source_code = shared_source
	_check(bool(core.call("_v076_prepare_immediate_readiness_reuse_safe")), "Shared source restored exactly")
	_check(FileAccess.get_sha256(BASE_PATH).to_upper() == CANDIDATE_SHA, "no native filesystem source mutation")
	_finish()
func _finish() -> void:
	var report := {"schema": "V076TrackPrepareImmediateGuardNegativeV1", "status": "PASS" if failures.is_empty() else "FAIL",
		"checks": checks, "failures": failures, "candidate_sha256": CANDIDATE_SHA,
		"guard_only": true, "whole_game": false, "authority_writes": false,
		"source_mutations": "Memory-only Script.source_code negative inputs restored exactly without reload or save", "callbacks_crossed": false}
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t", true))
	else:
		failures.append("report_write_failed")
	print("V076_TRACK_PREPARE_GUARD_NEGATIVE|status=%s|checks=%d|failures=%s" % [report["status"], checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
