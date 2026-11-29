extends "res://tests/v076_natural_first_chapter_capture.gd"

# E-only candidate. Root must MCP-write/readback, parse, and run through the
# guarded Hidden entry. All actions use existing Main pointer/keyboard routes.
const FourthObjective := preload("res://scripts/v076/chapter/v076_military_chapter_objective.gd")
const FourthWitness := preload("res://scripts/v076/chapter/v076_military_chapter_witness.gd")
const FourthSourceCore := preload("res://scripts/v075/monster/v075_monster_source_core.gd")
const FourthCapacityPort := preload("res://scripts/v075/monster/v075_character_monster_capacity_port.gd")
const FourthIdentity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const THIRD_ID := "chapter.03.twin_monster_families"
const SECOND_ID := "chapter.02.normal_paid_facility"
const FOURTH_ID := "chapter.04.first_military_assault"

var _fourth_purchases: Array[Dictionary] = []
var _fourth_owned_by_id: Dictionary = {}
var _fourth_draw_by_id: Dictionary = {}
var _fourth_visible_by_id: Dictionary = {}
var _fourth_lifecycle: Array[Dictionary] = []
var _fourth_holds: Dictionary = {}
var _fourth_decisions: Array[Dictionary] = []
var _fourth_completions: Array[Dictionary] = []
var _fourth_capacity_evidence: Array[Dictionary] = []
var _fourth_source_evidence: Array[Dictionary] = []
var _fourth_batch_count := 0
var _fourth_attempt_purchase_start := 0
var _fourth_attempt_lifecycle_start := 0
var _fourth_retry_genesis_verified := false
var _fourth_goal_replay_verified := false
var _fourth_standard_reset_verified := false
var _fourth_input_diagnostics: Array[Dictionary] = []
var _fourth_free_start_evidence: Dictionary = {}
var _fourth_private_waits: Array[Dictionary] = []
var _fourth_modal_pointer: Array[Dictionary] = []
var _fourth_gui_military_requests: Dictionary = {}
var _fourth_private_acks: Array[Dictionary] = []
var _fourth_runtime_faults: Array[Dictionary] = []
var _fourth_active_gui_intent_id := ""
var _fourth_armed_card_id := ""
var _fourth_private_ack_start := 0
var _fourth_post_goal_public_step: Dictionary = {}
var _fourth_native_capture_diagnostic: Dictionary = {}
# 170-v6: external runtime89 pins chapter-goal readable layout 40287A02BBCAC4DB25DD49FB5B276B3A8441746AD4A8A2337943C71BFCA775EA.
# Only source metadata and self path change; all ready_r1 GUI, privacy, rule and deadline assertions remain.
var _fourth_attempt_epoch_start: Dictionary = {}
var _fourth_goal_disk_readbacks: Array[Dictionary] = []
var _fourth_auxiliary_file_count := 0


func _fourth_rect_data(rect: Rect2) -> Dictionary:
	return {"x": rect.position.x, "y": rect.position.y, "width": rect.size.x, "height": rect.size.y}


func _fourth_control_diagnostic(control: Control) -> Dictionary:
	if not is_instance_valid(control):
		return {"exists": false}
	var rect := control.get_global_rect()
	var ancestors: Array[Dictionary] = []
	var ancestor := control.get_parent()
	while ancestor != null:
		if ancestor is Control:
			var clip := ancestor as Control
			var ancestor_row := {"path": str(clip.get_path()), "class": clip.get_class(), "visible": clip.is_visible_in_tree(), "mouse_filter": clip.mouse_filter, "clip_contents": clip.clip_contents, "rect": _fourth_rect_data(clip.get_global_rect()), "encloses_control": clip.get_global_rect().encloses(rect)}
			if clip is ScrollContainer:
				ancestor_row["scroll_horizontal"] = (clip as ScrollContainer).scroll_horizontal
				ancestor_row["scroll_vertical"] = (clip as ScrollContainer).scroll_vertical
			ancestors.append(ancestor_row)
		ancestor = ancestor.get_parent()
	return {"exists": true, "path": str(control.get_path()), "class": control.get_class(), "instance_id": control.get_instance_id(), "inside_tree": control.is_inside_tree(), "visible": control.is_visible_in_tree(), "queued_for_deletion": control.is_queued_for_deletion(), "mouse_filter": control.mouse_filter, "disabled": (control as Button).disabled if control is Button else null, "button_held": (control as Button).is_pressed() if control is Button else null, "button_pressed": (control as Button).button_pressed if control is Button else null, "rect": _fourth_rect_data(rect), "root_encloses_control": root.get_visible_rect().encloses(rect), "harness_control_live": _loop_control_live(control), "ancestors": ancestors}


func _fourth_input_snapshot(stage: String, control: Control, remember: bool = true) -> Dictionary:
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
			overlays.append({"path": str(overlay.get_path()), "class": overlay.get_class(), "mouse_filter": overlay.mouse_filter, "rect": _fourth_rect_data(overlay.get_global_rect()), "covers_control_center": overlay.get_global_rect().has_point(center), "clip_contents": overlay.clip_contents})
	var setup: Dictionary = {}
	if is_instance_valid(_runtime) and _runtime.has_method("chapter_runtime_setup_snapshot"):
		setup = _runtime.call("chapter_runtime_setup_snapshot") as Dictionary
	var row := {"stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec, "loop_phase": _loop_phase(), "batch": _loop_batch(), "chapter_status": _chapter_snapshot().get("status"), "active_chapter_id": _chapter_snapshot().get("active_chapter_id"), "actual_runtime_setup": setup, "pacing_state": (_screen.get("_pacing_state") as Dictionary).duplicate(true) if is_instance_valid(_screen) else {}, "root_size": {"width": root.size.x, "height": root.size.y}, "content_scale_size": {"width": root.content_scale_size.x, "height": root.content_scale_size.y}, "root_visible_rect": _fourth_rect_data(root.get_visible_rect()), "mouse_position": {"x": root.get_mouse_position().x, "y": root.get_mouse_position().y}, "hovered_control": _fourth_control_diagnostic(hovered), "requested_control": _fourth_control_diagnostic(control), "visible_menu_popup_overlays": overlays}
	var screen_projection := _screen.get("_v075_snapshot") as Dictionary if is_instance_valid(_screen) else {}
	row["runtime_owner_phase"] = str(_runtime.call("phase")) if is_instance_valid(_runtime) and _runtime.has_method("phase") else "unavailable"
	row["runtime_owner_batch_number"] = _loop_batch()
	row["screen_projection_phase"] = str(screen_projection.get("phase", "unavailable"))
	row["screen_projection_batch_number"] = screen_projection.get("batch_number")
	var root_margin := _screen.get_node_or_null("RootMargin") as ScrollContainer if is_instance_valid(_screen) else null
	row["root_margin_scroll"] = {"exists": true, "path": str(root_margin.get_path()), "scroll_horizontal": root_margin.scroll_horizontal, "scroll_vertical": root_margin.scroll_vertical, "horizontal_scroll_mode": root_margin.horizontal_scroll_mode, "vertical_scroll_mode": root_margin.vertical_scroll_mode, "rect": _fourth_rect_data(root_margin.get_global_rect())} if is_instance_valid(root_margin) else {"exists": false}
	if not _input_trace.is_empty():
		var last := _input_trace.back() as Dictionary
		var trace: Dictionary = {}
		for key in ["purpose", "path", "route", "wall_msec", "mouse_down", "mouse_up", "pressed", "button_down", "button_up", "mouse_release_dispatched", "live_hover_and_lease_before_down", "live_hover_and_lease_before_up", "gui_states", "ok"]:
			trace[key] = last.get(key)
		row["last_pointer_trace"] = trace
	# Only input/UI and chapter public context. No card/enemy/private checkpoint.
	if remember:
		_fourth_input_diagnostics.append(row)
	return row


func _loop_set_speed(name: String, multiplier: int) -> bool:
	if name != "PauseButton" or multiplier != 0:
		return await super._loop_set_speed(name, multiplier)
	var original_ready_phase := _loop_phase()
	var original_ready_deadline := ChapterReadyHelper.phase_deadline(self, _current_chapter_ready, original_ready_phase)
	if not await ChapterReadyHelper.wait_ready(self, _current_chapter_ready, "before_original_two_gesture_pause", original_ready_phase, original_ready_deadline):
		_fourth_input_snapshot("pause_original_publication_readiness_failed", _visible_button(name))
		return false
	# Retry only the existing UI Pause gesture; never issue a command or pause
	# the owner directly. Current authoritative presentation pace confirms it.
	for attempt in range(2):
		if Time.get_ticks_msec() >= _deadline_msec:
			_fourth_input_snapshot("pause_global_time_budget_exceeded", _visible_button("PauseButton"))
			return false
		var pace := _screen.get("_pacing_state") as Dictionary
		if int(pace.get("effective_multiplier", -1)) == 0:
			return true
		var pause := _visible_button("PauseButton")
		var before := _fourth_input_snapshot("pause_before_pointer_attempt_%d" % (attempt + 1), pause, false)
		var phase_before := _loop_phase()
		if phase_before not in ["submission", "maintenance"] or pause == null:
			_fourth_input_snapshot("pause_not_retried_current_phase_or_control_unavailable", pause)
			return false
		var click_start := _input_trace.size()
		var delivered := await _loop_click(pause, "normal_fourth_pause_attempt_%d" % (attempt + 1))
		var after := _fourth_input_snapshot("pause_after_pointer_attempt_%d" % (attempt + 1), _visible_button("PauseButton"), false)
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
		_fourth_input_diagnostics.append(before)
		_fourth_input_diagnostics.append(after)
		if _loop_phase() != phase_before:
			_fourth_input_snapshot("pause_phase_changed_do_not_repeat_stale_pointer", _visible_button("PauseButton"))
			return false
		await _frames(3)
	_fourth_input_snapshot("pause_failed_after_two_normal_pointer_attempts", _visible_button("PauseButton"))
	return false


const ChapterReadyHelper := preload("res://tests/v076_natural_chapter_publication_ready_helper.gd")
var _current_chapter_ready: Dictionary = {"schema": "V076NaturalChapterReadinessV1", "scope": "original Pause GUI publication boundary only; existing two gestures and six response frames unchanged", "maximum_scalar_rows": 32, "wait_budget_extended": false, "force_hold_release": false, "authority_writes": 0, "extra_gestures": 0, "shared_phase_deadlines": {}, "rows": []}
var _current_chapter_ready_reference: Dictionary = {}


const CurrentChapterSourceGate := preload("res://tests/v076_current_chapter_source_gate_20261004.gd")
var _current_source_binding_start: Dictionary = {}
var _current_source_binding_finish: Dictionary = {}


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + clampi(int(_loop_argument("--loop-wall-seconds", "600")), 120, 600) * 1000
	_loop_phase_budget_ms = clampi(int(_loop_argument("--loop-phase-seconds", "90")), 30, 120) * 1000
	# one_batch suppresses monsters; this harness mode changes no game rules.
	_loop_mode = "chapter_military_assault"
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
		_fail("fourth supports only 1600x960 or 1280x800")
		await _finish()
		return
	_capture_root = OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or DisplayServer.get_name() == "headless" or FileAccess.file_exists(_capture_root.path_join("manifest.json")):
		_fail("fourth requires headed Hidden Main and fresh guarded E evidence")
		_capture_root = ""
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("fourth E evidence directory cannot be created")
		await _finish()
		return
	_current_source_binding_start = CurrentChapterSourceGate.bind("chapter.04.first_military_assault", "res://tests/v076_natural_fourth_chapter_replay_current_source_ready_r2_capture.gd")
	if not _chapter_expect(bool(_current_source_binding_start.get("valid", false)), "current final production, driver and parents plus actual default24 execution bind exactly before formal Main"):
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
	if not _chapter_expect(bool(ChapterProgress.validation_report(_chapter_baseline_progress).get("valid", false)) and prior.has(FIRST_ID) and prior.has(SECOND_ID) and prior.has(THIRD_ID) and int(_chapter_snapshot().get("progress_load_count", 0)) >= 1, "fourth requires actual existing first, second and third E disk completions") or not _chapter_check_saved_progress("fourth_actual_prerequisites_loaded"):
		await _finish()
		return
	if _chapter_saved_only:
		if await _chapter_verify_saved_only():
			_chapter_status = "PASS"
		await _finish()
		return
	if not await _chapter_start_selected() or not await _chapter_drive_goal(1):
		await _finish()
		return
	_chapter_first_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var complete := _chapter_first_progress.get("completed_by_chapter", {}) as Dictionary
	var revision := int(_chapter_baseline_progress.get("revision", -1)) + (0 if prior.has(FOURTH_ID) else 1)
	if not _chapter_expect(complete.has(FOURTH_ID) and complete.get(FIRST_ID) == prior.get(FIRST_ID) and complete.get(SECOND_ID) == prior.get(SECOND_ID) and complete.get(THIRD_ID) == prior.get(THIRD_ID) and int(_chapter_first_progress.get("revision", -2)) == revision, "real fourth saves one revision and preserves all three prior chapter results") or not _chapter_check_saved_progress("fourth_real_goal_saved"):
		await _finish()
		return
	if not await _fourth_verify_post_goal_public_step():
		await _finish()
		return
	if not await _chapter_click_result_and_rebind("retry", "fourth_retry_fresh_main") or not await _chapter_start_selected():
		await _finish()
		return
	_fourth_retry_genesis_verified = true
	if _loop_argument("--loop-fourth-replay", "false") == "true":
		if not await _chapter_drive_goal(2) or not _chapter_expect((_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_first_progress, "second real military goal preserves exact saved revision and result"):
			await _finish()
			return
		_fourth_goal_replay_verified = true
	else:
		var abort := _chapter_coordinator.call("abort_button") as Button
		if abort == null or not await _loop_click(abort, "normal_fourth_retry_exit_request"):
			_fail("normal retry chapter exit request is unavailable")
			await _finish()
			return
		await _frames(2)
	if not await _chapter_click_result_and_rebind("chapters", "fourth_completed_selector_reloaded"):
		await _finish()
		return
	if not _chapter_expect((_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_first_progress, "fresh Main reload after retry restores exact fourth progress"):
		await _finish()
		return
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var row := _chapter_find_row(selector.call("public_view_snapshot") as Dictionary)
	if not _chapter_expect(bool(row.get("completed", false)) and bool(row.get("unlocked", false)), "disk-restored fourth is visibly complete and replayable"):
		await _finish()
		return
	var close := selector.find_child("ChapterCloseButton", true, false) as Button
	if close == null or not await _loop_click(close, "normal_fourth_selector_close_to_root") or not await _fourth_start_free_game():
		_fail("normal independent free New Run did not start after fourth")
		await _finish()
		return
	if not await _loop_set_speed("PauseButton", 0) or not _fourth_check_capacity("standard_after_fourth", 1):
		await _finish()
		return
	if not _runtime.has_method("chapter_runtime_setup_snapshot"):
		_fail("actual Owner chapter setup snapshot is absent")
		await _finish()
		return
	var standard: Dictionary = _runtime.call("chapter_runtime_setup_snapshot")
	_fourth_standard_reset_verified = _chapter_expect(str(standard.get("chapter_id", "")).is_empty() and str(standard.get("match_victory_policy", "")) == "unchanged_runtime_default" and not bool(standard.get("standard_match_rules_changed", true)), "free New Run clears chapter role and restores normal victory policy")
	if _failures.is_empty():
		_chapter_status = "PASS"
	await _finish()


func _chapter_verify_saved_only() -> bool:
	var initial := _chapter_snapshot()
	var completed := _chapter_baseline_progress.get("completed_by_chapter", {}) as Dictionary
	if not _chapter_expect(_loop_phase() == "idle" and str(initial.get("status", "")) == "idle" and str(initial.get("active_chapter_id", "")).is_empty() and completed.has(FOURTH_ID) and int(_chapter_baseline_progress.get("revision", -1)) >= 4 and int(initial.get("progress_load_count", 0)) >= 1, "saved-only loads a real valid fourth completion in a new process without starting a world"):
		return false
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var row := _chapter_find_row(selector.call("public_view_snapshot") as Dictionary)
	var replay := selector.call("get_chapter_start_button", FOURTH_ID) as Button
	if replay == null or not await _fourth_reveal_start(replay) or not _chapter_expect(bool(row.get("completed", false)) and bool(row.get("unlocked", false)) and not replay.disabled and _loop_control_live(replay), "saved fourth is complete and its actual replay button is available without executing it"):
		return false
	var path := str(initial.get("save_path", "")).replace("\\", "/")
	var sha_before := FileAccess.get_sha256(path)
	_chapter_saved_only_readback = {"process_id": OS.get_process_id(), "progress_load_count": initial.get("progress_load_count"), "save_path": path, "save_sha256_before": sha_before, "progress_revision": _chapter_baseline_progress.get("revision"), "progress_fingerprint": _chapter_baseline_progress.get("progress_fingerprint"), "fourth_result_fingerprint": (completed.get(FOURTH_ID, {}) as Dictionary).get("result_fingerprint"), "selector_completed": true, "replay_action_live": true, "goal_executed": false}
	_chapter_record("fourth_saved_only_completed_selector_loaded")
	var close := selector.find_child("ChapterCloseButton", true, false) as Button
	if close == null or not await _loop_click(close, "normal_fourth_saved_only_close_to_root"):
		_fail("saved-only normal close did not restore root menu")
		return false
	await _frames(4)
	var lobby := _chapter_visible_lobby()
	var free_run := lobby.call("get_action_button", "new_run") as Button if lobby != null else null
	if not _chapter_expect(not selector.is_visible_in_tree() and free_run != null and not free_run.disabled and _loop_control_live(free_run), "saved-only restores a live independent free New Run without starting it") or not _chapter_check_saved_progress("fourth_saved_only_root_return"):
		return false
	var after := _chapter_snapshot()
	var after_path := str(after.get("save_path", "")).replace("\\", "/")
	var sha_after := FileAccess.get_sha256(after_path)
	_chapter_saved_only_readback["save_sha256_after"] = sha_after
	_chapter_saved_only_readback["progress_after_return_summary"] = _fourth_progress_summary(after.get("progress", {}) as Dictionary, after_path)
	if not _chapter_expect(after_path == path and not sha_before.is_empty() and sha_after == sha_before and (after.get("progress", {}) as Dictionary) == _chapter_baseline_progress, "saved-only navigation preserves exact saved bytes and completion revision"):
		return false
	return _chapter_expect(_loop_phase() == "idle" and _loop_plays.is_empty() and _loop_purchases.is_empty() and _loop_resolutions.is_empty() and _chapter_attempts.is_empty() and _fourth_completions.is_empty(), "fourth saved-only performs no gameplay action, goal or battle and no progress write")


func _fourth_start_free_game() -> bool:
	var receipt_start := _loop_receipts.size()
	var lobby := _chapter_visible_lobby()
	var free_run := lobby.call("get_action_button", "new_run") as Button if lobby != null else null
	var before := _fourth_input_snapshot("free_new_run_before_normal_root_button", free_run, false)
	# true assumes the caller already clicked New Run. Here only the tutorial
	# selector was closed; false performs that required normal menu gesture.
	var accepted := await _loop_start_normal_game(false)
	var start := _application.find_child("StartConfiguredButton", true, false) as Control if is_instance_valid(_application) else null
	var after := _fourth_input_snapshot("free_new_run_after_normal_setup_start", start, false)
	var typed: Array[Dictionary] = []
	for value in _loop_receipts.slice(receipt_start):
		var receipt := value as Dictionary
		if str(receipt.get("intent_kind", "")) != "new_game.start":
			continue
		var compact: Dictionary = {}
		for key in ["schema", "intent_id", "intent_kind", "accepted", "reason_code", "ruleset_id", "match_id", "player_count", "local_human_count", "ai_player_count", "binding"]:
			if receipt.has(key):
				compact[key] = receipt.get(key)
		compact["actual_receipt_canonical_sha256"] = FourthIdentity.canonical_sha256(receipt)
		typed.append(compact)
	_fourth_free_start_evidence = {"normal_root_new_run_gesture_required": true, "helper_restarted_argument": false, "accepted": accepted, "actual_new_game_start_receipts": typed, "final_owner_phase": after.get("runtime_owner_phase"), "final_screen_phase": after.get("screen_projection_phase"), "final_owner_batch_number": after.get("runtime_owner_batch_number"), "normal_configuration": _normal_configuration.duplicate(true)}
	if not accepted:
		_fourth_input_diagnostics.append(before)
		_fourth_input_diagnostics.append(after)
	return accepted


func _chapter_bind_main() -> bool:
	if not super._chapter_bind_main():
		return false
	if not _flow.has_signal("deck_lifecycle_presentation_receipt_ready"):
		_fail("real owner-private lifecycle signal is absent")
		return false
	if not _flow.is_connected("deck_lifecycle_presentation_receipt_ready", _fourth_on_lifecycle):
		_flow.connect("deck_lifecycle_presentation_receipt_ready", _fourth_on_lifecycle)
	for row in [{"node": _screen, "signal": "application_intent_requested", "callback": _fourth_on_actual_ui_intent}, {"node": _flow, "signal": "owner_private_receipt_ready", "callback": _fourth_on_actual_private_ack}, {"node": _runtime, "signal": "runtime_fault", "callback": _fourth_on_actual_runtime_fault}]:
		var source := row["node"] as Node
		if not source.has_signal(str(row["signal"])):
			_fail("fourth actual event source missing: " + str(row["signal"]))
			return false
		if not source.is_connected(str(row["signal"]), row["callback"]):
			source.connect(str(row["signal"]), row["callback"])
	return true


func _chapter_find_row(view: Dictionary) -> Dictionary:
	for value in ((view.get("projection", {}) as Dictionary).get("chapters", []) as Array):
		if value is Dictionary and str((value as Dictionary).get("chapter_id", "")) == FOURTH_ID:
			return (value as Dictionary).duplicate(true)
	return {}


func _chapter_check_selector(stage: String) -> bool:
	var selector := _chapter_coordinator.call("selection_panel") as Control
	if not _chapter_expect(root.size == _chapter_visual_size and root.content_scale_size == _chapter_visual_size and selector != null and selector.is_visible_in_tree(), "normal fourth selector fits requested viewport"):
		return false
	var view: Dictionary = selector.call("public_view_snapshot")
	var row := _chapter_find_row(view)
	var access := ChapterProgress.chapter_access(_chapter_snapshot().get("progress", {}) as Dictionary, FOURTH_ID)
	var start := selector.call("get_chapter_start_button", FOURTH_ID) as Button
	if not _chapter_expect(bool(access.get("available", false)) and bool(row.get("unlocked", false)) and start != null and not start.disabled and not (row.get("initial_setup_lines", []) as Array).is_empty(), "fourth actual prerequisite progress enables the declared chapter start"):
		return false
	_chapter_record(stage)
	return true


func _chapter_start_selected() -> bool:
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var start := selector.call("get_chapter_start_button", FOURTH_ID) as Button
	var receipt_start := _loop_receipts.size()
	if start == null or not await _fourth_reveal_start(start) or not await _loop_click(start, "normal_fourth_chapter_start") or not await _loop_wait_receipt(receipt_start, "new_game.start"):
		_fail("normal fourth chapter start was not accepted")
		return false
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	while Time.get_ticks_msec() < deadline:
		if str(_chapter_snapshot().get("status", "")) == "playing" and _loop_phase() == "submission":
			break
		await process_frame
	if not _chapter_expect(str(_chapter_snapshot().get("active_chapter_id", "")) == FOURTH_ID and _loop_phase() == "submission", "actual fourth enters production submission"):
		return false
	var coach := _visible_button("CoachSkipAll")
	if coach != null and not await _loop_click(coach, "normal_fourth_optional_legacy_coach_skip"):
		return false
	await _frames(3)
	if not await _loop_set_speed("PauseButton", 0):
		return false
	var assets := _chapter_local_assets()
	var objective := _chapter_snapshot().get("objective", {}) as Dictionary
	if not _chapter_expect(bool(assets.get("valid", false)) and int(assets.get("sum", -1)) == 0 and _loop_owned_facilities().is_empty() and _chapter_occupied_slots() == 0 and not bool(objective.get("completed", true)), "fourth retry/genesis starts zero assets, empty facilities and empty goal") or not _fourth_check_capacity("fourth_genesis", 1):
		return false
	if not _runtime.has_method("chapter_runtime_setup_snapshot"):
		_fail("actual Owner chapter setup snapshot is absent")
		return false
	var setup: Dictionary = _runtime.call("chapter_runtime_setup_snapshot")
	if not _chapter_expect(str(setup.get("chapter_id", "")) == FOURTH_ID and str(setup.get("match_victory_policy", "")) == "chapter_goal_only" and not bool(setup.get("standard_match_rules_changed", true)), "actual fourth alone consumes the goal-only victory policy"):
		return false
	_chapter_play_start = _loop_plays.size()
	_chapter_resolution_start = _loop_resolutions.size()
	_fourth_attempt_purchase_start = _loop_purchases.size()
	_fourth_attempt_lifecycle_start = _fourth_lifecycle.size()
	_fourth_purchases.clear()
	_fourth_owned_by_id.clear()
	_fourth_draw_by_id.clear()
	_fourth_visible_by_id.clear()
	_loop_attempts.clear()
	_loop_roles = {"factory": 0, "market": 0, "warehouse": 0, "monster": 0, "military": 0, "resource_acquisition": 0}
	_loop_factory_color = ""
	_fourth_attempt_epoch_start = _fourth_event_epoch()
	_chapter_record("fourth_genesis")
	await _chapter_capture_still("fourth_genesis")
	return true


func _fourth_reveal_start(start: Button) -> bool:
	# ChapterScroll follows focus. Real Tab gestures reveal the fourth row; do
	# not write scroll_vertical or call the start signal directly.
	for attempt in range(16):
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
		_input_trace.append({"purpose": "normal_fourth_selector_tab_scroll_%d" % attempt, "route": "Input.parse_input_event Tab focus with production ScrollContainer.follow_focus", "ok": start.has_focus(), "wall_msec": Time.get_ticks_msec() - _started_msec})
	_fail("fourth start could not be revealed by bounded normal Tab/focus scrolling")
	return false


func _fourth_checkpoint() -> Dictionary:
	var owner := _runtime.get("_combat_owner") as Node
	if not is_instance_valid(owner) or not owner.has_method("capture_checkpoint"):
		return {}
	# Read only. No checkpoint/native state is written to disk or sent to HUD.
	return owner.call("capture_checkpoint", "checkpoint.chapter.fourth.test.read") as Dictionary


func _fourth_check_capacity(stage: String, local_expected: int) -> bool:
	var checkpoint := _fourth_checkpoint()
	var state := (checkpoint.get("state", {}) as Dictionary).get("monster_state", {}) as Dictionary
	if not _chapter_expect(bool(FourthSourceCore.validation_report(state).get("valid", false)), "actual combat checkpoint monster state is valid: " + stage):
		return false
	var actor := str(_runtime.call("local_player_id"))
	var players := state.get("player_ids", []) as Array
	var semantics := state.get("character_capacity_semantics", {}) as Dictionary
	var compact := {"stage": stage, "actual_local_player_id": actor, "checkpoint_fingerprint": checkpoint.get("checkpoint_fingerprint"), "monster_state_fingerprint": state.get("state_fingerprint"), "capacities": {}}
	var valid := players.size() == 4 and players.has(actor)
	for player in players:
		var id := str(player)
		var semantic := semantics.get(id, {}) as Dictionary
		var capacity := FourthCapacityPort.capacity_receipt(semantic)
		var actual := FourthSourceCore.capacity_for_player(state, id)
		(compact["capacities"] as Dictionary)[id] = {"effective_capacity": actual, "port_accepted": capacity.get("accepted"), "semantic_revision": semantic.get("revision"), "modifier": semantic.get("monster_control_capacity_modifier")}
		valid = valid and bool(capacity.get("accepted", false)) and actual == (local_expected if id == actor else 1)
	_fourth_capacity_evidence.append(compact)
	return _chapter_expect(valid, "actual validated semantic gives local %d and every AI 1: %s" % [local_expected, stage])


func _fourth_family(definition: Dictionary) -> String:
	var kind := str(definition.get("card_type", ""))
	return kind.trim_prefix("military.") if kind.begins_with("military.") else ""


func _fourth_restore_holds() -> void:
	for key in _fourth_holds:
		_loop_attempts[key] = int(_fourth_holds[key])
	_fourth_holds.clear()


func _fourth_hold_others(keys: Array[String], selected: String) -> void:
	for key in keys:
		if key != selected:
			_fourth_holds[key] = int(_loop_attempts.get(key, 0))
			_loop_attempts[key] = 2


func _loop_combat_purchase_held_reason(_domain: String, _commodity: bool) -> String:
	# One military purchase is selected by the explicit chapter strategy.
	return ""


func _loop_try_wanted_monster_merge() -> void:
	# This military chapter needs no monster merge. Do not mutate world/deck merely
	# to speed this harness; actual Starter consumption keeps the DBG moving.
	pass


func _fourth_support_score(color: String) -> int:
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
	_fourth_restore_holds()
	if _fourth_purchases.size() >= 1:
		return false
	var rail := _screen.find_child("TrackRail", true, false) as Control
	if rail == null:
		return false
	var families: Array[String] = []
	for purchase in _fourth_purchases:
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
		var family := _fourth_family(definition)
		var score := _fourth_support_score(str(definition.get("primary_color", "")))
		var eligible := not family.is_empty() and family not in families and int(definition.get("level", -1)) == 1 and int(definition.get("primary_asset_cost", -1)) == 2
		alternatives.append({"track_id": payload.get("instance_id"), "definition_id": definition.get("definition_id"), "family_id": family, "eligible_rank1_military": eligible, "claimable": payload.get("claimable"), "primary_color": definition.get("primary_color"), "asset_cost": definition.get("primary_asset_cost"), "support_score": score})
		if eligible and _loop_control_live(control) and bool(payload.get("claimable", false)) and int(_loop_attempts.get(key, 0)) < 2 and score > best_score:
			selected = key
			selected_family = family
			best_score = score
	_fourth_decisions.append({"batch": batch, "decision": "early_supported_rank1_military_purchase", "alternatives": alternatives, "selected_key": selected, "policy": "first one rank1 military; prefer actual matching Starter production/consumption colors; no other paid fillers"})
	if selected.is_empty():
		return false
	_fourth_hold_others(keys, selected)
	var before := _loop_purchases.size()
	var attempted := await super._loop_try_purchase(batch)
	_fourth_restore_holds()
	if _loop_purchases.size() > before:
		var purchase: Dictionary = _loop_purchases.back().duplicate(true)
		var evidence := purchase.get("source_transition_evidence", {}) as Dictionary
		var ids := evidence.get("actual_new_destination_instance_ids", []) as Array
		if not _chapter_expect(bool(evidence.get("verified", false)) and str(evidence.get("destination_zone", "")) == "personal_discard" and ids.size() == 1, "real military purchase commits exactly one new owned discard instance"):
			return false
		purchase["family_id"] = selected_family
		purchase["owned_card_instance_id"] = str(ids[0])
		_fourth_purchases.append(purchase)
		_fourth_owned_by_id[str(ids[0])] = purchase.duplicate(true)
		print("V076_FOURTH_PURCHASE|wall_msec=%d|batch=%d|source_track_id=%s|owned_card_id=%s|family=%s|definition_id=%s|accepted=true" % [Time.get_ticks_msec() - _started_msec, batch, str(purchase.get("source_instance_id", "")), str(ids[0]), selected_family, str(purchase.get("definition_id", ""))])
	return attempted


func _loop_try_play(batch: int) -> bool:
	_fourth_restore_holds()
	var tab := _visible_button("GeneralHandTabButton")
	if tab != null and not tab.button_pressed and not await _loop_click(tab, "normal_fourth_general_hand"):
		return false
	var rail := _screen.find_child("HandRail", true, false) as Control
	if rail == null:
		return false
	var needed_colors: Array[String] = []
	for purchase in _fourth_purchases:
		var color := str(LoopRegistry.definition(str(purchase.get("definition_id", ""))).get("primary_color", ""))
		if color not in needed_colors:
			needed_colors.append(color)
	var keys: Array[String] = []
	var selected := ""
	var best := -1
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	var alternatives: Array[Dictionary] = []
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
		# Private military options are already authorized separately; ordinary
		# public submission affordability may have no row for a private card.
		var affordable := not affordability.has("accepted") or bool(affordability.get("accepted"))
		var score := -1
		if not options.is_empty() and affordable:
			if domain == "military" and _fourth_owned_by_id.has(id) and int(_loop_roles.get("military", 0)) == 0:
				for option in options:
					if str(option.get("task_kind", "")) == "assault_region" and _loop_region_has_enemy(str(option.get("target_region_id", ""))):
						score = 1000
			elif domain == "facility" and str(definition.get("origin_class", "")) == "starter_bootstrap" and int(definition.get("primary_asset_cost", -1)) == 0:
				score = 100 if str(definition.get("primary_color", "")) in needed_colors else 10
				if str(definition.get("card_type", "")) == "factory":
					score += 5
		alternatives.append({"card_instance_id": id, "definition_id": payload.get("definition_id"), "domain": domain, "actual_legal_option_count": options.size(), "affordability": affordability, "strategy_score": score})
		if score > best:
			best = score
			selected = key
	_fourth_decisions.append({"batch": batch, "decision": "choose_current_hand_action", "actual_alternatives": alternatives, "selected_key": selected, "policy": "own acquired affordable region assault first; matching-color Starter then other legal Starter clears retained hand"})
	if selected.is_empty():
		return false
	_fourth_hold_others(keys, selected)
	_fourth_armed_card_id = selected.get_slice(":", 2)
	_fourth_active_gui_intent_id = ""
	_fourth_private_ack_start = _fourth_private_acks.size()
	var before := _loop_plays.size()
	var assets_before := _chapter_local_assets()
	var attempted := await super._loop_try_play(batch)
	_fourth_restore_holds()
	if _loop_plays.size() > before:
		var play: Dictionary = _loop_plays.back()
		_fourth_decisions.append({"batch": batch, "decision": "accepted_real_hand_action", "card_id": play.get("card_instance_id"), "definition_id": play.get("definition_id"), "domain": play.get("domain"), "target": play.get("target"), "assets_before_confirmation": assets_before, "assets_after_confirmation": _chapter_local_assets(), "actual_primary_asset_cost": play.get("actual_primary_asset_cost"), "policy": "existing normal UI only; private assault does not enter the public five action slots"})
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
	if domain != "military":
		return {}
	var choices := _screen.find_child("RegionPopupTargetChoices", true, false) as Control
	if choices == null or not choices.is_visible_in_tree():
		return {}
	var best: Dictionary = {}
	var best_score := -1
	var alternatives: Array[Dictionary] = []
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
			var region := str(metadata.get("target_region_id", ""))
			var eligible := str(metadata.get("task_kind", "")) == "assault_region" and _loop_region_has_enemy(region)
			alternatives.append({"index": index, "option_id": metadata.get("option_id"), "candidate_fingerprint": metadata.get("candidate_fingerprint"), "task_kind": metadata.get("task_kind"), "target_region_id": region, "enabled": metadata.get("enabled"), "asset_cost": metadata.get("asset_cost"), "primary_color": metadata.get("primary_color"), "public_enemy_facility_region": _loop_region_has_enemy(region), "eligible_chapter_strategy": eligible, "actual_ui_metadata_canonical_sha256": FourthIdentity.canonical_sha256(metadata)})
			if not eligible:
				continue
			# Choose among legal UI targets using public ownership only; never
			# inspect hidden inventory, opponent hands or rewrite a target.
			var score := 10
			if score > best_score:
				best_score = score
				best = {"menu": menu, "choose": choose, "index": index, "metadata": metadata.duplicate(true)}
	_fourth_decisions.append({"batch": _loop_batch(), "decision": "military_task_target_alternatives", "alternatives": alternatives, "selected": best.get("metadata", {}), "purpose": "rank1 private assault_region against actual public opponent facilities"})
	if best.is_empty() or not await _loop_select_option(best["menu"] as OptionButton, int(best["index"]), "normal_military_target_menu"):
		return {}
	var menu := best["menu"] as OptionButton
	var current := menu.get_item_metadata(menu.selected) as Dictionary
	# Existing military choice control changes its pressed state in response to
	# the normal gesture; keep the existing Loop's exact purpose/release route.
	if current != (best["metadata"] as Dictionary) or not await _loop_click(best["choose"] as Button, "normal_military_target_choice", false):
		return {}
	return current.duplicate(true)


func _fourth_on_lifecycle(receipt: Dictionary) -> void:
	var kind := str(receipt.get("event_kind", ""))
	if kind not in ["CARD_ACQUIRE", "CARD_DRAW"] or not bool(receipt.get("current_player_authorized", false)):
		return
	var cards: Array = receipt.get("drawn_card_projections", []) as Array if kind == "CARD_DRAW" else [receipt.get("card_projection", {})]
	for value in cards:
		if not value is Dictionary:
			continue
		var card := value as Dictionary
		var compact := {"observed_batch": _loop_batch(), "wall_msec": Time.get_ticks_msec() - _started_msec, "card_instance_id": card.get("instance_id"), "card_definition_id": card.get("definition_id", card.get("card_definition_id"))}
		for key in ["schema", "event_kind", "accepted", "owner_player_id", "batch_id", "source_zone", "target_zone", "source_track_instance_id", "source_authority_receipt_id", "source_receipt_id", "source_receipt_fingerprint", "receipt_id", "receipt_fingerprint"]:
			compact[key] = receipt.get(key)
		_fourth_lifecycle.append(compact)
		var id := str(compact.get("card_instance_id", ""))
		if kind == "CARD_DRAW" and _fourth_owned_by_id.has(id) and not _fourth_draw_by_id.has(id):
			_fourth_draw_by_id[id] = compact.duplicate(true)


func _fourth_observe_hand() -> void:
	var facts := ((_screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	for value in facts.get("hand", []) as Array:
		var id := str((value as Dictionary).get("instance_id", ""))
		if _fourth_owned_by_id.has(id) and not _fourth_visible_by_id.has(id):
			_fourth_visible_by_id[id] = _loop_batch()


func _chapter_drive_goal(attempt: int) -> bool:
	var maximum := clampi(int(_loop_argument("--loop-max-batches", "12")), 1, 12)
	var count := 0
	var progress_before := (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	while Time.get_ticks_msec() < _deadline_msec and count < maximum and _fourth_batch_count < maximum * 2 + 1 and _failures.is_empty():
		if str(_chapter_snapshot().get("status", "")) == "completed":
			break
		if _loop_phase() != "submission" and not await _loop_wait_for_submission():
			_fourth_input_snapshot("wait_for_submission_failed", _visible_button("PauseButton"))
			return false
		if _loop_phase() != "submission":
			_fail("fourth cannot choose a legal action in phase '%s'" % _loop_phase())
			return false
		if not await _loop_set_speed("PauseButton", 0):
			_fourth_input_snapshot("legal_submission_pause_failed", _visible_button("PauseButton"))
			return false
		var batch := _loop_batch()
		_fourth_observe_hand()
		if _fourth_purchases.is_empty():
			for gesture in range(3):
				if not _fourth_purchases.is_empty() or not await _loop_try_purchase(batch):
					break
		var play_start := _loop_plays.size()
		for gesture in range(5):
			if not await _loop_try_play(batch):
				break
			if int(_loop_roles.get("military", 0)) > 0:
				break
		if not _chapter_expect(_loop_plays.size() > play_start, "fourth progresses through real accepted legal hand actions instead of empty passes"):
			_fourth_decisions.append({"batch": batch, "decision": "bounded_strategy_blocked_no_accepted_action", "growth": _loop_growth_summary(), "purchased_goal_cards": _fourth_purchases, "reason": "supply, retained hand, affordability and current legal target require diagnosis; no injected grant"})
			return false
		if int(_loop_roles.get("military", 0)) > 0:
			# Buy/draw/confirm/dispatch are not a success. Resume via the real UI
			# and observe the mission's independent native completion, without a
			# public submission lock or a fabricated action slot/fixture receipt.
			if not _chapter_expect((_chapter_snapshot().get("progress", {}) as Dictionary) == progress_before or str(_chapter_coordinator.get("_status")) == "completed", "confirmation changes no progress unless the distinct native mission has already really completed"):
				return false
			# The genuine native completion can open the exclusive result Window
			# and automatically pause during the normal resume-button gesture.
			# A completed goal must not be resumed merely to satisfy a UI oracle.
			if str(_chapter_coordinator.get("_status")) != "completed":
				var resumed := await _loop_set_speed("PauseButton", 1)
				if not resumed and str(_chapter_coordinator.get("_status")) != "completed":
					_fail("normal pacing could not resume the dispatched private military mission")
					return false
			if not await _fourth_wait_for_private_goal():
				return false
			break
		if not _chapter_expect(not bool((_chapter_snapshot().get("objective", {}) as Dictionary).get("completed", true)) and (_chapter_snapshot().get("progress", {}) as Dictionary) == progress_before, "purchase, DBG draw and public Starter actions alone do not complete the military goal"):
			return false
		var lock := _visible_button("LockButton")
		var receipt_start := _loop_receipts.size()
		if lock == null or not await _loop_click(lock, "normal_fourth_nonempty_growth_submission_lock") or not await _loop_wait_receipt(receipt_start, "submission.lock") or not await _loop_set_speed("PauseButton", 1) or not await _loop_wait_batch_resolved(batch):
			_fail("fourth normal growth lock/full batch failed")
			return false
		count += 1
		_fourth_batch_count += 1
		_chapter_record("fourth_growth_full_batch_resolved")
		_fourth_print_batch_progress(batch)
	var result := _chapter_snapshot()
	var completion := ((result.get("objective", {}) as Dictionary).get("completion", {}) as Dictionary).duplicate(true)
	if not _chapter_expect(str(result.get("status", "")) == "completed" and str(completion.get("completion_boundary", "")) == "private_direct_action_withdrawn", "fourth actual local military goal completes on its private withdrawn boundary") or not _fourth_verify_source_chain(completion):
		return false
	# Read the actual saved progress immediately after each genuine goal,
	# before a retry or return can reload another Coordinator.
	if not _chapter_check_saved_progress("fourth_attempt_%d_goal_immediate" % attempt):
		return false
	var epoch := _fourth_event_epoch()
	var same_epoch := true
	for identity in ["main_instance_id", "coordinator_instance_id", "runtime_instance_id", "flow_instance_id", "screen_instance_id", "actual_match_id", "actual_local_player_id"]:
		same_epoch = same_epoch and epoch.get(identity) == _fourth_attempt_epoch_start.get(identity)
	if not _chapter_expect(same_epoch, "actual fourth completion belongs to the same Main/Coordinator/Runtime instance epoch that started this attempt"):
		return false
	var save_path := str(_chapter_snapshot().get("save_path", "")).replace("\\", "/")
	_fourth_goal_disk_readbacks.append({"attempt": attempt, "actual_epoch": epoch, "save_path": save_path, "save_sha256": FileAccess.get_sha256(save_path), "actual_progress_canonical_sha256": FourthIdentity.canonical_sha256(_chapter_snapshot().get("progress", {})), "goal_result_fingerprint": completion.get("result_fingerprint"), "completion_boundary": completion.get("completion_boundary"), "actual_completion_canonical_sha256": FourthIdentity.canonical_sha256(completion), "file_var_false_restore_exact": true})
	await _frames(3)
	for action in ["retry", "chapters", "continue"]:
		var button := _chapter_coordinator.call("get_result_button", action) as Button
		if not _chapter_expect(button != null and _loop_control_live(button), "completed military lesson exposes its real Window " + action + " action"):
			return false
	_fourth_completions.append(completion)
	_chapter_attempts.append({"attempt": attempt, "nonempty_growth_batches": count, "purchases": _fourth_purchases.duplicate(true), "actual_draws": _fourth_draw_by_id.duplicate(true), "actual_hand_submission_batches": _fourth_visible_by_id.duplicate(true), "actual_epoch_start": _fourth_attempt_epoch_start.duplicate(true), "actual_epoch_end": _fourth_event_epoch(), "completion": completion})
	await _chapter_capture_still("fourth_completed")
	return true


func _fourth_print_batch_progress(batch: int) -> void:
	var chapter := _chapter_snapshot()
	var objective := chapter.get("objective", {}) as Dictionary
	print("V076_FOURTH_BATCH|wall_msec=%d|batch=%d|resolved_nonempty_growth_batches=%d|purchase_count=%d|draw_count=%d|accepted_local_military=%d|objective_military_draw_count=%d|last_objective_reason=%s|chapter_status=%s" % [Time.get_ticks_msec() - _started_msec, batch, _fourth_batch_count, _fourth_purchases.size(), _fourth_draw_by_id.size(), int(_loop_roles.get("military", 0)), int(objective.get("drawn_military_count", -1)), str(chapter.get("last_objective_observation_reason", "")), str(chapter.get("status", ""))])


func _fourth_verify_source_chain(completion: Dictionary) -> bool:
	var actor := str(_runtime.call("local_player_id"))
	var witness := completion.get("military_native_witness", {}) as Dictionary
	if not _chapter_expect(bool(FourthObjective.validate_completion(completion).get("valid", false)) and bool(FourthWitness.validation_report(witness).get("valid", false)) and str(witness.get("actor_id", "")) == actor and str(witness.get("local_player_id", "")) == actor, "completion validates an actual locally owned paid private military action, excluding AI acknowledgement owner aliases"):
		return false
	var id := str(witness.get("card_instance_id", ""))
	var purchase := _fourth_owned_by_id.get(id, {}) as Dictionary
	var draw := _fourth_draw_by_id.get(id, {}) as Dictionary
	var proofs := completion.get("acquisition_proofs", []) as Array
	var proof := proofs[0] as Dictionary if proofs.size() == 1 else {}
	var visible_batch := int(_fourth_visible_by_id.get(id, -1))
	var accepted: Dictionary = {}
	for play in _loop_plays.slice(_chapter_play_start):
		if bool(play.get("accepted", false)) and str(play.get("domain", "")) == "military" and str(play.get("card_instance_id", "")) == id and str((play.get("target", {}) as Dictionary).get("task_kind", "")) == "assault_region":
			accepted = play.duplicate(true)
			break
	var mission := witness.get("mission_receipt", {}) as Dictionary
	var lock := witness.get("mission_lock", {}) as Dictionary
	var consumption := witness.get("asset_consumption", {}) as Dictionary
	var reservation := consumption.get("reservation_receipt", {}) as Dictionary
	var withdrawal := witness.get("dbg_withdrawal_receipt", {}) as Dictionary
	var definition := LoopRegistry.definition(str(witness.get("card_definition_id", "")))
	var color := str(definition.get("primary_color", ""))
	var valid := _fourth_purchases.size() == 1 and not purchase.is_empty() and str(proof.get("source_track_instance_id", "")) == str(purchase.get("source_instance_id", "")) and str(purchase.get("definition_id", "")) == str(witness.get("card_definition_id", "")) and str(draw.get("schema", "")) == "V076OwnerPrivateCardLifecyclePresentationReceiptV1" and bool(draw.get("accepted", false)) and str(draw.get("owner_player_id", "")) == actor and str(draw.get("source_zone", "")) == "draw_pile" and str(draw.get("target_zone", "")) == "hand" and int(draw.get("observed_batch", -1)) > int(purchase.get("batch", -1)) and visible_batch >= int(draw.get("observed_batch", -1)) and not accepted.is_empty() and str((accepted.get("target", {}) as Dictionary).get("target_region_id", "")) == str(lock.get("target_region_id", "")) and int(accepted.get("actual_primary_asset_cost", -1)) == 2 and int((reservation.get("reserved_asset_cost_by_color", {}) as Dictionary).get(color, -1)) == 2 and str(consumption.get("outcome", "")) == "consumed" and str(mission.get("mission_state_after", "")) == "withdrawn" and bool(withdrawal.get("success", false)) and (withdrawal.get("changed_instance_ids", []) as Array) == [id]
	if not _chapter_expect(valid, "same card traces real paid track purchase, later ordinary draw, actual legal target confirmation, primary2 consumption and native discard withdrawal"):
		return false
	var actual_damage := 0
	var hit_ids := {}
	var destroyed_ids := {}
	var sinks: Array[Dictionary] = []
	for value in (witness.get("damage_settlement", {}) as Dictionary).get("facility_receipts", []) as Array:
		var sink := value as Dictionary
		var before := int(sink.get("damage_points_before", -1))
		var after := int(sink.get("damage_points_after", -1))
		var increase := after - before
		if sink.get("accepted") == true and increase > 0:
			actual_damage += increase
			hit_ids[sink["target_facility_id"]] = true
			if sink.get("facility_destroyed") == true:
				destroyed_ids[sink["target_facility_id"]] = true
			sinks.append({"target_facility_id": sink.get("target_facility_id"), "target_generation_id": sink.get("target_generation_id"), "requested_applied_damage": sink.get("applied_damage"), "damage_points_before": before, "damage_points_after": after, "actual_damage_increase": increase, "application_count_after": sink.get("application_count_after"), "receipt_fingerprint": sink.get("receipt_fingerprint")})
	if not _chapter_expect(actual_damage > 0 and not sinks.is_empty() and witness.get("execution_count") == 1 and witness.get("withdrawal_intent_count") == 1, "at least one actual opponent facility loses HP once, and the native mission executes/withdraws once"):
		return false
	var label := _chapter_coordinator.get("_result_text") as Label
	var expected := "Opposing facilities · %d hit, %d destroyed.\nYour unit paid its resource cost and withdrew." if TranslationServer.get_locale().begins_with("en") else "本次攻击命中 %d 座敌方设施，击毁 %d 座。\n军队费用已实际消耗，军队已撤退。"
	expected = expected % [hit_ids.size(), destroyed_ids.size()]
	if not _chapter_expect(is_instance_valid(label) and label.is_visible_in_tree() and label.text.contains(expected), "visible military result matches this locale and the actual distinct damaged and destroyed facilities"):
		return false
	var live := _flow.call("chapter_completed_local_military_witness", str(witness.get("submission_id", ""))) as Dictionary
	if not _chapter_expect(live == witness, "saved goal retains the exact current native InputOwner derived witness"):
		return false
	_fourth_source_evidence.append({"actual_actor": actor, "card_id": id, "card_definition_id": witness.get("card_definition_id"), "source_track_id": purchase.get("source_instance_id"), "purchase_batch": purchase.get("batch"), "actual_cash_purchase_price": purchase.get("cash_price"), "draw_batch": draw.get("observed_batch"), "hand_visible_batch": visible_batch, "target_region_id": lock.get("target_region_id"), "primary_color": color, "actual_consumed_primary_assets": 2, "visible_result": expected, "distinct_facilities_hit": hit_ids.size(), "distinct_facilities_destroyed": destroyed_ids.size(), "actual_facility_damage_increase": actual_damage, "actual_facility_sink_receipts": sinks, "native_execution_count": witness.get("execution_count"), "native_withdrawal_count": witness.get("withdrawal_intent_count"), "native_settlement_fingerprint": witness.get("native_settlement_fingerprint"), "derived_witness_fingerprint": witness.get("witness_fingerprint"), "goal_result_fingerprint": completion.get("result_fingerprint"), "private_goal_not_public_batch": true})
	return true


func _fourth_progress_summary(progress: Dictionary, save_path: String = "") -> Dictionary:
	var ids: Array[String] = []
	var results: Array[Dictionary] = []
	var completed := progress.get("completed_by_chapter", {}) as Dictionary
	for key in completed:
		ids.append(str(key))
	ids.sort()
	for id in ids:
		var result := completed.get(id, {}) as Dictionary
		results.append({"chapter_id": id, "result_fingerprint": result.get("result_fingerprint"), "actual_result_canonical_sha256": FourthIdentity.canonical_sha256(result)})
	var summary := {"schema": progress.get("schema"), "catalog_id": progress.get("catalog_id"), "revision": progress.get("revision"), "progress_fingerprint": progress.get("progress_fingerprint"), "actual_progress_canonical_sha256": FourthIdentity.canonical_sha256(progress), "validation": ChapterProgress.validation_report(progress), "completed_chapter_ids": ids, "completion_fingerprints": results, "full_completion_documents_deduplicated_in_report": true}
	if not save_path.is_empty():
		summary["actual_save_path"] = save_path
		summary["actual_save_exists"] = FileAccess.file_exists(save_path)
		summary["actual_save_sha256"] = FileAccess.get_sha256(save_path) if FileAccess.file_exists(save_path) else ""
	return summary


func _fourth_event_epoch() -> Dictionary:
	# Instance identities, not deterministic textual match IDs, bind a retry.
	return {"main_instance_id": _application.get_instance_id(), "coordinator_instance_id": _chapter_coordinator.get_instance_id(), "runtime_instance_id": _runtime.get_instance_id(), "flow_instance_id": _flow.get_instance_id(), "screen_instance_id": _screen.get_instance_id(), "actual_match_id": str(_runtime.get("_match_id")), "actual_local_player_id": str(_runtime.call("local_player_id")), "pointer_trace_index": _input_trace.size(), "application_receipt_index": _loop_receipts.size(), "resolution_receipt_index": _loop_resolutions.size(), "hand_play_index": _loop_plays.size(), "purchase_index": _loop_purchases.size(), "card_lifecycle_index": _fourth_lifecycle.size(), "private_ack_index": _fourth_private_acks.size(), "private_wait_index": _fourth_private_waits.size(), "native_completion_index": _fourth_completions.size(), "wall_msec": Time.get_ticks_msec() - _started_msec}


func _fourth_compact_attempts() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for attempt in _chapter_attempts:
		var compact := attempt.duplicate(true)
		var completion := compact.get("completion", {}) as Dictionary
		compact["completion"] = {"chapter_id": completion.get("chapter_id"), "completed_batch_id": completion.get("completed_batch_id"), "result_fingerprint": completion.get("result_fingerprint"), "actual_completion_canonical_sha256": FourthIdentity.canonical_sha256(completion), "full_document_location": "actual_full_native_completions"}

		result.append(compact)
	return result


func _fourth_compact_reloads() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for value in _chapter_reloads:
		var compact := value.duplicate(true)
		for key in compact.keys():
			var nested: Variant = compact[key]
			if nested is Dictionary and str((nested as Dictionary).get("schema", "")) == ChapterProgress.STATE_SCHEMA:
				compact[key] = _fourth_progress_summary(nested as Dictionary, str(compact.get("save_path", "")))
		result.append(compact)
	return result


func _fourth_auxiliary_chunk_document(key: String, total: int, offset: int, index: int, items: Array) -> Dictionary:
	return {"schema": "V076FourthChapterBoundedAuxiliaryChunkV1", "source_manifest_schema": "V076NaturalFourthChapterCaptureV1", "source_field": key, "source_count": total, "chunk_index": index, "source_item_offset": offset, "item_count": items.size(), "items": items}


func _fourth_write_auxiliary_chunk(key: String, total: int, offset: int, index: int, items: Array) -> Dictionary:
	# Report persistence only; no runtime, objective, progress or receipt writes.
	if _capture_root.is_empty() or _fourth_auxiliary_file_count >= 64:
		return {"accepted": false, "reason": "auxiliary_root_or_64_file_bound"}
	var document := _fourth_auxiliary_chunk_document(key, total, offset, index, items)
	var encoded := JSON.stringify(document) + "\n"
	var bytes := encoded.to_utf8_buffer().size()
	if bytes > MAX_REPORT_BYTES:
		return {"accepted": false, "reason": "auxiliary_chunk_exceeds_192_KiB"}
	var filename := "auxiliary.%s.%04d.json" % [key, index]
	var path := _capture_root.path_join(filename)
	if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
		return {"accepted": false, "reason": "auxiliary_path_already_exists"}
	var output := FileAccess.open(path, FileAccess.WRITE)
	if output == null:
		return {"accepted": false, "reason": "auxiliary_write_unavailable"}
	output.store_string(encoded)
	output.flush()
	var write_error := output.get_error()
	output.close()
	if write_error != OK:
		return {"accepted": false, "reason": "auxiliary_write_failed"}
	var readback := FileAccess.open(path, FileAccess.READ)
	if readback == null:
		return {"accepted": false, "reason": "auxiliary_readback_unavailable"}
	var readback_size := readback.get_length()
	var actual_text := readback.get_as_text()
	readback.close()
	var actual_sha := FileAccess.get_sha256(path)
	if readback_size != bytes or actual_text != encoded or actual_sha != encoded.sha256_text():
		return {"accepted": false, "reason": "auxiliary_complete_byte_readback_mismatch"}
	var parsed: Variant = JSON.parse_string(actual_text)
	if not parsed is Dictionary:
		return {"accepted": false, "reason": "auxiliary_stored_document_not_dictionary"}
	var stored_document := parsed as Dictionary
	var stored_items: Variant = stored_document.get("items")
	if not stored_items is Array or (stored_items as Array).size() != items.size() or int(stored_document.get("source_item_offset", -1)) != offset or int(stored_document.get("chunk_index", -1)) != index:
		return {"accepted": false, "reason": "auxiliary_stored_document_count_or_order_invalid"}
	_fourth_auxiliary_file_count += 1
	return {"accepted": true, "filename": filename, "sha256": actual_sha, "canonical_sha256": FourthIdentity.canonical_sha256(stored_document), "canonical_value_domain": "JSON.parse_string(stored UTF8), FourthIdentity.canonical_sha256", "source_canonical_sha256": FourthIdentity.canonical_sha256(document), "source_canonical_value_domain": "pre-serialization JSON-safe GDScript document", "bytes": bytes, "chunk_index": index, "source_item_offset": offset, "item_count": items.size(), "complete_byte_readback_equal": true}


func _fourth_write_auxiliary_array(key: String, source: Array) -> Dictionary:
	# Convert exactly as the ordinary manifest would, then retain every item.
	# Canonical hashes describe JSON-safe report data, not altered authorities.
	var safe := _json_safe(source) as Array
	var parts: Array[Dictionary] = []
	var pending: Array = []
	var offset := 0
	var index := 0
	for item in safe:
		var candidate := pending.duplicate()
		candidate.append(item)
		var encoded := JSON.stringify(_fourth_auxiliary_chunk_document(key, safe.size(), offset, index, candidate)) + "\n"
		if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
			if pending.is_empty():
				return {"accepted": false, "reason": "one_auxiliary_item_exceeds_192_KiB", "source_field": key}
			var stored := _fourth_write_auxiliary_chunk(key, safe.size(), offset, index, pending)
			if not bool(stored.get("accepted", false)):
				return stored
			parts.append(stored)
			offset += pending.size()
			index += 1
			pending = [item]
			var single := JSON.stringify(_fourth_auxiliary_chunk_document(key, safe.size(), offset, index, pending)) + "\n"
			if single.to_utf8_buffer().size() > MAX_REPORT_BYTES:
				return {"accepted": false, "reason": "one_auxiliary_item_exceeds_192_KiB", "source_field": key}
		else:
			pending = candidate
	if not pending.is_empty() or safe.is_empty():
		var stored := _fourth_write_auxiliary_chunk(key, safe.size(), offset, index, pending)
		if not bool(stored.get("accepted", false)):
			return stored
		parts.append(stored)
	# Verify the complete stored JSON domain independently of source primitive
	# types. JSON.parse_string converts integer tokens to floats (1 -> 1.0).
	var stored_joined: Array = []
	for part in parts:
		var path := _capture_root.path_join(str(part.get("filename", "")))
		var input := FileAccess.open(path, FileAccess.READ)
		if input == null:
			return {"accepted": false, "reason": "auxiliary_join_readback_unavailable"}
		var actual_bytes := input.get_length()
		var actual_text := input.get_as_text()
		input.close()
		if actual_bytes != int(part.get("bytes", -1)) or actual_bytes > MAX_REPORT_BYTES or FileAccess.get_sha256(path) != str(part.get("sha256", "")):
			return {"accepted": false, "reason": "auxiliary_join_byte_hash_mismatch"}
		var parsed: Variant = JSON.parse_string(actual_text)
		if not parsed is Dictionary:
			return {"accepted": false, "reason": "auxiliary_join_document_not_dictionary"}
		var document := parsed as Dictionary
		var records: Variant = document.get("items")
		if not records is Array or str(document.get("source_field", "")) != key or int(document.get("source_count", -1)) != safe.size() or int(document.get("source_item_offset", -1)) != stored_joined.size() or (records as Array).size() != int(part.get("item_count", -1)) or FourthIdentity.canonical_sha256(document) != str(part.get("canonical_sha256", "")):
			return {"accepted": false, "reason": "auxiliary_join_canonical_count_or_order_mismatch"}
		stored_joined.append_array(records as Array)
	if stored_joined.size() != safe.size():
		return {"accepted": false, "reason": "auxiliary_item_count_incomplete"}
	return {"accepted": true, "schema": "V076FourthChapterBoundedAuxiliaryArrayReferenceV1", "source_field": key, "original_type": "Array", "source_count": safe.size(), "canonical_sha256": FourthIdentity.canonical_sha256(stored_joined), "canonical_hash_scope": "complete_joined_stored_JSON_parse_array", "canonical_value_domain": "concatenated JSON.parse_string(stored UTF8) items, FourthIdentity.canonical_sha256", "source_canonical_sha256": FourthIdentity.canonical_sha256(safe), "source_canonical_hash_scope": "complete_json_safe_pre_serialization_array", "chunks": parts, "complete": true, "all_chunks_complete_byte_readback_equal": true, "all_stored_canonical_count_and_order_reverified": true, "each_chunk_max_bytes": MAX_REPORT_BYTES}


func _finish() -> void:
	if _finished:
		return
	if not _capture_root.is_empty() and int(_current_chapter_ready.get("ready_wait_calls", 0)) > 0:
		_current_chapter_ready_reference = _current_ready_write_complete_sidecar()
		if not bool(_current_chapter_ready_reference.get("accepted", false)):
			_fail("complete bounded chapter GUI readiness evidence could not be written/read back")
	if bool(_current_source_binding_start.get("valid", false)):
		_current_source_binding_finish = CurrentChapterSourceGate.bind("chapter.04.first_military_assault", "res://tests/v076_natural_fourth_chapter_replay_current_source_ready_r2_capture.gd")
		_chapter_expect(bool(_current_source_binding_finish.get("valid", false)) and _current_source_binding_finish.get("actual_spec_sha256") == _current_source_binding_start.get("actual_spec_sha256") and _current_source_binding_finish.get("production_vector_sha256") == _current_source_binding_start.get("production_vector_sha256"), "same final source vector and actual execution remain bound after both goals, disk recovery and standard reset")
	_finished = true
	if not _failures.is_empty():
		_chapter_status = "FAIL"
	var input_summary: Array[Dictionary] = []
	for row in _input_trace:
		input_summary.append({"purpose": row.get("purpose"), "route": row.get("route"), "mouse_down": row.get("mouse_down"), "mouse_up": row.get("mouse_up"), "pressed": row.get("pressed"), "ok": row.get("ok"), "wall_msec": row.get("wall_msec")})
	var manifest := {"schema": "V076NaturalFourthChapterCaptureV1", "current_GUI_publication_readiness": _current_chapter_ready_reference, "current_source_binding_start": _current_source_binding_start, "current_source_binding_finish": _current_source_binding_finish, "status": _chapter_status, "evidence_class": "PRODUCTION_MAIN_FOURTH_CHAPTER_NORMAL_POINTER_AUTOMATION", "main_scene": MAIN_SCENE, "chapter_id": FOURTH_ID, "scope": "fourth_saved_progress_readback_only" if _chapter_saved_only else "fourth_paid_private_military_goal_not_five_chapter_or_fun_acceptance", "saved_only": _chapter_saved_only, "saved_only_readback": _chapter_saved_only_readback, "process_id": OS.get_process_id(), "window_size": _chapter_visual_size, "normal_pointer_navigation_automation": true, "natural_gameplay_automation": not _chapter_saved_only, "human_green": false, "human_fun_proven": false, "visual_acceptance": false, "production_green": false, "fixture_progress_count": 0, "direct_gameplay_command_count": 0, "direct_authority_state_write_count": 0, "video_count": 0, "native_diagnostic_capture_count": 0, "actual_gui_military_requests": _fourth_gui_military_requests, "actual_private_military_acknowledgements": _fourth_private_acks, "actual_runtime_fault_events": _fourth_runtime_faults, "native_chapter_capture_diagnostic": _fourth_native_capture_diagnostic, "post_military_continue_starter_public_batch": _fourth_post_goal_public_step, "maximum_stills": 3, "realtime_video_count": 0, "military_fluency_acceptance": false, "private_mission_wait_measurements": _fourth_private_waits, "modal_local_GUI_pointer_evidence": _fourth_modal_pointer, "small_viewport_stills": _chapter_stills, "checks": _chapter_checks, "passed_checks": _chapter_passed_checks, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "maximum_wall_seconds": 600, "maximum_nonempty_batches_per_goal": clampi(int(_loop_argument("--loop-max-batches", "12")), 1, 12), "maximum_nonempty_batches_total": clampi(int(_loop_argument("--loop-max-batches", "12")), 1, 12) * 2 + 1, "nonempty_batch_budget_scope": "per_goal_original_limit; two_goals_plus_existing_post_goal_public_batch", "resolved_nonempty_batches_total": _fourth_batch_count, "prerequisite_actual_loaded_progress_summary": _fourth_progress_summary(_chapter_baseline_progress), "saved_progress_after_goal_summary": _fourth_progress_summary(_chapter_first_progress, str(_chapter_snapshot().get("save_path", ""))), "fresh_main_reloads": _fourth_compact_reloads(), "retry_genesis_verified": _fourth_retry_genesis_verified, "natural_goal_replay_verified": _fourth_goal_replay_verified, "standard_mode_reset_verified": _fourth_standard_reset_verified, "attempts": _fourth_compact_attempts(), "actual_full_native_completions": _fourth_completions, "goal_immediate_disk_readbacks": _fourth_goal_disk_readbacks, "actual_driver_source_sha256": FileAccess.get_sha256("res://tests/v076_natural_fourth_chapter_replay_current_source_ready_r2_capture.gd"), "actual_capacity_evidence": _fourth_capacity_evidence, "actual_native_source_evidence": _fourth_source_evidence, "timeline": _chapter_timeline, "free_new_run_evidence": _fourth_free_start_evidence, "full_progress_states_in_report": false, "input_failure_diagnostics": _fourth_input_diagnostics, "decisions": _fourth_decisions, "actual_owner_private_card_lifecycle": _fourth_lifecycle, "normal_pointer_input_trace": input_summary, "limitations": ["seed 20260930 uses genuinely visible initial industry fighter / energy fleet supply and ordinary DBG; no runtime hand or asset injection", "a chosen region can lose facilities to another genuine action before military execution; such stale targets must not count", "default retry proves fresh genesis/save readback; pass --loop-fourth-replay=true to require second full natural military goal within shared 600 seconds", "at most three optional static viewport stills are not animation or fluidity acceptance", "report-only oversized auxiliary arrays persist completely in bounded fresh E sidecar chunks with file/canonical SHA and exact byte readback; main always retains every pointer row and full native military completion"], "failures": _failures}
	manifest["auxiliary_storage"] = {"schema": "V076FourthChapterOnDemandBoundedAuxiliaryStorageV1", "on_demand_only": true, "each_file_max_bytes": MAX_REPORT_BYTES, "maximum_auxiliary_file_count": 64, "auxiliary_file_count": 0, "no_auxiliary_records_dropped": true, "main_pointer_and_full_native_completions_retained": true}
	var encoded := JSON.stringify(_json_safe(manifest)) + "\n"
	var auxiliary_ok := true
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		for key in ["decisions", "actual_owner_private_card_lifecycle", "attempts", "actual_capacity_evidence", "actual_native_source_evidence", "timeline", "private_mission_wait_measurements", "input_failure_diagnostics", "actual_runtime_fault_events", "modal_local_GUI_pointer_evidence", "actual_private_military_acknowledgements", "fresh_main_reloads", "goal_immediate_disk_readbacks"]:
			if encoded.to_utf8_buffer().size() <= MAX_REPORT_BYTES:
				break
			if not manifest.get(key) is Array or (manifest.get(key) as Array).is_empty():
				continue
			var reference := _fourth_write_auxiliary_array(key, manifest.get(key) as Array)
			if not bool(reference.get("accepted", false)):
				auxiliary_ok = false
				_fail("fourth complete auxiliary report persistence failed: %s/%s" % [key, str(reference.get("reason", "unknown"))])
				_chapter_status = "FAIL"
				break
			manifest[key] = reference
			(manifest.get("auxiliary_storage") as Dictionary)["auxiliary_file_count"] = _fourth_auxiliary_file_count
			encoded = JSON.stringify(_json_safe(manifest)) + "\n"
	if not auxiliary_ok:
		_chapter_status = "FAIL"
	elif encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		_fail("fourth JSON exceeds 192 KiB; no oversized report written")
		_chapter_status = "FAIL"
	elif not _capture_root.is_empty():
		var path := _capture_root.path_join("manifest.json")
		if FileAccess.file_exists(path):
			_fail("refusing to overwrite a fourth manifest")
			_chapter_status = "FAIL"
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("small fourth manifest cannot be saved")
				_chapter_status = "FAIL"
			else:
				output.store_string(encoded)
				output.close()
	print("V076_NATURAL_FOURTH_CHAPTER|status=%s|passed=%d|checks=%d|failures=%d|nonempty_batches=%d|purchases=%d|json_bytes=%d|retry_genesis=%s|goal_replay=%s|standard_reset=%s|root=%s|human_fun_proven=false|human_green=false" % [_chapter_status, _chapter_passed_checks, _chapter_checks, _failures.size(), _fourth_batch_count, _loop_purchases.size(), encoded.to_utf8_buffer().size(), _fourth_retry_genesis_verified, _fourth_goal_replay_verified, _fourth_standard_reset_verified, _capture_root])
	if is_instance_valid(current_scene):
		var ending_scene := current_scene
		current_scene = null
		ending_scene.queue_free()
	await _frames(2)
	quit(0 if _chapter_status == "PASS" and _failures.is_empty() else 1)


func _loop_card_options(id: String, domain: String) -> Array[Dictionary]:
	if domain != "military":
		return super._loop_card_options(id, domain)
	# Military tasks live on the private combat projection, separately from the
	# anonymous public-batch legal actions. Read only the local current card.
	var result: Array[Dictionary] = []
	for value in (_screen.get("_combat_projection") as Dictionary).get("military_task_options", []) as Array:
		if value is Dictionary and str((value as Dictionary).get("card_instance_id", "")) == id:
			result.append((value as Dictionary).duplicate(true))
	return result


func _loop_click(control: Control, purpose: String, require_pressed: bool = true, card_id: String = "", target: Dictionary = {}, purchase_source: Dictionary = {}, purchase_receipt_start: int = -1) -> bool:
	if is_instance_valid(control) and control.get_window() != root:
		if not control is Button or not _loop_control_live(control) or not card_id.is_empty() or not purchase_source.is_empty():
			return false
		# Test-only root/embedder pointer route into the embedded result Window GUI.
		# Root coordinates let the embedder update its actual child Window hover.
		# This is not an external OS mouse action or a signal/command shortcut.
		return await _fourth_modal_click(control as Button, purpose)
	return await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)


func _chapter_capture_still(stage: String) -> void:
	if _chapter_stills.size() >= 3:
		return
	await super._chapter_capture_still(stage)


func _fourth_wait_for_private_goal() -> bool:
	var started := Time.get_ticks_usec()
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + clampi(int(_loop_argument("--loop-private-seconds", "120")), 30, 180) * 1000)
	var frame_spans: Array[int] = []
	var maximum_frame := 0
	var long_frames := 0
	var last_frame := Time.get_ticks_usec()
	while Time.get_ticks_msec() < deadline and _failures.is_empty():
		var status := str(_chapter_coordinator.get("_status"))
		if status == "completed":
			_fourth_record_private_wait(started, frame_spans, maximum_frame, long_frames, true)
			return true
		var input_owner := _flow.get("_v076_private_direct_action_owner") as Node
		if is_instance_valid(input_owner) and input_owner.has_method("completed_local_military_chapter_capture_diagnostic") and not _fourth_active_gui_intent_id.is_empty():
			var native_id := "v076.production.military." + _fourth_active_gui_intent_id
			var diagnostic := input_owner.call("completed_local_military_chapter_capture_diagnostic", native_id) as Dictionary
			if not diagnostic.is_empty():
				_fourth_native_capture_diagnostic = diagnostic.duplicate(true)
				if not bool(diagnostic.get("valid", false)):
					_fourth_record_private_wait(started, frame_spans, maximum_frame, long_frames, false)
					_fail("actual native military completion rejected by chapter witness: " + str(diagnostic.get("reason_code", "unknown")))
					return false
		if status == "failed" or not _fourth_runtime_faults.is_empty() or str(_runtime.call("phase")) == "failed" or _loop_phase() in ["settled", "failed"]:
			_fourth_record_private_wait(started, frame_spans, maximum_frame, long_frames, false)
			_fail("actual fourth failed or economically ended before the private goal")
			return false
		await process_frame
		var now := Time.get_ticks_usec()
		var span := now - last_frame
		maximum_frame = maxi(maximum_frame, span)
		long_frames += 1 if span > 100000 else 0
		if frame_spans.size() < 20000:
			frame_spans.append(span)
		last_frame = now
	_fourth_record_private_wait(started, frame_spans, maximum_frame, long_frames, false)
	_fourth_input_snapshot("private_native_mission_goal_timeout", _visible_button("PauseButton"))
	_fail("player military was dispatched through the real UI but actual paid damage/withdrawal chapter witness did not complete within bounded time")
	return false


func _fourth_record_private_wait(started: int, spans: Array[int], maximum_frame: int, long_frames: int, completed: bool) -> void:
	var sorted := spans.duplicate()
	sorted.sort()
	var total := 0
	for value in spans:
		total += value
	var p95 := int(sorted[mini(sorted.size() - 1, int(floor(float(sorted.size() - 1) * 0.95)))]) if not sorted.is_empty() else 0
	var flow_performance: Dictionary = _flow.call("combat_frame_performance_snapshot") if _flow.has_method("combat_frame_performance_snapshot") else {}
	var ui_performance: Dictionary = _screen.call("combat_ui_performance_snapshot") if _screen.has_method("combat_ui_performance_snapshot") else {}
	_fourth_private_waits.append({"elapsed_usec": Time.get_ticks_usec() - started, "actual_process_frame_samples": spans.size(), "mean_frame_interval_usec": float(total) / float(spans.size()) if not spans.is_empty() else 0.0, "p95_frame_interval_usec": p95, "maximum_frame_interval_usec": maximum_frame, "frames_above_100msec": long_frames, "completed_native_chapter_goal": completed, "current_owner_phase": _loop_phase(), "current_batch": _loop_batch(), "last_objective_reason": _chapter_snapshot().get("last_objective_observation_reason"), "flow_native_section_timings": flow_performance, "ui_section_timings": ui_performance, "capture_frames_enabled": false, "video_recording_enabled": false, "measurement_limitation": "headed Hidden real process-frame intervals and existing aggregate timers; no OS realtime visual fluidity acceptance"})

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


func _fourth_modal_click(button: Button, purpose: String) -> bool:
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
	var motion := InputEventMouseMotion.new()
	motion.position = root_position
	motion.global_position = root_position
	Input.parse_input_event(motion)
	await process_frame
	var hovered := window.gui_get_hovered_control()
	var hover_ready := is_instance_valid(hovered) and (hovered == button or button.is_ancestor_of(hovered))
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
	var ok := hover_ready and int(observed["down"]) == 1 and int(observed["up"]) == 1 and int(observed["pressed"]) == 1
	_fourth_modal_pointer.append({"purpose": purpose, "dispatch": "normal_root_Input.parse_input_event_embedder_routes_Window_local_GUI_not_OS", "root_position": str(root_position), "local_position": str(local), "hover_ready": hover_ready, "observed": observed.duplicate(true), "accepted": ok})
	return _chapter_expect(ok, purpose + " receives exactly one normal GUI down/up/pressed sequence")


func _fourth_on_actual_ui_intent(intent: Dictionary) -> void:
	# Observe the actual Screen signal from a real confirmation. Do not issue,
	# alter or re-emit an intent. The private ack is not a public receipt.
	if str(intent.get("intent_kind", "")) != "combat.military_mission.select" or _fourth_armed_card_id.is_empty():
		return
	var parameters := intent.get("parameters", {}) as Dictionary
	var card_id := str(parameters.get("card_instance_id", ""))
	var actor := str(_runtime.call("local_player_id"))
	var binding := parameters.get("card_action_binding", {}) as Dictionary
	var purchase := _fourth_owned_by_id.get(card_id, {}) as Dictionary
	if card_id != _fourth_armed_card_id or purchase.is_empty() or str(parameters.get("owner_player_id", "")) != actor or str(binding.get("owner_player_id", "")) != actor or str(binding.get("card_instance_id", "")) != card_id or str(parameters.get("task_kind", "")) != "assault_region":
		_fail("actual military GUI intent did not bind the armed acquired local card and legal region task")
		return
	var id := str(intent.get("intent_id", ""))
	if id.is_empty():
		_fail("actual military GUI intent has no typed identity")
		return
	_fourth_active_gui_intent_id = id
	_fourth_gui_military_requests[id] = {"actual_gui_intent_id": id, "match_id": str(_runtime.get("_match_id")), "actual_local_actor_id": actor, "source_card_instance_id": card_id, "source_definition_id": parameters.get("card_definition_id"), "target_region_id": parameters.get("target_region_id"), "task_kind": parameters.get("task_kind"), "execution_mode": parameters.get("execution_mode"), "card_action_binding_fingerprint": binding.get("binding_fingerprint"), "actual_typed_intent_canonical_sha256": FourthIdentity.canonical_sha256(intent), "wall_msec": Time.get_ticks_msec() - _started_msec, "dispatch_only_not_damage_completion": true}


func _fourth_on_actual_private_ack(receipt: Dictionary) -> void:
	if str(receipt.get("schema", "")) != "V076OwnerPrivateMilitaryApplicationReceiptV1":
		return
	var id := str(receipt.get("receipt_id", ""))
	# Keep UI-origin identities only. AI completion acks alias owner_player_id,
	# so neither that field nor an arbitrary accepted ack identifies our actor.
	if not id.begins_with("intent.v075.sample.") and not id.begins_with("v076.production.military.intent.v075.sample."):
		return
	if _fourth_private_acks.size() >= 32:
		return
	_fourth_private_acks.append({"schema": receipt.get("schema"), "receipt_id": id, "accepted": receipt.get("accepted"), "reason_code": receipt.get("reason_code"), "event_kind": receipt.get("event_kind"), "request_status": receipt.get("request_status"), "receipt_scope": receipt.get("receipt_scope"), "actual_receipt_canonical_sha256": FourthIdentity.canonical_sha256(receipt), "wall_msec": Time.get_ticks_msec() - _started_msec, "ack_owner_alias_used_as_identity": false})


func _loop_wait_receipt(start: int, kind: String, id: String = "") -> bool:
	if kind != "combat.military_mission.select":
		return await super._loop_wait_receipt(start, kind, id)
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 20000)
	while Time.get_ticks_msec() < deadline:
		if not _fourth_runtime_faults.is_empty() or str(_runtime.call("phase")) == "failed":
			return false
		var request := _fourth_gui_military_requests.get(_fourth_active_gui_intent_id, {}) as Dictionary
		if not request.is_empty() and str(request.get("match_id", "")) == str(_runtime.get("_match_id")) and str(request.get("actual_local_actor_id", "")) == str(_runtime.call("local_player_id")) and str(request.get("source_card_instance_id", "")) == _fourth_armed_card_id:
			for index in range(_fourth_private_ack_start, _fourth_private_acks.size()):
				var ack := _fourth_private_acks[index]
				if str(ack.get("receipt_id", "")) == _fourth_active_gui_intent_id:
					# True means this exact real GUI request was accepted for dispatch.
					# Actual payment/damage/withdrawal still require the native Witness.
					return ack.get("accepted") == true and ack.get("receipt_scope") == "owner_private" and ack.get("event_kind") == "military_direct_action_acknowledged"
		await process_frame
	_fail("exact real GUI military intent received no matching owner-private dispatch acknowledgement")
	return false


func _fourth_safe_fault_detail(value: Dictionary, depth: int = 0) -> Dictionary:
	var result: Dictionary = {}
	for key in ["schema", "contract_id", "accepted", "valid", "reason", "reason_code", "code", "error", "phase", "operation_id", "outcome_id", "action_id", "request_id", "receipt_id", "actor_id", "state_revision", "expected_asset_revision", "committed_asset_revision", "source_generation", "target_generation"]:
		var scalar: Variant = value.get(key)
		if scalar is String or scalar is int or scalar is bool or scalar is float:
			result[key] = str(scalar).substr(0, 512) if scalar is String else scalar
	if depth < 3:
		for key in ["detail", "receipt", "result", "failure", "cause", "primary_failure", "source_failure"]:
			if value.get(key) is Dictionary:
				result[key] = _fourth_safe_fault_detail(value.get(key) as Dictionary, depth + 1)
	return result


func _fourth_on_actual_runtime_fault(receipt: Dictionary) -> void:
	if _fourth_runtime_faults.size() >= 4:
		return
	var detail := receipt.get("detail", {}) as Dictionary
	var actual := {"actual_event_source": "current_RuntimeOwner.runtime_fault", "accepted": receipt.get("accepted"), "reason_code": receipt.get("reason_code"), "match_id": str(_runtime.get("_match_id")), "actual_owner_phase": str(_runtime.call("phase")), "screen_projection_phase": _loop_phase(), "batch": _loop_batch(), "wall_msec": Time.get_ticks_msec() - _started_msec, "actual_detail_canonical_sha256": FourthIdentity.canonical_sha256(detail), "safe_detail": _fourth_safe_fault_detail(detail), "last_actual_gui_military_intent_id": _fourth_active_gui_intent_id, "no_enemy_inventory_or_full_checkpoint_recorded": true}
	_fourth_runtime_faults.append(actual)
	_fail("actual RuntimeOwner runtime_fault: " + str(receipt.get("reason_code", "unknown")))


func _loop_wait_batch_resolved(batch: int) -> bool:
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + _loop_phase_budget_ms)
	while Time.get_ticks_msec() < deadline:
		# The UI projection can stay stale when RuntimeOwner fails before its
		# next publication. Read the real source fault/phase and stop immediately.
		if not _fourth_runtime_faults.is_empty() or str(_runtime.call("phase")) == "failed":
			if _fourth_runtime_faults.is_empty():
				_fail("actual RuntimeOwner failed before a visible projection update")
			return false
		var phase := _loop_phase()
		if phase == "resolving":
			_loop_save_public_action_input(batch)
		if phase in ["maintenance", "settled"] or _loop_batch() > batch:
			return true
		await process_frame
	_fail("normal resolution exceeded bounded phase budget")
	return false


func _fourth_verify_post_goal_public_step() -> bool:
	# Once the paid native mission has really completed/saved, keep playing the
	# same world through the ordinary facility/public pipeline. This detects
	# private -> public integration failure; it is not a second whole game.
	var main_id := _application.get_instance_id()
	var match_id := str(_runtime.get("_match_id"))
	var progress_before := (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var continue_button := _chapter_coordinator.call("get_result_button", "continue") as Button
	if not _chapter_expect(progress_before == _chapter_first_progress and str(_chapter_coordinator.get("_status")) == "completed", "post-military operation begins after the real fourth result and exact saved progress") or continue_button == null or not await _loop_click(continue_button, "normal_fourth_completed_continue_same_world"):
		return false
	await _frames(3)
	if not _chapter_expect(_application.get_instance_id() == main_id and str(_runtime.get("_match_id")) == match_id and str(_chapter_coordinator.get("_status")) == "completed_continuing", "Continue restores the same military-completed world rather than constructing a fixture or a new game"):
		return false
	if _loop_phase() != "submission" and not await _loop_wait_for_submission():
		return false
	if not await _loop_set_speed("PauseButton", 0):
		_fail("same-world post-military Pause control did not receive an effective legal gesture; see input/Window occlusion diagnostics")
		return false
	var batch := _loop_batch()
	var before := _loop_plays.size()
	for gesture in range(3):
		if not await _loop_try_play(batch):
			break
		if _loop_plays.size() > before:
			break
	if not _chapter_expect(_loop_plays.size() == before + 1, "the same world accepts exactly one actual Starter action after military withdrawal"):
		return false
	var play := _loop_plays.back() as Dictionary
	if not _chapter_expect(str(play.get("domain", "")) == "facility" and int(play.get("actual_primary_asset_cost", -1)) == 0 and str(LoopRegistry.definition(str(play.get("definition_id", ""))).get("origin_class", "")) == "starter_bootstrap", "post-military action is an actually payable existing Starter card and legal target"):
		return false
	var receipt_start := _loop_receipts.size()
	var lock := _visible_button("LockButton")
	if lock == null or not await _loop_click(lock, "normal_fourth_post_military_nonempty_submission_lock") or not await _loop_wait_receipt(receipt_start, "submission.lock") or not await _loop_set_speed("PauseButton", 1) or not await _loop_wait_batch_resolved(batch):
		_fail("same-world public batch failed after real military damage and withdrawal")
		return false
	_fourth_batch_count += 1
	var owner := _runtime.get("_combat_owner") as Node
	var debug: Dictionary = owner.call("debug_snapshot") if is_instance_valid(owner) else {}
	var integrity := debug.get("combat_receipt_integrity", {}) as Dictionary
	var duplicate_count := int(debug.get("combat_duplicate_effect_count", -1))
	var after := _chapter_snapshot()
	if not _chapter_expect(_fourth_runtime_faults.is_empty() and str(_runtime.call("phase")) != "failed" and bool(integrity.get("green", false)) and duplicate_count == 0, "private military then public Starter/full-batch leaves no actual runtime fault or duplicate combat effect") or not _chapter_expect((after.get("progress", {}) as Dictionary) == progress_before and progress_before == _chapter_first_progress, "the post-military public batch preserves the exact fourth completion and progress revision") or not _chapter_check_saved_progress("fourth_post_military_public_batch_disk_unchanged"):
		return false
	_fourth_post_goal_public_step = {"main_instance_id": main_id, "match_id": match_id, "real_starter_card_instance_id": play.get("card_instance_id"), "definition_id": play.get("definition_id"), "actual_legal_target": play.get("target"), "actual_primary_asset_cost": play.get("actual_primary_asset_cost"), "nonempty_public_batch": batch, "full_public_batch_resolved": true, "owner_phase_after": str(_runtime.call("phase")), "combat_receipt_integrity": integrity, "combat_duplicate_effect_count": duplicate_count, "actual_progress_fingerprint_before": progress_before.get("progress_fingerprint"), "actual_progress_fingerprint_after": (after.get("progress", {}) as Dictionary).get("progress_fingerprint"), "exact_same_progress": true, "wall_msec": Time.get_ticks_msec() - _started_msec, "scope": "post-withdrawal same-world ordinary public action; pending private/public overlap remains a separate scenario"}
	_chapter_record("fourth_post_military_same_world_public_batch_resolved")
	var abort := _chapter_coordinator.call("abort_button") as Button
	if abort == null or not await _loop_click(abort, "normal_fourth_post_military_end_practice"):
		return false
	await _frames(3)
	return _chapter_expect(str(_chapter_coordinator.get("_status")) == "exit_confirmation", "normal End practice opens the actual confirmation Window before retrying fresh Main")



func _current_ready_write_complete_sidecar() -> Dictionary:
	# Reporting only. Retain every bounded helper row; no authority/lease writes.
	var path := _capture_root.path_join("current-chapter-publication-readiness.json")
	if FileAccess.file_exists(path):
		return {"accepted": false, "reason": "refusing_existing_readiness_evidence"}
	var document := {"schema": "V076CurrentChapterPublicationReadinessEvidenceV1", "driver_path": get_script().resource_path, "actual_driver_sha256": FileAccess.get_sha256(get_script().resource_path), "helper_path": "res://tests/v076_natural_chapter_publication_ready_helper.gd", "actual_helper_sha256": FileAccess.get_sha256("res://tests/v076_natural_chapter_publication_ready_helper.gd"), "complete_bounded_readiness_evidence": _current_chapter_ready, "authority_writes": 0, "report_only": true}
	var encoded := JSON.stringify(_json_safe(document)) + "\n"
	var encoded_bytes := encoded.to_utf8_buffer()
	if encoded_bytes.size() > MAX_REPORT_BYTES:
		return {"accepted": false, "reason": "readiness_evidence_exceeds_original_192kib_cap"}
	var output := FileAccess.open(path, FileAccess.WRITE)
	if output == null:
		return {"accepted": false, "reason": "readiness_evidence_open_failed"}
	output.store_string(encoded)
	output.flush()
	var write_error := output.get_error()
	output.close()
	if write_error != OK or not FileAccess.file_exists(path) or FileAccess.get_file_as_bytes(path) != encoded_bytes or FileAccess.get_sha256(path) != encoded.sha256_text():
		return {"accepted": false, "reason": "readiness_evidence_complete_byte_readback_failed"}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or str((parsed as Dictionary).get("schema", "")) != "V076CurrentChapterPublicationReadinessEvidenceV1":
		return {"accepted": false, "reason": "readiness_evidence_json_roundtrip_failed"}
	return {"schema": "V076CurrentChapterPublicationReadinessReferenceV1", "accepted": true, "path": path, "file": path.get_file(), "sha256": FileAccess.get_sha256(path), "byte_count": encoded_bytes.size(), "maximum_report_bytes": MAX_REPORT_BYTES, "maximum_scalar_rows": 32, "stored_scalar_row_count": (_current_chapter_ready.get("rows", []) as Array).size(), "older_scalar_rows_omitted": _current_chapter_ready.get("older_scalar_rows_omitted", 0), "all_bounded_helper_rows_retained": true, "full_byte_readback_verified": true, "ready_wait_calls": _current_chapter_ready.get("ready_wait_calls", 0), "total_waited_frames": _current_chapter_ready.get("total_waited_frames", 0), "wait_budget_extended": false, "authority_writes": 0, "force_hold_release": false, "extra_gestures": 0}
