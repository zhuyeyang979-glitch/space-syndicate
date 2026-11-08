extends RefCounted

## Read-only GUI readiness for existing natural chapter harnesses.
## Uses only the already qualified fixed-size publication getters and pacing
## scalars. Never advances a tick, releases a hold, invokes a signal/intent,
## forces a render, reads private card snapshots, or alters a gameplay deadline.

static func phase_deadline(driver: SceneTree, evidence: Dictionary, expected_phase: String) -> int:
	var application := driver.get("_application") as Node
	var flow := driver.get("_flow") as Node
	if not is_instance_valid(application) or not is_instance_valid(flow):
		return 0
	var batch := int(driver.call("_loop_batch"))
	var key := "%s:%s:%s:%s" % [application.get_instance_id(), flow.get_instance_id(), batch, expected_phase]
	if not evidence.has("shared_phase_deadlines"):
		evidence["shared_phase_deadlines"] = {}
	var deadlines := evidence["shared_phase_deadlines"] as Dictionary
	if not deadlines.has(key):
		deadlines[key] = mini(int(driver.get("_deadline_msec")), Time.get_ticks_msec() + int(driver.get("_loop_phase_budget_ms")))
	return int(deadlines[key])


static func observe(driver: SceneTree, expected_phase: String, deadline: int) -> Dictionary:
	var screen := driver.get("_screen") as Control
	var flow := driver.get("_flow") as Node
	var runtime := driver.get("_runtime") as Node
	var bound := is_instance_valid(screen) and is_instance_valid(flow) and is_instance_valid(runtime)
	if bound:
		bound = screen.get("_v075_flow") == flow and flow.get("_runtime_owner") == runtime
	var getters := bound and flow.has_method("projection_publication_snapshot") and flow.has_method("bounded_ui_publication_snapshot") and flow.has_method("runtime_phase") and screen.has_method("screen_projection_steps_snapshot") and screen.has_method("bounded_projection_render_snapshot")
	var publication: Dictionary = flow.call("projection_publication_snapshot") as Dictionary if getters else {}
	var bounded_flow: Dictionary = flow.call("bounded_ui_publication_snapshot") as Dictionary if getters else {}
	var steps: Dictionary = screen.call("screen_projection_steps_snapshot") as Dictionary if getters else {}
	var bounded_screen: Dictionary = screen.call("bounded_projection_render_snapshot") as Dictionary if getters else {}
	var owner_phase := str(runtime.call("phase")) if bound else "unavailable"
	var flow_phase := str(flow.call("runtime_phase")) if getters else "unavailable"
	var screen_phase := str(driver.call("_loop_phase")) if bound else "unavailable"
	var phase_preserved := expected_phase in ["submission", "maintenance"] and owner_phase == expected_phase and flow_phase == expected_phase and screen_phase == expected_phase
	var pending_fault := str(flow.get("_v076_ai_pending_fault")) if bound else "binding_missing"
	var fault_free := getters and pending_fault.is_empty() and str(publication.get("fault_reason", "getter_missing")).is_empty() and str(bounded_flow.get("fault_reason", "getter_missing")).is_empty() and str(bounded_screen.get("fault_reason", "getter_missing")).is_empty()
	var pending_tick := int(flow.get("_v076_ai_pending_tick")) if bound else -1
	var buffered_inputs := (flow.get("_v076_ai_buffered_inputs") as Array).size() if bound else -1
	var publication_clear := getters and not bool(publication.get("pending", true)) and not bool(publication.get("capture_active", true)) and int(publication.get("pending_event_count", -1)) == 0 and not bool(bounded_flow.get("pending", true)) and int(bounded_flow.get("queued_event_count", -1)) == 0 and not bool(steps.get("pending", true)) and not bool(steps.get("input_hold", true)) and not bool(bounded_screen.get("pending", true)) and not bool(bounded_screen.get("deferred_full_apply_pending", true)) and not bool(screen.get("_v076_publication_controls_pending"))
	var input_clear := pending_tick == 0 and buffered_inputs == 0
	var pace := screen.get("_pacing_state") as Dictionary if bound else {}
	var flow_pace := int(flow.get("_playtest_pace_multiplier")) if bound else -1
	var flow_effective := int(flow.get("_effective_playtest_pace_multiplier")) if bound else -1
	return {"wall_msec": Time.get_ticks_msec() - int(driver.get("_started_msec")), "remaining_msec": deadline - Time.get_ticks_msec(), "binding_ready": bound, "fixed_getters_ready": getters, "phase_preserved": phase_preserved, "fault_free": fault_free, "publication_clear": publication_clear, "native_input_clear": input_clear, "ready": getters and phase_preserved and fault_free and publication_clear and input_clear, "owner_phase": owner_phase, "flow_phase": flow_phase, "screen_phase": screen_phase, "flow_publication_pending": publication.get("pending"), "flow_capture_active": publication.get("capture_active"), "flow_pending_event_count": publication.get("pending_event_count"), "bounded_flow_pending": bounded_flow.get("pending"), "bounded_flow_queued_event_count": bounded_flow.get("queued_event_count"), "screen_steps_pending": steps.get("pending"), "screen_input_hold": steps.get("input_hold"), "screen_section_cursor": steps.get("section_cursor"), "screen_bounded_pending": bounded_screen.get("pending"), "screen_deferred_full_apply": bounded_screen.get("deferred_full_apply_pending"), "screen_publication_controls_pending": screen.get("_v076_publication_controls_pending") if bound else true, "native_pending_tick": pending_tick, "native_buffered_input_count": buffered_inputs, "native_fault": pending_fault, "flow_pace": flow_pace, "flow_effective_pace": flow_effective, "screen_pace": pace.get("multiplier", -1), "screen_effective_pace": pace.get("effective_multiplier", -1)}


static func note(evidence: Dictionary, stage: String, state: Dictionary) -> void:
	if not evidence.has("rows"):
		evidence["rows"] = []
	var rows := evidence["rows"] as Array
	var row := state.duplicate(false)
	row["stage"] = stage
	rows.append(row)
	if rows.size() > 32:
		rows.pop_front()
		evidence["older_scalar_rows_omitted"] = int(evidence.get("older_scalar_rows_omitted", 0)) + 1


static func wait_ready(driver: SceneTree, evidence: Dictionary, stage: String, expected_phase: String, deadline: int) -> bool:
	var initial_batch := int(driver.call("_loop_batch"))
	var state := observe(driver, expected_phase, deadline)
	note(evidence, stage + "_entry", state)
	evidence["ready_wait_calls"] = int(evidence.get("ready_wait_calls", 0)) + 1
	while Time.get_ticks_msec() < deadline and not bool(state.get("ready", false)):
		if not bool(state.get("binding_ready", false)) or not bool(state.get("fault_free", false)) or not bool(state.get("phase_preserved", false)) or int(driver.call("_loop_batch")) != initial_batch:
			break
		await driver.process_frame
		evidence["total_waited_frames"] = int(evidence.get("total_waited_frames", 0)) + 1
		state = observe(driver, expected_phase, deadline)
	var ok := Time.get_ticks_msec() < deadline and bool(state.get("ready", false)) and int(driver.call("_loop_batch")) == initial_batch
	note(evidence, stage + ("_ready" if ok else "_failed"), state)
	if not ok:
		driver.call("_fail", "natural chapter GUI publication was not ready within original shared phase/global deadline: " + stage)
	return ok
