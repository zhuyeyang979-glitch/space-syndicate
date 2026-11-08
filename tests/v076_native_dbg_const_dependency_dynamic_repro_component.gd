extends SceneTree

const Native := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const NATIVE_PATH := "res://scripts/v07_semantic/v07_dbg_deck_core.gd"
const NATIVE_SHA := "A3DB1662981B5A354867FD54283A071A498957694B7CDFB9A88E3E83B00C69CC"
const ACTOR := "const.dependency.actor"
const MARKER := "V076_NATIVE_DBG_CONST_DEPENDENCY_DYNAMIC_REPRO_COMPONENT_DONE"

var _checks: int = 0
var _failures: Array[String] = []
var _rows: Array[Dictionary] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var source_bound: bool = FileAccess.get_sha256(NATIVE_PATH).to_upper() == NATIVE_SHA
	_expect(source_bound, "actual production A3DB source binding")
	if source_bound:
		_reproduce()
	var report_path: String = OS.get_environment("V076_NATIVE_DBG_CONST_REPRO_REPORT_PATH")
	if report_path.is_empty():
		report_path = "E:/SpaceSyndicateData/development/20261002/native-dbg-const-dependency-repro-dynamic-v2/runtime-report.json"
	var report: Dictionary = {
		"schema": "native_dbg.dynamic_mutable_const_dependency_reproduction.v2",
		"pass": _failures.is_empty(), "checks": _checks, "failures": _failures,
		"source_sha256": NATIVE_SHA, "rows": _rows,
		"scope": "Actual production Native instance; legal reserve receipt; temporary const-array mutation restored synchronously. Dynamic Object.get actual Native constants, not driver compiler-folded Native.CONST. No Main, input, clock or tick advancement.",
		"unsafe_cache_hit_confirmed": _rows.size() == 2 and bool(_rows[0].get("unsafe_hit_observed", false)) and bool(_rows[1].get("unsafe_hit_observed", false)),
		"NOT_COVERED": ["Other mutable constant dependencies", "Natural frame performance", "Cache correction candidate"]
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
	_expect(state_mutation_applied and state_byte_equal and not state_full_result and state_memo_result, "same complete state bytes expose whole-ready mutable-rule stale true")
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
	_expect(receipt_mutation_applied and receipt_byte_equal and not receipt_full_result and receipt_memo_result, "same complete receipt bytes expose leaf mutable-rule stale true")
	_rows.append({"kind": "receipt_leaf", "mutated_constant": "Native.RECEIPT_FIELDS", "constant_mutation_applied": receipt_mutation_applied, "fresh_instance_get_changed": receipt_fresh_get_changed, "fresh_script_constant_map_changed": receipt_fresh_map_changed, "receipt_byte_equal": receipt_byte_equal, "original_current_validation": receipt_full_result, "memo_result": receipt_memo_result, "unsafe_hit_observed": receipt_mutation_applied and receipt_byte_equal and not receipt_full_result and receipt_memo_result})
	_expect(authority_before == var_to_bytes(native.get("_state")) and receipt_before == var_to_bytes(receipt) and Native._state_valid(state) and Native._receipt_valid(receipt), "complete authority/receipt bytes and original validity preserved after restoration")
	leaf = Callable()
	native = null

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
