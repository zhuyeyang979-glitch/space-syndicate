extends SceneTree

const Native := preload("res://scripts/v076/simulation/v076_deterministic_kernel.gd")
const Baseline := preload("res://scripts/tests/fixtures/v076_kernel_empty_due_baseline.gd")
const Reducer := preload("res://scripts/v076/direct_action/v076_private_direct_action_reducer_v1.gd")
const Command := preload("res://scripts/v076/simulation/v076_authority_command_v1.gd")
const Codec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const ACCEPTED_KERNEL_SHA := [
	"CE8C0F3D140E06913C00A9B59B993FD53C91A14E74D1526CBB79A7FE8E30EFC0",
	"3215E2607B2AA6EECD4BCA2C242ADAFB963220C7E54EB3A804A71D0D23C7BC8E",
]

class DerivedKernel extends "res://scripts/v076/simulation/v076_deterministic_kernel.gd":
	var bridge_calls := 0
	func _can_reuse_empty_due_staging() -> bool:
		bridge_calls += 1
		return true

class OtherHandler extends RefCounted:
	func v076_domain_contract(domain_id: String) -> Dictionary:
		return {"schema_version": 1, "domain_id": domain_id, "stateless_handler": true,
			"deterministic": true, "replay_safe": true, "external_side_effects_allowed": false,
			"owns_presentation": false, "derived_only_command_types": []}
	func v076_apply_command(state: Dictionary, _command: Dictionary, rng: Variant) -> Dictionary:
		state["value"] = int(state.get("value", 0)) + rng.randi_range(1, 9)
		return {"accepted": true, "reason": "", "outcome": "COMMIT", "state": state,
			"receipt": {"value": state["value"]}, "derived_commands": []}

var checks := 0
var failures: Array[String] = []
var rows: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func _fresh(script: Script, typed_readonly: bool = false, other: bool = false) -> Node:
	var kernel: Node = script.new()
	root.add_child(kernel)
	_expect(bool(kernel.call("configure", 901626424).get("accepted", false)), "configure")
	var initial := Reducer.initial_state()
	if typed_readonly:
		var order: Array[String] = []
		var ledger: Dictionary[String, Dictionary] = {}
		order.make_read_only()
		ledger.make_read_only()
		initial["submission_order"] = order
		initial["submission_ledger"] = ledger
		initial.make_read_only()
	_expect(bool(kernel.call("register_domain", Reducer.DOMAIN_ID, initial, Reducer).get("accepted", false)), "native domain register")
	if other:
		_expect(bool(kernel.call("register_domain", "component.unknown", {"value": 0}, OtherHandler).get("accepted", false)), "unknown handler register")
	var domains: Array = [Reducer.DOMAIN_ID]
	if other:
		domains.append("component.unknown")
	domains.sort()
	_expect(bool(kernel.call("enable_world_time", "match.empty_due.component", domains).get("accepted", false)), "world-time profile")
	return kernel

func _same(left: Node, right: Node, label: String) -> void:
	_expect(var_to_bytes(left.call("capture_snapshot")) == var_to_bytes(right.call("capture_snapshot")), label + ":complete capture bytes")
	_expect(left.call("state_fingerprint") == right.call("state_fingerprint"), label + ":authority hash")
	_expect(var_to_bytes(left.call("execution_log")) == var_to_bytes(right.call("execution_log")), label + ":log/receipts bytes")
	_expect(var_to_bytes(left.call("derived_outbox")) == var_to_bytes(right.call("derived_outbox")), label + ":outbox bytes")
	_expect(var_to_bytes(left.call("tick_hashes")) == var_to_bytes(right.call("tick_hashes")), label + ":tick hashes bytes")

func _advance_pair(left: Node, right: Node, ticks: int, label: String) -> void:
	var a: Dictionary = left.call("advance_ticks", ticks) as Dictionary
	var b: Dictionary = right.call("advance_ticks", ticks) as Dictionary
	_expect(var_to_bytes(a) == var_to_bytes(b), label + ":advance return bytes")
	_expect(a.get("accepted") == true, label + ":accepted")
	_same(left, right, label)

func _component_intake(index: int, scheduled_tick: int) -> Dictionary:
	# Standalone reducer contract fixture; this does not claim an Owner-issued capability.
	var fingerprint: String = Codec.fingerprint({"component_fixture": index})
	var payload := {"schema_version": Reducer.ROOT_PAYLOAD_SCHEMA_VERSION,
		"submission_id": "component.empty.%d" % index, "action_kind": Reducer.ACTION_KIND_MONSTER_SKILL,
		"actor_id": "player.component", "submission_tick": scheduled_tick - 1,
		"dispatch_delay_ticks": 1, "request_fingerprint": fingerprint,
		"action_payload": {"authorized_bundle": {"actor_id": "player.component", "authorization_fingerprint": fingerprint},
			"authorization_fingerprint": fingerprint}}
	payload["payload_fingerprint"] = Codec.fingerprint(payload)
	var built: Dictionary = Command.build("component.intake.%d" % index, Reducer.DOMAIN_ID,
		Reducer.COMMAND_TYPE_INTAKE, "player.component", scheduled_tick, 1, index, payload)
	_expect(built.get("accepted") == true, "component intake command shape")
	return built.get("command", {}) as Dictionary

func _public_detached(kernel: Node, label: String) -> void:
	var before: String = kernel.call("state_fingerprint")
	var domain: Dictionary = kernel.call("domain_state", Reducer.DOMAIN_ID) as Dictionary
	domain["intake_count"] = 999999
	var capture: Dictionary = kernel.call("capture_snapshot") as Dictionary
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
	_expect(kernel.call("state_fingerprint") == before, label + ":public copies detached")

func _normal_pair(typed_readonly: bool) -> void:
	var left := _fresh(Baseline, typed_readonly)
	var right := _fresh(Native, typed_readonly)
	_same(left, right, "initial")
	_advance_pair(left, right, 3, "empty due")
	_expect(int(right.call("empty_due_stage_count")) == 3, "fast path actually selected")
	for i in range(12):
		var command := _component_intake(i, int(left.call("command_tick", Reducer.DOMAIN_ID)) + 2)
		_expect(var_to_bytes(left.call("submit_command", command)) == var_to_bytes(right.call("submit_command", command)), "same admitted root")
		var count_before: int = right.call("empty_due_stage_count")
		_advance_pair(left, right, 2, "empty then nonempty%d" % i)
		_expect(int(right.call("empty_due_stage_count")) == count_before + 1, "nonempty retains legacy staging%d" % i)
		_public_detached(left, "baseline")
		_public_detached(right, "candidate")
	var a: Dictionary = left.call("enter_world_phase", "match.empty_due.component", "batch.component", "maintenance") as Dictionary
	var b: Dictionary = right.call("enter_world_phase", "match.empty_due.component", "batch.component", "maintenance") as Dictionary
	_expect(var_to_bytes(a) == var_to_bytes(b), "same frozen phase")
	_advance_pair(left, right, 160, "frozen maintenance expiry")
	_advance_pair(left, right, 1, "expired phase remains blocked")
	var boundary: String = (a["phase"] as Dictionary)["boundary_id"]
	_expect(var_to_bytes(left.call("close_world_phase", boundary, "system_expiry")) == var_to_bytes(right.call("close_world_phase", boundary, "system_expiry")), "same expiry close")
	_advance_pair(left, right, 2, "resumed world ticks")
	var captured: Dictionary = right.call("capture_snapshot") as Dictionary
	var restored_left := _fresh(Baseline)
	var restored_right := _fresh(Native)
	_expect(restored_left.call("restore_snapshot", captured["snapshot"], captured["snapshot_sha256"]).get("accepted") == true, "baseline public restore")
	_expect(restored_right.call("restore_snapshot", captured["snapshot"], captured["snapshot_sha256"]).get("accepted") == true, "candidate public restore")
	_advance_pair(restored_left, restored_right, 2, "restored empty due")
	_public_detached(restored_left, "restored baseline")
	_public_detached(restored_right, "restored candidate")
	rows.append({"typed_readonly_input": typed_readonly, "selected_empty_ticks": right.call("empty_due_stage_count"),
		"execution_log_count": (right.call("execution_log") as Array).size(), "current_tick": right.call("current_tick")})
	left.free(); right.free(); restored_left.free(); restored_right.free()

func _negative_cases() -> void:
	var left := _fresh(Baseline, false, true)
	var right := _fresh(Native, false, true)
	_advance_pair(left, right, 2, "unknown handler fallback")
	_expect(int(right.call("empty_due_stage_count")) == 0, "unknown handler never enters fast path")
	left.free(); right.free()
	left = _fresh(Baseline)
	right = _fresh(DerivedKernel)
	_advance_pair(left, right, 2, "derived Kernel fallback")
	_expect(int(right.call("empty_due_stage_count")) == 0, "derived Kernel never enters fast path")
	_expect(int(right.get("bridge_calls")) == 0, "derived new guard override never dispatched")
	left.free(); right.free()
	left = _fresh(Baseline)
	right = _fresh(Native)
	var native_script: Script = Native
	var saved_source: String = native_script.source_code
	native_script.source_code = saved_source + "\n# component hot-source guard negative\n"
	_advance_pair(left, right, 2, "hot source fallback")
	_expect(int(right.call("empty_due_stage_count")) == 0, "hot source never enters fast path")
	native_script.source_code = saved_source
	_advance_pair(left, right, 1, "source restored")
	_expect(int(right.call("empty_due_stage_count")) == 1, "restored source fast path resumes")
	left.free(); right.free()

func _run() -> void:
	var native_script: Script = Native
	_expect(native_script.source_code.sha256_text().to_upper() in ACCEPTED_KERNEL_SHA, "exact staged candidate source")
	if failures.is_empty():
		_normal_pair(false)
		_normal_pair(true)
		_negative_cases()
	var report := {"schema": "V076KernelEmptyDuePublicParityV1", "status": "PASS" if failures.is_empty() else "FAIL",
		"checks": checks, "failures": failures, "component_fixture_only": true,
		"natural_main_performance_claimed": false, "rows": rows}
	var output_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--report="):
			output_path = arg.trim_prefix("--report=")
	if not output_path.is_empty():
		var file := FileAccess.open(output_path, FileAccess.WRITE)
		if file == null:
			push_error("component report write failed")
			quit(2)
			return
		file.store_string(JSON.stringify(report, "\t")); file.close()
	print("V076_KERNEL_EMPTY_DUE_PUBLIC_PARITY|" + JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)