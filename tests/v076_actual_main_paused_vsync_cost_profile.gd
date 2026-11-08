extends "res://tests/v076_actual_main_paused_node_process_profile.gd"

const _TEST_VSYNC_SAMPLE_COUNT := 60
const _TEST_VSYNC_BASELINES := {
	"res://tests/v076_actual_main_first_submission_stage_component.gd": "4E5F2DE117DF65BECFECF71659BD33B87F97585EF7C2352DA69430DD8691ED29",
	"res://tests/v076_actual_main_paused_node_process_profile.gd": "73BDD697C71070D22789A6AB726B41AD63693989A4AD8B14C47595BC10CD291F",
	"res://scenes/main.tscn": "E11C35A360997145D54830558BC7280E638B244767C4F4092DA002D493AF9FD3",
}
var _test_vsync_sources: Array[Dictionary] = []
var _test_vsync_original_mode: DisplayServer.VSyncMode = DisplayServer.VSYNC_ENABLED
var _test_vsync_authority: PackedByteArray
var _test_vsync_native_rng: PackedByteArray
var _test_vsync_tick := -1
var _test_vsync_max_fps := -1
var _test_vsync_low_processor_usage := false


func _run() -> void:
	_saved_worker_env = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	var unchanged := true
	for path in _TEST_VSYNC_BASELINES:
		var actual := FileAccess.get_sha256(str(path)).to_upper()
		var expected := str(_TEST_VSYNC_BASELINES[path])
		_test_vsync_sources.append({"path": path, "actual": actual, "expected": expected, "unchanged": actual == expected})
		_expect(actual == expected, "VSync diagnostic baseline source: " + str(path))
		unchanged = unchanged and actual == expected
	if not unchanged:
		await _finish()
		return
	await super._run()


func _finish() -> void:
	if is_instance_valid(_main) and is_instance_valid(_owner) and is_instance_valid(_kernel):
		_test_vsync_authority = _authority_bytes()
		_test_vsync_native_rng = _test_vsync_rng_bytes()
		_test_vsync_tick = int(_kernel.call("current_tick"))
		_test_vsync_max_fps = Engine.max_fps
		_test_vsync_low_processor_usage = OS.low_processor_usage_mode
		var window_id := root.get_window_id()
		_test_vsync_original_mode = DisplayServer.window_get_vsync_mode(window_id)
		_expect(_test_vsync_tick == 1 and int((_flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) == 0, "VSync diagnostic starts at the existing paused first committed tick")
		var cohorts: Array[Dictionary] = []
		await _test_vsync_settle()
		cohorts.append(await _test_vsync_measure("current_vsync", _test_vsync_original_mode))
		_test_vsync_check_authority("after current VSync cohort")
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED, window_id)
		await _test_vsync_settle()
		var observed_disabled := DisplayServer.window_get_vsync_mode(window_id)
		var request_applied := observed_disabled == DisplayServer.VSYNC_DISABLED
		cohorts.append(await _test_vsync_measure("requested_vsync_disabled", DisplayServer.VSYNC_DISABLED))
		_test_vsync_check_authority("after requested disabled VSync cohort")
		DisplayServer.window_set_vsync_mode(_test_vsync_original_mode, window_id)
		await _test_vsync_settle()
		_expect(DisplayServer.window_get_vsync_mode(window_id) == _test_vsync_original_mode, "original actual VSync mode is restored exactly")
		cohorts.append(await _test_vsync_measure("restored_original_vsync", _test_vsync_original_mode))
		_test_vsync_check_authority("after restored VSync cohort")
		_expect(DisplayServer.window_get_vsync_mode(window_id) == _test_vsync_original_mode, "restored VSync remains unchanged through final cohort")
		_report["paused_vsync_cost_profile"] = {
			"evidence_class": "ACTUAL_MAIN_PAUSED_DIAGNOSTIC_VSYNC_COMPONENT",
			"source_binding": _test_vsync_sources, "fixture_source_sha256": FileAccess.get_sha256(get_script().resource_path),
			"display_server_backend": DisplayServer.get_name(), "window_id": window_id,
			"original_vsync_mode": _test_vsync_original_mode, "requested_vsync_mode": DisplayServer.VSYNC_DISABLED, "observed_requested_vsync_mode": observed_disabled,
			"request_applied": request_applied,
			"intervention_status": "NOT_APPLIED_NO_CONCLUSION" if not request_applied else ("ALREADY_DISABLED_NO_MODE_CHANGE" if _test_vsync_original_mode == DisplayServer.VSYNC_DISABLED else "APPLIED_DIAGNOSTIC_ONLY"),
			"sample_count_per_cohort": _TEST_VSYNC_SAMPLE_COUNT, "cohorts": cohorts,
			"engine_max_fps_unchanged": Engine.max_fps == _test_vsync_max_fps,
			"os_low_processor_usage_mode_unchanged": OS.low_processor_usage_mode == _test_vsync_low_processor_usage,
			"authority_sha256_before": _test_vsync_hash(_test_vsync_authority), "authority_sha256_after": _test_vsync_hash(_authority_bytes()),
			"native_rng_sha256_before": _test_vsync_hash(_test_vsync_native_rng), "native_rng_sha256_after": _test_vsync_hash(_test_vsync_rng_bytes()),
			"tick_before": _test_vsync_tick, "tick_after": int(_kernel.call("current_tick")),
			"zero_pixel_readbacks": true, "no_node_hiding": true, "no_os_focus_input": true,
			"performance_acceptance": false, "matched_performance_acceptance": false, "production_visual_acceptance": false,
			"scope": "Three sequential diagnostic cohorts in the same actual paused Main. Only the current Window VSync mode is requested and restored; max_fps and low_processor_usage_mode are read only. Unsupported renderer fallback is reported without a disabled-mode conclusion.",
			"not_covered": ["natural active attack", "physical display refresh", "matched randomized performance acceptance", "focus-controlled comparison", "production VSync policy change"],
		}
	else:
		_report["paused_vsync_cost_profile"] = {"source_binding": _test_vsync_sources, "not_run": true, "performance_acceptance": false}
	print("V076_ACTUAL_MAIN_PAUSED_VSYNC_COST_PROFILE|status=%s" % ("PASS" if _failures.is_empty() else "FAIL"))
	await super._finish()


func _test_vsync_measure(label: String, requested_mode: int) -> Dictionary:
	var samples: Array[Dictionary] = []
	var intervals: Array[int] = []
	var window_before := _test_vsync_window_state(requested_mode)
	var counters_before := _test_vsync_counters()
	var began := Time.get_ticks_usec()
	var previous := began
	for unused in range(_TEST_VSYNC_SAMPLE_COUNT):
		await process_frame
		var now := Time.get_ticks_usec()
		intervals.append(now - previous)
		previous = now
		samples.append({"elapsed_usec": now - began, "interval_usec": intervals.back(), "engine_counters": _test_vsync_counters(), "window_has_focus": root.has_focus()})
	var ended := Time.get_ticks_usec()
	var counters_after := _test_vsync_counters()
	var elapsed := maxi(1, ended - began)
	var process_delta := int(counters_after["process_frames"]) - int(counters_before["process_frames"])
	var drawn_delta := int(counters_after["frames_drawn"]) - int(counters_before["frames_drawn"])
	intervals.sort()
	return {"label": label, "window_before": window_before, "window_after": _test_vsync_window_state(requested_mode), "retained_sample_count": samples.size(), "engine_counters_begin": counters_before, "engine_counters_end": counters_after, "engine_process_delta": process_delta, "engine_drawn_delta": drawn_delta, "engine_physics_delta": int(counters_after["physics_frames"]) - int(counters_before["physics_frames"]), "wall_usec": elapsed, "engine_process_fps": float(process_delta) * 1000000.0 / elapsed, "engine_drawn_fps": float(drawn_delta) * 1000000.0 / elapsed, "process_interval_p95_usec": intervals[clampi(ceili(intervals.size() * 0.95) - 1, 0, intervals.size() - 1)], "process_interval_max_usec": intervals.back(), "samples": samples}


func _test_vsync_window_state(requested_mode: int) -> Dictionary:
	var observed := DisplayServer.window_get_vsync_mode(root.get_window_id())
	return {"display_server_backend": DisplayServer.get_name(), "window_id": root.get_window_id(), "window_has_focus": root.has_focus(), "original_vsync_mode": _test_vsync_original_mode, "requested_vsync_mode": requested_mode, "observed_vsync_mode": observed, "request_applied": observed == requested_mode, "engine_max_fps": Engine.max_fps, "os_low_processor_usage_mode": OS.low_processor_usage_mode}


func _test_vsync_counters() -> Dictionary:
	return {"process_frames": Engine.get_process_frames(), "frames_drawn": Engine.get_frames_drawn(), "physics_frames": Engine.get_physics_frames()}


func _test_vsync_rng_bytes() -> PackedByteArray:
	var cursors := {}
	for actor in (_owner.get("_dbg_by_player") as Dictionary):
		var native := (_owner.get("_dbg_by_player") as Dictionary)[actor] as Object
		var state := native.get("_state") as Dictionary
		cursors[actor] = {"starter_rng": state.get("starter_rng"), "reshuffle_rng": state.get("reshuffle_rng")}
	return var_to_bytes(cursors)


func _test_vsync_check_authority(label: String) -> void:
	_expect(_authority_bytes() == _test_vsync_authority and _test_vsync_rng_bytes() == _test_vsync_native_rng and int(_kernel.call("current_tick")) == _test_vsync_tick, label + ": complete authority/native RNG/tick unchanged")
	_expect(Engine.max_fps == _test_vsync_max_fps and OS.low_processor_usage_mode == _test_vsync_low_processor_usage, label + ": other frame settings remain unchanged")


func _test_vsync_hash(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()


func _test_vsync_settle() -> void:
	await process_frame
	await process_frame
