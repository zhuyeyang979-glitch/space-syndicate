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
	var old_source: String = OS.get_environment("V076_TRACK_COPY_OLD_SOURCE")
	if not evidence.to_lower().begins_with("e:/spacesyndicatedata/evidence/") \
			or not profiles.to_lower().begins_with("e:/spacesyndicatedata/profiles/") \
			or not size in ["1280x800", "1600x960"] \
			or not FileAccess.file_exists(pwsh) or not FileAccess.file_exists(godot):
		push_error("SAVE_CYCLE guarded E paths or runtime parameters missing")
		quit(1)
		return
	var output: Array = []
	var arguments: PackedStringArray = ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
		ProjectSettings.globalize_path("res://tools/invoke_track_copy_v4_save_cycle_gui_qa.ps1"),
		"-EvidenceRoot", evidence, "-ValidationProfilesRoot", profiles,
		"-WindowSize", size, "-GodotPath", godot]
	if not old_source.is_empty():
		arguments.append_array(["-OldSourcePath", old_source])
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
		and bool(report.get("normal_exit_verified", false))
	if passed:
		if old_source.is_empty():
			passed = report.has("actual_save") and report.has("actual_settlement")
		else:
			var rejection: Dictionary = report.get("actual_version_rejection", {}) as Dictionary
			passed = bool(rejection.get("normal_load_button_used", false)) \
				and not bool(rejection.get("authority_imported", true)) \
				and bool(rejection.get("source_unchanged", false)) \
				and bool(rejection.get("copy_unchanged", false)) \
				and str((rejection.get("operation", {}) as Dictionary).get("reason_code", "")) == "section_envelope_context_invalid"
	var marker: String = "V076_TRACK_COPY_V4_SAVE_CYCLE" if old_source.is_empty() else "V076_TRACK_COPY_V4_OLD_SOURCE_REJECT"
	print(marker + "|status=%s|window=%s|report=%s" % [
		"PASS" if passed else "FAIL", size, report_path])
	quit(0 if passed else 1)
