extends SceneTree

# Paired codec component only. No natural frame, debt-recovery, UI fluidity or
# gameplay-value acceptance is claimed by these read-only measurements.
const Codec := preload("res://scripts/v07_adapters/v07_canonical_data_codec.gd")
const Reference := preload("res://tests/support/v076_canonical_codec_original_reference.gd")
const MainScene := preload("res://scenes/main.tscn")
const ORIGINAL_SOURCE_SHA256 := "663528d3c5a24fd95f62511cf8ab58d97bef2bec97ba47764745c8a73197fefd"
const REFERENCE_SOURCE_SHA256 := "da8217a4903de672b6a3e398e1b5d54185bb34257db364d8b1981f5b6c1864a3"
const CANDIDATE_SOURCE_SHA256 := "85ef255595152fe5d950413f2cae43748291af573a832c23af7b5194e4b38aff"

var _checks: int = 0
var _failures: Array[String] = []
var _rows: Array[Dictionary] = []
var _main: Node
var _flow: Node
var _owner: Node
var _kernel: Node
var _faults: Array[Dictionary] = []
var _saved_worker_env: String = ""
var _started_usec: int = 0
var _binding: Dictionary = {}

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_started_usec = Time.get_ticks_usec()
	_saved_worker_env = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "0")
	_binding = _source_binding()
	_expect(str(_binding.get("res://scripts/v07_adapters/v07_canonical_data_codec.gd", "")) == CANDIDATE_SOURCE_SHA256, "exact candidate source bound")
	_expect(str(_binding.get("res://tests/support/v076_canonical_codec_original_reference.gd", "")) == REFERENCE_SOURCE_SHA256, "exact original-reference source bound (only class_name renamed)")
	_test_key_order()
	_test_validation_and_numbers()
	_test_decode()
	root.size = Vector2i(1600, 960)
	root.content_scale_size = root.size
	_main = MainScene.instantiate()
	root.add_child(_main)
	current_scene = _main
	await process_frame
	_flow = _main.get_node_or_null("V075RuntimeComposition")
	_expect(_flow != null, "actual Main Flow bound")
	if _flow == null:
		await _finish()
		return
	_flow.process_mode = Node.PROCESS_MODE_DISABLED
	_flow.connect("runtime_fault_presented", func(value: Dictionary) -> void: _faults.append(value.duplicate(true)))
	var receipt: Dictionary = _intent("new_game.start", {"player_count": 8, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	_expect(bool(receipt.get("accepted", false)), "ordinary actual eight-seat/sixteen-region typed genesis accepted")
	if not bool(receipt.get("accepted", false)):
		await _finish()
		return
	_owner = _flow.get_node_or_null("V075RuntimeOwner")
	_kernel = _flow.get_node_or_null("V076DeterministicKernel")
	_expect(_owner != null and _kernel != null, "actual Owner and Kernel bound")
	if _owner == null or _kernel == null:
		await _finish()
		return
	var authority_before: PackedByteArray = _authority_bytes()
	var players: Array = _owner.call("player_ids") as Array
	_expect(players.size() == 8, "actual ordinary eight-seat roster")
	_expect(str(_owner.get("_v076_commodity_policy")) == "legacy_facility_proxy", "ordinary original legacy AI branch")
	var samples: Array[Dictionary] = []
	if players.size() > 1:
		var observation: Dictionary = _owner.call("ai_observation", str(players[1])) as Dictionary
		var canonical: Dictionary = observation.get("canonical_observation", {}) as Dictionary
		_expect(not canonical.is_empty(), "actual AI source canonical observation exists")
		_expect(Codec.is_pure_data(observation) and Reference.is_pure_data(observation), "actual production AI observation remains pure")
		samples.append({"name": "actual_AI_canonical_DTO", "value": canonical})
		samples.append({"name": "actual_AI_complete_DTO", "value": observation})
	samples.append({"name": "actual_full_native_asset_state", "value": _owner.get("_asset_state")})
	samples.append({"name": "actual_full_native_facility_state", "value": _owner.get("_facility_state")})
	for sample: Dictionary in samples:
		var name: String = str(sample.get("name", ""))
		var value: Variant = sample.get("value")
		_expect(Codec.is_pure_data(value) and Reference.is_pure_data(value), name + " actual source valid")
		_parity(name, value, true)
		_benchmark(name, value)
	_expect(_authority_bytes() == authority_before, "actual source reads and both full codecs preserve authority, Native DBG and RNG")
	_expect(int(_kernel.call("current_tick")) == 0 and int(_owner.get("_clock_msec")) == 0, "component does not advance game clock or Kernel")
	_expect(_faults.is_empty(), "actual Main no runtime faults")
	_expect(_source_binding() == _binding, "complete source binding unchanged throughout run")
	await _finish()

func _test_key_order() -> void:
	var astral_low: String = String.chr(0x10000)
	var astral_high: String = String.chr(0x10ffff)
	var emoji: String = String.chr(0x1f600)
	var bmp_high: String = String.chr(0xe000)
	var sets: Array[Array] = [
		[], ["only"], ["", "a", "A", "aa", "a0", "a_", "aZ"],
		["\n", "\t", String.chr(1), "\\", "\"", " "],
		["工厂", "卡牌", "价格", "alpha", String.chr(0xffff), bmp_high],
		[astral_low, bmp_high, emoji, astral_high, "a", ""],
		["a" + emoji, "a" + bmp_high, "a", emoji + "a", emoji],
	]
	for set_index: int in range(sets.size()):
		var base: Array = sets[set_index]
		# Different insertion orders must encode identically without mutating input.
		for order: int in range(3):
			var candidate_keys: Array[String] = []
			for offset: int in range(base.size()):
				var index: int = offset if order == 0 else base.size() - offset - 1
				if order == 2 and not base.is_empty():
					index = (offset + 1) % base.size()
				candidate_keys.append(str(base[index]))
			var input_keys: Array[String] = candidate_keys.duplicate()
			var reference_keys: Array[String] = candidate_keys.duplicate()
			reference_keys.sort_custom(func(left: String, right: String) -> bool: return Reference._utf16_less(left, right))
			Codec._sort_canonical_keys(candidate_keys)
			_expect(candidate_keys == reference_keys, "UTF-16 exact key order set %d insertion %d" % [set_index, order])
			var value: Dictionary = {}
			for key: String in input_keys:
				value[key] = {"nested": [key, 3, true], "z": 0, "a": ""}
			_parity("key_set_%d_order_%d" % [set_index, order], value, true)
	var different: Array[String] = [bmp_high, astral_low]
	Codec._sort_canonical_keys(different)
	var expected_fallback: Array[String] = [astral_low, bmp_high]
	_expect(different == expected_fallback, "astral fallback preserves surrogate-before-high-BMP order")
	var expected_surrogate_units: Array[int] = [0xd83d, 0xde00]
	_expect(Reference._utf16_units(emoji) == expected_surrogate_units, "valid supplementary character represented by exact surrogate pair")
	var native_different: Array[String] = [bmp_high, astral_low]
	native_different.sort()
	_expect(native_different != different, "test actually distinguishes UTF-32 native order from UTF-16 required order")

func _test_validation_and_numbers() -> void:
	var typed_strings: Array[String] = ["a", "中文"]
	var typed_bad: Array[float] = [INF]
	var valid: Array = [
		null, true, false, "", "文本\n\t\\\"", [], {}, typed_strings,
		0, -1, 9223372036854775807, -9223372036854775807 - 1,
		0.0, -0.0, 1.0, 1.25, 1e-7, 1e-6, 1e20, 1e200,
		{"type": "int64", "decimal": "9223372036854775807"},
		{"type": "int64", "decimal": "-9223372036854775808"},
	]
	for index: int in range(valid.size()):
		_parity("valid_%d" % index, valid[index], true, not (valid[index] is float and abs(float(valid[index])) >= 9.2233720368547758e18))
	var invalid: Array = [INF, -INF, NAN, typed_bad, {7: "integer key"}, {StringName("name"): 1}, PackedByteArray([1, 2]), Vector2(1, 2), RefCounted.new()]
	for index: int in range(invalid.size()):
		_parity("invalid_%d" % index, invalid[index], false)
	var depth_valid: Variant = 1
	for unused: int in range(Codec.MAX_DEPTH):
		depth_valid = [depth_valid]
	_parity("exact maximum depth", depth_valid, true)
	_parity("over maximum depth", [depth_valid], false)
	for decimal: String in ["0", "-1", "9223372036854775807", "-9223372036854775808", "-0", "01", "9223372036854775808", "-9223372036854775809", "", "1.0"]:
		var tagged: Dictionary = {"type": "int64", "decimal": decimal}
		_expect(Codec.is_tagged_int64(tagged) == Reference.is_tagged_int64(tagged), "tagged int64 bounds preserved " + decimal)
	var original: Dictionary = {"fingerprint": "excluded", "first": 1, "second": [2, 3]}
	var before: PackedByteArray = var_to_bytes(original)
	_expect(Codec.fingerprint(original, "fingerprint") == Reference.fingerprint(original, "fingerprint"), "excluded fingerprint field exact")
	_expect(var_to_bytes(original) == before, "excluded fingerprint does not erase caller source")
	_expect(Codec.seal({"a": 1}, "fingerprint") == Reference.seal({"a": 1}, "fingerprint"), "seal exact")
	_expect(Codec.seal(original, "fingerprint") == Reference.seal(original, "fingerprint"), "existing fingerprint seal rejection exact")

func _test_decode() -> void:
	var texts: Array[String] = [
		"null", "{}", "[]", "{\"a\":1,\"b\":1.5,\"c\":[-9223372036854775808,9223372036854775807]}",
		"{\"z\":2,\"a\":1}", " {\"a\":1} ", "{\"a\":1e+20}",
		"{\"\\ud83d\\ude00\":1,\"\\ue000\":2}",
		"{\"\\ud800\":1}", "{\"\\udc00\":1}",
		"{\"\\ud800\\udc00\":1}", "{\"a\":", "", "not_json",
	]
	for index: int in range(texts.size()):
		for require_canonical: bool in [false, true]:
			var left: Dictionary = Reference.decode_text(texts[index], require_canonical)
			var right: Dictionary = Codec.decode_text(texts[index], require_canonical)
			_expect(var_to_bytes(left) == var_to_bytes(right), "decode text, numeric restoration and surrogate policy exact %d/%s" % [index, require_canonical])
			_expect(Codec.decode_bytes(texts[index].to_utf8_buffer(), require_canonical) == Reference.decode_bytes(texts[index].to_utf8_buffer(), require_canonical), "decode UTF8 bytes exact %d/%s" % [index, require_canonical])

func _parity(name: String, value: Variant, expected_valid: bool, decode_supported: bool = true) -> void:
	var before: PackedByteArray = var_to_bytes(value)
	_expect(Reference.is_pure_data(value) == expected_valid, name + " original input validity")
	_expect(Codec.is_pure_data(value) == expected_valid, name + " candidate input validity")
	var reference: String = Reference.canonical_json(value)
	var candidate: String = Codec.canonical_json(value)
	_expect(candidate == reference, name + " canonical text exact")
	_expect(Codec.canonical_bytes(value) == Reference.canonical_bytes(value), name + " full UTF8 canonical bytes exact")
	_expect(Codec.fingerprint(value) == Reference.fingerprint(value), name + " full native SHA256 fingerprint exact")
	_expect(Codec.encode(value) == Reference.encode(value), name + " accepted/error encoding DTO exact")
	if expected_valid:
		_expect(not candidate.is_empty(), name + " valid canonical output exists")
		if decode_supported:
			_expect(var_to_bytes(Codec.decode_text(candidate, true)) == var_to_bytes(Reference.decode_text(reference, true)), name + " canonical decode exact")
	else:
		_expect(candidate.is_empty(), name + " invalid input still rejected")
	_expect(var_to_bytes(value) == before, name + " caller input unchanged")

func _benchmark(name: String, value: Variant) -> void:
	# Each timed call runs original full public validation, full encode and hash.
	# Alternate order across pairs. No repeated-return cache or trusted-input bypass.
	for sample: int in range(4):
		var reference_usec: int = 0
		var candidate_usec: int = 0
		var left: Dictionary
		var right: Dictionary
		if sample % 2 == 0:
			var start: int = Time.get_ticks_usec()
			left = Reference.encode(value)
			reference_usec = Time.get_ticks_usec() - start
			start = Time.get_ticks_usec()
			right = Codec.encode(value)
			candidate_usec = Time.get_ticks_usec() - start
		else:
			var start: int = Time.get_ticks_usec()
			right = Codec.encode(value)
			candidate_usec = Time.get_ticks_usec() - start
			start = Time.get_ticks_usec()
			left = Reference.encode(value)
			reference_usec = Time.get_ticks_usec() - start
		_expect(left == right, name + " timed full DTO parity %d" % sample)
		_rows.append({"source": name, "sample": sample, "reference_usec": reference_usec, "candidate_usec": candidate_usec, "byte_count": int(right.get("byte_count", 0)), "fingerprint": str(right.get("fingerprint", ""))})

func _intent(action: String, payload: Dictionary = {}) -> Dictionary:
	return _flow.call("submit_intent", _flow.call("issue_intent", action, payload)) as Dictionary

func _source_binding() -> Dictionary:
	var result: Dictionary = {}
	for path: String in [
		"res://scripts/v07_adapters/v07_canonical_data_codec.gd",
		"res://tests/support/v076_canonical_codec_original_reference.gd",
		"res://tests/v076_canonical_codec_bmp_key_order_component.gd",
		"res://scripts/v075_runtime/v075_runtime_owner.gd",
		"res://scripts/v073_runtime/v073_sample_runtime_owner.gd",
		"res://scripts/v074_runtime/v074_runtime_owner.gd",
		"res://scripts/v075_runtime/v075_application_flow.gd",
		"res://scenes/main.tscn",
	]:
		result[path] = FileAccess.get_sha256(path)
	return result

func _authority_bytes() -> PackedByteArray:
	var dbg: Dictionary = {}
	for actor: Variant in (_owner.get("_dbg_by_player") as Dictionary).keys():
		dbg[actor] = ((_owner.get("_dbg_by_player") as Dictionary)[actor] as RefCounted).call("core_authority_snapshot")
	var track: RefCounted = _owner.get("_track_core") as RefCounted
	return var_to_bytes({
		"map": _owner.get("_map_genesis_receipt"), "sun": _owner.get("_current_sun_direction"),
		"asset": _owner.get("_asset_state"), "facility": _owner.get("_facility_state"),
		"solar": _owner.get("_solar_state"), "region_sunlit": _owner.get("_region_sunlit"),
		"batch": _owner.get("_batch_number"), "queued": _owner.get("_queued_by_player"),
		"locks": _owner.get("_locked_by_player"), "track": track.get("_state"),
		"dbg": dbg, "tick": int(_kernel.call("current_tick")), "clock": _owner.get("_clock_msec"),
	})

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _finish() -> void:
	var report: Dictionary = {
		"schema": "V076CanonicalCodecBMPKeyOrderComponentV1",
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"checks": _checks, "failures": _failures, "elapsed_usec": Time.get_ticks_usec() - _started_usec,
		"evidence_class": "FULL_CODEC_ORIGINAL_PARITY_AND_ACTUAL_MAIN_READ_ONLY_COMPONENT",
		"natural_frame_acceptance": false, "debt_recovery_acceptance": false, "performance_acceptance": false,
		"fixture_authority_writes": 0, "pixel_reads": 0,
		"original_exact_source_sha256": ORIGINAL_SOURCE_SHA256,
		"source_binding": _binding, "samples": _rows, "runtime_fault_count": _faults.size(),
		"known_original_decode_limit": "Large finite float canonical integer literals above int64 are encode/hash checked only; original decode emits native overflow. Run186 preserved this pre-existing limitation.",
	}
	var output: String = OS.get_environment("V076_CODEC_KEY_OUTPUT")
	if output.is_empty():
		output = "E:/SpaceSyndicateData/development/20261001/codec-ascii-keys/codec-key-component-report.json"
	if output.is_absolute_path() and output.to_lower().begins_with("e:/spacesyndicatedata/"):
		var file: FileAccess = FileAccess.open(output, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t"))
			file.close()
		else:
			_expect(false, "explicit E component output opens")
	else:
		_expect(false, "component output remains inside E storage")
	report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	report["checks"] = _checks
	report["failures"] = _failures
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", _saved_worker_env)
	if is_instance_valid(_main):
		current_scene = null
		_main.queue_free()
	for unused: int in range(4):
		await process_frame
	print("V076_CANONICAL_CODEC_BMP_KEY_COMPONENT|%s" % JSON.stringify(report))
	quit(0 if _failures.is_empty() else 1)
