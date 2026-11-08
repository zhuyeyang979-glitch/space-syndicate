extends SceneTree

# Component parity only. Actual Main 8p16 genesis supplies the full native tree;
# all builders/replacements below operate on detached fixtures, never RuntimeOwner.
const MainScene := preload("res://scenes/main.tscn")
const Candidate := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const Reference := preload("res://tests/fixtures/v076_readonly_facility_transaction_reference.gd")
const OriginalProbe := preload("res://tests/fixtures/v076_readonly_facility_transaction_reference_probe.gd")
const CandidateProbe := preload("res://tests/fixtures/v076_readonly_facility_transaction_candidate_probe.gd")
const Facility := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Frozen := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")
const REFERENCE_SHA256 := "D2686EAE7751BC8434B7ED030B81CEE46BDCC0DF329F49B56E7B369799EA99F1"
const CANDIDATE_SHA256 := "D1D6A997C88DBF515E989107FC2BCF2B39D11B9DA8CE3B0ED0541AB6A6B1FC34"
const FACILITY_SHA256 := "E555289AD8EFF5F29A8E90A5EEC70B25035F1E15D30A523E1AFD3C308D3A8E3A"

var _main: Node
var _flow: Node
var _owner: Node
var _kernel: Node
var _checks: int = 0
var _failures: Array[String] = []
var _observed: Array[Dictionary] = []
var _target_slot_ids: Array[String] = []
var _saved_worker_environment: String = ""


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_saved_worker_environment = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "0")
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	_expect(FileAccess.get_sha256("res://tests/fixtures/v076_readonly_facility_transaction_reference.gd").to_upper() == REFERENCE_SHA256, "exact current complete Public reference fixture bound")
	_expect(FileAccess.get_sha256("res://scripts/v075/runtime/v075_public_action_batch_core.gd").to_upper() == CANDIDATE_SHA256, "exact frozen candidate Public source bound")
	_expect(FileAccess.get_sha256("res://scripts/v074/facility/v074_facility_runtime_core.gd").to_upper() == FACILITY_SHA256, "both implementations share exact unchanged complete Native Facility source")
	_main = MainScene.instantiate()
	root.add_child(_main)
	current_scene = _main
	await process_frame
	_flow = _main.get_node_or_null("V075RuntimeComposition")
	_expect(_flow != null, "actual Main composition exists")
	if _flow == null:
		await _finish()
		return
	_flow.process_mode = Node.PROCESS_MODE_DISABLED
	var faults: Array = []
	_flow.connect("runtime_fault_presented", func(value: Dictionary) -> void: faults.append(value.duplicate(true)))
	var started: Dictionary = _flow.call("_start_new_game", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})
	_expect(bool(started.get("accepted", false)), "actual Main eight-player sixteen-region genesis accepted")
	if not bool(started.get("accepted", false)):
		_observed.append({"start_failure": started})
		await _finish()
		return
	_owner = _flow.get_node_or_null("V075RuntimeOwner")
	_kernel = _flow.get_node_or_null("V076DeterministicKernel")
	_expect(_owner != null and _kernel != null, "actual Owner and Kernel exist")
	if _owner == null or _kernel == null:
		await _finish()
		return
	var authority_before: PackedByteArray = _authority_bytes()
	var captured: Dictionary = (_owner.get("_facility_state") as Dictionary).duplicate(true)
	var players: Array = (_owner.get("_player_ids") as Array).duplicate()
	var captured_child: Dictionary = captured.get("facility_substate", {}) as Dictionary
	_expect(players.size() == 8 and (captured_child.get("facility_slots", {}) as Dictionary).size() == 288, "captured complete actual8p16/288-slot native fixture")
	var state: Dictionary = _three_factory_fixture(captured, players)
	if state.is_empty():
		await _finish()
		return
	_test_sequential_replacements(state)
	_test_fallback_and_boundaries(state)
	_test_readonly_corruption(state)
	_test_return_detachment(state)
	_expect(_authority_bytes() == authority_before, "all detached component replacements preserve complete live Owner/Track/RNG authority")
	_expect(int(_kernel.call("current_tick")) == 0, "component never advances or injects a Kernel tick")
	_expect(faults.is_empty(), "actual Main genesis emits no runtime fault")
	await _finish()


func _three_factory_fixture(captured: Dictionary, players: Array) -> Dictionary:
	var child: Dictionary = captured.get("facility_substate", {}) as Dictionary
	var slots: Array = []
	var targets: Array[Dictionary] = []
	for value: Variant in (child.get("facility_slots", {}) as Dictionary).values():
		var slot: Dictionary = (value as Dictionary).duplicate(true)
		slots.append(slot)
		if slot.get("facility_type") == "factory" and slot.get("occupancy") == "empty" and targets.size() < 3:
			targets.append(slot)
	_expect(targets.size() == 3, "actual map supplies three distinct empty factory targets")
	if targets.size() != 3:
		return {}
	var queues: Dictionary = {}
	for actor: Variant in players:
		queues[str(actor)] = []
	for index: int in range(3):
		var actor: String = str(players[index])
		var action: Dictionary = Facility.build_new_action(
			"action.readonly.transaction.%d" % index, "card.readonly.transaction.%d" % index,
			actor, 0, targets[index], _zero_assets(), "standard", 1
		)
		_expect(not action.is_empty(), "strict Native factory action%d builds" % index)
		if action.is_empty():
			return {}
		(queues[actor] as Array).append(action)
		_target_slot_ids.append(str(targets[index].get("slot_id", "")))
	var order: Array = players.duplicate()
	order.reverse()
	var baseline: Dictionary = Reference.lock_batch("batch.readonly.transaction", players, order, queues, slots)
	var current: Dictionary = Candidate.lock_batch("batch.readonly.transaction", players, order, queues, slots)
	_expect(not baseline.is_empty() and var_to_bytes(current) == var_to_bytes(baseline), "complete detached native lock including seals is exact")
	if baseline.is_empty() or current.is_empty():
		return {}
	for index: int in range(3):
		var old_result: Dictionary = Reference.resolve_next(baseline)
		var new_result: Dictionary = Candidate.resolve_next(current)
		_expect(bool(old_result.get("accepted", false)) and var_to_bytes(old_result) == var_to_bytes(new_result), "strict factory resolution%d complete state/receipt exact" % index)
		if not bool(old_result.get("accepted", false)) or not bool(new_result.get("accepted", false)):
			return {}
		baseline = old_result.get("state", {}) as Dictionary
		current = new_result.get("state", {}) as Dictionary
	var native: Dictionary = Reference.facility_substate(current)
	for slot_id: String in _target_slot_ids:
		_expect((native.get("facility_slots", {}) as Dictionary).get(slot_id, {}).get("occupancy") == "occupied", "legal factory fixture target is occupied " + slot_id)
	_expect(bool(Reference.validation_report(current).get("valid", false)), "complete strict three-factory fixture validates")
	return current


func _test_sequential_replacements(initial: Dictionary) -> void:
	var baseline: Dictionary = initial.duplicate(true)
	var current: Dictionary = initial.duplicate(true)
	var total_original_calls: int = 0
	var total_candidate_calls: int = 0
	for index: int in range(3):
		var old_frozen: Dictionary = _readonly_copy(baseline)
		var new_frozen: Dictionary = _readonly_copy(current)
		var replacements: Array = _damaged_slots(current, _target_slot_ids[index])
		var old_input_before: PackedByteArray = var_to_bytes(old_frozen)
		var new_input_before: PackedByteArray = var_to_bytes(new_frozen)
		var slots_before: PackedByteArray = var_to_bytes(replacements)
		var expected: Dictionary = Reference.replace_facility_slots(old_frozen, replacements)
		var actual: Dictionary = Candidate.replace_facility_slots_readonly_transaction(new_frozen, replacements)
		_expect(not expected.is_empty() and var_to_bytes(actual) == var_to_bytes(expected), "replacement%d raw complete state bytes/seals/order exact" % index)
		_expect(Reference.validation_report(expected) == Candidate.validation_report(actual) and bool(Reference.validation_report(expected).get("valid", false)), "replacement%d complete Public/Native full report exact" % index)
		_expect(var_to_bytes(Reference.facility_substate(expected)) == var_to_bytes(Candidate.facility_substate(actual)), "replacement%d independent checked child getter exact" % index)
		_expect(int(actual.get("revision", -1)) == int(current.get("revision", -1)) + 1, "replacement%d original Public revision step retained" % index)
		_expect(var_to_bytes(old_frozen) == old_input_before and var_to_bytes(new_frozen) == new_input_before and var_to_bytes(replacements) == slots_before, "replacement%d every complete input remains unchanged" % index)
		var counts: Vector2i = _probe_pair(new_frozen, replacements, 3, 1, "replacement%d" % index)
		total_original_calls += counts.x
		total_candidate_calls += counts.y
		if actual.is_empty() or expected.is_empty():
			return
		baseline = expected
		current = actual
	_expect(total_original_calls == 9 and total_candidate_calls == 3, "three independent replacements retain one full old-state report per call and reuse only two duplicates")
	_observed.append({"section": "three_detached_replacements", "original_full_public_report_calls": total_original_calls, "transaction_full_public_report_calls": total_candidate_calls, "component_only": true})


func _test_fallback_and_boundaries(state: Dictionary) -> void:
	var slots: Array = _damaged_slots(state, _target_slot_ids[0])
	_compare_call(state.duplicate(true), slots, true, "mutable original-path fallback")
	_probe_pair(state.duplicate(true), slots, 3, 3, "mutable original-path fallback")
	var root_only: Dictionary = state.duplicate(true)
	root_only.make_read_only()
	_expect(not Frozen.is_frozen_data(root_only), "root readonly flag does not prove recursive ownership")
	_compare_call(root_only, slots, true, "root-only readonly fallback")
	_probe_pair(root_only, slots, 3, 3, "root-only readonly fallback")
	var typed_strings: Array[String] = ["left", "right"]
	var typed_variant: Dictionary[String, Variant] = {"z": [null, 1.25], "a": Vector2(2.0, -3.0)}
	var typed_objects: Array[Object] = []
	var typed_object_map: Dictionary[String, Object] = {}
	var values: Array = [null, false, 0, -1, 9007199254740992, -0.0, 0.0, 1.25, 1e-20, 1e20,
		Vector2(2.0, -3.0), Vector3.ONE, Color(0.25, 0.5, 0.75, 0.125),
		typed_strings, typed_variant, typed_objects, typed_object_map, INF, -INF]
	for index: int in range(values.size()):
		var variant_state: Dictionary = state.duplicate(true)
		variant_state["transaction_boundary_probe"] = values[index]
		variant_state = Reference._seal(variant_state)
		var ro: Dictionary = _readonly_copy(variant_state)
		var label: String = "readonly supported/legacy value%d" % index
		_compare_call(ro, slots, true, label)
		if not Frozen.is_frozen_data(ro):
			_probe_pair(ro, slots, 3, 3, label + " unsupported readonly fallback")
	# NaN has the original type eligibility; native JSON serialization warns,
	# so this matrix follows the existing fixture and does not serialize NaN.
	_expect(Reference._pure_data(NAN) and Candidate._pure_data(NAN), "original NaN eligibility unchanged without serializing a warning")
	for depth: int in [32, 62, 63, 64, 65, 80]:
		for shape: String in ["array", "dictionary", "alternating"]:
			var nested: Variant = "leaf"
			for index: int in range(depth):
				nested = {"z": nested} if shape == "dictionary" or (shape == "alternating" and index % 2 == 0) else [nested]
			var deep_state: Dictionary = state.duplicate(true)
			deep_state["transaction_depth_probe"] = nested
			deep_state = Reference._seal(deep_state)
			var ro: Dictionary = _readonly_copy(deep_state)
			_expect(Reference._pure_data(ro) == (depth <= 63), "whole Public root retains original depth64 boundary %s.%d" % [shape, depth])
			_compare_call(ro, slots, depth <= 63, "complete depth fallback %s.%d" % [shape, depth])
	var object: RefCounted = RefCounted.new()
	for value: Variant in [object, StringName("legacy.name"), PackedStringArray(["a"]), {1: "non-string key"}]:
		var bad: Dictionary = state.duplicate(true)
		bad["transaction_nonpure_probe"] = value
		_compare_call(_readonly_copy(bad), slots, false, "nonpure complete state rejects through original fallback")
	_compare_call(_readonly_copy(state), _readonly_array(slots), true, "recursively readonly replacement slots remain supported")


func _test_readonly_corruption(state: Dictionary) -> void:
	var slots: Array = _damaged_slots(state, _target_slot_ids[0])
	var bad: Dictionary = state.duplicate(true)
	bad["state_fingerprint"] = "0".repeat(64)
	_compare_call(_readonly_copy(bad), slots, false, "readonly same-revision outer seal corruption")
	bad = state.duplicate(true)
	var child: Dictionary = bad["facility_substate"] as Dictionary
	child["state_fingerprint"] = "0".repeat(64)
	bad = Reference._seal(bad)
	_compare_call(_readonly_copy(bad), slots, false, "readonly resealed outer with corrupt Native seal")
	bad = state.duplicate(true)
	child = bad["facility_substate"] as Dictionary
	var native_slots: Dictionary = child["facility_slots"] as Dictionary
	(native_slots[_target_slot_ids[0]] as Dictionary)["region_revision"] = -1
	child.erase("state_fingerprint")
	child = Facility._seal(child, "state_fingerprint")
	_expect(not child.is_empty() and Facility._state_error(child) == "facility_slot_invalid", "recomputed Native seal reaches original slot validation error")
	bad["facility_substate"] = child
	bad = Reference._seal(bad)
	_compare_call(_readonly_copy(bad), slots, false, "readonly valid outer/child seals with invalid original slot")
	bad = state.duplicate(true)
	bad["resolution_cursor"] = int(bad.get("resolution_cursor", 0)) + 1
	bad = Reference._seal(bad)
	_compare_call(_readonly_copy(bad), slots, false, "readonly resealed cursor/exact-once ledger corruption")
	for value: Variant in [-1, 1.25, null]:
		var bad_slots: Array = slots.duplicate(true)
		(bad_slots[0] as Dictionary)["region_revision"] = value
		_compare_call(_readonly_copy(state), bad_slots, false, "new slot original int/NIL validation rejects")
	var missing_slots: Array = slots.duplicate(true)
	missing_slots.pop_back()
	_compare_call(_readonly_copy(state), missing_slots, false, "replacement slot set cardinality retained")
	var duplicate_slots: Array = slots.duplicate(true)
	duplicate_slots[1] = (duplicate_slots[0] as Dictionary).duplicate(true)
	_compare_call(_readonly_copy(state), duplicate_slots, false, "replacement duplicate slot identity retained")
	var changed_set: Array = slots.duplicate(true)
	var replacement: Dictionary = changed_set[0] as Dictionary
	replacement["region_id"] = "region.transaction.outside"
	replacement["slot_id"] = Facility.facility_slot_id(str(replacement["region_id"]), str(replacement["facility_type"]), str(replacement["industry_id"]))
	_compare_call(_readonly_copy(state), changed_set, false, "replacement exact current slot ID set retained")
	# Fresh calls must revalidate actual contents even after another call succeeds.
	# Do not invoke Dictionary.assign on readonly input: its known guard boundary is
	# an ownership-review requirement, not an engine-error success condition here.
	var same_revision_bad: Dictionary = state.duplicate(true)
	same_revision_bad["state_fingerprint"] = "f".repeat(64)
	var poison: Dictionary = _readonly_copy(same_revision_bad)
	_compare_call(_readonly_copy(state), slots, true, "valid same-revision call before poisoned next input")
	_compare_call(poison, slots, false, "poisoned readonly projection rejected before any rebuild")


func _test_return_detachment(state: Dictionary) -> void:
	var local_input: Dictionary = _readonly_copy(state)
	var before: PackedByteArray = var_to_bytes(local_input)
	var replacements: Array = _damaged_slots(state, _target_slot_ids[0])
	var replacements_before: PackedByteArray = var_to_bytes(replacements)
	var result: Dictionary = Candidate.replace_facility_slots_readonly_transaction(local_input, replacements)
	_expect(not result.is_empty() and not result.is_read_only(), "outward result retains ordinary mutable Dictionary contract")
	if result.is_empty():
		return
	var child: Dictionary = result["facility_substate"] as Dictionary
	var slot: Dictionary = (child["facility_slots"] as Dictionary)[_target_slot_ids[0]] as Dictionary
	slot["damage_points"] = int(slot.get("damage_points", 0)) + 7
	_expect(var_to_bytes(local_input) == before and var_to_bytes(replacements) == replacements_before, "editing actual returned nested result cannot mutate either actual caller input")


func _compare_call(state: Dictionary, slots: Array, expect_accepted: bool, label: String) -> void:
	var before: PackedByteArray = var_to_bytes([state, slots])
	var expected: Dictionary = Reference.replace_facility_slots(state, slots)
	var actual: Dictionary = Candidate.replace_facility_slots_readonly_transaction(state, slots)
	_expect(var_to_bytes(expected) == var_to_bytes(actual), label + " raw complete original result bytes exact")
	_expect((not expected.is_empty()) == expect_accepted, label + " fixture reaches intended original accept/reject")
	_expect(Reference.validation_report(expected) == Candidate.validation_report(actual), label + " full final verdict identical")
	_expect(var_to_bytes(Reference.facility_substate(expected)) == var_to_bytes(Candidate.facility_substate(actual)), label + " independent checked getter exact")
	_expect(var_to_bytes([state, slots]) == before, label + " actual input unchanged")


func _probe_pair(state: Dictionary, slots: Array, old_count: int, new_count: int, label: String) -> Vector2i:
	OriginalProbe._validation_report_probe_count = 0
	CandidateProbe._validation_report_probe_count = 0
	var expected: Dictionary = OriginalProbe.replace_facility_slots(state, slots)
	var actual: Dictionary = CandidateProbe.replace_facility_slots_readonly_transaction(state, slots)
	var observed_old: int = OriginalProbe._validation_report_probe_count
	var observed_new: int = CandidateProbe._validation_report_probe_count
	_expect(var_to_bytes(expected) == var_to_bytes(actual), label + " instrumented exact original result")
	_expect(observed_old == old_count and observed_new == new_count, label + " full old-state report counts %d to %d" % [old_count, new_count])
	return Vector2i(observed_old, observed_new)


func _damaged_slots(state: Dictionary, slot_id: String) -> Array:
	var child: Dictionary = Reference.facility_substate(state)
	var result: Array = []
	for value: Variant in (child.get("facility_slots", {}) as Dictionary).values():
		var slot: Dictionary = (value as Dictionary).duplicate(true)
		if str(slot.get("slot_id", "")) == slot_id:
			slot["damage_points"] = int(slot.get("damage_points", 0)) + 1
			slot["damage_revision"] = int(slot.get("damage_revision", 0)) + 1
		result.append(slot)
	return result


func _readonly_copy(state: Dictionary) -> Dictionary:
	var result: Dictionary = state.duplicate(true)
	_freeze(result)
	return result


func _readonly_array(value: Array) -> Array:
	var result: Array = value.duplicate(true)
	_freeze(result)
	return result


func _freeze(value: Variant) -> void:
	if value is Dictionary:
		for child: Variant in (value as Dictionary).values():
			_freeze(child)
		(value as Dictionary).make_read_only()
	elif value is Array:
		for child: Variant in value as Array:
			_freeze(child)
		(value as Array).make_read_only()


func _zero_assets() -> Dictionary:
	return {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}


func _authority_bytes() -> PackedByteArray:
	var track: Object = _owner.get("_track_core") as Object
	return var_to_bytes({
		"assets": _owner.get("_asset_state"), "facilities": _owner.get("_facility_state"),
		"balances": _owner.get("_asset_balances"), "queues": _owner.get("_queued_by_player"),
		"locks": _owner.get("_locked_by_player"), "history": _owner.get("_public_history"),
		"clock": _owner.get("_clock_msec"), "batch": _owner.get("_batch_number"),
		"track_state": track.get("_state"), "track_rng_debug": track.call("debug_snapshot_v074"),
		"kernel_tick": int(_kernel.call("current_tick")),
	})


func _expect(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(label)


func _finish() -> void:
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", _saved_worker_environment)
	if is_instance_valid(_main):
		current_scene = null
		_main.queue_free()
	for unused: int in range(4):
		await process_frame
	print("V076_READONLY_FACILITY_TRANSACTION_TEST|" + JSON.stringify({
		"status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks,
		"failures": _failures, "observed": _observed,
		"component_scope": "actual_main_genesis_detached_three_factory_replacements_complete_original_api_parity",
		"natural_gameplay": false, "frame_performance_measured": false, "fluidity_proven": false,
	}))
	quit(0 if _failures.is_empty() else 1)
