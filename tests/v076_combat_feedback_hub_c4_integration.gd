extends SceneTree

# Guarded real desktop-target CMD and ordinary controls only.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var evidence := OS.get_environment("V076_COMBAT_HUB_QA_EVIDENCE")
	var profiles := OS.get_environment("V076_COMBAT_HUB_QA_PROFILES")
	var size := OS.get_environment("V076_COMBAT_HUB_QA_SIZE")
	var pwsh := OS.get_environment("V076_COMBAT_HUB_QA_PWSH")
	var godot := OS.get_environment("V076_COMBAT_HUB_QA_GODOT")
	var earned := OS.get_environment("V076_COMBAT_HUB_QA_EARNED")
	var earned_sha := OS.get_environment("V076_COMBAT_HUB_QA_EARNED_SHA256")
	if not evidence.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or not profiles.to_lower().begins_with("e:/spacesyndicatedata/profiles/") or size not in ["1280x800", "1600x960"] or not FileAccess.file_exists(pwsh) or not FileAccess.file_exists(godot) or not FileAccess.file_exists(earned) or earned_sha.length() != 64:
		push_error("Combat Hub requires guarded E paths and earned prerequisite proof")
		quit(1)
		return
	var output: Array = []
	var args: PackedStringArray = ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", ProjectSettings.globalize_path("res://tools/invoke_combat_feedback_hub_c4_gui_qa.ps1"), "-EvidenceRoot", evidence, "-ValidationProfilesRoot", profiles, "-WindowSize", size, "-GodotPath", godot, "-EarnedManifest", earned, "-EarnedManifestSHA256", earned_sha]
	var code := OS.execute(pwsh, args, output, true, false)
	for line: Variant in output:
		print(str(line))
	var path := evidence.path_join("runtime-gui/combat-hub-c4-gui-report.json")
	var report: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	var passed: bool = code == 0 and report is Dictionary and report.get("status") == "PASS" and int(report.get("failed_check_count", -1)) == 0 and bool(report.get("actual_controls_lifecycle_verified", false)) and bool(report.get("normal_exit_verified", false))
	print("V076_COMBAT_HUB_C4|status=%s|window=%s|report=%s" % ["PASS" if passed else "FAIL", size, path])
	quit(0 if passed else 1)
