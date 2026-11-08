extends SceneTree

class ImpureStringKey extends RefCounted:
	var calls := 0
	func _to_string() -> String:
		calls += 1
		return "zone_revision" if calls % 2 == 0 else "binding_fingerprint"

const Adapter := preload("res://scripts/v075/player/v075_combat_projection_adapter.gd")
const FIXTURE_PATH := "res://tests/fixtures/v075_private_card_identity_public_cues_115.json"
const ADAPTER_PATH := "res://scripts/v075/player/v075_combat_projection_adapter.gd"
const REFERENCE_PATH := "res://tests/fixtures/v075_private_card_identity_scan_reference.gd"
const REPETITIONS := 9
var _adapter: RefCounted
var _reference: RefCounted
var _checks := 0
var _failures: Array[String] = []
var _timings: Array[Dictionary] = []
var _public_cue_count := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_adapter = Adapter.new()
	var reference_script: Script = load(REFERENCE_PATH) as Script
	_expect(reference_script != null, "exact baseline reference script loads")
	if reference_script == null:
		_finish()
		return
	_reference = reference_script.new() as RefCounted
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE_PATH))
	_expect(parsed is Dictionary, "reference and authentic public cues fixture parses")
	if not parsed is Dictionary:
		_finish()
		return
	var fixture: Dictionary = parsed as Dictionary
	_expect(fixture.get("original_adapter_sha256") == "0889C8A47691EE18A06C9F1E6A90A3981764462C710D9B95EFD30629898C2B0B", "fixture identifies reviewed original adapter")
	_expect(fixture.get("natural_gameplay") == false and fixture.get("sampled_history_payload_found") == false, "component test does not mislabel sampled public cues as natural history")
	var original_single: String = str(fixture.get("original_single_key_function", ""))
	var original_multi: String = str(fixture.get("original_multi_key_function", ""))
	var reference_text: String = FileAccess.get_file_as_string(REFERENCE_PATH)
	_expect(reference_text == "extends RefCounted\n\n" + original_single + original_multi + "\n", "reference functions are copied byte for byte from the original adapter")
	var current_text: String = FileAccess.get_file_as_string(ADAPTER_PATH)
	var start: int = current_text.find("func _count_exact_key(value:")
	var end: int = current_text.find("func _count_exact_keys(", start)
	_expect(start >= 0 and end > start, "selected adapter retains the original independent single-key scanner")
	if start >= 0 and end > start:
		_expect(current_text.substr(start, end - start) == original_single, "original single-key scanner is byte unchanged")
	_expect(current_text.contains("func _count_exact_key_counts("), "selected adapter contains the single-pass candidate")
	var keys: Array = Adapter.PRIVATE_CARD_IDENTITY_KEYS
	_expect(keys.size() == 28, "current private-identity denylist contains all 28 original keys")
	_check_case("empty dictionary", {}, keys, 0)
	_check_case("empty array", [], keys, 0)
	_check_case("null", null, keys, 0)
	_check_case("scalar private name is not a key", "zone_revision", keys, 0)
	_check_case("non-container scalar", Vector3(1, 2, 3), keys, 0)
	_check_case("packed arrays remain outside Dictionary/Array traversal", PackedStringArray(["zone_revision", "binding_fingerprint"]), keys, 0)
	_check_case("empty expected list does no matching", {"zone_revision": {"zone_revision": 1}}, [], 0)
	_check_case("repeated expected strings", {"zone_revision": {"zone_revision": 1}}, ["zone_revision", "zone_revision"], 4)
	_check_case("duplicate after StringName coercion", {&"zone_revision": 1}, ["zone_revision", &"zone_revision", "zone_revision"], 3)
	_check_case("integer and string dictionary keys retain str equality", {7: "integer", "7": "string"}, [7, "7", &"7"], 6)
	_check_case("case and substring are still exact", {"Zone_Revision": 1, "zone_revision_suffix": 2, "prefix_zone_revision": 3}, keys, 0)
	var typed_expected: Array[StringName] = [&"zone_revision", &"zone_revision"]
	var typed_children: Array[Dictionary] = [{"zone_revision": 1}, {&"zone_revision": 2}]
	_check_case("typed StringName expected and typed Dictionary array", typed_children, typed_expected, 4)
	var typed_strings: Array[String] = ["zone_revision", "binding_fingerprint"]
	_check_case("typed scalar array values are not keys", typed_strings, keys, 0)
	var typed_dict: Dictionary[int, Dictionary] = {1: {"zone_revision": 1}, 2: {"binding_fingerprint": 2}}
	_check_case("typed Dictionary keys and values", typed_dict, keys, 2)
	var shared: Dictionary = {"zone_revision": {"binding_fingerprint": 1}}
	var shared_aliases: Array = [shared, shared, [shared]]
	_check_case("shared dictionary is counted once per occurrence", shared_aliases, keys, 6)
	var shared_array: Array = [shared, shared]
	_check_case("shared array is counted once per occurrence", [shared_array, shared_array], keys, 8)
	var all_private: Dictionary = {}
	for key_variant in keys:
		all_private[StringName(str(key_variant))] = {"public_value": str(key_variant)}
	_check_case("all original private keys as StringName", all_private, keys, 28)
	for key_variant in keys:
		_check_case("each original private key " + str(key_variant), {"nested": [{str(key_variant): true}]}, keys, 1)
	var mixed_expected: Array = [null, true, false, 2, 2.5, Vector2(2, 3), &"private_information_fingerprint", "private_information_fingerprint"]
	var mixed_keys: Dictionary = {}
	for key_variant in mixed_expected:
		mixed_keys[key_variant] = {"safe": 1}
	_check_case("mixed expected/key str coercion parity", mixed_keys, mixed_expected)
	var deep: Variant = {"zone_revision": true}
	for index in range(40):
		deep = [deep, {"safe_depth": index}]
	_check_case("forty nested arrays and dictionaries", deep, keys, 1)
	var impure := ImpureStringKey.new()
	_check_impure_case("Object dictionary key with changing _to_string", {impure: true}, keys, impure)
	_check_impure_case("Object key alias repeats preserve original str invocation order", [{impure: true}, {impure: false}], keys, impure)
	_check_impure_case("Object in expected-key list preserves original str invocation order", {"zone_revision": true, "binding_fingerprint": false}, [impure, impure], impure)
	_check_impure_case("Array key containing Object uses the exact legacy scan", {[impure]: true}, keys, impure)
	_check_impure_case("Array expected key containing Object uses the exact legacy scan", {"safe": true}, [[impure]], impure)
	_check_impure_case("Dictionary key containing Object uses the exact legacy scan", {{"wrapped": impure}: true}, keys, impure)
	_check_impure_case("Dictionary expected key containing Object uses the exact legacy scan", {"safe": true}, [{"wrapped": impure}], impure)
	var rng := RandomNumberGenerator.new()
	rng.seed = 900626424
	for index in range(64):
		var generated: Variant = _generated_tree(rng, 4, keys)
		_check_case("seeded heterogeneous tree %d" % index, generated, keys)
	var public_cues: Variant = fixture.get("public_cues", [])
	_expect(public_cues is Array, "authentic no-pixel 115 public cues remain an Array")
	if public_cues is Array:
		_public_cue_count = (public_cues as Array).size()
		_expect(_public_cue_count > 0, "actual 115 public-cue payload is present")
		_check_case("authentic 115 public cues", public_cues, keys, 0)
		for region_count in [16, 18]:
			var clean: Dictionary = _region_fixture(region_count, public_cues as Array)
			_check_case("synthetic %d-region clean structure" % region_count, clean, keys, 0)
			_measure("synthetic_%d_regions_clean" % region_count, clean, keys, region_count)
			var leaking: Dictionary = clean.duplicate(true)
			leaking["nested_private_negative_test"] = [all_private, all_private]
			_check_case("synthetic %d-region all-key leak structure" % region_count, leaking, keys, 56)
			_measure("synthetic_%d_regions_leaking" % region_count, leaking, keys, region_count)
	_finish()

func _check_case(label: String, value: Variant, keys: Array, known_count: int = -1) -> void:
	var before: PackedByteArray = var_to_bytes(value)
	var original_count: int = int(_reference.call("_count_exact_keys", value, keys))
	var candidate_count: int = int(_adapter.call("_count_exact_keys", value, keys))
	_expect(candidate_count == original_count, label + " original/candidate counts match")
	if known_count >= 0:
		_expect(original_count == known_count, label + " independent expected count matches")
	_expect(var_to_bytes(value) == before, label + " scan does not mutate the input")
	if keys == Adapter.PRIVATE_CARD_IDENTITY_KEYS:
		_expect(int(_adapter.call("private_card_identity_leak_count", value)) == original_count, label + " original public privacy entry point uses the equivalent scan")

func _check_impure_case(label: String, value: Variant, keys: Array, impure: ImpureStringKey) -> void:
	impure.calls = 0
	var original_count: int = int(_reference.call("_count_exact_keys", value, keys))
	var original_calls: int = impure.calls
	impure.calls = 0
	var candidate_count: int = int(_adapter.call("_count_exact_keys", value, keys))
	var candidate_calls: int = impure.calls
	_expect(candidate_count == original_count, label + " original/candidate counts match")
	_expect(candidate_calls == original_calls, label + " custom str call count remains exactly original")
	_expect(original_calls > 0, label + " actually exercises custom _to_string")

func _generated_tree(rng: RandomNumberGenerator, depth: int, private_keys: Array) -> Variant:
	if depth <= 0:
		return [null, false, 3, "zone_revision", Vector2(1, 2)][rng.randi_range(0, 4)]
	if rng.randi_range(0, 1) == 0:
		var result: Dictionary = {}
		for index in range(rng.randi_range(1, 4)):
			var key: Variant = ["safe_%d" % index, private_keys[rng.randi_range(0, private_keys.size() - 1)], index, StringName("typed_safe_%d" % index)][rng.randi_range(0, 3)]
			result[key] = _generated_tree(rng, depth - 1, private_keys)
		return result
	var children: Array = []
	for index in range(rng.randi_range(1, 4)):
		children.append(_generated_tree(rng, depth - 1, private_keys))
	return children

func _region_fixture(region_count: int, public_cues: Array) -> Dictionary:
	# Synthetic size probe only. These are not inserted into an actual game.
	var regions: Array[Dictionary] = []
	for region_index in range(region_count):
		var slots: Array[Dictionary] = []
		for slot_index in range(18):
			slots.append({
				"facility_id": "synthetic.%d.%d" % [region_index, slot_index],
				"facility_type": "factory" if slot_index % 2 == 0 else "market",
				"industry_color": ["red", "green", "blue"][slot_index % 3],
				"occupancy": "empty" if slot_index % 3 == 0 else "occupied",
				"public_status": {"rank": 1, "hp": 10, "efficiency_numerator": 10, "efficiency_denominator": 10},
				"public_receipt": {"region_id": "synthetic.region.%d" % region_index, "effect": "public_pressure"},
			})
		regions.append({"region_id": "synthetic.region.%d" % region_index, "facility_slots": slots})
	return {"regions": regions, "authentic_115_public_cues": public_cues.duplicate(true)}

func _measure(label: String, value: Variant, keys: Array, region_count: int) -> void:
	var original_samples: Array[int] = []
	var candidate_samples: Array[int] = []
	var expected_count: int = int(_reference.call("_count_exact_keys", value, keys))
	for index in range(2):
		_reference.call("_count_exact_keys", value, keys)
		_adapter.call("_count_exact_keys", value, keys)
	for index in range(REPETITIONS):
		if index % 2 == 0:
			original_samples.append(_timed_call(_reference, value, keys, expected_count, label))
			candidate_samples.append(_timed_call(_adapter, value, keys, expected_count, label))
		else:
			candidate_samples.append(_timed_call(_adapter, value, keys, expected_count, label))
			original_samples.append(_timed_call(_reference, value, keys, expected_count, label))
	var original_mean := _mean(original_samples)
	var candidate_mean := _mean(candidate_samples)
	_timings.append({
		"label": label, "evidence_class": "synthetic_component_microbenchmark",
		"natural_gameplay": false, "fluidity_acceptance": false,
		"region_count": region_count, "facility_slots_per_region": 18,
		"serialized_payload_bytes": var_to_bytes(value).size(),
		"private_identity_key_count": keys.size(), "expected_leak_count": expected_count,
		"repetitions_each": REPETITIONS, "ordering": "alternating_first_original_candidate",
		"original_usec_samples": original_samples, "candidate_usec_samples": candidate_samples,
		"original_mean_usec": original_mean, "candidate_mean_usec": candidate_mean,
		"reduction_percent": 100.0 * (original_mean - candidate_mean) / original_mean if original_mean > 0.0 else 0.0,
	})

func _timed_call(scanner: RefCounted, value: Variant, keys: Array, expected_count: int, label: String) -> int:
	var started: int = Time.get_ticks_usec()
	var actual: int = int(scanner.call("_count_exact_keys", value, keys))
	var elapsed: int = Time.get_ticks_usec() - started
	_expect(actual == expected_count, label + " timed scan preserves count")
	return elapsed

func _mean(samples: Array[int]) -> float:
	var total := 0
	for sample in samples:
		total += sample
	return float(total) / float(samples.size()) if not samples.is_empty() else 0.0

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error("V075_PRIVATE_IDENTITY_SINGLE_WALK_FAIL|" + message)

func _finish() -> void:
	var result: Dictionary = {
		"schema": "v075.private_card_identity_single_walk_test.v1",
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"checks": _checks, "failures": _failures,
		"natural_gameplay": false, "production_green": false,
		"human_green": false, "fluidity_acceptance": false,
		"authentic_public_cue_count": _public_cue_count,
		"sampled_history_payload_found": false,
		"timings": _timings,
	}
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--privacy-output-root="):
			var output_root: String = argument.trim_prefix("--privacy-output-root=").replace("\\", "/")
			if not output_root.begins_with("E:/"):
				_expect(false, "requested result output stays on E")
			else:
				DirAccess.make_dir_recursive_absolute(output_root)
				var file: FileAccess = FileAccess.open(output_root.path_join("privacy-single-walk-result.json"), FileAccess.WRITE)
				if file == null:
					_expect(false, "result output file opens")
				else:
					file.store_string(JSON.stringify(result, "\t", true))
	result["status"] = "PASS" if _failures.is_empty() else "FAIL"
	result["checks"] = _checks
	result["failures"] = _failures
	print("V075_PRIVATE_IDENTITY_SINGLE_WALK_RESULT|" + JSON.stringify(result))
	print("V075_PRIVATE_IDENTITY_SINGLE_WALK|status=%s|checks=%d|failures=%d" % [result["status"], _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
