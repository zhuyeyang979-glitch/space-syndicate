extends "res://tests/v076_natural_local_army_readability_recovery_capture_v3.gd"

## Focused real-entry diagnostic, not a military or whole-loop acceptance run.
## Opens the existing unlocked C4 through Main's menu and normal Start/Pause.
## Its only subsequent inputs are the actual goal toggle, scroll and Close.
const GOAL_PROBE_SCHEMA := "V076NaturalChapterGoalInputProbeV1"
var _gp_stage := "startup"
var _gp_attempts: Array[Dictionary] = []


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 45000
	_loop_phase_budget_ms = 10000
	_loop_mode = "chapter_military_assault"
	_loop_strategy = "combat"
	_loop_players = 4
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
	var size_argument := _loop_argument("--loop-window", "1280x800")
	_chapter_visual_size = Vector2i(1280, 800) if size_argument == "1280x800" else Vector2i(1600, 960)
	if size_argument not in ["1280x800", "1600x960"]:
		_fail("focused goal probe supports existing two viewport sizes")
	for path: String in RD_BINDINGS:
		if FileAccess.get_sha256("res://" + path).to_upper() != str(RD_BINDINGS[path]):
			_fail("focused goal probe current readability source differs: " + path)
	for flag: String in X_FLAGS:
		if OS.get_environment(flag) != str(X_FLAGS[flag]):
			_fail("focused goal probe actual normal launch flag differs: " + flag)
	for path: String in X_PATHS:
		_x_sources[path] = FileAccess.get_sha256("res://" + path).to_upper()
	_capture_root = OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if (not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/")
		or DisplayServer.get_name() == "headless" or FileAccess.file_exists(_capture_root.path_join("goal-input-probe.json"))):
		_fail("focused goal probe needs headed Hidden Main and a fresh guarded E evidence path")
		_capture_root = ""
	if not _failures.is_empty():
		await _gp_finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("focused goal probe E evidence unavailable")
		await _gp_finish()
		return
	root.size = _chapter_visual_size
	root.content_scale_size = _chapter_visual_size
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("focused goal probe formal Main unavailable")
		await _gp_finish()
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	_gp_stage = "real_main_menu_and_chapter_start"
	if not _chapter_bind_main() or not await _chapter_open_from_root_menu() or not await _chapter_start_selected():
		_fail("focused goal probe could not legally start and pause unlocked C4")
		await _gp_finish()
		return
	var ui_start := Time.get_ticks_msec()
	var ui_deadline := mini(_deadline_msec, ui_start + 10000)
	var before := _x_authority()
	var progress := (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var layout := _chapter_coordinator.get("_goal_readable_layout") as Control
	var toggle := layout.find_child("ChapterGoalToggleButton", true, false) as Button if is_instance_valid(layout) else null
	var close := layout.find_child("ChapterGoalCloseButton", true, false) as Button if is_instance_valid(layout) else null
	var scroll := layout.find_child("ChapterGoalScroll", true, false) as ScrollContainer if is_instance_valid(layout) else null
	if not _chapter_expect(toggle != null and close != null and scroll != null,
		"focused goal probe reaches the real existing goal controls"):
		await _gp_finish()
		return
	for cycle in range(2):
		var use_wheel := cycle == 1
		_gp_stage = "open_before_wheel" if not use_wheel else "open_before_scroll"
		if not await _loop_click(toggle, "normal_readability_probe_" + _gp_stage):
			await _gp_finish()
			return
		await _frames(3)
		if not _chapter_expect(bool((layout.call("layout_snapshot") as Dictionary).get("expanded", false)),
			"focused real goal toggle opens detail"):
			await _gp_finish()
			return
		if use_wheel:
			_gp_stage = "actual_goal_wheel_scroll"
			if not await _rd_scroll_to_bottom(scroll, "normal_readability_probe_scroll"):
				await _gp_finish()
				return
		_gp_stage = "close_without_wheel" if not use_wheel else "close_after_wheel"
		var ok := await _loop_click(close, "normal_readability_probe_" + _gp_stage)
		_gp_attempts.append({"stage": _gp_stage, "actual_gui_click": ok,
			"layout_after": layout.call("layout_snapshot"), "frame": Engine.get_process_frames()})
		if not ok:
			await _gp_finish()
			return
		await _frames(2)
		if not _chapter_expect(not bool((layout.call("layout_snapshot") as Dictionary).get("expanded", true)),
			"focused real Close button collapses detail"):
			await _gp_finish()
			return
		if Time.get_ticks_msec() > ui_deadline:
			_fail("focused goal UI experiment exceeded unchanged 10-second input budget")
			await _gp_finish()
			return
	_gp_stage = "paused_authority_after_both_goal_cycles"
	if not _chapter_expect(before == _x_authority()
		and progress == (_chapter_snapshot().get("progress", {}) as Dictionary),
		"focused real goal reading leaves paused authoritative world and disk progress unchanged"):
		await _gp_finish()
		return
	_x_recovery["probe_ui_elapsed_msec"] = Time.get_ticks_msec() - ui_start
	_gp_stage = "complete"
	await _gp_finish()


func _gp_finish() -> void:
	if _finished:
		return
	_finished = true
	var report := {"schema": GOAL_PROBE_SCHEMA, "status": "PASS" if _failures.is_empty() else "FAIL",
		"stage": _gp_stage, "main_scene": MAIN_SCENE, "actual_source_bindings": _x_sources,
		"actual_driver_sha256": FileAccess.get_sha256(get_script().resource_path()),
		"normal_table_flag": OS.get_environment("V076_EXPANDED_PLAYFIELD_LAYOUT"),
		"elapsed_wall_msec": Time.get_ticks_msec() - _started_msec,
		"post_start_ui_budget_msec": 10000, "total_startup_and_ui_budget_msec": 45000,
		"scope": "legal unlocked C4 start and Pause; goal Close before wheel and after wheel; no purchase or mission",
		"natural_gameplay_entry": true, "military_chain_acceptance": false,
		"pixel_readbacks": 0, "fps_or_animation_acceptance": false,
		"authority_writes": 0, "direct_signals_or_rule_commands": 0,
		"checks": _chapter_checks, "passed_checks": _chapter_passed_checks,
		"input_diagnostic_rows": _rd_input_rows, "actual_goal_cycles": _gp_attempts,
		"normal_pointer_rows": _input_trace, "reading_events": _rd_events,
		"recovery": _x_recovery, "failures": _failures}
	if not _capture_root.is_empty():
		_write_json_evidence(_capture_root.path_join("goal-input-probe.json"), report)
	print("V076_NATURAL_GOAL_INPUT_PROBE|status=%s|stage=%s|cycles=%d|diagnostic_rows=%d" % [
		"PASS" if _failures.is_empty() else "FAIL", _gp_stage, _gp_attempts.size(), _rd_input_rows.size()])
	if is_instance_valid(_application):
		current_scene = null
		_application.queue_free()
		await _frames(4)
	quit(0 if _failures.is_empty() else 1)
