extends SceneTree

const OldWire := preload("res://tests/fixtures/semantic_wire_old_canonical_reference.gd")
const Candidate := preload("res://tests/fixtures/semantic_wire_entry_local_candidate.gd")
const BaselineWire := preload("res://tests/fixtures/semantic_wire_b767_entry_reference.gd")

var _checks: int = 0
var _failures: Array[String] = []
var _blocked: Array[String] = []
var _rows: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_small_boundaries()
	_test_copy_boundaries()
	for depth in [512, 513, 1024, 1025]:
		if depth + 32 >= int(ProjectSettings.get_setting("debug/settings/gdscript/max_call_stack", 1024)):
			_blocked.append("depth %d requires startup debug/settings/gdscript/max_call_stack >= %d; not executed" % [depth, depth + 33])
			continue
		for shape in ["array", "dictionary", "alternating"]:
			_test_depth(depth, shape)
	var status: String = "FAIL" if not _failures.is_empty() else ("INCOMPLETE" if not _blocked.is_empty() else "PASS")
	print("SEMANTIC_WIRE_ENTRY_LOCAL_DEEP_V2_EXACT_PARITY_TEST|status=%s|passed=%d|total=%d|details=%s|blocked=%s" % [status, _checks - _failures.size(), _checks, JSON.stringify(_failures), JSON.stringify(_blocked)])
	print("SEMANTIC_WIRE_ENTRY_LOCAL_DEEP_V2_EXACT_PARITY_COST|%s" % JSON.stringify({"component_only": true, "fluidity_proven": false, "rows": _rows}))
	quit(1 if not _failures.is_empty() else (2 if not _blocked.is_empty() else 0))


func _test_small_boundaries() -> void:
	var control: String = ""
	for scalar in range(1, 32):
		control += String.chr(scalar)
	control += String.chr(0x2028) + String.chr(0x2029) + String.chr(0x10ffff)
	var ordered: Dictionary = {
		String.chr(0x10000): "astral", String.chr(0xe000): "bmp", "z": control,
		"a\\\"/\n": [OldWire.MAX_SAFE_INTEGER, -OldWire.MAX_SAFE_INTEGER, 2147483648, 4294967296],
		"é": "NFC", "e\u0301": "NFD", "": false,
	}
	var reversed: Dictionary = {}
	var keys: Array = ordered.keys()
	keys.reverse()
	for key in keys:
		reversed[key] = ordered.get(key)
	_expect(OldWire.canonical_json(ordered) == Candidate.canonical_json(ordered), "Unicode order/control/long integer exact old-new String")
	_expect(OldWire.canonical_json(ordered).to_utf8_buffer() == Candidate.canonical_json(ordered).to_utf8_buffer(), "Unicode order/control/long integer exact old-new UTF-8")
	_expect(Candidate.canonical_json(ordered) == Candidate.canonical_json(reversed), "insertion order does not affect sorted canonical bytes")
	_expect(OldWire.fingerprint(ordered) == Candidate.fingerprint(ordered), "Unicode/long integer exact sealed hash")
	var presealed: Dictionary = {"parity_fingerprint": "existing", "body": ordered}
	_expect(OldWire.sealed_copy(presealed, "parity_fingerprint").is_empty() and Candidate.sealed_copy(presealed, "parity_fingerprint").is_empty(), "both seals reject existing fingerprint field")
	_expect(OldWire.fingerprint(presealed, "parity_fingerprint") == Candidate.fingerprint(presealed, "parity_fingerprint"), "omitted seal field fingerprint exact")
	for invalid in [null, [true, null], 0.0, NAN, INF, OldWire.MAX_SAFE_INTEGER + 1, {1: true}, RefCounted.new()]:
		_expect(Candidate._canonical_closed_data_depth(invalid) == -1, "one walk preserves original invalid predicate")
		_expect(OldWire.canonical_json(invalid) == Candidate.canonical_json(invalid), "invalid canonical result unchanged")
		_expect(OldWire.is_closed_data(invalid) == Candidate.is_closed_data(invalid), "public closed-data API unchanged")


func _test_copy_boundaries() -> void:
	# Copy APIs have a distinct native recursion limit; use shallow, bounded fixtures.
	for depth: int in [32, 63, 64]:
		for shape: String in ["array", "dictionary", "alternating"]:
			var nested: Variant = "leaf"
			var expected: String = JSON.stringify("leaf")
			for index in range(depth):
				if shape == "dictionary" or (shape == "alternating" and index % 2 == 0):
					nested = {"z": nested}
					expected = "{\"z\":" + expected + "}"
				else:
					nested = [nested]
					expected = "[" + expected + "]"
			_test_copy_entry(nested, expected, "copy.%s.%d" % [shape, depth])
	var typed_strings: Array[String] = ["leaf", "typed"]
	_test_copy_entry(typed_strings, "[\"leaf\",\"typed\"]", "copy.typed_array")
	var typed_string_map: Dictionary[String, String] = {"z": "last", "a": "first"}
	var typed_variant_map: Dictionary[String, Variant] = {"z": [true, 7], "a": "first"}
	for value: Dictionary in [typed_string_map, typed_variant_map]:
		var value_before: PackedByteArray = var_to_bytes(value)
		var old_sealed: Dictionary = OldWire.sealed_copy(value, "seal")
		var baseline_sealed: Dictionary = BaselineWire.sealed_copy(value, "seal")
		var candidate_sealed: Dictionary = Candidate.sealed_copy(value, "seal")
		_expect(var_to_bytes(old_sealed) == var_to_bytes(candidate_sealed) and var_to_bytes(baseline_sealed) == var_to_bytes(candidate_sealed), "copy typed seal exact original/b767/candidate Variant bytes")
		_expect(candidate_sealed.get_typed_key_builtin() == value.get_typed_key_builtin() and candidate_sealed.get_typed_value_builtin() == value.get_typed_value_builtin(), "copy typed seal preserves key/value metadata")
		_expect(OldWire.fingerprint(value) == Candidate.fingerprint(value) and BaselineWire.fingerprint(value) == Candidate.fingerprint(value), "copy typed fingerprint exact original/b767/candidate")
		_expect(var_to_bytes(value) == value_before, "copy typed original bytes unchanged")
		_expect(Candidate.sealed_copy(candidate_sealed, "seal").is_empty(), "copy typed existing seal rejected")


func _test_copy_entry(nested: Variant, expected: String, label: String) -> void:
	var old_fingerprint: String = OldWire.fingerprint(nested)
	var baseline_fingerprint: String = BaselineWire.fingerprint(nested)
	var candidate_fingerprint: String = Candidate.fingerprint(nested)
	_expect(old_fingerprint == expected.sha256_text().to_lower(), label + " original shallow-copy fingerprint independently expected")
	_expect(old_fingerprint == candidate_fingerprint and baseline_fingerprint == candidate_fingerprint, label + " shallow-copy fingerprint original/b767/candidate exact")
	var input: Dictionary = {"body": nested, "flag": true}
	var input_before: PackedByteArray = var_to_bytes(input)
	var input_json: String = "{\"body\":" + expected + ",\"flag\":true}"
	var old_sealed: Dictionary = OldWire.sealed_copy(input, "seal")
	var baseline_sealed: Dictionary = BaselineWire.sealed_copy(input, "seal")
	var candidate_sealed: Dictionary = Candidate.sealed_copy(input, "seal")
	_expect(str(candidate_sealed.get("seal", "")) == input_json.sha256_text().to_lower(), label + " shallow-copy seal independently expected fingerprint")
	_expect(OldWire.canonical_json(old_sealed) == Candidate.canonical_json(candidate_sealed) and BaselineWire.canonical_json(baseline_sealed) == Candidate.canonical_json(candidate_sealed), label + " shallow-copy seal exact canonical bytes")
	_expect(old_sealed.keys() == candidate_sealed.keys() and baseline_sealed.keys() == candidate_sealed.keys(), label + " shallow-copy seal insertion order unchanged")
	_expect(var_to_bytes(old_sealed) == var_to_bytes(candidate_sealed) and var_to_bytes(baseline_sealed) == var_to_bytes(candidate_sealed), label + " shallow-copy seal exact typed Variant bytes")
	_expect(var_to_bytes(input) == input_before, label + " shallow-copy caller exact typed Variant bytes")
	_expect(OldWire.canonical_json(input) == input_json, label + " shallow-copy fingerprint/seal does not mutate input")
	var omitted: Dictionary = {"omit": nested, "keep": true}
	var omitted_before: PackedByteArray = var_to_bytes(omitted)
	var expected_omitted: String = "{\"keep\":true}".sha256_text().to_lower()
	_expect(OldWire.fingerprint(omitted, "omit") == expected_omitted and BaselineWire.fingerprint(omitted, "omit") == expected_omitted and Candidate.fingerprint(omitted, "omit") == expected_omitted, label + " omitting shallow-copy field after validation exact")
	_expect(OldWire.canonical_json(omitted) == "{\"keep\":true,\"omit\":" + expected + "}", label + " omitted shallow-copy field caller preserved")
	_expect(var_to_bytes(omitted) == omitted_before, label + " omitted shallow-copy caller exact typed Variant bytes")


func _test_depth(depth: int, shape: String) -> void:
	var nested: Variant = "leaf"
	var expected: String = JSON.stringify("leaf")
	for index in range(depth):
		if shape == "dictionary" or (shape == "alternating" and index % 2 == 0):
			nested = {"z": nested}
			expected = "{\"z\":" + expected + "}"
		else:
			nested = [nested]
			expected = "[" + expected + "]"
	# Canonical-only for every 512/513/1024/1025 graph: no duplicate-dependent API.
	var measured_depth: int = Candidate._canonical_closed_data_depth(nested) - 1
	_expect(measured_depth == depth, "%s.%d exact single-walk depth" % [shape, depth])
	var started: int = Time.get_ticks_usec()
	var old_json: String = OldWire.canonical_json(nested)
	var old_us: int = Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	var new_json: String = Candidate.canonical_json(nested)
	var new_us: int = Time.get_ticks_usec() - started
	_expect(old_json == expected and new_json == expected, "%s.%d exact independent shape String" % [shape, depth])
	_expect(old_json.to_utf8_buffer() == new_json.to_utf8_buffer(), "%s.%d exact old/new UTF-8 bytes" % [shape, depth])
	_expect(old_json.sha256_text() == new_json.sha256_text(), "%s.%d exact canonical String SHA256" % [shape, depth])
	_expect(Candidate.is_closed_data(nested) == OldWire.is_closed_data(nested), "%s.%d public acceptance unchanged" % [shape, depth])
	_rows.append({"shape": shape, "depth": depth, "native_eligible": measured_depth <= 512, "canonical_bytes": new_json.to_utf8_buffer().size(), "old_us": old_us, "candidate_us": new_us})


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
