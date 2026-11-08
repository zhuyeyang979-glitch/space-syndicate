extends SceneTree

const Native := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const NATIVE_PATH := "res://scripts/v07_semantic/v07_dbg_deck_core.gd"
const NATIVE_SHA := "09A9FE7EF7ADA808EF281F235A248C279036CD532B7D3068501C50E4EA14E50E"
const ACTOR := "const.dependency.actor"
const MARKER := "V076_NATIVE_DBG_VALIDATOR_CONTEXT_FIX_V11_DONE"

var _checks: int = 0
var _failures: Array[String] = []
var _rows: Array[Dictionary] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var source_bound: bool = FileAccess.get_sha256(NATIVE_PATH).to_upper() == NATIVE_SHA
	_expect(source_bound, "actual installed V9 complete source binding")
	if source_bound:
		_reproduce()
	var report_path: String = OS.get_environment("V076_NATIVE_DBG_CONTEXT_FIX_REPORT_PATH")
	if report_path.is_empty():
		report_path = "E:/SpaceSyndicateData/development/20261002/native-dbg-actual-validator-context-fix-v9/runtime-report.json"
	var report: Dictionary = {
		"schema": "native_dbg.actual_validator_context_fix.v9",
		"pass": _failures.is_empty(), "checks": _checks, "failures": _failures,
		"source_sha256": NATIVE_SHA, "rows": _rows,
		"scope": "Actual production Native instance; legal reserve receipt; temporary const-array mutation restored synchronously. Dynamic Object.get actual Native constants, not driver compiler-folded Native.CONST. No Main, input, clock or tick advancement.",
		"unsafe_cache_hit_confirmed": _rows.size() >= 2 and bool(_rows[0].get("unsafe_hit_observed", false)) and bool(_rows[1].get("unsafe_hit_observed", false)),
		"NOT_COVERED": ["Natural frame performance", "Hot reload source mutation", "Off-main-thread calls", "Derived Script override timing"],
		"prior_actual221_unsafe_cases": 2, "cache_fix_verified": _failures.is_empty() and _rows.size() >= 2 and not bool(_rows[0].get("unsafe_hit_observed", true)) and not bool(_rows[1].get("unsafe_hit_observed", true))
	}
	var output: FileAccess = FileAccess.open(report_path, FileAccess.WRITE)
	_expect(output != null, "explicit E report output is writable")
	if output != null:
		output.store_string(JSON.stringify(report, "\t", true) + "\n")
		output.close()
	print(MARKER + " " + JSON.stringify({"pass": _failures.is_empty(), "checks": _checks, "failures": _failures, "rows": _rows, "report_path": report_path}, "", true))
	quit(0 if _failures.is_empty() else 1)

func _reproduce() -> void:
	var native: RefCounted = Native.new()
	var initialized: Dictionary = native.call("initialize", ACTOR, 761096)
	_expect(bool(initialized.get("initialized", false)), "actual Native initialization succeeds")
	var initial_state: Dictionary = native.get("_state") as Dictionary
	var hand: Array = initial_state.get("hand", []) as Array
	_expect(not hand.is_empty(), "initialized hand supports original legal operation")
	if hand.is_empty():
		return
	var card: Dictionary = hand[0] as Dictionary
	var intent: Dictionary = native.call("create_authority_intent", "const.dependency.reserve", "reserve_card_submission", {"instance_id": str(card.get("instance_id", ""))})
	var receipt: Dictionary = native.call("apply_intent", intent)
	_expect(bool(receipt.get("success", false)) and Native._receipt_valid(receipt), "original legal reserve receipt is fully valid")
	var state: Dictionary = native.get("_state") as Dictionary
	var authority_before: PackedByteArray = var_to_bytes(state)
	var receipt_before: PackedByteArray = var_to_bytes(receipt)
	native.set("_native_ready_validation_memo", Callable())
	_expect(bool(native.call("is_ready")) and Native._state_valid(state), "warm actual whole readiness from complete validation")
	var fields: Array = native.get("STATE_FIELDS") as Array
	var state_constant_before: PackedByteArray = _current_constant_bytes(native, "STATE_FIELDS")
	var saved_fields: Array = fields.duplicate(true)
	var changed_fields: Array = saved_fields.duplicate(true)
	changed_fields.append("fixture.required.extra")
	fields.assign(changed_fields)
	var state_mutation_applied: bool = fields == changed_fields
	var state_fresh_get_changed: bool = (native.get("STATE_FIELDS") as Array) == changed_fields
	var state_fresh_map_changed: bool = state_constant_before != _current_constant_bytes(native, "STATE_FIELDS")
	var state_full_result: bool = Native._state_valid(state)
	var state_memo_result: bool = bool(native.call("is_ready"))
	var state_byte_equal: bool = authority_before == var_to_bytes(state)
	fields.assign(saved_fields)
	_expect(fields == saved_fields and state_constant_before == _current_constant_bytes(native, "STATE_FIELDS"), "original actual STATE_FIELDS restored before next case")
	_expect(state_mutation_applied and state_fresh_get_changed and state_fresh_map_changed and state_byte_equal and not state_full_result and not state_memo_result, "same complete state bytes retain original whole-ready rejection under actual mutable-rule change")
	_rows.append({"kind": "whole_ready", "mutated_constant": "Native.STATE_FIELDS", "constant_mutation_applied": state_mutation_applied, "fresh_instance_get_changed": state_fresh_get_changed, "fresh_script_constant_map_changed": state_fresh_map_changed, "authority_byte_equal": state_byte_equal, "original_current_validation": state_full_result, "memo_result": state_memo_result, "unsafe_hit_observed": state_mutation_applied and state_byte_equal and not state_full_result and state_memo_result})
	var leaf: Callable = native.get("_native_receipt_validation_memo")
	_expect(leaf.is_valid() and bool(leaf.call(receipt)) and Native._receipt_valid(receipt), "warm actual owned leaf Callable from complete validation")
	var receipt_fields: Array = native.get("RECEIPT_FIELDS") as Array
	var receipt_constant_before: PackedByteArray = _current_constant_bytes(native, "RECEIPT_FIELDS")
	var saved_receipt_fields: Array = receipt_fields.duplicate(true)
	var changed_receipt_fields: Array = saved_receipt_fields.duplicate(true)
	changed_receipt_fields.append("fixture.required.extra")
	receipt_fields.assign(changed_receipt_fields)
	var receipt_mutation_applied: bool = receipt_fields == changed_receipt_fields
	var receipt_fresh_get_changed: bool = (native.get("RECEIPT_FIELDS") as Array) == changed_receipt_fields
	var receipt_fresh_map_changed: bool = receipt_constant_before != _current_constant_bytes(native, "RECEIPT_FIELDS")
	var receipt_full_result: bool = Native._receipt_valid(receipt)
	var receipt_memo_result: bool = bool(leaf.call(receipt))
	var receipt_byte_equal: bool = receipt_before == var_to_bytes(receipt)
	receipt_fields.assign(saved_receipt_fields)
	_expect(receipt_fields == saved_receipt_fields and receipt_constant_before == _current_constant_bytes(native, "RECEIPT_FIELDS"), "original actual RECEIPT_FIELDS restored before release")
	_expect(receipt_mutation_applied and receipt_fresh_get_changed and receipt_fresh_map_changed and receipt_byte_equal and not receipt_full_result and not receipt_memo_result, "same complete receipt bytes retain original leaf rejection under actual mutable-rule change")
	_rows.append({"kind": "receipt_leaf", "mutated_constant": "Native.RECEIPT_FIELDS", "constant_mutation_applied": receipt_mutation_applied, "fresh_instance_get_changed": receipt_fresh_get_changed, "fresh_script_constant_map_changed": receipt_fresh_map_changed, "receipt_byte_equal": receipt_byte_equal, "original_current_validation": receipt_full_result, "memo_result": receipt_memo_result, "unsafe_hit_observed": receipt_mutation_applied and receipt_byte_equal and not receipt_full_result and receipt_memo_result})
	_expect(authority_before == var_to_bytes(native.get("_state")) and receipt_before == var_to_bytes(receipt) and Native._state_valid(state) and Native._receipt_valid(receipt), "complete authority/receipt bytes and original validity preserved after restoration")
	_expect(bool(native.call("is_ready")) and bool(leaf.call(receipt)), "restored policy clears cached false leaf and whole state becomes valid")
	_test_complete_policy(native, state)
	_test_fallbacks(native, state, receipt)
	leaf = Callable()
	native = null


func _test_complete_policy(native: RefCounted, state: Dictionary) -> void:
	var field_names: Array[String] = ["BOUND_SOURCE_ENTRY_FIELDS", "BOUND_SOURCE_STATE_FIELDS", "CARD_FIELDS", "CARD_SPEC_FIELDS", "CARD_TYPES", "COLORS", "COMMODITY_CARD_FIELDS", "COMMODITY_CLAIM_HISTORY_FIELDS", "COMMODITY_INSTALL_ARGUMENT_FIELDS", "COMMODITY_INSTALL_HISTORY_FIELDS", "COMMODITY_INSTALL_RECEIPT_FIELDS", "COMMODITY_INSTALL_TRANSITION_FIELDS", "COMMODITY_MERGE_HISTORY_FIELDS", "LOCAL_QUEUE_STATE_FIELDS", "RECEIPT_FIELDS", "RNG_FIELDS", "STATE_FIELDS", "TAGGED_INT64_FIELDS"]
	var original_state_bytes: PackedByteArray = var_to_bytes(state)
	var policy_before: PackedByteArray = Native._native_complete_validator_policy_bytes()
	_expect(not policy_before.is_empty(), "actual complete five-Script policy is eligible on normal current rules")
	for field_name: String in field_names:
		var actual: Variant = native.get(field_name)
		_expect(actual is Array, "actual Native rule array exists: " + field_name)
		if not actual is Array:
			continue
		var fields: Array = actual as Array
		var saved: Array = fields.duplicate(true)
		var changed: Array = saved.duplicate(true)
		changed.append("fixture.required.extra")
		_expect(bool(native.call("is_ready")) == Native._state_valid(state), "warm original parity before actual policy mutation: " + field_name)
		var actual_before: PackedByteArray = _current_constant_bytes(native, field_name)
		fields.assign(changed)
		var applied: bool = actual_before != _current_constant_bytes(native, field_name)
		var policy_changed: bool = policy_before != Native._native_complete_validator_policy_bytes()
		var original: bool = Native._state_valid(state)
		var result: bool = bool(native.call("is_ready"))
		fields.assign(saved)
		_expect(applied and policy_changed, "fresh complete policy witnesses actual Native data rule mutation: " + field_name)
		_expect(original == result, "whole-ready result matches current original validator: " + field_name)
		_expect(policy_before == Native._native_complete_validator_policy_bytes() and actual_before == _current_constant_bytes(native, field_name), "actual Native rules fully restored: " + field_name)
		_rows.append({"kind": "complete_rule_context", "constant": field_name, "actual_mutation_applied": applied, "fresh_policy_changed": policy_changed, "original": original, "memo": result})
	_expect(original_state_bytes == var_to_bytes(state) and bool(native.call("is_ready")), "all 18 temporary rule changes preserve exact state and restored valid readiness")

func _test_fallbacks(native: RefCounted, state: Dictionary, receipt: Dictionary) -> void:
	var state_before: PackedByteArray = var_to_bytes(state)
	var leaf: Callable = native.get("_native_receipt_validation_memo")
	var bad: Dictionary = receipt.duplicate(true)
	bad["success"] = not bool(bad["success"])
	_expect(bool(leaf.call(bad)) == Native._receipt_valid(bad), "mutated borrowed receipt bytes match original invalid verdict")
	_expect(bool(leaf.call(receipt)) == Native._receipt_valid(receipt), "borrowed receipt restoration cannot reuse invalid result")
	var fake: Callable = func() -> bool: return true
	native.set("_native_ready_validation_memo", fake)
	var invalid: Dictionary = state.duplicate(true)
	invalid["fixture.extra.field"] = true
	native.set("_state", invalid)
	_expect(bool(native.call("is_ready")) == Native._state_valid(invalid) and not Native._state_valid(invalid), "ordinary setter cannot inject caller-trusted ready result")
	native.set("_state", state)
	var typed_empty: Array[Object] = []
	var unsupported: Dictionary = state.duplicate(true)
	unsupported["hand"] = typed_empty
	native.set("_state", unsupported)
	_expect(not Native._native_receipt_memo_metadata_eligible(unsupported), "empty typed Object metadata retains original fallback")
	_expect(bool(native.call("is_ready")) == Native._state_valid(unsupported), "unsupported metadata preserves original verdict")
	native.set("_state", state)
	_expect(state_before == var_to_bytes(native.get("_state")) and bool(native.call("is_ready")), "fallback and setter checks restore complete authority bytes")
	leaf = Callable()

func _current_constant_bytes(native: RefCounted, name: String) -> PackedByteArray:
	var program: Script = native.get_script() as Script
	var constants: Dictionary = program.get_script_constant_map()
	for key: Variant in constants:
		if str(key) == name:
			return var_to_bytes(constants[key])
	return PackedByteArray()

func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
