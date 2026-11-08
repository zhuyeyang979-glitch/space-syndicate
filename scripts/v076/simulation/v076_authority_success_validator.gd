extends RefCounted
## Complete fresh authority validation for the native Kernel success path.
## No verdict/state/projection is retained. Original Codec handles every fallback.
const Codec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const SOURCE_PATH := "res://scripts/v076/simulation/v076_authority_success_validator.gd"
const _SOURCE_DIGEST := "ADF9D352FBB65B95370009E70EA6FD01FB33B2B39F1A2D92ECEB4CCC8440FF8F"
const CODEC_DIGEST := "408F415D96E79F718EF40059C84E7BCF759B1FDAFA6F8EA43AD7A3EA8B6E0D2E"
const MAX_DEPTH := 192
const MAX_VALUES := 100000
static var _successes: int = 0
static var _fallbacks: int = 0

static func snapshot() -> Dictionary:
	return {"complete_validation_successes": _successes, "original_fallbacks": _fallbacks}

static func fingerprint(value: Variant) -> String:
	if _qualified() and _valid_without_paths(value, {}, PackedInt32Array([MAX_VALUES]), 0):
		_successes += 1
		# Same writer, options and full projection as Codec.serialize.
		return JSON.stringify(value, "", true).sha256_text()
	_fallbacks += 1
	return Codec.fingerprint(value)

static func _qualified() -> bool:
	if not Thread.is_main_thread():
		return false
	var program: Script = load(SOURCE_PATH)
	if program == null or program.resource_path != SOURCE_PATH:
		return false
	var source: String = program.source_code
	var declaration: String = 'const _SOURCE_DIGEST := "' + _SOURCE_DIGEST + '"'
	if source.replace(declaration, 'const _SOURCE_DIGEST := ""').sha256_text().to_upper() != _SOURCE_DIGEST:
		return false
	if FileAccess.get_sha256(SOURCE_PATH).to_upper() != source.sha256_text().to_upper():
		return false
	var codec_program: Script = Codec
	if codec_program != load("res://scripts/v076/simulation/v076_authority_state_codec.gd"):
		return false
	if codec_program.source_code.sha256_text().to_upper() != CODEC_DIGEST or FileAccess.get_sha256(codec_program.resource_path).to_upper() != CODEC_DIGEST:
		return false
	# The field-name classification can be reused only within this invocation
	# and only with the exact immutable original policy.
	var policy: Dictionary = Codec.FORBIDDEN_PRESENTATION_KEYS
	return policy.is_read_only() and policy == {
		"animation": true, "camera": true, "engine_frame": true, "frame_delta": true,
		"presentation": true, "render": true, "screen": true, "ui": true, "visual": true,
	} and Codec.MAX_SAFE_INTEGER == 9_007_199_254_740_991

static func _typed_array_supported(value: Array) -> bool:
	return not value.is_typed() or (value.get_typed_script() == null and str(value.get_typed_class_name()).is_empty() and value.get_typed_builtin() in [TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_ARRAY, TYPE_DICTIONARY])

static func _typed_dictionary_supported(value: Dictionary) -> bool:
	return not value.is_typed() or (value.get_typed_key_script() == null and value.get_typed_value_script() == null and str(value.get_typed_key_class_name()).is_empty() and str(value.get_typed_value_class_name()).is_empty() and value.get_typed_key_builtin() in [TYPE_NIL, TYPE_STRING] and value.get_typed_value_builtin() in [TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_ARRAY, TYPE_DICTIONARY])

static func _valid_without_paths(value: Variant, key_verdicts: Dictionary, budget: PackedInt32Array, depth: int) -> bool:
	budget[0] -= 1
	if depth > MAX_DEPTH or budget[0] < 0:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_STRING:
			return true
		TYPE_INT:
			return int(value) >= -Codec.MAX_SAFE_INTEGER and int(value) <= Codec.MAX_SAFE_INTEGER
		TYPE_ARRAY:
			var items := value as Array
			if not _typed_array_supported(items):
				return false
			for child: Variant in items:
				if not _valid_without_paths(child, key_verdicts, budget, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			var fields := value as Dictionary
			if not _typed_dictionary_supported(fields):
				return false
			for key: Variant in fields:
				if typeof(key) != TYPE_STRING:
					return false
				if not key_verdicts.has(key):
					key_verdicts[key] = Codec._presentation_key_forbidden(key)
				if bool(key_verdicts[key]) or not _valid_without_paths(fields[key], key_verdicts, budget, depth + 1):
					return false
			return true
		_:
			return false
