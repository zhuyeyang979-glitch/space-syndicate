extends SceneTree

const Owner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const ActualBatch := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const ActualFacility := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Memo := preload("E:/SpaceSyndicateData/development/20260930/facility-projection-exact-content-memo/real-scale-093-diagnostic/v075_batch_instrumented.gd")
const NativeMemo := preload("E:/SpaceSyndicateData/development/20260930/facility-projection-exact-content-memo/real-scale-093-diagnostic/v074_facility_instrumented.gd")
const Reference := preload("E:/SpaceSyndicateData/development/20260930/facility-projection-exact-content-memo/real-scale-093-diagnostic/v075_batch_full_reference.gd")

var _failure: Dictionary = {}
var _type_counts: Dictionary = {}
var _unicode_checks := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var owner := Owner.new()
	var combat := Combat.new()
	root.add_child(owner)
	root.add_child(combat)
	owner.set_process(false)
	combat.set_process(false)
	var bound := owner.bind_combat_owner(combat)
	var started := owner.start_new_game(8, 900626424, false, false, {
		"map_seed": 900626424, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})
	owner.set_process(false)
	combat.set_process(false)
	if not bool(bound.get("accepted", false)) or not bool(started.get("accepted", false)):
		print("V075FacilityMemoRealScale INIT_FAIL " + JSON.stringify({"bound": bound, "started": started}))
		owner.free()
		combat.free()
		quit(1)
		return
	var outer := owner.get("_facility_state") as Dictionary
	var child := outer.get("facility_substate", {}) as Dictionary
	var slots := child.get("facility_slots", {}) as Dictionary
	print("V075FacilityMemoRealScale FIXTURE " + JSON.stringify({
		"players": owner.player_ids().size(),
		"regions": (owner.map_genesis_receipt().get("region_ids", []) as Array).size(),
		"slots": slots.size(), "phase": owner.phase(),
	}))
	_probe(outer, "outer", true)
	_probe(child, "native_child", false)
	Memo._projection_memo_state_key = PackedByteArray()
	Memo._projection_memo_catalog_key = PackedByteArray()
	Memo._test_full_validation_count = 0
	Memo._test_memo_hit_count = 0
	NativeMemo._projection_memo_state_key = PackedByteArray()
	NativeMemo._projection_memo_catalog_key = PackedByteArray()
	NativeMemo._test_full_state_validation_count = 0
	NativeMemo._test_read_memo_hit_count = 0
	var viewer := owner.local_player_id()
	var expected_private := Reference.player_projection(outer, viewer)
	var expected_public := Reference.public_projection(outer)
	var before := var_to_bytes(outer)
	var all_equal := true
	for sample in range(2):
		var started_usec := Time.get_ticks_usec()
		var private_dto := Memo.player_projection(outer, viewer)
		var player_usec := Time.get_ticks_usec() - started_usec
		started_usec = Time.get_ticks_usec()
		var public_dto := Memo.public_projection(outer)
		var public_usec := Time.get_ticks_usec() - started_usec
		var private_equal := var_to_bytes(private_dto) == var_to_bytes(expected_private)
		var public_equal := var_to_bytes(public_dto) == var_to_bytes(expected_public)
		all_equal = all_equal and private_equal and public_equal
		print("V075FacilityMemoRealScale READ " + JSON.stringify({
			"sample": sample, "player_usec": player_usec, "public_usec": public_usec,
			"outer_full_count": Memo._test_full_validation_count,
			"outer_hits": Memo._test_memo_hit_count,
			"native_full_count": NativeMemo._test_full_state_validation_count,
			"native_hits": NativeMemo._test_read_memo_hit_count,
			"outer_key_bytes": Memo._projection_memo_state_key.size(),
			"native_key_bytes": NativeMemo._projection_memo_state_key.size(),
			"private_old_bytes_equal": private_equal, "public_old_bytes_equal": public_equal,
		}))
	var authority_same := before == var_to_bytes(outer)
	var ok := slots.size() == 288 and all_equal and authority_same
	owner.free()
	combat.free()
	print("V075FacilityMemoRealScale %s slots=288 authority_same=%s exact_dto_bytes=%s" % ["PASS" if ok else "FAIL", str(authority_same), str(all_equal)])
	quit(0 if ok else 1)


func _probe(value: Dictionary, label: String, outer: bool) -> void:
	var budget: Array[int] = [0, 0]
	var started_usec := Time.get_ticks_usec()
	var eligible: bool = Memo._projection_memo_eligible(value, 0, budget) if outer else NativeMemo._projection_memo_eligible(value, 0, budget)
	var eligible_usec := Time.get_ticks_usec() - started_usec
	started_usec = Time.get_ticks_usec()
	var full_bytes := var_to_bytes(value)
	var serialize_usec := Time.get_ticks_usec() - started_usec
	_failure = {}
	_type_counts = {}
	_unicode_checks = 0
	var trace_budget: Array[int] = [0, 0]
	var traced := _walk(value, 0, trace_budget, "$")
	print("V075FacilityMemoRealScale ELIGIBILITY " + JSON.stringify({
		"source": label, "eligible": eligible, "eligibility_usec": eligible_usec,
		"nodes_at_result": budget[0], "estimate_at_result": budget[1],
		"actual_complete_bytes": full_bytes.size(), "serialize_usec": serialize_usec,
		"max_nodes": Memo._PROJECTION_MEMO_MAX_NODES, "max_bytes": Memo._PROJECTION_MEMO_MAX_BYTES,
		"trace_agrees": traced == eligible, "trace_nodes": trace_budget[0],
		"trace_estimate": trace_budget[1], "first_fail": _failure,
		"types_at_result": _type_counts, "unicode_scalar_checks": _unicode_checks,
	}))


func _walk(value: Variant, depth: int, budget: Array[int], path: String) -> bool:
	if depth > Memo._PROJECTION_MEMO_MAX_DEPTH:
		return _fail(path, "depth_budget", typeof(value), budget)
	budget[0] += 1
	var variant_type := typeof(value)
	var type_name := type_string(variant_type)
	_type_counts[type_name] = int(_type_counts.get(type_name, 0)) + 1
	if budget[0] > Memo._PROJECTION_MEMO_MAX_NODES:
		return _fail(path, "node_budget", variant_type, budget)
	match variant_type:
		TYPE_NIL: budget[1] += 4
		TYPE_BOOL: budget[1] += 8
		TYPE_INT: budget[1] += 12
		TYPE_FLOAT:
			if not is_finite(float(value)):
				return _fail(path, "nonfinite_float", variant_type, budget)
			budget[1] += 12
		TYPE_STRING:
			var text: String = value
			budget[1] += 12 + text.length() * 4
			if budget[1] > Memo._PROJECTION_MEMO_MAX_BYTES:
				return _fail(path, "estimated_byte_budget", variant_type, budget)
			for index in range(text.length()):
				_unicode_checks += 1
				if not Memo._projection_memo_unicode_scalar_allowed(text.unicode_at(index)):
					return _fail(path + "[scalar:%d]" % index, "unicode_scalar", variant_type, budget)
		TYPE_ARRAY:
			var array := value as Array
			if array.is_typed() and array.get_typed_builtin() == TYPE_OBJECT:
				return _fail(path, "object_array_metadata", variant_type, budget)
			if budget[0] + array.size() > Memo._PROJECTION_MEMO_MAX_NODES:
				return _fail(path, "prospective_array_node_budget", variant_type, budget)
			budget[1] += 128
			if budget[1] > Memo._PROJECTION_MEMO_MAX_BYTES:
				return _fail(path, "array_estimated_byte_budget", variant_type, budget)
			for index in range(array.size()):
				if not _walk(array[index], depth + 1, budget, path + "[%d]" % index):
					return false
		TYPE_DICTIONARY:
			var dictionary := value as Dictionary
			if budget[0] + dictionary.size() * 2 > Memo._PROJECTION_MEMO_MAX_NODES:
				return _fail(path, "prospective_dictionary_node_budget", variant_type, budget)
			budget[1] += 128
			if budget[1] > Memo._PROJECTION_MEMO_MAX_BYTES:
				return _fail(path, "dictionary_estimated_byte_budget", variant_type, budget)
			for key in dictionary:
				if typeof(key) != TYPE_STRING:
					return _fail(path + "[key]", "dictionary_key_type", typeof(key), budget)
				var key_text: String = key
				var key_path := path + "[" + key_text + "]"
				if not _walk(key, depth + 1, budget, key_path + "::key") or not _walk(dictionary.get(key), depth + 1, budget, key_path):
					return false
		_:
			return _fail(path, "variant_type_bypass", variant_type, budget)
	if budget[1] > Memo._PROJECTION_MEMO_MAX_BYTES:
		return _fail(path, "estimated_byte_budget", variant_type, budget)
	return true


func _fail(path: String, reason: String, variant_type: int, budget: Array[int]) -> bool:
	_failure = {"path": path, "reason": reason, "type": type_string(variant_type), "nodes": budget[0], "estimate": budget[1]}
	return false

