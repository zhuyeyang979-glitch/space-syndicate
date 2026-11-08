extends RefCounted

## Candidate-only portable wrapper for the original v07 Solar save DTO.
## The original authority permits finite floats; all original values, Variant
## types, dictionary order and native fingerprints remain inside exact bytes.
## Only this named domain accepts the bounded primitive tree below. No general
## Codec/Kernel exception, Object decode or player payload is introduced.
const Solar := preload("res://scripts/v07_semantic/v07_solar_victory_core.gd")
const Wire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const Codec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const SCHEMA := "V076LegacySolarSaveSectionCandidateV1"
const SCOPE := "original_v07_solar_authority_only"
const ENCODING := "godot_variant_no_objects_v1"
const FIELDS := ["schema", "scope", "privacy_scope", "encoding", "raw_length", "raw_sha256", "raw_base64", "source_state_fingerprint", "native_save_fingerprint"]
const MAX_RAW_BYTES := 524288
const MAX_BASE64_CHARS := 699052
const MAX_TREE_DEPTH := 48
const MAX_TREE_NODES := 65536

static func pack(native_save: Dictionary) -> Dictionary:
	if not _bounded_original_primitives(native_save):
		return _reject("solar_save_nonportable_primitive")
	if Solar.from_save_state(native_save).is_empty():
		return _reject("solar_save_original_contract_invalid")
	var raw: PackedByteArray = var_to_bytes(native_save)
	if raw.is_empty() or raw.size() > MAX_RAW_BYTES:
		return _reject("solar_save_raw_size_invalid")
	var section: Dictionary = {
		"schema": SCHEMA, "scope": SCOPE, "privacy_scope": "authority_secret",
		"encoding": ENCODING, "raw_length": raw.size(), "raw_sha256": _sha256(raw),
		"raw_base64": Marshalls.raw_to_base64(raw),
		"source_state_fingerprint": native_save.source_state_fingerprint,
		"native_save_fingerprint": native_save.save_fingerprint,
	}
	var checked: Dictionary = unpack(section)
	if not bool(checked.get("accepted", false)):
		return checked
	if var_to_bytes(checked.native_save) != raw:
		return _reject("solar_save_pack_exact_bytes_mismatch")
	return {"accepted": true, "reason_code": "solar_save_original_bytes_packed", "section": section}

static func unpack(section: Dictionary) -> Dictionary:
	if not Wire.closed(section, FIELDS) or not bool(Codec.validate(section).get("valid", false)) \
			or section.schema != SCHEMA or section.scope != SCOPE \
			or section.privacy_scope != "authority_secret" or section.encoding != ENCODING:
		return _reject("solar_save_closed_wrapper_invalid")
	if not Wire.integer(section.raw_length, 1, MAX_RAW_BYTES) \
			or not _fingerprint(section.raw_sha256) \
			or not _fingerprint(section.source_state_fingerprint) \
			or not _fingerprint(section.native_save_fingerprint) \
			or typeof(section.raw_base64) != TYPE_STRING \
			or section.raw_base64.is_empty() or section.raw_base64.length() > MAX_BASE64_CHARS:
		return _reject("solar_save_wrapper_bounds_invalid")
	var raw: PackedByteArray = Marshalls.base64_to_raw(section.raw_base64)
	if raw.size() != section.raw_length or raw.size() > MAX_RAW_BYTES \
			or _sha256(raw) != section.raw_sha256 \
			or Marshalls.raw_to_base64(raw) != section.raw_base64:
		return _reject("solar_save_raw_integrity_invalid")
	# Default bytes_to_var is explicitly object-disabled. Do not use its
	# _with_objects counterpart or reconstruct Objects from IDs.
	var decoded: Variant = bytes_to_var(raw)
	if typeof(decoded) != TYPE_DICTIONARY or not _bounded_original_primitives(decoded):
		return _reject("solar_save_decoded_primitive_invalid")
	var native_save: Dictionary = decoded
	if native_save.get("source_state_fingerprint") != section.source_state_fingerprint \
			or native_save.get("save_fingerprint") != section.native_save_fingerprint \
			or var_to_bytes(native_save) != raw:
		return _reject("solar_save_native_seal_or_bytes_mismatch")
	var restored: Dictionary = Solar.from_save_state(native_save)
	if restored.is_empty():
		return _reject("solar_save_original_restore_rejected")
	return {
		"accepted": true, "reason_code": "solar_save_original_bytes_validated",
		"native_save": native_save, "restored_state": restored,
	}

static func _bounded_original_primitives(value: Variant) -> bool:
	return _primitive_tree(value, 0, [0])

static func _primitive_tree(value: Variant, depth: int, budget: Array) -> bool:
	budget[0] += 1
	if depth > MAX_TREE_DEPTH or budget[0] > MAX_TREE_NODES:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT:
			return true
		TYPE_FLOAT:
			return is_finite(value)
		TYPE_STRING:
			return value.length() <= MAX_RAW_BYTES
		TYPE_ARRAY:
			for child in value:
				if not _primitive_tree(child, depth + 1, budget):
					return false
			return true
		TYPE_DICTIONARY:
			for key in value:
				if typeof(key) != TYPE_STRING or key.length() > MAX_RAW_BYTES \
						or not _primitive_tree(value[key], depth + 1, budget):
					return false
			return true
	return false

static func _sha256(raw: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(raw)
	return context.finish().hex_encode()

static func _fingerprint(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING or value.length() != 64:
		return false
	for index in range(value.length()):
		var code: int = value.unicode_at(index)
		if not ((code >= 48 and code <= 57) or (code >= 97 and code <= 102)):
			return false
	return true

static func _reject(reason: String) -> Dictionary:
	return {"accepted": false, "reason_code": reason}
