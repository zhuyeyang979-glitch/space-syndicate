extends SceneTree

# Guarded outer runner: delegates actual fixed-route CMD and normal GUI input.
# No fixture, gameplay setter, fake pressed signal, OS input or foreground API.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var evidence: String = OS.get_environment("V076_COMBAT_ENTRY_QA_EVIDENCE")
	var profiles: String = OS.get_environment("V076_COMBAT_ENTRY_QA_PROFILES")
	var size: String = OS.get_environment("V076_COMBAT_ENTRY_QA_SIZE")
	var pwsh: String = OS.get_environment("V076_COMBAT_ENTRY_QA_PWSH")
	var godot: String = OS.get_environment("V076_COMBAT_ENTRY_QA_GODOT")
	if not evidence.to_lower().begins_with("e:/spacesyndicatedata/evidence/") \
			or not profiles.to_lower().begins_with("e:/spacesyndicatedata/profiles/") \
			or not size in ["1280x800", "1600x960"] \
			or not FileAccess.file_exists(pwsh) or not FileAccess.file_exists(godot):
		push_error("COMBAT_ENTRY guarded E paths or runtime parameters missing")
		quit(1)
		return
	var output: Array = []
	var arguments: PackedStringArray = ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
		ProjectSettings.globalize_path("res://tools/invoke_combat_feedback_entry_gui_qa.ps1"),
		"-EvidenceRoot", evidence, "-ValidationProfilesRoot", profiles,
		"-WindowSize", size, "-GodotPath", godot]
	var exit_code: int = OS.execute(pwsh, arguments, output, true, false)
	for line: Variant in output:
		print(str(line))
	var report_path: String = evidence.path_join("runtime-gui/combat-entry-gui-report.json")
	var report: Variant = null
	if FileAccess.file_exists(report_path):
		report = JSON.parse_string(FileAccess.get_file_as_string(report_path))
	var passed: bool = exit_code == 0 and report is Dictionary \
		and str(report.get("status", "")) == "PASS" \
		and int(report.get("failed_check_count", -1)) == 0 \
		and bool(report.get("normal_exit_verified", false)) \
		and bool(report.get("actual_candidate_combat_script_verified", false))
	print("V076_COMBAT_FEEDBACK_ACTUAL_CMD_ENTRY|status=%s|window=%s|report=%s" % [
		"PASS" if passed else "FAIL", size, report_path])
	quit(0 if passed else 1)
