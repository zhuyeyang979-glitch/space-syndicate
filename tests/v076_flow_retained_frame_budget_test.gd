extends SceneTree
# Component proof using the real Kernel and inherited production Flow driver.
# Heavy callbacks below are intentional 10ms fixtures, NOT natural combat timing.
const Flow := preload("res://scripts/v075_runtime/v075_application_flow.gd")
const OriginalFlow := preload("res://tests/fixtures/v075_application_flow_retained_reference.gd")
const Kernel := preload("res://scripts/v076/simulation/v076_deterministic_kernel.gd")
const AuthorityCommand := preload("res://scripts/v076/simulation/v076_authority_command_v1.gd")
const Composition := preload("res://scenes/runtime/V075RuntimeComposition.tscn")
const DOMAIN_ID := "budget.proof"
const MATCH_ID := "match.budget.proof"
const HEAVY_CALLBACK_USEC := 10_000


class CounterDomain extends RefCounted:
	func v076_domain_contract(domain_id: String) -> Dictionary:
		return {"schema_version": 1, "domain_id": domain_id,
			"stateless_handler": true, "deterministic": true, "replay_safe": true,
			"external_side_effects_allowed": false, "owns_presentation": false,
			"derived_only_command_types": []}

	func v076_apply_command(state: Dictionary, command: Dictionary, rng: Variant) -> Dictionary:
		var maximum := int((command["payload"] as Dictionary)["maximum"])
		state["value"] = int(state["value"]) + rng.randi_range(1, maximum)
		return {"accepted": true, "reason": "", "outcome": "COMMIT",
			"state": state, "receipt": {"value": state["value"]}, "derived_commands": []}


class OwnerProbe extends Node:
	var current_phase := "submission"
	var decision_required := false
	var decision_reads := 0
	var multipliers: Array = []

	func phase() -> String:
		return current_phase

	func human_decision_snapshot() -> Dictionary:
		decision_reads += 1
		return {"match_started": true, "phase": current_phase,
			"decision_required": decision_required,
			"terminal": current_phase in ["settled", "failed"],
			"reason_code": "fixture_decision" if decision_required else "no_human_decision"}

	func set_playtest_pace_multiplier(multiplier: int) -> Dictionary:
		multipliers.append(multiplier)
		return {"accepted": true, "reason_code": "fixture_pace_applied"}


class FlowProbe extends Flow:
	func _ready() -> void:
		pass


class OriginalFlowProbe extends OriginalFlow:
	func _ready() -> void:
		pass


class TickSink extends Node:
	var flow: Node
	var kernel: Node
	var owner_probe: OwnerProbe
	var ticks: Array = []
	var acknowledgements: Array = []
	var decision_ticks: Array = []
	var decision_publication_us := 0
	var heavy_usec := 0
	var terminal_tick := -1

	func on_tick(tick: int) -> void:
		var started := Time.get_ticks_usec()
		ticks.append(tick)
		if tick in decision_ticks:
			owner_probe.decision_required = true
			# This is the same synchronous Flow callback path that can stop FF
			# before advance_elapsed_us returns to its caller.
			if decision_publication_us > 0:
				(flow.get("_v076_projection_fifo") as Array).append({"kind": "pacing"})
				flow.set("_v076_projection_barrier_elapsed_us", decision_publication_us)
				flow.call("_finish_v076_projection_event")
			else:
				flow.call("_publish_pacing_state_if_decision_changed")
		if tick == terminal_tick:
			owner_probe.current_phase = "settled"
			flow.call("_on_final_settlement_committed", {"fixture_terminal_tick": tick})
		var deadline := Time.get_ticks_usec() + heavy_usec
		while Time.get_ticks_usec() < deadline:
			pass
		var ack: Dictionary = kernel.call("acknowledge_committed_tick", Callable(self, "on_tick"), tick)
		acknowledgements.append(ack)
		flow.call("_record_combat_frame_performance", "tick_callback", Time.get_ticks_usec() - started)


var _checks := 0
var _failures: Array[String] = []
var _observations: Dictionary = {}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_grouping_and_budget()
	_test_partial_and_pause()
	_test_fast_forward_human_gate()
	_test_unlocked_submission_holds_earlier_input()
	_test_blocked_consumer_time_ownership()
	_test_terminal_and_fault()
	_test_world_freeze_keeps_committed_ticks()
	await _test_actual_eight_player_composition()
	print("V076_FLOW_RETAINED_FRAME_BUDGET_OBSERVATION|" + JSON.stringify(_observations))
	print("V076_FLOW_RETAINED_FRAME_BUDGET_TEST|status=%s|passed=%d|total=%d|failures=%s" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks,
		JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)


func _check(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(label)


func _new_fixture(original: bool, heavy_usec: int = 0) -> Dictionary:
	var flow: Node = OriginalFlowProbe.new() if original else FlowProbe.new()
	var kernel: Node = Kernel.new()
	var owner_probe := OwnerProbe.new()
	var sink := TickSink.new()
	flow.add_child(kernel)
	flow.add_child(owner_probe)
	flow.add_child(sink)
	flow.set("_runtime_owner", owner_probe)
	flow.set("_v076_kernel", kernel)
	flow.set("_v076_production_required", true)
	flow.set("_v076_production_ready", true)
	flow.set("_v076_monster_production_ready", true)
	flow.set("_composition_ready", true)
	sink.flow = flow
	sink.kernel = kernel
	sink.owner_probe = owner_probe
	sink.heavy_usec = heavy_usec
	_check(bool((kernel.call("configure", 7607) as Dictionary).get("accepted", false)), "fixture real Kernel configured")
	_check(bool((kernel.call("register_domain", DOMAIN_ID, {"value": 0}, CounterDomain) as Dictionary).get("accepted", false)), "fixture real stateless domain registered")
	_check(bool((kernel.call("enable_world_time", MATCH_ID, [DOMAIN_ID]) as Dictionary).get("accepted", false)), "fixture real world-time configured")
	var callback := Callable(sink, "on_tick")
	kernel.connect("tick_committed", callback)
	_check(bool((kernel.call("require_tick_consumer_ack", callback) as Dictionary).get("accepted", false)), "fixture exactly one synchronous ack consumer bound")
	for tick in range(1, 9):
		var built: Dictionary = AuthorityCommand.build("budget.command.%02d" % tick,
			DOMAIN_ID, "draw_add", "player.local", tick, 1, tick, {"maximum": 9})
		_check(bool(built.get("accepted", false)), "fixture command%d envelope accepted" % tick)
		_check(bool((kernel.call("submit_command", built.get("command", {})) as Dictionary).get("accepted", false)), "fixture command%d submitted" % tick)
	return {"flow": flow, "kernel": kernel, "owner": owner_probe, "sink": sink}


func _input(flow: Node, delta: float) -> int:
	var started := Time.get_ticks_usec()
	flow.call("_process", delta)
	return Time.get_ticks_usec() - started


func _retained(flow: Node) -> Dictionary:
	return flow.call("retained_elapsed_snapshot") as Dictionary


func _drain(flow: Node, limit: int = 32) -> Array:
	var durations: Array = []
	for _index in range(limit):
		if int(_retained(flow).get("pending_elapsed_us", -1)) <= 0:
			break
		durations.append(_input(flow, 0.0))
	_check(int(_retained(flow).get("pending_elapsed_us", -1)) == 0, "all retained pending input drains within bounded renders")
	return durations


func _ack_exact(sink: TickSink, expected_ticks: Array, label: String) -> void:
	_check(sink.ticks == expected_ticks, label + " monotonic exact-once callback order")
	_check(sink.acknowledgements.size() == expected_ticks.size(), label + " one acknowledgement per committed tick")
	for ack_variant in sink.acknowledgements:
		_check(bool((ack_variant as Dictionary).get("accepted", false)), label + " exact current callback acknowledgement accepted")


func _paired_authority(original: Node, candidate: Node, label: String) -> void:
	var original_capture := original.call("capture_snapshot") as Dictionary
	var candidate_capture := candidate.call("capture_snapshot") as Dictionary
	_check(bool(original_capture.get("accepted", false)) and bool(candidate_capture.get("accepted", false)), label + " both captures at committed boundary")
	_check(var_to_bytes(original_capture.get("snapshot", {})) == var_to_bytes(candidate_capture.get("snapshot", {})), label + " complete authority snapshot bytes unchanged")
	_check(original.call("state_fingerprint") == candidate.call("state_fingerprint"), label + " state fingerprint unchanged")
	_check(original.call("execution_log") == candidate.call("execution_log"), label + " command order/receipts unchanged")
	var original_snapshot := original_capture.get("snapshot", {}) as Dictionary
	var candidate_snapshot := candidate_capture.get("snapshot", {}) as Dictionary
	_check(original_snapshot.get("domain_rng", {}) == candidate_snapshot.get("domain_rng", {}), label + " RNG state and draw cursor unchanged")
	_check(original_snapshot.get("next_authority_sequence", -1) == candidate_snapshot.get("next_authority_sequence", -2), label + " authority sequence unchanged")


func _test_grouping_and_budget() -> void:
	var original := _new_fixture(true, HEAVY_CALLBACK_USEC)
	var candidate := _new_fixture(false, HEAVY_CALLBACK_USEC)
	var original_flow := original["flow"] as Node
	var candidate_flow := candidate["flow"] as Node
	var original_duration := _input(original_flow, 0.2)
	var first_duration := _input(candidate_flow, 0.2)
	_check(int((candidate["kernel"] as Node).call("current_tick")) == 1, "heavy first boundary yields after one complete committed tick")
	_check(int(_retained(candidate_flow)["pending_elapsed_us"]) == 150_000, "heavy render retains exact unsubmitted150ms")
	_check(int(_retained(candidate_flow)["render_budget_yield_count"]) == 1, "soft budget yield recorded outside authority")
	var drains := _drain(candidate_flow)
	_ack_exact(candidate["sink"] as TickSink, [1, 2, 3, 4], "grouped candidate")
	_ack_exact(original["sink"] as TickSink, [1, 2, 3, 4], "original single render")
	_paired_authority(original["kernel"] as Node, candidate["kernel"] as Node, "same200ms different render grouping")
	_check(int(_retained(candidate_flow)["decision_held_elapsed_us"]) == 0, "ordinary budget does not create held decision debt")
	_check((candidate["owner"] as OwnerProbe).decision_reads == 0, "normal nonFF frames add no human decision getter calls")
	_observations["synthetic_heavy_grouping"] = {"original_one_render_usec": original_duration,
		"candidate_first_render_usec": first_duration, "candidate_zero_delta_drains_usec": drains,
		"callback_fixture_usec": HEAVY_CALLBACK_USEC, "natural_gameplay": false,
		"fluidity_pass": false}
	original_flow.free()
	candidate_flow.free()
	var cheap := _new_fixture(false)
	var cheap_duration := _input(cheap["flow"] as Node, 0.2)
	var cheap_ticks := int((cheap["kernel"] as Node).call("current_tick"))
	_check(cheap_ticks > 1 or cheap_duration >= Flow.V076_RENDER_ADVANCE_BUDGET_USEC,
		"cheap boundaries continue until actual elapsed budget rather than mechanical one-tick cap")
	_drain(cheap["flow"] as Node)
	_ack_exact(cheap["sink"] as TickSink, [1, 2, 3, 4], "cheap grouped candidate")
	_observations["cheap_first_render"] = {"elapsed_usec": cheap_duration, "committed_ticks": cheap_ticks}
	(cheap["flow"] as Node).free()


func _test_partial_and_pause() -> void:
	var fixture := _new_fixture(false)
	var flow := fixture["flow"] as Node
	var kernel := fixture["kernel"] as Node
	_input(flow, 0.012345)
	_check(int(kernel.call("current_tick")) == 0, "partial elapsed does not invent committed tick")
	_check(int(kernel.call("next_tick_elapsed_input_us")) == 37_655, "partial elapsed resides once in Kernel accumulator")
	_check(int(_retained(flow)["pending_elapsed_us"]) == 0, "submitted partial input is not replayable Flow debt")
	_input(flow, 0.037655)
	_ack_exact(fixture["sink"] as TickSink, [1], "partial two-input tick")
	_check(int(kernel.call("next_tick_elapsed_input_us")) == 50_000, "partial inputs total exact50ms and no remainder")
	flow.free()
	fixture = _new_fixture(false, HEAVY_CALLBACK_USEC)
	flow = fixture["flow"] as Node
	kernel = fixture["kernel"] as Node
	_input(flow, 0.2)
	var before := _retained(flow)
	_check(bool((flow.call("_set_playtest_pacing", 0) as Dictionary).get("accepted", false)), "pause accepted")
	_input(flow, 2.0)
	_check(int(kernel.call("current_tick")) == 1, "pause drains no previously retained pending input")
	_check(_retained(flow) == before, "pause neither drops nor rescale/adds elapsed balances")
	_check(bool((flow.call("_set_playtest_pacing", 1) as Dictionary).get("accepted", false)), "resume accepted")
	_drain(flow)
	_ack_exact(fixture["sink"] as TickSink, [1, 2, 3, 4], "pause/resume retained sequence")
	flow.free()


func _fast_forward_parameters() -> Dictionary:
	return {"ui_gate_attested": true, "human_confirmation_open": false,
		"purchase_confirmation_open": false, "target_selection_open": false,
		"coach_open": false, "combat_intervention_open": false}


func _test_fast_forward_human_gate() -> void:
	var fixture := _new_fixture(false, HEAVY_CALLBACK_USEC)
	var original := _new_fixture(true, HEAVY_CALLBACK_USEC)
	var flow := fixture["flow"] as Node
	var owner_probe := fixture["owner"] as OwnerProbe
	var sink := fixture["sink"] as TickSink
	sink.decision_ticks = [1, 3]
	_check(bool((flow.call("_start_fast_forward_to_next_decision", _fast_forward_parameters()) as Dictionary).get("accepted", false)), "explicit attested FF starts")
	_input(flow, 0.05)
	_check(int((fixture["kernel"] as Node).call("current_tick")) == 1, "FF stops within first synchronous decision callback")
	_check(int(_retained(flow)["pending_elapsed_us"]) == 0 and int(_retained(flow)["decision_held_elapsed_us"]) == 150_000,
		"FF stop holds only unsubmitted150ms, never in-flight50ms")
	_check(not bool(flow.get("_fast_forward_active")) and int(flow.get("_effective_playtest_pace_multiplier")) == 1,
		"FF stop returns to normal1x")
	_check(bool((flow.call("_set_playtest_pacing", 0) as Dictionary).get("accepted", false)), "human gate pause accepted")
	_input(flow, 2.0)
	_check(sink.ticks == [1] and int(_retained(flow)["decision_held_elapsed_us"]) == 150_000, "pause submits neither held input nor new wall time")
	flow.call("_set_playtest_pacing", 1)
	_input(flow, 0.05)
	_check(sink.ticks == [1, 2] and int(_retained(flow)["decision_held_elapsed_us"]) == 150_000,
		"human decision consumes only fresh1x input while old accelerated debt stays held")
	owner_probe.decision_required = false
	_input(flow, 0.0)
	_check(sink.ticks == [1, 2, 3] and int(_retained(flow)["decision_held_elapsed_us"]) == 100_000,
		"second decision re-holds remaining released old debt although FF already inactive")
	_check(int(_retained(flow)["gated_pending_elapsed_us"]) == 0, "reheld debt is removed from pending subset exactly once")
	_input(flow, 0.05)
	_check(sink.ticks == [1, 2, 3, 4] and int(_retained(flow)["decision_held_elapsed_us"]) == 100_000,
		"second decision still accepts fresh1x only")
	owner_probe.decision_required = false
	_input(flow, 0.0)
	_drain(flow)
	_ack_exact(sink, [1, 2, 3, 4, 5, 6], "two decision retained sequence")
	_check(int(_retained(flow)["pending_elapsed_us"]) == 0 and int(_retained(flow)["decision_held_elapsed_us"]) == 0
		and int(_retained(flow)["gated_pending_elapsed_us"]) == 0, "all old/fresh input eventually acknowledged, no remaining double debt")
	_input(original["flow"] as Node, 0.3)
	_paired_authority(original["kernel"] as Node, fixture["kernel"] as Node, "scaled200ms plus two fresh50ms total300ms")
	_observations["fast_forward_human_policy"] = {"tentative_ux_choice": true,
		"held_elapsed_us": 150_000, "total_eventually_submitted_us": 300_000,
		"committed_tick_order": sink.ticks.duplicate(), "old_scaled_input_rescaled": false,
		"backlog_may_grow": true}
	flow.free()
	(original["flow"] as Node).free()


func _test_terminal_and_fault() -> void:
	var fixture := _new_fixture(false, HEAVY_CALLBACK_USEC)
	var flow := fixture["flow"] as Node
	var sink := fixture["sink"] as TickSink
	sink.terminal_tick = 1
	_input(flow, 2.0)
	_ack_exact(sink, [1], "terminal same-frame boundary")
	_check(int(_retained(flow)["pending_elapsed_us"]) == 0 and int(_retained(flow)["decision_held_elapsed_us"]) == 0, "terminal discards only unsubmitted old-session time")
	var before := (fixture["kernel"] as Node).call("capture_snapshot") as Dictionary
	_input(flow, 2.0)
	_input(flow, 0.0)
	_check((fixture["kernel"] as Node).call("capture_snapshot") == before and sink.ticks == [1], "post-terminal frames preserve authority and no duplicate acknowledgement")
	flow.free()
	fixture = _new_fixture(false, HEAVY_CALLBACK_USEC)
	flow = fixture["flow"] as Node
	_input(flow, 0.2)
	var committed_before := int((fixture["kernel"] as Node).call("current_tick"))
	(fixture["owner"] as OwnerProbe).current_phase = "failed"
	flow.call("_on_runtime_fault", {"fixture": true})
	_input(flow, 1.0)
	_check(int(_retained(flow)["pending_elapsed_us"]) == 0 and int(_retained(flow)["decision_held_elapsed_us"]) == 0, "runtime fault clears unsubmitted input")
	_check(int((fixture["kernel"] as Node).call("current_tick")) == committed_before, "fault clearing never rewinds or repeats already committed tick")
	flow.free()



func _test_unlocked_submission_holds_earlier_input() -> void:
	var reference := _new_fixture(true)
	var candidate := _new_fixture(false, HEAVY_CALLBACK_USEC)
	var flow := candidate["flow"] as Node
	var sink := candidate["sink"] as TickSink
	var owner := candidate["owner"] as OwnerProbe
	sink.decision_ticks = [1]
	sink.decision_publication_us = 50_000
	_input(flow, 0.2)
	_check(sink.ticks == [1] and int(_retained(flow)["decision_held_elapsed_us"]) == 200_000,
		"opening a normal submission holds only elapsed left after the committed boundary")
	flow.call("_publish_pacing_state_if_decision_changed")
	_input(flow, 0.05)
	_check(sink.ticks == [1, 2] and int(_retained(flow)["decision_held_elapsed_us"]) == 200_000,
		"fresh normal time advances once while the earlier balance remains held")
	flow.call("_set_playtest_pacing", 0)
	var paused := _retained(flow)
	_input(flow, 1.0)
	_check(_retained(flow) == paused, "pausing an open normal decision preserves its entire balance")
	flow.call("_set_playtest_pacing", 1)
	owner.decision_required = false
	_input(flow, 0.0)
	_drain(flow)
	_ack_exact(sink, [1, 2, 3, 4, 5, 6], "normal submission closes and releases earlier input")
	_check(int(_retained(flow)["decision_held_elapsed_us"]) == 0 and int(_retained(flow)["gated_pending_elapsed_us"]) == 0,
		"ordinary decision release leaves no held or tagged time")
	_input(reference["flow"] as Node, 0.30)
	_paired_authority(reference["kernel"] as Node, candidate["kernel"] as Node,
		"same total normal elapsed after the decision closes")
	flow.free()
	(reference["flow"] as Node).free()



func _test_blocked_consumer_time_ownership() -> void:
	var candidate := _new_fixture(false)
	var reference := _new_fixture(true)
	var flow := candidate["flow"] as Node
	var owner := candidate["owner"] as OwnerProbe
	owner.decision_required = true
	flow.call("_retain_v076_pending_tick_elapsed", 0.15)
	_check(int(_retained(flow)["pending_elapsed_us"]) == 0 and int(_retained(flow)["decision_held_elapsed_us"]) == 150_000,
		"pending consumer time is held for the unlocked player's normal submission")
	flow.call("_set_playtest_pacing", 0)
	flow.call("_retain_v076_pending_tick_elapsed", 2.0)
	_check(int(_retained(flow)["decision_held_elapsed_us"]) == 150_000,
		"paused consumer adds no time to an open decision")
	flow.call("_set_playtest_pacing", 1)
	owner.current_phase = "maintenance"
	flow.call("_retain_v076_pending_tick_elapsed", 0.05)
	owner.current_phase = "submission"
	owner.decision_required = false
	flow.call("_retain_v076_pending_tick_elapsed", 0.05)
	_check(int(_retained(flow)["pending_elapsed_us"]) == 100_000 and int(_retained(flow)["decision_held_elapsed_us"]) == 150_000,
		"maintenance and locked-seat consumer time keep their original pending account")
	_input(flow, 0.0)
	_drain(flow)
	_ack_exact(candidate["sink"] as TickSink, [1, 2, 3, 4, 5], "released consumer time")
	_input(reference["flow"] as Node, 0.25)
	_paired_authority(reference["kernel"] as Node, candidate["kernel"] as Node,
		"consumer time is released once without rescaling, command or RNG drift")
	flow.free()
	(reference["flow"] as Node).free()


func _test_world_freeze_keeps_committed_ticks() -> void:
	var original := _new_fixture(true, HEAVY_CALLBACK_USEC)
	var candidate := _new_fixture(false, HEAVY_CALLBACK_USEC)
	for fixture in [original, candidate]:
		var kernel := fixture["kernel"] as Node
		_check(bool((kernel.call("enter_world_phase", MATCH_ID, "batch.fixture", "resolving") as Dictionary).get("accepted", false)), "world resolving phase opens via formal Kernel API")
	_input(original["flow"] as Node, 0.2)
	_input(candidate["flow"] as Node, 0.2)
	_drain(candidate["flow"] as Node)
	_ack_exact(candidate["sink"] as TickSink, [1, 2, 3, 4], "world frozen presentation phase")
	var kernel := candidate["kernel"] as Node
	_check(int(kernel.call("current_tick")) == 4, "world freeze still advances monotonic committed tick/consumer work")
	_check(int((kernel.call("world_phase_snapshot") as Dictionary).get("world_tick", -1)) == 0, "world domain clock remains frozen during resolving")
	_check((kernel.call("execution_log") as Array).is_empty(), "frozen world commands are not executed early")
	_paired_authority(original["kernel"] as Node, kernel, "world frozen boundary regrouping")
	(original["flow"] as Node).free()
	(candidate["flow"] as Node).free()


func _test_actual_eight_player_composition() -> void:
	var flow := Composition.instantiate()
	root.add_child(flow)
	await process_frame
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	var faults: Array = []
	flow.runtime_fault_presented.connect(func(receipt: Dictionary): faults.append(receipt))
	# Only Flow-owned unsubmitted elapsed is seeded as a lifecycle sentinel.
	# The Kernel/world/economy remain pristine and are never injected.
	flow.set("_v076_pending_elapsed_us", 1_234)
	flow.set("_v076_decision_held_elapsed_us", 4_321)
	flow.set("_v076_gated_pending_elapsed_us", 123)
	var parameters := {"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}
	var started := flow.call("_start_new_game", parameters) as Dictionary
	_check(bool(started.get("accepted", false)), "actual8p16 production composition starts nonautomated new game")
	if not bool(started.get("accepted", false)):
		_observations["actual_composition_start_failure"] = started
		flow.queue_free()
		return
	_check(int(_retained(flow)["pending_elapsed_us"]) == 0 and int(_retained(flow)["decision_held_elapsed_us"]) == 0
		and int(_retained(flow)["gated_pending_elapsed_us"]) == 0, "successful production new session clears previous Flow elapsed sentinels")
	var runtime := flow.get_node("V075RuntimeOwner")
	var kernel := flow.get_node("V076DeterministicKernel")
	_check(not bool(runtime.get("_automate_local_human")) and not bool(runtime.get("_accelerated")), "actual composition retains human/control rules")
	var actual_ticks: Array = []
	# Observe through Runtime state only; do not add a second Kernel consumer.
	var first_duration := _input(flow, 0.2)
	var drain_durations := _drain(flow)
	actual_ticks.append(int(kernel.call("current_tick")))
	_check(int(kernel.call("current_tick")) == 4 and int(runtime.get("_v076_last_committed_tick")) == 4,
		"actual four ticks consumed and acknowledged by original production callback")
	_check(int(runtime.get("_clock_msec")) == 200, "actual Runtime derives exact200ms from four committed ticks")
	_check(str((kernel.call("debug_snapshot") as Dictionary).get("tick_consumer_failure", "unavailable")).is_empty(), "actual consumer has no missing/double ack failure")
	_check(bool((kernel.call("capture_snapshot") as Dictionary).get("accepted", false)), "actual four-tick state is a committed exportable boundary")
	flow.set("_v076_pending_elapsed_us", 1_000)
	flow.set("_v076_decision_held_elapsed_us", 2_000)
	flow.set("_v076_gated_pending_elapsed_us", 500)
	var before_rejection := _retained(flow)
	var rejected := flow.call("_start_new_game", parameters) as Dictionary
	_check(not bool(rejected.get("accepted", true)) and _retained(flow) == before_rejection, "active new-game rejection preserves both old-session elapsed balances")
	_check(int(kernel.call("current_tick")) == 4, "active new-game rejection does not reset committed authority")
	flow.call("_clear_v076_retained_elapsed", "component_sentinel_cleanup")
	flow.call("_set_playtest_pacing", 0)
	var paused_before := kernel.call("capture_snapshot") as Dictionary
	_input(flow, 1.0)
	_check(kernel.call("capture_snapshot") == paused_before, "actual pause prevents new Kernel input")
	flow.call("_set_playtest_pacing", 1)
	_input(flow, 0.012345)
	_check(int(kernel.call("current_tick")) == 4 and int(kernel.call("next_tick_elapsed_input_us")) == 37_655,
		"actual partial elapsed is submitted exactly once")
	_check(faults.is_empty(), "actual composition emits no runtime faults")
	_observations["actual_8p16_four_tick_component"] = {"first_render_usec": first_duration,
		"drain_render_usec": drain_durations, "committed_tick": kernel.call("current_tick"),
		"runtime_clock_msec": runtime.get("_clock_msec"), "fault_count": faults.size(),
		"natural_gameplay": false, "human_green": false}
	flow.queue_free()
