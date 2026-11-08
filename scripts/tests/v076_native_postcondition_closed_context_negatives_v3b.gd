extends SceneTree

const Native := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const NATIVE_PATH := "res://scripts/v07_semantic/v07_dbg_deck_core.gd"
const NATIVE_SHA := "7DE35E6180BE5B37D931056F9D5CD3236F717B901A8025D5ED6259BBA4F710B0"
const FLAG := "SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_POSTCONDITION_CLOSED_CONTEXT"
const MARKER := "V076_NATIVE_POSTCONDITION_CLOSED_CONTEXT_NEGATIVES|status="
const STAGES := ["dbg_post_scope_context_admission", "dbg_post_scope_shape_cards_rng_uid", "dbg_post_scope_lineages", "dbg_post_scope_receipt_journal"]

var checks := 0
var failures: Array[String] = []
var rows: Array[Dictionary] = []

func _init() -> void:
	call_deferred("run")

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func run() -> void:
	var report_path := OS.get_environment("V076_NATIVE_POSTCONDITION_NEGATIVES_REPORT_PATH")
	if report_path.is_empty() or not report_path.replace("\\", "/").begins_with("E:/"):
		push_error("Require explicit E V076_NATIVE_POSTCONDITION_NEGATIVES_REPORT_PATH")
		quit(1)
		return
	var bound := FileAccess.get_sha256(NATIVE_PATH).to_upper() == NATIVE_SHA
	expect(bound, "actual Native complete frozen E080 source")
	var saved_flag := OS.get_environment(FLAG)
	OS.set_environment(FLAG, "1")
	if bound:
		test_actual_closed_entry()
	OS.set_environment(FLAG, saved_flag)
	var report := {
		"schema": "v076.native_postcondition_closed_context_negatives.v1",
		"status": "PASS" if failures.is_empty() else "FAIL", "checks_before_evidence_write": checks,
		"failures": failures, "rows": rows, "source_sha256": FileAccess.get_sha256(NATIVE_PATH).to_upper(),
		"scope": "Actual production Native instance and new owned closed operation. Legal reserve/release seed history only. Temporary component state/policy/source property changes restored synchronously; no game state/hand/resources injected.",
		"NOT_COVERED": ["Natural FPS/debt/late-history ROI", "True code hotreload/recompile", "Every external registry data mutation", "Full game"],
		"source_change_case": "Actual Script.source_code property changed without reload; compiled original validator remains current reference. This proves fresh source-string admission, not code hotreload qualification."
	}
	var out := FileAccess.open(report_path, FileAccess.WRITE)
	expect(out != null, "explicit E report writable")
	if out != null:
		out.store_string(JSON.stringify(report, "\t", true))
		out.close()
	print(MARKER + ("PASS" if failures.is_empty() else "FAIL") + "|checks=" + str(checks) + "|failures=" + JSON.stringify(failures))
	quit(0 if failures.is_empty() else 1)

func test_actual_closed_entry() -> void:
	var native: RefCounted = Native.new()
	expect(bool((native.call("initialize", "closed.context.actor", 761096) as Dictionary).get("initialized", false)), "actual Native initialization")
	var state: Dictionary = native.get("_state")
	var card: Dictionary = (state["hand"] as Array)[0]
	var uid := str(card["instance_id"])
	var before := counters(native)
	var reserve: Dictionary = native.call("create_authority_intent", "closed.context.reserve", "reserve_card_submission", {"instance_id": uid})
	var reserve_receipt: Dictionary = native.call("apply_intent", reserve)
	expect(bool(reserve_receipt.get("success", false)) and Native._receipt_valid(reserve_receipt), "legal reserve complete receipt")
	var release: Dictionary = native.call("create_authority_intent", "closed.context.release", "release_card_submission", {"instance_id": uid})
	var release_receipt: Dictionary = native.call("apply_intent", release)
	expect(bool(release_receipt.get("success", false)) and Native._receipt_valid(release_receipt), "legal release complete receipt")
	var after := counters(native)
	for key: String in STAGES:
		expect(int(after.get(key, {}).get("count", 0)) - int(before.get(key, {}).get("count", 0)) == 2, "both legal apply calls hit full closed phase " + key)
	state = native.get("_state")
	var authority_before := var_to_bytes(state)
	var memo: Callable = native.get("_native_receipt_validation_memo")
	expect(memo.is_valid() and bool(memo.call({}, "complete_postcondition")) == Native._state_valid(state), "actual owned complete entry original full parity")
	var unknown_before := counters(native)
	expect(memo.call({}, "caller_trusted_result") == null, "unknown operation cannot insert trusted result")
	expect(var_to_bytes(unknown_before) == var_to_bytes(counters(native)), "unknown operation cannot mutate private primitive rows")
	# Caller input is ignored for complete validation: the current Owner remains authoritative.
	expect(bool(memo.call({"success": false, "forged_state": {}}, "complete_postcondition")) == Native._state_valid(state), "complete entry rejects caller-state provenance by reading actual Owner only")
	test_detached_performance(native, state)
	test_protected_setter(native, state)
	memo = native.get("_native_receipt_validation_memo")
	test_mutable_rules(native, state, memo)
	test_state_and_metadata_fallback(native, state, memo)
	test_source_invalidation(native, state, memo)
	test_derived_and_offthread(native, state, memo)
	expect(authority_before == var_to_bytes(native.get("_state")) and Native._state_valid(native.get("_state")), "all interventions restore exact complete authority and original validity")
	OS.set_environment(FLAG, "0")
	var off_before := counters(native)
	var off_snapshot: Dictionary = native.call("resolution_operation_performance_snapshot")
	for key: String in STAGES:
		expect(not off_snapshot.has(key), "OFF normal diagnostics exclude new four row " + key)
	expect(bool(native.call("_validate_native_complete_postcondition_v076")) == Native._state_valid(state), "OFF original complete validator parity")
	expect(var_to_bytes(off_before) == var_to_bytes(counters(native)), "OFF does not read/write new four scope rows")
	OS.set_environment(FLAG, "1")
	memo = Callable()
	native = null

func counters(native: RefCounted) -> Dictionary:
	var memo: Callable = native.get("_native_receipt_validation_memo")
	if not memo.is_valid():
		native.set("_native_receipt_validation_memo", Callable())
		memo = native.get("_native_receipt_validation_memo")
	return (memo.call({}, "performance") as Dictionary).duplicate(true)

func test_detached_performance(native: RefCounted, state: Dictionary) -> void:
	var original := counters(native)
	var leaked: Dictionary = native.call("resolution_operation_performance_snapshot")
	var private_returned := counters(native)
	for key: String in STAGES:
		(leaked[key] as Dictionary)["count"] = -991
		(private_returned[key] as Dictionary)["total_usec"] = -992
	private_returned["attacker_callable"] = func() -> bool: return true
	expect(var_to_bytes(original) == var_to_bytes(counters(native)), "returned performance nested mutation cannot change private counters")
	expect(Native._state_valid(state), "returned performance mutation cannot affect authoritative validator")
	rows.append({"kind": "returned_performance_detached", "counter_copy_unchanged": var_to_bytes(original) == var_to_bytes(counters(native))})

func test_protected_setter(native: RefCounted, state: Dictionary) -> void:
	var fake := func(_receipt: Dictionary, _operation: String = "receipt") -> Variant: return true
	native.set("_native_receipt_validation_memo", fake)
	var memo: Callable = native.get("_native_receipt_validation_memo")
	var bad: Dictionary = state.duplicate(true)
	bad["fixture.extra.field"] = true
	native.set("_state", bad)
	var original := Native._state_valid(bad)
	var owned: Variant = memo.call({}, "complete_postcondition")
	expect(not original and typeof(owned) == TYPE_BOOL and owned == original, "reflected setter cannot install fake true complete verdict")
	native.set("_state", state)
	expect(bool(memo.call({}, "complete_postcondition")) == Native._state_valid(state), "protected factory uses restored actual Owner")
	rows.append({"kind": "reflected_setter", "original_bad_state": original, "owned_bad_state": owned})

func constant_bytes(native: RefCounted, key: String) -> PackedByteArray:
	var values: Dictionary = (native.get_script() as Script).get_script_constant_map()
	for name: Variant in values:
		if str(name) == key:
			return var_to_bytes(values[name])
	return PackedByteArray()

func test_mutable_rules(native: RefCounted, state: Dictionary, memo: Callable) -> void:
	var names: Array[String] = ["BOUND_SOURCE_ENTRY_FIELDS", "BOUND_SOURCE_STATE_FIELDS", "CARD_FIELDS", "CARD_SPEC_FIELDS", "CARD_TYPES", "COLORS", "COMMODITY_CARD_FIELDS", "COMMODITY_CLAIM_HISTORY_FIELDS", "COMMODITY_INSTALL_ARGUMENT_FIELDS", "COMMODITY_INSTALL_HISTORY_FIELDS", "COMMODITY_INSTALL_RECEIPT_FIELDS", "COMMODITY_INSTALL_TRANSITION_FIELDS", "COMMODITY_MERGE_HISTORY_FIELDS", "LOCAL_QUEUE_STATE_FIELDS", "RECEIPT_FIELDS", "RNG_FIELDS", "STATE_FIELDS", "TAGGED_INT64_FIELDS"]
	for name: String in names:
		var fields: Array = native.get(name)
		var saved: Array = fields.duplicate(true)
		var previous := constant_bytes(native, name)
		var changed: Array = saved.duplicate(true)
		changed.append("fixture.required.extra")
		fields.assign(changed)
		var applied := previous != constant_bytes(native, name)
		var original := Native._state_valid(state)
		var scoped: Variant = memo.call({}, "complete_postcondition")
		var helper := bool(native.call("_validate_native_complete_postcondition_v076"))
		fields.assign(saved)
		expect(applied, "dynamic actual rule intervention applied " + name)
		expect(typeof(scoped) == TYPE_BOOL and scoped == original and helper == original, "full fresh mutable rule parity " + name)
		expect(previous == constant_bytes(native, name), "actual rule container exactly restored " + name)
		rows.append({"kind": "actual_dynamic_rule_container", "name": name, "applied": applied, "original": original, "scope": scoped, "helper": helper})
	# An Object-valued policy must not enter the no-callback closed operation.
	# Insert only after a fresh dynamic handle; remove before original validation,
	# because original str(Object) may execute an arbitrary virtual callback.
	var fields: Array = native.get("STATE_FIELDS")
	var saved_fields := fields.duplicate(true)
	var changed_fields := saved_fields.duplicate(true)
	var object := RefCounted.new()
	changed_fields.append(object)
	fields.assign(changed_fields)
	var before := counters(native)
	var unsupported: Variant = memo.call({}, "complete_postcondition")
	fields.assign(saved_fields)
	expect(unsupported == null and var_to_bytes(before) == var_to_bytes(counters(native)), "Object-valued actual rule policy uses original fallback before any closed counter")
	object = null
	expect(bool(native.call("_validate_native_complete_postcondition_v076")) == Native._state_valid(state), "restored policy regains original complete result")

func test_state_and_metadata_fallback(native: RefCounted, state: Dictionary, memo: Callable) -> void:
	var bad: Dictionary = state.duplicate(true)
	bad["next_instance_sequence"] = 1
	native.set("_state", bad)
	expect(bool(memo.call({}, "complete_postcondition")) == Native._state_valid(bad), "in-place-invalid complete invariant cannot reuse earlier valid state")
	var empty_objects: Array[Object] = []
	var unsupported: Dictionary = state.duplicate(true)
	unsupported["merge_history"] = empty_objects
	native.set("_state", unsupported)
	var before := counters(native)
	expect(not Native._native_receipt_memo_metadata_eligible(unsupported), "actual empty typed Object metadata is unsupported")
	expect(memo.call({}, "complete_postcondition") == null, "unsupported metadata does not run closed complete path")
	expect(bool(native.call("_validate_native_complete_postcondition_v076")) == Native._state_valid(unsupported), "unsupported metadata full fallback matches original verdict")
	expect(var_to_bytes(before) == var_to_bytes(counters(native)), "unsupported fallback does not masquerade as closed scope coverage")
	native.set("_state", state)

func test_source_invalidation(native: RefCounted, state: Dictionary, memo: Callable) -> void:
	var source: Script = native.get_script()
	var original_code := source.source_code
	var before := counters(native)
	source.source_code = original_code + "\n# component source guard intervention without reload\n"
	var scoped: Variant = memo.call({}, "complete_postcondition")
	var helper := bool(native.call("_validate_native_complete_postcondition_v076"))
	var original := Native._state_valid(state)
	source.source_code = original_code
	expect(scoped == null and helper == original, "actual current source string change rejects closure and preserves full fallback")
	expect(var_to_bytes(before) == var_to_bytes(counters(native)), "source change cannot add closed hit counters")
	expect(source.source_code == original_code and bool(memo.call({}, "complete_postcondition")) == Native._state_valid(state), "source string restoration re-admits exact original source")
	rows.append({"kind": "source_string_change_no_reload", "closure_rejected": scoped == null, "helper": helper, "original": original, "true_hotreload_covered": false})

func test_derived_and_offthread(native: RefCounted, state: Dictionary, memo: Callable) -> void:
	var child := GDScript.new()
	child.source_code = 'extends "res://scripts/v07_semantic/v07_dbg_deck_core.gd"\n'
	var loaded := child.reload()
	expect(loaded == OK, "isolated derived script compiles")
	if loaded == OK:
		var derived: RefCounted = child.new()
		derived.call("initialize", "closed.context.derived", 761096)
		var derived_state: Dictionary = derived.get("_state")
		derived.set("_native_receipt_validation_memo", Callable())
		var derived_memo: Callable = derived.get("_native_receipt_validation_memo")
		expect(derived_memo.call({}, "complete_postcondition") == null, "derived authority closed entry rejects unknown actual script")
		expect(bool(derived.call("_validate_native_complete_postcondition_v076")) == Native._state_valid(derived_state), "derived full fallback original parity")
		derived_memo = Callable()
		derived = null
	child = null
	var before := counters(native)
	var thread := Thread.new()
	var error := thread.start(func() -> Dictionary:
		return {"scope": memo.call({}, "complete_postcondition"), "helper": native.call("_validate_native_complete_postcondition_v076"), "original": Native._state_valid(state), "performance": memo.call({}, "performance")}
	)
	expect(error == OK, "isolated RefCounted worker validation begins")
	if error == OK:
		var result: Dictionary = thread.wait_to_finish()
		expect(result["scope"] == null and result["helper"] == result["original"], "offthread closes no context and retains original full validation")
		expect((result["performance"] as Dictionary).is_empty(), "offthread cannot read private four rows")
		expect(var_to_bytes(before) == var_to_bytes(counters(native)), "offthread fallback never mutates private closed counters")
		rows.append({"kind": "offthread", "closed_entry": result["scope"], "helper": result["helper"], "original": result["original"]})
	thread = null
