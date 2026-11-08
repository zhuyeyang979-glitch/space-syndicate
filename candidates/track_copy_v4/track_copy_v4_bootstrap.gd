extends SceneTree
# V4 cold process overlay. No game script or scene is preloaded here.
const MAP_PATH := "res://data/v076/track_copy_v4_overlay_sources.json"
const MANIFEST_PATH := "res://data/v076/native_run_candidate_sources_track_copy_v4.json"
const COLD_PATHS := [
	"res://scripts/v07_semantic/v07_unified_card_track_core.gd",
	"res://scripts/presentation/v076_native_actor_acquisition_checkpoint.gd",
	"res://scripts/presentation/v076_batch_combat_maintenance_pending.gd",
	"res://scripts/v074/track/v074_shared_sushi_track_core.gd",
	"res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd",
	"res://scripts/v073_runtime/v073_sample_runtime_owner.gd",
	"res://scripts/v075_runtime/v075_runtime_owner.gd"]
const ENTRIES := [
	"res://scenes/candidates/V076PlaytestHub.tscn", "res://scenes/main.tscn",
	"res://scenes/candidates/V076NativeEconomicSaveMain.tscn",
	"res://scenes/candidates/V076WarehouseFeedbackMain.tscn",
	"res://scenes/candidates/V076CombatFeedbackMain.tscn",
	"res://tests/v076_track_copy_v4_combat_hub_integration.gd"]

func _initialize() -> void:
	call_deferred("_start")

func _reject(reason: String) -> void:
	push_error("TRACK_COPY_V4_BOOTSTRAP: " + reason)
	quit(1)

func _start() -> void:
	var pack := OS.get_environment("V076_TRACK_COPY_PACK").replace("\\", "/")
	var expected := OS.get_environment("V076_TRACK_COPY_PACK_SHA256").to_lower()
	var entry := OS.get_environment("V076_TRACK_COPY_ENTRY")
	if not pack.begins_with("E:/SpaceSyndicateData/evidence/ae850e00e6a28132/track-copy-candidate-20261005/") or pack.contains("..") or expected.length() != 64 or not expected.is_valid_hex_number(false) or not ENTRIES.has(entry):
		_reject("candidate_path_or_digest_invalid")
		return
	for flag: String in ["V076_NATIVE_TRACK_FINGERPRINT_SINGLE_DETACH", "V076_NATIVE_PREPARE_LOCAL_READS", "V076_NATIVE_PREPARE_LOCAL_FULL_HASH"]:
		if OS.get_environment(flag) != "0":
			_reject("required_complete_validation_flag_" + flag)
			return
	if OS.get_environment("V076_NATIVE_REGISTRATION_REUSE") != "1":
		_reject("three_complete_prepare_baseline_flag")
		return
	for path: String in COLD_PATHS:
		if ResourceLoader.has_cached(path):
			_reject("game_script_was_already_cached_" + path)
			return
	if FileAccess.get_sha256(pack).to_lower() != expected or not ProjectSettings.load_resource_pack(pack, true):
		_reject("pack_hash_or_mount_failed")
		return
	var rows: Variant = JSON.parse_string(FileAccess.get_file_as_string(MAP_PATH))
	if not rows is Array or rows.is_empty():
		_reject("pack_map_invalid")
		return
	for row: Variant in rows:
		if not row is Dictionary or FileAccess.get_sha256("res://" + str(row.path)) != str(row.sha256):
			_reject("overlay_source_bytes_mismatch")
			return
	var guard: Script = load("res://scripts/v076/save/v076_native_run_source_binding_guard_candidate.gd")
	var closure: Dictionary = guard.call("inspect_manifest", MANIFEST_PATH)
	if closure.get("accepted") != true:
		_reject("runtime_source_closure_" + str(closure.get("reason_code")))
		return
	for path: String in COLD_PATHS:
		var script: Script = load(path)
		if script == null or script.resource_path != path or script.source_code.sha256_text() != FileAccess.get_sha256(path):
			_reject("compiled_script_source_identity_" + path)
			return
	var shared: Script = load(COLD_PATHS[3])
	if shared.get_base_script() != load(COLD_PATHS[0]):
		_reject("shared_track_base_identity")
		return
	set_meta("v076_track_copy_v4_source_fingerprint", closure.source_fingerprint)
	print("TRACK_COPY_V4_BOOTSTRAP|status=PASS|pack_sha256=%s|source_fingerprint=%s|sources=%s|cold_script_count=%s|entry=%s" % [expected, closure.source_fingerprint, closure.source_count, COLD_PATHS.size(), entry])
	if entry.ends_with(".gd"):
		var checker_script: Script = load(entry)
		var checker_class: Variant = checker_script.get_script_constant_map().get("TrackCopySemanticChecks")
		if not checker_class is Script:
			_reject("semantic_checker_missing")
			return
		var checker: Node = checker_class.new()
		root.add_child(checker)
		return
	var error := change_scene_to_file(entry)
	if error != OK:
		_reject("entry_load_" + str(error))
