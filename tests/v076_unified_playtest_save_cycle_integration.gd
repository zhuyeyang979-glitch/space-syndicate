extends SceneTree

# The guarded wrapper delegates actual default desktop CMD and normal GUI
# events to fresh original processes. It never writes gameplay authority.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var evidence: String = OS.get_environment("V076_HUB_QA_EVIDENCE")
	var profiles: String = OS.get_environment("V076_HUB_QA_PROFILES")
	var size: String = OS.get_environment("V076_HUB_QA_SIZE")
	var pwsh: String = OS.get_environment("V076_HUB_QA_PWSH")
	var godot: String = OS.get_environment("V076_HUB_QA_GODOT")
	var candidate_route: String = OS.get_environment("V076_HUB_QA_ROUTE")
	if candidate_route.is_empty():
		candidate_route = "economic_save"
	if not evidence.to_lower().begins_with("e:/spacesyndicatedata/evidence/") \
			or not profiles.to_lower().begins_with("e:/spacesyndicatedata/profiles/") \
			or not size in ["1280x800", "1600x960"] \
			or candidate_route not in ["economic_save", "economic_save_gui_successor"] \
			or not FileAccess.file_exists(pwsh) or not FileAccess.file_exists(godot):
		push_error("SAVE_CYCLE guarded E paths or runtime parameters missing")
		quit(1)
		return
	var output: Array = []
	var arguments: PackedStringArray = ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
		ProjectSettings.globalize_path("res://tools/invoke_unified_playtest_save_cycle_gui_qa.ps1"),
		"-EvidenceRoot", evidence, "-ValidationProfilesRoot", profiles,
		"-WindowSize", size, "-GodotPath", godot, "-CandidateRoute", candidate_route]
	var exit_code: int = OS.execute(pwsh, arguments, output, true, false)
	for line: Variant in output:
		print(str(line))
	var report_path: String = evidence.path_join("runtime-gui/save-cycle-gui-report.json")
	var report: Variant = null
	if FileAccess.file_exists(report_path):
		report = JSON.parse_string(FileAccess.get_file_as_string(report_path))
	var passed: bool = exit_code == 0 and report is Dictionary \
		and str(report.get("status", "")) == "PASS" \
		and int(report.get("failed_check_count", -1)) == 0 \
		and report.has("actual_save") and report.has("actual_settlement") \
		and str(report.get("candidate_route", "")) == candidate_route
	if passed and candidate_route == "economic_save_gui_successor":
		var observer: Dictionary = report.get("authority_observer", {}) as Dictionary
		for stage: String in ["writer", "restored", "continued"]:
			var observation: Dictionary = observer.get(stage, {}) as Dictionary
			var wanted: String = {"writer": "writer_saved_verified", "restored": "restored_verified", "continued": "continued_saved_verified"}[stage]
			passed = passed and observation.get("status") == wanted \
				and int(observation.get("failed_check_count", -1)) == 0 \
				and int(observation.get("strict_comparison_count", -1)) >= 6
		passed = passed and (observer.get("continued", {}) as Dictionary).get("previous_original_preserved") == true
		for flag: String in ["global_fifo_verified", "all_saved_actions_all_seats_once_verified", "fee_semantics_verified", "rule_time_guard_verified"]:
			passed = passed and (observer.get("continued", {}) as Dictionary).get(flag) == true
	print("V076_UNIFIED_PLAYTEST_SAVE_CYCLE|status=%s|window=%s|report=%s" % [
		"PASS" if passed else "FAIL", size, report_path])
	quit(0 if passed else 1)
