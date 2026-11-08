extends "res://tests/v076_natural_first_chapter_capture.gd"

## Formal Main, a genuinely completed first chapter, and normal result buttons.
## The overlapping sibling is explicitly a UI-only Window ordering probe, not
## a combat event. Full natural third-chapter replay remains a separate gate.
var _modal_checks := 0
var _modal_passed := 0
var _modal_status := "INCOMPLETE"
var _modal_observations: Array[Dictionary] = []
var _modal_pointer: Array[Dictionary] = []
var _modal_probe: Window


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 120000
	_loop_phase_budget_ms = 30000
	_loop_mode = "one_batch"
	_loop_strategy = "economy"
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
	var requested := _loop_argument("--loop-window", "1600x960")
	if requested not in ["1280x800", "1600x960"]:
		_fail("modal UI supports only 1280x800 or 1600x960")
		await _finish()
		return
	_chapter_visual_size = Vector2i(1280, 800) if requested == "1280x800" else Vector2i(1600, 960)
	_capture_root = OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
		_fail("an explicit guarded E evidence root is required")
		_capture_root = ""
		await _finish()
		return
	if DisplayServer.get_name() == "headless" or FileAccess.file_exists(_capture_root.path_join("manifest.json")):
		_fail("a headed isolated run and a new evidence directory are required")
		_capture_root = ""
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("modal UI evidence directory is unavailable")
		await _finish()
		return
	root.size = _chapter_visual_size
	root.content_scale_size = _chapter_visual_size
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("formal Main is unavailable")
		await _finish()
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	if not _chapter_bind_main() or not await _chapter_open_from_root_menu():
		await _finish()
		return
	_chapter_baseline_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	if not await _chapter_start_selected() or not await _chapter_drive_goal(1):
		await _finish()
		return
	await _frames(4)
	var result := _chapter_snapshot()
	var saved_progress := (result.get("progress", {}) as Dictionary).duplicate(true)
	var first_completion := ((saved_progress.get("completed_by_chapter", {}) as Dictionary).get(FIRST_ID, {}) as Dictionary)
	if not _modal_expect(not first_completion.is_empty(), "first completion is backed by the natural legal goal and production disk save"):
		await _finish()
		return
	if not _observe_result_window("natural_first_completion"):
		await _finish()
		return
	await _chapter_capture_still("actual_first_result_window")
	var original_main := _application.get_instance_id()
	if not await _modal_click(_chapter_coordinator.call("get_result_button", "continue") as Button, "continue_completed_lesson"):
		await _finish()
		return
	await _frames(3)
	var hidden_result := (_chapter_coordinator.call("get_result_button", "retry") as Button).get_window()
	_modal_expect(not hidden_result.visible and _application.get_instance_id() == original_main, "continue hides only the result Window and keeps the exact existing Main")
	_modal_expect((_chapter_snapshot().get("progress", {}) as Dictionary) == saved_progress, "continue preserves the exact saved chapter progress")
	_create_ordering_probe()
	await _frames(3)
	var probe_id := _modal_probe.get_instance_id()
	if not await _loop_click(_chapter_coordinator.call("abort_button") as Button, "actual_chapter_exit_confirmation"):
		_fail("normal chapter exit-confirmation action was unavailable")
		await _finish()
		return
	await _frames(4)
	if not _observe_result_window("exit_confirmation_above_sibling_window"):
		await _finish()
		return
	_modal_expect(is_instance_valid(_modal_probe) and _modal_probe.visible and _modal_probe.get_instance_id() == probe_id, "showing the modal preserves the visible sibling Window and its identity")
	var surface: Control = _screen.get("_combat_surface") as Control
	if not _modal_expect(is_instance_valid(surface) and surface.has_method("_focus_observatory_popup"), "actual production Surface exposes the late-popup focus guard"):
		await _finish()
		return
	# Reproduce a late combat visibility callback using a UI-only Window, then
	# send the ordinary pointer gesture to the retained real chapter modal.
	_modal_probe.grab_focus()
	surface.call("_focus_observatory_popup", _modal_probe)
	await _frames(3)
	var active_modal := (_chapter_coordinator.call("get_result_button", "continue") as Button).get_window()
	_modal_expect(active_modal.has_focus() and not _modal_probe.has_focus() and _modal_probe.visible, "late production combat focus yields to the active exclusive modal without hiding retained views")
	await _chapter_capture_still("actual_exit_modal_above_ui_ordering_probe")
	if not await _modal_click(_chapter_coordinator.call("get_result_button", "continue") as Button, "cancel_exit_preserve_sibling"):
		await _finish()
		return
	await _frames(3)
	_modal_expect(str(_chapter_snapshot().get("status", "")) == "completed_continuing" and is_instance_valid(_modal_probe) and _modal_probe.visible, "cancel exit restores the preceding lesson status without hiding the sibling Window")
	# The probe is test-owned UI only. Removing it does not touch combat surfaces.
	_modal_probe.hide()
	if not await _loop_click(_chapter_coordinator.call("abort_button") as Button, "actual_retry_confirmation"):
		_fail("normal retry confirmation could not be opened")
		await _finish()
		return
	await _frames(3)
	if not await _modal_click(_chapter_coordinator.call("get_result_button", "retry") as Button, "actual_native_result_retry"):
		await _finish()
		return
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	while Time.get_ticks_msec() < deadline and (not is_instance_valid(current_scene) or current_scene.get_instance_id() == original_main):
		await process_frame
	await _frames(8)
	if not _chapter_bind_main():
		await _finish()
		return
	_modal_expect(_application.get_instance_id() != original_main and str(_runtime.call("phase")) == "idle", "result retry creates a fresh formal Main with idle authority")
	_modal_expect((_chapter_snapshot().get("progress", {}) as Dictionary) == saved_progress and int(_chapter_snapshot().get("progress_load_count", 0)) >= 1, "fresh Main reloads the exact saved first completion")
	_modal_expect(not is_instance_valid(_modal_probe), "scene replacement releases the old test-owned Window rather than orphaning it")
	var new_result_button := _chapter_coordinator.call("get_result_button", "retry") as Button
	var new_result := new_result_button.get_window()
	_modal_expect(not new_result_button.is_visible_in_tree() and (new_result == root or (new_result.name == "ChapterResultWindow" and not new_result.visible)), "fresh Main has no visible modal and does not eagerly create an OS subwindow")
	await _chapter_capture_still("actual_modal_retry_fresh_selector")
	if _failures.is_empty():
		_modal_status = "PASS"
	await _finish()


func _create_ordering_probe() -> void:
	_modal_probe = Window.new()
	_modal_probe.name = "ChapterModalOrderingProbe"
	_modal_probe.visible = false
	_modal_probe.title = "UI-only ordering probe; no combat receipt"
	_modal_probe.exclusive = false
	_modal_probe.size = Vector2i(440, 400)
	_application.add_child(_modal_probe)
	_modal_probe.position = Vector2i(_chapter_visual_size.x / 2 - 100, 240)
	var color := ColorRect.new()
	color.color = Color(0.22, 0.055, 0.14, 1.0)
	color.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_probe.add_child(color)
	_modal_probe.show()


func _loop_control_live(control: Control) -> bool:
	if not is_instance_valid(control) or not control.is_inside_tree() or not control.is_visible_in_tree() or control.is_queued_for_deletion() or control.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return false
	var window := control.get_window()
	if window == root:
		return super._loop_control_live(control)
	if not window.visible or not window.is_embedded() or (control is Button and (control as Button).disabled):
		return false
	# Control global rectangles are local to their owning Window, not the root.
	var local_rect := control.get_global_rect()
	if not local_rect.has_area() or not window.get_visible_rect().encloses(local_rect):
		return false
	if not root.get_visible_rect().encloses(Rect2(Vector2(window.position), Vector2(window.size))):
		return false
	var ancestor := control.get_parent()
	while ancestor != null and ancestor != window:
		if ancestor is Control and (ancestor as Control).clip_contents and not (ancestor as Control).get_global_rect().encloses(local_rect):
			return false
		ancestor = ancestor.get_parent()
	return true

func _observe_result_window(stage: String) -> bool:
	var button := _chapter_coordinator.call("get_result_button", "retry") as Button
	if not _modal_expect(button != null, stage + " exposes the real production result button"):
		return false
	var window := button.get_window()
	if not _modal_expect(window != root and window.name == "ChapterResultWindow" and window.visible, stage + " is a visible Window rather than an underlying CanvasLayer panel"):
		return false
	_modal_expect(window.transient and window.exclusive and window.is_embedded(), stage + " uses the embedded transient exclusive Window contract")
	var window_rect := Rect2(Vector2(window.position), Vector2(window.size))
	_modal_expect(root.get_visible_rect().encloses(window_rect), stage + " actual result Window fits inside the current main viewport")
	var labels: Array[Dictionary] = []
	var panel := button.get_parent().get_parent() as Control
	# The result column has one Label, followed by the three existing actions.
	if panel != null:
		for candidate in panel.find_children("*", "Label", true, false):
			var text := candidate as Label
			labels.append({"text": text.text, "rect": str(text.get_global_rect()), "minimum": str(text.get_combined_minimum_size())})
			_modal_expect(text.get_global_rect().size.y >= text.get_combined_minimum_size().y and window.get_visible_rect().encloses(text.get_global_rect()), stage + " complete result text fits inside the actual Window")
	var actions: Dictionary = {}
	for action in ["retry", "chapters", "continue"]:
		var target := _chapter_coordinator.call("get_result_button", action) as Button
		var valid := target != null and target.is_visible_in_tree() and not target.disabled and target.get_window() == window and window.get_visible_rect().encloses(target.get_global_rect())
		_modal_expect(valid, stage + " keeps the actual " + action + " action inside the modal")
		actions[action] = str(target.get_global_rect()) if target != null else "missing"
	_modal_observations.append({"stage": stage, "window": str(window_rect), "embedded": window.is_embedded(), "transient": window.transient, "exclusive": window.exclusive, "labels": labels, "actions": actions, "status": _chapter_snapshot().get("status", "")})
	return _failures.is_empty()


func _modal_click(button: Button, purpose: String) -> bool:
	if not is_instance_valid(button) or not button.is_visible_in_tree() or button.disabled:
		_fail("native result button is unavailable: " + purpose)
		return false
	var window := button.get_window()
	if window == root or not window.visible:
		_fail("native result action is not inside the visible modal: " + purpose)
		return false
	var observed := {"down": 0, "up": 0, "pressed": 0}
	var gui := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var key := "down" if (event as InputEventMouseButton).pressed else "up"
			observed[key] = int(observed[key]) + 1
	var pressed := func() -> void: observed["pressed"] = int(observed["pressed"]) + 1
	button.gui_input.connect(gui)
	button.pressed.connect(pressed)
	var local := button.get_global_rect().get_center()
	var root_position := Vector2(window.position) + local
	var window_events: Array[Dictionary] = []
	var on_window_input := func(input: InputEvent) -> void:
		if input is InputEventMouse:
			window_events.append({"class": input.get_class(), "position": str((input as InputEventMouse).position), "button": (input as InputEventMouseButton).button_index if input is InputEventMouseButton else 0, "pressed": (input as InputEventMouseButton).pressed if input is InputEventMouseButton else false})
	window.window_input.connect(on_window_input)
	var target_geometry := {"window_path": str(window.get_path()), "window_position": str(window.position), "window_size": str(window.size), "embedded": window.is_embedded(), "input_disabled": window.is_input_disabled(), "button_path": str(button.get_path()), "button_mouse_filter": button.mouse_filter, "button_local_rect": str(button.get_global_rect())}
	var motion := InputEventMouseMotion.new()
	# Route through the embedder so it performs actual subwindow hit testing
	# and updates the child Window's mouse-over state before GUI delivery.
	motion.position = root_position
	motion.global_position = root_position
	Input.parse_input_event(motion)
	await process_frame
	var hovered := window.gui_get_hovered_control()
	var hover_ready := is_instance_valid(hovered) and (hovered == button or button.is_ancestor_of(hovered))
	var root_hovered := root.gui_get_hovered_control()
	var hover_geometry := {"window_hovered_path": str(hovered.get_path()) if is_instance_valid(hovered) else "none", "root_hovered_path": str(root_hovered.get_path()) if is_instance_valid(root_hovered) else "none", "window_mouse_position": str(window.get_mouse_position()), "root_mouse_position": str(root.get_mouse_position())}
	if hover_ready:
		for held in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = root_position
			event.global_position = root_position
			event.button_index = MOUSE_BUTTON_LEFT
			event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
			event.pressed = held
			Input.parse_input_event(event)
			await process_frame
	if is_instance_valid(button):
		if button.gui_input.is_connected(gui):
			button.gui_input.disconnect(gui)
		if button.pressed.is_connected(pressed):
			button.pressed.disconnect(pressed)
	if is_instance_valid(window) and window.window_input.is_connected(on_window_input):
		window.window_input.disconnect(on_window_input)
	var ok := hover_ready and int(observed["down"]) == 1 and int(observed["up"]) == 1 and int(observed["pressed"]) == 1
	_modal_pointer.append({"purpose": purpose, "dispatch": "actual_modal_Input.parse_input_event_embedder_coordinates_not_OS", "position": str(local), "root_position": str(root_position), "target_geometry": target_geometry, "hover_geometry": hover_geometry, "actual_window_input_events": window_events, "hover_ready": hover_ready, "observed": observed.duplicate(true), "accepted": ok})
	return _modal_expect(ok, purpose + " receives exactly one normal GUI down/up/pressed sequence")


func _modal_expect(condition: bool, reason: String) -> bool:
	_modal_checks += 1
	if condition:
		_modal_passed += 1
	else:
		_fail(reason)
	return condition


func _capture_result_failure_geometry(stage: String) -> void:
	if not is_instance_valid(_chapter_coordinator):
		return
	var controls: Array[Dictionary] = []
	for action in ["retry", "chapters", "continue"]:
		var control := _chapter_coordinator.call("get_result_button", action) as Button
		if not is_instance_valid(control):
			controls.append({"action": action, "instance_valid": false})
			continue
		var window := control.get_window()
		var local := control.get_global_rect()
		var ancestors: Array[Dictionary] = []
		var ancestor := control.get_parent()
		while ancestor != null and ancestor != window:
			if ancestor is Control:
				var parent := ancestor as Control
				ancestors.append({"path": str(parent.get_path()), "visible": parent.visible, "visible_in_tree": parent.is_visible_in_tree(), "clip": parent.clip_contents, "rect": str(parent.get_global_rect()), "clips_button": parent.clip_contents and not parent.get_global_rect().encloses(local)})
			ancestor = ancestor.get_parent()
		controls.append({"action": action, "path": str(control.get_path()), "inside_tree": control.is_inside_tree(), "visible": control.visible, "visible_in_tree": control.is_visible_in_tree(), "queued_for_deletion": control.is_queued_for_deletion(), "disabled": control.disabled, "mouse_filter": control.mouse_filter, "local_rect": str(local), "minimum": str(control.get_combined_minimum_size()), "has_area": local.has_area(), "window_class": window.get_class(), "window_path": str(window.get_path()), "window_is_root": window == root, "window_visible": window.visible, "window_inside_tree": window.is_inside_tree(), "window_embedded": window.is_embedded(), "window_exclusive": window.exclusive, "window_transient": window.transient, "window_position": str(window.position), "window_size": str(window.size), "window_visible_rect": str(window.get_visible_rect()), "window_local_contains_button": window.get_visible_rect().encloses(local), "root_contains_window": root.get_visible_rect().encloses(Rect2(Vector2(window.position), Vector2(window.size))), "ancestors": ancestors})
	var observation := {"stage": stage, "root_size": str(root.size), "root_visible_rect": str(root.get_visible_rect()), "root_embeds_subwindows": root.gui_embed_subwindows, "chapter_status": _chapter_snapshot().get("status", ""), "controls": controls}
	_modal_observations.append(observation)
	print("V076_ACTUAL_CHAPTER_MODAL_GEOMETRY|" + JSON.stringify(observation))

func _finish() -> void:
	if _finished:
		return
	_finished = true
	if not _failures.is_empty() and is_instance_valid(_application):
		_capture_result_failure_geometry("failure_finish_immediate")
		await _frames(3)
		_capture_result_failure_geometry("failure_finish_after_three_frames")
		await _chapter_capture_still("actual_modal_failure_finish_layout")
	if _modal_status != "PASS" or not _failures.is_empty():
		_modal_status = "FAIL"
	var report := {"schema": "V076ActualChapterModalWindowLayoutV1", "status": _modal_status, "checks": _modal_checks + _chapter_checks, "passed_checks": _modal_passed + _chapter_passed_checks, "failures": _failures, "elapsed_msec": Time.get_ticks_msec() - _started_msec, "viewport": str(_chapter_visual_size), "formal_main_used": true, "first_goal_natural": not _chapter_attempts.is_empty(), "third_goal_natural": false, "sibling_is_ui_ordering_probe": true, "combat_fixture_created": false, "OS_input_used": false, "visual_acceptance": false, "human_green": false, "result_windows": _modal_observations, "modal_pointer": _modal_pointer, "normal_root_pointer": _input_trace, "natural_first_attempts": _chapter_attempts, "stills": _chapter_stills}
	if not _capture_root.is_empty():
		var output := FileAccess.open(_capture_root.path_join("manifest.json"), FileAccess.WRITE)
		if output != null:
			output.store_string(JSON.stringify(_json_safe(report), "\t"))
			output.close()
	print("V076_ACTUAL_CHAPTER_MODAL_UI|status=%s|checks=%d|failures=%d|elapsed_msec=%d|third_goal_natural=false|visual_acceptance=false" % [_modal_status, _modal_checks + _chapter_checks, _failures.size(), Time.get_ticks_msec() - _started_msec])
	if is_instance_valid(current_scene):
		var ending := current_scene
		current_scene = null
		ending.queue_free()
	await _frames(2)
	quit(0 if _modal_status == "PASS" else 1)