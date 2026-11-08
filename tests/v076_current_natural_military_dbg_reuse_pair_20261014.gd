extends "res://tests/v076_current_natural_military_window_slice.gd"

# UNAPPLIED test-only draft. Main/seed/strategy/authority route are inherited.
# No production UI, authority, intent, resource, or pixel-capture changes.
func _battle_wait_pause_ready() -> bool:
	var wait_end := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	for attempt in range(12):
		var button := _visible_button("PauseButton")
		var coach := _screen.find_child("CoachRoot", true, false) as Control
		while Time.get_ticks_msec() < wait_end and ((is_instance_valid(coach) and coach.is_visible_in_tree()) or not is_instance_valid(button) or not _loop_control_live(button)):
			await process_frame
			button = _visible_button("PauseButton")
			coach = _screen.find_child("CoachRoot", true, false) as Control
		if Time.get_ticks_msec() >= wait_end:
			_input_trace.append({"purpose": "pause_test_only_wait_timeout", "attempt": attempt + 1, "coach_visible": is_instance_valid(coach) and coach.is_visible_in_tree(), "button_path": str(button.get_path()) if is_instance_valid(button) else "", "button_rect": _json_safe(button.get_global_rect()) if is_instance_valid(button) else {}, "hover_path": str(root.gui_get_hovered_control().get_path()) if is_instance_valid(root.gui_get_hovered_control()) else "", "wall_msec": Time.get_ticks_msec() - _started_msec})
			return false
		var before := button.get_global_rect()
		var id_before := button.get_instance_id()
		_push_mouse_motion(before.get_center(), Vector2.ZERO)
		await _frames(3)
		var hover := root.gui_get_hovered_control()
		var live := is_instance_valid(button) and _loop_control_live(button)
		var after := button.get_global_rect() if live else Rect2()
		var leased := live and button.get_instance_id() == id_before and before.is_equal_approx(after) and is_instance_valid(hover) and (hover == button or button.is_ancestor_of(hover))
		var hover_path := str(hover.get_path()) if is_instance_valid(hover) else ""
		# A second frame must retain the same lease; no button event is sent here.
		await process_frame
		hover = root.gui_get_hovered_control()
		leased = leased and is_instance_valid(button) and _loop_control_live(button) and after.is_equal_approx(button.get_global_rect()) and is_instance_valid(hover) and (hover == button or button.is_ancestor_of(hover))
		_input_trace.append({"purpose": "pause_test_only_gui_lease_probe", "attempt": attempt + 1, "coach_visible": is_instance_valid(coach) and coach.is_visible_in_tree(), "leased": leased, "button_path": str(button.get_path()) if is_instance_valid(button) else "", "hover_path": hover_path, "hover_path_after_stable_frame": str(hover.get_path()) if is_instance_valid(hover) else "", "rect_before": _json_safe(before), "rect_after": _json_safe(after), "wall_msec": Time.get_ticks_msec() - _started_msec})
		if leased:
			return true
		await _frames(4)
	return false

func _loop_set_speed(name: String, multiplier: int) -> bool:
	if name != "PauseButton":
		return await super._loop_set_speed(name, multiplier)
	var wait_end := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	for attempt in range(12):
		if Time.get_ticks_msec() >= wait_end:
			break
		var pace := _screen.get("_pacing_state") as Dictionary
		if int(pace.get("effective_multiplier", -1)) == multiplier:
			return true
		if not await _battle_wait_pause_ready():
			return false
		var button := _visible_button(name)
		var trace_start := _input_trace.size()
		var delivered := await _loop_click(button, "normal_%s" % name)
		pace = _screen.get("_pacing_state") as Dictionary
		if int(pace.get("effective_multiplier", -1)) == multiplier:
			return true
		if delivered:
			var receipt_end := mini(_deadline_msec, Time.get_ticks_msec() + 20000)
			while Time.get_ticks_msec() < receipt_end:
				pace = _screen.get("_pacing_state") as Dictionary
				if int(pace.get("effective_multiplier", -1)) == multiplier:
					return true
				await process_frame
			return false
		# Retry only a pre-down failure. Any observed press or dispatched release
		# terminates retry; there is no compensation intent or repeated button call.
		var no_down := _input_trace.size() == trace_start
		if _input_trace.size() > trace_start:
			var last := _input_trace.back() as Dictionary
			no_down = str(last.get("purpose", "")) == "normal_%s" % name and int(last.get("mouse_down", 0)) == 0 and int(last.get("button_down", 0)) == 0 and int(last.get("pressed", 0)) == 0 and not bool(last.get("mouse_release_dispatched", false))
		_input_trace.append({"purpose": "pause_test_only_zero_down_retry_decision", "attempt": attempt + 1, "retry_permitted": no_down, "wall_msec": Time.get_ticks_msec() - _started_msec})
		if not no_down:
			return false
		await _frames(4)
	_input_trace.append({"purpose": "pause_test_only_click_budget_exhausted", "max_attempts": 12, "wall_msec": Time.get_ticks_msec() - _started_msec})
	return false
