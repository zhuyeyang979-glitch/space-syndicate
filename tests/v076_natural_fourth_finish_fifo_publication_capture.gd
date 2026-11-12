extends "res://tests/v076_natural_fourth_maintenance_finish_profile_capture.gd"

const FIFO_CHANGE_LIMIT := 96
const FIFO_SIGNAL_LIMIT := 20
const FIFO_REPORT_LIMIT := 512 * 1024
const LAYOUT_CPU_SECTIONS := [
	"frame_deferred_hand_layout", "frame_hand_row_fit", "frame_dock_leaf_invalidate",
	"frame_dock_parent_invalidate", "frame_viewport_height_refit",
]
const FIFO_TRANSITION_KEYS := [
	"fifo_delivered", "fifo_size", "head_kind", "head_token", "flow_token", "screen_token",
	"owner_phase", "owner_batch", "screen_phase", "screen_batch",
	"steps_pending", "step_cursor", "input_hold", "deferred_full_apply",
]

var _fifo_trace_flow: Node
var _fifo_trace_screen: Node
var _fifo_trace_groups: Dictionary = {}
var _fifo_trace_reads := 0
var _fifo_trace_total_usec := 0
var _fifo_trace_max_usec := 0
var _fifo_process_begin_usec := 0
var _fifo_process_begin_frame := -1
var _fifo_pre_draw_usec := 0
var _fifo_pre_draw_process_frame := -1


func _chapter_start_selected() -> bool:
	var started := await super._chapter_start_selected()
	if started and _finish_scope and _fifo_trace_flow == null:
		_fifo_trace_flow = _flow
		_fifo_trace_screen = _screen
		_fifo_trace_flow.connect(&"projection_changed", _fifo_trace_on_projection)
		_fifo_trace_screen.connect(&"track_handoff_animation_finished", _fifo_trace_on_handoff)
		process_frame.connect(_fifo_trace_on_process_frame)
		RenderingServer.frame_pre_draw.connect(_fifo_trace_on_pre_draw)
	return started


func _fifo_trace_on_process_frame() -> void:
	if _finish_scope and not _finish_sample.is_empty():
		_fifo_process_begin_usec = Time.get_ticks_usec()
		_fifo_process_begin_frame = Engine.get_process_frames()


func _fifo_trace_on_pre_draw() -> void:
	if _finish_scope and not _finish_sample.is_empty():
		_fifo_pre_draw_usec = Time.get_ticks_usec()
		_fifo_pre_draw_process_frame = Engine.get_process_frames()


func _finish_probe_end() -> void:
	if process_frame.is_connected(_fifo_trace_on_process_frame):
		process_frame.disconnect(_fifo_trace_on_process_frame)
	if RenderingServer.frame_pre_draw.is_connected(_fifo_trace_on_pre_draw):
		RenderingServer.frame_pre_draw.disconnect(_fifo_trace_on_pre_draw)
	super._finish_probe_end()


func _loop_on_receipt(receipt: Dictionary) -> void:
	if not _finish_scope or _finish_sample.is_empty() or receipt.get("intent_kind") != FINISH_KIND \
			or receipt.get("schema") != "V075ApplicationReceiptV1" or receipt.get("accepted") != true:
		super._loop_on_receipt(receipt)
		return
	var began := Time.get_ticks_usec()
	var dispatch := int(_finish_sample["pointer_release_dispatch_usec"])
	var trace := _fifo_trace_group()
	super._loop_on_receipt(receipt)
	trace["official_receipt_observer"] = {
		"intent_id": str(receipt.get("intent_id", "")),
		"entry_elapsed_usec": began - dispatch,
		"exit_elapsed_usec": Time.get_ticks_usec() - dispatch,
		"process_frame": Engine.get_process_frames(),
		"drawn_frame": Engine.get_frames_drawn(),
	}


func _profile_on_post_draw() -> void:
	if _finish_scope and not _finish_sample.is_empty():
		_fifo_trace_draw()
	super._profile_on_post_draw()


func _fifo_trace_group() -> Dictionary:
	var index := int(_finish_sample["trace_start"])
	if not _fifo_trace_groups.has(index):
		_fifo_trace_groups[index] = {
			"transitions": [],
			"last_draw": {},
			"projection_signals": [],
			"track_handoff_signals": [],
			"omitted_transitions": 0,
			"omitted_signals": 0,
		}
	return _fifo_trace_groups[index]


func _fifo_trace_draw() -> void:
	var began := Time.get_ticks_usec()
	var trace := _fifo_trace_group()
	var previous := trace["last_draw"] as Dictionary
	var drawn := Engine.get_frames_drawn()
	if drawn == int(previous.get("drawn_frame", -1)):
		return
	var fifo := _flow.get("_v076_projection_fifo") as Array
	var head: Dictionary = {} if fifo.is_empty() else fifo.front() as Dictionary
	var view := _screen.get("_v075_snapshot") as Dictionary
	var steps := _screen.call("screen_projection_steps_snapshot") as Dictionary
	var screen_timings := _screen.get("_v076_projection_section_timings") as Dictionary
	var apply_counter := screen_timings.get("v075_apply_snapshot_total", {}) as Dictionary
	var flow_timings := _flow.get("_combat_frame_performance") as Dictionary
	var observer_counter := flow_timings.get("projection_observers", {}) as Dictionary
	var fifo_tail_counter := flow_timings.get("projection_fifo_tail", {}) as Dictionary
	var screen_gate_counter := screen_timings.get("frame_screen_publication_target_gate", {}) as Dictionary
	var screen_frame_counter := screen_timings.get("frame_screen_process_total", {}) as Dictionary
	var layout_cpu: Dictionary = {}
	for section: String in LAYOUT_CPU_SECTIONS:
		layout_cpu[section] = _fifo_counter_sample(screen_timings.get(section, {}) as Dictionary)
	var dispatch := int(_finish_sample["pointer_release_dispatch_usec"])
	var frame := Engine.get_process_frames()
	var endpoint := {
		"elapsed_usec": began - dispatch,
		"drawn_frame": drawn,
		"process_frame": frame,
		"process_begin_elapsed_usec": _fifo_process_begin_usec - dispatch if _fifo_process_begin_frame == frame else null,
		"pre_draw_elapsed_usec": _fifo_pre_draw_usec - dispatch if _fifo_pre_draw_process_frame == frame else null,
		"owner_phase": str(_runtime.get("_phase")),
		"owner_batch": int(_runtime.get("_batch_number")),
		"owner_committed_tick": int(_runtime.get("_v076_last_committed_tick")),
		"screen_phase": str(view.get("phase", "")),
		"screen_batch": int(view.get("batch_number", -1)),
		"fifo_size": fifo.size(),
		"fifo_delivered": int(_flow.get("_v076_projection_delivered_count")),
		"head_kind": str(head.get("kind", "")),
		"head_token": int(head.get("bounded_ui_sequence", 0)),
		"flow_token": int(_flow.get("_v076_bounded_ui_sequence")),
		"screen_token": int(_screen.get("_v076_bounded_projection_sequence")),
		"deferred_full_apply": not (_screen.get("_v076_deferred_full_snapshot") as Dictionary).is_empty(),
		"steps_pending": bool(steps.get("pending", false)),
		"step_cursor": int(steps.get("section_cursor", -1)),
		"input_hold": bool(steps.get("input_hold", false)),
		"steps_completed": int(steps.get("completed_event_count", 0)),
		"steps_count": int(steps.get("step_count", 0)),
		"steps_total_usec": int(steps.get("total_step_usec", 0)),
		"screen_apply_count": int(apply_counter.get("count", 0)),
		"screen_apply_total_usec": int(apply_counter.get("total_usec", 0)),
		"flow_observer_count": int(observer_counter.get("count", 0)),
		"flow_observer_total_usec": int(observer_counter.get("total_usec", 0)),
		"flow_fifo_tail_cpu": _fifo_counter_sample(fifo_tail_counter),
		"screen_publication_gate_cpu": _fifo_counter_sample(screen_gate_counter),
		"screen_process_frame_cpu": _fifo_counter_sample(screen_frame_counter),
		"layout_cpu": layout_cpu,
		"hand_layout_pending": bool(_screen.get("_hand_layout_refresh_pending")),
		"dock_settle_scheduled": bool(_screen.get("_v076_dock_minimum_settle_scheduled")),
		"dock_settle_in_progress": bool(_screen.get("_v076_dock_minimum_settle_in_progress")),
		"dock_settle_completed": int(_screen.get("_v076_dock_minimum_settle_completed_count")),
		"full_snapshot_scheduled": bool(_screen.get("_v076_full_snapshot_scheduled")),
		"acceptance_audits": int(_screen.get("_combat_ui_acceptance_call_count")),
	}
	trace["last_draw"] = endpoint
	var changed := previous.is_empty()
	for field: String in FIFO_TRANSITION_KEYS:
		if previous.get(field) != endpoint[field]:
			changed = true
			break
	if changed:
		var rows := trace["transitions"] as Array
		if rows.size() < FIFO_CHANGE_LIMIT:
			rows.append(endpoint)
		else:
			trace["omitted_transitions"] = int(trace["omitted_transitions"]) + 1
	var cost := Time.get_ticks_usec() - began
	_fifo_trace_reads += 1
	_fifo_trace_total_usec += cost
	_fifo_trace_max_usec = maxi(_fifo_trace_max_usec, cost)


func _fifo_counter_sample(counter: Dictionary) -> Array[int]:
	return [int(counter.get("count", 0)), int(counter.get("total_usec", 0))]


func _fifo_trace_on_projection(snapshot: Dictionary) -> void:
	if not _finish_scope or _finish_sample.is_empty():
		return
	var canonical := snapshot.get("canonical_player_projection", {}) as Dictionary
	var track_view := canonical.get("unified_track", {}) as Dictionary
	var facts := track_view.get("public_facts", {}) as Dictionary
	_fifo_trace_signal("projection_signals", {
		"elapsed_usec": Time.get_ticks_usec() - int(_finish_sample["pointer_release_dispatch_usec"]),
		"phase": str(snapshot.get("phase", "")),
		"batch": int(snapshot.get("batch_number", -1)),
		"scroll_sequence": int(facts.get("scroll_sequence", -1)),
		"flow_token": int(_flow.get("_v076_bounded_ui_sequence")),
		"fifo_delivered": int(_flow.get("_v076_projection_delivered_count")),
	})


func _fifo_trace_on_handoff(evidence: Dictionary) -> void:
	if not _finish_scope or _finish_sample.is_empty():
		return
	_fifo_trace_signal("track_handoff_signals", {
		"elapsed_usec": Time.get_ticks_usec() - int(_finish_sample["pointer_release_dispatch_usec"]),
		"scroll_sequence": int(evidence.get("scroll_sequence", -1)),
		"previous_scroll_sequence": int(evidence.get("previous_scroll_sequence", -1)),
		"sequence_delta": int(evidence.get("sequence_delta", 0)),
		"flow_token": int(_flow.get("_v076_bounded_ui_sequence")),
	})


func _fifo_trace_signal(key: String, evidence: Dictionary) -> void:
	var trace := _fifo_trace_group()
	var events := trace[key] as Array
	if events.size() < FIFO_SIGNAL_LIMIT:
		events.append(evidence)
	else:
		trace["omitted_signals"] = int(trace["omitted_signals"]) + 1


func _finish() -> void:
	if _finished:
		return
	var traces: Array[Dictionary] = []
	for sample: Dictionary in _finish_samples:
		var trace := _fifo_trace_groups.get(int(sample["trace_start"]), {}) as Dictionary
		if trace.is_empty():
			continue
		var pointer_usec := int(sample["pointer_release_dispatch_usec"])
		var advance := sample["authority_advance"] as Dictionary
		var release := sample["published_release"] as Dictionary
		var official := sample["official"] as Array
		trace["intent_id"] = str(sample["intent_id"])
		trace["from_batch"] = int((sample["before"] as Dictionary)["owner_batch"])
		trace["pointer_to_authority_draw_usec"] = int(advance.get("usec", pointer_usec)) - pointer_usec
		trace["pointer_to_published_release_draw_usec"] = int(release.get("usec", pointer_usec)) - pointer_usec
		trace["official_receipt_count"] = official.size()
		if official.size() == 1:
			trace["pointer_to_official_receipt_usec"] = int((official[0] as Dictionary)["seen_usec"]) - pointer_usec
		traces.append(trace)
	if _chapter_status == "PASS" and (traces.is_empty() or _fifo_trace_reads == 0):
		_fail("C4 Finish FIFO diagnostic observed no real publication window")
	if not _capture_root.is_empty():
		var report := {
			"schema": "V076FourthMaintenanceFinishPublicationProfileV1",
			"driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"manual_macro_env": OS.get_environment("V076_MANUAL_MACRO_CONTINUATION"),
			"screen_steps_env": OS.get_environment("V076_SCREEN_PROJECTION_STEPS"),
			"bounded_public_rail_env": OS.get_environment("V076_BOUNDED_PUBLIC_RAIL_RENDER"),
			"map_motion_cpu_profile_env": OS.get_environment("V076_MAP_MOTION_CPU_PROFILE"),
			"boundary_cpu_profile_env": OS.get_environment("SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE"),
			"cpu_counter_order": ["cumulative_count", "cumulative_usec"],
			"traces": traces,
			"draw_reads": _fifo_trace_reads,
			"draw_observer_total_usec": _fifo_trace_total_usec,
			"draw_observer_max_usec": _fifo_trace_max_usec,
			"limits": [
				"FIFO and Screen state is sampled after draws. Projection and handoff signals record callback observations.",
				"CPU counters are cumulative and may be nested. Draw observation can follow a transition by one rendered interval.",
				"Full snapshots are never copied by this observer.",
			],
		}
		var encoded := JSON.stringify(report) + "\n"
		var path := _capture_root.path_join("maintenance-finish-publication-profile.json")
		if FileAccess.file_exists(path) or encoded.to_utf8_buffer().size() > FIFO_REPORT_LIMIT:
			_fail("bounded C4 Finish FIFO diagnostic cannot be persisted")
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("C4 Finish FIFO diagnostic path is unavailable")
			else:
				output.store_string(encoded)
				output.close()
	await super._finish()
