extends "res://tests/v076_natural_combat_animation_capture.gd"

# Short natural Main run for projection profiling. This is not a full-loop or
# animation acceptance. It uses the same visible New Game and input helpers.
func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 150000
	_no_frame_readback = true
	_accept_new_captures = false
	_capture_root = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.to_lower().begins_with("e:/") or DisplayServer.get_name() == "headless":
		_fail("headed E: evidence directory required")
		await _finish_profile({})
		return
	root.size = TEST_VIEWPORT
	root.content_scale_size = TEST_VIEWPORT
	_application = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	_screen = _application.get_node("V075GameScreen") as Control
	_flow = _application.get_node("V075RuntimeComposition")
	_runtime = _flow.get_node("V075RuntimeOwner")
	_surface = _screen.find_child("CombatSurface", true, false) as Control
	_flow.connect("receipt_ready", _on_application_receipt)
	if not await _start_from_normal_menu() or not await _wait_match_started(20000):
		_fail("normal Main New Game failed")
		await _finish_profile({})
		return
	var coach := _visible_button("CoachSkipAll")
	if coach != null:
		await _click_button(coach, "normal_coach_skip")
	await _frames(4)
	var before := _runtime.call("combat_projection_performance_snapshot") as Dictionary
	var deadline := Time.get_ticks_msec() + 120000
	var saved_resolution := false
	while Time.get_ticks_msec() < deadline:
		await process_frame
		_record_phase()
		var phase := str(_runtime.get("_phase"))
		if phase == "failed":
			_fail("natural Runtime failed")
			break
		if phase == "resolving" and not saved_resolution:
			_save_ui_input("resolving-ui-input.var")
			saved_resolution = true
		if int(_runtime.get("_batch_number")) >= 2 and phase == "submission":
			break
		if phase == "submission" or phase == "maintenance":
			await _drive_normal_actions()
	if int(_runtime.get("_batch_number")) < 2:
		_fail("first natural batch did not complete within profiling budget")
	_save_ui_input("final-ui-input.var")
	await _finish_profile({"before": before, "after": _runtime.call("combat_projection_performance_snapshot"), "flow": _flow.call("combat_frame_performance_snapshot"), "batch": int(_runtime.get("_batch_number")), "phase": str(_runtime.get("_phase"))})


func _save_ui_input(name: String) -> void:
	var data := {"evidence_class": "CAPTURED_NATURAL_MAIN_UI_PROFILE_INPUT", "natural_gameplay": false, "snapshot": (_screen.get("_v075_snapshot") as Dictionary).duplicate(true)}
	var file := FileAccess.open("%s/%s" % [_capture_root, name], FileAccess.WRITE)
	if file != null:
		file.store_var(data)
		file.close()


func _finish_profile(timing: Dictionary) -> void:
	var result := {"schema": "V076NaturalUIProjectionProfileV1", "status": "PASS" if _failures.is_empty() else "FAIL", "main_scene": MAIN_SCENE, "natural_input": true, "full_loop_pass": false, "animation_acceptance_pass": false, "pixel_capture_count": 0, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "timing": timing, "phase_trace": _phase_trace, "input_trace": _input_trace, "application_receipts": _receipt_trace, "failures": _failures}
	var file := FileAccess.open("%s/profile-manifest.json" % _capture_root, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_json_safe(result), "\t") + "\n")
		file.close()
	print("V076_NATURAL_UI_PROFILE|status=%s|full_loop_pass=false|elapsed_msec=%d" % [result.status, result.elapsed_wall_msec])
	if is_instance_valid(_application):
		_application.queue_free()
		await _frames(4)
	quit(0 if _failures.is_empty() else 1)
