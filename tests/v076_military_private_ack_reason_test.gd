extends SceneTree

# Actual Flow publisher component only. No native combat, authority or visual acceptance.
const Flow := preload("res://scripts/v075_runtime/v075_application_flow.gd")
const Feedback := preload("res://scripts/ui/v076/v076_player_action_feedback.gd")

var _checks := 0
var _failures: Array[String] = []
var _observed: Array[Dictionary] = []


func _init() -> void:
	call_deferred("_run")


func _expect(value: bool, message: String) -> void:
	_checks += 1
	if not value:
		_failures.append(message)


func _run() -> void:
	# Flow stays outside the tree: the production _ready setup never runs.
	var flow := Flow.new()
	flow.owner_private_receipt_ready.connect(func(receipt: Dictionary) -> void:
		_observed.append(receipt.duplicate(true))
	)
	var cases: Array[Dictionary] = [
		{"label": "real_intake_missing_outer_reason", "result": {"accepted": true, "sink_receipt": {"accepted": true, "reason_code": "military_dispatch_ordered", "private_card": "hidden.fixture.card"}, "settlement_fingerprint": "a".repeat(64), "root_authority_sequence": 19}, "reason": "military_dispatch_ordered"},
		{"label": "real_intake_empty_outer_reasons", "result": {"accepted": true, "reason_code": "", "reason": "", "sink_receipt": {"accepted": true, "reason_code": "military_dispatch_ordered"}}, "reason": "military_dispatch_ordered"},
		{"label": "real_withdrawal_empty_reason", "result": {"accepted": true, "reason": "", "withdrawn": true, "damage_settlement": {"hidden_target": "hidden.fixture.target", "damage": 123}, "receipt_fingerprint": "b".repeat(64)}, "reason": "military_withdrawal_completed"},
		{"label": "withdrawn_wins_over_old_dispatch_sink", "result": {"accepted": true, "withdrawn": true, "sink_receipt": {"accepted": true, "reason_code": "military_dispatch_ordered"}}, "reason": "military_withdrawal_completed"},
		{"label": "unknown_accepted_missing_reason", "result": {"accepted": true}, "reason": ""},
		{"label": "false_does_not_inherit_success_evidence", "result": {"accepted": false, "withdrawn": true, "sink_receipt": {"accepted": true, "reason_code": "military_dispatch_ordered"}}, "reason": "v076_production_military_action_rejected"},
		{"label": "known_failure_in_outer_reason", "result": {"accepted": false, "reason_code": "", "reason": "available_unreserved_assets_insufficient"}, "reason": "available_unreserved_assets_insufficient"},
		{"label": "unknown_nonempty_outer_code_preserved", "result": {"accepted": true, "reason_code": "future_private_ack_code", "withdrawn": true, "sink_receipt": {"accepted": true, "reason_code": "military_dispatch_ordered"}}, "reason": "future_private_ack_code"},
		{"label": "outer_reason_precedes_nested_success", "result": {"accepted": true, "reason": "future_private_ack_reason", "sink_receipt": {"accepted": true, "reason_code": "military_dispatch_ordered"}}, "reason": "future_private_ack_reason"},
		{"label": "canonical_top_dispatch_preserved", "result": {"accepted": true, "reason_code": "military_dispatch_ordered"}, "reason": "military_dispatch_ordered"},
		{"label": "malformed_sink_not_cast_or_flattened", "result": {"accepted": true, "sink_receipt": ["hidden.fixture.card"]}, "reason": ""},
		{"label": "unknown_sink_reason_not_exposed", "result": {"accepted": true, "sink_receipt": {"accepted": true, "reason_code": "private_target_hidden.fixture.target"}}, "reason": ""},
		{"label": "sink_rejection_cannot_become_dispatch", "result": {"accepted": true, "sink_receipt": {"accepted": false, "reason_code": "military_dispatch_ordered"}}, "reason": ""},
		{"label": "truthy_withdrawn_string_is_not_completion", "result": {"accepted": true, "withdrawn": "true"}, "reason": ""},
		{"label": "nonempty_failure_code_stays_canonical", "result": {"accepted": false, "reason_code": "future_private_rejection_code", "reason": "available_unreserved_assets_insufficient"}, "reason": "future_private_rejection_code"},
	]
	var private_keys: Array = ["schema", "accepted", "reason_code", "event_kind", "receipt_scope", "request_status", "owner_player_id", "receipt_id", "ruleset_id"]
	private_keys.sort()
	var redacted_keys: Array = ["schema", "accepted", "receipt_scope", "ruleset_id"]
	redacted_keys.sort()
	var observer_before: Variant = flow.get("_v076_projection_observer_timing_depth")
	for index in range(cases.size()):
		var case := cases[index]
		var label := str(case.get("label"))
		var result := case.get("result") as Dictionary
		var source_before := JSON.stringify(result)
		var accepted := bool(result.get("accepted", false))
		var receipt_id := "ack.fixture.%d" % index
		var published := flow.call("_publish_owner_private_military_receipt", receipt_id, "player.fixture.owner", result) as Dictionary
		_expect(bool(published.get("accepted", false)) == accepted and str(published.get("reason_code")) == str(case.get("reason")), label + ": acceptance and authored reason")
		_expect(str(published.get("receipt_id")) == receipt_id and str(published.get("owner_player_id")) == "player.fixture.owner" and str(published.get("schema")) == Flow.V076_PRODUCTION_MILITARY_RECEIPT_SCHEMA and str(published.get("ruleset_id")) == Flow.RULESET_ID, label + ": original identity and schema fields")
		_expect(str(published.get("event_kind")) == ("military_direct_action_acknowledged" if accepted else "military_direct_action_rejected") and str(published.get("request_status")) == ("accepted" if accepted else "rejected"), label + ": original acknowledgement and status fields")
		var keys := published.keys()
		keys.sort()
		_expect(keys == private_keys and _observed.size() == index + 1 and _observed[index] == published, label + ": owner-only DTO key boundary and one original signal")
		var redacted := flow.get("_last_receipt") as Dictionary
		var actual_redacted_keys := redacted.keys()
		actual_redacted_keys.sort()
		_expect(actual_redacted_keys == redacted_keys and bool(redacted.get("accepted", false)) == accepted and str(redacted.get("receipt_scope")) == "owner_private_redacted", label + ": generic receipt remains redacted")
		_expect(JSON.stringify(result) == source_before and flow.get("_v076_projection_observer_timing_depth") == observer_before, label + ": original nested native/signature input and observer are untouched")
		var message := Feedback.text_for_reason(str(published.get("reason_code", "")), accepted)
		_expect(not message.contains("hidden.fixture") and not message.contains("future_private") and not message.contains("v076_"), label + ": player text exposes neither enum nor private detail")
		if str(case.get("reason")) == "military_dispatch_ordered":
			_expect(message == "军队已派遣，等待攻击结果。" and not message.contains("已命中"), label + ": dispatch ACK does not infer damage")
		elif str(case.get("reason")) == "military_withdrawal_completed":
			_expect(message == "军队已完成撤退。" and not message.contains("伤害"), label + ": withdrawal ACK does not infer native damage values")
		elif accepted:
			_expect(message == "操作已受理。", label + ": unknown accepted ACK stays generic without inventing success evidence")
	_expect(int(flow.get("_v076_private_military_receipt_count")) == cases.size(), "original observer count advances exactly once per publisher call")
	flow.free()
	print(JSON.stringify({"status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks, "failures": _failures, "test_kind": "military_private_ack_publisher_component", "natural_gameplay": false, "native_damage_proven": false, "visual_acceptance": false, "performance_acceptance": false}))
	quit(0 if _failures.is_empty() else 1)
