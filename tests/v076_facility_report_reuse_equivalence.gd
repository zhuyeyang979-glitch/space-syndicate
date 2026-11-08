extends SceneTree

# Detached component equivalence only. No RuntimeOwner, Main scene, gameplay
# input, private state publication, image capture or performance claim.
const Public := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const Facility := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Warehouse := preload("res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd")
const Frozen := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")

var _checks: int = 0
var _failures: Array[String] = []
var _observed: Array[Dictionary] = []
var _target_slot_ids: Array[String] = []
var _expected_reuse: bool = false
var _probe_available: bool = false
var _last_trace: Dictionary = {}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_expected_reuse = OS.get_environment("V076_REPORT_REUSE_EXPECTED") == "1"
	_probe_available = false
	for method: Dictionary in (Public as Script).get_script_method_list():
		if method.get("name") == "facility_report_reuse_performance_snapshot":
			_probe_available = true
			break
	if _expected_reuse:
		_expect(_probe_available, "reuse arm exposes the agreed cumulative performance getter")
	var saved_catalog: Dictionary = Warehouse._catalog_cache.duplicate(true)
	var saved_catalog_bytes: PackedByteArray = var_to_bytes(saved_catalog)
	var state: Dictionary = _build_fixture()
	if not state.is_empty():
		var warm_context: Dictionary = Public.capture_read_context()
		_expect(not warm_context.is_empty(), "normal catalog is captured before warm qualified reuse probes")
		_test_sequential_replacements(state)
		_test_mutable_fallback(state)
		_test_contexts(state)
		_test_corruption(state)
		_test_strategy_fallback(state)
		_test_return_detachment(state)
	Warehouse._catalog_cache = saved_catalog
	_expect(var_to_bytes(Warehouse._catalog_cache) == saved_catalog_bytes, "whole test restores original Warehouse cache bytes")
	print("V076_FACILITY_REPORT_REUSE_EQUIVALENCE|" + JSON.stringify({
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"checks": _checks,
		"failures": _failures,
		"observed": _observed,
		"expected_native_null_reuse": _expected_reuse,
		"component_scope": "native_builders_8p16_288_slots_original_public_replace_equivalence",
		"natural_gameplay": false,
		"frame_performance_measured": false,
		"fluidity_proven": false,
		"input_publication_count": 0,
	}))
	quit(0 if _failures.is_empty() else 1)


func _build_fixture() -> Dictionary:
	var players: Array = []
	for index: int in range(8):
		players.append("player.facility.reuse.%d" % index)
	var slots: Array = []
	var targets: Array[Dictionary] = []
	for region_index: int in range(16):
		var region_id: String = "region.facility.reuse.%03d" % region_index
		for facility_type: String in Facility.FACILITY_TYPES:
			for industry: String in Facility.INDUSTRIES:
				var slot: Dictionary = Facility.build_empty_slot(region_id, 0, facility_type, industry, 0)
				_expect(not slot.is_empty(), "registered native empty slot builds %s.%s.%s" % [region_id, facility_type, industry])
				if slot.is_empty():
					return {}
				slots.append(slot)
				if facility_type == "factory" and industry == "life" and targets.size() < 3:
					targets.append(slot)
	_expect(slots.size() == 288 and targets.size() == 3, "fixture has full 8p16/288-slot shape and three distinct factory targets")
	if slots.size() != 288 or targets.size() != 3:
		return {}
	var queues: Dictionary = {}
	for player: String in players:
		queues[player] = []
	for index: int in range(3):
		var player: String = str(players[index])
		var action: Dictionary = Facility.build_new_action(
			"action.facility.reuse.%d" % index, "card.facility.reuse.%d" % index,
			player, 0, targets[index], _zero_assets(), "standard", 1
		)
		_expect(not action.is_empty(), "legal native factory action%d builds" % index)
		if action.is_empty():
			return {}
		(queues[player] as Array).append(action)
		_target_slot_ids.append(str(targets[index]["slot_id"]))
	var order: Array = players.duplicate()
	order.reverse()
	var state: Dictionary = Public.lock_batch("batch.facility.reuse.equivalence", players, order, queues, slots)
	_expect(not state.is_empty() and bool(Public.validation_report(state).get("valid", false)), "complete Public native batch locks")
	if state.is_empty():
		return {}
	for index: int in range(3):
		var resolved: Dictionary = Public.resolve_next(state)
		_expect(bool(resolved.get("accepted", false)), "legal native factory action%d resolves" % index)
		if not bool(resolved.get("accepted", false)):
			return {}
		state = resolved["state"] as Dictionary
	var child: Dictionary = Public.facility_substate(state)
	_expect(bool(Public.validation_report(state).get("valid", false)), "complete detached three-factory state validates")
	for slot_id: String in _target_slot_ids:
		_expect(((child["facility_slots"] as Dictionary)[slot_id] as Dictionary).get("occupancy") == "occupied", "legal fixture target occupied " + slot_id)
	_observed.append({"section": "fixture", "players": players.size(), "facility_slots": slots.size(), "occupied_factories": _target_slot_ids.size(), "state_bytes": var_to_bytes(state).size()})
	return state


func _test_sequential_replacements(initial: Dictionary) -> void:
	var baseline: Dictionary = initial.duplicate(true)
	var current: Dictionary = initial.duplicate(true)
	for index: int in range(_target_slot_ids.size()):
		var frozen: Dictionary = Frozen.detached_read_only(current)
		var replacements: Array = _damaged_slots(current, _target_slot_ids[index])
		var expected: Dictionary = Public.replace_facility_slots(baseline, replacements)
		var actual: Dictionary = _compare(frozen, replacements, null, true, "frozen native null sequential replacement%d" % index)
		_expect(var_to_bytes(expected) == var_to_bytes(actual), "replacement%d matches independent evolving original baseline" % index)
		_assert_trace(_expected_reuse, true, "frozen native null sequential replacement%d" % index)
		if expected.is_empty() or actual.is_empty():
			return
		baseline = expected
		current = actual


func _test_mutable_fallback(state: Dictionary) -> void:
	var slots: Array = _damaged_slots(state, _target_slot_ids[0])
	_compare(state.duplicate(true), slots, null, true, "mutable state original-path fallback")
	_assert_trace(false, false, "mutable state original-path fallback")
	var root_only: Dictionary = state.duplicate(true)
	root_only.make_read_only()
	_expect(not Frozen.is_frozen_data(root_only), "root-only readonly is not recursive frozen ownership")
	_compare(root_only, slots, null, true, "root-only readonly original-path fallback")
	_assert_trace(false, false, "root-only readonly original-path fallback")
	var readonly_slots: Array = slots.duplicate(true)
	_freeze(readonly_slots)
	_compare(Frozen.detached_read_only(state), readonly_slots, null, true, "readonly replacement input remains supported")
	_assert_trace(_expected_reuse, true, "readonly replacement input remains supported")


func _test_contexts(state: Dictionary) -> void:
	var context: Dictionary = Public.capture_read_context()
	_expect(not context.is_empty() and bool(Public.read_context_validation_report(context).get("valid", false)), "complete real captured native context is valid")
	if context.is_empty():
		return
	var frozen: Dictionary = Frozen.detached_read_only(state)
	var slots: Array = _damaged_slots(state, _target_slot_ids[1])
	_compare(frozen, slots, context, true, "valid nonnull context retains original report path")
	_assert_trace(false, true, "valid nonnull context retains original report path")
	if _probe_available:
		_expect(int(_last_trace.get("nonnull_original_count", -1)) == 1, "valid nonnull context counter explicitly retains original path")
	_reject_context(state.duplicate(true), slots, context, "mutable state with valid nonnull context rejects")
	for malformed: Variant in [{}, [], "context.invalid", 1]:
		_reject_context(frozen, slots, malformed, "malformed nonnull context rejects " + str(typeof(malformed)))
	_reject_context(frozen, slots, context.duplicate(true), "mutable context rejects")
	var changed: Dictionary = context.duplicate(true)
	changed["context_id"] = "v076.wrong_context"
	_reject_context(frozen, slots, Frozen.detached_read_only(changed), "wrong context identity rejects")
	changed = context.duplicate(true)
	(changed["program_context"] as Dictionary)["RULESET_ID"] = "invalid.program"
	_reject_context(frozen, slots, Frozen.detached_read_only(changed), "wrong actual program contract rejects")
	changed = context.duplicate(true)
	((changed["facility_context"] as Dictionary)["program_context"] as Dictionary)["RULESET_ID"] = "invalid.facility"
	_reject_context(frozen, slots, Frozen.detached_read_only(changed), "wrong nested Facility context rejects")
	_compare(frozen, slots, null, true, "fresh native call after invalid context still validates")
	_assert_trace(_expected_reuse, true, "fresh native call after invalid context still validates")


func _test_corruption(state: Dictionary) -> void:
	var frozen: Dictionary = Frozen.detached_read_only(state)
	var slots: Array = _damaged_slots(state, _target_slot_ids[0])
	var bad: Dictionary = state.duplicate(true)
	bad["state_fingerprint"] = "0".repeat(64)
	_compare(Frozen.detached_read_only(bad), slots, null, false, "invalid outer fingerprint rejects")
	bad = state.duplicate(true)
	(bad["facility_substate"] as Dictionary)["state_fingerprint"] = "0".repeat(64)
	bad = Public._seal(bad)
	_compare(Frozen.detached_read_only(bad), slots, null, false, "resealed outer with corrupt child fingerprint rejects")
	bad = state.duplicate(true)
	var child: Dictionary = bad["facility_substate"] as Dictionary
	((child["facility_slots"] as Dictionary)[_target_slot_ids[0]] as Dictionary)["region_revision"] = -1
	child.erase("state_fingerprint")
	bad["facility_substate"] = Facility._seal(child, "state_fingerprint")
	bad = Public._seal(bad)
	_compare(Frozen.detached_read_only(bad), slots, null, false, "resealed state with invalid original slot rejects")
	bad = state.duplicate(true)
	child = (bad["facility_substate"] as Dictionary).duplicate(true)
	child["batch_id"] = "batch.facility.reuse.other"
	child.erase("state_fingerprint")
	child = Facility._seal(child, "state_fingerprint")
	bad["facility_substate"] = child
	bad = Public._seal(bad)
	_compare(Frozen.detached_read_only(bad), slots, null, false, "valid child seal with different batch binding rejects")
	bad = state.duplicate(true)
	bad["resolution_cursor"] = int(bad["resolution_cursor"]) + 1
	bad = Public._seal(bad)
	_compare(Frozen.detached_read_only(bad), slots, null, false, "resealed invalid resolution cursor rejects")
	var bad_slots: Array = slots.duplicate(true)
	(bad_slots[0] as Dictionary)["region_revision"] = -1
	_compare(frozen, bad_slots, null, false, "replacement invalid slot rejects")
	bad_slots = slots.duplicate(true)
	bad_slots[0] = "not.a.slot"
	_compare(frozen, bad_slots, null, false, "replacement wrong type rejects")
	bad_slots = slots.duplicate(true)
	bad_slots[1] = (bad_slots[0] as Dictionary).duplicate(true)
	_compare(frozen, bad_slots, null, false, "duplicate slot identity rejects")
	bad_slots = slots.duplicate(true)
	bad_slots.pop_back()
	_compare(frozen, bad_slots, null, false, "missing replacement slot rejects")
	bad_slots = slots.duplicate(true)
	var replacement: Dictionary = bad_slots[0] as Dictionary
	replacement["region_id"] = "region.facility.reuse.outside"
	replacement["slot_id"] = Facility.facility_slot_id(str(replacement["region_id"]), str(replacement["facility_type"]), str(replacement["industry_id"]))
	_compare(frozen, bad_slots, null, false, "same count with changed slot identity set rejects")
	_compare(frozen, slots, null, true, "fresh native call after poisoned input revalidates")
	_assert_trace(_expected_reuse, true, "fresh native call after poisoned input revalidates")


func _test_strategy_fallback(state: Dictionary) -> void:
	var frozen: Dictionary = Frozen.detached_read_only(state)
	var slots: Array = _damaged_slots(state, _target_slot_ids[2])
	var saved: Dictionary = Warehouse._catalog_cache.duplicate(true)
	var saved_bytes: PackedByteArray = var_to_bytes(saved)
	var hostile: Dictionary = saved.duplicate(true)
	var unsupported: RefCounted = RefCounted.new()
	hostile["unsupported_strategy_probe"] = unsupported
	Warehouse._catalog_cache = hostile
	_compare(frozen, slots, null, true, "unsupported actual Warehouse strategy falls back without changing complete result")
	_assert_trace(false, true, "unsupported actual Warehouse strategy falls back without changing complete result")
	if _probe_available:
		_expect(int(_last_trace.get("gate_reject_count", -1)) == 1, "unsupported actual strategy explicitly rejects reuse qualification")
	Warehouse._catalog_cache = saved
	_expect(var_to_bytes(Warehouse._catalog_cache) == saved_bytes, "unsupported actual strategy restores complete original cache")
	_compare(frozen, slots, null, true, "native call after unsupported strategy restoration requalifies")
	_assert_trace(_expected_reuse, true, "native call after unsupported strategy restoration requalifies")


func _test_return_detachment(state: Dictionary) -> void:
	var frozen: Dictionary = Frozen.detached_read_only(state)
	var slots: Array = _damaged_slots(state, _target_slot_ids[0])
	var before: PackedByteArray = var_to_bytes([frozen, slots])
	var result: Dictionary = _compare(frozen, slots, null, true, "returned replacement retains original ordinary mutable contract")
	_assert_trace(_expected_reuse, true, "returned replacement retains original ordinary mutable contract")
	_expect(not result.is_empty() and not result.is_read_only(), "complete return remains mutable")
	if result.is_empty():
		return
	var child: Dictionary = result["facility_substate"] as Dictionary
	var slot: Dictionary = (child["facility_slots"] as Dictionary)[_target_slot_ids[0]] as Dictionary
	slot["damage_points"] = int(slot["damage_points"]) + 7
	_expect(var_to_bytes([frozen, slots]) == before, "mutating actual nested return cannot alias either caller input")


func _compare(state: Dictionary, slots: Array, context: Variant, accepted: bool, label: String) -> Dictionary:
	var before: PackedByteArray = var_to_bytes([state, slots, context])
	var expected: Dictionary = Public.replace_facility_slots(state, slots)
	var counters_before: Dictionary = _snapshot()
	var actual: Dictionary = Public.replace_facility_slots_readonly_transaction(state, slots, context)
	_last_trace = _counter_delta(counters_before, _snapshot())
	var trace: Dictionary = _last_trace.duplicate(true)
	_expect((not expected.is_empty()) == accepted, label + " original fixture reaches intended accept/reject")
	_expect(var_to_bytes(actual) == var_to_bytes(expected), label + " complete result bytes, seals and order equal original Public API")
	_expect(Public.validation_report(actual) == Public.validation_report(expected), label + " full final verdict equals original")
	_expect(var_to_bytes(Public.facility_substate(actual)) == var_to_bytes(Public.facility_substate(expected)), label + " independent checked child getter equals original")
	if accepted:
		_expect(int(actual.get("revision", -1)) == int(state.get("revision", -1)) + 1, label + " original one-step revision retained")
	_expect(var_to_bytes([state, slots, context]) == before, label + " complete actual input remains unchanged")
	_observed.append({"section": label, "accepted": not actual.is_empty(), "result_bytes": var_to_bytes(actual).size(), "trace": trace})
	return actual


func _reject_context(state: Dictionary, slots: Array, context: Variant, label: String) -> void:
	var before: PackedByteArray = var_to_bytes([state, slots, context])
	var counters_before: Dictionary = _snapshot()
	var actual: Dictionary = Public.replace_facility_slots_readonly_transaction(state, slots, context)
	_last_trace = _counter_delta(counters_before, _snapshot())
	_expect(actual.is_empty(), label + " fails closed")
	_expect(var_to_bytes([state, slots, context]) == before, label + " complete actual input remains unchanged")
	_expect(int(_last_trace.get("reuse_count", 0)) == 0, label + " never consumes a reused report")
	_observed.append({"section": label, "accepted": false, "trace": _last_trace.duplicate(true)})


func _snapshot() -> Dictionary:
	if not _probe_available:
		return {}
	var value: Variant = (Public as Script).call("facility_report_reuse_performance_snapshot")
	return value.duplicate(true) if value is Dictionary else {}


func _counter_delta(before: Dictionary, after: Dictionary) -> Dictionary:
	var delta: Dictionary = {}
	for field: String in ["reuse_count", "second_report_count", "gate_reject_count", "nonnull_original_count"]:
		delta[field] = int(after.get(field, 0)) - int(before.get(field, 0))
	delta["instrumented"] = _probe_available
	return delta


func _assert_trace(reuse: bool, readonly_report_reached: bool, label: String) -> void:
	if not _probe_available:
		_expect(not reuse, label + " original arm has no reuse instrumentation")
		return
	_expect(int(_last_trace.get("reuse_count", -1)) == (1 if reuse else 0), label + " reuse counter agrees with declared experiment arm and path")
	var expected_second: int = 1 if readonly_report_reached and not reuse else 0
	_expect(int(_last_trace.get("second_report_count", -1)) == expected_second, label + " second report count retains fallback or omits only qualified duplicate")


func _damaged_slots(state: Dictionary, slot_id: String) -> Array:
	var child: Dictionary = Public.facility_substate(state)
	var slots: Array = []
	for value: Dictionary in (child["facility_slots"] as Dictionary).values():
		var slot: Dictionary = value.duplicate(true)
		if str(slot["slot_id"]) == slot_id:
			slot["damage_points"] = int(slot["damage_points"]) + 1
			slot["damage_revision"] = int(slot["damage_revision"]) + 1
		slots.append(slot)
	return slots


func _zero_assets() -> Dictionary:
	return {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}


func _freeze(value: Variant) -> void:
	if value is Dictionary:
		for child: Variant in (value as Dictionary).values():
			_freeze(child)
		(value as Dictionary).make_read_only()
	elif value is Array:
		for child: Variant in value as Array:
			_freeze(child)
		(value as Array).make_read_only()


func _expect(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(label)
