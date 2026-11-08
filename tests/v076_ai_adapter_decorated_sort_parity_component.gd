extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const CandidateAdapter := preload("res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd")
const ReferenceAdapter := preload("res://tests/fixtures/v074_ai_dynamic_map_adapter_reference_3401.gd")
const CODEC := preload("res://scripts/v07_adapters/v07_canonical_data_codec.gd")
const REFERENCE_PATH := "res://tests/fixtures/v074_ai_dynamic_map_adapter_reference_3401.gd"
const REFERENCE_SHA256 := "ea62e61208e63a5a37770da3eda743c5ead183133baba51a4552fe15c2be6c4d"
const ORIGINAL_ADAPTER_SHA256 := "3401bed760117716ebaab21ad22a85036b1baed0b8b3dc7a8c2dec5af39bfaae"
const EXPECTED_CANDIDATE_SHA256 := "080a5b4362602b77067a06d41e8e85f6ec279c52cba96236d18a16e3c2d36f10"

var _main: Node
var _flow: Node
var _owner: Node
var _kernel: Node
var _checks: int = 0
var _failures: Array[String] = []
var _report: Dictionary = {}
var _sort_cases: Array[Dictionary] = []
var _adapt_cases: Array[Dictionary] = []
var _faults: Array[Dictionary] = []
var _saved_worker_env: String = ""
var _actual_original_adapt_usec: int = 0
var _actual_candidate_adapt_usec: int = 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_saved_worker_env = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	_expect(FileAccess.get_sha256(REFERENCE_PATH).to_lower() == REFERENCE_SHA256, "reference fixture binds complete original adapter source")
	var reference_source: String = FileAccess.get_file_as_string(REFERENCE_PATH)
	var normalized_reference: String = reference_source.replace("extends RefCounted\n", "extends RefCounted\nclass_name V074AIDynamicMapAdapter\n")
	_expect(normalized_reference.sha256_text().to_lower() == ORIGINAL_ADAPTER_SHA256, "runtime restoration of only removed class_name reproduces complete original3401 source hash")
	_report["source_binding"] = _source_binding()
	var expected_candidate: String = OS.get_environment("V076_DECORATED_SORT_EXPECTED_CANDIDATE_SHA").to_lower()
	if expected_candidate.is_empty():
		expected_candidate = EXPECTED_CANDIDATE_SHA256
	_expect(FileAccess.get_sha256("res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd").to_lower() == expected_candidate, "installed candidate matches explicit Root source binding")
	_expect(CODEC.canonical_json(1) == CODEC.canonical_json(1.0), "original CODEC canonicalizes int1 and float1.0 to equal comparator keys")
	_test_complete_sort_arrays()
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "1")
	root.size = Vector2i(1600, 960)
	root.content_scale_size = root.size
	_main = MainScene.instantiate()
	root.add_child(_main)
	current_scene = _main
	await process_frame
	_flow = _main.get_node_or_null("V075RuntimeComposition")
	_expect(_flow != null, "actual Main Flow exists")
	if _flow == null:
		await _finish()
		return
	_flow.process_mode = Node.PROCESS_MODE_DISABLED
	_flow.connect("runtime_fault_presented", func(value: Dictionary) -> void: _faults.append(value.duplicate(true)))
	var started: Dictionary = _intent("new_game.start", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})
	_expect(bool(started.get("accepted", false)), "ordinary typed eight-player sixteen-region genesis accepted")
	if not bool(started.get("accepted", false)):
		_report["genesis_failure"] = started
		await _finish()
		return
	_owner = _flow.get_node_or_null("V075RuntimeOwner")
	_kernel = _flow.get_node_or_null("V076DeterministicKernel")
	_expect(_owner != null and _kernel != null, "actual Owner and Kernel exist")
	if _owner == null or _kernel == null:
		await _finish()
		return
	var players: Array = _owner.call("player_ids") as Array
	var local: String = str(_owner.call("local_player_id"))
	_expect(players.size() == 8 and players.has(local), "actual ordinary roster has seven AI seats")
	_expect(str(_owner.get("_v076_commodity_policy")) == "legacy_facility_proxy", "actual ordinary genesis uses standard legacy branch")
	_expect(int(_kernel.call("current_tick")) == 0 and int(_owner.get("_clock_msec")) == 0, "actual comparison starts before any committed tick")
	_expect(not bool(_owner.get("_ai_submission_started")), "original AI loop has not run")
	var authority_before: PackedByteArray = _authority_bytes()
	var actor_count: int = 0
	for actor_variant: Variant in players:
		var actor: String = str(actor_variant)
		if actor == local:
			continue
		actor_count += 1
		var inputs: Dictionary = _actual_inputs(actor)
		var accepted: Dictionary = _compare_adapt("actual_seat_%d" % players.find(actor), actor, inputs, true)
		_expect(not accepted.is_empty(), "actual complete adapter DTO exists for seat %d" % players.find(actor))
		_test_bad_full_inputs(actor, inputs, players.find(actor))
		_test_reused_adapter_contexts(actor, inputs, players.find(actor))
		_compare_adapt("seat_%d_readonly_full_sources" % players.find(actor), actor, inputs, true, "", true)
	_expect(actor_count == 7, "complete original and candidate adapter parity covers all actual seven AI inputs")
	_expect(_authority_bytes() == authority_before, "all actual input reads and pure adapter comparisons preserve complete native/Kernel authority bytes")
	_expect(int(_kernel.call("current_tick")) == 0 and int(_owner.get("_clock_msec")) == 0, "component commits no tick and leaves Owner clock at genesis")
	_expect(not bool(_owner.get("_ai_submission_started")), "component does not start actual AI authority loop")
	_expect(_faults.is_empty(), "actual Main has no runtime fault")
	_report["actual_ai_seat_count"] = actor_count
	_report["actual_same_input_adapt_usec"] = {"original": _actual_original_adapt_usec, "candidate": _actual_candidate_adapt_usec, "actor_count": actor_count, "scope": "adapt calls only; excludes Owner input getters and extra validation reports", "performance_acceptance": false}
	_report["authority_before_sha256"] = _bytes_sha256(authority_before)
	_report["authority_after_sha256"] = _bytes_sha256(_authority_bytes())
	_report["kernel_tick"] = int(_kernel.call("current_tick"))
	await _finish()

func _test_complete_sort_arrays() -> void:
	_compare_sort("empty_untyped", [])
	_compare_sort("null_bool_numeric_canonical_ties", [null, true, false, 1, 1.0, 0, 0.0, -0.0, 2, 2.0, 1.0, 1, null])
	_compare_sort("unicode_bmp_astral", ["é", "é", "中", "😀", "𝄞", "\uE000", "\uD7FF", "z", "", "\n", "\"", "\\", "😀", "a"])
	var ordered: Dictionary = {"a": 1, "b": 2}
	var reversed: Dictionary = {"b": 2, "a": 1}
	_expect(CODEC.canonical_json(ordered) == CODEC.canonical_json(reversed), "insertion-order duplicate rows have equal original canonical keys")
	_compare_sort("equal_canonical_dictionary_insertion_order", [ordered, reversed, ordered.duplicate(true), reversed.duplicate(true), {"a": 1.0, "b": 2.0}])
	_compare_sort("nested_arrays_and_nulls", [[1, null, "😀"], [1.0, null, "😀"], {"nested": [null, {"é": "中", "😀": 1}]}, [], {}, [false]])
	var typed_ints: Array[int] = [8, 1, 1, -2, 0, 99, -2, 8]
	var typed_strings: Array[String] = ["中", "😀", "a", "é", "😀", "", "𝄞", "é"]
	var typed_rows: Array[Dictionary] = [{"a": 1, "b": 2}, {"b": 2, "a": 1}, {"a": 0}, {"a": 1.0, "b": 2.0}]
	var typed_empty: Array[Dictionary] = []
	_compare_sort("typed_int_array", typed_ints)
	_compare_sort("typed_string_array", typed_strings)
	_compare_sort("typed_dictionary_array", typed_rows)
	_compare_sort("typed_empty_dictionary_array", typed_empty)
	# Deterministic arithmetic fixtures only. No RandomNumberGenerator, Kernel
	# domain RNG, native supply RNG or gameplay authority is read or injected.
	for case_number: int in range(64):
		var rows: Array = []
		for ordinal: int in range(1 + (case_number * 13) % 29):
			var token: int = (case_number * 1103 + ordinal * 503 + ordinal * ordinal * 97) % 997
			match (token + ordinal) % 6:
				0:
					rows.append(token % 7)
				1:
					rows.append(float(token % 7))
				2:
					rows.append(null)
				3:
					rows.append("row.%03d.😀.é" % (token % 19))
				4:
					rows.append({"z": token % 11, "a": [null, token % 5, "中"]})
				5:
					rows.append({"a": [null, token % 5, "中"], "z": token % 11})
		_compare_sort("deterministic_%02d" % case_number, rows)
	for row_count: int in [32, 64, 128, 256]:
		var large_rows: Array = []
		for ordinal: int in range(row_count):
			var token: int = (ordinal * 73 + row_count * 17) % 19
			match ordinal % 4:
				0:
					large_rows.append(token % 7)
				1:
					large_rows.append(float(token % 7))
				2:
					large_rows.append({"a": token % 5, "b": [null, "😀"]})
				3:
					large_rows.append({"b": [null, "😀"], "a": token % 5})
		_compare_sort("large_partition_%d" % row_count, large_rows)

func _compare_sort(label: String, values: Array) -> void:
	var reference_indexes: Dictionary = {}
	for index_name: String in ReferenceAdapter.INDEX_FIELDS:
		reference_indexes[index_name] = {"test_values": values.duplicate(true), "empty_values": []}
	var candidate_indexes: Dictionary = reference_indexes.duplicate(true)
	var reference_typed_before: Dictionary = _typed_metadata(reference_indexes)
	var candidate_typed_before: Dictionary = _typed_metadata(candidate_indexes)
	var reference_aliases: Dictionary = _array_aliases(reference_indexes)
	var candidate_aliases: Dictionary = _array_aliases(candidate_indexes)
	_expect(var_to_bytes(reference_indexes) == var_to_bytes(candidate_indexes), label + " complete input bytes match")
	ReferenceAdapter._sort_index_arrays(reference_indexes)
	CandidateAdapter._sort_index_arrays(candidate_indexes)
	_expect(var_to_bytes(reference_indexes) == var_to_bytes(candidate_indexes), label + " complete sorted index/array bytes match original comparator")
	_expect(var_to_bytes(_typed_metadata(reference_indexes)) == var_to_bytes(reference_typed_before), label + " reference preserves typed Array metadata")
	_expect(var_to_bytes(_typed_metadata(candidate_indexes)) == var_to_bytes(candidate_typed_before), label + " candidate preserves typed Array metadata")
	_expect(var_to_bytes(_typed_metadata(candidate_indexes)) == var_to_bytes(_typed_metadata(reference_indexes)), label + " original and candidate typed metadata agree")
	for index_name: String in ReferenceAdapter.INDEX_FIELDS:
		_expect(is_same((reference_aliases[index_name] as Dictionary)["test_values"], (reference_indexes[index_name] as Dictionary)["test_values"]), label + " reference preserves external array alias " + index_name)
		_expect(is_same((candidate_aliases[index_name] as Dictionary)["test_values"], (candidate_indexes[index_name] as Dictionary)["test_values"]), label + " candidate preserves external array alias " + index_name)
	_sort_cases.append({"case": label, "rows": values.size(), "complete_reference_sha256": _bytes_sha256(var_to_bytes(reference_indexes)), "complete_candidate_sha256": _bytes_sha256(var_to_bytes(candidate_indexes))})

func _typed_metadata(indexes: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for index_name: Variant in indexes.keys():
		var index: Dictionary = indexes[index_name] as Dictionary
		var group: Dictionary = {}
		for key: Variant in index.keys():
			var values: Array = index[key] as Array
			group[key] = {"is_typed": values.is_typed(), "builtin": values.get_typed_builtin(), "class_name": str(values.get_typed_class_name()), "script_is_null": values.get_typed_script() == null}
		result[index_name] = group
	return result

func _array_aliases(indexes: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for index_name: Variant in indexes.keys():
		var group: Dictionary = {}
		for key: Variant in (indexes[index_name] as Dictionary).keys():
			group[key] = (indexes[index_name] as Dictionary)[key]
		result[index_name] = group
	return result

func _actual_inputs(actor: String) -> Dictionary:
	return {
		"map_receipt": _owner.call("_ai_map_receipt"),
		"public_facilities": {"schema_version": 1, "source_revision": maxi(1, int(_owner.get("_batch_number"))), "public_facility_slots": _owner.call("_ai_public_facility_slots")},
		"legal_targets": {"schema_version": 1, "source_revision": maxi(1, int(_owner.get("_batch_number"))), "authorized_legal_actions": _owner.call("_ai_legal_actions", actor)},
		"own_private_facts": {"schema_version": 1, "source_revision": maxi(1, int(_owner.get("_batch_number"))), "viewer_id": actor, "own_cards": _owner.call("_ai_own_cards", actor)},
	}

func _compare_adapt(label: String, actor: String, inputs: Dictionary, should_accept: bool, expected_reason: String = "", read_only_sources: bool = false) -> Dictionary:
	var reference: RefCounted = ReferenceAdapter.new()
	var candidate: RefCounted = CandidateAdapter.new()
	var reference_input: Dictionary = inputs.duplicate(true)
	var candidate_input: Dictionary = inputs.duplicate(true)
	if read_only_sources:
		for source_name: String in ["map_receipt", "public_facilities", "legal_targets", "own_private_facts"]:
			(reference_input[source_name] as Dictionary).make_read_only()
			(candidate_input[source_name] as Dictionary).make_read_only()
	var reference_bytes_before: PackedByteArray = var_to_bytes(reference_input)
	var candidate_bytes_before: PackedByteArray = var_to_bytes(candidate_input)
	var adapt_started_usec: int = Time.get_ticks_usec()
	var original: Dictionary = reference.call("adapt", actor, reference_input["map_receipt"], reference_input["public_facilities"], reference_input["legal_targets"], reference_input["own_private_facts"]) as Dictionary
	var original_adapt_usec: int = Time.get_ticks_usec() - adapt_started_usec
	adapt_started_usec = Time.get_ticks_usec()
	var actual: Dictionary = candidate.call("adapt", actor, candidate_input["map_receipt"], candidate_input["public_facilities"], candidate_input["legal_targets"], candidate_input["own_private_facts"]) as Dictionary
	var candidate_adapt_usec: int = Time.get_ticks_usec() - adapt_started_usec
	if label.begins_with("actual_seat_"):
		_actual_original_adapt_usec += original_adapt_usec
		_actual_candidate_adapt_usec += candidate_adapt_usec
	var reference_debug: Dictionary = reference.call("debug_snapshot") as Dictionary
	var candidate_debug: Dictionary = candidate.call("debug_snapshot") as Dictionary
	_expect(var_to_bytes(original) == var_to_bytes(actual), label + " complete adapt DTO bytes match reference")
	_expect(var_to_bytes(reference_debug) == var_to_bytes(candidate_debug), label + " first rejection reason and original adapter counters match reference")
	_expect(var_to_bytes(reference_input) == reference_bytes_before, label + " reference leaves complete input bytes unchanged")
	_expect(var_to_bytes(candidate_input) == candidate_bytes_before, label + " candidate leaves complete input bytes unchanged")
	if read_only_sources:
		for source_name: String in ["map_receipt", "public_facilities", "legal_targets", "own_private_facts"]:
			_expect((reference_input[source_name] as Dictionary).is_read_only() and (candidate_input[source_name] as Dictionary).is_read_only(), label + " full source stays legally readonly " + source_name)
	_expect(original.is_empty() == (not should_accept) and actual.is_empty() == (not should_accept), label + " expected acceptance/rejection holds")
	if not expected_reason.is_empty():
		_expect(str(reference_debug.get("last_reason_code", "")) == expected_reason and str(candidate_debug.get("last_reason_code", "")) == expected_reason, label + " preserves exact first rejection ordering")
	if should_accept:
		_expect(bool(ReferenceAdapter.validation_report(original).get("valid", false)), label + " complete original DTO validates")
		_expect(bool(CandidateAdapter.validation_report(actual).get("valid", false)), label + " complete candidate DTO validates")
		_expect(var_to_bytes(reference.call("detached_observation")) == var_to_bytes(candidate.call("detached_observation")), label + " retained detached complete observations match")
		var detached_before: PackedByteArray = var_to_bytes(candidate.call("detached_observation"))
		actual["component_detached_copy_probe"] = true
		_expect(var_to_bytes(candidate.call("detached_observation")) == detached_before, label + " returned DTO remains detached from adapter retained copy")
		actual.erase("component_detached_copy_probe")
	_adapt_cases.append({"case": label, "accepted": not original.is_empty(), "reason": str(reference_debug.get("last_reason_code", "")), "reference_dto_sha256": _bytes_sha256(var_to_bytes(original)), "candidate_dto_sha256": _bytes_sha256(var_to_bytes(actual)), "original_adapt_usec": original_adapt_usec, "candidate_adapt_usec": candidate_adapt_usec})
	return original

func _test_bad_full_inputs(actor: String, inputs: Dictionary, seat: int) -> void:
	var bad: Dictionary = inputs.duplicate(true)
	(bad["map_receipt"] as Dictionary)["map_fingerprint"] = "invalid"
	(bad["own_private_facts"] as Dictionary)["viewer_id"] = "foreign.viewer"
	_compare_adapt("seat_%d_bad_actor_first" % seat, "invalid actor", bad, false, "actor_id_invalid")
	bad = inputs.duplicate(true)
	(bad["map_receipt"] as Dictionary)["opponent_hand"] = []
	(bad["own_private_facts"] as Dictionary)["viewer_id"] = "foreign.viewer"
	_compare_adapt("seat_%d_privacy_before_viewer" % seat, actor, bad, false, "integration_source_privacy_rejected")
	bad = inputs.duplicate(true)
	(bad["own_private_facts"] as Dictionary)["viewer_id"] = "foreign.viewer"
	(bad["map_receipt"] as Dictionary)["map_fingerprint"] = "invalid"
	_compare_adapt("seat_%d_viewer_before_map_binding" % seat, actor, bad, false, "own_private_facts_viewer_mismatch")
	bad = inputs.duplicate(true)
	(bad["map_receipt"] as Dictionary)["map_fingerprint"] = "invalid"
	(bad["public_facilities"] as Dictionary)["public_facility_slots"] = []
	_compare_adapt("seat_%d_map_binding_before_missing_slots" % seat, actor, bad, false, "map_receipt_binding_invalid")
	bad = inputs.duplicate(true)
	(bad["public_facilities"] as Dictionary)["public_facility_slots"] = []
	(bad["own_private_facts"] as Dictionary).erase("own_cards")
	_compare_adapt("seat_%d_missing_slots_before_cards" % seat, actor, bad, false, "public_facility_slots_missing")
	bad = inputs.duplicate(true)
	var slots: Array = (bad["public_facilities"] as Dictionary)["public_facility_slots"] as Array
	if not slots.is_empty():
		(slots[0] as Dictionary)["unexpected_slot_field"] = true
	(bad["own_private_facts"] as Dictionary)["own_cards"] = [{"bad_card_field": true}]
	_compare_adapt("seat_%d_public_slot_before_actor_card" % seat, actor, bad, false, "public_facility_slot_invalid")

func _test_reused_adapter_contexts(actor: String, inputs: Dictionary, seat: int) -> void:
	var reference: RefCounted = ReferenceAdapter.new()
	var candidate: RefCounted = CandidateAdapter.new()
	var changed_revision: Dictionary = inputs.duplicate(true)
	for source_name: String in ["map_receipt", "public_facilities", "legal_targets", "own_private_facts"]:
		(changed_revision[source_name] as Dictionary)["source_revision"] = 2
	var changed_sunlight: Dictionary = changed_revision.duplicate(true)
	var map: Dictionary = changed_sunlight["map_receipt"] as Dictionary
	var regions: Array = map.get("region_ids", []) as Array
	if not regions.is_empty():
		var region: String = str(regions[0])
		var sunlight: Dictionary = map.get("sunlight_by_region", {}) as Dictionary
		var new_state: String = "dark" if str(sunlight.get(region, "dark")) == "sunlit" else "sunlit"
		sunlight[region] = new_state
		map["sunlight_by_region"] = sunlight
		for slot_variant: Variant in (changed_sunlight["public_facilities"] as Dictionary)["public_facility_slots"] as Array:
			var slot: Dictionary = slot_variant as Dictionary
			if str(slot.get("region_id", "")) == region:
				slot["solar_efficiency_state"] = new_state
	var invalid: Dictionary = inputs.duplicate(true)
	(invalid["map_receipt"] as Dictionary)["map_fingerprint"] = "invalid"
	# These are detached pure-adapter contexts derived from actual native reads;
	# no changed source is ever written into Owner or a native gameplay object.
	var contexts: Array[Dictionary] = [inputs.duplicate(true), changed_revision, changed_sunlight, invalid, inputs.duplicate(true)]
	var dto_hashes: Array[String] = []
	for context_index: int in range(contexts.size()):
		var context: Dictionary = contexts[context_index]
		var context_before: PackedByteArray = var_to_bytes(context)
		var original: Dictionary = reference.call("adapt", actor, context["map_receipt"], context["public_facilities"], context["legal_targets"], context["own_private_facts"]) as Dictionary
		var actual: Dictionary = candidate.call("adapt", actor, context["map_receipt"], context["public_facilities"], context["legal_targets"], context["own_private_facts"]) as Dictionary
		var label: String = "seat_%d_reused_context_%d" % [seat, context_index]
		_expect(var_to_bytes(original) == var_to_bytes(actual), label + " complete DTO bytes match")
		_expect(var_to_bytes(reference.call("debug_snapshot")) == var_to_bytes(candidate.call("debug_snapshot")), label + " original validation counters and reason agree")
		_expect(var_to_bytes(reference.call("detached_observation")) == var_to_bytes(candidate.call("detached_observation")), label + " retained observation freshness agrees")
		_expect(var_to_bytes(context) == context_before, label + " detached source bytes unchanged")
		_expect(original.is_empty() == (context_index == 3), label + " expected complete-context acceptance or rejection")
		dto_hashes.append(_bytes_sha256(var_to_bytes(original)))
	_expect(dto_hashes[0] != dto_hashes[1] and dto_hashes[1] != dto_hashes[2], "seat_%d source revision and sunlight changes produce fresh complete DTO fingerprints" % seat)
	_expect(dto_hashes[0] == dto_hashes[4], "seat_%d original context is restored exactly after rejected context" % seat)
	_adapt_cases.append({"case": "seat_%d_reused_contexts" % seat, "complete_dto_sha256_by_context": dto_hashes, "contexts": ["actual", "revision_changed", "sunlight_changed", "invalid_binding", "actual_restored"]})

func _intent(action: String, payload: Dictionary = {}) -> Dictionary:
	return _flow.call("submit_intent", _flow.call("issue_intent", action, payload)) as Dictionary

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
		"locks": _owner.get("_locked_by_player"), "track": track.get("_state"), "dbg": dbg,
		"kernel_complete_snapshot": _kernel.call("capture_snapshot"),
		"tick": int(_kernel.call("current_tick")), "clock": _owner.get("_clock_msec"),
	})

func _source_binding() -> Dictionary:
	var result: Dictionary = {}
	for path: String in [
		"res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd", REFERENCE_PATH,
		"res://scripts/v07_adapters/v07_canonical_data_codec.gd",
		"res://scripts/v075_runtime/v075_runtime_owner.gd", "res://scripts/v074_runtime/v074_runtime_owner.gd",
		"res://scripts/v075_runtime/v075_application_flow.gd", "res://scripts/v076/simulation/v076_deterministic_kernel.gd",
	]:
		result[path] = FileAccess.get_sha256(path)
	return result

func _bytes_sha256(value: PackedByteArray) -> String:
	var context: HashingContext = HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(value)
	return context.finish().hex_encode()

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _finish() -> void:
	_report["schema"] = "V076AIAdapterDecoratedSortParityV1"
	_report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	_report["checks"] = _checks
	_report["failures"] = _failures
	_report["sort_cases"] = _sort_cases
	_report["adapt_cases"] = _adapt_cases
	_report["evidence_class"] = "ORIGINAL_COMPLETE_ADAPTER_AND_ACTUAL_MAIN_GENESIS_INPUT_PARITY"
	_report["reference_original_adapter_sha256"] = ORIGINAL_ADAPTER_SHA256
	_report["fixture_authority_writes"] = 0
	_report["direct_gameplay_commands"] = 0
	_report["kernel_ticks_committed_by_component"] = 0
	_report["performance_acceptance"] = false
	_report["natural_frame_acceptance"] = false
	var output_path: String = OS.get_environment("V076_ADAPTER_SORT_PARITY_OUTPUT")
	if output_path.is_empty():
		output_path = "E:/SpaceSyndicateData/development/20261001/pure-asset-facility-context/giant-consume-178/adapter-decorated-sort-v1/adapter-sort-parity-report.json"
	output_path = output_path.replace("\\", "/")
	if output_path.is_absolute_path() and output_path.to_lower().begins_with("e:/spacesyndicatedata/"):
		var file: FileAccess = FileAccess.open(output_path, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(_report, "\t"))
			file.close()
		else:
			_expect(false, "explicit E parity output opens")
	else:
		_expect(false, "parity output remains in authorized E storage")
	_report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	_report["checks"] = _checks
	_report["failures"] = _failures
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", _saved_worker_env)
	if is_instance_valid(_main):
		current_scene = null
		_main.queue_free()
	for unused: int in range(4):
		await process_frame
	print("V076_AI_ADAPTER_DECORATED_SORT_PARITY|%s" % JSON.stringify(_report))
	quit(0 if _failures.is_empty() else 1)
