extends "res://tests/v076_natural_loop_playability_capture.gd"

# Production Main/real pointer harness. This file is only a draft until the
# root agent performs MCP write/readback, parsing, and resumed engine runs.
# No fixture progress, gameplay submissions, authority writes, capture or video.
const ChapterCatalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const ChapterProgress := preload("res://scripts/v076/chapter/v076_chapter_progress.gd")
const FIRST_ID := "chapter.01.first_starter_facility"
const CHAPTER_EVIDENCE := "PRODUCTION_MAIN_FIRST_CHAPTER_NORMAL_POINTER_AUTOMATION"
const MAX_REPORT_BYTES := 196608

var _chapter_coordinator: Node
var _chapter_checks := 0
var _chapter_passed_checks := 0
var _chapter_status := "INCOMPLETE"
var _chapter_timeline: Array[Dictionary] = []
var _chapter_stills: Array[Dictionary] = []
var _chapter_attempts: Array[Dictionary] = []
var _chapter_reloads: Array[Dictionary] = []
var _chapter_baseline_progress: Dictionary = {}
var _chapter_first_progress: Dictionary = {}
var _chapter_final_progress: Dictionary = {}
var _chapter_resolution_start := 0
var _chapter_play_start := 0
var _chapter_visual_size := Vector2i(1600, 960)
var _chapter_saved_only := false
var _chapter_saved_only_readback: Dictionary = {}


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + clampi(int(_loop_argument("--loop-wall-seconds", "900")), 120, 1800) * 1000
	_loop_phase_budget_ms = clampi(int(_loop_argument("--loop-phase-seconds", "180")), 30, 300) * 1000
	_loop_mode = "one_batch"
	_loop_strategy = "economy"
	var saved_only_argument := _loop_argument("--loop-saved-only", "false")
	if saved_only_argument not in ["true", "false"]:
		_fail("loop-saved-only must be true or false")
		await _finish()
		return
	_chapter_saved_only = saved_only_argument == "true"
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
	var requested_size := _loop_argument("--loop-window", "1600x960")
	if requested_size == "1280x800":
		_chapter_visual_size = Vector2i(1280, 800)
	elif requested_size != "1600x960":
		_fail("chapter-window supports only 1280x800 or 1600x960")
		await _finish()
		return
	_capture_root = OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if _capture_root.is_empty():
		_capture_root = OS.get_environment("V076_LOOP_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if _capture_root.is_empty():
		_capture_root = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
		_fail("an explicit guarded E:/SpaceSyndicateData/evidence/ output is required")
		await _finish()
		return
	if DisplayServer.get_name() == "headless":
		_fail("chapter natural pointer verification requires a headed Main")
		await _finish()
		return
	if FileAccess.file_exists(_capture_root.path_join("manifest.json")):
		_fail("refusing to overwrite an existing chapter run manifest")
		_capture_root = ""
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("chapter evidence directory cannot be created")
		await _finish()
		return
	root.size = _chapter_visual_size
	root.content_scale_size = _chapter_visual_size
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("formal Main scene is unavailable")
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
	if not _chapter_expect(bool(ChapterProgress.validation_report(_chapter_baseline_progress).get("valid", false)), "initial loaded progress passes the production schema"):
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
	var was_completed := (_chapter_baseline_progress.get("completed_by_chapter", {}) as Dictionary).has(FIRST_ID)
	var expected_first_revision := int(_chapter_baseline_progress.get("revision", -1)) + (0 if was_completed else 1)
	if not _chapter_expect(int(_chapter_first_progress.get("revision", -2)) == expected_first_revision, "first real completion adds one revision only when this chapter was not already saved"):
		await _finish()
		return
	if not _chapter_check_saved_progress("first_goal_saved"):
		await _finish()
		return
	if not await _chapter_click_result_and_rebind("retry", "retry_fresh_main"):
		await _finish()
		return
	if not await _chapter_start_selected() or not await _chapter_drive_goal(2):
		await _finish()
		return
	_chapter_final_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	if not _chapter_expect(_chapter_final_progress == _chapter_first_progress, "repeating the real goal in a fresh Main preserves the first saved completion and revision"):
		await _finish()
		return
	if not _chapter_check_saved_progress("repeated_goal_saved"):
		await _finish()
		return
	if not await _chapter_click_result_and_rebind("chapters", "completed_selector_reloaded"):
		await _finish()
		return
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var view: Dictionary = selector.call("public_view_snapshot")
	var chapter_row := _chapter_find_row(view)
	if not _chapter_expect(bool(chapter_row.get("completed", false)) and bool(chapter_row.get("unlocked", false)), "fresh selector reload displays the actually saved first chapter as completed and replayable"):
		await _finish()
		return
	var close := selector.find_child("ChapterCloseButton", true, false) as Button
	if close == null or not await _loop_click(close, "normal_chapter_selector_close_to_root"):
		_fail("normal selector close did not reach the root menu")
		await _finish()
		return
	await _frames(4)
	var lobby := _chapter_visible_lobby()
	var new_run := lobby.call("get_action_button", "new_run") as Button if lobby != null else null
	_chapter_expect(new_run != null and _loop_control_live(new_run) and not new_run.disabled, "normal free New Run remains accessible after the chapter retry/return loop")
	if _failures.is_empty():
		_chapter_status = "PASS"
	await _finish()


func _chapter_capture_still(stage: String) -> void:
	if _loop_argument("--loop-small-stills", "false") != "true":
		return
	for previous in _chapter_stills:
		if str(previous.get("stage", "")) == stage:
			return
	if _chapter_stills.size() >= 4:
		return
	await _frames(2)
	var rendered_image: Image = root.get_texture().get_image()
	if rendered_image == null or rendered_image.is_empty():
		_fail("small actual viewport still is unavailable: " + stage)
		return
	var path := _capture_root.path_join("chapter-" + stage + ".png")
	var error := rendered_image.save_png(path)
	_chapter_stills.append({"stage": stage, "path": path, "save_error": error, "wall_msec": Time.get_ticks_msec() - _started_msec, "sampling": "actual Hidden production viewport static screenshot; no realtime recording or animation acceptance"})
	if error != OK:
		_fail("small actual viewport still cannot be saved: " + stage)


func _chapter_verify_saved_only() -> bool:
	var snapshot := _chapter_snapshot()
	if not _chapter_expect(_loop_phase() == "idle" and str(snapshot.get("status", "")) == "idle" and str(snapshot.get("active_chapter_id", "")).is_empty(), "saved-only verification opens the normal selector without starting a world or chapter goal"):
		return false
	if not _chapter_expect(int(snapshot.get("progress_load_count", 0)) >= 1, "this Main Coordinator actually loaded and restored disk progress during startup"):
		return false
	if not _chapter_expect(int(_chapter_baseline_progress.get("revision", -1)) >= 1 and (_chapter_baseline_progress.get("completed_by_chapter", {}) as Dictionary).has(FIRST_ID), "saved-only mode requires an existing validated real first completion and revision at least one"):
		return false
	if not _chapter_check_saved_progress("saved_only_initial_load"):
		return false
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var view: Dictionary = selector.call("public_view_snapshot")
	var chapter_row := _chapter_find_row(view)
	var replay := selector.call("get_chapter_start_button", FIRST_ID) as Button
	if not _chapter_expect(bool(chapter_row.get("completed", false)) and bool(chapter_row.get("unlocked", false)) and replay != null and _loop_control_live(replay) and not replay.disabled, "disk-restored first chapter is visibly completed and offers a live replay action without executing it"):
		return false
	var save_path := str(snapshot.get("save_path", "")).replace("\\", "/")
	var save_sha256_before := FileAccess.get_sha256(save_path)
	_chapter_saved_only_readback = {"process_id": OS.get_process_id(), "progress_load_count": snapshot.get("progress_load_count"), "save_path": save_path, "save_sha256_before": save_sha256_before, "progress_revision": _chapter_baseline_progress.get("revision"), "selector_completed": true, "replay_action_live": true, "goal_executed": false}
	_chapter_record("saved_only_completed_selector_loaded")
	var close := selector.find_child("ChapterCloseButton", true, false) as Button
	if close == null or not await _loop_click(close, "normal_saved_only_selector_close_to_root"):
		_fail("saved-only normal selector close did not reach the root menu")
		return false
	await _frames(4)
	var lobby := _chapter_visible_lobby()
	var new_run := lobby.call("get_action_button", "new_run") as Button if lobby != null else null
	if not _chapter_expect(not selector.is_visible_in_tree() and new_run != null and _loop_control_live(new_run) and not new_run.disabled, "saved-only close restores a live independent free New Run action"):
		return false
	if not _chapter_check_saved_progress("saved_only_after_root_return"):
		return false
	var after := _chapter_snapshot()
	var after_path := str(after.get("save_path", "")).replace("\\", "/")
	var save_sha256_after := FileAccess.get_sha256(after_path)
	_chapter_saved_only_readback["save_sha256_after"] = save_sha256_after
	_chapter_saved_only_readback["progress_after_return"] = (after.get("progress", {}) as Dictionary).duplicate(true)
	if not _chapter_expect(after_path == save_path and not save_sha256_before.is_empty() and save_sha256_after == save_sha256_before and (after.get("progress", {}) as Dictionary) == _chapter_baseline_progress, "saved-only navigation preserves the exact saved bytes, completion and revision"):
		return false
	_chapter_record("saved_only_free_root_returned")
	return _chapter_expect(_loop_phase() == "idle" and _loop_plays.is_empty() and _loop_resolutions.is_empty() and _chapter_attempts.is_empty(), "saved-only verification performed no chapter goal, card action or battle resolution")


func _chapter_bind_main() -> bool:
	if not _loop_bind_main():
		return false
	_chapter_coordinator = _application.get_node_or_null("V076ChapterCoordinator")
	if _chapter_coordinator == null:
		_fail("formal Main has no V076ChapterCoordinator")
		return false
	for method in ["selection_panel", "get_result_button", "abort_button", "debug_snapshot"]:
		if not _chapter_coordinator.has_method(method):
			_fail("chapter coordinator public API is missing: " + method)
			return false
	return true


func _chapter_visible_lobby() -> Control:
	for candidate in _application.find_children("MainMenuPlanetLobbyPanel", "Control", true, false):
		var lobby := candidate as Control
		if lobby != null and lobby.is_visible_in_tree() and lobby.has_method("get_action_button"):
			return lobby
	return null


func _chapter_open_from_root_menu() -> bool:
	var lobby := _chapter_visible_lobby()
	if lobby == null:
		_fail("formal root menu lobby is not visible")
		return false
	var free_run := lobby.call("get_action_button", "new_run") as Button
	if not _chapter_expect(free_run != null and not free_run.disabled, "tutorial entry preserves the independent normal New Run option"):
		return false
	var tutorial := lobby.call("get_action_button", "tutorial_chapters") as Button
	if tutorial == null or not await _loop_click(tutorial, "normal_root_tutorial_chapters"):
		_fail("formal root tutorial_chapters action did not accept a real pointer release")
		return false
	await _frames(4)
	var valid := _chapter_check_selector("initial_selector")
	if valid:
		await _chapter_capture_still("initial_selector")
	return valid


func _chapter_check_selector(stage: String) -> bool:
	if not _chapter_expect(root.size == _chapter_visual_size and root.content_scale_size == _chapter_visual_size, "requested window geometry is the actual active production viewport"):
		return false
	var selector := _chapter_coordinator.call("selection_panel") as Control
	if not _chapter_expect(selector != null and selector.is_visible_in_tree(), "chapter selection is visible in the formal Main"):
		return false
	var view: Dictionary = selector.call("public_view_snapshot")
	var row := _chapter_find_row(view)
	var rows := (view.get("projection", {}) as Dictionary).get("chapters", []) as Array
	if not _chapter_expect(not row.is_empty() and bool(row.get("unlocked", false)), "the implemented first chapter is available from actual catalog/progress"):
		return false
	var visible_ids: Array[String] = []
	for value in rows:
		if value is Dictionary:
			visible_ids.append(str((value as Dictionary).get("chapter_id", "")))
	if not _chapter_expect(visible_ids == ChapterCatalog.chapter_ids(), "selector exposes exactly the implemented catalog IDs; this test still proves only the first chapter"):
		return false
	for value in rows:
		var visible_row := value as Dictionary
		var id := str(visible_row.get("chapter_id", ""))
		var access := ChapterProgress.chapter_access(_chapter_snapshot().get("progress", {}) as Dictionary, id)
		var visible_start := selector.call("get_chapter_start_button", id) as Button
		if not _chapter_expect(visible_start != null and bool(visible_row.get("unlocked", false)) == bool(access.get("available", false)) and visible_start.disabled != bool(access.get("available", false)), "chapter row and start action reflect its actual prerequisite progress: " + id):
			return false
	if not _chapter_expect(not (row.get("initial_setup_lines", []) as Array).is_empty(), "the playable selector exposes its explicit initial setup"):
		return false
	_chapter_record(stage)
	return true


func _chapter_reveal_start_by_focus(start: Button) -> bool:
	# A longer real catalog may scroll the initial action out of view.
	# Reveal with actual Tab/follow_focus; no scroll or authority writes.
	for attempt in range(12):
		if _loop_control_live(start):
			return true
		var key := InputEventKey.new()
		key.keycode = KEY_TAB
		key.pressed = true
		Input.parse_input_event(key)
		await process_frame
		key = key.duplicate() as InputEventKey
		key.pressed = false
		Input.parse_input_event(key)
		await _frames(3)
		_input_trace.append({"purpose": "normal_first_selector_tab_scroll_%d" % attempt, "route": "Input.parse_input_event Tab with production follow_focus", "target_has_focus": start.has_focus(), "target_rect": str(start.get_global_rect()), "live": _loop_control_live(start), "wall_msec": Time.get_ticks_msec() - _started_msec})
	return false

func _chapter_start_selected() -> bool:
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var start := selector.call("get_chapter_start_button", FIRST_ID) as Button
	var receipt_start := _loop_receipts.size()
	if start == null or not await _chapter_reveal_start_by_focus(start) or not await _loop_click(start, "normal_first_chapter_start"):
		_fail("visible first chapter start did not accept a normal pointer release")
		return false
	if not await _loop_wait_receipt(receipt_start, "new_game.start"):
		_fail("chapter pointer start did not receive the normal accepted new_game.start receipt")
		return false
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	while Time.get_ticks_msec() < deadline:
		var chapter := _chapter_snapshot()
		if str(chapter.get("status", "")) == "playing" and str(chapter.get("active_chapter_id", "")) == FIRST_ID and _loop_phase() == "submission":
			break
		await process_frame
	if not _chapter_expect(str(_chapter_snapshot().get("status", "")) == "playing" and _loop_phase() == "submission", "normal chapter start reaches the existing production submission phase"):
		return false
	var coach_skip := _visible_button("CoachSkipAll")
	if coach_skip != null:
		if not await _loop_click(coach_skip, "normal_optional_legacy_coach_skip"):
			_fail("legacy coach prevented the real chapter action path")
			return false
		await _frames(3)
	if not await _loop_set_speed("PauseButton", 0):
		_fail("normal Pause could not preserve chapter genesis for reading")
		return false
	var assets := _chapter_local_assets()
	if not _chapter_expect(bool(assets.get("valid", false)) and int(assets.get("sum", -1)) == 0, "all six local asset colors start at zero without a resource grant"):
		return false
	_chapter_record("chapter_genesis_before_facility_check")
	var public_slots: Variant = ((_screen.get("_v075_snapshot") as Dictionary).get("map_player_projection", {}) as Dictionary).get("public_facility_slots", null)
	var owner_slots := _runtime.get("_facility_slots") as Array
	if not _chapter_expect(public_slots is Array and (public_slots as Array).size() == owner_slots.size() and owner_slots.size() == 108, "first production publication contains all 108 authoritative six-region facility slots"):
		return false
	if not _chapter_expect(_loop_owned_facilities().is_empty() and _chapter_occupied_slots() == 0, "fresh chapter begins with zero local facilities and no occupied public facility slots"):
		return false
	var objective := _chapter_snapshot().get("objective", {}) as Dictionary
	if not _chapter_expect(not bool(objective.get("completed", true)) and int(objective.get("committed_action_count", -1)) == 0, "new objective is empty even when replaying a previously completed chapter"):
		return false
	_chapter_play_start = _loop_plays.size()
	_chapter_resolution_start = _loop_resolutions.size()
	_loop_attempts.clear()
	_loop_roles = {"factory": 0, "market": 0, "warehouse": 0, "monster": 0, "military": 0, "resource_acquisition": 0}
	_loop_factory_color = ""
	_chapter_record("chapter_genesis")
	await _chapter_capture_still("chapter_genesis")
	return true


func _chapter_drive_goal(attempt: int) -> bool:
	var maximum_batches := clampi(int(_loop_argument("--loop-max-batches", "6")), 1, 8)
	var progress_before := (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var batches := 0
	while Time.get_ticks_msec() < _deadline_msec and batches < maximum_batches and _failures.is_empty():
		if _loop_phase() != "submission" and not await _loop_wait_for_submission():
			return false
		if _loop_phase() != "submission":
			_fail("lesson ended before a legal Starter build could complete")
			return false
		if not await _loop_set_speed("PauseButton", 0):
			_fail("normal Pause was not accepted before lesson action")
			return false
		var batch := _loop_batch()
		var plays_before := _loop_plays.size()
		for _gesture in range(3):
			if not await _loop_try_play(batch):
				break
			if _loop_plays.size() > plays_before:
				break
		if not _chapter_expect(_loop_plays.size() > plays_before, "this batch contains a real accepted legal facility gesture instead of an empty wait/pass"):
			return false
		var play: Dictionary = _loop_plays.back()
		if not _chapter_expect(str(play.get("domain", "")) == "facility" and int(play.get("actual_primary_asset_cost", -1)) == 0 and str((play.get("target", {}) as Dictionary).get("facility_action_mode", "")) == "BUILD_NEW", "lesson uses a legal zero-cost facility build without purchasing or altering cards"):
			return false
		var before_lock := _chapter_snapshot()
		if not _chapter_expect(not bool((before_lock.get("objective", {}) as Dictionary).get("completed", true)) and (before_lock.get("progress", {}) as Dictionary) == progress_before, "accepted queue/confirmation alone cannot complete or save the chapter"):
			return false
		var lock := _visible_button("LockButton")
		var receipt_start := _loop_receipts.size()
		if lock == null or not await _loop_click(lock, "normal_chapter_submission_lock") or not await _loop_wait_receipt(receipt_start, "submission.lock"):
			_fail("normal lesson Lock did not commit the submission")
			return false
		if not await _loop_set_speed("PauseButton", 1):
			_fail("normal Resume did not restore fixed timing")
			return false
		# The inherited native projection dump hook is overridden below. This
		# waits for full production resolution and writes no large capture file.
		if not await _loop_wait_batch_resolved(batch):
			return false
		batches += 1
		_chapter_record("full_batch_resolved")
		if str(_chapter_snapshot().get("status", "")) == "completed":
			break
		if str(_chapter_snapshot().get("status", "")) == "failed":
			_fail("production lesson reported failed after actual resolution")
			return false
	var result := _chapter_snapshot()
	var objective := result.get("objective", {}) as Dictionary
	var completion := objective.get("completion", {}) as Dictionary
	if not _chapter_expect(str(result.get("status", "")) == "completed" and bool(objective.get("completed", false)), "actual chapter goal completes within bounded nonempty legal batches"):
		return false
	if not _chapter_expect(str(completion.get("completion_boundary", "")) == "full_public_batch_resolved" and str(completion.get("completion_scope", "")) == "chapter_only", "goal observes the complete public batch and represents a chapter result rather than match victory"):
		return false
	if not _chapter_expect(not bool(completion.get("world_state_written", true)) and not bool(completion.get("match_victory_rules_changed", true)), "teaching completion records its result without rewriting world state or victory rules"):
		return false
	if not _chapter_expect(int(completion.get("committed_action_count", 0)) >= 1 and _chapter_current_attempt_has_owned_receipt(), "goal is backed by a matching real human facility receipt and its owned public slot"):
		return false
	# The result may create/reparent an embedded Window in this very frame.
	# Wait for actual container layout before checking strict visible geometry.
	await _frames(3)
	for action in ["retry", "chapters", "continue"]:
		var button := _chapter_coordinator.call("get_result_button", action) as Button
		if not _chapter_expect(button != null and _chapter_result_control_live(button), "completed lesson exposes the actual " + action + " action"):
			return false
	_chapter_attempts.append({"attempt": attempt, "main_instance_id": _application.get_instance_id(), "coordinator_instance_id": _chapter_coordinator.get_instance_id(), "match_id": completion.get("match_id"), "batches": batches, "accepted_human_plays": _loop_plays.size() - _chapter_play_start, "observed_resolution_receipts": _loop_resolutions.size() - _chapter_resolution_start, "completion": completion.duplicate(true), "progress_revision": int((result.get("progress", {}) as Dictionary).get("revision", -1))})
	_chapter_record("chapter_completed")
	await _chapter_capture_still("chapter_completed")
	return true


func _chapter_result_control_live(control: Control) -> bool:
	if not is_instance_valid(control) or not control.is_inside_tree() or not control.is_visible_in_tree() or control.is_queued_for_deletion() or control.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return false
	if control is Button and (control as Button).disabled:
		return false
	var window := control.get_window()
	if window == root:
		return _loop_control_live(control)
	if not is_instance_valid(window) or not window.is_inside_tree() or window.is_queued_for_deletion() or not window.visible or not window.is_embedded():
		return false
	var rect := control.get_global_rect()
	if not rect.has_area() or not window.get_visible_rect().encloses(rect):
		return false
	if not root.get_visible_rect().encloses(Rect2(Vector2(window.position), Vector2(window.size))):
		return false
	var ancestor := control.get_parent()
	while ancestor != null and ancestor != window:
		if ancestor is Control and (ancestor as Control).clip_contents and not (ancestor as Control).get_global_rect().encloses(rect):
			return false
		ancestor = ancestor.get_parent()
	return ancestor == window


func _chapter_click_result(button: Button, purpose: String) -> bool:
	# Limit this local Window route to chapter result actions. Ordinary cards,
	# purchases, target leases and root controls retain the existing input path.
	if not _chapter_result_control_live(button):
		return false
	var window := button.get_window()
	if window == root:
		return await _loop_click(button, purpose)
	var observed := {"down": 0, "up": 0, "pressed": 0, "button_down": 0, "button_up": 0}
	var on_gui := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var key := "down" if (event as InputEventMouseButton).pressed else "up"
			observed[key] = int(observed[key]) + 1
	var on_pressed := func() -> void: observed["pressed"] = int(observed["pressed"]) + 1
	var on_down := func() -> void: observed["button_down"] = int(observed["button_down"]) + 1
	var on_up := func() -> void: observed["button_up"] = int(observed["button_up"]) + 1
	button.gui_input.connect(on_gui)
	button.pressed.connect(on_pressed)
	button.button_down.connect(on_down)
	button.button_up.connect(on_up)
	var path := str(button.get_path())
	var window_path := str(window.get_path())
	var local := button.get_global_rect().get_center()
	var root_position := Vector2(window.position) + local
	var window_events: Array[Dictionary] = []
	var on_window_input := func(event: InputEvent) -> void:
		if event is InputEventMouse:
			window_events.append({"class": event.get_class(), "position": str((event as InputEventMouse).position), "button": (event as InputEventMouseButton).button_index if event is InputEventMouseButton else 0, "pressed": (event as InputEventMouseButton).pressed if event is InputEventMouseButton else false})
	window.window_input.connect(on_window_input)
	var motion := InputEventMouseMotion.new()
	# The embedder performs real subwindow hit testing and hover bookkeeping;
	# directly pushing input into an embedded child Window skips that step.
	motion.position = root_position
	motion.global_position = root_position
	Input.parse_input_event(motion)
	await process_frame
	var hovered := window.gui_get_hovered_control() if is_instance_valid(window) else null
	var root_hovered := root.gui_get_hovered_control()
	var hover_geometry := {"window_hovered_path": str(hovered.get_path()) if is_instance_valid(hovered) else "none", "root_hovered_path": str(root_hovered.get_path()) if is_instance_valid(root_hovered) else "none", "window_mouse_position": str(window.get_mouse_position()) if is_instance_valid(window) else "retired"}
	var ready := _chapter_result_control_live(button) and button.get_window() == window and is_instance_valid(hovered) and (hovered == button or button.is_ancestor_of(hovered))
	var release_ready := false
	var release_dispatched := false
	if ready:
		var down := InputEventMouseButton.new()
		down.position = root_position
		down.global_position = root_position
		down.button_index = MOUSE_BUTTON_LEFT
		down.button_mask = MOUSE_BUTTON_MASK_LEFT
		down.pressed = true
		Input.parse_input_event(down)
		await process_frame
		hovered = window.gui_get_hovered_control() if is_instance_valid(window) else null
		release_ready = _chapter_result_control_live(button) and button.get_window() == window and button.get_global_rect().has_point(local) and (Vector2(window.position) + local).is_equal_approx(root_position) and is_instance_valid(hovered) and (hovered == button or button.is_ancestor_of(hovered))
		if is_instance_valid(window) and window.is_inside_tree() and not window.is_queued_for_deletion():
			# If the actual control moved/retired on press, release outside it;
			# clearing capture must not activate a replacement result action.
			var release_position := root_position if release_ready else Vector2(window.position) + Vector2(-32, -32)
			var up := InputEventMouseButton.new()
			up.position = release_position
			up.global_position = release_position
			up.button_index = MOUSE_BUTTON_LEFT
			up.button_mask = 0
			up.pressed = false
			Input.parse_input_event(up)
			release_dispatched = true
			await _frames(2)
	if is_instance_valid(button):
		if button.gui_input.is_connected(on_gui):
			button.gui_input.disconnect(on_gui)
		if button.pressed.is_connected(on_pressed):
			button.pressed.disconnect(on_pressed)
		if button.button_down.is_connected(on_down):
			button.button_down.disconnect(on_down)
		if button.button_up.is_connected(on_up):
			button.button_up.disconnect(on_up)
	if is_instance_valid(window) and window.window_input.is_connected(on_window_input):
		window.window_input.disconnect(on_window_input)
	var ok := ready and release_ready and release_dispatched and int(observed["down"]) == 1 and int(observed["up"]) == 1 and int(observed["pressed"]) == 1 and int(observed["button_down"]) == 1 and int(observed["button_up"]) == 1
	_input_trace.append({"purpose": purpose, "path": path, "window_path": window_path, "route": "normal_Input.parse_input_event_embedder_coordinates_not_OS", "position": str(local), "root_position": str(root_position), "hover_geometry": hover_geometry, "actual_window_input_events": window_events, "mouse_down": observed["down"], "mouse_up": observed["up"], "mouse_release_dispatched": release_dispatched, "pressed": observed["pressed"], "button_down": observed["button_down"], "button_up": observed["button_up"], "live_hover_before_down": ready, "live_hover_before_up": release_ready, "ok": ok, "wall_msec": Time.get_ticks_msec() - _started_msec})
	return ok

func _chapter_click_result_and_rebind(action: String, stage: String) -> bool:
	var old_main := _application.get_instance_id()
	var old_coordinator := _chapter_coordinator.get_instance_id()
	var button := _chapter_coordinator.call("get_result_button", action) as Button
	if button == null or not await _chapter_click_result(button, "normal_chapter_result_" + action):
		_fail("normal chapter result action was not delivered: " + action)
		return false
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	while Time.get_ticks_msec() < deadline:
		if is_instance_valid(current_scene) and current_scene.get_instance_id() != old_main and current_scene.get_node_or_null("V076ChapterCoordinator") != null:
			await _frames(6)
			break
		await process_frame
	if not _chapter_bind_main():
		return false
	if not _chapter_expect(_application.get_instance_id() != old_main and _chapter_coordinator.get_instance_id() != old_coordinator and _loop_phase() == "idle", "retry/return constructs a fresh formal Main and Coordinator without retaining the old world"):
		return false
	if not _chapter_check_selector(stage):
		return false
	if stage == "completed_selector_reloaded":
		await _chapter_capture_still(stage)
	var snapshot := _chapter_snapshot()
	if not _chapter_expect(snapshot.has("progress_load_count") and int(snapshot.get("progress_load_count", 0)) >= 1, "fresh Coordinator explicitly records a successful disk progress load"):
		return false
	if not _chapter_check_saved_progress(stage):
		return false
	var progress := snapshot.get("progress", {}) as Dictionary
	if not _chapter_expect(progress == _chapter_first_progress, "fresh Coordinator loaded the unchanged saved first completion"):
		return false
	_chapter_reloads.append({"action": action, "old_main_instance_id": old_main, "new_main_instance_id": _application.get_instance_id(), "old_coordinator_instance_id": old_coordinator, "new_coordinator_instance_id": _chapter_coordinator.get_instance_id(), "progress_load_count": snapshot.get("progress_load_count"), "progress_revision": progress.get("revision"), "save_path": snapshot.get("save_path"), "selector_completed": bool(_chapter_find_row(snapshot.get("selector", {}) as Dictionary).get("completed", false))})
	return true


func _chapter_check_saved_progress(stage: String) -> bool:
	var snapshot := _chapter_snapshot()
	var path := str(snapshot.get("save_path", "")).replace("\\", "/")
	if not _chapter_expect(path.is_absolute_path() and path.to_lower().begins_with("e:/spacesyndicatedata/profiles/") and FileAccess.file_exists(path), "production chapter save exists in the guarded E profile"):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > 1048576:
		_fail("actual chapter save is unreadable or exceeds the existing 1 MiB guard")
		return false
	var save_bytes := file.get_length()
	var restored := ChapterProgress.restore_save_state(file.get_var(false))
	file.close()
	if not _chapter_expect(bool(restored.get("restored", false)) and (restored.get("state", {}) as Dictionary) == (snapshot.get("progress", {}) as Dictionary), "real FileAccess.get_var(false) restores exactly the production progress snapshot"):
		return false
	var progress := restored.get("state", {}) as Dictionary
	if not _chapter_expect((progress.get("completed_by_chapter", {}) as Dictionary).has(FIRST_ID), "validated disk progress contains the real first chapter completion"):
		return false
	_chapter_timeline.append({"stage": stage + "_disk_verified", "wall_msec": Time.get_ticks_msec() - _started_msec, "save_path": path, "save_bytes": save_bytes, "save_sha256": FileAccess.get_sha256(path), "progress_revision": progress.get("revision")})
	return true


func _chapter_snapshot() -> Dictionary:
	return _chapter_coordinator.call("debug_snapshot") as Dictionary if is_instance_valid(_chapter_coordinator) else {}


func _chapter_find_row(view: Dictionary) -> Dictionary:
	for value in ((view.get("projection", {}) as Dictionary).get("chapters", []) as Array):
		if value is Dictionary and str((value as Dictionary).get("chapter_id", "")) == FIRST_ID:
			return (value as Dictionary).duplicate(true)
	return {}


func _chapter_local_assets() -> Dictionary:
	var values := ((_screen.get("_v075_snapshot") as Dictionary).get("six_color_assets", {}) as Dictionary).get("own_available_assets", {}) as Dictionary
	var total := 0
	for color in ["life", "energy", "industry", "technology", "commerce", "shipping"]:
		if not values.has(color) or not values[color] is int or int(values[color]) < 0:
			return {"valid": false, "sum": -1}
		total += int(values[color])
	return {"valid": true, "sum": total, "values": values.duplicate(true)}


func _chapter_occupied_slots() -> int:
	var count := 0
	var projection := (_screen.get("_v075_snapshot") as Dictionary).get("map_player_projection", {}) as Dictionary
	if not projection.get("public_facility_slots") is Array or (projection["public_facility_slots"] as Array).is_empty():
		return -1
	for value in (projection["public_facility_slots"] as Array):
		if value is Dictionary and str((value as Dictionary).get("occupancy", "")) == "occupied":
			count += 1
	return count


func _chapter_record(stage: String) -> void:
	var snapshot := _chapter_snapshot()
	_chapter_timeline.append({"stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec, "main_instance_id": _application.get_instance_id(), "coordinator_instance_id": _chapter_coordinator.get_instance_id(), "active_chapter_id": snapshot.get("active_chapter_id"), "status": snapshot.get("status"), "phase": _loop_phase(), "batch": _loop_batch(), "owned_facility_count": _loop_owned_facilities().size(), "public_occupied_count": _chapter_occupied_slots(), "public_slot_count": ((_screen.get("_v075_snapshot") as Dictionary).get("map_player_projection", {}) as Dictionary).get("public_facility_slots", []).size(), "owner_slot_count": (_runtime.get("_facility_slots") as Array).size(), "local_assets": _chapter_local_assets(), "progress_revision": (snapshot.get("progress", {}) as Dictionary).get("revision"), "objective_completed": bool((snapshot.get("objective", {}) as Dictionary).get("completed", false))})


func _chapter_current_attempt_has_owned_receipt() -> bool:
	# Keep prior attempts for evidence, but never let their matching deterministic
	# IDs stand in for an actual result from the new Main currently under test.
	for play in _loop_plays.slice(_chapter_play_start):
		if str(play.get("domain", "")) != "facility":
			continue
		var target := play.get("target", {}) as Dictionary
		for receipt in _loop_resolutions.slice(_chapter_resolution_start):
			if str(receipt.get("target_slot_id", "")) != str(target.get("target_slot_id", "")) or str(receipt.get("facility_type", "")) != str(target.get("facility_type", "")) or str(receipt.get("outcome_id", "")) == "facility_action_fizzled":
				continue
			for owned in _loop_owned_facilities():
				if str(owned.get("slot_id", "")) == str(target.get("target_slot_id", "")) and str(owned.get("facility_type", "")) == str(target.get("facility_type", "")):
					return true
	return false


func _chapter_expect(condition: bool, message: String) -> bool:
	_chapter_checks += 1
	if condition:
		_chapter_passed_checks += 1
	else:
		_fail(message)
	return condition


func _loop_save_public_action_input(_batch: int) -> void:
	# Keep the complete per-action production projection; suppress only the
	# inherited diagnostic file capture. No native .var, images or video.
	pass


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if not _failures.is_empty():
		_chapter_status = "FAIL"
	var input_summary: Array[Dictionary] = []
	for row in _input_trace:
		input_summary.append({"purpose": row.get("purpose"), "route": row.get("route"), "mouse_down": row.get("mouse_down"), "mouse_up": row.get("mouse_up"), "pressed": row.get("pressed"), "ok": row.get("ok"), "wall_msec": row.get("wall_msec")})
	var manifest := {"schema": "V076NaturalFirstChapterCaptureV1", "status": _chapter_status, "evidence_class": "PRODUCTION_MAIN_SAVED_CHAPTER_NORMAL_POINTER_READBACK" if _chapter_saved_only else CHAPTER_EVIDENCE, "main_scene": MAIN_SCENE, "chapter_id": FIRST_ID, "process_id": OS.get_process_id(), "saved_only": _chapter_saved_only, "saved_only_readback": _chapter_saved_only_readback, "scope": "single_first_chapter_saved_progress_readback_only" if _chapter_saved_only else "single_first_chapter_not_five_chapter_acceptance", "window_size": _chapter_visual_size, "headed": DisplayServer.get_name() != "headless", "natural_gameplay_automation": not _chapter_saved_only, "normal_pointer_navigation_automation": true, "human_green": false, "visual_acceptance": false, "production_green": false, "fixture_progress_count": 0, "direct_gameplay_command_count": 0, "direct_authority_state_write_count": 0, "frame_readback_count": _chapter_stills.size(), "small_viewport_stills": _chapter_stills, "video_count": 0, "native_diagnostic_capture_count": 0, "checks": _chapter_checks, "passed_checks": _chapter_passed_checks, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "progress_before": _chapter_baseline_progress, "progress_after_first": _chapter_first_progress, "progress_after_replay": _chapter_final_progress, "attempts": _chapter_attempts, "fresh_main_reloads": _chapter_reloads, "timeline": _chapter_timeline, "normal_pointer_input_trace": input_summary, "accepted_human_card_count": _loop_plays.size(), "observed_application_receipt_count": _loop_receipts.size(), "observed_resolution_receipt_count": _loop_resolutions.size(), "failures": _failures}
	var encoded := JSON.stringify(_json_safe(manifest), "\t") + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		_fail("chapter JSON exceeded the small evidence size cap; no oversized report written")
		_chapter_status = "FAIL"
	elif not _capture_root.is_empty():
		var path := _capture_root.path_join("manifest.json")
		if FileAccess.file_exists(path):
			_fail("refusing to replace an existing chapter manifest")
			_chapter_status = "FAIL"
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("small chapter manifest could not be persisted")
				_chapter_status = "FAIL"
			else:
				output.store_string(encoded)
				output.close()
	print("V076_NATURAL_FIRST_CHAPTER|status=%s|checks=%d|failures=%d|attempts=%d|root=%s|visual_acceptance=false|human_green=false" % [_chapter_status, _chapter_checks, _failures.size(), _chapter_attempts.size(), _capture_root])
	if is_instance_valid(current_scene):
		var ending_scene := current_scene
		current_scene = null
		ending_scene.queue_free()
	await _frames(2)
	quit(0 if _chapter_status == "PASS" and _failures.is_empty() else 1)
