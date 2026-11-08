extends SceneTree
const Candidate := preload("res://tests/fixtures/v075_public_report_memo_candidate.gd")
const Probe := preload("res://tests/fixtures/v075_public_report_memo_candidate_instrumented.gd")
const Reference := preload("res://tests/fixtures/v075_public_report_memo_reference.gd")
const PreviousMemo := preload("res://tests/fixtures/v075_public_report_memo_previous_c2.gd")
const Native := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Warehouse := preload("res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd")
const Composition := preload("res://scenes/runtime/V075RuntimeComposition.tscn")
var checks: int = 0
var failures: Array[String] = []
var observations: Array = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_domain_boundaries()
	await _test_actual_states()
	print("V075_PUBLIC_REPORT_EXACT_INPUT_MEMO_TEST|status=%s|passed=%d|total=%d|details=%s|natural_gameplay=false|fluidity_proven=false|expected_original_nan_warning=true" % ["PASS" if failures.is_empty() else "FAIL", checks - failures.size(), checks, JSON.stringify(failures)])
	print("V075_PUBLIC_REPORT_EXACT_INPUT_MEMO_COST|" + JSON.stringify(observations))
	quit(0 if failures.is_empty() else 1)

func _expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func _eligible(value: Variant) -> bool:
	return Candidate._report_memo_domain(value, {"nodes": 0, "estimated_bytes": 0, "strings": {}})

func _reset_probe() -> void:
	Probe._report_memo_clear()
	Probe._report_memo_probe_requests = 0
	Probe._report_memo_probe_hits = 0
	Probe._report_memo_probe_uncached_calls = 0
	Probe._report_memo_probe_warehouse_fallbacks = 0
	Probe._report_memo_probe_phase_domain_usec = 0
	Probe._report_memo_probe_phase_domain_calls = 0
	Probe._report_memo_probe_phase_clone_usec = 0
	Probe._report_memo_probe_phase_clone_calls = 0
	Probe._report_memo_probe_phase_json_usec = 0
	Probe._report_memo_probe_phase_json_calls = 0
	Probe._report_memo_probe_phase_typed_usec = 0
	Probe._report_memo_probe_phase_typed_calls = 0
	Probe._report_memo_probe_phase_uncached_usec = 0
	Probe._report_memo_probe_phase_uncached_calls = 0
	Probe._report_memo_probe_phase_warm_decode_usec = 0
	Probe._report_memo_probe_phase_warm_decode_calls = 0

func _test_domain_boundaries() -> void:
	for value: Variant in [null, false, true, 0, -1, 9007199254740991, "", "valid.astral" + String.chr(0x10000), [null, 1], {"a": [true, "z"]}]:
		_expect(_eligible(value), "strict closed scalar/container remains eligible")
	var empty_objects: Array[Object] = []
	var typed_strings: Array[String] = ["a", "b"]
	var typed_mapping: Dictionary[String, Variant] = {"a": null, "b": 2}
	_expect(_eligible(typed_strings) and _eligible(typed_mapping), "safe typed container metadata can be witnessed")
	for value: Variant in [NAN, INF, -INF, 1.0, 9007199254740992, Vector2.ONE, Color.WHITE, StringName("same"), PackedStringArray(["a"]), {1: "bad.key"}, empty_objects, RefCounted.new()]:
		_expect(not _eligible(value), "unknown/float/math/nonString/typedObject input uses original report")
	_expect(Reference._pure_data(NAN) and not _eligible(NAN), "original NaN pure eligibility retained but never supplies memo proof")
	# Godot4.7 normalizes attempted invalid codepoints to U+FFFD while emitting
	# Unicode parsing diagnostics. They are not retained unsafe String values.
	# Exercise valid boundary values without manufacturing those diagnostics.
	for scalar: int in [0xfffd, 0xe000, 0x10ffff]:
		var valid_text: String = String.chr(scalar)
		_expect(_eligible(valid_text), "normalized replacement/private/max Unicode scalar remains eligible")
	for depth: int in [63, 64, 65]:
		var nested: Variant = true
		for index in range(depth):
			nested = [nested]
		_expect(_eligible(nested) == (depth <= 64), "fresh complete depth64 proof boundary")
	var repeated: Array = []
	repeated.resize(32769)
	repeated.fill("a")
	_expect(not _eligible(repeated), "node budget charges repeated immutable strings on every occurrence")
	_expect(not _eligible("a".repeat(262145)), "byte preflight caps large strings before retaining a packet")

func _test_actual_states() -> void:
	var flow: Node = Composition.instantiate()
	root.add_child(flow)
	await process_frame
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	var start: Dictionary = flow.call("_start_new_game", {"player_count": 8, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}) as Dictionary
	_expect(bool(start.get("accepted", false)), "formal production actual8p16 genesis accepts")
	if not bool(start.get("accepted", false)):
		flow.queue_free()
		return
	var owner: Node = flow.get_node("V075RuntimeOwner")
	var authority_before: PackedByteArray = _authority_bytes(owner)
	var players: Array = (owner.get("_player_ids") as Array).duplicate()
	var slots: Array = (owner.get("_facility_slots") as Array).duplicate(true)
	_expect(players.size() == 8 and slots.size() == 288, "source is actual eight-player288-slot map")
	var queues: Dictionary = _empty_queues(players)
	var chosen: Array[Dictionary] = []
	for value: Variant in slots:
		var slot: Dictionary = value as Dictionary
		if slot.get("occupancy") == "empty" and slot.get("facility_type") == "factory":
			chosen.append(slot)
		if chosen.size() == 2:
			break
	_expect(chosen.size() == 2, "two distinct legal native factory slots exist")
	if chosen.size() != 2:
		flow.queue_free()
		return
	for index in range(2):
		var action: Dictionary = Native.build_new_action("action.report.memo.%d" % index, "card.report.memo.%d" % index, str(players[index]), 0, chosen[index], _zero_assets(), "standard", 1)
		_expect(not action.is_empty(), "existing native action factory accepts distinct target")
		(queues[str(players[index])] as Array).append(action)
	var order: Array = players.duplicate()
	order.reverse()
	var old_state: Dictionary = Reference.lock_batch("batch.report.memo", players, order, queues, slots)
	var state: Dictionary = Candidate.lock_batch("batch.report.memo", players, order, queues, slots)
	_expect(not state.is_empty() and var_to_bytes(state) == var_to_bytes(old_state), "complete locked state/seal/order matches original")
	if state.is_empty():
		flow.queue_free()
		return
	var states: Array[Dictionary] = [state]
	for index in range(2):
		var old_result: Dictionary = Reference.resolve_next(state)
		var new_result: Dictionary = Candidate.resolve_next(state)
		_expect(bool(new_result.get("accepted", false)) and var_to_bytes(old_result) == var_to_bytes(new_result), "strict transition/cursor/receipt/exactonce matches original")
		if not bool(new_result.get("accepted", false)):
			break
		state = new_result.get("state", {}) as Dictionary
		states.append(state)
	_expect(states.size() == 3, "paired full states cover lock/partial/complete")
	for index in range(states.size()):
		_pair_state(states[index], players, "actual.state%d" % index)
		_measure_state(states[index], "actual.state%d" % index)
	if states.size() == 3:
		_test_tamper(states[2], str(players[0]))
		_test_typed_and_detached(states[0])
		_test_context_change(states[0])
		_test_warehouse_fallback(slots, players)
		_test_nan_collision(states[0])
	_expect(_authority_bytes(owner) == authority_before, "all clones/reads/policy-restored comparisons leave live authority bytes unchanged")
	flow.queue_free()
	await process_frame

func _empty_queues(players: Array) -> Dictionary:
	var queues: Dictionary = {}
	for player: Variant in players:
		queues[str(player)] = []
	return queues

func _pair_state(state: Dictionary, players: Array, label: String) -> void:
	var before: PackedByteArray = var_to_bytes(state)
	var expected: Dictionary = Reference.validation_report(state)
	_expect(bool(expected.get("valid", false)), label + " original complete authority validates")
	_expect(var_to_bytes(Candidate.validation_report(state)) == var_to_bytes(expected), label + " cold full report exact")
	_expect(var_to_bytes(Candidate.validation_report(state)) == var_to_bytes(expected), label + " warm full report exact")
	for viewer: String in [str(players[0]), str(players[1])]:
		_expect(var_to_bytes(Candidate.player_projection(state, viewer)) == var_to_bytes(Reference.player_projection(state, viewer)), label + " fresh complete viewer DTO/privacy/seal exact")
		var current: Dictionary = Candidate.player_queue_read_model(state, viewer)
		var prior: Dictionary = Reference.player_queue_read_model(state, viewer)
		_expect(var_to_bytes(current) == var_to_bytes(prior), label + " fresh anonymous queue order/identity/fees/cursor exact")
		_expect(var_to_bytes(Candidate.player_queue_read_model_validation_report(current, 40)) == var_to_bytes(Reference.player_queue_read_model_validation_report(prior, 40)), label + " queue model validation exact")
		(current.get("anonymous_global_queue", []) as Array).clear()
		_expect(var_to_bytes(Candidate.player_queue_read_model(state, viewer)) == var_to_bytes(prior), label + " outward UI queue is detached")
	_expect(var_to_bytes(Candidate.public_projection(state)) == var_to_bytes(Reference.public_projection(state)), label + " full public DTO exact")
	_expect(Candidate.player_projection(state, "player.unknown").is_empty() and Candidate.player_queue_read_model(state, "player.unknown").is_empty(), label + " unknown viewer still rejected")
	_expect(var_to_bytes(state) == before, label + " input/RNG/ledger authority unchanged")

func _measure_state(state: Dictionary, label: String) -> void:
	_reset_probe()
	var expected: Dictionary = Reference.validation_report(state)
	var began: int = Time.get_ticks_usec()
	var cold: Dictionary = Probe.validation_report(state)
	var cold_usec: int = Time.get_ticks_usec() - began
	_expect(var_to_bytes(cold) == var_to_bytes(expected), label + " instrumented cold report exact")
	PreviousMemo._report_memo_clear()
	Candidate._report_memo_clear()
	var prior_cold: Dictionary = PreviousMemo.validation_report(state)
	var new_cold: Dictionary = Candidate.validation_report(state)
	_expect(var_to_bytes(prior_cold) == var_to_bytes(expected) and var_to_bytes(new_cold) == var_to_bytes(expected), label + " previousC2/new uninstrumented cold report exact")
	var old_samples: Array[int] = []
	var warm_samples: Array[int] = []
	var previous_c2_samples: Array[int] = []
	var candidate_samples: Array[int] = []
	for sample in range(5):
		if sample % 2 == 0:
			began = Time.get_ticks_usec()
			var old_report: Dictionary = Reference.validation_report(state)
			old_samples.append(Time.get_ticks_usec() - began)
			began = Time.get_ticks_usec()
			var new_report: Dictionary = Probe.validation_report(state)
			warm_samples.append(Time.get_ticks_usec() - began)
			_expect(var_to_bytes(old_report) == var_to_bytes(new_report), label + " measured paired report exact")
		else:
			began = Time.get_ticks_usec()
			var new_report: Dictionary = Probe.validation_report(state)
			warm_samples.append(Time.get_ticks_usec() - began)
			began = Time.get_ticks_usec()
			var old_report: Dictionary = Reference.validation_report(state)
			old_samples.append(Time.get_ticks_usec() - began)
			_expect(var_to_bytes(old_report) == var_to_bytes(new_report), label + " measured paired report exact")
		# Independently pair the uninstrumented C2/new candidates. Fixture phase
		# clocks are not included in these two production-equivalent samples.
		var prior_report: Dictionary
		var candidate_report: Dictionary
		if sample % 2 == 0:
			began = Time.get_ticks_usec()
			prior_report = PreviousMemo.validation_report(state)
			previous_c2_samples.append(Time.get_ticks_usec() - began)
			began = Time.get_ticks_usec()
			candidate_report = Candidate.validation_report(state)
			candidate_samples.append(Time.get_ticks_usec() - began)
		else:
			began = Time.get_ticks_usec()
			candidate_report = Candidate.validation_report(state)
			candidate_samples.append(Time.get_ticks_usec() - began)
			began = Time.get_ticks_usec()
			prior_report = PreviousMemo.validation_report(state)
			previous_c2_samples.append(Time.get_ticks_usec() - began)
		_expect(var_to_bytes(prior_report) == var_to_bytes(candidate_report) and var_to_bytes(candidate_report) == var_to_bytes(expected), label + " previousC2/new uninstrumented measured paired report exact")
	var key: String = JSON.stringify(state, "", true)
	var retained: int = Probe._report_memo_key.length() * 4 + Probe._report_memo_input.size() + Probe._report_memo_input_witness.size() + Probe._report_memo_context.size() + Probe._report_memo_context_witness.size() + Probe._report_memo_report.size() + Probe._report_memo_report_witness.size()
	_expect(retained <= 2097152, label + " one retained entry respects total2MiB cap")
	_expect(Probe._report_memo_probe_uncached_calls == 1 and Probe._report_memo_probe_hits == 5, label + " real actual288-slot input stores once and genuinely warms five times")
	_expect(Probe._report_memo_probe_phase_domain_calls == 12 and Probe._report_memo_probe_phase_typed_calls == 6, label + "fresh input/context domain and typed bytes run on each actual request")
	_expect(Probe._report_memo_probe_phase_clone_calls == 1 and Probe._report_memo_probe_phase_json_calls == 1 and Probe._report_memo_probe_phase_uncached_calls == 1 and Probe._report_memo_probe_phase_warm_decode_calls == 5, label + "only cold clones/stringifies/fullvalidates; each warm detached decode is measured")
	observations.append({"case": label, "component_only": true, "json_chars": key.length(), "json_utf8_bytes": key.to_utf8_buffer().size(), "full_typed_input_bytes": var_to_bytes(state).size(), "dependency_bytes": var_to_bytes(Probe._report_memo_validation_context()).size(), "retained_bytes": retained, "cold_usec": cold_usec, "old_report_usec": old_samples, "warm_report_usec": warm_samples, "old_median_usec": _median(old_samples), "warm_median_usec": _median(warm_samples), "requests": Probe._report_memo_probe_requests, "uncached": Probe._report_memo_probe_uncached_calls, "warm_hits": Probe._report_memo_probe_hits, "warehouse_fallbacks": Probe._report_memo_probe_warehouse_fallbacks, "previous_c2_warm_usec": previous_c2_samples, "previous_c2_warm_median_usec": _median(previous_c2_samples), "candidate_uninstrumented_warm_usec": candidate_samples, "candidate_uninstrumented_warm_median_usec": _median(candidate_samples), "primitive_phase_usec": {"domain": Probe._report_memo_probe_phase_domain_usec, "clone": Probe._report_memo_probe_phase_clone_usec, "json": Probe._report_memo_probe_phase_json_usec, "typed": Probe._report_memo_probe_phase_typed_usec, "uncached": Probe._report_memo_probe_phase_uncached_usec, "warm_decode": Probe._report_memo_probe_phase_warm_decode_usec}, "primitive_phase_calls": {"domain": Probe._report_memo_probe_phase_domain_calls, "clone": Probe._report_memo_probe_phase_clone_calls, "json": Probe._report_memo_probe_phase_json_calls, "typed": Probe._report_memo_probe_phase_typed_calls, "uncached": Probe._report_memo_probe_phase_uncached_calls, "warm_decode": Probe._report_memo_probe_phase_warm_decode_calls}})

func _test_tamper(state: Dictionary, viewer: String) -> void:
	var cases: Array = []
	var bad: Dictionary = state.duplicate(true)
	bad["state_fingerprint"] = "a".repeat(64)
	cases.append(["seal.same.revision", bad, false])
	bad = state.duplicate(true)
	var child: Dictionary = bad["facility_substate"] as Dictionary
	var child_slots: Dictionary = child["facility_slots"] as Dictionary
	(child_slots[child_slots.keys()[0]] as Dictionary)["region_revision"] = -1
	child.erase("state_fingerprint")
	child["state_fingerprint"] = Native._fingerprint(child)
	_reseal(bad)
	cases.append(["child.slot.resealed.same.revision", bad, false])
	bad = state.duplicate(true)
	bad["resolution_cursor"] = -1
	_reseal(bad)
	cases.append(["cursor.resealed.same.revision", bad, false])
	bad = state.duplicate(true)
	var ledger: Dictionary = bad["processed_action_ids"] as Dictionary
	ledger[ledger.keys()[0]] = 99
	_reseal(bad)
	cases.append(["ledger.resealed.same.revision", bad, false])
	bad = state.duplicate(true)
	bad["private_unknown_key"] = "private.sentinel"
	_reseal(bad)
	cases.append(["existing.extra.pure.acceptance", bad, true])
	for extra: Variant in [1.25, Vector2.ONE, 9007199254740992]:
		bad = state.duplicate(true)
		bad["memo.extra"] = extra
		_reseal(bad)
		cases.append(["ineligible.original.acceptance", bad, true])
	for extra: Variant in [StringName("unknown.type"), PackedStringArray(["a"]), RefCounted.new()]:
		bad = state.duplicate(true)
		bad["memo.extra"] = extra
		cases.append(["unknown.original.reject", bad, false])
	var nested: Variant = true
	for index in range(65):
		nested = [nested]
	bad = state.duplicate(true)
	bad["memo.deep"] = nested
	cases.append(["depth.fallback.original.reject", bad, false])
	for row: Array in cases:
		var damaged: Dictionary = row[1] as Dictionary
		var current: Dictionary = Candidate.validation_report(damaged)
		var prior: Dictionary = Reference.validation_report(damaged)
		_expect(bool(prior.get("valid", false)) == bool(row[2]) and var_to_bytes(current) == var_to_bytes(prior), str(row[0]) + " exact original acceptance/reason order")
		if not bool(row[2]):
			_expect(Candidate.player_queue_read_model(damaged, viewer).is_empty() and Candidate.public_projection(damaged).is_empty(), str(row[0]) + " bad same-revision input cannot supply UI DTO")
		else:
			var projected: Dictionary = Candidate.player_queue_read_model(damaged, viewer)
			_expect(var_to_bytes(projected) == var_to_bytes(Reference.player_queue_read_model(damaged, viewer)) and not JSON.stringify(projected).contains("private.sentinel"), str(row[0]) + " fresh bounded privacy allowlist unchanged")

func _test_typed_and_detached(state: Dictionary) -> void:
	_reset_probe()
	var expected: Dictionary = Reference.validation_report(state)
	Probe.validation_report(state)
	Probe.validation_report(state)
	var typed: Dictionary[String, Variant] = {}
	typed.assign(state)
	_expect(JSON.stringify(typed, "", true) == JSON.stringify(state, "", true) and var_to_bytes(typed) != var_to_bytes(state), "typed root metadata has same canonical JSON but different native witness")
	var before: int = Probe._report_memo_probe_uncached_calls
	_expect(var_to_bytes(Probe.validation_report(typed)) == var_to_bytes(Reference.validation_report(typed)), "typed metadata report semantics match original")
	_expect(Probe._report_memo_probe_uncached_calls == before + 1, "typed metadata change forces original full validation")
	var report: Dictionary = Probe.validation_report(state)
	report["valid"] = false
	(report["errors"] as Array).append("caller.poison")
	_expect(var_to_bytes(Probe.validation_report(state)) == var_to_bytes(expected), "actual outward report including nested errors is detached")
	var input: Dictionary = state.duplicate(true)
	Probe.validation_report(input)
	input["resolution_cursor"] = -1
	_reseal(input)
	_expect(var_to_bytes(Probe.validation_report(input)) == var_to_bytes(Reference.validation_report(input)), "caller input mutation forces exact full rejection")
	_expect(var_to_bytes(Probe.validation_report(state)) == var_to_bytes(expected), "caller input mutation never alters retained original proof")
	var poisoned: PackedByteArray = Probe._report_memo_input.duplicate()
	poisoned[0] = (int(poisoned[0]) + 1) % 256
	Probe._report_memo_input = poisoned
	_expect(Probe._report_memo_input != Probe._report_memo_input_witness, "actual internal input packet taint differs from independent witness")
	before = Probe._report_memo_probe_uncached_calls
	_expect(var_to_bytes(Probe.validation_report(state)) == var_to_bytes(expected) and Probe._report_memo_probe_uncached_calls == before + 1, "internal input taint cold rebuilds rather than supplying trusted report")
	poisoned = Probe._report_memo_report.duplicate()
	poisoned.resize(1)
	Probe._report_memo_report = poisoned
	before = Probe._report_memo_probe_uncached_calls
	_expect(var_to_bytes(Probe.validation_report(state)) == var_to_bytes(expected) and Probe._report_memo_probe_uncached_calls == before + 1, "internal report taint cannot reach decoder before cold rebuild")

func _test_context_change(state: Dictionary) -> void:
	_reset_probe()
	Probe.validation_report(state)
	Probe.validation_report(state)
	var types: Array = Native.FACILITY_TYPES
	var saved: Array = types.duplicate(true)
	var input_before: PackedByteArray = var_to_bytes(state)
	var context_before: PackedByteArray = var_to_bytes(Probe._report_memo_validation_context())
	# Godot4.7 Array.assign has no read-only guard. Test the actual mutation,
	# then restore immediately; no invalid [] assignment or hidden diagnostic.
	types.assign(["test.changed.type"])
	var changed_context: PackedByteArray = var_to_bytes(Probe._report_memo_validation_context())
	var before: int = Probe._report_memo_probe_uncached_calls
	var prior: Dictionary = Reference.validation_report(state)
	var current: Dictionary = Probe.validation_report(state)
	types.assign(saved)
	_expect(changed_context != context_before and var_to_bytes(state) == input_before, "real data-valued policy change leaves same input but different context")
	_expect(var_to_bytes(current) == var_to_bytes(prior) and Probe._report_memo_probe_uncached_calls == before + 1, "policy context change forces full original result even if original validity stays unchanged")
	_expect(var_to_bytes(Probe._report_memo_validation_context()) == context_before and bool(Probe.validation_report(state).get("valid", false)), "policy arrays restored exactly; original valid input usable again")

func _test_warehouse_fallback(slots: Array, players: Array) -> void:
	var chosen: Dictionary = {}
	for row: Variant in slots:
		var slot: Dictionary = row as Dictionary
		if slot.get("facility_type") == "warehouse" and slot.get("occupancy") == "empty":
			chosen = slot
			break
	_expect(not chosen.is_empty(), "actual map contains legal empty warehouse target")
	if chosen.is_empty():
		return
	var queues: Dictionary = _empty_queues(players)
	var action: Dictionary = Native.build_new_action("action.memo.warehouse", "card.memo.warehouse", str(players[0]), 0, chosen, _zero_assets(), "standard", 1)
	(queues[str(players[0])] as Array).append(action)
	var locked: Dictionary = Reference.lock_batch("batch.memo.warehouse", players, players, queues, slots)
	var result: Dictionary = Reference.resolve_next(locked)
	_expect(bool(result.get("accepted", false)), "existing native warehouse transition accepts")
	if not bool(result.get("accepted", false)):
		return
	var state: Dictionary = result.get("state", {}) as Dictionary
	_expect(bool(Reference.validation_report(state).get("valid", false)) and not _eligible(state), "valid occupied warehouse intentionally stays on original validator")
	_reset_probe()
	for index in range(2):
		_expect(var_to_bytes(Probe.validation_report(state)) == var_to_bytes(Reference.validation_report(state)), "warehouse fallback returns exact original full report")
	_expect(Probe._report_memo_probe_hits == 0 and Probe._report_memo_probe_uncached_calls == 2 and Probe._report_memo_probe_warehouse_fallbacks == 2, "occupied warehouse never stores or warms report memo")
	var saved: Dictionary = Warehouse._catalog().duplicate(true)
	var catalog: Dictionary = Warehouse._catalog()
	catalog["commercial_art_key"] = "test.catalog.changed"
	var prior: Dictionary = Reference.validation_report(state)
	var current: Dictionary = Probe.validation_report(state)
	Warehouse._catalog_cache = saved.duplicate(true)
	_expect(not bool(prior.get("valid", true)) and var_to_bytes(current) == var_to_bytes(prior), "same warehouse input sees live mutable catalog mismatch on original path")
	_expect(var_to_bytes(Warehouse._catalog()) == var_to_bytes(saved) and bool(Probe.validation_report(state).get("valid", false)), "warehouse catalog restored exactly and full original report recovers")
	# The original Public report validates each lock snapshot independently.
	# Keep current native slots at the valid pre-resolution empty state, and
	# supply an individually-valid occupied snapshot only at the lock boundary.
	var target_only: Dictionary = locked.duplicate(true)
	var warehouse_slots: Dictionary = (state["facility_substate"] as Dictionary)["facility_slots"] as Dictionary
	var occupied_snapshot: Dictionary = warehouse_slots.get(str(chosen.get("slot_id")), {}) as Dictionary
	(target_only["facility_target_slots_at_batch_lock"] as Dictionary)[str(action.get("action_id"))] = occupied_snapshot.duplicate(true)
	_reseal(target_only)
	var current_slots: Dictionary = (target_only["facility_substate"] as Dictionary)["facility_slots"] as Dictionary
	var current_has_occupied_warehouse: bool = false
	for value: Variant in current_slots.values():
		var current_slot: Dictionary = value as Dictionary
		if current_slot.get("facility_type") == "warehouse" and current_slot.get("occupancy") == "occupied":
			current_has_occupied_warehouse = true
	_expect(not current_has_occupied_warehouse and bool(Reference.validation_report(target_only).get("valid", false)), "target-only case has valid original report and no occupied current warehouse")
	var fallback_count: int = Probe._report_memo_probe_uncached_calls
	_expect(not _eligible(target_only) and var_to_bytes(Probe.validation_report(target_only)) == var_to_bytes(Reference.validation_report(target_only)), "occupied warehouse only in lock targets also uses original report")
	_expect(Probe._report_memo_probe_uncached_calls == fallback_count + 1 and Probe._report_memo_probe_hits == 0, "target-only mutable-policy dependency never supplies a warm report")
	observations.append({"case": "warehouse.mutable.catalog", "requests": Probe._report_memo_probe_requests, "uncached": Probe._report_memo_probe_uncached_calls, "warm_hits": Probe._report_memo_probe_hits, "warehouse_fallbacks": Probe._report_memo_probe_warehouse_fallbacks})

func _test_nan_collision(state: Dictionary) -> void:
	var bad: Dictionary = state.duplicate(true)
	var slots: Dictionary = (bad["facility_substate"] as Dictionary)["facility_slots"] as Dictionary
	var found: bool = false
	for row: Variant in slots.values():
		var slot: Dictionary = row as Dictionary
		if slot.get("occupancy") == "empty":
			slot["damage_revision"] = NAN
			found = true
			break
	_expect(found, "real empty slot supplies closed None-to-NaN counterexample")
	if not found:
		return
	# Native JSON has a documented original WARN_PRINT_ONCE for NaN. Keep this
	# explicit diagnostic rather than suppressing it or reporting zero warnings.
	_expect(JSON.stringify(state, "", true) == JSON.stringify(bad, "", true), "null-to-NaN retains full canonical JSON even though native validity differs")
	_expect(not _eligible(bad), "fresh typeof proof blocks JSON null/NaN collision before cache")
	_reset_probe()
	Probe.validation_report(state)
	Probe.validation_report(state)
	var prior: Dictionary = Reference.validation_report(bad)
	var current: Dictionary = Probe.validation_report(bad)
	_expect(not bool(prior.get("valid", true)) and var_to_bytes(current) == var_to_bytes(prior), "JSON-colliding NaN input still gets exact original native rejection")
	_expect(Probe._report_memo_probe_uncached_calls == 2 and Probe._report_memo_probe_hits == 1, "colliding bad input cannot reuse valid report")

func _reseal(state: Dictionary) -> void:
	state.erase("state_fingerprint")
	state["state_fingerprint"] = Reference._fingerprint(state)

func _zero_assets() -> Dictionary:
	return {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}

func _authority_bytes(owner: Node) -> PackedByteArray:
	return var_to_bytes({"map": owner.call("map_genesis_receipt"), "sun": owner.get("_current_sun_direction"), "asset_state": owner.get("_asset_state"), "facility_state": owner.get("_facility_state"), "solar_state": owner.get("_solar_state"), "region_sunlit": owner.get("_region_sunlit"), "batch_number": owner.get("_batch_number")})

func _median(values: Array[int]) -> int:
	var sorted: Array[int] = values.duplicate()
	sorted.sort()
	return sorted[sorted.size() >> 1]