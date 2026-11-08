extends SceneTree

const Owner := preload("res://scripts/v074_runtime/v074_runtime_owner.gd")
const Candidate := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const Legacy := preload("res://tests/fixtures/v074_player_map_legacy_adapter.gd")
const Profile := preload("res://tests/fixtures/v074_player_map_profile_adapter.gd")
const Wire := preload("res://scripts/semantic/semantic_wire_v1.gd")
const CASES := [
	{"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"},
	{"region_count": 18, "geography_complexity": "COMPLEX", "land_ocean_profile": "ARCHIPELAGO"},
]
const SAMPLES := 5
const ITERATIONS := 3

var _checks := 0
var _failures: Array[String] = []
var _cost_rows: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_request_string_dedup_gate()
	for case_variant in CASES:
		_run_case(case_variant as Dictionary)
	print("V074_PLAYER_MAP_EXACT_READ_MEMO_TEST|status=%s|passed=%d|total=%d|details=%s" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_failures),
	])
	print("V074_PLAYER_MAP_EXACT_READ_MEMO_COST|%s" % JSON.stringify({
		"scope": "native_map_adapter_component_only", "fluidity_proven": false,
		"samples": SAMPLES, "iterations_per_sample": ITERATIONS, "rows": _cost_rows,
	}))
	quit(0 if _failures.is_empty() else 1)


func _test_request_string_dedup_gate() -> void:
	var repeated := "repeat.shared.field"
	var occurrence_bytes := 16 + 4 * repeated.length()
	var exact_array_bytes := 128 + 2 * occurrence_bytes
	var exact_array_budget: Array = [3, exact_array_bytes]
	_expect(Candidate._read_memo_type_gate([repeated, repeated], exact_array_budget, 0) and exact_array_budget == [0, 0], "repeated strings still charge every occurrence's node and worst-case UTF8 budget")
	_expect(not Candidate._read_memo_type_gate([repeated, repeated], [3, exact_array_bytes - 1], 0), "a repeated string cannot borrow the first occurrence's byte allowance")
	_expect(not Candidate._read_memo_type_gate([repeated, repeated], [2, exact_array_bytes], 0), "a repeated string cannot bypass the second node charge")
	var same_key_and_value: Dictionary = {}
	same_key_and_value[repeated] = repeated
	var exact_dictionary_bytes := 256 + 2 * occurrence_bytes
	var exact_dictionary_budget: Array = [3, exact_dictionary_bytes]
	_expect(Candidate._read_memo_type_gate(same_key_and_value, exact_dictionary_budget, 0) and exact_dictionary_budget == [0, 0], "same dictionary key and value each retain their node and byte charges")
	_expect(not Candidate._read_memo_type_gate(same_key_and_value, [3, exact_dictionary_bytes - 1], 0), "dictionary key reuse cannot hide an over-budget value")
	_expect(Candidate._read_memo_type_gate(repeated, [1, occurrence_bytes], 0), "a separate request validates the same immutable string with its own budget")
	_expect(not Candidate._read_memo_type_gate(repeated, [1, occurrence_bytes - 1], 0), "an earlier valid request cannot override a later request's insufficient budget")
	var unsupported_object := RefCounted.new()
	_expect(not Candidate._read_memo_type_gate([repeated, repeated, unsupported_object], [8, 8192], 0), "a repeated-string prefix cannot conceal a later unsupported Object")
	_expect(not Candidate._read_memo_type_gate([repeated, repeated, NAN], [8, 8192], 0), "a repeated-string prefix cannot conceal a later NaN")
	_expect(not Candidate._read_memo_type_gate([repeated, repeated, INF], [8, 8192], 0), "a repeated-string prefix cannot conceal a later infinite float")
	_expect(Candidate._read_memo_type_gate([repeated, repeated], [3, exact_array_bytes], 0), "the next valid request remains independent after rejected Object and float requests")


func _run_case(config: Dictionary) -> void:
	var label := "%d.%s.%s" % [int(config.get("region_count", 0)), config.get("geography_complexity"), config.get("land_ocean_profile")]
	var owner := Owner.new()
	root.add_child(owner)
	owner.set_process(false)
	var request := config.duplicate(true)
	request["map_seed"] = 900626424
	var started := owner.start_new_game(4, 900626424, false, false, request)
	_expect(bool(started.get("accepted", false)), "%s native match starts" % label)
	if not bool(started.get("accepted", false)):
		owner.free()
		return
	owner.set_process(false)
	var authority_before := _authority_bytes(owner)
	var viewer_id := owner.local_player_id()
	var receipt := owner.call("_player_map_receipt", true) as Dictionary
	var facilities := owner.call("_public_facility_slots") as Array
	var legal := owner.legal_card_actions(viewer_id)
	var adapter := Candidate.new()
	var legacy := Legacy.new()
	var original := _compare(adapter, legacy, viewer_id, receipt, facilities, legal, label + ".cold")
	var input_bytes: PackedByteArray = adapter.get("_read_memo_input_bytes")
	var output_bytes: PackedByteArray = adapter.get("_read_memo_output_bytes")
	_expect(not input_bytes.is_empty() and input_bytes.size() <= Candidate.READ_MEMO_MAX_KEY_BYTES, "%s valid native input binds bounded exact memo" % label)
	_expect(not output_bytes.is_empty() and output_bytes.size() <= Candidate.READ_MEMO_MAX_OUTPUT_BYTES, "%s validated detached output binds bounded memo" % label)
	for index in range(3):
		var hit := _compare(adapter, legacy, viewer_id, receipt, facilities, legal, label + ".same.%d" % index)
		_expect(_same(hit, original), "%s unchanged event returns complete projection" % label)
		_expect(adapter.get("_read_memo_input_bytes") == input_bytes and adapter.get("_read_memo_output_bytes") == output_bytes, "%s unchanged exact input/output proof stays bound" % label)
	_test_changes(adapter, legacy, viewer_id, receipt, facilities, legal, label)
	_test_poison(adapter, legacy, viewer_id, receipt, facilities, legal, label)
	_test_packet_model(adapter, legacy, viewer_id, receipt, facilities, legal, label)
	_test_output_gate_bypass(adapter, legacy, viewer_id, receipt, facilities, legal, label)
	_test_types_and_bounds(adapter, legacy, viewer_id, receipt, facilities, legal, label)
	_test_invalid(adapter, legacy, viewer_id, receipt, facilities, legal, label)
	var detached := _compare(adapter, legacy, viewer_id, receipt, facilities, legal, label + ".detached")
	((detached.get("regions", []) as Array)[0] as Dictionary)["display_name"] = "CALLER_ONLY"
	var popup := adapter.region_popup(str((receipt.get("region_ids", []) as Array)[0]))
	popup["display_name"] = "CALLER_POPUP_ONLY"
	_compare(adapter, legacy, viewer_id, receipt, facilities, legal, label + ".detached_recovery")
	_measure_cost(viewer_id, receipt, facilities, legal, label)
	_expect(_authority_bytes(owner) == authority_before, "%s all projection reads leave native map/RNG/assets/facilities/solar/batch unchanged" % label)
	owner.free()


func _compare(adapter: RefCounted, legacy: RefCounted, viewer_id: String, receipt: Dictionary, facilities: Array, legal: Array, label: String) -> Dictionary:
	var previous := legacy.call("adapt", viewer_id, receipt, facilities, legal) as Dictionary
	var current := adapter.call("adapt", viewer_id, receipt, facilities, legal) as Dictionary
	_expect(_same(current, previous), "%s complete sealed projection byte parity" % label)
	_expect(_same(adapter.call("debug_snapshot"), legacy.call("debug_snapshot")), "%s adapter counters and reason bytes match legacy" % label)
	if not current.is_empty():
		_expect(bool(Candidate.validation_report(current).get("valid", false)), "%s final full validation passes" % label)
		for region_id in receipt.get("region_ids", []) as Array:
			_expect(_same(adapter.call("region_popup", str(region_id)), legacy.call("region_popup", str(region_id))), "%s %s complete popup parity" % [label, region_id])
		var options := adapter.get("_legal_actions") as Array
		if not options.is_empty():
			var row := options[0] as Dictionary
			var new_target := adapter.call("resolve_target", str(row.get("card_instance_id", "")), str(row.get("target_region_id", "")), str(row.get("facility_type", "")), str(row.get("industry_id", "")), str(row.get("facility_action_mode", ""))) as Dictionary
			var old_target := legacy.call("resolve_target", str(row.get("card_instance_id", "")), str(row.get("target_region_id", "")), str(row.get("facility_type", "")), str(row.get("industry_id", "")), str(row.get("facility_action_mode", ""))) as Dictionary
			_expect(_same(new_target, old_target), "%s target resolver bytes and authority remain exact" % label)
		_expect(_same(adapter.call("debug_snapshot"), legacy.call("debug_snapshot")), "%s popup/target counters and reasons match legacy" % label)
	return current


func _test_changes(adapter: RefCounted, legacy: RefCounted, viewer_id: String, receipt: Dictionary, facilities: Array, legal: Array, label: String) -> void:
	var original_key: PackedByteArray = adapter.get("_read_memo_input_bytes")
	var changed_map := receipt.duplicate(true)
	changed_map["source_revision"] = 7
	_compare(adapter, legacy, viewer_id, changed_map, facilities, legal, label + ".same_revision_base")
	var revision_key: PackedByteArray = adapter.get("_read_memo_input_bytes")
	changed_map["ignored_public_note"] = "current change without revision change"
	_compare(adapter, legacy, viewer_id, changed_map, facilities, legal, label + ".same_revision_change")
	_expect(adapter.get("_read_memo_input_bytes") != revision_key, "%s same-revision input change forces fresh complete key" % label)
	var changed_facilities := facilities.duplicate(true)
	if not changed_facilities.is_empty():
		(changed_facilities[0] as Dictionary)["warehouse_stock"] = {"life": 42}
		_compare(adapter, legacy, viewer_id, receipt, changed_facilities, legal, label + ".private_input_change")
		_expect(adapter.get("_read_memo_input_bytes") != original_key, "%s private source field change also changes exact key" % label)
	var changed_legal := legal.duplicate(true)
	if not changed_legal.is_empty():
		(changed_legal[0] as Dictionary)["selection_revision"] = 9
		_compare(adapter, legacy, viewer_id, receipt, facilities, changed_legal, label + ".legal_change")
		_expect(adapter.get("_read_memo_input_bytes") != original_key, "%s legal revision change binds a fresh key" % label)
	var changed_solar := receipt.duplicate(true)
	var solar := changed_solar.get("solar_state_by_region", {}) as Dictionary
	if not solar.is_empty():
		var row := solar.get(solar.keys()[0], {}) as Dictionary
		row["sunlit"] = not bool(row.get("sunlit", false))
		row["solar_efficiency_multiplier_bps"] = 20000 if bool(row.get("sunlit", false)) else 10000
		_compare(adapter, legacy, viewer_id, changed_solar, facilities, legal, label + ".solar_change")
		_expect(adapter.get("_read_memo_input_bytes") != original_key, "%s current solar change binds a fresh key" % label)
	_compare(adapter, legacy, "player.other.viewer", receipt, facilities, legal, label + ".viewer_change")
	_expect(adapter.get("_read_memo_input_bytes") != original_key, "%s different viewer has a distinct complete key" % label)
	_compare(adapter, legacy, viewer_id, receipt, facilities, legal, label + ".changes_restored")


func _test_poison(adapter: RefCounted, legacy: RefCounted, viewer_id: String, receipt: Dictionary, facilities: Array, legal: Array, label: String) -> void:
	var poisoned := (adapter.get("_projection") as Dictionary).duplicate(true)
	((poisoned.get("regions", []) as Array)[0] as Dictionary)["ai_plan"] = "PRIVATE_SENTINEL"
	poisoned.erase("projection_fingerprint")
	poisoned = Wire.sealed_copy(poisoned, "projection_fingerprint")
	_expect(str(Candidate.validation_report(poisoned).get("reason_code", "")) == "projection_private_field_detected", "%s resealed poison is actually private-invalid" % label)
	adapter.set("_projection", poisoned)
	_compare(adapter, legacy, viewer_id, receipt, facilities, legal, label + ".resealed_projection_poison")
	var popups := adapter.get("_region_popups") as Dictionary
	var first_popup := popups.get(popups.keys()[0], {}) as Dictionary
	first_popup["private_source"] = "PRIVATE_SENTINEL"
	_compare(adapter, legacy, viewer_id, receipt, facilities, legal, label + ".popup_poison")
	var internal_legal := adapter.get("_legal_actions") as Array
	if not internal_legal.is_empty():
		(internal_legal[0] as Dictionary)["expected_rank"] = 999
		_compare(adapter, legacy, viewer_id, receipt, facilities, legal, label + ".legal_state_poison")
	var object_poison := adapter.get("_projection") as Dictionary
	object_poison["ignored_object"] = RefCounted.new()
	_compare(adapter, legacy, viewer_id, receipt, facilities, legal, label + ".output_object_poison")
	_expect(not Wire.contains_key_recursive(adapter.call("projection"), Candidate.PRIVATE_KEYS), "%s poisoned raw data never survives the next complete projection" % label)


func _test_packet_model(adapter: RefCounted, legacy: RefCounted, viewer_id: String, receipt: Dictionary, facilities: Array, legal: Array, label: String) -> void:
	var expected: Dictionary = adapter.call("projection") as Dictionary
	var original_packet: PackedByteArray = (adapter.get("_read_model_packet") as PackedByteArray).duplicate()
	var original_proof: PackedByteArray = (adapter.get("_read_model_verified_packet") as PackedByteArray).duplicate()
	_expect(not original_packet.is_empty() and original_packet == original_proof, "%s main packet is exactly bound to independently duplicated verified bytes" % label)
	_expect((adapter.get("_read_model_fallback") as Array).is_empty() and bool(adapter.call("_read_model_packet_intact")), "%s native validated model retains only an intact bounded packet" % label)
	var decoded: Variant = bytes_to_var(original_packet)
	_expect(decoded is Array and (decoded as Array).size() == 3 and (decoded as Array)[0] is Dictionary and (decoded as Array)[1] is Dictionary and (decoded as Array)[2] is Array, "%s cold packet round-trips the exact three typed model components without Object decoding" % label)
	_expect(Candidate._read_memo_type_gate(decoded, [Candidate.READ_MEMO_MAX_NODES, Candidate.READ_MEMO_MAX_OUTPUT_BYTES], 0), "%s exact decoded producer packet retains the original complete type and budget gate" % label)
	_expect(_same((decoded as Array)[0], expected), "%s packet projection bytes equal the full sealed native projection" % label)
	var raw_projection: Dictionary = adapter.get("_projection") as Dictionary
	((raw_projection.get("regions", []) as Array)[0] as Dictionary)["ai_plan"] = "RAW_GET_COPY_ONLY"
	raw_projection.assign({"ignored_raw_assign": true})
	var raw_popups: Dictionary = adapter.get("_region_popups") as Dictionary
	raw_popups.assign({"ignored_raw_assign": true})
	var raw_legal: Array = adapter.get("_legal_actions") as Array
	raw_legal.assign([])
	_expect(_same(adapter.call("projection"), expected), "%s raw getter nested edits and Dict/Array assign cannot modify retained byte model" % label)
	_expect(adapter.get("_read_model_packet") == original_packet and adapter.get("_read_model_verified_packet") == original_proof and not bool(adapter.get("_read_model_tainted")), "%s raw getter copies neither change packet bytes nor taint trusted output" % label)
	var outward_packet: PackedByteArray = adapter.call("_read_memo_current_output_bytes")
	outward_packet[0] = (int(outward_packet[0]) + 1) % 256
	_expect(adapter.get("_read_model_packet") == original_packet and adapter.get("_read_model_verified_packet") == original_proof, "%s outward byte helper also returns an independent duplicate" % label)
	var first_region := str((receipt.get("region_ids", []) as Array)[0])
	var p1: Dictionary = adapter.call("region_popup", first_region) as Dictionary
	var p2: Dictionary = adapter.call("region_popup", first_region) as Dictionary
	p1["display_name"] = "FIRST_CALL_ONLY"
	_expect(p2.get("display_name") != "FIRST_CALL_ONLY", "%s popup APIs decode distinct mutable copies on separate calls" % label)
	for field in ["_projection", "_region_popups", "_legal_actions"]:
		var replacement: Variant = adapter.get(field)
		adapter.set(field, replacement)
		_expect(bool(adapter.get("_read_model_tainted")) and not bool(adapter.call("_read_model_packet_intact")), "%s whole-root replacement of %s invalidates the trusted packet even when value-equal" % [label, field])
		_expect((adapter.call("_read_model_values") as Array).is_empty(), "%s tainted model is never decoded/exposed before full adaptation" % label)
		_compare(adapter, legacy, viewer_id, receipt, facilities, legal, label + ".whole_root_taint." + field)
		_expect(not bool(adapter.get("_read_model_tainted")) and bool(adapter.call("_read_model_packet_intact")), "%s full producer rebuild rebinds model after %s replacement" % [label, field])
	for mutation in ["direct_index", "resize", "field_assignment", "malformed_replacement", "wrong_shape_replacement"]:
		var proof_before: PackedByteArray = (adapter.get("_read_model_verified_packet") as PackedByteArray).duplicate()
		var main: PackedByteArray = adapter.get("_read_model_packet")
		match mutation:
			"direct_index":
				main[main.size() - 1] = (int(main[main.size() - 1]) + 1) % 256
			"resize":
				main.resize(main.size() - 1)
			"field_assignment":
				main = var_to_bytes("a different primitive packet")
			"malformed_replacement":
				main = PackedByteArray([255, 255, 255])
			"wrong_shape_replacement":
				main = var_to_bytes([{}, [], {}])
		# PackedByteArray has no assign() method; field assignment is its whole
		# packet replacement case. Explicit set also covers runtimes where get()
		# yielded a copied Variant rather than a shared packed-array alias.
		adapter.set("_read_model_packet", main)
		_expect(adapter.get("_read_model_verified_packet") == proof_before, "%s %s cannot share-poison the independently duplicated witness" % [label, mutation])
		_expect(not bool(adapter.call("_read_model_packet_intact")), "%s %s is detected by exact native packet comparison" % [label, mutation])
		_expect((adapter.call("_read_model_values") as Array).is_empty(), "%s %s is rejected before any decode including malformed bytes" % [label, mutation])
		_compare(adapter, legacy, viewer_id, receipt, facilities, legal, label + ".packet_mutation." + mutation)
		_expect(bool(adapter.call("_read_model_packet_intact")) and adapter.get("_read_model_packet") == original_packet, "%s %s recovers only through a full original producer adaptation" % [label, mutation])
	var unsupported: Array = (bytes_to_var(original_packet) as Array).duplicate(true)
	(unsupported[0] as Dictionary)["ignored_object"] = RefCounted.new()
	_expect(Candidate._read_memo_output_bytes_for(unsupported).is_empty(), "%s Object output is rejected by original gate before encoding and cannot become a verified packet" % label)
	_compare(adapter, legacy, viewer_id, receipt, facilities, legal, label + ".packet_tests_restored")


func _test_output_gate_bypass(adapter: RefCounted, legacy: RefCounted, viewer_id: String, receipt: Dictionary, facilities: Array, legal: Array, label: String) -> void:
	_expect(not legal.is_empty(), "%s native legal rows exist for original output-budget bypass coverage" % label)
	if legal.is_empty():
		return
	# Keep production normalizers and validators in the path. An overlong legacy
	# expected identity drops that binding, but the original adapter still keeps
	# the normalized legal row and accepts the resulting complete projection.
	# Only original memo eligibility is exceeded, without new rules or state edits.
	var changed_legal: Array = legal.duplicate(true)
	(changed_legal[0] as Dictionary)["expected_facility_id"] = "x".repeat((Candidate.READ_MEMO_MAX_OUTPUT_BYTES >> 2) + 1)
	var bypassed: Dictionary = _compare(adapter, legacy, viewer_id, receipt, facilities, changed_legal, label + ".output_budget_bypass")
	_expect(not bypassed.is_empty(), "%s original accepted output-budget bypass does not become a new rejection" % label)
	_expect((adapter.get("_read_memo_input_bytes") as PackedByteArray).is_empty() and (adapter.get("_read_memo_output_bytes") as PackedByteArray).is_empty(), "%s budget-bypass output never binds a memo input or proof" % label)
	_expect((adapter.get("_read_model_packet") as PackedByteArray).is_empty() and (adapter.get("_read_model_verified_packet") as PackedByteArray).is_empty(), "%s output-budget bypass does not attempt forbidden packet encoding" % label)
	_expect((adapter.get("_read_model_fallback") as Array).size() == 3 and not bool(adapter.call("_read_model_packet_intact")), "%s original bypass is retained only as uncached fallback" % label)
	var copied: Dictionary = adapter.get("_projection") as Dictionary
	copied.assign({"caller_only": true})
	var copied_legal: Array = adapter.get("_legal_actions") as Array
	copied_legal.assign([])
	_expect(_same(adapter.call("projection"), bypassed), "%s fallback compatibility getters also isolate outward modifications" % label)
	_compare(adapter, legacy, viewer_id, receipt, facilities, changed_legal, label + ".output_budget_bypass_again")
	_expect((adapter.get("_read_memo_input_bytes") as PackedByteArray).is_empty(), "%s identical output-budget bypass still requires original full adaptation" % label)
	_compare(adapter, legacy, viewer_id, receipt, facilities, legal, label + ".output_budget_restored")
	_expect(bool(adapter.call("_read_model_packet_intact")), "%s supported native source re-enters verified packet path after fallback" % label)


func _test_types_and_bounds(adapter: RefCounted, legacy: RefCounted, viewer_id: String, receipt: Dictionary, facilities: Array, legal: Array, label: String) -> void:
	var nil_map := receipt.duplicate(true)
	nil_map["ignored_type_value"] = null
	_compare(adapter, legacy, viewer_id, nil_map, facilities, legal, label + ".nil")
	_expect(not (adapter.get("_read_memo_input_bytes") as PackedByteArray).is_empty(), "%s actual NIL may bind a typed exact key" % label)
	var signal_node := Node.new()
	var typed_nodes: Array[Node] = []
	var typed_node_dictionary: Dictionary[String, Node] = {}
	for special in [
		RefCounted.new(), Callable(self, "_run"), signal_node.tree_entered,
		PackedStringArray(["ignored"]), typed_nodes, typed_node_dictionary,
		NAN, INF, Vector3(INF, 0.0, 0.0), Vector3(0.0, NAN, 0.0),
	]:
		var special_map := nil_map.duplicate(true)
		special_map["ignored_type_value"] = special
		_compare(adapter, legacy, viewer_id, special_map, facilities, legal, label + ".special_type")
		_expect((adapter.get("_read_memo_input_bytes") as PackedByteArray).is_empty(), "%s nonfinite/non-scalar Unicode/Object metadata/unsupported types bypass before encoding and clear memo" % label)
	signal_node.free()
	# String.chr sanitizes invalid scalars before our gate and emits diagnostics.
	# Probe the exact production predicate without constructing invalid Strings.
	for scalar in [-1, 0, 0xd800, 0xdbff, 0xdc00, 0xdfff, 0x110000]:
		_expect(not Candidate._read_memo_unicode_scalar_allowed(scalar), "%s raw unsupported Unicode scalar is rejected" % label)
	for scalar in [1, 0xd7ff, 0xe000, 0x10ffff]:
		_expect(Candidate._read_memo_unicode_scalar_allowed(scalar), "%s scalar boundaries are accepted" % label)
	_expect(Candidate._read_memo_type_gate(null, [10, 16], 0), "%s NIL is a distinct permitted typed scalar" % label)
	_expect(not Candidate._read_memo_type_gate("x", [10, 19], 0), "%s scalar UTF-8 worst-case bytes are charged before encoding" % label)
	_expect(not Candidate._read_memo_type_gate([], [10, 127], 0), "%s array header/metadata bytes are charged before encoding" % label)
	_expect(not Candidate._read_memo_type_gate({}, [10, 255], 0), "%s dictionary header/metadata bytes are charged before encoding" % label)
	_expect(Candidate._read_memo_type_gate("汉😀", [10, 32], 0), "%s valid CJK and astral Unicode scalars pass the type gate" % label)
	var oversized := receipt.duplicate(true)
	oversized["ignored_large_string"] = "x".repeat(Candidate.READ_MEMO_MAX_KEY_BYTES + 1)
	_compare(adapter, legacy, viewer_id, oversized, facilities, legal, label + ".bytes_bound")
	_expect((adapter.get("_read_memo_input_bytes") as PackedByteArray).is_empty(), "%s over-budget text never binds memo" % label)
	var many_nodes: Array = []
	many_nodes.resize(Candidate.READ_MEMO_MAX_NODES + 1)
	var excessive := receipt.duplicate(true)
	excessive["ignored_many_nodes"] = many_nodes
	_compare(adapter, legacy, viewer_id, excessive, facilities, legal, label + ".nodes_bound")
	_expect((adapter.get("_read_memo_input_bytes") as PackedByteArray).is_empty(), "%s over-budget node count bypasses memo" % label)
	var deep: Array = []
	var cursor := deep
	for _index in range(Candidate.READ_MEMO_MAX_DEPTH + 1):
		var child: Array = []
		cursor.append(child)
		cursor = child
	var too_deep := receipt.duplicate(true)
	too_deep["ignored_deep_array"] = deep
	_compare(adapter, legacy, viewer_id, too_deep, facilities, legal, label + ".depth_bound")
	_expect((adapter.get("_read_memo_input_bytes") as PackedByteArray).is_empty(), "%s over-budget depth bypasses memo" % label)
	_compare(adapter, legacy, viewer_id, receipt, facilities, legal, label + ".bounds_restored")
	_expect(not (adapter.get("_read_memo_input_bytes") as PackedByteArray).is_empty(), "%s valid input binds a fresh memo after bypass" % label)


func _test_invalid(adapter: RefCounted, legacy: RefCounted, viewer_id: String, receipt: Dictionary, facilities: Array, legal: Array, label: String) -> void:
	for field in ["ruleset_id", "map_fingerprint", "region_count"]:
		var invalid := receipt.duplicate(true)
		invalid[field] = -1 if field == "region_count" else "invalid"
		var rejected := _compare(adapter, legacy, viewer_id, invalid, facilities, legal, label + ".invalid_" + field)
		_expect(rejected.is_empty(), "%s invalid %s preserves rejection" % [label, field])
		_expect((adapter.get("_read_memo_input_bytes") as PackedByteArray).is_empty() and (adapter.get("_read_memo_output_bytes") as PackedByteArray).is_empty(), "%s invalid input clears successful memo" % label)
		_expect((adapter.get("_read_model_packet") as PackedByteArray).is_empty() and (adapter.get("_read_model_verified_packet") as PackedByteArray).is_empty() and (adapter.get("_read_model_fallback") as Array).is_empty(), "%s invalid input also clears every retained model source" % label)
	_compare(adapter, legacy, viewer_id, receipt, facilities, legal, label + ".invalid_restored")


func _measure_cost(viewer_id: String, receipt: Dictionary, facilities: Array, legal: Array, label: String) -> void:
	var adapter := Candidate.new()
	var legacy := Legacy.new()
	var profiler := Profile.new()
	var expected := legacy.adapt(viewer_id, receipt, facilities, legal)
	var profiled := profiler.adapt(viewer_id, receipt, facilities, legal)
	_expect(_same(expected, profiled), "%s instrumented baseline keeps complete sealed output bytes" % label)
	var cold_started := Time.get_ticks_usec()
	adapter.adapt(viewer_id, receipt, facilities, legal)
	var cold_us := Time.get_ticks_usec() - cold_started
	var old_samples: Array = []
	var new_samples: Array = []
	var input_probe_samples: Array = []
	var output_probe_samples: Array = []
	var decode_probe_samples: Array = []
	var model: Array = bytes_to_var(adapter.get("_read_model_packet") as PackedByteArray) as Array
	var full_output_probe_samples: Array = []
	for sample in range(SAMPLES):
		var order := [false, true] if sample % 2 == 0 else [true, false]
		for use_memo in order:
			var target: Variant = adapter if use_memo else legacy
			var started := Time.get_ticks_usec()
			for _iteration in range(ITERATIONS):
				target.adapt(viewer_id, receipt, facilities, legal)
			var elapsed := float(Time.get_ticks_usec() - started) / ITERATIONS
			(new_samples if use_memo else old_samples).append(elapsed)
		var probe_started := Time.get_ticks_usec()
		Candidate._read_memo_input_bytes_for(viewer_id, receipt, facilities, legal)
		input_probe_samples.append(Time.get_ticks_usec() - probe_started)
		probe_started = Time.get_ticks_usec()
		adapter.call("_read_memo_current_output_bytes")
		output_probe_samples.append(Time.get_ticks_usec() - probe_started)
		probe_started = Time.get_ticks_usec()
		adapter.call("_read_model_values")
		decode_probe_samples.append(Time.get_ticks_usec() - probe_started)
		probe_started = Time.get_ticks_usec()
		Candidate._read_memo_output_bytes_for(model)
		full_output_probe_samples.append(Time.get_ticks_usec() - probe_started)
	var old_median := _median(old_samples)
	var new_median := _median(new_samples)
	_cost_rows.append({
		"case": label, "native_legal_count": legal.size(), "public_facility_count": facilities.size(),
		"cold_memo_adapt_us": cold_us, "baseline_phase_us_single_sample": profiler.profile_us,
		"legacy_adapt_us_samples": old_samples, "memo_hit_adapt_us_samples": new_samples,
		"legacy_adapt_median_us": old_median, "memo_hit_adapt_median_us": new_median,
		"memo_hit_saved_percent": 100.0 * (1.0 - new_median / maxf(1.0, old_median)),
		"exact_input_probe_us_samples": input_probe_samples, "verified_packet_compare_copy_us_samples": output_probe_samples,
		"verified_packet_compare_decode_us_samples": decode_probe_samples, "original_full_output_type_encode_us_samples": full_output_probe_samples,
		"input_key_bytes": (adapter.get("_read_memo_input_bytes") as PackedByteArray).size(),
		"validated_output_bytes": (adapter.get("_read_memo_output_bytes") as PackedByteArray).size(),
	})


func _authority_bytes(owner: Node) -> PackedByteArray:
	return var_to_bytes({
		"map": owner.map_genesis_receipt(), "sun": owner.get("_current_sun_direction"),
		"asset_state": owner.get("_asset_state"), "facility_state": owner.get("_facility_state"),
		"solar_state": owner.get("_solar_state"), "region_sunlit": owner.get("_region_sunlit"),
		"batch_number": owner.get("_batch_number"),
	})


func _same(a: Variant, b: Variant) -> bool:
	return var_to_bytes(a) == var_to_bytes(b)


func _median(values: Array) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return float(sorted[int(sorted.size() / 2)])


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
