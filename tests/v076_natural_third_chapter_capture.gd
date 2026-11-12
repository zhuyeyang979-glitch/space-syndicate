extends "res://tests/v076_natural_first_chapter_capture.gd"

# E-only candidate. Root must MCP-write/readback, parse, and run through the
# guarded Hidden entry. All actions use existing Main pointer/keyboard routes.
const ThirdSourceCore := preload("res://scripts/v075/monster/v075_monster_source_core.gd")
const ThirdCapacityPort := preload("res://scripts/v075/monster/v075_character_monster_capacity_port.gd")
const ThirdIdentity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const SECOND_ID := "chapter.02.normal_paid_facility"
const THIRD_ID := "chapter.03.twin_monster_families"
const NATURAL_SKILL_CARD := "monster.mirror_hunter.technology.rank_1"
const NATURAL_SKILL_ID := "skill.monster.mirror_hunter.refracted_weak_ray"
const NATURAL_SKILL_KIND := "combat.monster_private_skill.request"

var _third_skill_probe_mode := false
var _third_skill_deploy_queued := false
var _third_skill_probe: Dictionary = {"stage": "setup", "covered": false}

var _third_purchases: Array[Dictionary] = []
var _third_owned_by_id: Dictionary = {}
var _third_draw_by_id: Dictionary = {}
var _third_visible_by_id: Dictionary = {}
var _third_lifecycle: Array[Dictionary] = []
var _third_holds: Dictionary = {}
var _third_decisions: Array[Dictionary] = []
var _third_completions: Array[Dictionary] = []
var _third_capacity_evidence: Array[Dictionary] = []
var _third_source_evidence: Array[Dictionary] = []
var _third_batch_count := 0
var _third_attempt_purchase_start := 0
var _third_attempt_lifecycle_start := 0
var _third_retry_genesis_verified := false
var _third_goal_replay_verified := false
var _third_standard_reset_verified := false
var _third_input_diagnostics: Array[Dictionary] = []
var _third_free_start_evidence: Dictionary = {}
var _third_current_attempt := 0
var _third_attempt_leases: Array[Dictionary] = []


func _third_rect_data(rect: Rect2) -> Dictionary:
	return {"x": rect.position.x, "y": rect.position.y, "width": rect.size.x, "height": rect.size.y}


func _third_control_diagnostic(control: Control) -> Dictionary:
	if not is_instance_valid(control):
		return {"exists": false}
	var rect := control.get_global_rect()
	var ancestors: Array[Dictionary] = []
	var ancestor := control.get_parent()
	while ancestor != null:
		if ancestor is Control:
			var clip := ancestor as Control
			var ancestor_row := {"path": str(clip.get_path()), "class": clip.get_class(), "visible": clip.is_visible_in_tree(), "mouse_filter": clip.mouse_filter, "clip_contents": clip.clip_contents, "rect": _third_rect_data(clip.get_global_rect()), "encloses_control": clip.get_global_rect().encloses(rect)}
			if clip is ScrollContainer:
				ancestor_row["scroll_horizontal"] = (clip as ScrollContainer).scroll_horizontal
				ancestor_row["scroll_vertical"] = (clip as ScrollContainer).scroll_vertical
			ancestors.append(ancestor_row)
		ancestor = ancestor.get_parent()
	return {"exists": true, "path": str(control.get_path()), "class": control.get_class(), "instance_id": control.get_instance_id(), "inside_tree": control.is_inside_tree(), "visible": control.is_visible_in_tree(), "queued_for_deletion": control.is_queued_for_deletion(), "mouse_filter": control.mouse_filter, "disabled": (control as Button).disabled if control is Button else null, "button_held": (control as Button).is_pressed() if control is Button else null, "button_pressed": (control as Button).button_pressed if control is Button else null, "rect": _third_rect_data(rect), "root_encloses_control": root.get_visible_rect().encloses(rect), "harness_control_live": _loop_control_live(control), "ancestors": ancestors}


func _third_input_snapshot(stage: String, control: Control, remember: bool = true) -> Dictionary:
	# _visible_button filters hidden/disabled controls. Keep the actual named
	# Pause control for diagnosis even when it is no longer a legal click.
	if not is_instance_valid(control) and is_instance_valid(_application):
		control = _application.find_child("PauseButton", true, false) as Control
	var hovered := root.gui_get_hovered_control()
	var center := control.get_global_rect().get_center() if is_instance_valid(control) else root.get_mouse_position()
	var overlays: Array[Dictionary] = []
	if is_instance_valid(_application):
		for value in _application.find_children("*", "Control", true, false):
			var overlay := value as Control
			if overlay == null or not overlay.is_visible_in_tree():
				continue
			var name_lower := str(overlay.name).to_lower()
			var relevant := name_lower.contains("overlay") or name_lower.contains("popup") or name_lower.contains("menu") or name_lower.contains("backdrop") or name_lower.contains("carddetail") or name_lower.contains("chapterresult")
			if not relevant or overlays.size() >= 20:
				continue
			overlays.append({"path": str(overlay.get_path()), "class": overlay.get_class(), "mouse_filter": overlay.mouse_filter, "rect": _third_rect_data(overlay.get_global_rect()), "covers_control_center": overlay.get_global_rect().has_point(center), "clip_contents": overlay.clip_contents})
	var setup: Dictionary = {}
	if is_instance_valid(_runtime) and _runtime.has_method("chapter_runtime_setup_snapshot"):
		setup = _runtime.call("chapter_runtime_setup_snapshot") as Dictionary
	var row := {"stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec, "loop_phase": _loop_phase(), "batch": _loop_batch(), "chapter_status": _chapter_snapshot().get("status"), "active_chapter_id": _chapter_snapshot().get("active_chapter_id"), "actual_runtime_setup": setup, "pacing_state": (_screen.get("_pacing_state") as Dictionary).duplicate(true) if is_instance_valid(_screen) else {}, "root_size": {"width": root.size.x, "height": root.size.y}, "content_scale_size": {"width": root.content_scale_size.x, "height": root.content_scale_size.y}, "root_visible_rect": _third_rect_data(root.get_visible_rect()), "mouse_position": {"x": root.get_mouse_position().x, "y": root.get_mouse_position().y}, "hovered_control": _third_control_diagnostic(hovered), "requested_control": _third_control_diagnostic(control), "visible_menu_popup_overlays": overlays}
	var screen_projection := _screen.get("_v075_snapshot") as Dictionary if is_instance_valid(_screen) else {}
	row["runtime_owner_phase"] = str(_runtime.call("phase")) if is_instance_valid(_runtime) and _runtime.has_method("phase") else "unavailable"
	row["runtime_owner_batch_number"] = _loop_batch()
	row["screen_projection_phase"] = str(screen_projection.get("phase", "unavailable"))
	row["screen_projection_batch_number"] = screen_projection.get("batch_number")
	var root_margin := _screen.get_node_or_null("RootMargin") as ScrollContainer if is_instance_valid(_screen) else null
	row["root_margin_scroll"] = {"exists": true, "path": str(root_margin.get_path()), "scroll_horizontal": root_margin.scroll_horizontal, "scroll_vertical": root_margin.scroll_vertical, "horizontal_scroll_mode": root_margin.horizontal_scroll_mode, "vertical_scroll_mode": root_margin.vertical_scroll_mode, "rect": _third_rect_data(root_margin.get_global_rect())} if is_instance_valid(root_margin) else {"exists": false}
	if not _input_trace.is_empty():
		var last := _input_trace.back() as Dictionary
		var trace: Dictionary = {}
		for key in ["purpose", "path", "route", "wall_msec", "mouse_down", "mouse_up", "pressed", "button_down", "button_up", "mouse_release_dispatched", "live_hover_and_lease_before_down", "live_hover_and_lease_before_up", "gui_states", "ok"]:
			trace[key] = last.get(key)
		row["last_pointer_trace"] = trace
	# Only input/UI and chapter public context. No card/enemy/private checkpoint.
	if remember:
		_third_input_diagnostics.append(row)
	return row


func _third_pause_new_run(stage: String) -> bool:
	if await _loop_set_first_pause(0):
		return true
	_third_input_snapshot(stage, _visible_button("PauseButton"))
	_fail("normal new-run Pause failed: %s" % _loop_pause_failure_reason)
	return false


func _loop_set_speed(name: String, multiplier: int) -> bool:
	if name != "PauseButton" or multiplier != 0:
		return await super._loop_set_speed(name, multiplier)
	# Retry only the existing UI Pause gesture; never issue a command or pause
	# the owner directly. Current authoritative presentation pace confirms it.
	for attempt in range(2):
		if Time.get_ticks_msec() >= _deadline_msec:
			_third_input_snapshot("pause_global_time_budget_exceeded", _visible_button("PauseButton"))
			return false
		var pace := _screen.get("_pacing_state") as Dictionary
		if int(pace.get("effective_multiplier", -1)) == 0:
			return true
		var pause := _visible_button("PauseButton")
		var before := _third_input_snapshot("pause_before_pointer_attempt_%d" % (attempt + 1), pause, false)
		var phase_before := _loop_phase()
		if phase_before not in ["submission", "maintenance"] or pause == null:
			_third_input_snapshot("pause_not_retried_current_phase_or_control_unavailable", pause)
			return false
		var click_start := _input_trace.size()
		var delivered := await _loop_click(pause, "normal_third_pause_attempt_%d" % (attempt + 1))
		var after := _third_input_snapshot("pause_after_pointer_attempt_%d" % (attempt + 1), _visible_button("PauseButton"), false)
		after["pointer_delivered"] = delivered
		after["pointer_trace_added"] = _input_trace.size() > click_start
		after["pause_rect_before_pointer"] = (before.get("requested_control", {}) as Dictionary).get("rect")
		after["pause_rect_after_pointer"] = (after.get("requested_control", {}) as Dictionary).get("rect")
		pace = _screen.get("_pacing_state") as Dictionary
		if int(pace.get("effective_multiplier", -1)) == 0:
			return true
		if delivered:
			# Accepted Button gestures may finish the typed pacing response on a
			# later frame. Observe briefly rather than issuing duplicate input.
			for response_frame in range(6):
				if Time.get_ticks_msec() >= _deadline_msec:
					break
				await process_frame
				pace = _screen.get("_pacing_state") as Dictionary
				if int(pace.get("effective_multiplier", -1)) == 0:
					return true
		# Persist complete before/after only for failed gestures, keeping this a
		# small diagnostic instead of duplicating every successful UI projection.
		_third_input_diagnostics.append(before)
		_third_input_diagnostics.append(after)
		if _loop_phase() != phase_before:
			_third_input_snapshot("pause_phase_changed_do_not_repeat_stale_pointer", _visible_button("PauseButton"))
			return false
		await _frames(3)
	_third_input_snapshot("pause_failed_after_two_normal_pointer_attempts", _visible_button("PauseButton"))
	return false


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_third_skill_probe_mode = OS.get_cmdline_user_args().has("natural-local-private-skill")
	_deadline_msec = _started_msec + clampi(int(_loop_argument("--loop-wall-seconds", "600")), 120, 600) * 1000
	_loop_phase_budget_ms = clampi(int(_loop_argument("--loop-phase-seconds", "90")), 30, 120) * 1000
	# one_batch suppresses monsters; this harness mode changes no game rules.
	_loop_mode = "chapter_twin_monster"
	_loop_strategy = "combat"
	_loop_players = 4
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
	var saved_only_argument := _loop_argument("--loop-saved-only", "false")
	if saved_only_argument not in ["true", "false"]:
		_fail("loop-saved-only must be true or false")
		await _finish()
		return
	_chapter_saved_only = saved_only_argument == "true"
	var requested := _loop_argument("--loop-window", "1600x960")
	if requested == "1280x800":
		_chapter_visual_size = Vector2i(1280, 800)
	elif requested != "1600x960":
		_fail("third supports only 1600x960 or 1280x800")
		await _finish()
		return
	_capture_root = OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or DisplayServer.get_name() == "headless" or FileAccess.file_exists(_capture_root.path_join("manifest.json")):
		_fail("third requires headed Hidden Main and fresh guarded E evidence")
		_capture_root = ""
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("third E evidence directory cannot be created")
		await _finish()
		return
	root.size = _chapter_visual_size
	root.content_scale_size = _chapter_visual_size
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("formal Main cannot load")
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
	var prior := _chapter_baseline_progress.get("completed_by_chapter", {}) as Dictionary
	if not _chapter_expect(bool(ChapterProgress.validation_report(_chapter_baseline_progress).get("valid", false)) and prior.has(FIRST_ID) and prior.has(SECOND_ID) and int(_chapter_snapshot().get("progress_load_count", 0)) >= 1, "third requires actual existing first and second E disk completions") or not _chapter_check_saved_progress("third_actual_prerequisites_loaded"):
		await _finish()
		return
	if _chapter_saved_only:
		if await _chapter_verify_saved_only():
			_chapter_status = "PASS"
		await _finish()
		return
	if not await _chapter_start_selected():
		await _finish()
		return
	if _third_skill_probe_mode:
		if await _chapter_drive_goal(1):
			_chapter_status = "PASS"
		await _finish()
		return
	if not await _chapter_drive_goal(1):
		await _finish()
		return
	_chapter_first_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var complete := _chapter_first_progress.get("completed_by_chapter", {}) as Dictionary
	var revision := int(_chapter_baseline_progress.get("revision", -1)) + (0 if prior.has(THIRD_ID) else 1)
	if not _chapter_expect(complete.has(THIRD_ID) and complete.get(FIRST_ID) == prior.get(FIRST_ID) and complete.get(SECOND_ID) == prior.get(SECOND_ID) and int(_chapter_first_progress.get("revision", -2)) == revision, "real third saves one revision and preserves both prior chapter results") or not _chapter_check_saved_progress("third_real_goal_saved"):
		await _finish()
		return
	if not await _chapter_click_result_and_rebind("retry", "third_retry_fresh_main") or not await _chapter_start_selected():
		await _finish()
		return
	_third_retry_genesis_verified = true
	if _loop_argument("--loop-third-replay", "false") == "true":
		if not await _chapter_drive_goal(2) or not _chapter_expect((_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_first_progress, "second real twin goal preserves exact saved revision and result") or not _chapter_check_saved_progress("third_second_real_goal_saved"):
			await _finish()
			return
		_third_goal_replay_verified = true
	else:
		var abort := _chapter_coordinator.call("abort_button") as Button
		if abort == null or not await _loop_click(abort, "normal_third_retry_exit_request"):
			_fail("normal retry chapter exit request is unavailable")
			await _finish()
			return
		await _frames(2)
	if not await _chapter_click_result_and_rebind("chapters", "third_completed_selector_reloaded"):
		await _finish()
		return
	if not _chapter_expect((_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_first_progress, "fresh Main reload after retry restores exact third progress"):
		await _finish()
		return
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var row := _chapter_find_row(selector.call("public_view_snapshot") as Dictionary)
	if not _chapter_expect(bool(row.get("completed", false)) and bool(row.get("unlocked", false)), "disk-restored third is visibly complete and replayable"):
		await _finish()
		return
	var close := selector.find_child("ChapterCloseButton", true, false) as Button
	if close == null or not await _loop_click(close, "normal_third_selector_close_to_root") or not await _third_start_free_game():
		_fail("normal independent free New Run did not start after third")
		await _finish()
		return
	if not await _third_pause_new_run("standard_genesis_pause_failed") or not _third_check_capacity("standard_after_third", 1):
		await _finish()
		return
	if not _runtime.has_method("chapter_runtime_setup_snapshot"):
		_fail("actual Owner chapter setup snapshot is absent")
		await _finish()
		return
	var standard: Dictionary = _runtime.call("chapter_runtime_setup_snapshot")
	_third_standard_reset_verified = _chapter_expect(str(standard.get("chapter_id", "")).is_empty() and str(standard.get("match_victory_policy", "")) == "unchanged_runtime_default" and not bool(standard.get("standard_match_rules_changed", true)), "free New Run clears chapter role and restores normal victory policy")
	if _failures.is_empty():
		_chapter_status = "PASS"
	await _finish()


func _chapter_verify_saved_only() -> bool:
	var initial := _chapter_snapshot()
	var completed := _chapter_baseline_progress.get("completed_by_chapter", {}) as Dictionary
	if not _chapter_expect(_loop_phase() == "idle" and str(initial.get("status", "")) == "idle" and str(initial.get("active_chapter_id", "")).is_empty() and completed.has(THIRD_ID) and int(_chapter_baseline_progress.get("revision", -1)) >= 3 and int(initial.get("progress_load_count", 0)) >= 1, "saved-only loads a real valid third completion in a new process without starting a world"):
		return false
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var row := _chapter_find_row(selector.call("public_view_snapshot") as Dictionary)
	var replay := selector.call("get_chapter_start_button", THIRD_ID) as Button
	if replay == null or not await _third_reveal_start(replay) or not _chapter_expect(bool(row.get("completed", false)) and bool(row.get("unlocked", false)) and not replay.disabled and _loop_control_live(replay), "saved third is complete and its actual replay button is available without executing it"):
		return false
	var path := str(initial.get("save_path", "")).replace("\\", "/")
	var sha_before := FileAccess.get_sha256(path)
	_chapter_saved_only_readback = {"process_id": OS.get_process_id(), "progress_load_count": initial.get("progress_load_count"), "save_path": path, "save_sha256_before": sha_before, "progress_revision": _chapter_baseline_progress.get("revision"), "progress_fingerprint": _chapter_baseline_progress.get("progress_fingerprint"), "third_result_fingerprint": (completed.get(THIRD_ID, {}) as Dictionary).get("result_fingerprint"), "selector_completed": true, "replay_action_live": true, "goal_executed": false}
	_chapter_record("third_saved_only_completed_selector_loaded")
	var close := selector.find_child("ChapterCloseButton", true, false) as Button
	if close == null or not await _loop_click(close, "normal_third_saved_only_close_to_root"):
		_fail("saved-only normal close did not restore root menu")
		return false
	await _frames(4)
	var lobby := _chapter_visible_lobby()
	var free_run := lobby.call("get_action_button", "new_run") as Button if lobby != null else null
	if not _chapter_expect(not selector.is_visible_in_tree() and free_run != null and not free_run.disabled and _loop_control_live(free_run), "saved-only restores a live independent free New Run without starting it") or not _chapter_check_saved_progress("third_saved_only_root_return"):
		return false
	var after := _chapter_snapshot()
	var after_path := str(after.get("save_path", "")).replace("\\", "/")
	var sha_after := FileAccess.get_sha256(after_path)
	_chapter_saved_only_readback["save_sha256_after"] = sha_after
	_chapter_saved_only_readback["progress_after_return_summary"] = _third_progress_summary(after.get("progress", {}) as Dictionary, after_path)
	if not _chapter_expect(after_path == path and not sha_before.is_empty() and sha_after == sha_before and (after.get("progress", {}) as Dictionary) == _chapter_baseline_progress, "saved-only navigation preserves exact saved bytes and completion revision"):
		return false
	return _chapter_expect(_loop_phase() == "idle" and _loop_plays.is_empty() and _loop_purchases.is_empty() and _loop_resolutions.is_empty() and _chapter_attempts.is_empty() and _third_completions.is_empty(), "third saved-only performs no gameplay action, goal or battle and no progress write")


func _third_start_free_game() -> bool:
	var receipt_start := _loop_receipts.size()
	var lobby := _chapter_visible_lobby()
	var free_run := lobby.call("get_action_button", "new_run") as Button if lobby != null else null
	var before := _third_input_snapshot("free_new_run_before_normal_root_button", free_run, false)
	# true assumes the caller already clicked New Run. Here only the tutorial
	# selector was closed; false performs that required normal menu gesture.
	var accepted := await _loop_start_normal_game(false)
	var start := _application.find_child("StartConfiguredButton", true, false) as Control if is_instance_valid(_application) else null
	var after := _third_input_snapshot("free_new_run_after_normal_setup_start", start, false)
	var typed: Array[Dictionary] = []
	for value in _loop_receipts.slice(receipt_start):
		var receipt := value as Dictionary
		if str(receipt.get("intent_kind", "")) != "new_game.start":
			continue
		var compact: Dictionary = {}
		for key in ["schema", "intent_id", "intent_kind", "accepted", "reason_code", "ruleset_id", "match_id", "player_count", "local_human_count", "ai_player_count", "binding"]:
			if receipt.has(key):
				compact[key] = receipt.get(key)
		compact["actual_receipt_canonical_sha256"] = ThirdIdentity.canonical_sha256(receipt)
		typed.append(compact)
	_third_free_start_evidence = {"normal_root_new_run_gesture_required": true, "helper_restarted_argument": false, "accepted": accepted, "actual_new_game_start_receipts": typed, "final_owner_phase": after.get("runtime_owner_phase"), "final_screen_phase": after.get("screen_projection_phase"), "final_owner_batch_number": after.get("runtime_owner_batch_number"), "normal_configuration": _normal_configuration.duplicate(true)}
	if not accepted:
		_third_input_diagnostics.append(before)
		_third_input_diagnostics.append(after)
	return accepted


func _chapter_bind_main() -> bool:
	if not super._chapter_bind_main():
		return false
	if not _flow.has_signal("deck_lifecycle_presentation_receipt_ready"):
		_fail("real owner-private lifecycle signal is absent")
		return false
	if not _flow.is_connected("deck_lifecycle_presentation_receipt_ready", _third_on_lifecycle):
		_flow.connect("deck_lifecycle_presentation_receipt_ready", _third_on_lifecycle)
	return true


func _chapter_find_row(view: Dictionary) -> Dictionary:
	for value in ((view.get("projection", {}) as Dictionary).get("chapters", []) as Array):
		if value is Dictionary and str((value as Dictionary).get("chapter_id", "")) == THIRD_ID:
			return (value as Dictionary).duplicate(true)
	return {}


func _chapter_check_selector(stage: String) -> bool:
	var selector := _chapter_coordinator.call("selection_panel") as Control
	if not _chapter_expect(root.size == _chapter_visual_size and root.content_scale_size == _chapter_visual_size and selector != null and selector.is_visible_in_tree(), "normal third selector fits requested viewport"):
		return false
	var view: Dictionary = selector.call("public_view_snapshot")
	var row := _chapter_find_row(view)
	var access := ChapterProgress.chapter_access(_chapter_snapshot().get("progress", {}) as Dictionary, THIRD_ID)
	var start := selector.call("get_chapter_start_button", THIRD_ID) as Button
	if not _chapter_expect(bool(access.get("available", false)) and bool(row.get("unlocked", false)) and start != null and not start.disabled and not (row.get("initial_setup_lines", []) as Array).is_empty(), "third actual prerequisite progress enables the declared chapter start"):
		return false
	_chapter_record(stage)
	return true


func _chapter_start_selected() -> bool:
	_third_current_attempt += 1
	var pointer_start := _input_trace.size()
	var lifecycle_before_start := _third_lifecycle.size()
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var start := selector.call("get_chapter_start_button", THIRD_ID) as Button
	var receipt_start := _loop_receipts.size()
	if start == null or not await _third_reveal_start(start) or not await _loop_click(start, "normal_third_chapter_start") or not await _loop_wait_receipt(receipt_start, "new_game.start"):
		_fail("normal third chapter start was not accepted")
		return false
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	while Time.get_ticks_msec() < deadline:
		if str(_chapter_snapshot().get("status", "")) == "playing" and _loop_phase() == "submission":
			break
		await process_frame
	if not _chapter_expect(str(_chapter_snapshot().get("active_chapter_id", "")) == THIRD_ID and _loop_phase() == "submission", "actual third enters production submission"):
		return false
	var coach := _visible_button("CoachSkipAll")
	if coach != null and not await _loop_click(coach, "normal_third_optional_legacy_coach_skip"):
		return false
	await _frames(3)
	if not await _third_pause_new_run("chapter_genesis_pause_failed"):
		return false
	var assets := _chapter_local_assets()
	var objective := _chapter_snapshot().get("objective", {}) as Dictionary
	if not _chapter_expect(bool(assets.get("valid", false)) and int(assets.get("sum", -1)) == 0 and _loop_owned_facilities().is_empty() and _chapter_occupied_slots() == 0 and not bool(objective.get("completed", true)), "third retry/genesis starts zero assets, empty facilities and empty goal") or not _third_check_capacity("third_genesis", 2):
		return false
	if not _runtime.has_method("chapter_runtime_setup_snapshot"):
		_fail("actual Owner chapter setup snapshot is absent")
		return false
	var setup: Dictionary = _runtime.call("chapter_runtime_setup_snapshot")
	if not _chapter_expect(str(setup.get("chapter_id", "")) == THIRD_ID and str(setup.get("match_victory_policy", "")) == "chapter_goal_only" and not bool(setup.get("standard_match_rules_changed", true)), "actual third alone consumes the goal-only victory policy"):
		return false
	_chapter_play_start = _loop_plays.size()
	_chapter_resolution_start = _loop_resolutions.size()
	_third_attempt_purchase_start = _loop_purchases.size()
	_third_attempt_lifecycle_start = _third_lifecycle.size()
	var actual_start: Dictionary = {}
	for value in _loop_receipts.slice(receipt_start):
		var receipt := value as Dictionary
		if str(receipt.get("intent_kind", "")) == "new_game.start" and bool(receipt.get("accepted", false)):
			actual_start = {"intent_id": receipt.get("intent_id"), "intent_kind": receipt.get("intent_kind"), "accepted": true, "match_id": receipt.get("match_id"), "actual_receipt_canonical_sha256": ThirdIdentity.canonical_sha256(receipt)}
	_third_attempt_leases.append({"attempt": _third_current_attempt, "main_instance_id": _application.get_instance_id(), "coordinator_instance_id": _chapter_coordinator.get_instance_id(), "runtime_instance_id": _runtime.get_instance_id(), "flow_instance_id": _flow.get_instance_id(), "runtime_match_id": _runtime.get("_match_id"), "accepted_new_game_start": actual_start, "event_slice_starts": {"pointer": pointer_start, "application_receipts": receipt_start, "accepted_plays": _chapter_play_start, "resolutions": _chapter_resolution_start, "purchases": _third_attempt_purchase_start, "lifecycle_before_start": lifecycle_before_start, "lifecycle_after_genesis": _third_attempt_lifecycle_start, "decisions": _third_decisions.size()}})
	_third_purchases.clear()
	_third_owned_by_id.clear()
	_third_draw_by_id.clear()
	_third_visible_by_id.clear()
	_loop_attempts.clear()
	_loop_roles = {"factory": 0, "market": 0, "warehouse": 0, "monster": 0, "military": 0, "resource_acquisition": 0}
	_loop_factory_color = ""
	_chapter_record("third_genesis")
	await _chapter_capture_still("third_genesis")
	return true


func _third_reveal_start(start: Button) -> bool:
	# ChapterScroll follows focus. Real Tab gestures reveal the third row; do
	# not write scroll_vertical or call the start signal directly.
	for attempt in range(8):
		if _loop_control_live(start):
			return true
		var press := InputEventKey.new()
		press.keycode = KEY_TAB
		press.pressed = true
		Input.parse_input_event(press)
		await process_frame
		press = press.duplicate() as InputEventKey
		press.pressed = false
		Input.parse_input_event(press)
		await _frames(3)
		_input_trace.append({"purpose": "normal_third_selector_tab_scroll_%d" % attempt, "route": "Input.parse_input_event Tab focus with production ScrollContainer.follow_focus", "ok": start.has_focus(), "wall_msec": Time.get_ticks_msec() - _started_msec})
	_fail("third start could not be revealed by bounded normal Tab/focus scrolling")
	return false


func _third_checkpoint() -> Dictionary:
	var owner := _runtime.get("_combat_owner") as Node
	if not is_instance_valid(owner) or not owner.has_method("capture_checkpoint"):
		return {}
	# Read only. No checkpoint/native state is written to disk or sent to HUD.
	return owner.call("capture_checkpoint", "checkpoint.chapter.third.test.read") as Dictionary


func _third_check_capacity(stage: String, local_expected: int) -> bool:
	var checkpoint := _third_checkpoint()
	var state := (checkpoint.get("state", {}) as Dictionary).get("monster_state", {}) as Dictionary
	if not _chapter_expect(bool(ThirdSourceCore.validation_report(state).get("valid", false)), "actual combat checkpoint monster state is valid: " + stage):
		return false
	var actor := str(_runtime.call("local_player_id"))
	var players := state.get("player_ids", []) as Array
	var semantics := state.get("character_capacity_semantics", {}) as Dictionary
	var compact := {"stage": stage, "actual_local_player_id": actor, "checkpoint_fingerprint": checkpoint.get("checkpoint_fingerprint"), "monster_state_fingerprint": state.get("state_fingerprint"), "capacities": {}}
	var valid := players.size() == 4 and players.has(actor)
	for player in players:
		var id := str(player)
		var semantic := semantics.get(id, {}) as Dictionary
		var capacity := ThirdCapacityPort.capacity_receipt(semantic)
		var actual := ThirdSourceCore.capacity_for_player(state, id)
		(compact["capacities"] as Dictionary)[id] = {"effective_capacity": actual, "port_accepted": capacity.get("accepted"), "semantic_revision": semantic.get("revision"), "modifier": semantic.get("monster_control_capacity_modifier")}
		valid = valid and bool(capacity.get("accepted", false)) and actual == (local_expected if id == actor else 1)
	_third_capacity_evidence.append(compact)
	return _chapter_expect(valid, "actual validated semantic gives local %d and every AI 1: %s" % [local_expected, stage])


func _third_family(definition: Dictionary) -> String:
	# Registry exact definition has no monster_family_id field.
	var kind := str(definition.get("card_type", ""))
	return LoopRegistry.monster_family_id_from_card_type(kind)


func _third_restore_holds() -> void:
	for key in _third_holds:
		_loop_attempts[key] = int(_third_holds[key])
	_third_holds.clear()


func _third_hold_others(keys: Array[String], selected: String) -> void:
	for key in keys:
		if key != selected:
			_third_holds[key] = int(_loop_attempts.get(key, 0))
			_loop_attempts[key] = 2


func _loop_combat_purchase_held_reason(_domain: String, _commodity: bool) -> String:
	# Two distinct monster purchases are selected by the stricter outer policy.
	return ""


func _loop_try_wanted_monster_merge() -> void:
	# Distinct family deployments need no merge. Do not mutate world/deck merely
	# to speed this harness; actual Starter consumption keeps the DBG moving.
	pass


func _third_support_score(color: String) -> int:
	var score := 0
	for owned in _loop_owned_facilities():
		if str(owned.get("industry_id", "")) == color:
			score += 100
	var facts := ((_screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	for value in facts.get("hand", []) as Array:
		var card := value as Dictionary
		var definition := LoopRegistry.definition(str(card.get("definition_id", "")))
		if str(definition.get("origin_class", "")) == "starter_bootstrap" and str(definition.get("primary_color", "")) == color and not _loop_card_options(str(card.get("instance_id", "")), "facility").is_empty():
			score += 50
	return score


func _loop_try_purchase(batch: int) -> bool:
	_third_restore_holds()
	if _third_purchases.size() >= 2:
		return false
	var rail := _screen.find_child("TrackRail", true, false) as Control
	if rail == null:
		return false
	var families: Array[String] = []
	for purchase in _third_purchases:
		families.append(str(purchase.get("family_id", "")))
	var keys: Array[String] = []
	var selected := ""
	var selected_family := ""
	var best_score := -1
	var alternatives: Array[Dictionary] = []
	for value in rail.get_children():
		var control := value as Control
		if control == null or not control.has_method("payload"):
			continue
		var payload: Dictionary = control.call("payload")
		var key := "%d:%s" % [batch, str(payload.get("instance_id", ""))]
		keys.append(key)
		var definition := LoopRegistry.definition(str(payload.get("card_definition_id", payload.get("definition_id", ""))))
		var family := _third_family(definition)
		var score := _third_support_score(str(definition.get("primary_color", "")))
		var eligible := not family.is_empty() and family not in families and int(definition.get("level", -1)) == 1 and int(definition.get("primary_asset_cost", -1)) == 2
		alternatives.append({"track_id": payload.get("instance_id"), "definition_id": definition.get("definition_id"), "family_id": family, "eligible_distinct_family": eligible, "claimable": payload.get("claimable"), "primary_color": definition.get("primary_color"), "asset_cost": definition.get("primary_asset_cost"), "support_score": score})
		if eligible and _loop_control_live(control) and bool(payload.get("claimable", false)) and int(_loop_attempts.get(key, 0)) < 2 and score > best_score:
			selected = key
			selected_family = family
			best_score = score
	_third_decisions.append({"attempt": _third_current_attempt, "batch": batch, "decision": "early_distinct_monster_purchase", "alternatives": alternatives, "selected_key": selected, "policy": "first two distinct rank1 monster families only; prefer real Starter/GDP colors; no normal facility or military fillers"})
	if selected.is_empty():
		return false
	_third_hold_others(keys, selected)
	var before := _loop_purchases.size()
	var attempted := await super._loop_try_purchase(batch)
	_third_restore_holds()
	if _loop_purchases.size() > before:
		var purchase: Dictionary = _loop_purchases.back().duplicate(true)
		var evidence := purchase.get("source_transition_evidence", {}) as Dictionary
		var ids := evidence.get("actual_new_destination_instance_ids", []) as Array
		if not _chapter_expect(bool(evidence.get("verified", false)) and str(evidence.get("destination_zone", "")) == "personal_discard" and ids.size() == 1, "real monster purchase commits exactly one new owned discard instance"):
			return false
		purchase["family_id"] = selected_family
		purchase["owned_card_instance_id"] = str(ids[0])
		_third_purchases.append(purchase)
		_third_owned_by_id[str(ids[0])] = purchase.duplicate(true)
		print("V076_THIRD_PURCHASE|wall_msec=%d|batch=%d|source_track_id=%s|owned_card_id=%s|family=%s|definition_id=%s|accepted=true" % [Time.get_ticks_msec() - _started_msec, batch, str(purchase.get("source_instance_id", "")), str(ids[0]), selected_family, str(purchase.get("definition_id", ""))])
	return attempted


func _loop_try_play(batch: int) -> bool:
	_third_restore_holds()
	var tab := _visible_button("GeneralHandTabButton")
	if tab != null and not tab.button_pressed and not await _loop_click(tab, "normal_third_general_hand"):
		return false
	var rail := _screen.find_child("HandRail", true, false) as Control
	if rail == null:
		return false
	var needed_colors: Array[String] = []
	for purchase in _third_purchases:
		var color := str(LoopRegistry.definition(str(purchase.get("definition_id", ""))).get("primary_color", ""))
		if color not in needed_colors:
			needed_colors.append(color)
	var keys: Array[String] = []
	var selected := ""
	var best := -1
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	for value in rail.get_children():
		var control := value as Control
		if control == null or not control.has_method("payload"):
			continue
		var payload: Dictionary = control.call("payload")
		var id := str(payload.get("instance_id", ""))
		var key := "play:%d:%s" % [batch, id]
		keys.append(key)
		if not _loop_control_live(control) or int(_loop_attempts.get(key, 0)) >= 2:
			continue
		var definition := LoopRegistry.definition(str(payload.get("definition_id", "")))
		var domain := _loop_domain(str(payload.get("definition_id", "")))
		var options := _loop_card_options(id, domain)
		var affordability := (snapshot.get("submission_asset_affordability_by_card", {}) as Dictionary).get(id, {}) as Dictionary
		if options.is_empty() or not bool(affordability.get("accepted", false)):
			continue
		var score := -1
		if domain == "monster" and _third_owned_by_id.has(id):
			if _third_skill_probe_mode and (_third_skill_deploy_queued or payload.get("definition_id") != NATURAL_SKILL_CARD):
				continue
			for option in options:
				if str(option.get("monster_card_mode", "")) == "DEPLOY_NEW":
					score = 1000
		elif domain == "facility" and str(definition.get("origin_class", "")) == "starter_bootstrap" and int(definition.get("primary_asset_cost", -1)) == 0:
			score = 100 if str(definition.get("primary_color", "")) in needed_colors else 10
			if str(definition.get("card_type", "")) == "factory":
				score += 5
		if score > best:
			best = score
			selected = key
	if selected.is_empty():
		return false
	_third_hold_others(keys, selected)
	var before := _loop_plays.size()
	var attempted := await super._loop_try_play(batch)
	_third_restore_holds()
	if _loop_plays.size() > before:
		var play: Dictionary = _loop_plays.back()
		if _third_skill_probe_mode and play.get("definition_id") == NATURAL_SKILL_CARD \
				and (play.get("target", {}) as Dictionary).get("monster_card_mode") == "DEPLOY_NEW":
			_third_skill_deploy_queued = true
		_third_decisions.append({"attempt": _third_current_attempt, "batch": batch, "decision": "accepted_real_hand_action", "card_id": play.get("card_instance_id"), "definition_id": play.get("definition_id"), "target": play.get("target"), "assets_after_reservation": _chapter_local_assets(), "policy": "affordable acquired DEPLOY_NEW first; matching-color Starter then other legal Starter clears retained hand"})
	return attempted


func _loop_choose_facility(options: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = {}
	var score := -1
	for option in options:
		var candidate := 20 if str(option.get("facility_action_mode", "")) == "BUILD_NEW" else 5
		if candidate > score:
			score = candidate
			best = option.duplicate(true)
	return best


func _loop_choose_combat_target(domain: String) -> Dictionary:
	if domain != "monster":
		return {}
	var choices := _screen.find_child("RegionPopupTargetChoices", true, false) as Control
	if choices == null or not choices.is_visible_in_tree():
		return {}
	var best: Dictionary = {}
	var best_score := -1
	for row in choices.get_children():
		var menu: OptionButton
		var choose: Button
		for child in row.get_children():
			if child is OptionButton:
				menu = child as OptionButton
			elif child is Button:
				choose = child as Button
		if menu == null or choose == null:
			continue
		for index in range(menu.item_count):
			var metadata := menu.get_item_metadata(index) as Dictionary
			if str(metadata.get("monster_card_mode", "")) != "DEPLOY_NEW":
				continue
			# Use only the current legal UI options. A safe region is preferred,
			# not assumed; opposing actions may still destroy/down a deployed unit.
			var score := 5 if not _loop_region_has_enemy(str(metadata.get("target_region_id", ""))) else 1
			if score > best_score:
				best_score = score
				best = {"menu": menu, "choose": choose, "index": index, "metadata": metadata.duplicate(true)}
	if best.is_empty() or not await _loop_select_option(best["menu"] as OptionButton, int(best["index"]), "normal_third_DEPLOY_NEW_target"):
		return {}
	var menu := best["menu"] as OptionButton
	var current := menu.get_item_metadata(menu.selected) as Dictionary
	if current != (best["metadata"] as Dictionary) or not await _loop_click(best["choose"] as Button, "normal_third_DEPLOY_NEW_choice"):
		return {}
	return current.duplicate(true)


func _third_on_lifecycle(receipt: Dictionary) -> void:
	var kind := str(receipt.get("event_kind", ""))
	if kind not in ["CARD_ACQUIRE", "CARD_DRAW"] or not bool(receipt.get("current_player_authorized", false)):
		return
	var cards: Array = receipt.get("drawn_card_projections", []) as Array if kind == "CARD_DRAW" else [receipt.get("card_projection", {})]
	for value in cards:
		if not value is Dictionary:
			continue
		var card := value as Dictionary
		var compact := {"attempt": _third_current_attempt, "runtime_instance_id": _runtime.get_instance_id(), "observed_batch": _loop_batch(), "wall_msec": Time.get_ticks_msec() - _started_msec, "card_instance_id": card.get("instance_id"), "card_definition_id": card.get("definition_id", card.get("card_definition_id"))}
		for key in ["schema", "event_kind", "accepted", "owner_player_id", "batch_id", "source_zone", "target_zone", "source_track_instance_id", "source_authority_receipt_id", "source_receipt_id", "source_receipt_fingerprint", "receipt_id", "receipt_fingerprint"]:
			compact[key] = receipt.get(key)
		_third_lifecycle.append(compact)
		var id := str(compact.get("card_instance_id", ""))
		if kind == "CARD_DRAW" and _third_owned_by_id.has(id) and not _third_draw_by_id.has(id):
			_third_draw_by_id[id] = compact.duplicate(true)


func _third_observe_hand() -> void:
	var facts := ((_screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	for value in facts.get("hand", []) as Array:
		var id := str((value as Dictionary).get("instance_id", ""))
		if _third_owned_by_id.has(id) and not _third_visible_by_id.has(id):
			_third_visible_by_id[id] = _loop_batch()


func _chapter_drive_goal(attempt: int) -> bool:
	var maximum := clampi(int(_loop_argument("--loop-max-batches", "12")), 1, 12)
	var count := 0
	var progress_before := (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	while Time.get_ticks_msec() < _deadline_msec and count < maximum and _failures.is_empty():
		if _loop_phase() != "submission" and not await _loop_wait_for_submission():
			_third_input_snapshot("wait_for_submission_failed", _visible_button("PauseButton"))
			return false
		if _loop_phase() != "submission":
			_third_input_snapshot("next_phase_is_not_submission", _visible_button("PauseButton"))
			_fail("third cannot submit in current phase '%s' after maintenance; chapter status '%s'" % [_loop_phase(), str(_chapter_snapshot().get("status", ""))])
			return false
		if not await _loop_set_speed("PauseButton", 0):
			_third_input_snapshot("legal_submission_pause_failed", _visible_button("PauseButton"))
			_fail("third normal Pause failed; current phase '%s', batch %d, effective pace %d; see input_failure_diagnostics" % [_loop_phase(), _loop_batch(), int((_screen.get("_pacing_state") as Dictionary).get("effective_multiplier", -1))])
			return false
		var batch := _loop_batch()
		_third_observe_hand()
		if _third_skill_probe_mode:
			if await _third_try_natural_skill():
				return true
			if not _failures.is_empty():
				return false
		for gesture in range(3):
			if _third_purchases.size() >= 2 or not await _loop_try_purchase(batch):
				break
		var play_start := _loop_plays.size()
		for gesture in range(5):
			if not await _loop_try_play(batch):
				break
		if not _chapter_expect(_loop_plays.size() > play_start, "third resolves only batches with an actual accepted human legal hand action"):
			_third_decisions.append({"attempt": _third_current_attempt, "batch": batch, "decision": "bounded_strategy_blocked_no_accepted_action", "growth": _loop_growth_summary(), "purchased_goal_cards": _third_purchases, "reason": "no empty pass or injected grant; unavailable supply/retained cards/targets require diagnosis"})
			return false
		if not _chapter_expect(not bool((_chapter_snapshot().get("objective", {}) as Dictionary).get("completed", true)) and (_chapter_snapshot().get("progress", {}) as Dictionary) == progress_before, "buy, draw, reservation and queued deploy do not complete third before full batch"):
			return false
		var lock := _visible_button("LockButton")
		var receipt_start := _loop_receipts.size()
		if lock == null or not await _loop_click(lock, "normal_third_nonempty_submission_lock") or not await _loop_wait_receipt(receipt_start, "submission.lock") or not await _loop_set_speed("Speed4xButton", 4) or not await _loop_wait_batch_resolved(batch):
			_fail("third normal lock/full batch failed")
			return false
		count += 1
		_third_batch_count += 1
		_chapter_record("third_full_batch_resolved")
		_third_print_batch_progress(batch)
		if _third_skill_probe_mode and _third_skill_deploy_queued and _loop_phase() == "maintenance":
			# The next combat batch resets the tracked target. Inspect this real maintenance window first.
			if not await _loop_set_speed("PauseButton", 0):
				_fail("natural skill maintenance Pause was unavailable")
				return false
			if await _third_try_natural_skill():
				return true
			if not _failures.is_empty():
				return false
			if not await _loop_set_speed("Speed4xButton", 4):
				_fail("natural skill probe could not resume normal chapter pacing")
				return false
		if str(_chapter_snapshot().get("status", "")) == "completed":
			break
	var result := _chapter_snapshot()
	if not _third_attempt_leases.is_empty():
		var lease := _third_attempt_leases.back() as Dictionary
		lease["resolved_nonempty_batches"] = count
		lease["maximum_nonempty_batches"] = maximum
		lease["event_slice_ends"] = {"pointer": _input_trace.size(), "application_receipts": _loop_receipts.size(), "accepted_plays": _loop_plays.size(), "resolutions": _loop_resolutions.size(), "purchases": _loop_purchases.size(), "lifecycle": _third_lifecycle.size(), "decisions": _third_decisions.size()}
	if _third_skill_probe_mode:
		_fail("natural local skill not covered within bounded batches: " + str(_third_skill_probe.get("stage", "")))
		return false
	var completion := ((result.get("objective", {}) as Dictionary).get("completion", {}) as Dictionary).duplicate(true)
	if not _chapter_expect(str(result.get("status", "")) == "completed" and str(completion.get("completion_boundary", "")) == "full_public_batch_resolved", "third actual two-family goal completes within bounded real batches") or not _third_verify_source_chain(completion):
		return false
	_third_completions.append(completion)
	_chapter_attempts.append({"attempt": attempt, "nonempty_batches": count, "purchases": _third_purchases.duplicate(true), "actual_draws": _third_draw_by_id.duplicate(true), "actual_hand_submission_batches": _third_visible_by_id.duplicate(true), "completion": completion})
	await _chapter_capture_still("third_completed")
	return true


func _third_try_natural_skill() -> bool:
	var actor: String = _runtime.call("local_player_id")
	var state := (_third_checkpoint().get("state", {}) as Dictionary).get("monster_state", {}) as Dictionary
	var source: Dictionary = {}
	for candidate: Dictionary in ThirdSourceCore.controlled_sources_for_player(state, actor):
		var card_id := str(candidate.get("created_from_card_instance_id", ""))
		var purchase := _third_owned_by_id.get(card_id, {}) as Dictionary
		if candidate.get("status") == "active" and purchase.get("definition_id") == NATURAL_SKILL_CARD:
			source = candidate
			_third_skill_probe["purchase"] = _third_compact_purchase(purchase)
			_third_skill_probe["draw"] = (_third_draw_by_id.get(card_id, {}) as Dictionary).duplicate(true)
			_third_skill_probe["hand_batch"] = _third_visible_by_id.get(card_id, -1)
			break
	if source.is_empty():
		_third_skill_probe["stage"] = "waiting_for_active_mirror_hunter"
		return false
	var source_id := str(source.get("source_instance_id", ""))
	_third_skill_probe["source_id"] = source_id
	_third_skill_probe["batch"] = _loop_batch()
	_third_skill_probe["stage"] = "waiting_for_live_facility_binding"
	var combat := _runtime.get("_combat_owner") as Node
	var tracked := (combat.get("_tracked_targets_by_source") as Dictionary).get(source_id, {}) as Dictionary
	var tracked_id := str(tracked.get("tracked_facility_id", ""))
	var facility: Dictionary = _runtime.call("_public_facility_by_id", tracked_id) if not tracked_id.is_empty() else {}
	var facility_owner := str(facility.get("owner_player_id", facility.get("owner_id", "")))
	var observation := {"phase": _loop_phase(), "batch": _loop_batch(),
		"source_region": source.get("region_id"), "source_generation": source.get("source_generation"),
		"tracked_facility_id": tracked_id, "tracked_region_id": tracked.get("tracked_region_id", ""),
		"live_facility_generation": facility.get("facility_generation"), "live_enemy_facility": not facility_owner.is_empty() and facility_owner != actor,
		"projected_skill_found": false, "projected_skill_ready": false}
	var observations := _third_skill_probe.get("target_observations", []) as Array
	observations.append(observation)
	_third_skill_probe["target_observations"] = observations
	var skill: Dictionary = {}
	var projection := _screen.get("_combat_projection") as Dictionary
	for projected: Dictionary in projection.get("own_monster_skill_sources", []):
		if projected.get("source_instance_id") != source_id or projected.get("owner_player_id") != actor:
			continue
		for choice: Dictionary in projected.get("skills", []):
			if choice.get("skill_definition_id") != NATURAL_SKILL_ID:
				continue
			observation["projected_skill_found"] = true
			if choice.get("state") == "READY" and choice.get("can_request") == true \
					and projected.get("source_generation") == source.get("source_generation"):
				observation["projected_skill_ready"] = true
				skill = choice
				break
	if skill.is_empty():
		return false
	var binding := skill.get("target_binding", {}) as Dictionary
	var displayed := _chapter_local_assets()
	var cost := skill.get("asset_cost_by_color", {}) as Dictionary
	_third_skill_probe["target_binding"] = binding.duplicate(true)
	_third_skill_probe["cost"] = cost.duplicate(true)
	_third_skill_probe["displayed_assets"] = displayed
	_third_skill_probe["stage"] = "waiting_for_affordable_exact_skill"
	if binding.get("target_kind") != "facility" or int(binding.get("target_facility_generation", 0)) <= 0 \
			or int(cost.get("technology", 0)) != 1 or int((displayed.get("values", {}) as Dictionary).get("technology", 0)) < 1:
		return false
	var dock := _surface.find_child("SkillDock", true, false) if is_instance_valid(_surface) else null
	var button: Button
	if dock != null:
		for node in dock.find_children("*", "Button", true, false):
			if node.get_meta("skill_definition_id", "") == NATURAL_SKILL_ID \
					and node.get_meta("target_binding", {}) == binding and not (node as Button).disabled:
				button = node as Button
				break
	_third_skill_probe["stage"] = "waiting_for_live_skill_dock"
	if button == null:
		return false
	var skill_scroll := dock.find_child("SkillScroll", true, false) as ScrollContainer
	if not _loop_control_live(button) and skill_scroll != null:
		# Reveal the inner strip through its outer vertical SurfaceHost first.
		await _loop_reveal_combat_control(skill_scroll, "normal_reveal_private_skill_strip")
	if not _loop_control_live(button):
		await _loop_reveal_combat_control(button, "normal_reveal_mirror_hunter_skill")
	if not _loop_control_live(button):
		_third_skill_probe["last_button_diagnostic"] = _third_control_diagnostic(button)
		return false
	var before_combat := combat.call("_checkpoint_state") as Dictionary
	var before_skill := before_combat.get("skill_state", {}) as Dictionary
	var publication: Dictionary = _flow.call("projection_publication_snapshot")
	_third_skill_probe["stage"] = "waiting_for_quiet_paid_skill_window"
	if publication.get("pending") != false or not str(publication.get("fault_reason", "")).is_empty() \
			or (_screen.get("_pacing_state") as Dictionary).get("effective_multiplier") != 0 \
			or bool((before_skill.get("atomic_transaction", {}) as Dictionary).get("inflight", false)) \
			or not (before_skill.get("private_queue", []) as Array).is_empty():
		return false
	if not _chapter_expect(not (_third_skill_probe.get("draw", {}) as Dictionary).is_empty()
			and int(_third_skill_probe.get("hand_batch", -1)) > 0 and _third_skill_deploy_queued,
			"actual active Mirror Hunter joins its genuine buy, draw, hand and accepted deployment"):
		return false
	if not _chapter_expect(binding.get("target_id") == tracked_id and binding.get("target_facility_generation") == facility.get("facility_generation")
			and observation.get("live_enemy_facility") == true and not projection.has("public_facilities"),
			"player projection binds the exact tracked enemy generation without publishing the authority roster"):
		return false

	var asset_state := _runtime.get("_asset_state") as Dictionary
	var journal_start := (asset_state.get("receipts", []) as Array).size()
	var players := asset_state.get("players", {}) as Dictionary
	var player_before: Dictionary = (players.get(actor, {}) as Dictionary).duplicate(true)
	var before_seq: int = _runtime.get("_combat_request_sequence")
	var native_id := "request.skill.%s.%06d" % [_runtime.call("_batch_id"), before_seq + 1]
	var before_clock: int = _runtime.get("_clock_msec")
	var generic_start := _loop_receipts.size()
	var cue_start := _public_cues.size()
	var action_status := _screen.get_node("%ActionStatus") as Label
	var combat_status := _screen.get_node("%Status") as Label
	var reply_texts: Array[Dictionary] = []
	var intents: Array[Dictionary] = []
	var private_receipts: Array[Dictionary] = []
	var record_intent := func(row: Dictionary) -> void:
		if row.get("intent_kind") == NATURAL_SKILL_KIND:
			intents.append(row.duplicate(true))
	var record_private := func(row: Dictionary) -> void:
		if row.get("intent_kind") == NATURAL_SKILL_KIND:
			private_receipts.append(row.duplicate(true))
			reply_texts.append({"action": action_status.text, "combat": combat_status.text})
	_screen.connect(&"application_intent_requested", record_intent)
	_flow.connect(&"owner_private_receipt_ready", record_private)
	var clicked := await _loop_click(button, "normal_human_mirror_hunter_private_skill")
	for unused in range(30):
		if not private_receipts.is_empty():
			break
		await process_frame
	_screen.disconnect(&"application_intent_requested", record_intent)
	_flow.disconnect(&"owner_private_receipt_ready", record_private)
	var intent: Dictionary = intents[0] if intents.size() == 1 else {}
	var receipt: Dictionary = private_receipts[0] if private_receipts.size() == 1 else {}
	var parameters := intent.get("parameters", {}) as Dictionary
	var covered: bool = clicked and not str(intent.get("intent_id", "")).is_empty() \
		and parameters.get("source_instance_id") == source_id and parameters.get("target_binding") == binding \
		and parameters.get("source_generation") == source.get("source_generation") \
		and int(source.get("source_generation", 0)) > 0 and parameters.get("skill_definition_id") == NATURAL_SKILL_ID
	_third_skill_probe.merge({"stage": "natural_pointer_observed", "covered": covered,
		"intent": intent, "owner_receipt": receipt, "native_request_id": native_id}, true)
	var private_only := true
	for generic: Dictionary in _loop_receipts.slice(generic_start):
		if generic.get("intent_id") == intent.get("intent_id"):
			private_only = false
	var diagnostic: Dictionary = _flow.get("_last_receipt")
	_chapter_expect(covered and receipt.get("intent_id") == intent.get("intent_id") \
		and receipt.get("schema") == "V075OwnerPrivateApplicationReceiptV1" and receipt.get("accepted") == true \
		and receipt.get("receipt_scope") == "owner_private" and receipt.get("owner_player_id") == actor \
		and receipt.get("source_instance_id") == source_id and receipt.get("skill_definition_id") == NATURAL_SKILL_ID \
		and private_only and diagnostic.get("receipt_scope") == "owner_private_redacted" and not diagnostic.has("intent_id") \
		and not bool(_screen.get("_private_pending")) and not bool((dock.call("debug_snapshot") as Dictionary).get("submission_pending", true)),
		"one real click receives one exact owner-only acceptance and clears the pending Dock")
	var expected_feedback := "技能请求已接受。"
	var final_texts := {"action": action_status.text, "combat": combat_status.text}
	_third_skill_probe["owner_feedback"] = {"at_reply": reply_texts, "after_click": final_texts}
	_chapter_expect(reply_texts == [{"action": expected_feedback, "combat": expected_feedback}]
		and final_texts == reply_texts[0],
		"accepted private skill displays dedicated feedback in both real status labels")
	var after_assets := _runtime.get("_asset_state") as Dictionary
	var player_after := (after_assets.get("players", {}) as Dictionary).get(actor, {}) as Dictionary
	var expected_assets := (player_before.get("assets", {}) as Dictionary).duplicate(true)
	expected_assets["technology"] = int(expected_assets.get("technology", 0)) - 1
	var new_rows := (after_assets.get("receipts", []) as Array).slice(journal_start)
	var reserves: Array = new_rows.filter(func(row: Dictionary) -> bool:
		return row.get("operation_id") == "reserve_monster_skill_assets" and row.get("intent_id") == native_id \
			and row.get("actor_id") == actor and row.get("accepted") == true and row.get("outcome_id") == "reserved")
	var reserve: Dictionary = reserves[0] if reserves.size() == 1 else {}
	var settlements: Array = new_rows.filter(func(row: Dictionary) -> bool:
		return not reserve.is_empty() and row.get("action_id") == reserve.get("action_id") \
			and row.get("actor_id") == actor and row.get("operation_id") in ["commit_monster_skill_assets", "release_monster_skill_assets"])
	var commit: Dictionary = settlements[0] if settlements.size() == 1 else {}
	var after_skill := (combat.call("_checkpoint_state") as Dictionary).get("skill_state", {}) as Dictionary
	var resolved: Array = (after_skill.get("receipt_journal", []) as Array).filter(func(row: Dictionary) -> bool:
		return row.get("operation_id") == "resolve" and row.get("request_id") == native_id)
	var resolution: Dictionary = resolved[0] if resolved.size() == 1 else {}
	_third_skill_probe.merge({"asset_reserve": reserve, "asset_settlement": commit,
		"native_resolution": resolution, "before_assets": player_before.get("assets"),
		"after_assets": player_after.get("assets"), "clock_unchanged": _runtime.get("_clock_msec") == before_clock}, true)
	_chapter_expect(not reserve.is_empty() and commit.get("operation_id") == "commit_monster_skill_assets"
		and commit.get("accepted") == true and commit.get("outcome_id") == "assets_debited"
		and player_after.get("assets") == expected_assets and player_after.get("reserved_totals") == player_before.get("reserved_totals")
		and player_after.get("reservations") == player_before.get("reservations")
		and resolution.get("effect_committed") == true and resolution.get("asset_settlement_action") == "commit"
		and resolution.get("source_instance_id") == source_id and resolution.get("skill_definition_id") == NATURAL_SKILL_ID
		and resolution.get("owner_player_id") == actor
		and int(_runtime.get("_combat_request_sequence")) == before_seq + 1 and _runtime.get("_clock_msec") == before_clock,
		"same native request reserves once, resolves once and debits exactly one technology while paused")
	_third_verify_natural_skill_cues(_public_cues.slice(cue_start), resolution, intent, reserve, commit)
	_chapter_expect((_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_baseline_progress
		and str(_chapter_snapshot().get("status", "")) == "playing", "skill probe leaves the real chapter goal uncompleted and progress unchanged")
	if not _failures.is_empty():
		return false
	_third_skill_probe["stage"] = "paid_and_resolved"
	return true


func _third_verify_natural_skill_cues(
	cues: Array, resolution: Dictionary, intent: Dictionary,
	reserve: Dictionary, commit: Dictionary
) -> void:
	var matching: Array[Dictionary] = []
	var private_fields := ["skill_definition_id", "asset_cost_by_color", "target_request",
		"target_binding", "request_id", "reservation_id", "private_queue",
		"cooldown_remaining_batches", "owner_private_receipt"]
	var private_ids := [str(intent.get("intent_id", "")), str(resolution.get("request_id", "")),
		str(reserve.get("action_id", "")), str(commit.get("intent_id", "")), NATURAL_SKILL_ID, "折射劣光"]
	var public_only := true
	for cue: Dictionary in cues:
		if cue.get("event_kind") == "monster_private_skill_resolved" \
				and cue.get("observer_correlation_id") == resolution.get("public_result_id"):
			matching.append(cue)
		var serialized := JSON.stringify(cue)
		for field: String in private_fields:
			public_only = public_only and not serialized.contains('"%s":' % field)
		for id: String in private_ids:
			public_only = public_only and (id.is_empty() or not serialized.contains(id))
	var cue: Dictionary = matching[0] if matching.size() == 1 else {}
	var payload := cue.get("public_payload", {}) as Dictionary
	var parameters := intent.get("parameters", {}) as Dictionary
	var binding := parameters.get("target_binding", {}) as Dictionary
	_third_skill_probe["public_cue"] = cue
	_third_skill_probe["new_public_cue_count"] = cues.size()
	_chapter_expect(matching.size() == 1 and cue.get("audience_scope") == "PUBLIC"
		and cue.get("presentation_only") == true and cue.get("gameplay_mutation_count") == 0
		and cue.get("source_receipt_id") == resolution.get("receipt_id")
		and cue.get("source_receipt_fingerprint") == resolution.get("receipt_fingerprint")
		and cue.get("source_authority_sequence") == resolution.get("state_revision")
		and payload.get("public_effect_id") == "combat.effect.single_facility_damage"
		and payload.get("damage_amount") == 2
		and payload.get("source_instance_id") == parameters.get("source_instance_id")
		and payload.get("source_generation") == parameters.get("source_generation")
		and payload.get("target_facility_id") == binding.get("target_facility_id")
		and payload.get("outcome") == "resolved",
		"one native resolution produces the matching public cue with public source and target")
	_chapter_expect(not cues.is_empty() and public_only,
		"public combat cues exclude the private skill, request, target selection and fee fields")


func _third_print_batch_progress(batch: int) -> void:
	var owner := _runtime.get("_combat_owner") as Node
	var actor := str(_runtime.call("local_player_id"))
	var families: Dictionary = {}
	var active_count := 0
	if is_instance_valid(owner) and owner.has_method("public_monsters"):
		for value in owner.call("public_monsters") as Array:
			var source := value as Dictionary
			if str(source.get("owner_player_id", "")) == actor and str(source.get("status", "")) == "active":
				active_count += 1
				families[str(source.get("monster_family_id", ""))] = true
	var chapter := _chapter_snapshot()
	var objective := chapter.get("objective", {}) as Dictionary
	print("V076_THIRD_BATCH|wall_msec=%d|batch=%d|resolved_nonempty_batches=%d|purchase_count=%d|draw_count=%d|actual_local_active_count=%d|actual_local_active_family_count=%d|objective_family_count=%d|last_objective_reason=%s|chapter_status=%s" % [Time.get_ticks_msec() - _started_msec, batch, _third_batch_count, _third_purchases.size(), _third_draw_by_id.size(), active_count, families.size(), int(objective.get("distinct_family_count", -1)), str(chapter.get("last_objective_observation_reason", "")), str(chapter.get("status", ""))])


func _third_verify_source_chain(completion: Dictionary) -> bool:
	var checkpoint := _third_checkpoint()
	var combat := checkpoint.get("state", {}) as Dictionary
	var state := combat.get("monster_state", {}) as Dictionary
	var actor := str(_runtime.call("local_player_id"))
	var active: Array[Dictionary] = []
	var families: Array[String] = []
	for value in ThirdSourceCore.controlled_sources_for_player(state, actor):
		var source := value as Dictionary
		if str(source.get("status", "")) == "active":
			active.append(source.duplicate(true))
			var family := str(source.get("monster_family_id", ""))
			if family not in families:
				families.append(family)
	if not _chapter_expect(bool(ThirdSourceCore.validation_report(state).get("valid", false)) and active.size() == 2 and families.size() == 2 and _third_purchases.size() == 2, "actual native source state has exactly two active locally owned distinct families"):
		return false
	var deployments := completion.get("monster_deployment_evidence", []) as Array
	var proofs := completion.get("acquisition_proofs", []) as Array
	if not _chapter_expect(deployments.size() == 2 and proofs.size() == 2, "goal retains two acquisition and native DEPLOY_NEW payment proofs"):
		return false
	var verified_sources: Array[Dictionary] = []
	for source in active:
		var id := str(source.get("created_from_card_instance_id", ""))
		var purchase := _third_owned_by_id.get(id, {}) as Dictionary
		var draw := _third_draw_by_id.get(id, {}) as Dictionary
		var visible_batch := int(_third_visible_by_id.get(id, -1))
		var deployment: Dictionary = {}
		var proof: Dictionary = {}
		for value in deployments:
			var row := value as Dictionary
			if str(row.get("card_instance_id", "")) == id and str(row.get("source_instance_id", "")) == str(source.get("source_instance_id", "")):
				deployment = row
		for value in proofs:
			var row := value as Dictionary
			if str(row.get("card_instance_id", "")) == id:
				proof = row
		var accepted_play := false
		var accepted_play_index := -1
		for play_index in range(_chapter_play_start, _loop_plays.size()):
			var play := _loop_plays[play_index] as Dictionary
			if bool(play.get("accepted", false)) and str(play.get("card_instance_id", "")) == id and str((play.get("target", {}) as Dictionary).get("monster_card_mode", "")) == "DEPLOY_NEW" and int(play.get("batch", -1)) >= visible_batch:
				accepted_play = true
				accepted_play_index = play_index
		var native_matches := 0
		for value in state.get("receipt_journal", []) as Array:
			var receipt := value as Dictionary
			if str(receipt.get("receipt_id", "")) == str(deployment.get("native_receipt_id", "")) and str(receipt.get("receipt_fingerprint", "")) == str(deployment.get("native_receipt_fingerprint", "")) and str(receipt.get("card_instance_id", "")) == id and str(receipt.get("source_instance_id", "")) == str(source.get("source_instance_id", "")) and str(receipt.get("owner_player_id", "")) == actor and bool(receipt.get("accepted", false)) and str(receipt.get("outcome_id", "")) == "monster_card_resolved" and str(receipt.get("monster_card_mode", "")) == "DEPLOY_NEW" and bool(receipt.get("exact_once", false)):
				native_matches += 1
		var definition := LoopRegistry.definition(str(purchase.get("definition_id", "")))
		var color := str(definition.get("primary_color", ""))
		var valid := not purchase.is_empty() and str(proof.get("source_track_instance_id", "")) == str(purchase.get("source_instance_id", "")) and str(draw.get("schema", "")) == "V076OwnerPrivateCardLifecyclePresentationReceiptV1" and bool(draw.get("accepted", false)) and str(draw.get("owner_player_id", "")) == actor and str(draw.get("source_zone", "")) == "draw_pile" and str(draw.get("target_zone", "")) == "hand" and int(draw.get("observed_batch", -1)) > int(purchase.get("batch", -1)) and visible_batch >= int(draw.get("observed_batch", -1)) and accepted_play and str(deployment.get("monster_card_mode", "")) == "DEPLOY_NEW" and bool(deployment.get("asset_reservation_consumed", false)) and int((deployment.get("reserved_assets", {}) as Dictionary).get(color, -1)) == int(definition.get("primary_asset_cost", -2)) and native_matches == 1
		if not _chapter_expect(valid, "one exact native owned source traces real purchase, later draw, legal DEPLOY_NEW and consumed assets: " + id):
			return false
		verified_sources.append({"source_instance_id": source.get("source_instance_id"), "family_id": source.get("monster_family_id"), "owner_player_id": actor, "status": source.get("status"), "rank": source.get("rank"), "hp": source.get("hp"), "created_from_card_instance_id": id, "source_fingerprint": source.get("source_fingerprint"), "native_receipt_match_count": native_matches, "draw_batch": draw.get("observed_batch"), "hand_visible_submission_batch": visible_batch, "source_join": {"attempt": _third_current_attempt, "purchase_ref": {"owned_card_instance_id": id, "source_track_instance_id": purchase.get("source_instance_id"), "purchase_batch": purchase.get("batch"), "actual_purchase_canonical_sha256": ThirdIdentity.canonical_sha256(purchase), "full_evidence_location": "attempts[%d].purchases by owned_card_instance_id" % (_third_current_attempt - 1)}, "draw_ref": {"receipt_id": draw.get("receipt_id"), "receipt_fingerprint": draw.get("receipt_fingerprint"), "actual_draw_canonical_sha256": ThirdIdentity.canonical_sha256(draw), "full_evidence_location": "actual_owner_private_card_lifecycle by attempt + runtime_instance_id + receipt_id + card_instance_id"}, "accepted_play": {"original_event_index": accepted_play_index, "slice_start": _chapter_play_start, "accepted": accepted_play, "batch": (_loop_plays[accepted_play_index] as Dictionary).get("batch"), "target": (_loop_plays[accepted_play_index] as Dictionary).get("target"), "actual_play_canonical_sha256": ThirdIdentity.canonical_sha256(_loop_plays[accepted_play_index])}, "deployment_ref": {"native_receipt_id": deployment.get("native_receipt_id"), "native_receipt_fingerprint": deployment.get("native_receipt_fingerprint"), "asset_reservation_consumed": deployment.get("asset_reservation_consumed"), "reserved_assets": deployment.get("reserved_assets"), "full_evidence_location": "actual_full_native_completions[%d].monster_deployment_evidence by card_instance_id + source_instance_id" % (_third_current_attempt - 1)}}})
	var owner := _runtime.get("_combat_owner") as Node
	var debug: Dictionary = owner.call("debug_snapshot")
	if not _chapter_expect(bool((debug.get("combat_receipt_integrity", {}) as Dictionary).get("green", false)) and int(debug.get("combat_duplicate_effect_count", -1)) == 0, "real combat journal/effect witness has no repeated receipt or damage effect"):
		return false
	_third_source_evidence.append({"attempt": _third_current_attempt, "main_instance_id": _application.get_instance_id(), "coordinator_instance_id": _chapter_coordinator.get_instance_id(), "runtime_instance_id": _runtime.get_instance_id(), "checkpoint_fingerprint": checkpoint.get("checkpoint_fingerprint"), "monster_state_fingerprint": state.get("state_fingerprint"), "actual_local_active_sources": verified_sources, "combat_receipt_integrity": debug.get("combat_receipt_integrity"), "combat_duplicate_effect_count": debug.get("combat_duplicate_effect_count")})
	return true


func _third_progress_summary(progress: Dictionary, save_path: String = "") -> Dictionary:
	var ids: Array[String] = []
	var results: Array[Dictionary] = []
	var completed := progress.get("completed_by_chapter", {}) as Dictionary
	for key in completed:
		ids.append(str(key))
	ids.sort()
	for id in ids:
		var result := completed.get(id, {}) as Dictionary
		results.append({"chapter_id": id, "result_fingerprint": result.get("result_fingerprint"), "actual_result_canonical_sha256": ThirdIdentity.canonical_sha256(result)})
	var summary := {"schema": progress.get("schema"), "catalog_id": progress.get("catalog_id"), "revision": progress.get("revision"), "progress_fingerprint": progress.get("progress_fingerprint"), "actual_progress_canonical_sha256": ThirdIdentity.canonical_sha256(progress), "validation": ChapterProgress.validation_report(progress), "completed_chapter_ids": ids, "completion_fingerprints": results, "full_completion_documents_deduplicated_in_report": true}
	if not save_path.is_empty():
		summary["actual_save_path"] = save_path
		summary["actual_save_exists"] = FileAccess.file_exists(save_path)
		summary["actual_save_sha256"] = FileAccess.get_sha256(save_path) if FileAccess.file_exists(save_path) else ""
	return summary


func _third_compact_purchase(purchase: Dictionary) -> Dictionary:
	var compact := {"actual_purchase_canonical_sha256": ThirdIdentity.canonical_sha256(purchase)}
	for key in ["batch", "accepted", "source_instance_id", "owned_card_instance_id", "definition_id", "family_id", "domain", "cash_price", "resource_acquisition"]:
		if purchase.has(key):
			compact[key] = purchase[key]
	var transition := purchase.get("source_transition_evidence", {}) as Dictionary
	var evidence := {"actual_transition_canonical_sha256": ThirdIdentity.canonical_sha256(transition)}
	for key in ["verified", "destination_zone", "actual_new_destination_instance_ids", "expected_source_instance_id", "expected_definition_id", "expected_local_slot_index", "new_destination_count", "source_absent", "source_slot_empty", "track_revision_advanced", "receipt_identity_fields_were_not_invented"]:
		if transition.has(key):
			evidence[key] = transition[key]
	var accepted := transition.get("actual_accepted_receipt", {}) as Dictionary
	evidence["actual_accepted_receipt_canonical_sha256"] = ThirdIdentity.canonical_sha256(accepted)
	for key in ["schema", "intent_id", "intent_kind", "accepted", "reason_code", "receipt_id", "receipt_fingerprint"]:
		if accepted.has(key):
			evidence[key] = accepted[key]
	compact["source_transition_evidence"] = evidence
	return compact


func _third_compact_decisions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for decision in _third_decisions:
		var compact := {"actual_decision_canonical_sha256": ThirdIdentity.canonical_sha256(decision)}
		for key in ["attempt", "batch", "decision", "selected_key", "reason", "card_id", "definition_id", "target"]:
			if decision.has(key):
				compact[key] = decision[key]
		if decision.has("alternatives"):
			var alternatives := decision.get("alternatives", []) as Array
			var rows: Array[Array] = []
			for value in alternatives:
				var alternative := value as Dictionary
				rows.append([alternative.get("track_id"), alternative.get("definition_id"), alternative.get("family_id"), alternative.get("eligible_distinct_family"), alternative.get("claimable"), alternative.get("primary_color"), alternative.get("asset_cost"), alternative.get("support_score")])
			compact["alternatives_rows"] = rows
			compact["alternatives_columns_ref"] = "report_deduplication.decision_alternative_columns"
			compact["actual_alternatives_canonical_sha256"] = ThirdIdentity.canonical_sha256(alternatives)
		if decision.has("assets_after_reservation"):
			var assets := decision.get("assets_after_reservation", {}) as Dictionary
			compact["assets_after_reservation"] = {"valid": assets.get("valid"), "sum": assets.get("sum"), "actual_snapshot_canonical_sha256": ThirdIdentity.canonical_sha256(assets)}
		if decision.has("growth"):
			compact["growth_canonical_sha256"] = ThirdIdentity.canonical_sha256(decision.get("growth"))
		result.append(compact)
	return result


func _third_compact_attempts() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for attempt in _chapter_attempts:
		var compact := attempt.duplicate(true)
		var completion := compact.get("completion", {}) as Dictionary
		var attempt_number := int(compact.get("attempt", -1))
		compact["completion"] = {"chapter_id": completion.get("chapter_id"), "completed_batch_id": completion.get("completed_batch_id"), "result_fingerprint": completion.get("result_fingerprint"), "actual_completion_canonical_sha256": ThirdIdentity.canonical_sha256(completion), "full_document_location": "actual_full_native_completions[%d]" % (attempt_number - 1)}
		var purchases: Array[Dictionary] = []
		for value in attempt.get("purchases", []) as Array:
			purchases.append(_third_compact_purchase(value as Dictionary))
		compact["purchases"] = purchases
		var draws: Array[Dictionary] = []
		var original_draws := attempt.get("actual_draws", {}) as Dictionary
		for id in original_draws:
			var draw := original_draws[id] as Dictionary
			draws.append({"attempt": attempt_number, "card_instance_id": id, "receipt_id": draw.get("receipt_id"), "receipt_fingerprint": draw.get("receipt_fingerprint"), "actual_draw_canonical_sha256": ThirdIdentity.canonical_sha256(draw), "full_document_location": "actual_owner_private_card_lifecycle joined by attempt + runtime_instance_id + receipt_id + card_instance_id"})
		compact["actual_draws"] = draws
		result.append(compact)
	return result


func _third_compact_reloads() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for value in _chapter_reloads:
		var compact := value.duplicate(true)
		for key in compact.keys():
			var nested: Variant = compact[key]
			if nested is Dictionary and str((nested as Dictionary).get("schema", "")) == ChapterProgress.STATE_SCHEMA:
				compact[key] = _third_progress_summary(nested as Dictionary, str(compact.get("save_path", "")))
		result.append(compact)
	return result


func _third_write_bounded_evidence_sidecar(field: String, value: Array) -> Dictionary:
	# Report-only fallback; preserve the entire auxiliary array. Never change
	# gameplay, native completions, pointer rows, or the per-file report ceiling.
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or not DirAccess.dir_exists_absolute(_capture_root):
		return {"ok": false, "error": "bounded sidecar requires the existing guarded fresh E capture directory"}
	var safe_value: Variant = _json_safe(value)
	var text := JSON.stringify(safe_value) + "\n"
	var byte_count := text.to_utf8_buffer().size()
	if byte_count > MAX_REPORT_BYTES:
		return {"ok": false, "error": "complete auxiliary array exceeds the unchanged 192 KiB sidecar ceiling: " + field}
	var filename := "third-evidence-" + field + ".json"
	var path := _capture_root.path_join(filename)
	if FileAccess.file_exists(path):
		return {"ok": false, "error": "refusing to overwrite an existing bounded evidence sidecar: " + filename}
	var output := FileAccess.open(path, FileAccess.WRITE)
	if output == null:
		return {"ok": false, "error": "cannot open bounded evidence sidecar for write: " + filename}
	output.store_string(text)
	output.flush()
	var write_error := output.get_error()
	output.close()
	if write_error != OK:
		return {"ok": false, "error": "bounded evidence sidecar write/flush failed: " + filename}
	var expected_sha := text.sha256_text()
	var actual_bytes := FileAccess.get_file_as_bytes(path)
	if not FileAccess.file_exists(path) or actual_bytes.size() != byte_count or FileAccess.get_sha256(path) != expected_sha:
		return {"ok": false, "error": "bounded evidence sidecar complete byte readback/hash failed: " + filename}
	var stored_value: Variant = JSON.parse_string(actual_bytes.get_string_from_utf8())
	if not stored_value is Array or (stored_value as Array).size() != value.size():
		return {"ok": false, "error": "bounded evidence sidecar full array JSON readback failed: " + filename}
	return {"ok": true, "reference": {"schema": "BoundedEvidenceReferenceV1", "field": field, "file": filename, "data_path": "$", "sha256": expected_sha, "canonical_sha256": ThirdIdentity.canonical_sha256(stored_value), "canonical_value_domain": "JSON.parse_string(stored UTF8), ThirdIdentity.canonical_sha256", "source_canonical_sha256": ThirdIdentity.canonical_sha256(value), "byte_count": byte_count, "row_count": value.size(), "all_rows_retained": true, "maximum_file_bytes": MAX_REPORT_BYTES, "relative_to": "directory containing manifest.json", "resolve_before_existing_source_joins": true}}


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if not _failures.is_empty():
		_chapter_status = "FAIL"
	var input_summary: Array[Dictionary] = []
	for row in _input_trace:
		input_summary.append({"purpose": row.get("purpose"), "route": row.get("route"), "mouse_down": row.get("mouse_down"), "mouse_up": row.get("mouse_up"), "pressed": row.get("pressed"), "ok": row.get("ok"), "wall_msec": row.get("wall_msec")})
	var manifest := {"schema": "V076NaturalThirdChapterCaptureV1", "status": _chapter_status, "evidence_class": "PRODUCTION_MAIN_THIRD_CHAPTER_NORMAL_POINTER_AUTOMATION", "main_scene": MAIN_SCENE, "chapter_id": THIRD_ID, "scope": "third_saved_progress_readback_only" if _chapter_saved_only else "third_twin_monster_goal_not_five_chapter_or_fun_acceptance", "saved_only": _chapter_saved_only, "saved_only_readback": _chapter_saved_only_readback, "process_id": OS.get_process_id(), "window_size": _chapter_visual_size, "normal_pointer_navigation_automation": true, "natural_gameplay_automation": not _chapter_saved_only, "human_green": false, "human_fun_proven": false, "visual_acceptance": false, "production_green": false, "fixture_progress_count": 0, "direct_gameplay_command_count": 0, "direct_authority_state_write_count": 0, "video_count": 0, "native_diagnostic_capture_count": 0, "small_viewport_stills": _chapter_stills, "checks": _chapter_checks, "passed_checks": _chapter_passed_checks, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "maximum_wall_seconds": 600, "shared_wall_budget_seconds": 600, "maximum_nonempty_batches_per_attempt": 12, "maximum_attempt_count": 2, "maximum_nonempty_batches_total": 24, "configured_nonempty_batches_per_attempt": clampi(int(_loop_argument("--loop-max-batches", "12")), 1, 12), "actual_attempt_run_leases": _third_attempt_leases, "resolved_nonempty_batches_total": _third_batch_count, "prerequisite_actual_loaded_progress_summary": _third_progress_summary(_chapter_baseline_progress), "saved_progress_after_goal_summary": _third_progress_summary(_chapter_first_progress, str(_chapter_snapshot().get("save_path", ""))), "fresh_main_reloads": _third_compact_reloads(), "retry_genesis_verified": _third_retry_genesis_verified, "natural_goal_replay_verified": _third_goal_replay_verified, "standard_mode_reset_verified": _third_standard_reset_verified, "attempts": _third_compact_attempts(), "actual_full_native_completions": _third_completions, "actual_capacity_evidence": _third_capacity_evidence, "actual_native_source_evidence": _third_source_evidence, "timeline": _chapter_timeline, "free_new_run_evidence": _third_free_start_evidence, "full_progress_states_in_report": false, "input_failure_diagnostics": _third_input_diagnostics, "decisions": _third_compact_decisions(), "report_deduplication": {"schema": "V076ThirdReplayEvidenceReferencesV1", "decision_alternative_columns": ["track_id", "definition_id", "family_id", "eligible_distinct_family", "claimable", "primary_color", "asset_cost", "support_score"], "full_native_completions_retained": true, "full_lifecycle_retained": true, "all_existing_pointer_rows_retained": true, "purchase_draw_deploy_source_join": "actual_native_source_evidence.actual_local_active_sources.source_join", "match_text_alone_is_not_run_identity": true, "canonical_sha256_algorithm": "ThirdIdentity.canonical_sha256", "json_whitespace_only_compacted": true}, "actual_owner_private_card_lifecycle": _third_lifecycle, "normal_pointer_input_trace": input_summary, "limitations": ["deterministic seed still uses genuine local visible supply and DBG; no guaranteed family offer or initial hand", "active sources may be downed/destroyed by real opponents before full-batch goal", "default retry proves fresh genesis/save readback; --loop-third-replay=true requires a second full natural goal, each at most 12 nonempty batches and both sharing 600 seconds (total at most 24)", "static optional viewport stills are not animation or fluidity acceptance"], "failures": _failures}
	if _third_skill_probe_mode:
		manifest["schema"] = "V076NaturalLocalPrivateSkillProbeV1"
		manifest["scope"] = "first_paid_local_skill_in_live_third_chapter"
		manifest["evidence_class"] = "PRODUCTION_MAIN_NATURAL_LOCAL_SKILL_POINTER_AUTOMATION"
		manifest["natural_local_skill"] = _third_skill_probe
	var encoded := JSON.stringify(_json_safe(manifest)) + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		# Only auxiliary arrays may move intact to bounded adjacent sidecars.
		# Keep both full native completions and every existing pointer row inline.
		var dedup := manifest.get("report_deduplication", {}) as Dictionary
		dedup["bounded_evidence_reference_resolution"] = "When a named field is BoundedEvidenceReferenceV1, read its relative file beside manifest.json, verify byte_count/sha256/canonical_sha256 and substitute the complete root array before resolving existing source joins; attempt/runtime/receipt/card keys and row order are unchanged."
		var candidates: Array[Dictionary] = []
		for field in ["actual_capacity_evidence", "actual_native_source_evidence", "decisions", "actual_owner_private_card_lifecycle"]:
			var rows := manifest.get(field, []) as Array
			candidates.append({"field": field, "bytes": (JSON.stringify(_json_safe(rows)) + "\n").to_utf8_buffer().size()})
		candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return int(left["bytes"]) > int(right["bytes"]))
		for candidate in candidates:
			if encoded.to_utf8_buffer().size() <= MAX_REPORT_BYTES:
				break
			var field := str(candidate["field"])
			var stored := _third_write_bounded_evidence_sidecar(field, manifest[field] as Array)
			if not bool(stored.get("ok", false)):
				_fail(str(stored.get("error", "bounded sidecar write failed")))
				_chapter_status = "FAIL"
				manifest["status"] = "FAIL"
				encoded = JSON.stringify(_json_safe(manifest)) + "\n"
				break
			manifest[field] = stored["reference"]
			encoded = JSON.stringify(_json_safe(manifest)) + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		_fail("third JSON exceeds 192 KiB; no oversized report written")
		_chapter_status = "FAIL"
	elif not _capture_root.is_empty():
		var path := _capture_root.path_join("manifest.json")
		if FileAccess.file_exists(path):
			_fail("refusing to overwrite a third manifest")
			_chapter_status = "FAIL"
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("small third manifest cannot be saved")
				_chapter_status = "FAIL"
			else:
				output.store_string(encoded)
				output.flush()
				var write_error := output.get_error()
				output.close()
				if write_error != OK or not FileAccess.file_exists(path) or FileAccess.get_file_as_bytes(path).size() != encoded.to_utf8_buffer().size() or FileAccess.get_sha256(path) != encoded.sha256_text():
					_fail("third primary manifest write/flush or complete byte readback failed")
					_chapter_status = "FAIL"
	if _third_skill_probe_mode:
		print("V076_NATURAL_LOCAL_PRIVATE_SKILL|status=%s|covered=%s|stage=%s|checks=%d|failures=%s" % [
			_chapter_status, str(_third_skill_probe.get("covered", false)), str(_third_skill_probe.get("stage", "")),
			_chapter_checks, JSON.stringify(_failures)])
	else:
		print("V076_NATURAL_THIRD_CHAPTER|status=%s|passed=%d|checks=%d|failures=%d|nonempty_batches=%d|purchases=%d|json_bytes=%d|retry_genesis=%s|goal_replay=%s|standard_reset=%s|root=%s|human_fun_proven=false|human_green=false" % [_chapter_status, _chapter_passed_checks, _chapter_checks, _failures.size(), _third_batch_count, _loop_purchases.size(), encoded.to_utf8_buffer().size(), _third_retry_genesis_verified, _third_goal_replay_verified, _third_standard_reset_verified, _capture_root])
	if is_instance_valid(current_scene):
		var ending_scene := current_scene
		current_scene = null
		ending_scene.queue_free()
	await _frames(2)
	quit(0 if _chapter_status == "PASS" and _failures.is_empty() else 1)
