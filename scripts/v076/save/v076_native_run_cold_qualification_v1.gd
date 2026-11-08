extends RefCounted
## Local candidate qualification only. Original per-part guard and all access
## policies remain authoritative; this does not grant release or asset provenance.
const BaseGuard := preload("res://scripts/v076/save/v076_native_run_source_binding_guard_candidate.gd")
const ROOT_PATH := "res://data/v076/native_run_cold_qa_qualification_v1.json"
const SCOPE := "local_native_save_cold_process_20261016_v1"
const PART_PATHS := ["res://data/v076/native_run_cold_qa_sources_part_a_v1.json", "res://data/v076/native_run_cold_qa_sources_part_b_v1.json", "res://data/v076/native_run_cold_qa_sources_part_c_v1.json", "res://data/v076/native_run_cold_qa_sources_part_d_v1.json"]
const AUXILIARY_PATHS := [
	"assets/third_party/commercial/planet/naejimer_planet_generator/processed/space_syndicate_planet_body.gdshader",
	"assets/third_party/commercial/planet/naejimer_planet_generator/processed/space_syndicate_planet_clouds.gdshader",
	"assets/third_party/commercial/planet/naejimer_planet_generator/processed/space_syndicate_planet_atmosphere.gdshader",
	"shaders/v074_planet_surface.gdshader", "shaders/card_illustration_treatment.gdshader"]
const REQUIRED_ADDITIONAL := [
	"scripts/v076/save/v076_native_run_cold_qualification_v1.gd",
	"scripts/v076/save/v076_native_run_cold_qa_controller_v1.gd",
	"scripts/v076/save/v076_native_run_disk_cold_qa_driver_v1.gd",
	"tests/v076_native_run_disk_cold_process_qa_v1.gd",
	"scenes/candidates/V076NativeRunColdQualifiedBench.tscn"]
const ROOT_FIELDS := ["schema", "scope", "unique_source_count", "parts", "auxiliary_sources"]

static func inspect_manifest(path: String, expected_qualification_sha256: String) -> Dictionary:
	if path != ROOT_PATH or not _sha_valid(expected_qualification_sha256):
		return _fail("candidate_source_cold_qualification_context_invalid")
	var root_read := _read_source(path, BaseGuard.MANIFEST_LIMIT)
	if root_read.get("accepted") != true or root_read.get("sha256") != expected_qualification_sha256:
		return _fail("candidate_source_cold_root_hash_mismatch")
	var bytes: PackedByteArray = root_read.bytes
	var text := bytes.get_string_from_utf8()
	if text.to_utf8_buffer() != bytes:
		return _fail("candidate_source_cold_root_encoding_invalid")
	var value: Variant = JSON.parse_string(text)
	if not value is Dictionary or not _closed(value, ROOT_FIELDS):
		return _fail("candidate_source_cold_root_shape_invalid")
	var document: Dictionary = value
	if document.schema != "V076NativeColdQualificationV1" or document.scope != SCOPE \
			or not _count_valid(document.unique_source_count) \
			or document.unique_source_count < 100 or document.unique_source_count > 963 \
			or not document.parts is Array or document.parts.size() != 4 \
			or not document.auxiliary_sources is Array or document.auxiliary_sources.size() != AUXILIARY_PATHS.size():
		return _fail("candidate_source_cold_root_contract_invalid")
	var union: Dictionary = {}
	var part_witnesses: Array = []
	for index in range(PART_PATHS.size()):
		var part: Variant = document.parts[index]
		if not part is Dictionary or not _closed(part, ["path", "sha256"]) \
				or part.path != PART_PATHS[index] or not _sha_valid(part.sha256):
			return _fail("candidate_source_cold_part_identity_invalid")
		var part_read := _read_source(part.path, BaseGuard.MANIFEST_LIMIT)
		if part_read.get("accepted") != true or part_read.get("sha256") != part.sha256:
			return _fail("candidate_source_cold_part_hash_mismatch")
		var original: Dictionary = BaseGuard.inspect_manifest(part.path)
		if original.get("accepted") != true:
			return _fail("candidate_source_cold_original_part_rejected:" + str(original.get("reason_code", "unknown")))
		if original.get("source_fingerprint") != part.sha256:
			return _fail("candidate_source_cold_part_changed_during_original_guard")
		var part_bytes: PackedByteArray = part_read.bytes
		var part_text := part_bytes.get_string_from_utf8()
		if part_text.to_utf8_buffer() != part_bytes:
			return _fail("candidate_source_cold_part_encoding_invalid")
		var rows: Variant = JSON.parse_string(part_text)
		if not rows is Array or rows.size() != int(original.get("source_count", -1)):
			return _fail("candidate_source_cold_part_count_mismatch")
		for row in rows:
			if not row is Dictionary or not _closed(row, ["path", "sha256"]):
				return _fail("candidate_source_cold_part_row_invalid")
			var relative: String = row.path
			if "res://" + relative == ROOT_PATH or "res://" + relative in PART_PATHS:
				return _fail("candidate_source_cold_manifest_self_reference")
			if union.has(relative) and (relative not in BaseGuard.REQUIRED_PATHS or union[relative] != row.sha256):
				return _fail("candidate_source_cold_unexpected_part_overlap")
			union[relative] = row.sha256
		part_witnesses.append({"path": part.path, "sha256": part.sha256, "original_guard": original})
	var total_bytes := 0
	for relative in union:
		var source_read := _read_source("res://" + str(relative), BaseGuard.SOURCE_LIMIT)
		if source_read.get("accepted") != true or source_read.get("sha256") != str(union[relative]).to_lower():
			return _fail("candidate_source_cold_union_file_changed")
		total_bytes += (source_read.bytes as PackedByteArray).size()
		if total_bytes > BaseGuard.SOURCE_TOTAL_LIMIT:
			return _fail("candidate_source_cold_unique_total_limit")
	for required in REQUIRED_ADDITIONAL:
		if not union.has(required):
			return _fail("candidate_source_cold_required_new_source_missing")
	var auxiliary_seen: Dictionary = {}
	for row in document.auxiliary_sources:
		if not row is Dictionary or not _closed(row, ["path", "sha256"]) \
				or typeof(row.path) != TYPE_STRING or row.path not in AUXILIARY_PATHS \
				or auxiliary_seen.has(row.path) or union.has(row.path) or not _sha_valid(row.sha256):
			return _fail("candidate_source_cold_auxiliary_identity_invalid")
		var auxiliary_read := _read_source("res://" + str(row.path), BaseGuard.SOURCE_LIMIT)
		if auxiliary_read.get("accepted") != true or auxiliary_read.get("sha256") != row.sha256:
			return _fail("candidate_source_cold_auxiliary_hash_mismatch")
		total_bytes += (auxiliary_read.bytes as PackedByteArray).size()
		if total_bytes > BaseGuard.SOURCE_TOTAL_LIMIT:
			return _fail("candidate_source_cold_unique_total_limit")
		auxiliary_seen[row.path] = row.sha256
	if union.size() + auxiliary_seen.size() != document.unique_source_count:
		return _fail("candidate_source_cold_unique_count_mismatch")
	for part in document.parts:
		if FileAccess.get_sha256(part.path) != part.sha256:
			return _fail("candidate_source_cold_part_changed_after_validation")
	if FileAccess.get_sha256(path) != expected_qualification_sha256:
		return _fail("candidate_source_cold_root_changed_after_validation")
	return {"accepted": true, "reason_code": "candidate_cold_source_closure_verified", "scope": SCOPE,
		"source_fingerprint": expected_qualification_sha256, "source_count": union.size() + auxiliary_seen.size(),
		"source_bytes": total_bytes, "parts": part_witnesses, "auxiliary_source_count": auxiliary_seen.size(),
		"original_per_manifest_limit": 256, "asset_provenance_qualified": false, "release_qualified": false}

static func _read_source(path: String, maximum: int) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"accepted": false}
	var length := file.get_length()
	if length < 1 or length > maximum:
		file.close()
		return {"accepted": false}
	var bytes := file.get_buffer(length)
	file.close()
	if bytes.size() != length:
		return {"accepted": false}
	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA256) != OK or context.update(bytes) != OK:
		return {"accepted": false}
	return {"accepted": true, "bytes": bytes, "sha256": context.finish().hex_encode()}

static func _count_valid(value: Variant) -> bool:
	if value is int:
		return value >= 100 and value <= 963
	return value is float and is_finite(value) and value == floor(value) and value >= 100.0 and value <= 963.0
static func _sha_valid(value: Variant) -> bool:
	return value is String and value.length() == 64 and value.is_valid_hex_number(false) and value == value.to_lower()

static func _closed(value: Dictionary, fields: Array) -> bool:
	if value.size() != fields.size():
		return false
	for field in fields:
		if not value.has(field):
			return false
	return true

static func _fail(reason: String) -> Dictionary:
	return {"accepted": false, "reason_code": reason, "source_fingerprint": "", "release_qualified": false}
