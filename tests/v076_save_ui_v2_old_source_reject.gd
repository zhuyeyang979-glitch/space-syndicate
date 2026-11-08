extends SceneTree
const Store = preload("res://scripts/v076/save/v076_native_run_file_store_candidate.gd")
const Guard = preload("res://scripts/v076/save/v076_native_run_source_binding_guard_candidate.gd")
const Ui = preload("res://scripts/v076/save/v076_native_run_save_candidate_controller.gd")
const OLD_SHA = "0971699e126be9396f0646cf283f7ad38952294192608f76f6bb3317effea41f"
const OLD_FP = "8685ba7bad1bd5d28e7708bbcaca735da37c8b4216520538cf7e3f96b5f4c1d3"
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var source: String = OS.get_environment("V076_UI_OLD_SAVE_SAMPLE").replace("\\", "/")
	var out: String = OS.get_environment("V076_UI_REJECT_EVIDENCE").replace("\\", "/")
	var user: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not source.begins_with("E:/SpaceSyndicateData/profiles/ae850e00e6a28132/validation/") or not out.begins_with("E:/SpaceSyndicateData/evidence/") or not user.begins_with("E:/SpaceSyndicateData/profiles/") or FileAccess.file_exists(Store.SAVE_PATH):
		push_error("OLD_SAVE_REJECT requires exact prior QA input and fresh isolated E profile")
		quit(1)
		return
	var guard: Dictionary = Guard.inspect_manifest("res://data/v076/native_run_candidate_sources_ui_v3.json")
	if guard.get("accepted") != true or FileAccess.get_sha256(source) != OLD_SHA:
		push_error("OLD_SAVE_REJECT version source or old sample mismatch")
		quit(1)
		return
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(source)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Store.SAVE_PATH).get_base_dir())
	var file: FileAccess = FileAccess.open(Store.SAVE_PATH, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	var io: RefCounted = Store.new()
	var rejected: Dictionary = io.call("candidate_read_run", str(guard.source_fingerprint))
	var old_valid: Dictionary = io.call("candidate_read_run", OLD_FP)
	var ui: Node = Ui.new()
	var message: String = ui.call("_player_reason", str(rejected.get("reason_code", "")))
	ui.free()
	var passed: bool = rejected.get("accepted") == false and rejected.get("reason_code") == "section_envelope_context_invalid" and old_valid.get("accepted") == true and FileAccess.get_sha256(Store.SAVE_PATH) == OLD_SHA and FileAccess.get_sha256(source) == OLD_SHA
	var report: Dictionary = {"schema":"V076SaveUiV3OldVersionReadonlyRejectionV1","status":"PASS" if passed else "FAIL","old_sample_path":source,"old_sample_sha256":OLD_SHA,"old_source_fingerprint":OLD_FP,"new_source_fingerprint":guard.source_fingerprint,"new_source_count":guard.source_count,"actual_read_rejection":rejected.get("reason_code"),"old_sample_valid_for_its_original_source":old_valid.get("accepted"),"input_and_qa_copy_unchanged":FileAccess.get_sha256(Store.SAVE_PATH)==OLD_SHA and FileAccess.get_sha256(source)==OLD_SHA,"player_message":message,"authority_imported":false,"canonical_player_profile_used":false,"sample_copy_is_negative_file_input":true,"whole_gameplay_verified":false}
	DirAccess.make_dir_recursive_absolute(out)
	var record: FileAccess = FileAccess.open(out.path_join("old-version-reject.json"),FileAccess.WRITE)
	record.store_string(JSON.stringify(report,"\t")+"\n")
	record.close()
	print("V076_UI_OLD_REJECT|status=%s|reason=%s" % [report.status,report.actual_read_rejection])
	quit(0 if passed else 1)