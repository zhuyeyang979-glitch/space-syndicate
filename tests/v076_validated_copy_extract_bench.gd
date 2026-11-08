extends Node
# Explicit local experiment only; no production entry or qualification authority.
signal completed(result: Dictionary)
const Public := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const Candidate := preload("res://tests/fixtures/v076_validated_copy_extract_candidate.gd")
const Facility := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Warehouse := preload("res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd")
const Frozen := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")
@export var auto_run: bool = true
var result: Dictionary = {}
var _checks: int = 0
var _failures: Array[String] = []
var _observed: Array[Dictionary] = []
var _target_slot_ids: Array[String] = []

func _ready() -> void:
	if auto_run:
		call_deferred("run")

func _expect(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(label)

func _zero_assets() -> Dictionary:
	return {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}

func run() -> void:
	if not result.is_empty():
		return
	_expect(FileAccess.get_sha256("res://scripts/v075/runtime/v075_public_action_batch_core.gd").to_upper() == "BB75F1EEC3D5F5F0AF6F22E916F6EE92D0EBB2489CC7085163A2428730A5E994", "candidate copied full validator bound to exact protected Core source")
	var saved_catalog: Dictionary = Warehouse._catalog_cache.duplicate(true)
	var initial: Dictionary = _build_fixture()
	if not initial.is_empty():
		_pair(initial, null, "native 8p16 288slots three occupied factories")
		var warehouses: Dictionary = _build_fixture(true)
		_expect(not warehouses.is_empty(), "occupied warehouse native fixture builds")
		if not warehouses.is_empty():
			_warehouse_dependency_pairs(warehouses)
		_pair(Frozen.detached_read_only(initial), null, "recursive read-only input")
		var context: Dictionary = Public.capture_read_context()
		_pair(initial, context, "complete frozen read context")
		_pair(initial, {"valid": true}, "forged read context rejected")
		var typed: Dictionary = initial.duplicate(true)
		var numbers: Array[int] = [1, 2, 3]
		var dictionaries: Array[Dictionary] = [{"nested": [1, {"value": Vector3.ONE}]}]
		typed["typed_probe"] = {"numbers": numbers, "dictionaries": dictionaries}
		typed = Public._seal(typed)
		_pair(typed, null, "typed metadata and Vector3 accepted identically")
		var shared: Dictionary = initial.duplicate(true)
		shared["player_ids"] = (shared["facility_substate"] as Dictionary)["player_ids"]
		shared.erase("state_fingerprint")
		shared["state_fingerprint"] = Public._fingerprint(shared)
		_expect(is_same(shared["player_ids"], (shared["facility_substate"] as Dictionary)["player_ids"]), "legal input has explicit parent child shared reference")
		_pair(shared, null, "parent child shared reference")
		_alias(shared)
		_alias(initial)
		_alias(typed)
		for mode: String in ["none", "pre_copy_invalid", "pre_copy_resealed", "post_copy_owner_invalid", "post_extract_invalid", "post_extract_resealed"]:
			var old: Dictionary = _pipeline(initial, mode, false)
			var candidate: Dictionary = _pipeline(initial, mode, true)
			_expect(var_to_bytes(old) == var_to_bytes(candidate), "callback complete local pipeline bytes " + mode)
			var should_accept: bool = mode not in ["pre_copy_invalid", "post_extract_invalid"]
			_expect(not (old["return"] as Dictionary).is_empty() == should_accept and not (candidate["return"] as Dictionary).is_empty() == should_accept, "callback explicit success or rejection " + mode)
			_observed.append({"callback": mode, "accepted": not (candidate["return"] as Dictionary).is_empty(), "full_local_pipeline_equal": var_to_bytes(old) == var_to_bytes(candidate)})
		for field: String in ["state_fingerprint", "revision", "resolution_cursor", "facility_substate", "processed_action_ids"]:
			var bad: Dictionary = initial.duplicate(true)
			if field == "state_fingerprint":
				bad[field] = "tampered"
			elif field in ["revision", "resolution_cursor"]:
				bad[field] = int(bad[field]) + 1
			else:
				bad[field] = {}
			_pair(bad, null, "same revision or seal corruption " + field)
		var missing: Dictionary = initial.duplicate(true)
		missing.erase("batch_id")
		_pair(missing, null, "missing required field rejected")
		var object_value: Dictionary = initial.duplicate(true)
		var object: RefCounted = RefCounted.new()
		object_value["object_probe"] = object
		_report_pair(object_value, null, "non pure object rejected")
		_report_pair([], null, "non dictionary rejected")
		_report_pair(null, null, "null rejected")
		var raw: PackedByteArray = FileAccess.get_file_as_bytes("E:/SpaceSyndicateData/evidence/ae850e00e6a28132/manual-macro-three-file-20261015T095046194Z/solar-wrapper-timing-20261016T052438Z-B1-1/authority-pre.bin")
		_expect(raw.size() == 2344024 and raw.hex_encode().length() == 4688048, "prior first-boundary fixture exact length; newly executed component test")
		_expect(FileAccess.get_sha256("E:/SpaceSyndicateData/evidence/ae850e00e6a28132/manual-macro-three-file-20261015T095046194Z/solar-wrapper-timing-20261016T052438Z-B1-1/authority-pre.bin").to_upper() == "D4413F25F6D54BD1DEA2FF5252835065DCA000EBB30998212CFFE3B422F1DF38", "historical fixture SHA bound; historical PASS not inherited")
		if raw.size() == 2344024:
			var authority: Dictionary = bytes_to_var(raw)
			var real_state: Dictionary = (authority["owner_complete"] as Dictionary)["_facility_state"]
			_pair(real_state, null, "real first solar boundary detached state")
			_alias(real_state)
			_performance(real_state, 20, "real first solar getter")
		_performance(initial, 20, "8p16 occupied factory getter")
	Warehouse._catalog_cache = saved_catalog
	_expect(var_to_bytes(Warehouse._catalog_cache) == var_to_bytes(saved_catalog), "complete component test restores catalog cache bytes")
	result = {"schema": "V076ValidatedCopyExtractComponentV1", "status": "PASS" if _failures.is_empty() else "FAIL",
		"checks": _checks, "failures": _failures, "observed": _observed,
		"scope": "detached getter and callback local pipeline component; no whole Owner atomicity claim",
		"all_validation_preserved": true, "production_deployed": false}
	print("V076_VALIDATED_COPY_EXTRACT|" + JSON.stringify(result))
	completed.emit(result)

func _report_pair(value: Variant, context: Variant, label: String) -> void:
	var capture: Array[Dictionary] = []
	var old_report: Dictionary = Public.validation_report(value, context)
	var new_report: Dictionary = Candidate._full_validation_capture(value, context, capture)
	_expect(var_to_bytes(old_report) == var_to_bytes(new_report), label + " exact complete report")
	if label.contains("rejected") or label.begins_with("same revision"):
		_expect(old_report.get("valid") == false and new_report.get("valid") == false, label + " explicit invalid verdict")
	_expect(capture.size() == (1 if bool(old_report.get("valid", false)) else 0), label + " capture only on full success")

func _pair(value: Dictionary, context: Variant, label: String) -> void:
	var before: PackedByteArray = var_to_bytes(value)
	_report_pair(value, context, label)
	var expected: Dictionary = Public.facility_substate(value, context)
	var actual: Dictionary = Candidate.extract(value, context, true)
	if label.contains("rejected") or label.begins_with("same revision"):
		_expect(expected.is_empty() and actual.is_empty(), label + " explicit empty output on rejection")
	_expect(var_to_bytes(expected) == var_to_bytes(actual), label + " complete child bytes including seal and time")
	_expect(var_to_bytes(value) == before, label + " success or failure leaves all input bytes unchanged")
	_expect(var_to_bytes(Candidate.extract(value, context)) == var_to_bytes(expected), label + " default OFF exact original getter")
	if not expected.is_empty():
		var old_replace: Dictionary = Public.replace_facility_substate(value, expected)
		var new_replace: Dictionary = Public.replace_facility_substate(value, actual)
		_expect(var_to_bytes(old_replace) == var_to_bytes(new_replace), label + " final full replace state including revision and fingerprint")

func _alias(initial: Dictionary) -> void:
	var input: Dictionary = initial.duplicate(true)
	var before: PackedByteArray = var_to_bytes(input)
	var first: Dictionary = Candidate.extract(input, null, true)
	var second: Dictionary = Candidate.extract(input, null, true)
	_expect(not first.is_empty(), "alias fixture accepted")
	if first.is_empty():
		return
	var second_before: PackedByteArray = var_to_bytes(second)
	first["revision"] = int(first["revision"]) + 7
	var slot: Dictionary = (first["facility_slots"] as Dictionary).values()[0]
	slot["alias_probe"] = [1, {"changed": true}]
	_expect(var_to_bytes(input) == before, "returned root and nested mutations cannot alter input")
	_expect(var_to_bytes(second) == second_before, "separate returned copies never alias")
	(input["facility_substate"] as Dictionary)["input_probe"] = {"changed": true}
	_expect(var_to_bytes(second) == second_before, "input later mutation cannot alter returned child")
	var expected_child: Dictionary = Candidate.extract(initial, null, false)
	_expect(second.has("player_ids") and not (second["player_ids"] as Array).is_empty(), "returned existing child player_ids metadata probe is present")
	_expect((second["player_ids"] as Array).get_typed_builtin() == (expected_child["player_ids"] as Array).get_typed_builtin(), "returned child typed array metadata exactly matches original")
	_expect((second["player_ids"] as Array).is_read_only() == (expected_child["player_ids"] as Array).is_read_only(), "returned child read-only metadata exactly matches original")
	var input_before_assign: PackedByteArray = var_to_bytes(input)
	var first_before_assign: PackedByteArray = var_to_bytes(first)
	(second["facility_slots"] as Dictionary).assign({"isolated": {"value": 1}})
	_expect(var_to_bytes(input) == input_before_assign, "nested assign cannot change any input byte")
	_expect(var_to_bytes(first) == first_before_assign, "nested assign cannot change any other result byte")

func _pipeline(initial: Dictionary, mode: String, enabled: bool) -> Dictionary:
	var owner_state: Dictionary = initial.duplicate(true)
	var before: PackedByteArray = var_to_bytes(owner_state)
	var trace: Array = []
	trace.append(Public.validation_report(owner_state))
	if mode == "pre_copy_invalid":
		owner_state["revision"] = int(owner_state["revision"]) + 1
	if mode == "pre_copy_resealed":
		owner_state["callback_probe"] = {"nested": [1, 2]}
		owner_state = Public._seal(owner_state)
	if mode == "catalog_after_validation":
		Warehouse._catalog_cache = {"schema_version": 999, "probe": "callback-mutated-live-catalog"}
	trace.append("validation_callback")
	var batch: Dictionary = owner_state.duplicate(true)
	if mode == "post_copy_owner_invalid":
		owner_state["revision"] = int(owner_state["revision"]) + 1
	trace.append("batch_copy_callback")
	var child: Dictionary = Candidate.extract(batch, null, true) if enabled else Public.facility_substate(batch)
	trace.append("extract_callback")
	if not child.is_empty() and mode.begins_with("post_extract"):
		child["revision"] = int(child["revision"]) + 1
		if mode == "post_extract_resealed":
			child["revision"] = int(child["revision"]) - 1
			var solar: Dictionary = {}
			for slot: Dictionary in (child["facility_slots"] as Dictionary).values():
				solar[str(slot["region_id"])] = str(Warehouse.SOLAR_STATES[0])
			child = Facility.refresh_warehouse_solar_states(child, solar)
	var child_before_replace: PackedByteArray = var_to_bytes(child)
	var batch_before_replace: PackedByteArray = var_to_bytes(batch)
	var replaced: Dictionary = Public.replace_facility_substate(batch, child)
	_expect(var_to_bytes(child) == child_before_replace and var_to_bytes(batch) == batch_before_replace, "final success or failure replace has no input writes " + mode)
	return {"before": before, "owner_after_callback": owner_state, "batch": batch, "child": child, "return": replaced, "callback_trace": trace}

func _performance(state: Dictionary, pairs: int, label: String) -> void:
	var old_times: Array[int] = []
	var new_times: Array[int] = []
	var before: PackedByteArray = var_to_bytes(state)
	for index: int in range(pairs):
		for enabled: bool in ([false, true] if index % 2 == 0 else [true, false]):
			var started: int = Time.get_ticks_usec()
			var child: Dictionary = Candidate.extract(state, null, true) if enabled else Public.facility_substate(state)
			var elapsed: int = Time.get_ticks_usec() - started
			(new_times if enabled else old_times).append(elapsed)
			_expect(not child.is_empty(), label + " timed full extraction accepted")
	_expect(var_to_bytes(state) == before, label + " all timed calls leave input unchanged")
	var sorted_old: Array[int] = old_times.duplicate()
	var sorted_new: Array[int] = new_times.duplicate()
	sorted_old.sort()
	sorted_new.sort()
	_observed.append({"performance": label, "pairs": pairs, "alternate_order": true, "old_usec": old_times, "candidate_usec": new_times,
		"old_median_usec": (sorted_old[pairs / 2 - 1] + sorted_old[pairs / 2]) / 2.0,
		"candidate_median_usec": (sorted_new[pairs / 2 - 1] + sorted_new[pairs / 2]) / 2.0,
		"scope": "complete getter including complete validation; no frame claim"})

func _build_fixture(use_warehouses: bool = false) -> Dictionary:
	_target_slot_ids.clear()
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
				if facility_type == ("warehouse" if use_warehouses else "factory") and industry == "life" and targets.size() < 3:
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
	_observed.append({"section": "newly executed fixture", "players": players.size(), "facility_slots": slots.size(), "occupied_factories": _target_slot_ids.size(), "state_bytes": var_to_bytes(state).size()})
	return state



func _warehouse_dependency_pairs(state: Dictionary) -> void:
	var saved: Dictionary = Warehouse._catalog_cache.duplicate(true)
	var before: PackedByteArray = var_to_bytes(state)
	Warehouse._catalog_cache = {}
	var old_child: Dictionary = Candidate.extract(state, null, false)
	var old_cold_cache: PackedByteArray = var_to_bytes(Warehouse._catalog_cache)
	Warehouse._catalog_cache = {}
	var new_child: Dictionary = Candidate.extract(state, null, true)
	_expect(not old_child.is_empty() and not new_child.is_empty(), "occupied warehouse cold cache accepted in both arms")
	_expect(var_to_bytes(old_child) == var_to_bytes(new_child), "occupied warehouse cold extraction exact bytes")
	_expect(var_to_bytes(Warehouse._catalog_cache) == old_cold_cache, "cold validation creates identical cache side effect")
	_pair(state, null, "occupied warehouse warm cache")
	var valid_cache: Dictionary = Warehouse._catalog_cache.duplicate(true)
	var old: Dictionary = _pipeline(state, "catalog_after_validation", false)
	var old_cache: PackedByteArray = var_to_bytes(Warehouse._catalog_cache)
	Warehouse._catalog_cache = valid_cache
	var current: Dictionary = _pipeline(state, "catalog_after_validation", true)
	_expect(var_to_bytes(old) == var_to_bytes(current), "changed live catalog complete pipeline exact same refusal")
	_expect((old["return"] as Dictionary).is_empty() and (current["return"] as Dictionary).is_empty(), "changed live catalog explicitly refused")
	_expect(var_to_bytes(Warehouse._catalog_cache) == old_cache, "failure live catalog side effects match original")
	_expect(var_to_bytes(state) == before, "cold warm and changed catalog leave full input bytes unchanged")
	Warehouse._catalog_cache = saved

