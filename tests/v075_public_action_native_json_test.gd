extends SceneTree

const Candidate := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const Reference := preload("res://tests/fixtures/v075_public_action_native_json_reference.gd")
const Native := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const COMPOSITION := "res://scenes/runtime/V075RuntimeComposition.tscn"
const SAMPLES := 5
const ITERATIONS := 3

var _checks: int = 0
var _failures: Array[String] = []
var _cost_rows: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_value_boundaries()
	await _test_actual_native_states()
	print("V075_PUBLIC_ACTION_NATIVE_JSON_TEST|status=%s|passed=%d|total=%d|details=%s" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_failures),
	])
	print("V075_PUBLIC_ACTION_NATIVE_JSON_COST|%s" % JSON.stringify({
		"component_only": true, "natural_gameplay": false, "fluidity_proven": false,
		"samples": SAMPLES, "iterations_per_sample": ITERATIONS, "rows": _cost_rows,
	}))
	quit(0 if _failures.is_empty() else 1)


func _test_value_boundaries() -> void:
	var control: String = ""
	for scalar: int in range(1, 32):
		control += String.chr(scalar)
	control += String.chr(0x2028) + String.chr(0x2029) + String.chr(0x10ffff)
	var unicode: Dictionary = {
		String.chr(0x10000): "astral", String.chr(0xe000): "bmp",
		"z": control, "a\\\"/\n": [null, true, false, -0.0, 0.0, 1.25, 1e-20, 1e20],
		"e": "NFC", "e\u0301": "NFD", "": false,
	}
	var reversed: Dictionary = {}
	var keys: Array = unicode.keys()
	keys.reverse()
	for key: Variant in keys:
		reversed[key] = unicode.get(key)
	var typed_strings: Array[String] = ["a", "z"]
	var typed_variant: Dictionary[String, Variant] = {"z": [null, 1.25], "a": Vector2(2.0, -3.0)}
	var typed_objects: Array[Object] = []
	var typed_object_map: Dictionary[String, Object] = {}
	var supported: Array = [
		null, true, false, 0, -1, 9007199254740991, 9007199254740992, -9007199254740992,
		-0.0, 0.0, 1.25, 1e-20, 1e20, INF, -INF,
		"", "simple", "中文", control, unicode, reversed,
		Vector2(2.0, -3.0), Vector3(-2.0, 0.125, 16.0), Color(0.25, 0.5, 0.75, 0.125),
		{"z": [null, Vector2(2.0, -3.0), Vector3.ONE, Color.WHITE], "a": {"int": 2147483648, "float": 1.0}},
		typed_strings, typed_variant, typed_objects, typed_object_map,
	]
	for index: int in range(supported.size()):
		var value: Variant = supported[index]
		_expect(Candidate._pure_data(value), "supported original pure boundary %d" % index)
		_compare_fingerprint(value, "supported.%d" % index)
	_expect(Candidate._fingerprint(unicode) == Candidate._fingerprint(reversed), "insertion order remains canonical")
	# Original JSON.stringify warns once for NaN; avoid turning diagnostics into
	# defensive-test success. Both paths use that same native leaf serializer.
	_expect(Candidate._pure_data(NAN) and Reference._pure_data(NAN), "existing NaN type eligibility remains unchanged; serialization intentionally not exercised")
	var object: RefCounted = RefCounted.new()
	for value: Variant in [
		StringName("same.name"), Vector2i(1, 2), Vector4.ONE, Rect2(1.0, 2.0, 3.0, 4.0),
		PackedInt32Array([1, 2]), PackedStringArray(["a", "z"]), object,
		{1: "integer key", "1": "String key"}, {StringName("key"): "StringName key"},
	]:
		_expect(not Candidate._pure_data(value), "unsupported original type remains on legacy fallback")
		_compare_fingerprint(value, "fallback.unknown")
	for depth: int in [32, 63, 64, 65, 80]:
		for shape: String in ["array", "dictionary", "alternating"]:
			var nested: Variant = "leaf"
			for index: int in range(depth):
				if shape == "dictionary" or (shape == "alternating" and index % 2 == 0):
					nested = {"z": nested}
				else:
					nested = [nested]
			_expect(Candidate._pure_data(nested) == (depth <= 64), "existing depth64 eligibility boundary %s.%d" % [shape, depth])
			_compare_fingerprint(nested, "depth.%s.%d" % [shape, depth])
	# Circular data and VM-stack-exhausting depths are never constructed.


func _compare_fingerprint(value: Variant, label: String) -> void:
	var original_json: String = JSON.stringify(Reference._canonical(value))
	var reference: String = Reference._fingerprint(value)
	_expect(reference == original_json.sha256_text().to_lower(), label + " original canonical hash is explicit")
	var current: String = Candidate._fingerprint(value)
	_expect(current == reference, label + " entry-local fingerprint exactly equals full original")
	if Candidate._pure_data(value):
		var local_value: Variant = value
		if value is Array or value is Dictionary:
			local_value = value.duplicate(true)
		var native_json: String = JSON.stringify(local_value, "", true)
		_expect(native_json == original_json and native_json.to_utf8_buffer() == original_json.to_utf8_buffer(), label + " validated native canonical String and UTF8 bytes exact")
		var before: PackedByteArray = var_to_bytes(value)
		Candidate._fingerprint(value)
		_expect(var_to_bytes(value) == before, label + " snapshot/fingerprint call never mutates input")
	else:
		_expect(current == JSON.stringify(Candidate._canonical(value)).sha256_text().to_lower(), label + " unknown/deep input continues actual legacy canonical path")


func _test_actual_native_states() -> void:
	var packed: PackedScene = load(COMPOSITION) as PackedScene
	_expect(packed != null, "formal V075 composition loads")
	if packed == null:
		return
	var flow: Node = packed.instantiate()
	root.add_child(flow)
	await process_frame
	await process_frame
	var intent: Dictionary = flow.call("issue_intent", "new_game.start", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	}) as Dictionary
	var receipt: Dictionary = flow.call("submit_intent", intent) as Dictionary
	_expect(bool(receipt.get("accepted", false)), "formal 8-player16-region genesis accepts")
	if not bool(receipt.get("accepted", false)):
		flow.queue_free()
		await process_frame
		return
	flow.set_process(false)
	var owner: Node = flow.get_node("V075RuntimeOwner")
	owner.set_process(false)
	var authority_before: PackedByteArray = _authority_bytes(owner)
	var players: Array = (owner.get("_player_ids") as Array).duplicate()
	var slots: Array = (owner.get("_facility_slots") as Array).duplicate(true)
	_expect(players.size() == 8 and slots.size() == 288, "derived paired input uses actual8-player288-slot genesis")
	var queues: Dictionary = {}
	for player: Variant in players:
		queues[str(player)] = []
	var chosen: Array = []
	for value: Variant in slots:
		var slot: Dictionary = value as Dictionary
		if slot.get("occupancy") == "empty" and slot.get("facility_type") == "factory":
			chosen.append(slot)
		if chosen.size() == 2:
			break
	_expect(chosen.size() == 2, "two distinct legal factory slots exist")
	if chosen.size() != 2:
		flow.queue_free()
		await process_frame
		return
	for index: int in range(2):
		var action: Dictionary = Native.build_new_action("action.native.json.%d" % index, "card.native.json.%d" % index, str(players[index]), 0, chosen[index] as Dictionary, _zero_assets(), "standard", 1)
		_expect(not action.is_empty(), "legal native action %d builds" % index)
		(queues[str(players[index])] as Array).append(action)
	var order: Array = players.duplicate()
	order.reverse()
	var state: Dictionary = Candidate.lock_batch("batch.native.json", players, order, queues, slots)
	var original_state: Dictionary = Reference.lock_batch("batch.native.json", players, order, queues, slots)
	_expect(not state.is_empty() and var_to_bytes(state) == var_to_bytes(original_state), "complete locked state bytes including seal exactly match original")
	if state.is_empty():
		flow.queue_free()
		await process_frame
		return
	var states: Array[Dictionary] = [state]
	for index: int in range(2):
		var current: Dictionary = Candidate.resolve_next(state)
		var previous: Dictionary = Reference.resolve_next(state)
		_expect(bool(current.get("accepted", false)), "strict transition %d accepts" % index)
		_expect(var_to_bytes(current) == var_to_bytes(previous), "strict transition %d state/cursor/receipt/order bytes exact" % index)
		if not bool(current.get("accepted", false)):
			break
		state = current.get("state", {}) as Dictionary
		states.append(state)
	_expect(states.size() == 3, "paired full reports span lock/partial/complete states")
	for index: int in range(states.size()):
		for viewer: String in [str(players[0]), str(players[1])]:
			_compare_state(states[index], viewer, "state%d/%s" % [index, viewer])
		_measure_state(states[index], str(players[0]), index)
	if states.size() == 3:
		_test_corruption(states[2], str(players[0]))
	_expect(_authority_bytes(owner) == authority_before, "component reads and independent derived transitions leave live Owner authority bytes unchanged")
	flow.queue_free()
	await process_frame


func _compare_state(state: Dictionary, viewer: String, label: String) -> void:
	var before: PackedByteArray = var_to_bytes(state)
	_expect(var_to_bytes(Candidate.validation_report(state)) == var_to_bytes(Reference.validation_report(state)), label + " full authority report exact")
	_expect(bool(Candidate.validation_report(state).get("valid", false)), label + " full authority valid")
	_expect(var_to_bytes(Candidate.player_projection(state, viewer)) == var_to_bytes(Reference.player_projection(state, viewer)), label + " complete player DTO/viewer/private filtering exact")
	_expect(var_to_bytes(Candidate.public_projection(state)) == var_to_bytes(Reference.public_projection(state)), label + " complete public DTO exact")
	var current: Dictionary = Candidate.player_queue_read_model(state, viewer)
	var previous: Dictionary = Reference.player_queue_read_model(state, viewer)
	_expect(var_to_bytes(current) == var_to_bytes(previous), label + " bounded public queue DTO seal/order/status/cursor exact")
	_expect(var_to_bytes(Candidate.player_queue_read_model_validation_report(current, 40)) == var_to_bytes(Reference.player_queue_read_model_validation_report(previous, 40)), label + " queue model validator exact")
	_expect(Candidate.player_projection(state, "player.unknown").is_empty() and Candidate.player_queue_read_model(state, "player.unknown").is_empty(), label + " unknown viewer rejected")
	_compare_fingerprint(state, label + ".full.authority")
	_expect(var_to_bytes(state) == before, label + " all read APIs leave authority unchanged")
	var detached: Dictionary = Candidate.player_queue_read_model(state, viewer)
	(detached.get("anonymous_global_queue", []) as Array).clear()
	_expect(var_to_bytes(state) == before and not (Candidate.player_queue_read_model(state, viewer).get("anonymous_global_queue", []) as Array).is_empty(), label + " external queue edits remain detached")


func _test_corruption(state: Dictionary, viewer: String) -> void:
	var bad_seal: Dictionary = state.duplicate(true)
	bad_seal["state_fingerprint"] = "a".repeat(64)
	_compare_invalid(bad_seal, viewer, "same-revision seal corruption")
	var bad_child: Dictionary = state.duplicate(true)
	var child: Dictionary = bad_child.get("facility_substate", {}) as Dictionary
	var slots: Dictionary = child.get("facility_slots", {}) as Dictionary
	(slots[slots.keys()[0]] as Dictionary)["region_revision"] = -1
	child.erase("state_fingerprint")
	child["state_fingerprint"] = Native._fingerprint(child)
	_reseal_outer(bad_child)
	_compare_invalid(bad_child, viewer, "same-revision resealed child invalid slot")
	var bad_cursor: Dictionary = state.duplicate(true)
	bad_cursor["resolution_cursor"] = -1
	_reseal_outer(bad_cursor)
	_compare_invalid(bad_cursor, viewer, "same-revision resealed cursor corruption")
	var bad_ledger: Dictionary = state.duplicate(true)
	var processed: Dictionary = bad_ledger.get("processed_action_ids", {}) as Dictionary
	processed[processed.keys()[0]] = 99
	_reseal_outer(bad_ledger)
	_compare_invalid(bad_ledger, viewer, "same-revision resealed exact-once ledger corruption")
	var changed_order: Dictionary = state.duplicate(true)
	(changed_order.get("authority_queue", []) as Array).reverse()
	_reseal_outer(changed_order)
	_compare_invalid(changed_order, viewer, "resealed frozen authority queue order breaks original receipt bindings")
	var unknown: Dictionary = state.duplicate(true)
	unknown["private_unknown_key"] = "private.sentinel"
	_reseal_outer(unknown)
	# The original outer report allows additional pure root fields. Preserve
	# that acceptance rather than inventing a new rejection to make this green.
	_compare_state(unknown, viewer, "original accepted extra pure root field")
	_expect(not JSON.stringify(Candidate.player_queue_read_model(unknown, viewer)).contains("private.sentinel"), "additional pure source root field stays outside the bounded public queue DTO")


func _compare_invalid(state: Dictionary, viewer: String, label: String) -> void:
	var current: Dictionary = Candidate.validation_report(state)
	var previous: Dictionary = Reference.validation_report(state)
	_expect(not bool(previous.get("valid", true)) and var_to_bytes(current) == var_to_bytes(previous), label + " complete rejection and reason order exact")
	_expect(Candidate.player_queue_read_model(state, viewer).is_empty() and Candidate.player_projection(state, viewer).is_empty() and Candidate.public_projection(state).is_empty(), label + " guarded read APIs reject")


func _measure_state(state: Dictionary, viewer: String, index: int) -> void:
	var original_fingerprint: Array = _samples(func() -> Variant: return Reference._fingerprint(state))
	var current_fingerprint: Array = _samples(func() -> Variant: return Candidate._fingerprint(state))
	var original_report: Array = _samples(func() -> Variant: return Reference.validation_report(state))
	var current_report: Array = _samples(func() -> Variant: return Candidate.validation_report(state))
	var original_queue: Array = _samples(func() -> Variant: return Reference.player_queue_read_model(state, viewer))
	var current_queue: Array = _samples(func() -> Variant: return Candidate.player_queue_read_model(state, viewer))
	_cost_rows.append({
		"case": "actual.genesis.derived.8p16.288slots.state%d" % index,
		"old_fingerprint_median_usec": _median(original_fingerprint), "candidate_fingerprint_median_usec": _median(current_fingerprint),
		"old_full_report_median_usec": _median(original_report), "candidate_full_report_median_usec": _median(current_report),
		"old_queue_read_median_usec": _median(original_queue), "candidate_queue_read_median_usec": _median(current_queue),
		"old_fingerprint_usec_samples": original_fingerprint, "candidate_fingerprint_usec_samples": current_fingerprint,
		"old_full_report_usec_samples": original_report, "candidate_full_report_usec_samples": current_report,
		"old_queue_read_usec_samples": original_queue, "candidate_queue_read_usec_samples": current_queue,
	})


func _samples(operation: Callable) -> Array:
	var samples: Array = []
	for _sample: int in range(SAMPLES):
		var start: int = Time.get_ticks_usec()
		for _iteration: int in range(ITERATIONS):
			var value: Variant = operation.call()
			if value == null:
				_failures.append("measured operation returned null")
		samples.append(float(Time.get_ticks_usec() - start) / float(ITERATIONS))
	return samples


func _median(samples: Array) -> float:
	var sorted: Array = samples.duplicate()
	sorted.sort()
	return float(sorted[int(sorted.size() / 2)])


func _reseal_outer(state: Dictionary) -> void:
	state.erase("state_fingerprint")
	state["state_fingerprint"] = Reference._fingerprint(state)


func _zero_assets() -> Dictionary:
	return {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}


func _authority_bytes(owner: Node) -> PackedByteArray:
	return var_to_bytes({
		"map": owner.call("map_genesis_receipt"), "sun": owner.get("_current_sun_direction"),
		"asset_state": owner.get("_asset_state"), "facility_state": owner.get("_facility_state"),
		"solar_state": owner.get("_solar_state"), "region_sunlit": owner.get("_region_sunlit"), "batch_number": owner.get("_batch_number"),
	})


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
