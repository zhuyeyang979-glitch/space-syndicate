extends "res://tests/v076_natural_local_army_window_recovery_capture.gd"

# E-only draft. The parent remains frozen; only its first normal Pause is changed.
# No engine run or runtime result is claimed by this source artifact.
const IP_MARKER := "V076_NATURAL_LOCAL_ARMY_INITIAL_PAUSE_PUBLICATION_READY"
const IP_PARENT_SHA := "CFDD452F45DD6F7E42DBF3AF4D63CC6F3EEA523774C95D2868E0EA3D6FA4B38B"
const IP_WALL_BUDGET_MSEC := 5000
var _ip_intercepted := false
var _ip_evidence: Dictionary = {}


func _run() -> void:
	if FileAccess.get_sha256("res://tests/v076_natural_local_army_window_recovery_capture.gd").to_upper() != IP_PARENT_SHA:
		_fail("initial Pause leaf requires the exact frozen local-army recovery parent")
		await _finish()
		return
	await super._run()


func _loop_set_speed(name: String, multiplier: int) -> bool:
	# All later speed requests, including the parent's post-active window cycle,
	# retain the exact original Recovery -> Fourth -> Loop implementation.
	if name != "PauseButton" or multiplier != 0 or _ip_intercepted or _x_post_active:
		return await super._loop_set_speed(name, multiplier)
	_ip_intercepted = true
	var started := Time.get_ticks_msec()
	var deadline := mini(_deadline_msec, started + IP_WALL_BUDGET_MSEC)
	var original_phase := _loop_phase()
	_ip_evidence = {"schema": "V076InitialPausePublicationReadyV1", "parent_sha256": IP_PARENT_SHA,
		"leaf_sha256": FileAccess.get_sha256(get_script().resource_path).to_upper(),
		"wall_budget_msec": IP_WALL_BUDGET_MSEC, "global_deadline_unchanged": _deadline_msec,
		"phase_budget_msec_unchanged": _loop_phase_budget_ms, "original_phase": original_phase,
		"started_wall_msec": started - _started_msec, "deadline_wall_msec": deadline - _started_msec,
		"pointer_attempt_count": 0, "frames_waited_before_pointer": 0, "frames_waited_after_pointer": 0,
		"direct_signals": 0, "direct_intents": 0, "authority_writes": 0, "samples": []}
	_x_recovery["initial_pause_publication_guard"] = _ip_evidence
	var state := _ip_state("before_ready_wait", original_phase, deadline)
	(_ip_evidence["samples"] as Array).append(state)
	if original_phase != "submission":
		return _ip_fail("initial Pause did not enter the original submission phase", state)
	while Time.get_ticks_msec() < deadline and not bool(state["ready"]):
		if not bool(state["phase_preserved"]) or not bool(state["binding_ready"]) or not bool(state["fault_free"]):
			return _ip_fail("initial Pause readiness lost the actual phase/binding or observed a fault", state)
		await process_frame
		_ip_evidence["frames_waited_before_pointer"] = int(_ip_evidence["frames_waited_before_pointer"]) + 1
		state = _ip_state("before_ready_wait", original_phase, deadline)
	if Time.get_ticks_msec() >= deadline or not bool(state["ready"]):
		return _ip_fail("initial Pause publication readiness exceeded the same 5-second deadline", state)
	state["stage"] = "before_single_normal_pause"
	(_ip_evidence["samples"] as Array).append(state)
	if bool(state["pace_zero"]):
		_ip_evidence["already_paused_without_dispatch"] = true
		return _ip_complete(state, started)
	var pause := _visible_button("PauseButton")
	var input_before := _fourth_input_snapshot("initial_pause_before_single_pointer", pause, false)
	if pause == null:
		_ip_evidence["failed_gesture_before"] = input_before
		return _ip_fail("initial Pause has no currently legal GUI control", state)
	var trace_start := _input_trace.size()
	_ip_evidence["pointer_attempt_count"] = 1
	var delivered := await _loop_click(pause, "normal_fourth_initial_pause_single_ready_attempt")
	state = _ip_state("after_single_normal_pause", original_phase, deadline)
	(_ip_evidence["samples"] as Array).append(state)
	_ip_evidence["pointer_delivered"] = delivered
	_ip_evidence["pointer_trace_added"] = _input_trace.size() > trace_start
	if _input_trace.size() > trace_start:
		(_input_trace[trace_start] as Dictionary)["initial_pause_publication_preconditions"] = _ip_evidence
	if not delivered:
		_ip_evidence["failed_gesture_before"] = input_before
		_ip_evidence["failed_gesture_after"] = _fourth_input_snapshot("initial_pause_failed_single_pointer", _visible_button("PauseButton"), false)
		return _ip_fail("initial Pause single normal GUI gesture was not delivered; no retry", state)
	# A real accepted pacing gesture can enqueue a new publication head. Observe
	# both the actual Flow pace and the Screen acknowledgement; never click again.
	while Time.get_ticks_msec() < deadline:
		if bool(state["ready"]) and bool(state["pace_zero"]):
			return _ip_complete(state, started)
		if not bool(state["phase_preserved"]) or not bool(state["binding_ready"]) or not bool(state["fault_free"]):
			break
		await process_frame
		_ip_evidence["frames_waited_after_pointer"] = int(_ip_evidence["frames_waited_after_pointer"]) + 1
		state = _ip_state("after_ack_wait", original_phase, deadline)
	_ip_evidence["failed_gesture_before"] = input_before
	_ip_evidence["failed_gesture_after"] = _fourth_input_snapshot("initial_pause_failed_ack_same_deadline", _visible_button("PauseButton"), false)
	return _ip_fail("initial Pause actual pacing/publication acknowledgement did not close within the same 5-second deadline; no retry", state)


func _ip_state(stage: String, original_phase: String, deadline: int) -> Dictionary:
	# Production fixed-size getters and existing pacing scalars only. Never read
	# local snapshots, authority checkpoints, inventories or generated diagnostics.
	var binding_ready := is_instance_valid(_flow) and is_instance_valid(_screen) and is_instance_valid(_runtime)
	if binding_ready:
		binding_ready = _screen.get("_v075_flow") == _flow and _flow.get("_runtime_owner") == _runtime
	var getters_ready := binding_ready and _flow.has_method("projection_publication_snapshot") and _flow.has_method("bounded_ui_publication_snapshot") and _flow.has_method("runtime_phase") and _screen.has_method("screen_projection_steps_snapshot") and _screen.has_method("bounded_projection_render_snapshot")
	var publication: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary if getters_ready else {}
	var bounded_flow: Dictionary = _flow.call("bounded_ui_publication_snapshot") as Dictionary if getters_ready else {}
	var steps: Dictionary = _screen.call("screen_projection_steps_snapshot") as Dictionary if getters_ready else {}
	var bounded_screen: Dictionary = _screen.call("bounded_projection_render_snapshot") as Dictionary if getters_ready else {}
	var owner_phase := str(_runtime.call("phase")) if is_instance_valid(_runtime) else "unavailable"
	var flow_phase := str(_flow.call("runtime_phase")) if getters_ready else "unavailable"
	var screen_phase := _loop_phase()
	var pacing: Dictionary = (_screen.get("_pacing_state") as Dictionary).duplicate(true) if is_instance_valid(_screen) else {}
	var flow_multiplier := int(_flow.get("_playtest_pace_multiplier")) if is_instance_valid(_flow) else -1
	var flow_effective := int(_flow.get("_effective_playtest_pace_multiplier")) if is_instance_valid(_flow) else -1
	var pending_tick := int(_flow.get("_v076_ai_pending_tick")) if is_instance_valid(_flow) else -1
	var buffered_inputs := (_flow.get("_v076_ai_buffered_inputs") as Array).size() if is_instance_valid(_flow) else -1
	var pending_fault := str(_flow.get("_v076_ai_pending_fault")) if is_instance_valid(_flow) else "flow_unavailable"
	var phase_preserved := original_phase == "submission" and owner_phase == original_phase and flow_phase == original_phase and screen_phase == original_phase
	var fault_free := getters_ready and pending_fault.is_empty() and str(publication.get("fault_reason", "getter_missing")).is_empty() and str(bounded_flow.get("fault_reason", "getter_missing")).is_empty() and str(bounded_screen.get("fault_reason", "getter_missing")).is_empty()
	var publication_clear := getters_ready and not bool(publication.get("pending", true)) and not bool(publication.get("capture_active", true)) and int(publication.get("pending_event_count", -1)) == 0 and not bool(bounded_flow.get("pending", true)) and int(bounded_flow.get("queued_event_count", -1)) == 0 and not bool(steps.get("pending", true)) and not bool(steps.get("input_hold", true)) and not bool(bounded_screen.get("pending", true)) and not bool(bounded_screen.get("deferred_full_apply_pending", true))
	var native_input_clear := pending_tick == 0 and buffered_inputs == 0
	var pace_zero := flow_multiplier == 0 and flow_effective == 0 and int(pacing.get("multiplier", -1)) == 0 and int(pacing.get("effective_multiplier", -1)) == 0
	return {"stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec, "remaining_wall_msec": deadline - Time.get_ticks_msec(),
		"owner_phase": owner_phase, "flow_phase": flow_phase, "screen_phase": screen_phase,
		"binding_ready": binding_ready, "fixed_getters_ready": getters_ready, "phase_preserved": phase_preserved,
		"flow_projection_publication": publication, "flow_bounded_ui_publication": bounded_flow,
		"screen_projection_steps": steps, "screen_bounded_projection_render": bounded_screen,
		"flow_pace_multiplier": flow_multiplier, "flow_effective_pace_multiplier": flow_effective,
		"screen_pacing_state": pacing, "native_pending_tick": pending_tick, "native_buffered_input_count": buffered_inputs,
		"native_pending_fault": pending_fault, "fault_free": fault_free, "publication_clear": publication_clear,
		"native_input_clear": native_input_clear, "pace_zero": pace_zero,
		"ready": getters_ready and phase_preserved and fault_free and publication_clear and native_input_clear}


func _ip_complete(state: Dictionary, started: int) -> bool:
	state["stage"] = "initial_pause_ready_and_acknowledged"
	(_ip_evidence["samples"] as Array).append(state)
	_ip_evidence["status"] = "PASS"
	_ip_evidence["elapsed_wall_msec"] = Time.get_ticks_msec() - started
	print("%s|stage=initial_pause|status=PASS|pointer_attempts=%d|elapsed_msec=%d" % [IP_MARKER, int(_ip_evidence["pointer_attempt_count"]), int(_ip_evidence["elapsed_wall_msec"])])
	return true


func _ip_fail(reason: String, state: Dictionary) -> bool:
	state["stage"] = "initial_pause_failed_precondition_or_ack"
	(_ip_evidence["samples"] as Array).append(state)
	_ip_evidence["status"] = "FAIL"
	_ip_evidence["reason"] = reason
	_fail(reason)
	print("%s|stage=initial_pause|status=FAIL|pointer_attempts=%d" % [IP_MARKER, int(_ip_evidence["pointer_attempt_count"])])
	return false
