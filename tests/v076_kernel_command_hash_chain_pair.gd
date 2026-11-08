extends SceneTree

const Native := preload("res://scripts/v076/simulation/v076_deterministic_kernel.gd")
const Baseline := preload("res://scripts/tests/fixtures/v076_kernel_canonical_fingerprint_baseline_3215.gd")
const Reducer := preload("res://scripts/v076/direct_action/v076_private_direct_action_reducer_v1.gd")
const Command := preload("res://scripts/v076/simulation/v076_authority_command_v1.gd")
const Codec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const EXPECTED_KERNEL_SHA := "4EDF2B638198DCFB642E85F33CE0E5358BCD9A2A30B05DDBC77CACFF4A92E639"
const EXPECTED_BASELINE_SHA := "BE7F7CB9F18C65BB9ECE2CE1C35131C4D023A00392B8DD3AF0057F41C8326D65"

class DerivedKernel extends "res://scripts/v076/simulation/v076_deterministic_kernel.gd":
	func _v076_success_validator_source_qualified() -> bool:
		bridge_calls += 1
		return true
	var bridge_calls: int = 0
	func _v076_command_hash_chain_eligible(_rngs: Dictionary, _time: Dictionary) -> bool:
		bridge_calls += 1
		return true
	func _can_reuse_empty_due_staging() -> bool:
		bridge_calls += 1
		return true
	func _v076_empty_due_canonical_fingerprint() -> String:
		bridge_calls += 1
		return "malicious_new_bridge"

class OtherHandler extends RefCounted:
	func v076_domain_contract(domain_id: String) -> Dictionary:
		return {"schema_version": 1, "domain_id": domain_id, "stateless_handler": true,
			"deterministic": true, "replay_safe": true, "external_side_effects_allowed": false,
			"owns_presentation": false, "derived_only_command_types": []}
	func v076_apply_command(state: Dictionary, _command: Dictionary, rng: Variant) -> Dictionary:
		state["value"] = int(state.get("value", 0)) + rng.randi_range(1, 9)
		return {"accepted": true, "reason": "", "outcome": "COMMIT", "state": state,
			"receipt": {"value": state["value"]}, "derived_commands": []}

var checks: int = 0
var failures: Array[String] = []
var rows: Array[Dictionary] = []
var canonical_steps: int = 0
var largest_canonical_bytes: int = 0

func _expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func _fresh(script: Script, world: bool = true, typed_readonly: bool = false, unknown: bool = false, edge: bool = false) -> Node:
	var kernel: Node = script.new()
	root.add_child(kernel)
	_expect(bool(kernel.call("configure", 901626424).get("accepted", false)), "configure")
	var initial: Dictionary = Reducer.initial_state()
	if typed_readonly:
		var order: Array[String] = []
		var ledger: Dictionary[String, Dictionary] = {}
		order.make_read_only()
		ledger.make_read_only()
		initial["submission_order"] = order
		initial["submission_ledger"] = ledger
		initial.make_read_only()
	if edge:
		initial["component_canonical_edge"] = {"unicode": "中文" + String.chr(0x2028) + String.chr(0x2029), "quoted": "a\"b\\c\n\t",
			"ints": [0, Codec.MAX_SAFE_INTEGER, -Codec.MAX_SAFE_INTEGER], "empty_list": [],
			"empty_dict": {}, "nil_value": null, "flags": [true, false]}
	_expect(bool(kernel.call("register_domain", Reducer.DOMAIN_ID, initial, Reducer).get("accepted", false)), "native domain register")
	if unknown:
		_expect(bool(kernel.call("register_domain", "component.unknown", {"value": 0}, OtherHandler).get("accepted", false)), "unknown domain register")
	if world:
		var domains: Array = [Reducer.DOMAIN_ID]
		if unknown:
			domains.append("component.unknown")
		domains.sort()
		_expect(bool(kernel.call("enable_world_time", "match.canonical.component", domains).get("accepted", false)), "world-time profile")
	return kernel

func _same(left: Node, right: Node, label: String, just_committed: bool = false, valid_expected: bool = true, full_capture: bool = false) -> void:
	var lprojection: Dictionary = left.call("_authority_projection") as Dictionary
	var rprojection: Dictionary = right.call("_authority_projection") as Dictionary
	var lcanon: Dictionary = Codec.serialize(lprojection)
	var rcanon: Dictionary = Codec.serialize(rprojection)
	_expect(bool(lcanon["valid"]) == valid_expected and bool(rcanon["valid"]) == valid_expected, label + ":canonical validity")
	_expect(str(lcanon["serialized"]) == str(rcanon["serialized"]), label + ":entire canonical string")
	_expect(str(lcanon["sha256"]) == str(rcanon["sha256"]), label + ":authority SHA")
	canonical_steps += 1
	largest_canonical_bytes = maxi(largest_canonical_bytes, str(lcanon["serialized"]).to_utf8_buffer().size())
	var cache: Dictionary = right.get("_v076_empty_due_canonical_cache") as Dictionary
	if not cache.is_empty():
		_expect(str(right.call("_v076_empty_due_canonical_text")) == str(lcanon["serialized"]), label + ":cached full canonical string")
	var lh: Array = left.call("tick_hashes") as Array
	var rh: Array = right.call("tick_hashes") as Array
	_expect(var_to_bytes(lh) == var_to_bytes(rh), label + ":complete tick hashes")
	_expect(var_to_bytes(left.call("execution_log")) == var_to_bytes(right.call("execution_log")), label + ":complete receipts/log")
	_expect(var_to_bytes(left.call("derived_outbox")) == var_to_bytes(right.call("derived_outbox")), label + ":complete derived outbox")
	if just_committed and not lh.is_empty():
		_expect(str((lh.back() as Dictionary)["state_sha256"]) == str(lcanon["sha256"]), label + ":baseline committed hash matches original codec")
		_expect(str((rh.back() as Dictionary)["state_sha256"]) == str(rcanon["sha256"]), label + ":candidate committed hash matches original codec")
	if full_capture:
		_expect(var_to_bytes(left.call("capture_snapshot")) == var_to_bytes(right.call("capture_snapshot")), label + ":complete capture/RNG VAR bytes")
		_expect(str(left.call("state_fingerprint")) == str(right.call("state_fingerprint")), label + ":unchanged public state_fingerprint")

func _advance_pair(left: Node, right: Node, count: int, label: String, valid_expected: bool = true) -> void:
	for index in range(count):
		OS.set_environment("V076_KERNEL_COMMAND_HASH_CHAIN_REUSE", "0")
		var a: Dictionary = left.call("advance_ticks", 1) as Dictionary
		OS.set_environment("V076_KERNEL_COMMAND_HASH_CHAIN_REUSE", "1")
		var b: Dictionary = right.call("advance_ticks", 1) as Dictionary
		_expect(var_to_bytes(a) == var_to_bytes(b), label + ":advance return")
		_expect(bool(a.get("accepted", false)), label + ":advance accepted")
		_same(left, right, label + ":step%d" % index, int(a.get("advanced_tick_count", 0)) == 1, valid_expected)

func _component_intake(index: int, scheduled_tick: int) -> Dictionary:
	# Standalone reducer contract; never claim an Owner-issued authorization.
	var fingerprint: String = Codec.fingerprint({"component_fixture": index})
	var payload: Dictionary = {"schema_version": Reducer.ROOT_PAYLOAD_SCHEMA_VERSION,
		"submission_id": "component.canonical.%d" % index, "action_kind": Reducer.ACTION_KIND_MONSTER_SKILL,
		"actor_id": "player.component", "submission_tick": scheduled_tick - 1,
		"dispatch_delay_ticks": 1, "request_fingerprint": fingerprint,
		"action_payload": {"authorized_bundle": {"actor_id": "player.component", "authorization_fingerprint": fingerprint},
			"authorization_fingerprint": fingerprint}}
	payload["payload_fingerprint"] = Codec.fingerprint(payload)
	var built: Dictionary = Command.build("component.intake.%d" % index, Reducer.DOMAIN_ID,
		Reducer.COMMAND_TYPE_INTAKE, "player.component", scheduled_tick, 1, index, payload)
	_expect(bool(built.get("accepted", false)), "component root shape")
	return built.get("command", {}) as Dictionary

func _submit_pair(left: Node, right: Node, command: Dictionary, label: String, accepted: bool = true) -> void:
	var a: Dictionary = left.call("submit_command", command) as Dictionary
	var b: Dictionary = right.call("submit_command", command) as Dictionary
	_expect(var_to_bytes(a) == var_to_bytes(b), label + ":submit return")
	_expect(bool(a.get("accepted", false)) == accepted, label + ":submit expected result")
	_same(left, right, label)
	_expect((right.get("_v076_empty_due_canonical_cache") as Dictionary).is_empty(), label + ":cache invalidated")

func _phase_pair(left: Node, right: Node, batch: String, kind: String) -> Dictionary:
	var a: Dictionary = left.call("enter_world_phase", "match.canonical.component", batch, kind) as Dictionary
	var b: Dictionary = right.call("enter_world_phase", "match.canonical.component", batch, kind) as Dictionary
	_expect(var_to_bytes(a) == var_to_bytes(b) and bool(a.get("accepted", false)), "phase enter")
	_same(left, right, "phase enter " + batch)
	return a.get("phase", {}) as Dictionary

func _close_pair(left: Node, right: Node, boundary: String, reason: String, accepted: bool = true) -> void:
	var a: Dictionary = left.call("close_world_phase", boundary, reason) as Dictionary
	var b: Dictionary = right.call("close_world_phase", boundary, reason) as Dictionary
	_expect(var_to_bytes(a) == var_to_bytes(b) and bool(a.get("accepted", false)) == accepted, "phase close result")
	_same(left, right, "phase close " + reason)

func _public_detached(kernel: Node) -> void:
	var before: String = kernel.call("state_fingerprint")
	var domain: Dictionary = kernel.call("domain_state", Reducer.DOMAIN_ID) as Dictionary
	domain["intake_count"] = 999999
	var capture: Dictionary = kernel.call("capture_snapshot") as Dictionary
	if bool(capture.get("accepted", false)):
		(capture["snapshot"] as Dictionary)["current_tick"] = 999999
	var log: Array = kernel.call("execution_log") as Array
	if not log.is_empty():
		(log[0] as Dictionary)["authority_sequence"] = 999999
	var hashes: Array = kernel.call("tick_hashes") as Array
	if not hashes.is_empty():
		(hashes[0] as Dictionary)["tick"] = 999999
	var roots: Array = kernel.call("root_commands") as Array
	if not roots.is_empty():
		(roots[0] as Dictionary)["command_id"] = "changed.external.copy"
	var outbox: Array = kernel.call("derived_outbox") as Array
	outbox.append({"external_copy": true})
	_expect(str(kernel.call("state_fingerprint")) == before, "supported public copies detached")

func _protocol_cases(typed: bool) -> void:
	var left: Node = _fresh(Baseline, true, typed)
	var right: Node = _fresh(Native, true, typed)
	_same(left, right, "initial", false, true, true)
	_advance_pair(left, right, 3, "initial empty")
	_submit_pair(left, right, {}, "reject malformed root", false)
	_advance_pair(left, right, 1, "after rejected root")
	var command: Dictionary = _component_intake(1000, int(left.call("command_tick", Reducer.DOMAIN_ID)) + 1)
	_submit_pair(left, right, command, "admit root")
	_advance_pair(left, right, 2, "root then empty")
	_submit_pair(left, right, command, "duplicate root")
	_advance_pair(left, right, 1, "after duplicate root")
	var phase: Dictionary = _phase_pair(left, right, "component.resolve", "resolving")
	_advance_pair(left, right, 3, "frozen resolving")
	_close_pair(left, right, str(phase["boundary_id"]), "resolved")
	_advance_pair(left, right, 1, "after resolving")
	phase = _phase_pair(left, right, "component.maintenance", "maintenance")
	_advance_pair(left, right, 160, "maintenance through expiry")
	_advance_pair(left, right, 1, "expired maintenance blocked")
	_close_pair(left, right, "not-a-boundary", "system_expiry", false)
	_close_pair(left, right, str(phase["boundary_id"]), "manual_complete", false)
	_close_pair(left, right, str(phase["boundary_id"]), "system_expiry")
	_advance_pair(left, right, 2, "after expiry close")
	_public_detached(left); _public_detached(right)
	var capture: Dictionary = left.call("capture_snapshot") as Dictionary
	_expect(bool(capture.get("accepted", false)), "capture for restore")
	var a: Dictionary = left.call("restore_snapshot", capture["snapshot"], "0".repeat(64)) as Dictionary
	var b: Dictionary = right.call("restore_snapshot", capture["snapshot"], "0".repeat(64)) as Dictionary
	_expect(var_to_bytes(a) == var_to_bytes(b) and not bool(a.get("accepted", true)), "reject mismatched restore")
	_same(left, right, "restore mismatch leaves authority", false, true, true)
	_advance_pair(left, right, 1, "restore reject cold fill")
	a = left.call("restore_snapshot", capture["snapshot"], capture["snapshot_sha256"]) as Dictionary
	b = right.call("restore_snapshot", capture["snapshot"], capture["snapshot_sha256"]) as Dictionary
	_expect(var_to_bytes(a) == var_to_bytes(b) and bool(a.get("accepted", false)), "valid public restore")
	_expect((right.get("_v076_empty_due_canonical_cache") as Dictionary).is_empty(), "valid restore cache cold")
	_same(left, right, "restored complete authority", false, true, true)
	_advance_pair(left, right, 2, "restored empty")
	var metrics: Dictionary = right.call("empty_due_canonical_cache_metrics") as Dictionary
	_expect(int(metrics["hit_count"]) > 100 and int(metrics["fill_count"]) > 1 and int(metrics["fallback_count"]) == 0, "protocol canonical cache actually selected")
	rows.append({"case": "protocol", "typed_readonly": typed, "cache_metrics": metrics})
	left.free(); right.free()

func _schema_without_world() -> void:
	var left: Node = _fresh(Baseline, false, false, false, true)
	var right: Node = _fresh(Native, false, false, false, true)
	_advance_pair(left, right, 3, "schema without world with encoding edge values")
	_same(left, right, "schema2 full capture", false, true, true)
	var metrics: Dictionary = right.call("empty_due_canonical_cache_metrics") as Dictionary
	_expect(int(metrics["fill_count"]) == 1 and int(metrics["hit_count"]) == 2 and int(metrics["fallback_count"]) == 0, "schema2 canonical selected")
	rows.append({"case": "no_world", "cache_metrics": metrics})
	left.free(); right.free()

func _negative_cases() -> void:
	var left: Node = _fresh(Baseline, true, false, true)
	var right: Node = _fresh(Native, true, false, true)
	_advance_pair(left, right, 2, "unknown handler fallback")
	_expect(int(right.call("empty_due_canonical_cache_metrics")["fill_count"]) == 0, "unknown never enters new fingerprint")
	left.free(); right.free()
	left = _fresh(Baseline)
	right = _fresh(DerivedKernel)
	_advance_pair(left, right, 2, "derived fallback")
	_expect(int(right.get("bridge_calls")) == 0, "derived new guard/fingerprint bridge never dispatched")
	left.free(); right.free()
	left = _fresh(Baseline)
	right = _fresh(Native)
	_advance_pair(left, right, 2, "warm before hot source")
	var native_script: Script = Native
	var original_source: String = native_script.source_code
	native_script.source_code = original_source + "\n# hot source canonical negative\n"
	_advance_pair(left, right, 2, "hot source original fallback")
	_expect((right.get("_v076_empty_due_canonical_cache") as Dictionary).is_empty(), "hot source clears cached text")
	native_script.source_code = original_source
	_advance_pair(left, right, 2, "restored source")
	_expect(int(right.call("empty_due_canonical_cache_metrics")["fill_count"]) == 2, "source restore revalidates full string")
	left.free(); right.free()

func _policy_case() -> void:
	var left: Node = _fresh(Baseline)
	var right: Node = _fresh(Native)
	_advance_pair(left, right, 2, "policy positive")
	_expect(bool(right.call("_v076_empty_due_codec_policy_matches")), "exact current policy")
	var codec_object: RefCounted = Codec.new()
	var actual_policy: Variant = codec_object.get("FORBIDDEN_PRESENTATION_KEYS")
	var policy: Dictionary = Codec.FORBIDDEN_PRESENTATION_KEYS
	_expect(actual_policy is Dictionary and actual_policy == policy, "policy inspected actual Object.get")
	if policy.is_read_only():
		rows.append({"case": "policy", "actual_read_only": true,
			"mutable_negative_executed": false, "reason": "Actual native policy cannot be mutated through exposed Dictionary API; positive exact policy and hot source tested."})
	else:
		var saved: Dictionary = policy.duplicate(true)
		policy["intake"] = true
		_expect(Codec.FORBIDDEN_PRESENTATION_KEYS.has("intake") and (codec_object.get("FORBIDDEN_PRESENTATION_KEYS") as Dictionary).has("intake"), "actual mutable policy changed")
		_expect(not bool(right.call("_v076_empty_due_codec_policy_matches")), "changed actual policy rejected")
		_advance_pair(left, right, 1, "changed policy original invalid authority", false)
		_expect(int(right.call("empty_due_canonical_cache_metrics")["fallback_count"]) == 1, "changed policy takes original validator")
		policy.assign(saved)
		_expect(Codec.FORBIDDEN_PRESENTATION_KEYS == saved and bool(right.call("_v076_empty_due_codec_policy_matches")), "actual policy restored")
		_advance_pair(left, right, 2, "restored policy")
		rows.append({"case": "policy", "actual_read_only": false, "mutable_negative_executed": true})
	codec_object = null
	left.free(); right.free()

func _late_pair() -> void:
	var left: Node = _fresh(Baseline)
	var right: Node = _fresh(Native)
	var before_left: Dictionary = {}
	var before_right: Dictionary = {}
	var boundary: String = ""
	for index in range(2000):
		if index == 1744:
			before_left = left.call("tick_primitive_performance_snapshot") as Dictionary
			before_right = right.call("tick_primitive_performance_snapshot") as Dictionary
		if index % 20 == 0:
			_submit_pair(left, right, _component_intake(index + 1, int(left.call("command_tick", Reducer.DOMAIN_ID)) + 1), "late root %d" % index)
		if index % 200 == 50:
			var phase: Dictionary = _phase_pair(left, right, "late.resolve.%d" % index, "resolving")
			boundary = str(phase["boundary_id"])
		elif index % 200 == 51:
			_close_pair(left, right, boundary, "resolved")
		_advance_pair(left, right, 1, "late tick %d" % index)
	_same(left, right, "late complete capture", true, true, true)
	var after_left: Dictionary = left.call("tick_primitive_performance_snapshot") as Dictionary
	var after_right: Dictionary = right.call("tick_primitive_performance_snapshot") as Dictionary
	var lrow: Dictionary = after_left["tick_state_fingerprint"] as Dictionary
	var rrow: Dictionary = after_right["tick_state_fingerprint"] as Dictionary
	var lt: int = int(lrow["total_usec"]) - int((before_left["tick_state_fingerprint"] as Dictionary)["total_usec"])
	var rt: int = int(rrow["total_usec"]) - int((before_right["tick_state_fingerprint"] as Dictionary)["total_usec"])
	var metrics: Dictionary = right.call("empty_due_canonical_cache_metrics") as Dictionary
	_expect(int(left.call("current_tick")) == 2000 and int(right.call("current_tick")) == 2000, "late exactly 2000 committed ticks")
	_expect(int(metrics["hit_count"]) > 1500 and int(metrics["fallback_count"]) == 0, "late cache selected and full-string gates all passed")
	rows.append({"case": "late_2000_tick_component", "seed": 901626424,
		"root_count": (left.call("root_commands") as Array).size(),
		"input_history_count": ((left.call("_authority_projection") as Dictionary)["world_time"]["input_history"] as Array).size(),
		"final_256_tick_fingerprint_baseline_usec": lt, "final_256_tick_fingerprint_candidate_usec": rt,
		"baseline_total_primitive": after_left, "candidate_total_primitive": after_right,
		"cache_metrics": metrics, "whole_advance_roi_claimed": false,
		"baseline_fixture_native_staging_eligible": false,
		"natural_main_same_config": false, "owner_issued_bundle": false})
	left.free(); right.free()

func _initialize() -> void:
	call_deferred("_run_chain")


func _run_chain() -> void:
	var previous: String = OS.get_environment("V076_KERNEL_COMMAND_HASH_CHAIN_REUSE")
	_expect((Native as Script).source_code.sha256_text().to_upper() == EXPECTED_KERNEL_SHA, "actual current source")
	for variant: int in range(3):
		var left := _fresh(Native, true, variant == 1, false, variant == 2)
		var right := _fresh(Native, true, variant == 1, false, variant == 2)
		for index: int in range(4):
			_submit_pair(left, right, _component_intake(1000 + variant * 10 + index, 1), "same-tick intact input")
		_advance_pair(left, right, 3, "four real native commands")
		_same(left, right, "full snapshot and RNG", true, true, true)
		_expect(int(left.get("_v076_command_hash_chain_reuse_count")) == 0, "OFF no chain hits")
		_expect(int(right.get("_v076_command_hash_chain_reuse_count")) == 3, "actual native ON n-1 chain hits")
		left.free()
		right.free()
	var left := _fresh(Native, true, false, true)
	var right := _fresh(Native, true, false, true)
	var unknown := Command.build("component.unknown.root", "component.unknown", "add", "player.component", 1, 1, 1, {}).get("command", {}) as Dictionary
	_submit_pair(left, right, unknown, "actual unknown handler command")
	_submit_pair(left, right, _component_intake(1100, 1), "unknown closed registry")
	_advance_pair(left, right, 1, "unknown executes with full fallback")
	_same(left, right, "unknown full snapshot", true, true, true)
	_expect(int(right.get("_v076_command_hash_chain_reuse_count")) == 0, "unknown handler uses no chain")
	left.free()
	right.free()
	left = _fresh(DerivedKernel)
	right = _fresh(DerivedKernel)
	for index: int in range(2):
		_submit_pair(left, right, _component_intake(1200 + index, 1), "derived intake")
	_advance_pair(left, right, 1, "derived exact old callback order")
	_expect(int(right.get("bridge_calls")) == 0 and int(right.get("_v076_command_hash_chain_reuse_count")) == 0, "derived eligibility override cannot bypass outer native gate")
	left.free()
	right.free()
	# Native final hash still runs after the diagnostic row write. This deliberately
	# aliased internal fixture is not a valid normal save/replay and not Main proof.
	var kernel := _fresh(Native)
	OS.set_environment("V076_KERNEL_COMMAND_HASH_CHAIN_REUSE", "1")
	for index: int in range(2):
		_expect(kernel.call("submit_command", _component_intake(1300 + index, 1)).get("accepted") == true, "alias due intake")
	var future := _component_intake(1400, 10)
	var alias_row := {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0}
	var payload: Dictionary = future.payload
	(payload.action_payload.authorized_bundle as Dictionary)["timing_alias"] = alias_row
	payload.erase("payload_fingerprint")
	payload["payload_fingerprint"] = Codec.fingerprint(payload)
	future = Command.build("component.alias.future", Reducer.DOMAIN_ID, Reducer.COMMAND_TYPE_INTAKE, "player.component", 10, 1, 1400, payload).get("command", {}) as Dictionary
	_expect(kernel.call("submit_command", future).get("accepted") == true, "future native command admitted")
	var owned_pending: Array = kernel.get("_pending_commands") as Array
	var owned_future: Dictionary = owned_pending.back()
	var owned_row: Dictionary = owned_future.payload.action_payload.authorized_bundle.timing_alias
	(kernel.get("_v076_tick_primitive_performance") as Dictionary)["commands_and_actions"] = owned_row
	_expect(kernel.call("advance_ticks", 1).get("accepted") == true, "alias diagnostic tick")
	var tick_hashes: Array = kernel.call("tick_hashes") as Array
	var events: Array = kernel.call("execution_log") as Array
	_expect(str(tick_hashes.back().state_sha256) == str(kernel.call("state_fingerprint")), "final complete hash observes authoritative aliased tail write")
	_expect(str(events.back().after_state_sha256) != str(tick_hashes.back().state_sha256), "event hash must not replace final hash across alias boundary")
	kernel.free()
	OS.set_environment("V076_KERNEL_COMMAND_HASH_CHAIN_REUSE", previous)
	for failure: String in failures:
		push_error("V076_KERNEL_COMMAND_HASH_CHAIN_PAIR|FAIL|" + failure)
	print("V076_KERNEL_COMMAND_HASH_CHAIN_PAIR|%s|checks=%d|failures=%d" % ["PASS" if failures.is_empty() else "FAIL", checks, failures.size()])
	quit(0 if failures.is_empty() else 1)