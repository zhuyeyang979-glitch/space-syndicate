extends SceneTree
# E-only source. Run only after an authorized four-file candidate stage/parse.
const Kernel := preload("res://tests/fixtures/v076_pending_kernel_candidate.gd")
const Command := preload("res://scripts/v076/simulation/v076_authority_command_v1.gd")

class CounterDomain extends RefCounted:
	func v076_domain_contract(domain_id: String) -> Dictionary:
		return {"schema_version": 1, "domain_id": domain_id, "stateless_handler": true,
			"deterministic": true, "replay_safe": true, "external_side_effects_allowed": false,
			"owns_presentation": false, "derived_only_command_types": []}
	func v076_apply_command(state: Dictionary, command: Dictionary, rng: Variant) -> Dictionary:
		state["value"] = int(state.get("value", 0)) + rng.randi_range(1, 9)
		return {"accepted": true, "reason": "", "outcome": "COMMIT", "state": state,
			"receipt": {"value": state["value"]}, "derived_commands": []}

class Consumer extends Node:
	var kernel: Node
	var mode := "ack"
	var calls := 0
	var pending_steps := 2
	var nonce := 0
	var rows: Array[Dictionary] = []
	func on_tick(tick: int) -> void:
		calls += 1
		var callback := Callable(self, "on_tick")
		if mode == "missing":
			return
		if mode == "early_ack":
			rows.append(kernel.call("acknowledge_committed_tick", callback, tick))
			rows.append(kernel.call("acknowledge_committed_tick", callback, tick))
			return
		if mode == "nested":
			rows.append(kernel.call("advance_ticks", 1))
			rows.append(kernel.call("resume_pending_tick_consumer", callback, tick, nonce))
			rows.append(kernel.call("capture_snapshot"))
		if mode in ["pending", "pending_then_ack", "nested"] and calls <= pending_steps:
			var pending: Dictionary = kernel.call("pend_committed_tick_consumer", callback, tick)
			rows.append(pending)
			nonce = int(pending.get("pending_nonce", 0))
			if mode == "pending_then_ack":
				rows.append(kernel.call("acknowledge_committed_tick", callback, tick))
			return
		rows.append(kernel.call("acknowledge_committed_tick", callback, tick))

var failures: Array[String] = []
var checks := 0
func _init() -> void:
	call_deferred("run")
func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
func make_pair(mode: String, steps: int = 2) -> Dictionary:
	var kernel := Kernel.new()
	var consumer := Consumer.new()
	root.add_child(kernel)
	root.add_child(consumer)
	consumer.kernel = kernel
	consumer.mode = mode
	consumer.pending_steps = steps
	expect(bool(kernel.configure(900626424).get("accepted", false)), "configured")
	expect(bool(kernel.register_domain("pending.proof", {"value": 0}, CounterDomain).get("accepted", false)), "counter domain")
	expect(bool(kernel.enable_world_time("match.pending.proof", ["pending.proof"]).get("accepted", false)), "world time")
	kernel.tick_committed.connect(consumer.on_tick)
	expect(bool(kernel.require_tick_consumer_ack(consumer.on_tick).get("accepted", false)), "unique synchronous bound consumer")
	return {"kernel": kernel, "consumer": consumer}
func finish_pair(pair: Dictionary) -> void:
	(pair["consumer"] as Node).queue_free()
	(pair["kernel"] as Node).queue_free()
func run() -> void:
	var missing := make_pair("missing")
	var m := missing["kernel"] as Node
	expect(not bool((m.call("advance_ticks", 1) as Dictionary).get("accepted", true)), "legacy missing ACK still halts")
	expect(str((m.call("debug_snapshot") as Dictionary).get("tick_consumer_failure", "")) == "tick_consumer_ack_missing", "legacy exact missing ACK reason")
	finish_pair(missing)
	var forbidden := make_pair("pending")
	var f := forbidden["kernel"] as Node
	expect(not bool((f.call("advance_ticks", 1) as Dictionary).get("accepted", true)), "synchronous API cannot opt into pending")
	finish_pair(forbidden)
	var twice := make_pair("early_ack")
	var e := twice["kernel"] as Node
	var ec := twice["consumer"] as Consumer
	expect(bool((e.call("advance_ticks", 1) as Dictionary).get("accepted", false)), "one synchronous ACK accepted")
	expect(not bool(ec.rows.back().get("accepted", true)), "duplicate ACK rejects")
	finish_pair(twice)
	var snapshots: Array[Dictionary] = []
	for step_count in [1, 3]:
		var pair := make_pair("pending_then_ack", step_count)
		var k := pair["kernel"] as Node
		var c := pair["consumer"] as Consumer
		var callback := Callable(c, "on_tick")
		var before: Dictionary = k.call("capture_snapshot")
		var first: Dictionary = k.call("advance_elapsed_us_with_pending_consumer", 50000, callback)
		expect(bool(first.get("accepted", false)) and bool(first.get("consumer_pending", false)), "explicit pending accepted")
		expect(int(k.call("current_tick")) == 1 and c.calls == 1, "only first tick starts")
		expect(not bool(c.rows.back().get("accepted", true)), "ACK after declaring PENDING rejects")
		var current_nonce := c.nonce
		var authority: String = str(k.call("state_fingerprint"))
		expect(not bool((k.call("advance_elapsed_us", 50000) as Dictionary).get("accepted", true)), "no elapsed advance while pending")
		expect(not bool((k.call("advance_ticks", 1) as Dictionary).get("accepted", true)), "no next tick while pending")
		expect(not bool((k.call("capture_snapshot") as Dictionary).get("accepted", true)), "no mid-consumer checkpoint")
		expect(not bool((k.call("build_replay_recipe") as Dictionary).get("accepted", true)), "no mid-consumer replay")
		expect(not bool((k.call("restore_snapshot", before.get("snapshot", {}), before.get("snapshot_sha256", "")) as Dictionary).get("accepted", true)), "no load during pending")
		expect(not bool((k.call("submit_command", {}) as Dictionary).get("accepted", true)), "external command rejects before parsing")
		expect(not bool((k.call("resume_pending_tick_consumer", callback, 2, current_nonce) as Dictionary).get("accepted", true)), "wrong tick rejects")
		expect(not bool((k.call("resume_pending_tick_consumer", callback, 1, current_nonce+1) as Dictionary).get("accepted", true)), "wrong nonce rejects")
		expect(not bool((k.call("resume_pending_tick_consumer", Callable(self, "run"), 1, current_nonce) as Dictionary).get("accepted", true)), "wrong consumer rejects")
		expect(str(k.call("state_fingerprint")) == authority and c.calls == 1, "all rejected operations preserve authority and continuation cursor")
		while bool((k.call("pending_tick_consumer_snapshot", callback) as Dictionary).get("consumer_pending", false)):
			var last_nonce := c.nonce
			var resumed: Dictionary = k.call("resume_pending_tick_consumer", callback, 1, last_nonce)
			expect(bool(resumed.get("accepted", false)) and int(k.call("current_tick")) == 1, "resume does not advance Tick")
			if bool(resumed.get("consumer_pending", false)):
				expect(not bool((k.call("resume_pending_tick_consumer", callback, 1, last_nonce) as Dictionary).get("accepted", true)), "used continuation lease rejects")
		expect(c.calls == step_count+1, "one final ACK after planned steps")
		expect(not bool((k.call("resume_pending_tick_consumer", callback, 1, c.nonce) as Dictionary).get("accepted", true)), "completed duplicate resume rejects")
		var captured: Dictionary = k.call("capture_snapshot")
		expect(bool(captured.get("accepted", false)), "complete consumer checkpoint succeeds")
		snapshots.append(captured.get("snapshot", {}) as Dictionary)
		finish_pair(pair)
	expect(JSON.stringify(snapshots[0], "", true) == JSON.stringify(snapshots[1], "", true), "different continuation schedules have byte-equal complete Kernel snapshot")
	var nested := make_pair("nested", 1)
	var n := nested["kernel"] as Node
	var nc := nested["consumer"] as Consumer
	expect(bool((n.call("advance_elapsed_us_with_pending_consumer", 50000, nc.on_tick) as Dictionary).get("accepted", false)), "nested fixture enters pending")
	expect(not bool(nc.rows[0].get("accepted", true)) and not bool(nc.rows[1].get("accepted", true)) and not bool(nc.rows[2].get("accepted", true)), "nested advance/resume/checkpoint all reject inside live callback")
	expect(bool((n.call("resume_pending_tick_consumer", nc.on_tick, 1, nc.nonce) as Dictionary).get("accepted", false)), "nested fixture can finish")
	finish_pair(nested)
	print("V076_PENDING_TICK_CONSUMER_REVIEW_TEST|status=%s|checks=%d|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
