extends "res://tests/v076_natural_fourth_pending_public_overlap_capture.gd"

const LONG_GAP_USEC := 100000
const LONG_ROW_LIMIT := 24
const BOUNDARY_ROW_LIMIT := 24
const PROFILE_FILE_LIMIT := 192 * 1024
const FLOW_COUNTERS := [
	"runtime_consume", "tick_callback", "kernel_advance",
	"tick_private_withdrawal_settle", "projection_observers",
	"projection_fifo_prefetch", "projection_fifo_poll",
	"projection_snapshot_copy", "projection_fifo_tail",
]
const OWNER_COUNTERS := [
	"consume_committed_tick_total", "consume_phase_resolving", "consume_phase_maintenance",
	"resolve_total", "resolve_publish_or_boundary", "resolve_exhausted_batch_boundary",
	"batch_boundary_asset_track", "batch_boundary_combat_maintenance", "batch_boundary_dbg_actor",
	"batch_tail_asset_refresh", "batch_tail_asset_sync", "batch_tail_asset_observers",
	"batch_tail_track_commit", "batch_tail_solar_update", "batch_tail_base_publication",
	"local_state_emit", "local_state_emit_excluding_player_snapshot", "player_snapshot",
	"player_snapshot_super", "projection_tail_main_capture", "canonical_player_projection",
]

var _profile_started := false
var _profile_active := false
var _profile_runtime_id := 0
var _profile_kernel: Node
var _profile_previous: Dictionary = {}
var _profile_previous_counters: Dictionary = {}
var _profile_long_rows: Array[Dictionary] = []
var _profile_boundary_rows: Array[Dictionary] = []
var _profile_samples := 0
var _profile_duplicate_draws := 0
var _profile_long_omitted := 0
var _profile_boundary_omitted := 0
var _profile_counter_resets := 0
var _profile_cpu_total_usec := 0
var _profile_cpu_max_usec := 0
var _profile_overlap_reads := 0
var _profile_overlap_total_usec := 0
var _profile_overlap_max_usec := 0
var _profile_slow_ticks: Array = []


func _chapter_start_selected() -> bool:
	var started := await super._chapter_start_selected()
	if started and not _profile_started:
		_profile_started = true
		_profile_runtime_id = _runtime.get_instance_id()
		_profile_kernel = _flow.get("_v076_kernel") as Node
		_profile_active = is_instance_valid(_profile_kernel)
		if _profile_active:
			RenderingServer.frame_post_draw.connect(_profile_on_post_draw)
	return started


func _fourth_verify_post_goal_public_step() -> bool:
	var completed := await super._fourth_verify_post_goal_public_step()
	_profile_stop()
	return completed


func _overlap_snapshot(stage: String) -> Dictionary:
	if not _profile_active:
		return super._overlap_snapshot(stage)
	var began := Time.get_ticks_usec()
	var state := super._overlap_snapshot(stage)
	var cost := Time.get_ticks_usec() - began
	_profile_overlap_reads += 1
	_profile_overlap_total_usec += cost
	_profile_overlap_max_usec = maxi(_profile_overlap_max_usec, cost)
	return state


func _profile_on_post_draw() -> void:
	if not is_instance_valid(_runtime) or _runtime.get_instance_id() != _profile_runtime_id or not is_instance_valid(_profile_kernel):
		return
	var began := Time.get_ticks_usec()
	var drawn := Engine.get_frames_drawn()
	if drawn == int(_profile_previous.get("drawn_frame", -1)):
		_profile_duplicate_draws += 1
		return
	var published := _screen.get("_v075_snapshot") as Dictionary
	var endpoint := {
		"wall_usec": began - _started_msec * 1000,
		"process_frame": Engine.get_process_frames(),
		"drawn_frame": drawn,
		"kernel_tick": int(_profile_kernel.call("current_tick")),
		"owner_committed_tick": int(_runtime.get("_v076_last_committed_tick")),
		"owner_phase": str(_runtime.get("_phase")),
		"owner_batch": int(_runtime.get("_batch_number")),
		"published_phase": str(published.get("phase", "")),
		"published_batch": int(published.get("batch_number", -1)),
		"pending_tick": int(_flow.get("_v076_ai_pending_tick")),
		"pending_nonce": int(_flow.get("_v076_ai_pending_nonce")),
		"private_cursor": int(_flow.get("_v076_private_phase_cursor")),
		"fifo_size": (_flow.get("_v076_projection_fifo") as Array).size(),
		"fifo_delivered": int(_flow.get("_v076_projection_delivered_count")),
		"fifo_capture_active": bool(_flow.get("_v076_projection_capture_active")),
		"fifo_fault": str(_flow.get("_v076_projection_barrier_fault")),
		"overlap_reads": _profile_overlap_reads,
		"overlap_read_usec": _profile_overlap_total_usec,
	}
	var counters: Dictionary = {}
	_profile_read_group(counters, "flow.", _flow.get("_combat_frame_performance") as Dictionary, FLOW_COUNTERS)
	_profile_read_group(counters, "owner.", _runtime.get("_combat_projection_performance") as Dictionary, OWNER_COUNTERS)
	if not _profile_previous.is_empty():
		var gap := int(endpoint["wall_usec"]) - int(_profile_previous["wall_usec"])
		var boundary := str(_profile_previous["owner_phase"]) == "resolving" and str(endpoint["owner_phase"]) == "maintenance"
		if boundary or gap >= LONG_GAP_USEC:
			_profile_retain({
				"before": _profile_previous,
				"after": endpoint,
				"gap_usec": gap,
				"counter_deltas": _profile_counter_deltas(counters),
			}, boundary)
	_profile_previous = endpoint
	_profile_previous_counters = counters
	var cost := Time.get_ticks_usec() - began
	_profile_samples += 1
	_profile_cpu_total_usec += cost
	_profile_cpu_max_usec = maxi(_profile_cpu_max_usec, cost)


func _profile_read_group(output: Dictionary, prefix: String, source: Dictionary, sections: Array) -> void:
	for section: String in sections:
		if source.has(section):
			var row := source[section] as Dictionary
			output[prefix + section] = [int(row.get("count", 0)), int(row.get("total_usec", 0)), int(row.get("last_usec", 0))]


func _profile_counter_deltas(counters: Dictionary) -> Dictionary:
	var changes: Dictionary = {}
	for section: String in counters:
		var after := counters[section] as Array
		var before := _profile_previous_counters.get(section, [0, 0, 0]) as Array
		var count := int(after[0]) - int(before[0])
		var usec := int(after[1]) - int(before[1])
		if count < 0 or usec < 0:
			_profile_counter_resets += 1
		elif count > 0:
			changes[section] = [count, usec, int(after[2])] if count == 1 else [count, usec]
	return changes


func _profile_retain(row: Dictionary, boundary: bool) -> void:
	if boundary:
		if _profile_boundary_rows.size() < BOUNDARY_ROW_LIMIT:
			_profile_boundary_rows.append(row)
		else:
			_profile_boundary_omitted += 1
		return
	if _profile_long_rows.size() < LONG_ROW_LIMIT:
		_profile_long_rows.append(row)
		return
	_profile_long_omitted += 1
	var smallest := 0
	for index in range(1, _profile_long_rows.size()):
		if int(_profile_long_rows[index]["gap_usec"]) < int(_profile_long_rows[smallest]["gap_usec"]):
			smallest = index
	if int(row["gap_usec"]) > int(_profile_long_rows[smallest]["gap_usec"]):
		_profile_long_rows[smallest] = row


func _profile_stop() -> void:
	if not _profile_active:
		return
	RenderingServer.frame_post_draw.disconnect(_profile_on_post_draw)
	_profile_active = false
	if is_instance_valid(_runtime) and _runtime.get_instance_id() == _profile_runtime_id:
		var counters := _runtime.call("v076_consume_stage_performance_snapshot") as Dictionary
		_profile_slow_ticks = counters.get("slow_tick_traces", []) as Array


func _finish() -> void:
	if _finished:
		return
	_profile_stop()
	if _chapter_status == "PASS" and (_profile_samples < 2 or _profile_boundary_rows.is_empty()):
		_fail("C4 profile did not observe a real resolving-to-maintenance draw interval")
	if not _capture_root.is_empty():
		_profile_long_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int((a["after"] as Dictionary)["drawn_frame"]) < int((b["after"] as Dictionary)["drawn_frame"])
		)
		var report := {
			"schema": "V076FourthBoundaryDrawProfileV1",
			"main_scene": MAIN_SCENE,
			"scope": "first Chapter 4 match from playable startup through the same-world Continue batch",
			"driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"boundary_leaf_profile": OS.get_environment("SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE"),
			"status": "PASS" if _chapter_status == "PASS" and _failures.is_empty() else "FAIL",
			"samples": _profile_samples,
			"duplicate_draws": _profile_duplicate_draws,
			"long_threshold_usec": LONG_GAP_USEC,
			"long_draw_rows": _profile_long_rows,
			"boundary_draw_rows": _profile_boundary_rows,
			"long_rows_omitted": _profile_long_omitted,
			"boundary_rows_omitted": _profile_boundary_omitted,
			"retained_interval_counter_resets": _profile_counter_resets,
			"sampler_total_usec": _profile_cpu_total_usec,
			"sampler_max_usec": _profile_cpu_max_usec,
			"existing_overlap_observer_reads": _profile_overlap_reads,
			"existing_overlap_observer_total_usec": _profile_overlap_total_usec,
			"existing_overlap_observer_max_usec": _profile_overlap_max_usec,
			"slow_initial_owner_ticks": _profile_slow_ticks,
			"counter_value_order": ["delta_count", "delta_total_usec", "last_usec_when_one_call"],
			"limitations": [
				"Each row spans consecutive post-draw callbacks and can cover multiple process frames or ticks.",
				"Counters may be nested. A delta does not identify call order or prove total frame cost.",
				"The existing overlap probe reads and hashes evidence. Its measured read cost is reported separately.",
			],
		}
		var path := _capture_root.path_join("boundary-draw-profile.json")
		var encoded := JSON.stringify(report) + "\n"
		if FileAccess.file_exists(path) or encoded.to_utf8_buffer().size() > PROFILE_FILE_LIMIT:
			_fail("bounded C4 draw profile cannot be persisted")
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("C4 draw profile evidence path is unavailable")
			else:
				output.store_string(encoded)
				output.close()
		print("V076_C4_BOUNDARY_PROFILE|samples=%d|boundaries=%d|long=%d" % [_profile_samples, _profile_boundary_rows.size(), _profile_long_rows.size()])
	await super._finish()
