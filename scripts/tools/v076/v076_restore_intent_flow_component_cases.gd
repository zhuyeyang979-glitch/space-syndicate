extends RefCounted
## SYNTHETIC_UNPUBLISHED_COMPONENT_FIXTURE_ONLY.
## Real CandidateFlow/Owner/Ruleset scripts, all outside the SceneTree.
## No Main, saved Bundle, Store, Kernel, lease, fake receipt, or world is created.
## Private fixture setup is explicit; it is not a restored-game acceptance proof.

const CandidateFlow := preload("res://scripts/v076/save/v076_native_economic_run_save_flow_candidate.gd")
const CandidateOwner := preload("res://scripts/v076/save/v076_native_economic_run_owner_candidate.gd")
const RulesetOwner := preload("res://scripts/v075_runtime/v075_ruleset_runtime_owner.gd")
const SCOPE := "SYNTHETIC_UNPUBLISHED_REAL_FLOW_COMPONENTS_NOT_COLD_RESTORE"
var _started := false
var _cases: Array[Dictionary] = []
var _checks: Array[Dictionary] = []
var _failures: Array[String] = []

func run_cases(host: Node) -> Dictionary:
	if _started:
		return {"schema": "V076RestoreIntentFlowComponentCasesV1", "scope": SCOPE,
			"cases": [], "checks": [], "failures": ["helper_reentry"], "evidence": {}}
	_started = true
	if not _expect(is_instance_valid(host) and host.is_inside_tree(), "component_host_has_normal_frame_source"):
		return _report()
	await _case_c0(host)
	_case_c5()
	_case_c6()
	return _report()

func _report() -> Dictionary:
	return {"schema": "V076RestoreIntentFlowComponentCasesV1", "scope": SCOPE,
		"cases": _cases.duplicate(true), "checks": _checks.duplicate(true),
		"failures": _failures.duplicate(), "evidence": {
			"synthetic_setup_private_field_writes": true,
			"all_instances_unpublished_outside_tree": true,
			"real_saved_state_imported": false, "Main_instantiated": false,
			"Store_or_Kernel_instantiated": false, "Kernel_lease_touched": false,
			"world_started": false, "fake_ACK_or_Tick": false,
			"candidate_restore_run_executed": false,
			"cold_restore_or_UI_duplicate_root_cause_proven": false,
			"C5_is_current_behavior_characterization_not_frozen_issuance_PASS": true}}

func _expect(passed: bool, label: String) -> bool:
	_checks.append({"check": label, "passed": passed})
	if not passed:
		_failures.append(label)
	return passed

func _state() -> Dictionary:
	# New synthetic values only. No existing profile, save, Bundle, or authority
	# snapshot supplies any value in this fixture.
	return {"schema": "V076NativeRunCandidateFlowStateV1",
		"intent_sequence": 9, "session_sequence": 0, "last_published_session_id": "",
		"new_game_publication_count": 0, "ruleset_activation_count": 0,
		"ruleset_published_activation_count": 0, "pending_elapsed_us": 1200,
		"decision_held_elapsed_us": 2300, "gated_pending_elapsed_us": 700,
		"projection_barrier_elapsed_us": 0, "save_held_elapsed_us": 70000,
		"save_held_gated_elapsed_us": 30000, "resume_multiplier": 1,
		"track_receipt_forward_count": 0, "last_track_receipt_id": "",
		"private_skill_issue_count": 0, "private_skill_submit_count": 0,
		"private_skill_owner_receipt_count": 0, "private_military_receipt_count": 0}

func _fixture() -> Dictionary:
	var flow: Node = CandidateFlow.new()
	var owner: Node = CandidateOwner.new()
	var rules: Node = RulesetOwner.new()
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	owner.process_mode = Node.PROCESS_MODE_DISABLED
	rules.process_mode = Node.PROCESS_MODE_DISABLED
	# These bindings belong only to new, unpublished component instances.
	# No production scene identity is spoofed; _ready never executes.
	flow.set("_runtime_owner", owner)
	flow.set("_ruleset_owner", rules)
	flow.set("_composition_ready", true)
	var events: Dictionary = {"pacing": [], "receipt": [], "save_ready": []}
	flow.connect("pacing_state_changed", func(row: Dictionary) -> void:
		(events["pacing"] as Array).append(row.duplicate(true)))
	flow.connect("receipt_ready", func(row: Dictionary) -> void:
		(events["receipt"] as Array).append(row.duplicate(true)))
	flow.connect("candidate_save_ready", func(row: Dictionary) -> void:
		(events["save_ready"] as Array).append(row.duplicate(true)))
	var initial_pause: Dictionary = flow.call("_set_playtest_pacing", 0) as Dictionary
	flow.call("_candidate_apply_flow_state", _state())
	flow.set("_candidate_save_paused", true)
	return {"flow": flow, "owner": owner, "rules": rules, "events": events,
		"initial_pause": initial_pause, "setup_event_counts": _event_counts(events)}

func _valid_fixture(fixture: Dictionary, label: String) -> bool:
	var flow: Node = fixture["flow"]
	var owner: Node = fixture["owner"]
	var rules: Node = fixture["rules"]
	return _expect(flow.get_script() == CandidateFlow and owner.get_script() == CandidateOwner
		and rules.get_script() == RulesetOwner and not flow.is_inside_tree()
		and not owner.is_inside_tree() and not rules.is_inside_tree()
		and flow.scene_file_path.is_empty() and owner.scene_file_path.is_empty()
		and flow.get("_v076_manual_macro_enabled") == false
		and flow.call("runtime_phase") == "idle"
		and (fixture["initial_pause"] as Dictionary).get("accepted") == true
		and var_to_bytes(flow.call("_candidate_flow_state")) == var_to_bytes(_state()),
		label + "_actual_scripts_outside_tree_synthetic_setup_exact")

func _capture(fixture: Dictionary) -> Dictionary:
	var flow: Node = fixture["flow"]
	var owner: Node = fixture["owner"]
	return {"flow_fields": (flow.call("_candidate_flow_state") as Dictionary).duplicate(true),
		"pause": (flow.call("candidate_pause_snapshot") as Dictionary).duplicate(true),
		"owner_pace": owner.call("playtest_pace_multiplier"),
		"owner_phase": owner.call("phase"),
		"ruleset": (fixture["rules"] as Node).call("identity_snapshot")}

func _event_counts(events: Dictionary) -> Array[int]:
	return [(events["pacing"] as Array).size(), (events["receipt"] as Array).size(),
		(events["save_ready"] as Array).size()]

func _dispose(fixture: Dictionary) -> void:
	(fixture["flow"] as Node).free()
	(fixture["owner"] as Node).free()
	(fixture["rules"] as Node).free()

func _case_c0(host: Node) -> void:
	var fixture: Dictionary = _fixture()
	var start: int = _failures.size()
	_valid_fixture(fixture, "C0")
	var before: Dictionary = _capture(fixture)
	var counts: Array[int] = _event_counts(fixture["events"])
	var frames: Array[Dictionary] = []
	for index in range(5):
		await host.get_tree().process_frame
		var observed: Dictionary = _capture(fixture)
		var exact: bool = var_to_bytes(before) == var_to_bytes(observed)
		var no_events: bool = counts == _event_counts(fixture["events"])
		_expect(exact and no_events, "C0_five_normal_host_frames_tree_outside_state_stable_%d" % index)
		frames.append({"frame": index, "full_component_bytes_equal": exact, "no_events": no_events})
	_cases.append({"case": "C0_REAL_CANDIDATE_FLOW_SYNTHETIC_PAUSED_NO_UI",
		"case_kind": "SYNTHETIC_NEGATIVE_CONTROL", "passed": _failures.size() == start,
		"before": before, "frames": frames,
		"limitation": "Host frames occurred; Flow/Owner were tree-outside and never processed. Not a restored world, UI, Kernel or cold proof."})
	_dispose(fixture)

func _case_c5() -> void:
	var start: int = _failures.size()
	var rows: Array[Dictionary] = []
	for guard: String in ["staging", "poisoned", "save_requested"]:
		var fixture: Dictionary = _fixture()
		_valid_fixture(fixture, "C5_" + guard)
		var flow: Node = fixture["flow"]
		var flag: String = {"staging": "_candidate_restore_staging",
			"poisoned": "_candidate_restore_poisoned",
			"save_requested": "_candidate_save_requested"}[guard]
		var reason: String = {"staging": "candidate_same_run_restore_in_progress",
			"poisoned": "candidate_restore_failed_requires_fresh_scene",
			"save_requested": "candidate_save_waiting_for_safe_boundary"}[guard]
		flow.set(flag, true) # Explicit synthetic guard setup, never a live save.
		var before: Dictionary = _capture(fixture)
		var counts: Array[int] = _event_counts(fixture["events"])
		var intent: Dictionary = flow.call("issue_intent", "ui.pacing.set", {"multiplier": 1}) as Dictionary
		var issued: Dictionary = _capture(fixture)
		var returned: Dictionary = flow.call("submit_intent", intent) as Dictionary
		var after: Dictionary = _capture(fixture)
		var direct: Dictionary = {"schema": "V075ApplicationIntentV1",
			"intent_id": "component.prebuilt." + guard, "intent_kind": "ui.pacing.set",
			"ruleset_id": "v0.7.5", "parameters": {"multiplier": 1}}
		var direct_returned: Dictionary = flow.call("submit_intent", direct) as Dictionary
		var direct_after: Dictionary = _capture(fixture)
		var expected: Dictionary = before.duplicate(true)
		(expected["flow_fields"] as Dictionary)["intent_sequence"] = 10
		_expect(var_to_bytes(issued) == var_to_bytes(expected), "C5_" + guard + "_issue_allocates_exactly_one_sequence_before_guard")
		_expect(returned.get("accepted") == false and returned.get("reason_code") == reason
			and returned.get("intent_id") == intent.get("intent_id")
			and var_to_bytes(issued) == var_to_bytes(after), "C5_" + guard + "_submit_rejects_without_further_persisted_component_change")
		_expect(direct_returned.get("accepted") == false and direct_returned.get("reason_code") == reason
			and var_to_bytes(after) == var_to_bytes(direct_after), "C5_" + guard + "_prebuilt_submit_does_not_allocate_sequence")
		var final_counts: Array[int] = _event_counts(fixture["events"])
		_expect(final_counts[0] == counts[0] and final_counts[2] == counts[2]
			and final_counts[1] - counts[1] == (0 if guard == "staging" else 2),
			"C5_" + guard + "_actual_rejection_publication_counts")
		rows.append({"guard": guard, "sequence_before": 9,
			"sequence_after_issue": (issued["flow_fields"] as Dictionary)["intent_sequence"],
			"sequence_after_rejected_submit": (after["flow_fields"] as Dictionary)["intent_sequence"],
			"intent": intent, "returned": returned, "prebuilt_returned": direct_returned,
			"persisted_component_after_issue": issued, "events": fixture["events"],
			"issuance_is_frozen": false, "observation_kind": "CURRENT_BEHAVIOR_CHARACTERIZATION"})
		_dispose(fixture)
	_cases.append({"case": "C5_REAL_CANDIDATE_FLOW_ISSUE_THEN_GUARD_CHARACTERIZATION",
		"case_kind": "CHARACTERIZATION_NOT_PRODUCT_FIX_PASS", "passed": _failures.size() == start,
		"product_issuance_frozen_claimed": false, "rows": rows})

func _case_c6() -> void:
	var start: int = _failures.size()
	var fixture: Dictionary = _fixture()
	_valid_fixture(fixture, "C6")
	var flow: Node = fixture["flow"]
	var before: Dictionary = _capture(fixture)
	var counts: Array[int] = _event_counts(fixture["events"])
	var first: Dictionary = flow.call("issue_intent", "ui.pacing.set", {"multiplier": 1}) as Dictionary
	var first_result: Dictionary = flow.call("submit_intent", first) as Dictionary
	var after_first: Dictionary = _capture(fixture)
	var second: Dictionary = flow.call("issue_intent", "ui.pacing.set", {"multiplier": 1}) as Dictionary
	var second_result: Dictionary = flow.call("submit_intent", second) as Dictionary
	var after_second: Dictionary = _capture(fixture)
	var expected_first: Dictionary = (before["flow_fields"] as Dictionary).duplicate(true)
	expected_first["intent_sequence"] = 10
	expected_first["pending_elapsed_us"] = 71200
	expected_first["gated_pending_elapsed_us"] = 30700
	expected_first["save_held_elapsed_us"] = 0
	expected_first["save_held_gated_elapsed_us"] = 0
	var expected_second: Dictionary = expected_first.duplicate(true)
	expected_second["intent_sequence"] = 11
	_expect(first_result.get("accepted") == true and first_result.get("reason_code") == "playtest_pace_applied"
		and first_result.get("intent_id") == first.get("intent_id")
		and after_first["owner_pace"] == 1 and (after_first["pause"] as Dictionary).get("save_paused") == false
		and var_to_bytes(after_first["flow_fields"]) == var_to_bytes(expected_first),
		"C6_actual_public_submit_real_Owner_transfers_nonzero_credit_once")
	_expect(second_result.get("accepted") == true and second_result.get("intent_id") == second.get("intent_id")
		and after_second["owner_pace"] == 1
		and var_to_bytes(after_second["flow_fields"]) == var_to_bytes(expected_second)
		and var_to_bytes(after_first["pause"]) == var_to_bytes(after_second["pause"]),
		"C6_repeat_positive_intent_allocates_sequence_without_second_credit_release")
	_expect((before["pause"] as Dictionary)["total_earned_elapsed_us"] == (after_first["pause"] as Dictionary)["total_earned_elapsed_us"]
		and (after_first["pause"] as Dictionary)["total_earned_elapsed_us"] == (after_second["pause"] as Dictionary)["total_earned_elapsed_us"],
		"C6_total_component_elapsed_credit_conserved")
	var final_counts: Array[int] = _event_counts(fixture["events"])
	_expect(final_counts[0] - counts[0] == 2 and final_counts[1] - counts[1] == 2
		and final_counts[2] == counts[2], "C6_two_real_pace_receipts_no_save_ready")
	_cases.append({"case": "C6_REAL_CANDIDATE_FLOW_REAL_OWNER_CREDIT_ONCE",
		"case_kind": "SYNTHETIC_REAL_COMPONENT_PUBLIC_API", "passed": _failures.size() == start,
		"before": before, "after_first": after_first, "after_repeat": after_second,
		"inputs": [first, second], "actual_returns": [first_result, second_result],
		"events": fixture["events"],
		"limitation": "Actual Flow and Owner pace setter on unpublished idle components; no initialized Kernel, world, real save, restored UI or cold acceptance is proved."})
	_dispose(fixture)
