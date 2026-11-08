extends RefCounted
## Isolated authority-secret whole-run bundle IO. Runtime validation/import is separate; this IO alone does not enable Continue.
const Codec = preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const CandidateLegacyCodec = preload("res://scripts/v076/save/v076_candidate_legacy_authority_codec.gd")
const WIRE = preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const SCHEMA := "V076NativeRunFileCandidateV1"
const SCOPE := "native_economic_run_candidate"
const SAVE_PATH := "user://native_run_candidate/run-v1.save"
const TEMP_PATH := SAVE_PATH + ".pending"
const PREVIOUS_PREFIX := SAVE_PATH + ".previous-"
const E_PROFILE_ROOT := "E:/SpaceSyndicateData/profiles/"
const MAX_SECTION_BYTES := 12582912
const MAX_FILE_BYTES := 16777216
const MAX_PREVIOUS_FILES := 8
const FIELDS := ["schema", "scope", "whole_run_resume", "source_fingerprint", "bundle_fingerprint", "payload_base64", "payload_sha256", "payload_bytes", "envelope_fingerprint"]
var _busy := false
func candidate_write_run(section: Dictionary, source_fp: String) -> Dictionary:
	return _write_guarded(section, source_fp, false)
func candidate_read_run(source_fp: String) -> Dictionary:
	if not _sha_valid(source_fp):
		return _out(false, "source_fingerprint_invalid")
	return _read_file(SAVE_PATH, source_fp)
# QA-only injection; not connected to any player control.
func _write_run_qa(section: Dictionary, source_fp: String, before_replace: bool) -> Dictionary:
	return _write_guarded(section, source_fp, before_replace)
func _write_guarded(section: Dictionary, source_fp: String, before_replace: bool) -> Dictionary:
	if _busy:
		return _out(false, "section_io_busy")
	_busy = true
	var result := _write(section, source_fp, before_replace)
	_busy = false
	return result
func _write(section: Dictionary, source_fp: String, before_replace: bool) -> Dictionary:
	if not _sha_valid(source_fp) or section.is_empty() or not _bounded_depth(section, 64):
		return _out(false, "section_source_or_payload_invalid")
	if CandidateLegacyCodec.validate(section).get("valid") != true or not WIRE.pure(section):
		return _out(false, "section_not_closed_authority_data")
	var raw := var_to_bytes(section) # No object serialization; preserve Dictionary insertion order.
	if raw.is_empty() or raw.size() > MAX_SECTION_BYTES:
		return _out(false, "section_invalid_or_over_size")
	var envelope := {"schema": SCHEMA, "scope": SCOPE, "whole_run_resume": false,
		"source_fingerprint": source_fp, "bundle_fingerprint": CandidateLegacyCodec.fingerprint(section),
		"payload_base64": Marshalls.raw_to_base64(raw), "payload_sha256": _bytes_sha(raw), "payload_bytes": raw.size()}
	envelope["envelope_fingerprint"] = Codec.fingerprint(envelope)
	var serialized := Codec.serialize(envelope)
	if serialized.get("valid") != true:
		return _out(false, "envelope_invalid")
	var bytes: PackedByteArray = str(serialized.serialized).to_utf8_buffer()
	if bytes.size() > MAX_FILE_BYTES:
		return _out(false, "file_over_size")
	for path in [SAVE_PATH, TEMP_PATH]:
		var reason := _path_reason(path)
		if not reason.is_empty():
			return _out(false, reason)
	if _exists(TEMP_PATH):
		return _out(false, "pending_file_exists_requires_recovery")
	var old: Dictionary = {}
	var previous := ""
	if _exists(SAVE_PATH):
		old = _read_file(SAVE_PATH, "") # Verify our schema, even across source versions.
		if old.get("accepted") != true:
			return _out(false, "existing_destination_not_owned_valid_section")
		if old.bytes == bytes:
			return _out(true, "section_already_saved")
		previous = PREVIOUS_PREFIX + str(old.file_fingerprint)
		var prior_reason := _path_reason(previous)
		if not prior_reason.is_empty():
			return _out(false, prior_reason)
		if _exists(previous):
			return _out(false, "previous_backup_exists_requires_recovery")
		var history_dir := DirAccess.open(ProjectSettings.globalize_path(SAVE_PATH).get_base_dir())
		if history_dir == null:
			return _out(false, "previous_directory_unavailable")
		var previous_count := 0
		for saved_name in history_dir.get_files():
			if saved_name.begins_with(SAVE_PATH.get_file() + ".previous-"):
				previous_count += 1
		if previous_count >= MAX_PREVIOUS_FILES:
			return _out(false, "previous_history_limit_requires_recovery")
	var absolute := ProjectSettings.globalize_path(SAVE_PATH)
	if DirAccess.make_dir_recursive_absolute(absolute.get_base_dir()) != OK:
		return _out(false, "section_directory_create_failed")
	if not _path_reason(TEMP_PATH).is_empty():
		return _out(false, "path_changed_before_write")
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		return _out(false, "temporary_open_failed")
	file.store_buffer(bytes)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		return _out(false, "temporary_write_failed_preserved")
	var staged := _read_file(TEMP_PATH, source_fp)
	if staged.get("accepted") != true or staged.get("bytes") != bytes:
		return _out(false, "temporary_strict_readback_failed_preserved")
	if before_replace:
		_remove_owned_temp(bytes)
		return _out(false, "qa_before_replace")
	if not _path_reason(SAVE_PATH).is_empty() or not _path_reason(TEMP_PATH).is_empty():
		return _out(false, "path_changed_before_replace")
	if not old.is_empty():
		var current := _read_file(SAVE_PATH, "")
		if current.get("accepted") != true or current.get("bytes") != old.bytes:
			return _out(false, "destination_changed_before_replace")
		if not _path_reason(previous).is_empty() or _exists(previous):
			return _out(false, "previous_path_changed")
		if DirAccess.rename_absolute(absolute, ProjectSettings.globalize_path(previous)) != OK:
			return _out(false, "previous_park_failed")
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(TEMP_PATH), absolute) != OK:
		var restored := old.is_empty() or _restore_previous(previous, old.bytes)
		_remove_owned_temp(bytes)
		return _out(false, "install_failed_previous_restored" if restored else "install_failed_recovery_required")
	var installed := _read_file(SAVE_PATH, source_fp)
	if installed.get("accepted") != true or installed.get("bytes") != bytes:
		return _out(false, "installed_readback_failed_previous_preserved")
	return _out(true, "native_section_saved")
func _read_file(path: String, expected_source: String) -> Dictionary:
	var reason := _path_reason(path)
	if not reason.is_empty():
		return _out(false, reason)
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _out(false, "section_file_unavailable")
	var size := file.get_length()
	if size <= 0 or size > MAX_FILE_BYTES:
		file.close()
		return _out(false, "section_file_size_invalid")
	var bytes := file.get_buffer(size)
	file.close()
	if bytes.size() != size or not _strict_utf8_bytes_valid(bytes):
		return _out(false, "section_file_bytes_invalid")
	var text := bytes.get_string_from_utf8()
	if bytes.size() != size or text.to_utf8_buffer() != bytes or not _bounded_json(text):
		return _out(false, "section_file_bytes_invalid")
	var parsed := Codec.deserialize(text, text.sha256_text())
	if parsed.get("valid") != true or not parsed.get("value") is Dictionary:
		return _out(false, "section_file_noncanonical")
	var envelope: Dictionary = parsed.value
	if envelope.size() != FIELDS.size():
		return _out(false, "section_envelope_fields_invalid")
	for field in FIELDS:
		if not envelope.has(field):
			return _out(false, "section_envelope_fields_invalid")
	if envelope.schema != SCHEMA or envelope.scope != SCOPE or typeof(envelope.whole_run_resume) != TYPE_BOOL or envelope.whole_run_resume != false \
		or not envelope.source_fingerprint is String or not _sha_valid(envelope.source_fingerprint) \
		or (not expected_source.is_empty() and envelope.source_fingerprint != expected_source) \
		or not envelope.bundle_fingerprint is String or not envelope.envelope_fingerprint is String \
		or not envelope.payload_base64 is String or not envelope.payload_sha256 is String or not _sha_valid(envelope.payload_sha256) \
		or not envelope.payload_bytes is int or envelope.payload_bytes <= 0 or envelope.payload_bytes > MAX_SECTION_BYTES:
		return _out(false, "section_envelope_context_invalid")
	var unsealed := envelope.duplicate(true)
	unsealed.erase("envelope_fingerprint")
	if envelope.envelope_fingerprint != Codec.fingerprint(unsealed):
		return _out(false, "section_envelope_fingerprint_invalid")
	if not _b64_valid(envelope.payload_base64) or envelope.payload_base64.length() > 16777216:
		return _out(false, "section_payload_base64_invalid")
	var raw := Marshalls.base64_to_raw(envelope.payload_base64)
	if raw.size() != envelope.payload_bytes or _bytes_sha(raw) != envelope.payload_sha256 \
		or Marshalls.raw_to_base64(raw) != envelope.payload_base64:
		return _out(false, "section_payload_bytes_fingerprint_invalid")
	var section: Variant = bytes_to_var(raw) # Object-disabled decode, not bytes_to_var_with_objects.
	if not section is Dictionary or section.is_empty() or not _bounded_depth(section, 64) \
		or CandidateLegacyCodec.validate(section).get("valid") != true or not WIRE.pure(section) \
		or CandidateLegacyCodec.fingerprint(section) != envelope.bundle_fingerprint or var_to_bytes(section) != raw:
		return _out(false, "section_payload_authority_invalid")
	var result := _out(true, "native_section_read")
	result["bundle"] = section.duplicate(true) # Authority-only; original insertion order retained.
	result["source_fingerprint"] = envelope.source_fingerprint
	result["bundle_fingerprint"] = envelope.bundle_fingerprint
	result["file_fingerprint"] = text.sha256_text()
	result["bytes"] = bytes
	return result
static func _strict_utf8_bytes_valid(bytes: PackedByteArray) -> bool:
	# Validate scalar encoding before Godot's decoder can emit replacement diagnostics.
	var cursor: int = 0
	var length: int = bytes.size()
	while cursor < length:
		var lead: int = bytes[cursor]
		if lead <= 0x7f:
			cursor += 1
			continue
		var trailing: int = 0
		var second_min: int = 0x80
		var second_max: int = 0xbf
		if lead >= 0xc2 and lead <= 0xdf:
			trailing = 1
		elif lead >= 0xe0 and lead <= 0xef:
			trailing = 2
			if lead == 0xe0:
				second_min = 0xa0
			elif lead == 0xed:
				second_max = 0x9f
		elif lead >= 0xf0 and lead <= 0xf4:
			trailing = 3
			if lead == 0xf0:
				second_min = 0x90
			elif lead == 0xf4:
				second_max = 0x8f
		else:
			return false
		if cursor + trailing >= length:
			return false
		var second: int = bytes[cursor + 1]
		if second < second_min or second > second_max:
			return false
		for offset in range(2, trailing + 1):
			var continuation: int = bytes[cursor + offset]
			if continuation < 0x80 or continuation > 0xbf:
				return false
		cursor += trailing + 1
	return true

func _path_reason(path: String) -> String:
	var allowed := path in [SAVE_PATH, TEMP_PATH]
	if path.begins_with(PREVIOUS_PREFIX):
		allowed = _sha_valid(path.substr(PREVIOUS_PREFIX.length()))
	if not allowed or path.contains("..") or path.contains("\\"): return "section_namespace_invalid"
	var absolute := ProjectSettings.globalize_path(path).replace("\\", "/")
	if not absolute.begins_with(E_PROFILE_ROOT) or absolute.contains(".."): return "section_profile_must_be_on_e"
	var cursor := "E:/"
	var parts := absolute.substr(3).split("/", false)
	for index in range(parts.size()):
		var directory := DirAccess.open(cursor)
		if directory == null: return "section_path_parent_unavailable"
		var part := parts[index]
		if part in [".", ".."] or part.contains(":") or directory.is_link(part): return "section_path_link_or_segment_forbidden"
		var is_directory := directory.dir_exists(part)
		var is_file := directory.file_exists(part)
		if not is_directory and not is_file:
			return "" # A missing subtree cannot contain an existing link; recheck after creation.
		if index < parts.size() - 1 and not is_directory: return "section_path_parent_not_directory"
		if index == parts.size() - 1 and is_directory: return "section_destination_is_directory"
		cursor = cursor.path_join(part)
	return ""
func _exists(path: String) -> bool:
	return FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path))
func _remove_owned_temp(expected: PackedByteArray) -> void:
	var existing := _read_file(TEMP_PATH, "")
	if existing.get("accepted") == true and existing.get("bytes") == expected:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_PATH))
func _restore_previous(previous: String, expected: PackedByteArray) -> bool:
	if _exists(SAVE_PATH) or not _path_reason(SAVE_PATH).is_empty(): return false
	var saved := _read_file(previous, "")
	if saved.get("accepted") != true or saved.get("bytes") != expected: return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(previous), ProjectSettings.globalize_path(SAVE_PATH)) == OK
static func _bounded_depth(value: Variant, budget: int) -> bool:
	if budget < 0: return false
	if value is Dictionary:
		for child in value.values():
			if not _bounded_depth(child, budget - 1): return false
	elif value is Array:
		for child in value:
			if not _bounded_depth(child, budget - 1): return false
	return true
static func _bounded_json(text: String) -> bool:
	var depth := 0
	var quoted := false
	var escaped := false
	for character in text:
		if quoted:
			if escaped:
				escaped = false
			elif character == "\\":
				escaped = true
			elif character == '"':
				quoted = false
		elif character == '"':
			quoted = true
		elif character in ["[", "{"]:
			depth += 1
			if depth > 80: return false
		elif character in ["]", "}"]:
			depth -= 1
			if depth < 0: return false
	return depth == 0 and not quoted
static func _bytes_sha(bytes: PackedByteArray) -> String:
	var digest := HashingContext.new()
	if digest.start(HashingContext.HASH_SHA256) != OK or digest.update(bytes) != OK: return ""
	return digest.finish().hex_encode()
static func _b64_valid(value: String) -> bool:
	if value.is_empty() or value.length() % 4 != 0: return false
	var padding := 0
	for index in range(value.length()):
		var character := value[index]
		if character == "=":
			padding += 1
			if index < value.length() - 2 or padding > 2: return false
		elif padding > 0 or not "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/".contains(character): return false
	return true
static func _sha_valid(value: String) -> bool:
	if value.length() != 64: return false
	for character in value:
		if not "0123456789abcdefABCDEF".contains(character): return false
	return true
static func _out(accepted: bool, reason: String) -> Dictionary:
	return {"accepted": accepted, "reason_code": reason, "scope": SCOPE,
		"privacy_scope": "authority_secret", "whole_run_resume": false, "save_continue_enabled": false}