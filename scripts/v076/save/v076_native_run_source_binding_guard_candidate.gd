extends RefCounted

# Closed local source binding. No URLs, credentials, object deserialization or uploads.
const MANIFEST_LIMIT := 131072
const SOURCE_LIMIT := 2097152
const SOURCE_TOTAL_LIMIT := 67108864
const REQUIRED_PATHS := ["scenes/main.tscn",
	"scenes/runtime/V075RuntimeComposition.tscn",
	"scripts/v075_runtime/v075_application_flow.gd",
	"scripts/v075_runtime/v075_runtime_owner.gd",
	"scripts/v075/runtime/v075_combat_runtime_owner.gd",
	"scripts/v076/simulation/v076_deterministic_kernel.gd",
	"scripts/v076/save/v076_native_run_file_store_candidate.gd",
	"scripts/v076/save/v076_native_economic_run_save_flow_candidate.gd",
	"scripts/v076/save/v076_native_economic_run_owner_candidate.gd",
	"scripts/v076/save/v076_native_economic_combat_save_candidate.gd",
	"scripts/v076/save/v076_native_run_save_candidate_controller.gd",
	"scripts/v076/save/v076_native_run_source_binding_guard_candidate.gd",
	"scenes/candidates/V076NativeEconomicSaveMain.tscn",
	"scenes/candidates/V076NativeRunSaveCandidate.tscn",
	"tools/launch_native_save_candidate.ps1",
	"Launch Native Save Candidate.cmd",
	"scripts/v076/economy/v076_native_commodity_save_section_candidate.gd",
	"scripts/v076/economy/v076_native_acquisition_participant_save_candidate.gd",
	"scripts/v076/save/v076_candidate_legacy_authority_codec.gd",
	"scripts/v076/save/v076_native_commodity_install_save_candidate.gd",
	"scripts/v076/save/v076_native_run_restore_menu_candidate.gd",
	"scripts/v076/save/v076_legacy_solar_save_section_candidate.gd"]


const GUI_MAIN := "res://scenes/candidates/V076NativeEconomicSaveGuiSuccessorMain.tscn"
const GUI_MANIFEST := "res://data/v076/native_run_candidate_sources_gui_successor_v1.json"
const DEV_MAIN := "res://scenes/candidates/V076NativeEconomicSaveDevMain.tscn"
const DEV_MANIFEST := "res://data/v076/native_run_candidate_sources_dev_v1.json"
const DEV_REQUIRED_PATHS := [
	"scenes/candidates/V076NativeEconomicSaveDevMain.tscn",
	"Launch Current Economic Save.cmd",
	"Launch Local Playtest.cmd",
	"tools/launch_unified_playtest.ps1",
	"scenes/ui/map/PlanetGlobeBackdrop.tscn",
	"scripts/ui/map/planet_globe_backdrop.gd",
	"shaders/v074_planet_surface.gdshader",
	"tools/local_storage_policy.psm1",
]
const DEV_ADDITIONAL_SOURCE_PATHS := [
	"shaders/v074_planet_surface.gdshader",
	"tools/local_storage_policy.psm1",
]
const ORIGINAL_CONTROLLER := "res://scripts/v076/save/v076_native_run_save_candidate_controller.gd"

static func native_save_main_identity_valid(root: Node) -> bool:
	if not is_instance_valid(root):
		return false
	if root.scene_file_path == "res://scenes/candidates/V076NativeEconomicSaveMain.tscn":
		return true
	if root.scene_file_path not in [GUI_MAIN, DEV_MAIN]:
		return false
	var expected_manifest := GUI_MANIFEST if root.scene_file_path == GUI_MAIN else DEV_MANIFEST
	var controller: Node = root.get_node_or_null("NativeRunSaveCandidate")
	if not is_instance_valid(controller):
		return false
	var controller_script: Script = controller.get_script() as Script
	return controller_script != null \
		and controller_script.resource_path == ORIGINAL_CONTROLLER \
		and controller.get("source_manifest_path") == expected_manifest


static func inspect_manifest(path: String) -> Dictionary:
	if not path.begins_with("res://") or path.contains("..") or path.contains("\\") or not path.ends_with(".json"):
		return _fail("candidate_source_manifest_namespace_invalid")
	if not FileAccess.file_exists(path):
		return _fail("candidate_source_manifest_missing")
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 1 or file.get_length() > MANIFEST_LIMIT:
		return _fail("candidate_source_manifest_size_invalid")
	var bytes := file.get_buffer(file.get_length())
	file.close()
	var text := bytes.get_string_from_utf8()
	if text.to_utf8_buffer() != bytes:
		return _fail("candidate_source_manifest_encoding_invalid")
	var parser := JSON.new()
	if parser.parse(text) != OK or not parser.data is Array:
		return _fail("candidate_source_manifest_shape_invalid")
	var rows := parser.data as Array
	var dev_manifest := path == DEV_MANIFEST
	if rows.size() < 100 or rows.size() > 256:
		return _fail("candidate_source_manifest_count_invalid")
	var seen: Dictionary = {}
	var total_bytes := 0
	for item in rows:
		if not item is Dictionary or item.size() != 2 or not item.has("path") or not item.has("sha256"):
			return _fail("candidate_source_manifest_row_invalid")
		var relative: Variant = item["path"]
		var digest: Variant = item["sha256"]
		if typeof(relative) != TYPE_STRING or typeof(digest) != TYPE_STRING or digest.length() != 64 or not digest.is_valid_hex_number(false):
			return _fail("candidate_source_manifest_row_invalid")
		if relative.is_empty() or relative.begins_with("/") or relative.contains("..") or relative.contains("\\") or relative.contains(":") or relative.contains("//") or seen.has(relative):
			return _fail("candidate_source_manifest_path_invalid")
		if relative.get_extension() not in ["gd", "tscn", "tres", "json", "godot", "ps1", "cmd"] \
				and (not dev_manifest or relative not in DEV_ADDITIONAL_SOURCE_PATHS):
			return _fail("candidate_source_manifest_extension_invalid")
		seen[relative] = true
		var resource_path: String = "res://" + relative
		var source := FileAccess.open(resource_path, FileAccess.READ)
		if source == null or source.get_length() < 1 or source.get_length() > SOURCE_LIMIT:
			return _fail("candidate_source_file_unavailable")
		var source_bytes := source.get_buffer(source.get_length())
		source.close()
		total_bytes += source_bytes.size()
		if total_bytes > SOURCE_TOTAL_LIMIT or _sha(source_bytes) != digest.to_lower():
			return _fail("candidate_source_file_hash_mismatch")
	var required_paths := REQUIRED_PATHS + DEV_REQUIRED_PATHS if dev_manifest else REQUIRED_PATHS
	for required in required_paths:
		if not seen.has(required):
			return _fail("candidate_source_required_binding_missing")
	var fingerprint := _sha(bytes)
	if dev_manifest:
		var user_path := ProjectSettings.globalize_path("user://").replace("\\", "/").trim_suffix("/").to_lower()
		var profile_suffix := "/%s/godot/app_userdata/太空辛迪加" % _dev_profile_name(fingerprint)
		if not user_path.begins_with("e:/spacesyndicatedata/profiles/") or not user_path.ends_with(profile_suffix):
			return _fail("candidate_source_dev_profile_mismatch")
	return {"accepted": true, "reason_code": "candidate_source_closure_verified",
		"source_fingerprint": fingerprint, "source_count": rows.size(), "source_bytes": total_bytes}


static func _dev_profile_name(fingerprint: String) -> String:
	# Lowercase unpadded Base32 matches the Windows launcher and preserves all 256 bits.
	const ALPHABET := "abcdefghijklmnopqrstuvwxyz234567"
	var profile_name := "s-"
	var value := 0
	var bits := 0
	for byte in fingerprint.hex_decode():
		value = (value << 8) | byte
		bits += 8
		while bits >= 5:
			bits -= 5
			profile_name += ALPHABET[(value >> bits) & 31]
		value &= (1 << bits) - 1
	if bits > 0:
		profile_name += ALPHABET[(value << (5 - bits)) & 31]
	return profile_name


static func _sha(bytes: PackedByteArray) -> String:
	var hash := HashingContext.new()
	if hash.start(HashingContext.HASH_SHA256) != OK or hash.update(bytes) != OK:
		return ""
	return hash.finish().hex_encode()


static func _fail(reason: String) -> Dictionary:
	return {"accepted": false, "reason_code": reason, "source_fingerprint": ""}
