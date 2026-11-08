extends SceneTree

const Baseline := preload("res://tests/fixtures/v076_native_dbg_exact_receipt_memo_late_v5_reference.gd")
const Candidate := preload("res://tests/fixtures/v076_native_dbg_exact_receipt_memo_late_v5_candidate.gd")
const Derived := preload("res://tests/fixtures/v076_native_dbg_exact_receipt_memo_late_v5_derived.gd")
const BASELINE_FIXTURE_SHA := "5EE7E547C89544D7C29E914251CE17C54E1D63100503EAD5BD7B525B9CFA692B"
const CANDIDATE_FIXTURE_SHA := "0436C04D0B039D980E563EB13439C53C17BE13A30D7ACAAF330D3925891A91C9"
const DERIVED_FIXTURE_SHA := "1DDD5C340D90250748BED7C0C492E05195CC1818FBBB62BE311216995617C0CC"
const ACTOR := "receipt.memo.actor"

var _failures: Array[String] = []
var _checks := 0
var _rows: Array[Dictionary] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_expect(FileAccess.get_sha256("res://tests/fixtures/v076_native_dbg_exact_receipt_memo_late_v5_reference.gd").to_upper() == BASELINE_FIXTURE_SHA, "complete instrumented baseline source binding")
	_expect(FileAccess.get_sha256("res://tests/fixtures/v076_native_dbg_exact_receipt_memo_late_v5_candidate.gd").to_upper() == CANDIDATE_FIXTURE_SHA, "complete instrumented V3 source binding")
	_expect(FileAccess.get_sha256("res://tests/fixtures/v076_native_dbg_exact_receipt_memo_late_v5_derived.gd").to_upper() == DERIVED_FIXTURE_SHA, "derived fixture source binding")
	for n: int in [0, 32, 96]:
		_test_late(n)
	var report := {
		"schema": "native_dbg_exact_receipt_memo.late_paired.v1",
		"pass": _failures.is_empty(), "checks": _checks,
		"failures": _failures, "rows": _rows,
		"source_sha": {"baseline_fixture": BASELINE_FIXTURE_SHA, "candidate_fixture": CANDIDATE_FIXTURE_SHA, "derived_fixture": DERIVED_FIXTURE_SHA},
		"scope": "Detached Native fixtures; no Main, production tick or clock advancement",
		"NOT_COVERED": ["full Native 137 operations", "Natural production performance", "production 4096-entry and 16MiB capacity saturation/overflow", "oversized single-entry fallback", "actual builtin integer-hash collision search"]
	}
	var report_path := OS.get_environment("V076_DBG_RECEIPT_MEMO_REPORT_PATH")
	if report_path.is_empty():
		report_path = "E:/SpaceSyndicateData/development/20261001/native-dbg-exact-receipt-memo/v5/late-n/runtime-report.json"
	var output := FileAccess.open(report_path, FileAccess.WRITE)
	_expect(output != null, "explicit E report path is writable")
	if output != null:
		output.store_string(JSON.stringify(report, "\t", true) + "\n")
		output.close()
	print("V076_NATIVE_DBG_EXACT_RECEIPT_MEMO_LATE " + JSON.stringify({"pass": _failures.is_empty(), "checks": _checks, "failures": _failures, "report_path": report_path}, "", true))
	quit(0 if _failures.is_empty() else 1)

func _test_late(n: int) -> void:
	var original: RefCounted = Baseline.new()
	var candidate: RefCounted = Candidate.new()
	_expect(var_to_bytes(original.call("initialize", ACTOR, 761096)) == var_to_bytes(candidate.call("initialize", ACTOR, 761096)), "N%d initialize parity" % n)
	var initial: Dictionary = original.get("_state")
	var card_id := str((initial.get("hand") as Array)[0].get("instance_id"))
	for index: int in range(n):
		var action := "reserve_card_submission" if index % 2 == 0 else "release_card_submission"
		var request_id := "receipt.memo.n%d.%d" % [n, index]
		var old_intent: Dictionary = original.call("create_authority_intent", request_id, action, {"instance_id": card_id})
		var new_intent: Dictionary = candidate.call("create_authority_intent", request_id, action, {"instance_id": card_id})
		_expect(var_to_bytes(old_intent) == var_to_bytes(new_intent), "N%d intent%d complete bytes" % [n, index])
		var old_receipt: Dictionary = original.call("apply_intent", old_intent)
		var new_receipt: Dictionary = candidate.call("apply_intent", new_intent)
		_expect(bool(old_receipt.get("success", false)) and var_to_bytes(old_receipt) == var_to_bytes(new_receipt), "N%d successful receipt%d complete bytes" % [n, index])
	_expect(var_to_bytes(original.get("_state")) == var_to_bytes(candidate.get("_state")), "N%d complete state and RNG after legal history" % n)
	# Fixture-only reset makes the cold sample independent of setup warming.
	candidate.set("_native_receipt_validation_memo", Callable())
	_measure_ready(original, candidate, n, "cold", 1, n, 0, n)
	_measure_ready(original, candidate, n, "warm", 16, 0, n * 16, n * 16)
	_compare_dtos(original, candidate, "N%d" % n)
	if n == 96:
		_test_alias(original, candidate, n)
		_test_unsupported_empty_metadata(original, candidate, n)
		_test_spoof(original, candidate, n)
		_test_forced_collision(original, candidate, n)
		_test_derived(original, n)
		_test_off_main(candidate, n)
	var owner_weak: WeakRef = weakref(candidate)
	candidate = null
	_expect(owner_weak.get_ref() == null, "N%d static factory closure releases Native owner" % n)

func _measure_ready(original: RefCounted, candidate: RefCounted, n: int, label: String, repetitions: int, expected_candidate_calls: int, expected_hits: int, expected_baseline_calls: int) -> void:
	Baseline._fixture_reset_metrics()
	Candidate._fixture_reset_metrics()
	var authority_before := var_to_bytes(original.get("_state"))
	var started := Time.get_ticks_usec()
	var old_result := true
	for index: int in range(repetitions):
		old_result = bool(original.call("is_ready")) and old_result
	var baseline_usec := Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	var new_result := true
	for index: int in range(repetitions):
		new_result = bool(candidate.call("is_ready")) and new_result
	var candidate_usec := Time.get_ticks_usec() - started
	var old_metrics := Baseline._fixture_read_metrics()
	var new_metrics := Candidate._fixture_read_metrics()
	_expect(old_result and new_result, "N%d %s readiness parity" % [n, label])
	_expect(int(old_metrics["receipt_calls"]) == expected_baseline_calls, "N%d %s baseline full leaf count" % [n, label])
	_expect(int(new_metrics["receipt_calls"]) == expected_candidate_calls, "N%d %s candidate full leaf count" % [n, label])
	_expect(int(new_metrics["hits"]) == expected_hits, "N%d %s exact memo hit count" % [n, label])
	_expect(authority_before == var_to_bytes(original.get("_state")) and authority_before == var_to_bytes(candidate.get("_state")), "N%d %s complete authority preservation" % [n, label])
	_expect(int(new_metrics["max_records"]) <= 4096 and int(new_metrics["max_typed_bytes"]) <= 16777216, "N%d %s observed production-cap bounds" % [n, label])
	_rows.append({"n": n, "label": label, "repetitions": repetitions, "baseline_usec": baseline_usec, "candidate_usec": candidate_usec, "baseline_metrics": old_metrics, "candidate_metrics": new_metrics})

func _compare_dtos(original: RefCounted, candidate: RefCounted, label: String) -> void:
	for method: String in ["core_authority_snapshot", "to_save_state", "capture_checkpoint", "capture_checkpoint_v1"]:
		_expect(var_to_bytes(original.call(method)) == var_to_bytes(candidate.call(method)), label + " " + method + " whole DTO bytes")
	_expect(var_to_bytes(original.call("player_projection", ACTOR)) == var_to_bytes(candidate.call("player_projection", ACTOR)), label + " actor-private projection whole bytes")
	_expect(var_to_bytes(original.get("_state")) == var_to_bytes(candidate.get("_state")), label + " whole raw state/RNG bytes")

func _first_receipt(core: RefCounted) -> Dictionary:
	var state: Dictionary = core.get("_state")
	var ids: Array = state.get("processed_intent_ids")
	var journal: Dictionary = state.get("receipt_journal")
	return journal.get(ids[0]) as Dictionary

func _test_alias(original: RefCounted, candidate: RefCounted, n: int) -> void:
	var old_receipt := _first_receipt(original)
	var new_receipt := _first_receipt(candidate)
	var old_reason: String = old_receipt["reason_code"]
	var old_seal: String = old_receipt["receipt_fingerprint"]
	old_receipt["reason_code"] = "fixture.alias.valid.changed"
	new_receipt["reason_code"] = "fixture.alias.valid.changed"
	var changed_seal := Baseline._fingerprint_without(old_receipt, "receipt_fingerprint")
	old_receipt["receipt_fingerprint"] = changed_seal
	new_receipt["receipt_fingerprint"] = changed_seal
	_measure_ready(original, candidate, n, "alias_valid_changed", 1, 1, n - 1, n)
	old_receipt["reason_code"] = old_reason
	new_receipt["reason_code"] = old_reason
	old_receipt["receipt_fingerprint"] = old_seal
	new_receipt["receipt_fingerprint"] = old_seal
	_measure_ready(original, candidate, n, "alias_restored", 1, 0, n, n)
	old_receipt["reason_code"] = "fixture.alias.invalid.unsealed"
	new_receipt["reason_code"] = "fixture.alias.invalid.unsealed"
	Baseline._fixture_reset_metrics()
	Candidate._fixture_reset_metrics()
	var old_result := bool(original.call("is_ready"))
	var new_result := bool(candidate.call("is_ready"))
	_expect(not old_result and old_result == new_result, "in-place unsealed mutation misses and rejects identically")
	_expect(int(Baseline._fixture_read_metrics()["receipt_calls"]) == 1 and int(Candidate._fixture_read_metrics()["receipt_calls"]) == 1, "unsealed first receipt re-runs original leaf")
	_rows.append({"n": n, "label": "alias_invalid_unsealed", "baseline_metrics": Baseline._fixture_read_metrics(), "candidate_metrics": Candidate._fixture_read_metrics()})
	old_receipt["reason_code"] = old_reason
	new_receipt["reason_code"] = old_reason
	_measure_ready(original, candidate, n, "alias_invalid_restored", 1, 0, n, n)

func _test_unsupported_empty_metadata(original: RefCounted, candidate: RefCounted, n: int) -> void:
	var floats: Array[float] = []
	var rids: Array[RID] = []
	var callables: Array[Callable] = []
	var objects: Array[Object] = []
	var names: Array[StringName] = []
	var cases: Array = [["float", floats], ["RID", rids], ["Callable", callables], ["Object", objects], ["StringName", names]]
	var old_receipt := _first_receipt(original)
	var new_receipt := _first_receipt(candidate)
	var old_array: Array = old_receipt["source_definition_ids"]
	var new_array: Array = new_receipt["source_definition_ids"]
	for row: Array in cases:
		old_receipt["source_definition_ids"] = row[1]
		new_receipt["source_definition_ids"] = row[1]
		_measure_ready(original, candidate, n, "unsupported_empty_" + str(row[0]), 2, 2, (n - 1) * 2, n * 2)
		_expect(int(Candidate._fixture_read_metrics()["fallbacks"]) == 2, "unsupported empty " + str(row[0]) + " always uses original")
	old_receipt["source_definition_ids"] = old_array
	new_receipt["source_definition_ids"] = new_array
	_measure_ready(original, candidate, n, "unsupported_metadata_restored", 1, 0, n, n)

func _test_spoof(original: RefCounted, candidate: RefCounted, n: int) -> void:
	var invocations: Array[int] = [0]
	var always_true := func(_receipt: Dictionary) -> bool:
		invocations[0] += 1
		return true
	var always_false := func(_receipt: Dictionary) -> bool:
		invocations[0] += 1
		return false
	var cases: Array = [["always_true", always_true], ["always_false", always_false], ["empty", Callable()]]
	var old_receipt := _first_receipt(original)
	var new_receipt := _first_receipt(candidate)
	var old_reason: String = old_receipt["reason_code"]
	for row: Array in cases:
		candidate.set("_native_receipt_validation_memo", row[1])
		_measure_ready(original, candidate, n, "spoof_" + str(row[0]) + "_valid", 1, n, 0, n)
		var stored: Callable = candidate.get("_native_receipt_validation_memo")
		_expect(stored.is_valid(), "setter replaces " + str(row[0]) + " with authentic factory")
		_expect(stored.get_bound_arguments().is_empty(), "getter Callable bound arguments expose no stored records")
		_expect(stored.get_object() != candidate, "static factory Callable holds no Native owner")
		old_receipt["reason_code"] = "fixture.spoof.invalid.unsealed"
		new_receipt["reason_code"] = "fixture.spoof.invalid.unsealed"
		candidate.set("_native_receipt_validation_memo", row[1])
		Baseline._fixture_reset_metrics()
		Candidate._fixture_reset_metrics()
		var old_result := bool(original.call("is_ready"))
		var new_result := bool(candidate.call("is_ready"))
		_expect(not old_result and new_result == old_result, "setter ignores " + str(row[0]) + " for malformed receipt")
		_expect(int(Baseline._fixture_read_metrics()["receipt_calls"]) == 1 and int(Candidate._fixture_read_metrics()["receipt_calls"]) == 1, "spoof malformed runs original leaf")
		_expect(not bool((candidate.get("_native_receipt_validation_memo") as Callable).call(new_receipt)), "obtained factory Callable also rejects malformed receipt")
		_rows.append({"n": n, "label": "spoof_" + str(row[0]) + "_malformed", "baseline_metrics": Baseline._fixture_read_metrics(), "candidate_metrics": Candidate._fixture_read_metrics()})
		old_receipt["reason_code"] = old_reason
		new_receipt["reason_code"] = old_reason
	_expect(invocations[0] == 0, "Object.set never invokes incoming always_true/always_false code")
	_compare_dtos(original, candidate, "after spoof setters")

func _test_forced_collision(original: RefCounted, candidate: RefCounted, n: int) -> void:
	# Explicit fixture-only index forcing proves collision control flow.
	# It does not claim two naturally colliding Godot builtin integer hashes.
	var receipt_a := _first_receipt(original).duplicate(true)
	var receipt_b := receipt_a.duplicate(true)
	receipt_b["reason_code"] = "fixture.forced.collision.valid"
	receipt_b["receipt_fingerprint"] = Baseline._fingerprint_without(receipt_b, "receipt_fingerprint")
	_expect(var_to_bytes(receipt_a) != var_to_bytes(receipt_b), "forced collision has different complete typed bytes")
	_expect(Baseline._receipt_valid(receipt_a) and Baseline._receipt_valid(receipt_b), "forced collision both original leaf inputs valid")
	Candidate._fixture_set_force_collision(true)
	candidate.set("_native_receipt_validation_memo", Callable())
	var memo: Callable = candidate.get("_native_receipt_validation_memo")
	Candidate._fixture_reset_metrics()
	_expect(bool(memo.call(receipt_a)), "forced collision A cold")
	_expect(bool(memo.call(receipt_b)), "forced collision B revalidates original")
	_expect(bool(memo.call(receipt_a)), "forced collision retains A record and hits")
	var metrics := Candidate._fixture_read_metrics()
	_expect(int(metrics["receipt_calls"]) == 2 and int(metrics["hits"]) == 1, "forced collision original leaf twice then exact A hit")
	_expect(int(metrics["insertions"]) == 1 and int(metrics["max_records"]) == 1 and int(metrics["collisions"]) == 1, "forced collision B does not overwrite A")
	_rows.append({"n": n, "label": "forced_constant_index_collision_branch_UNIT", "candidate_metrics": metrics, "NOT_COVERED": "actual builtin integer-hash collision search"})
	Candidate._fixture_set_force_collision(false)
	candidate.set("_native_receipt_validation_memo", Callable())

func _test_derived(original: RefCounted, n: int) -> void:
	var derived: RefCounted = Derived.new()
	var restored: Dictionary = derived.call("apply_save_state", original.call("to_save_state"))
	_expect(bool(restored.get("applied", false)), "derived Native fixture imports full valid state")
	Candidate._fixture_reset_metrics()
	_expect(bool(derived.call("is_ready")), "derived Native original readiness")
	var metrics := Candidate._fixture_read_metrics()
	_expect(int(metrics["receipt_calls"]) == n and int(metrics["hits"]) == 0, "derived exact Script mismatch uses every original leaf")
	_rows.append({"n": n, "label": "derived_fallback", "candidate_metrics": metrics})

func _test_off_main(candidate: RefCounted, n: int) -> void:
	Candidate._fixture_reset_metrics()
	var worker := Thread.new()
	var started := worker.start(Callable(candidate, "is_ready"))
	_expect(started == OK, "off-main readiness worker starts")
	if started == OK:
		_expect(bool(worker.wait_to_finish()), "off-main original readiness")
		var metrics := Candidate._fixture_read_metrics()
		_expect(int(metrics["receipt_calls"]) == n and int(metrics["hits"]) == 0, "off-main context uses every original leaf")
		_rows.append({"n": n, "label": "off_main_fallback", "candidate_metrics": metrics})

func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)

