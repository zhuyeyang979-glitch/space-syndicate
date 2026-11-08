extends RefCounted

# Current V075 contracts are distinct from the preserved V06 aggregate and Save candidate.
const Driver := preload("res://tests/support/v075_current_production_session_driver.gd")
const RulesetFocused := preload("res://tests/v075_ruleset_runtime_owner_test.gd")
const Atomic := preload("res://tests/support/v075_atomic_runtime_test_suite.gd")
const Flow := preload("res://scripts/v075_runtime/v075_application_flow.gd")
const Ruleset := preload("res://scripts/v075_runtime/v075_ruleset_runtime_owner.gd")
const ATOMIC_CASES := [
	"application_flow_atomic_activation",
	"application_flow_signal_after_commit",
	"application_flow_sync_reentry",
	"application_flow_activation_failure_rollback",
]

static func run(tree: SceneTree) -> Dictionary:
	var state: Dictionary = {"checks": 0, "failures": [], "cases": [], "persistence_receipts": []}
	var coverage: Dictionary = {
		"ruleset_focused": "NOT_RUN", "current_main_startup": "NOT_RUN",
		"new_game_only_persistence_rejection": "NOT_RUN",
		"legacy_v06_aggregate": "NOT_RUN", "unmapped_legacy_verify_functions": "NOT_RUN",
		"positive_disk_save": "NOT_RUN", "cold_process_restore": "NOT_RUN",
	}
	for case_id in ATOMIC_CASES:
		coverage[str(case_id)] = "NOT_RUN"
	var focused: Dictionary = RulesetFocused.run_focused()
	var focused_case: Dictionary = {
		"status": "PASS" if focused.get("success") == true else "FAIL",
		"checks": int(focused.get("total", 0)),
		"failures": (focused.get("failures", []) as Array).duplicate(true),
		"native_result": focused,
	}
	_record(state, "ruleset_focused", focused_case)
	coverage["ruleset_focused"] = focused_case["status"]
	# Every selected existing case executes; a stale fixture remains a real FAIL.
	for case_id in ATOMIC_CASES:
		var result: Dictionary = Atomic.run_case(tree, str(case_id))
		_record(state, str(case_id), result)
		coverage[str(case_id)] = result.get("status", "FAIL")
	if not (state["failures"] as Array).is_empty():
		return _finish(state, coverage)
	var session: Dictionary = await Driver.start(tree)
	var startup: Dictionary = _public_driver_result(session)
	_record(state, "current_main_startup", startup)
	coverage["current_main_startup"] = startup.get("status", "FAIL")
	if session.get("status") != "PASS":
		return await _close_and_finish(tree, state, coverage, session)
	var flow: Flow = session.get("flow") as Flow
	var ruleset: Ruleset = session.get("ruleset") as Ruleset
	_expect(state, is_instance_valid(flow) and flow.get_script() == Flow,
		"actual Main exposes the current typed Flow")
	_expect(state, is_instance_valid(ruleset) and ruleset.get_script() == Ruleset,
		"actual Main exposes the current typed Ruleset owner")
	if not is_instance_valid(flow) or not is_instance_valid(ruleset) \
			or flow.get_script() != Flow or ruleset.get_script() != Ruleset:
		return await _close_and_finish(tree, state, coverage, session)
	_expect(state, flow.get_node_or_null("V075RulesetRuntimeOwner") == ruleset,
		"persistence assertions use the owner actually bound under this Flow")
	var identity_before: Dictionary = ruleset.identity_snapshot().duplicate(true)
	var failure_count_before: int = (state["failures"] as Array).size()
	_expect(state, identity_before.get("ruleset_id") == "v0.7.5"
		and identity_before.get("new_game_only") == true
		and identity_before.get("save_enabled") == false
		and identity_before.get("continue_enabled") == false,
		"live current Ruleset explicitly advertises NewGameOnly Save/Continue disabled")
	for spec in [
		{"kind": "persistence.save", "reason": "v075_sample_save_disabled", "operation": "save", "counter": "save_request_count", "other": "load_request_count"},
		{"kind": "persistence.continue", "reason": "v075_sample_continue_disabled", "operation": "load", "counter": "load_request_count", "other": "save_request_count"},
	]:
		var kind: String = str(spec["kind"])
		var before_wait: Dictionary = await Driver.wait_committed(tree, session)
		_record(state, kind + ".before_publication_drain", before_wait)
		if before_wait.get("status") != "PASS":
			break
		var before: Dictionary = ruleset.debug_snapshot().duplicate(true)
		var intent: Dictionary = flow.issue_intent(kind)
		var returned: Dictionary = flow.submit_intent(intent).duplicate(true)
		(state["persistence_receipts"] as Array).append(returned)
		var after_wait: Dictionary = await Driver.wait_committed(tree, session)
		_record(state, kind + ".after_publication_drain", after_wait)
		_expect(state, returned.get("schema") == "V075ApplicationReceiptV1"
			and returned.get("ruleset_id") == "v0.7.5"
			and returned.get("intent_id") == intent.get("intent_id")
			and returned.get("intent_kind") == kind
			and returned.get("request_id") == intent.get("intent_id")
			and returned.get("operation") == spec["operation"]
			and returned.get("accepted") == false
			and returned.get("reason_code") == spec["reason"],
			kind + " receives its exact current disabled rejection")
		_expect(state, typeof(returned.get("file_access_count")) == TYPE_INT
			and returned["file_access_count"] == 0
			and typeof(returned.get("production_save_slot_write_count")) == TYPE_INT
			and returned["production_save_slot_write_count"] == 0,
			kind + " reports zero persistence file access and zero production Save-slot writes")
		var after: Dictionary = ruleset.debug_snapshot()
		var counter: String = str(spec["counter"])
		var other: String = str(spec["other"])
		_expect(state, typeof(before.get(counter)) == TYPE_INT
			and typeof(after.get(counter)) == TYPE_INT
			and int(after[counter]) == int(before[counter]) + 1
			and typeof(before.get(other)) == TYPE_INT
			and typeof(after.get(other)) == TYPE_INT
			and after[other] == before[other],
			kind + " reaches this bound Ruleset exactly once")
		_expect(state, ruleset.identity_snapshot() == identity_before,
			kind + " leaves committed Ruleset identity unchanged")
		_expect(state, _zero_authority_counters(after),
			kind + " adds no Save authority, dual write, RNG owner, or Ruleset gameplay mutation")
		var matches: Array = []
		var observations: Dictionary = session.get("observations", {}) as Dictionary
		var receipts: Array = observations.get("receipts", []) as Array
		for receipt_value in receipts:
			if receipt_value is Dictionary and (receipt_value as Dictionary).get("intent_id") == intent.get("intent_id"):
				matches.append(receipt_value)
		_expect(state, matches.size() == 1,
			kind + " publishes exactly one matching receipt_ready event")
		if matches.size() == 1:
			_expect(state, matches[0] == returned,
				kind + " publishes the complete unmodified returned rejection")
		if after_wait.get("status") != "PASS":
			break
	var persistence_count: int = (state["persistence_receipts"] as Array).size()
	_expect(state, persistence_count == 2, "both current disabled persistence intents executed")
	coverage["new_game_only_persistence_rejection"] = "PASS" if (
		(state["failures"] as Array).size() == failure_count_before
	) else "FAIL"
	return await _close_and_finish(tree, state, coverage, session)

static func _close_and_finish(tree: SceneTree, state: Dictionary, coverage: Dictionary, session: Dictionary) -> Dictionary:
	var cleanup: Dictionary = await Driver.dispose(tree, session)
	_record(state, "current_main_teardown", cleanup)
	return _finish(state, coverage)

static func _zero_authority_counters(snapshot: Dictionary) -> bool:
	for field in ["v074_save_apply_count", "v074_save_write_count", "v06_save_apply_count", "v06_save_write_count", "production_save_slot_write_count", "save_dual_write_count", "gameplay_mutation_count", "save_owner_count", "rng_owner_count"]:
		if typeof(snapshot.get(field)) != TYPE_INT or snapshot[field] != 0:
			return false
	return true

static func _public_driver_result(result: Dictionary) -> Dictionary:
	return {
		"status": result.get("status", "FAIL"), "checks": int(result.get("checks", 0)),
		"failures": (result.get("failures", []) as Array).duplicate(true),
		"start_receipt": (result.get("start_receipt", {}) as Dictionary).duplicate(true),
		"observations": (result.get("observations", {}) as Dictionary).duplicate(true),
	}

static func _record(state: Dictionary, case_id: String, result: Dictionary) -> void:
	state["checks"] = int(state["checks"]) + int(result.get("checks", 0))
	(state["cases"] as Array).append({"case_id": case_id, "result": result.duplicate(true)})
	var failures: Array = result.get("failures", []) as Array
	for failure in failures:
		(state["failures"] as Array).append(case_id + ": " + str(failure))
	if result.get("status") != "PASS" and failures.is_empty():
		(state["failures"] as Array).append(case_id + ": non-PASS result without failure detail")

static func _expect(state: Dictionary, condition: bool, label: String) -> void:
	state["checks"] = int(state["checks"]) + 1
	if not condition:
		(state["failures"] as Array).append(label)

static func _finish(state: Dictionary, coverage: Dictionary) -> Dictionary:
	var failures: Array = state["failures"] as Array
	return {
		"schema": "CurrentV075SmokeV1", "status": "PASS" if failures.is_empty() else "FAIL",
		"checks": int(state["checks"]), "failure_count": failures.size(),
		"failures": failures.duplicate(true), "coverage": coverage.duplicate(true),
		"cases": (state["cases"] as Array).duplicate(true),
		"persistence_receipts": (state["persistence_receipts"] as Array).duplicate(true),
		"human_green": false, "visual_acceptance": false, "natural_full_loop": false,
		"positive_disk_restore_claimed": false,
	}
