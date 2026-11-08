extends "res://tests/v076_natural_fourth_chapter_capture.gd"
const X_MARKER := "V076_NATURAL_BATTLE_FEEDBACK"
const X_PARENT_SHA := "4ACA2CAC4DFD603DABB9926ED2EB324BBC658478785DB700B62D7A7FF1D01D12"
const X_PATHS := [
	"tests/v076_natural_fourth_chapter_capture.gd", "tests/v076_natural_first_chapter_capture.gd",
	"tests/v076_natural_loop_playability_capture.gd", "tests/v076_natural_combat_animation_capture.gd",
	"scripts/ui/v075/v075_combat_player_surface.gd", "scripts/ui/v075/v075_sample_game_screen.gd",
	"scripts/presentation/v076_combat_attack_stage.gd", "scripts/presentation/v076_presentation_animation_director.gd",
	"scripts/v075_runtime/v075_application_flow.gd", "scripts/v075_runtime/v075_runtime_owner.gd",
	"scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd",
	"scripts/v076/direct_action/v076_v075_production_adapter_v1.gd",
	"scripts/v076/chapter/v076_chapter_catalog.gd", "scenes/main.tscn", "tools/launch_local_playtest.ps1",
]
const X_FLAGS := {
	"SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER": "1", "SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING": "1",
	"SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING": "1", "V076_PARALLEL_PUBLIC_LANES_EXPERIMENT": "1",
	"SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING": "1", "SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE": "0",
	"V076_MAP_MOTION_CPU_PROFILE": "0", "V076_KERNEL_COMPLETE_SUCCESS_VALIDATION": "1",
	"V076_CARD_DETAIL_OWNED_CLOSE_PREFILTER": "1", "V076_NATIVE_REGISTRATION_REUSE": "1",
	"V076_MONSTER_MODE_SAME_CALL_STATE_READ": "1", "V076_PLANET_STATIC_GEOMETRY_MEMO": "0",
	"V076_MONSTER_SINGLE_CARD_PREBIND_BATCH": "0", "V076_KERNEL_COMMAND_HASH_CHAIN_REUSE": "0",
	"V076_NATIVE_PREPARE_LOCAL_READS": "0", "V076_NATIVE_PREPARE_LOCAL_FULL_HASH": "0",
	"V076_BOUNDED_PUBLIC_RAIL_RENDER": "0", "V076_SINGLE_EMBEDDED_PLANET_PAYLOAD": "0",
	"V076_EXPANDED_PLAYFIELD_LAYOUT": "0",
}
var _x_sources: Dictionary = {}
var _x_cue: Dictionary = {}
var _x_episode: Dictionary = {}
var _x_sampling := false
var _x_finish_count := 0
var _x_finish_evidence: Dictionary = {}
var _x_receipt_id := ""
var _x_panel_id := 0
var _x_stage_id := 0
var _x_view_rows: Array[Dictionary] = []
var _x_keys: Array[Dictionary] = []
var _x_stills: Array[Dictionary] = []
var _x_recovery: Dictionary = {}
var _x_post_active := false
var _x_views_done := false
var _x_focus_rows: Array[Dictionary] = []
var _x_focus_last: Dictionary = {}
var _x_focus_interest := false
var _x_view_gesture := false
var _x_focus_cue_count := 0
var _x_focus_omitted := 0
var _x_protected_cue_count := 0
func _run() -> void:
	_bf_main = OS.get_environment("V076_BATTLE_MAIN_SCENE")
	if _bf_main.is_empty():
		_bf_main = MAIN_SCENE
	if _bf_main not in ["res://scenes/main.tscn", "res://scenes/candidates/V076CombatFeedbackMain.tscn"]:
		_fail("battle evidence accepts only original Main or declared feedback Main")
		await _finish()
		return
	_bf_pixels = _loop_argument("--battle-capture-frames", "false") == "true"
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 600000
	_loop_phase_budget_ms = 90000
	_loop_mode = "chapter_military_assault"
	_loop_strategy = "combat"
	_loop_players = 4
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
	if _loop_argument("--loop-wall-seconds", "600") != "600" or _loop_argument("--loop-phase-seconds", "90") != "90" or _loop_argument("--loop-max-batches", "12") != "12" or _loop_argument("--loop-fourth-replay", "false") != "false" or _loop_argument("--loop-saved-only", "false") != "false":
		_fail("experience requires existing 600s/90s/12 batch budgets and one natural mission")
	var size_argument := _loop_argument("--loop-window", "1600x960")
	_chapter_visual_size = Vector2i(1280, 800) if size_argument == "1280x800" else Vector2i(1600, 960)
	if size_argument not in ["1280x800", "1600x960"]:
		_fail("experience supports existing two viewport sizes")
	for path: String in X_PATHS:
		_x_sources[path] = FileAccess.get_sha256("res://" + path).to_upper()
	if str(_x_sources.get("tests/v076_natural_fourth_chapter_capture.gd")) != X_PARENT_SHA:
		_fail("actual unchanged C4 parent binding differs")
	for flag: String in X_FLAGS:
		if OS.get_environment(flag) != str(X_FLAGS[flag]):
			_fail("default launch flag differs: " + flag)
	_capture_root = OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or DisplayServer.get_name() == "headless" or FileAccess.file_exists(_capture_root.path_join("manifest.json")):
		_fail("experience requires headed Hidden Main and fresh guarded E evidence")
		_capture_root = ""
	if not _failures.is_empty():
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("fresh E evidence cannot be created")
		await _finish()
		return
	root.size = _chapter_visual_size
	root.content_scale_size = _chapter_visual_size
	var packed := load(_bf_main) as PackedScene
	if packed == null:
		_fail("formal Main unavailable")
		await _finish()
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	if not _chapter_bind_main():
		await _finish()
		return
	_surface.connect("combat_observatory_animation_finished", _x_on_finish)
	var cue_source: Node = _flow if _flow.has_signal("combat_presentation_cue_ready") else _consumer
	var cue_signal := "combat_presentation_cue_ready" if cue_source == _flow else "presentation_cue_ready"
	if not is_instance_valid(cue_source) or not cue_source.has_signal(cue_signal):
		_fail("actual production cue source unavailable")
		await _finish()
		return
	cue_source.connect(cue_signal, _x_on_cue)
	process_frame.connect(_x_on_frame)
	if not await _chapter_open_from_root_menu():
		await _finish()
		return
	_chapter_baseline_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var prior := _chapter_baseline_progress.get("completed_by_chapter", {}) as Dictionary
	if not _chapter_expect(bool(ChapterProgress.validation_report(_chapter_baseline_progress).get("valid", false)) and prior.has(FIRST_ID) and prior.has(SECOND_ID) and prior.has(THIRD_ID), "actual disk prerequisites enable C4") or not _chapter_check_saved_progress("experience_actual_prerequisites"):
		await _finish()
		return
	if not await _chapter_start_selected() or not await _chapter_drive_goal(1):
		await _finish()
		return
	_chapter_first_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	if not _chapter_check_saved_progress("experience_first_local_mission_saved"):
		await _finish()
		return
	var wait_deadline := mini(_deadline_msec, Time.get_ticks_msec() + EPISODE_TIMEOUT_MS)
	while (_x_sampling or _x_episode.is_empty()) and Time.get_ticks_msec() < wait_deadline and _failures.is_empty():
		await process_frame
	var completion := (_fourth_completions[0] as Dictionary) if _fourth_completions.size() == 1 else {}
	var witness := completion.get("military_native_witness", {}) as Dictionary
	var mission := witness.get("mission_receipt", {}) as Dictionary
	if not _chapter_expect(not _x_episode.is_empty() and _x_finish_count == 1 and str(mission.get("combat_receipt_id", "")) == str(_x_cue.get("source_receipt_id", "")), "visible finish belongs to the same locally paid native mission"):
		await _finish()
		return
	if not await _x_restore_and_play():
		_fail("window/planet recovery incomplete")
		await _finish()
		return
	if _loop_argument("--battle-return-selector", "false") == "true":
		if not await _bf_return_to_candidate_selector():
			await _finish()
			return
	_chapter_status = "PASS" if _failures.is_empty() else "FAIL"
	await _finish()
func _chapter_capture_still(_stage: String) -> void:
	pass
func _x_record() -> Dictionary:
	return (_surface.get("_combat_observatory_windows") as Dictionary).get(_x_receipt_id, {}) as Dictionary if is_instance_valid(_surface) else {}
func _x_focus() -> Dictionary:
	var focused: Window = Window.get_focused_window()
	var record := _x_record()
	var popup := record.get("popup_window") as Window
	return {"process_frame": Engine.get_process_frames(), "wall_msec": Time.get_ticks_msec() - _started_msec,
		"focused_window_id": focused.get_instance_id() if is_instance_valid(focused) else 0,
		"focused_window_name": str(focused.name) if is_instance_valid(focused) else "",
		"manual_popup_id": popup.get_instance_id() if is_instance_valid(popup) else 0,
		"manual_popup_visible": is_instance_valid(popup) and popup.visible,
		"manual_popup_focused": is_instance_valid(popup) and focused == popup,
		"active_receipt_id": str(_surface.get("_active_combat_observatory_receipt_id")) if is_instance_valid(_surface) else "",
		"manual_receipt_hidden": bool(record.get("hidden", true)), "manual_receipt_pinned": bool(record.get("pinned", false)),
		"actual_view_gesture_in_progress": _x_view_gesture}
func _x_on_frame() -> void:
	if _x_focus_interest and not _finished:
		_x_focus_last = _x_focus()
func _x_on_cue(cue: Dictionary) -> void:
	if _finished:
		return
	if _x_focus_interest:
		_x_focus_cue_count += 1
		var now := _x_focus()
		var row := {"actual_new_public_cue_id": cue.get("presentation_receipt_id"), "source_receipt_id": cue.get("source_receipt_id"),
			"event_kind": cue.get("event_kind"), "previous_process_frame": _x_focus_last.duplicate(true),
			"cue_listener_after_existing_production_listener": now, "before_scope": "previous process-frame boundary, not synchronous pre-handler instrumentation"}
		if _x_focus_rows.size() < 32:
			_x_focus_rows.append(row)
			call_deferred("_x_after_cue", _x_focus_rows.size() - 1)
		else:
			_x_focus_omitted += 1
	if not _x_cue.is_empty() or _fourth_active_gui_intent_id.is_empty() or str(cue.get("event_kind", "")) != "military_region_assault":
		return
	var expected_source := "combat.mission.v076.production.military.%s.resolution" % _fourth_active_gui_intent_id
	if str(cue.get("source_receipt_id", "")) != expected_source:
		return
	_x_cue = cue.duplicate(true)
	_x_receipt_id = str(cue.get("presentation_receipt_id", ""))
	_x_sampling = true
	_bf_cue_usec = Time.get_ticks_usec()
	call_deferred("_x_capture")
func _x_after_cue(index: int) -> void:
	if _finished or index < 0 or index >= _x_focus_rows.size():
		return
	var row := _x_focus_rows[index]
	var before := row.get("previous_process_frame", {}) as Dictionary
	var after := _x_focus()
	row["after_production_deferred_focus"] = after
	var protected := bool(before.get("manual_popup_focused", false)) and bool(before.get("manual_receipt_pinned", false)) and not bool(before.get("manual_receipt_hidden", true)) and not bool(before.get("actual_view_gesture_in_progress", true)) and not _x_view_gesture and str(row.get("actual_new_public_cue_id", "")) != _x_receipt_id
	row["naturally_observed_protected_manual_popup"] = protected
	if protected:
		_x_protected_cue_count += 1
		row["manual_focus_and_active_preserved"] = bool(after.get("manual_popup_focused", false)) and str(after.get("active_receipt_id", "")) == _x_receipt_id
		if not bool(row["manual_focus_and_active_preserved"]):
			_fail("actual automatic cue displaced a naturally focused pinned local mission window")
	_x_focus_rows[index] = row
func _x_on_finish(receipt_id: String, evidence: Dictionary) -> void:
	if receipt_id == _x_receipt_id and not _x_receipt_id.is_empty():
		_x_finish_count += 1
		_bf_finish_usec = Time.get_ticks_usec()
		_x_finish_evidence = evidence.duplicate(true)
func _x_capture() -> void:
	var started := Time.get_ticks_usec()
	var previous := started
	var maximum := 0
	var long_count := 0
	var count := 0
	var frames_before := Engine.get_frames_drawn()
	var samples: Array[Dictionary] = []
	var visible_observation: Dictionary = {}
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + EPISODE_TIMEOUT_MS)
	while Time.get_ticks_msec() < deadline and not _finished:
		await process_frame
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var interval := now - previous
		previous = now
		maximum = maxi(maximum, interval)
		long_count += 1 if interval > 100000 else 0
		count += 1
		if samples.size() < 128:
			samples.append({"elapsed_usec": now - started, "post_draw_interval_usec": interval, "engine_drawn": Engine.get_frames_drawn()})
		_bf_capture_image(now)
		if visible_observation.is_empty():
			var observed := _window_observation(_x_receipt_id, int((now - started) / 1000))
			if bool(observed.get("visible", false)):
				visible_observation = observed
		if now - started >= CAPTURE_DURATION_MS * 1000 and count >= 2 and _x_finish_count == 1:
			break
	var record := _x_record()
	var panel := record.get("panel") as Control
	var stage := record.get("attack_stage") as Control
	_x_panel_id = panel.get_instance_id() if is_instance_valid(panel) else 0
	_x_stage_id = stage.get_instance_id() if is_instance_valid(stage) else 0
	_x_episode = {"actual_public_cue": _x_cue, "receipt_id": _x_receipt_id,
		"duration_usec": Time.get_ticks_usec() - started, "post_draw_intervals_count": count, "retained_intervals": samples,
		"maximum_post_draw_interval_usec": maximum, "intervals_over_100msec": long_count, "actual_drawn_delta": Engine.get_frames_drawn() - frames_before,
		"first_fully_visible_observation": visible_observation, "finish_count": _x_finish_count, "finish_evidence": _x_finish_evidence,
		"pixel_readbacks_during_timing": _bf_image_rows.size(), "sample_scope": "original cue-onward C4 sampler; complete normal confirm frame timing is separate; sampled pixels run is not fluidity baseline"}
	_x_sampling = false
	_chapter_expect(not visible_observation.is_empty() and count >= 2 and _x_finish_count == 1 and _x_panel_id != 0 and _x_stage_id != 0, "real local mission has visible stage and one visual finish")
	_write_json_evidence(_capture_root.path_join("first-local-military-episode.json"), _x_episode)
func _x_identity(stage_name: String) -> bool:
	var record := _x_record()
	var panel := record.get("panel") as Control
	var stage := record.get("attack_stage") as Control
	var same := is_instance_valid(panel) and is_instance_valid(stage) and panel.get_instance_id() == _x_panel_id and stage.get_instance_id() == _x_stage_id and _x_finish_count == 1
	_x_view_rows.append({"stage": stage_name, "same_panel_and_stage": same, "finish_count": _x_finish_count,
		"hidden": record.get("hidden"), "pinned": record.get("pinned"), "expanded": record.get("expanded"), "popped_out": record.get("popped_out"),
		"focus": _x_focus(), "input_class": "actual production controls on the same local native receipt"})
	return _chapter_expect(same, stage_name + " preserves retained identities and exact-once finish")
func _x_view_click(button: Button, purpose: String) -> bool:
	_x_view_gesture = true
	var ok := await _loop_click(button, purpose)
	if not ok and button is MenuButton and is_instance_valid(button) and not _input_trace.is_empty():
		var row := _input_trace.back() as Dictionary
		ok = str(row.get("purpose")) == purpose and int(row.get("mouse_down", 0)) == 1 and int(row.get("pressed", 0)) == 1 and bool(row.get("mouse_release_dispatched", false)) and (button as MenuButton).get_popup().visible
		_x_keys.append({"purpose": purpose, "actual_menu_popup_open": ok, "release_scope": "popup routed; original raw GUI counters retained"})
	_x_view_gesture = false
	await _frames(3)
	if not ok:
		var diagnostic := _fourth_control_diagnostic(button)
		diagnostic["purpose"] = purpose
		diagnostic["surface_visible"] = _surface.is_visible_in_tree()
		diagnostic["combat_collapsed"] = _screen.get("_combat_collapsed")
		if is_instance_valid(button):
			var window := button.get_window()
			diagnostic["window_name"] = window.name
			diagnostic["window_size"] = window.size
			diagnostic["window_position"] = window.position
			diagnostic["window_visible_rect"] = window.get_visible_rect()
		_write_json_evidence(_capture_root.path_join("view-click-failure.json"), diagnostic)
		await _x_still("view-click-failure.png")
	return _chapter_expect(ok, purpose + " real GUI without authority ACK")
func _x_button(name: String) -> Button:
	var panel := _x_record().get("panel") as Control
	return panel.find_child(name, true, false) as Button if is_instance_valid(panel) else null
func _x_reveal() -> bool:
	for _step in range(7):
		var select := _x_button("SelectWindow")
		if _loop_control_live(select):
			return true
		var next := _surface.get("_observatory_next_button") as Button
		if not await _x_view_click(next, "view_next_to_reveal_retained_local_receipt"):
			return false
	return _chapter_expect(false, "real observatory navigation cannot reveal the retained local receipt")
func _x_reopen() -> bool:
	var button := _application.find_child("ReopenObservatoryWindow", true, false) as MenuButton
	# The retained popup can be shown while its normal combat panel is collapsed.
	# Open that actual panel with its existing player control before the menu.
	if not _loop_control_live(button) and bool(_screen.get("_combat_collapsed")):
		var expand_panel := _screen.get("_combat_collapse_button") as Button
		if not await _x_view_click(expand_panel, "view_expand_combat_panel_for_reopen"):
			return false
		await _frames(3)
	if button == null or not await _x_view_click(button, "view_open_reopen_menu"):
		return false
	var popup := button.get_popup()
	var index := -1
	for item in range(popup.item_count):
		if str(popup.get_item_metadata(item)) == _x_receipt_id:
			index = item
	if index < 0:
		return _chapter_expect(false, "actual reopen menu omits the closed local receipt")
	var observed := {"item_id": -1}
	var chosen := func(id: int) -> void: observed["item_id"] = id
	popup.id_pressed.connect(chosen)
	var requested_id := popup.get_item_id(index)
	var metadata := str(popup.get_item_metadata(index))
	_x_view_gesture = true
	await _normal_popup_select_index(popup, index)
	_x_view_gesture = false
	if is_instance_valid(popup) and popup.id_pressed.is_connected(chosen):
		popup.id_pressed.disconnect(chosen)
	await _frames(3)
	_x_keys.append({"purpose": "view_reopen_same_local_receipt", "route": "actual PopupMenu Home/Down/Enter Input.parse_input_event", "menu_metadata": metadata, "requested_item_id": requested_id, "actual_id_pressed": observed["item_id"], "remaining_hidden": _x_record().get("hidden")})
	return _chapter_expect(int(observed["item_id"]) == requested_id and not bool(_x_record().get("hidden", true)), "reopen activates the original real metadata through normal popup keys")
func _x_view_cycle() -> bool:
	_x_focus_interest = true
	if not await _x_reveal() or not await _x_view_click(_x_button("SelectWindow"), "view_select_local_mission") or not _x_identity("selected"):
		return false
	var pin := _x_button("PinWindow")
	if pin == null or (not pin.button_pressed and not await _x_view_click(pin, "view_pin_local_mission")) or not bool(_x_record().get("pinned", false)):
		return _chapter_expect(false, "real Pin protects the selected local mission")
	if not _x_identity("pinned") or not await _x_view_click(_x_button("CloseWindow"), "view_close_local_mission") or not bool(_x_record().get("hidden", false)):
		return false
	if not _x_identity("closed") or not await _x_reopen() or not _x_identity("reopened"):
		return false
	await _x_still("01-real-local-mission-window.png")
	if not await _x_view_click(_x_button("CloseWindow"), "view_return_to_planet"):
		return false
	return _chapter_expect(bool(_x_record().get("hidden", false)), "real Close returns input to the planet before the next public action")

func _x_authority() -> Dictionary:
	var dbg := (_runtime.get("_dbg_by_player") as Dictionary).get(str(_runtime.call("local_player_id"))) as RefCounted
	var track := _runtime.get("_track_core") as RefCounted
	var bytes := var_to_bytes({"assets": _runtime.get("_asset_state"), "facilities": _runtime.get("_facility_state"),
		"clock": _runtime.get("_clock_msec"), "batch": _runtime.get("_batch_number"), "queued": _runtime.get("_queued_by_player"),
		"locks": _runtime.get("_locked_by_player"), "track": track.get("_state"), "local_dbg": dbg.call("core_authority_snapshot")})
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	return {"owner_authority_sha256": hash.finish().hex_encode(), "guard": _flow.call("presentation_authority_guard_snapshot"), "phase": _loop_phase(), "clock": _runtime.get("_clock_msec")}
func _loop_set_speed(name: String, multiplier: int) -> bool:
	if name == "PauseButton" and multiplier == 0 and not await _bf_wait_startup_loader():
		return false
	var ok := await super._loop_set_speed(name, multiplier)
	if not ok or not _x_post_active:
		return ok
	if name == "PauseButton" and multiplier == 0 and not _x_views_done:
		var before := _x_authority()
		if not await _x_view_cycle():
			return false
		var after := _x_authority()
		_x_recovery["paused_views_before"] = before
		_x_recovery["paused_views_after"] = after
		if not _chapter_expect(before == after, "paused view controls preserve authority and RNG"):
			return false
		_x_views_done = true
		await _x_still("02-returned-to-planet.png")
	return true

func _x_restore_and_play() -> bool:
	# Existing parent resumes this Main, confirms one existing Starter target
	# and resolves its real nonempty public batch. Window stays closed throughout.
	_x_post_active = true
	var ok := await _fourth_verify_post_goal_public_step()
	_x_post_active = false
	if not ok or not _x_views_done or _fourth_post_goal_public_step.is_empty() or not _x_identity("after_real_public_batch"):
		_fail("window controls and same-world public action recovery incomplete")
		return false
	_x_focus_interest = false
	# Parent ends with the real End-practice confirmation. Cancel it normally;
	# no retry, chapter restart, new Main or match replacement occurs.
	var cancel := _chapter_coordinator.call("get_result_button", "continue") as Button
	if cancel == null or not await _loop_click(cancel, "normal_experience_cancel_end_practice"):
		_fail("normal Cancel/Continue did not close the End-practice confirmation")
		return false
	await _frames(3)
	if not _chapter_expect(str(_chapter_coordinator.get("_status")) == "completed_continuing", "cancel restores the same completed world") or not await _loop_set_speed("PauseButton", 0):
		_fail("same world did not restore normal pacing after confirmation")
		return false
	_x_recovery["actual_same_world_public_action"] = _fourth_post_goal_public_step
	await _x_still("03-real-post-battle-public-result.png")
	return true

func _x_still(filename: String) -> void:
	if _loop_argument("--loop-small-stills", "false") != "true" or _x_sampling or _x_stills.size() >= 3:
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := _capture_root.path_join(filename)
	if image == null or image.is_empty() or image.save_png(path) != OK:
		_fail("optional real viewport still failed")
		return
	_x_stills.append({"path": path, "sha256": FileAccess.get_sha256(path), "width": image.get_width(), "height": image.get_height(), "sampling_animation_or_fps_evidence": false})
func _finish() -> void:
	if _finished:
		return
	if _chapter_status != "PASS" and _failures.is_empty():
		_fail("required local mission/window/recovery closure incomplete")
	_bf_stop_timing()
	_bf_persist_images()
	_finished = true
	if process_frame.is_connected(_x_on_frame):
		process_frame.disconnect(_x_on_frame)
	for path: String in _x_sources:
		if FileAccess.get_sha256("res://" + path).to_upper() != str(_x_sources[path]):
			_fail("selected source changed: " + path)
	var report := {"schema": "V076NaturalLocalArmyWindowRecoveryV1", "status": "PASS" if _failures.is_empty() else "FAIL",
		"chapter_result_presentation_gate": _bf_result_gate_observation, "candidate_return_selector": _bf_selector_return, "main_scene": _bf_main, "actual_driver_sha256": FileAccess.get_sha256(get_script().resource_path), "full_confirm_frame_timing": _bf_write_timing_report(), "sampled_real_frames": _bf_saved_frames,
		"actual_source_bindings": _x_sources, "actual_default_flags": X_FLAGS, "window": _chapter_visual_size,
		"scope": "one real local paid mission, real window controls, same-world public action",
		"wall_limit_seconds": 600, "phase_limit_seconds": 90, "growth_batch_limit": 12, "nonempty_batch_limit_total": 13,
		"actual_nonempty_batches": _fourth_batch_count, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec,
		"natural_gameplay": true, "fixture_progress": 0, "direct_gameplay_commands": 0, "authority_writes": 0,
		"checks": _chapter_checks, "passed_checks": _chapter_passed_checks, "actual_full_native_completions": _fourth_completions,
		"failed_input_control_diagnostics": _fourth_input_diagnostics, "startup_loader_waits": _bf_startup_loader_waits,
		"native_source_proofs": _fourth_source_evidence, "actual_owner_private_lifecycle": _fourth_lifecycle,
		"private_acknowledgements": _fourth_private_acks, "episode": _x_episode, "view_operations": _x_view_rows,
		"all_normal_pointer_rows": _input_trace, "all_embedded_pointer_rows": _fourth_modal_pointer, "reopen_keyboard_rows": _x_keys,
		"same_world_recovery": _x_recovery, "private_wait_measurements": _fourth_private_waits,
		"automatic_focus_observations": _x_focus_rows, "actual_focus_cue_count": _x_focus_cue_count,
		"focus_rows_omitted": _x_focus_omitted, "protected_manual_popup_cue_count": _x_protected_cue_count,
		"natural_auto_focus_overlap_covered": _x_protected_cue_count > 0,
		"actual_stills": _x_stills, "runtime_faults": _fourth_runtime_faults, "failures": _failures,
		"second_military_goal_executed": false, "os_focus_acceptance": false, "fluency_acceptance": false, "human_fun_proven": false}
	if not bool((report.get("full_confirm_frame_timing") as Dictionary).get("accepted", false)):
		_fail("complete bounded full-confirm timing persistence failed")
	report["auxiliary_storage"] = {"schema": "V076BattleOnDemandBoundedAuxiliaryStorageV1",
		"on_demand_only": true, "each_file_max_bytes": MAX_REPORT_BYTES,
		"maximum_auxiliary_file_count": 64, "auxiliary_file_count": _fourth_auxiliary_file_count,
		"independent_full_timing_file_count": 1 if bool((report.get("full_confirm_frame_timing") as Dictionary).get("accepted", false)) else 0,
		"no_auxiliary_records_dropped": true, "pointer_and_native_records_reconstructable_in_original_order": true}
	report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	report["failures"] = _failures
	var text := JSON.stringify(_json_safe(report)) + "\n"
	# Evidence only: preserve all records through the existing complete-byte,
	# canonical/count/order-verified parent auxiliary writer, never raise the cap.
	for key: String in ["actual_owner_private_lifecycle", "native_source_proofs", "automatic_focus_observations",
		"all_normal_pointer_rows", "all_embedded_pointer_rows", "failed_input_control_diagnostics",
		"actual_full_native_completions", "private_acknowledgements", "private_wait_measurements",
		"view_operations", "startup_loader_waits", "reopen_keyboard_rows", "actual_stills", "runtime_faults"]:
		if text.to_utf8_buffer().size() <= MAX_REPORT_BYTES:
			break
		if not report.get(key) is Array or (report.get(key) as Array).is_empty():
			continue
		var ref := _fourth_write_auxiliary_array(key, report.get(key) as Array)
		if not bool(ref.get("accepted", false)):
			_fail("complete bounded auxiliary persistence failed: %s/%s" % [key, str(ref.get("reason", "unknown"))])
			break
		report[key] = ref
		(report.get("auxiliary_storage") as Dictionary)["auxiliary_file_count"] = _fourth_auxiliary_file_count
		text = JSON.stringify(_json_safe(report)) + "\n"
	report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	report["failures"] = _failures
	text = JSON.stringify(_json_safe(report)) + "\n"
	if text.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		_fail("main exceeds 192KiB; no oversized file written")
	elif not _capture_root.is_empty():
		var path := _capture_root.path_join("manifest.json")
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
			_fail("refusing to overwrite battle manifest")
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("bounded battle manifest write unavailable")
			else:
				output.store_string(text)
				output.flush()
				var write_error := output.get_error()
				output.close()
				var read := FileAccess.open(path, FileAccess.READ)
				if read == null:
					_fail("bounded battle manifest read unavailable")
				else:
					var actual_bytes := read.get_length()
					var actual_text := read.get_as_text()
					read.close()
					if write_error != OK or actual_bytes != text.to_utf8_buffer().size() or actual_bytes > MAX_REPORT_BYTES or actual_text != text or FileAccess.get_sha256(path) != text.sha256_text():
						_fail("complete-byte manifest readback differs")
	print("%s|status=%s|checks=%d|passed=%d|native=%d|finish=%d" % [X_MARKER, "PASS" if _failures.is_empty() else "FAIL", _chapter_checks, _chapter_passed_checks, _fourth_completions.size(), _x_finish_count])
	if is_instance_valid(_application):
		current_scene = null
		_application.queue_free()
		await _frames(4)
	quit(0 if _failures.is_empty() else 1)

# New observer leaf only: all rules and real inherited pointer gestures are unchanged.
# Primitive counters include synchronous game work between rendered frames.
# No diagnostic projection or audit snapshot is built per frame.
var _bf_main := "res://scenes/main.tscn"
var _bf_pixels := false
var _bf_timing_live := false
var _bf_last_post_usec := 0
var _bf_last_pre_usec := 0
var _bf_confirm_usec := 0
var _bf_confirm_return_usec := 0
var _bf_cue_usec := 0
var _bf_finish_usec := 0
var _bf_ended_usec := 0
var _bf_ring: Array[Dictionary] = []
var _bf_prior: Array[Dictionary] = []
var _bf_rows: Array[Dictionary] = []
var _bf_row_omissions := 0
var _bf_interval_count := 0
var _bf_interval_sum_usec := 0
var _bf_interval_max_usec := 0
var _bf_intervals_over_100ms := 0
var _bf_intervals_over_1000ms := 0
var _bf_observer_count := 0
var _bf_observer_total_usec := 0
var _bf_observer_max_usec := 0
var _bf_images: Array[Image] = []
var _bf_image_rows: Array[Dictionary] = []
var _bf_saved_frames: Array[Dictionary] = []
var _bf_last_image_usec := 0
var _bf_image_total_usec := 0
var _bf_image_max_usec := 0

func _chapter_bind_main() -> bool:
	var ok := super._chapter_bind_main()
	if not ok:
		return false
	_x_sources[_bf_main.trim_prefix("res://")] = FileAccess.get_sha256(_bf_main).to_upper()
	_x_sources[get_script().resource_path.trim_prefix("res://")] = FileAccess.get_sha256(get_script().resource_path).to_upper()
	# A return-to-selector rebind is not a second battle timing episode.
	if _bf_ended_usec > 0:
		return true
	if not RenderingServer.frame_pre_draw.is_connected(_bf_on_pre_draw):
		RenderingServer.frame_pre_draw.connect(_bf_on_pre_draw)
	if not RenderingServer.frame_post_draw.is_connected(_bf_on_post_draw):
		RenderingServer.frame_post_draw.connect(_bf_on_post_draw)
	_bf_timing_live = true
	return true

func _loop_click(control: Control, purpose: String, require_pressed: bool = true, card_id: String = "", target: Dictionary = {}, purchase_source: Dictionary = {}, purchase_receipt_start: int = -1) -> bool:
	if purpose == "normal_military_fixed_confirm" and _bf_confirm_usec == 0:
		_bf_confirm_usec = Time.get_ticks_usec()
		_bf_prior = _bf_ring.duplicate(true)
	var ok := await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)
	if purpose == "normal_military_fixed_confirm":
		_bf_confirm_return_usec = Time.get_ticks_usec()
	return ok

func _bf_on_pre_draw() -> void:
	if _bf_timing_live:
		_bf_last_pre_usec = Time.get_ticks_usec()

func _bf_on_post_draw() -> void:
	if not _bf_timing_live:
		return
	var began := Time.get_ticks_usec()
	var interval := began - _bf_last_post_usec if _bf_last_post_usec > 0 else 0
	var row := {"post_usec": began, "prior_post_usec": _bf_last_post_usec,
		"interval_usec": interval, "pre_draw_usec": _bf_last_pre_usec,
		"pre_to_post_usec": maxi(0, began - _bf_last_pre_usec),
		"drawn": Engine.get_frames_drawn(), "process_frame": Engine.get_process_frames(),
		"cue_seen": _bf_cue_usec > 0, "finish_seen": _bf_finish_usec > 0}
	if _bf_confirm_usec == 0:
		_bf_ring.append(row)
		if _bf_ring.size() > 8:
			_bf_ring.pop_front()
	else:
		_bf_interval_count += 1
		_bf_interval_sum_usec += interval
		_bf_interval_max_usec = maxi(_bf_interval_max_usec, interval)
		_bf_intervals_over_100ms += 1 if interval > 100000 else 0
		_bf_intervals_over_1000ms += 1 if interval > 1000000 else 0
		if _bf_rows.size() < 512:
			_bf_rows.append(row)
		else:
			_bf_row_omissions += 1
		if _bf_finish_usec > 0 and began >= _bf_finish_usec + 4000000:
			_bf_stop_timing()
	_bf_last_post_usec = began
	var cost := Time.get_ticks_usec() - began
	_bf_observer_count += 1
	_bf_observer_total_usec += cost
	_bf_observer_max_usec = maxi(_bf_observer_max_usec, cost)

func _bf_stop_timing() -> void:
	_bf_timing_live = false
	if _bf_ended_usec == 0:
		_bf_ended_usec = Time.get_ticks_usec()
	if RenderingServer.frame_pre_draw.is_connected(_bf_on_pre_draw):
		RenderingServer.frame_pre_draw.disconnect(_bf_on_pre_draw)
	if RenderingServer.frame_post_draw.is_connected(_bf_on_post_draw):
		RenderingServer.frame_post_draw.disconnect(_bf_on_post_draw)

func _bf_timing_report() -> Dictionary:
	return {"schema": "V076BattleWholeConfirmationDrawTimingV1", "window": _chapter_visual_size,
		"scope": "before real military confirm pointer through visual finish plus four seconds or normal run finish, whichever comes first",
		"includes_synchronous_work_before_cue": true, "diagnostic_snapshots_per_frame": 0,
		"pixel_readbacks": _bf_image_rows.size(), "no_pixel_baseline": not _bf_pixels,
		"prior_eight_draws": _bf_prior, "retained_draws": _bf_rows,
		"retained_cap": 512, "omitted_draw_rows": _bf_row_omissions,
		"confirm_begin_usec": _bf_confirm_usec, "confirm_return_usec": _bf_confirm_return_usec,
		"cue_usec": _bf_cue_usec, "visual_finish_usec": _bf_finish_usec, "timing_ended_usec": _bf_ended_usec,
		"draw_interval_count": _bf_interval_count, "interval_sum_usec": _bf_interval_sum_usec,
		"max_draw_gap_usec": _bf_interval_max_usec, "gaps_over_100ms": _bf_intervals_over_100ms,
		"gaps_over_1000ms": _bf_intervals_over_1000ms,
		"observer_cpu_count": _bf_observer_count, "observer_total_usec": _bf_observer_total_usec,
		"observer_max_usec": _bf_observer_max_usec, "pixel_readback_total_usec": _bf_image_total_usec,
		"pixel_readback_max_usec": _bf_image_max_usec, "realtime_recording_claimed": false,
		"hidden_root_input_not_OS_focus_acceptance": true}

func _bf_capture_image(now: int) -> void:
	if not _bf_pixels or _bf_images.size() >= 12 or now - _bf_last_image_usec < 90000:
		return
	var began := Time.get_ticks_usec()
	var img := root.get_texture().get_image()
	var cost := Time.get_ticks_usec() - began
	_bf_image_total_usec += cost
	_bf_image_max_usec = maxi(_bf_image_max_usec, cost)
	_bf_last_image_usec = now
	if img == null or img.is_empty():
		_fail("actual battle viewport sample is empty")
		return
	_bf_images.append(img)
	_bf_image_rows.append({"captured_usec": now, "relative_to_cue_usec": now - _bf_cue_usec,
		"relative_to_confirm_usec": now - _bf_confirm_usec, "drawn": Engine.get_frames_drawn(),
		"process_frame": Engine.get_process_frames(), "readback_usec": cost,
		"actual_pixels": true, "pixels_width": img.get_width(), "pixels_height": img.get_height(),
		"no_resampled_or_interpolated_frames": true})

func _bf_persist_images() -> void:
	for index in range(_bf_images.size()):
		var path := _capture_root.path_join("battle-sample-%03d.png" % index)
		var image := _bf_images[index]
		if image.save_png(path) != OK:
			_fail("actual battle sample PNG encoding failed after timing")
			continue
		var row := _bf_image_rows[index].duplicate(true)
		row["path"] = path
		row["sha256"] = FileAccess.get_sha256(path)
		row["encoding_scope"] = "after no-pixel primitive timing has stopped"
		_bf_saved_frames.append(row)
	_bf_images.clear()

# Observe the existing startup overlay's real completion before the original
# Pause gesture. Never hide the overlay, call its completion callback or send
# a pacing/game command. The inherited 600s wall and 90s phase budgets remain.
var _bf_startup_loader_waits: Array[Dictionary] = []
var _bf_startup_loader_deadline_msec := 0

func _bf_wait_startup_loader() -> bool:
	var overlay := _application.get_node_or_null("V075NewGameLoadingOverlay") as Control
	if not is_instance_valid(overlay):
		_fail("battle Main has no original startup loading overlay")
		return false
	if not overlay.is_visible_in_tree():
		return true
	var began := Time.get_ticks_usec()
	if _bf_startup_loader_deadline_msec == 0:
		_bf_startup_loader_deadline_msec = mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	var before := overlay.call("debug_snapshot") as Dictionary if overlay.has_method("debug_snapshot") else {"visible": overlay.visible}
	var frames := 0
	while Time.get_ticks_msec() < _bf_startup_loader_deadline_msec and is_instance_valid(overlay) and overlay.is_visible_in_tree():
		if _loop_phase() == "failed" or str(_runtime.call("phase")) == "failed":
			break
		await process_frame
		frames += 1
	var hidden := is_instance_valid(overlay) and not overlay.is_visible_in_tree()
	var after := overlay.call("debug_snapshot") as Dictionary if is_instance_valid(overlay) and overlay.has_method("debug_snapshot") else {"exists": is_instance_valid(overlay)}
	_bf_startup_loader_waits.append({"scope": "original loading overlay readiness before original Pause; no authority or GUI mutation",
		"started_usec": began, "finished_usec": Time.get_ticks_usec(), "wait_usec": Time.get_ticks_usec() - began,
		"waited_process_frames": frames, "deadline_msec": _bf_startup_loader_deadline_msec, "original_readiness_bound_msec": 30000,
		"shared_wall_deadline_msec": _deadline_msec, "shared_phase_budget_msec": _loop_phase_budget_ms,
		"before": before, "after": after, "became_hidden": hidden,
		"root_size": root.size, "root_content_scale_size": root.content_scale_size,
		"root_visible_rect": _fourth_rect_data(root.get_visible_rect()), "extra_pointer_gestures": 0,
		"forced_hide_or_completion": false, "authority_writes": 0})
	if not hidden:
		_fourth_input_snapshot("battle_original_loader_readiness_failed_before_pause", _visible_button("PauseButton"))
		_fail("battle startup loading overlay stayed visible within original 30-second readiness bound")
	return hidden

# Report persistence happens only after both frame observers have stopped.
# This complete timing artifact and every auxiliary chunk use the same 192KiB
# cap as the main manifest; no authority, receipt, progress or UI writes occur.
func _bf_write_timing_report() -> Dictionary:
	if _capture_root.is_empty():
		return {"accepted": false, "reason": "full_timing_capture_root_empty"}
	var document := _json_safe(_bf_timing_report()) as Dictionary
	document["actual_driver_sha256"] = FileAccess.get_sha256(get_script().resource_path)
	document["main_scene"] = _bf_main
	document["each_file_max_bytes"] = MAX_REPORT_BYTES
	var encoded := JSON.stringify(document) + "\n"
	for key: String in ["retained_draws", "prior_eight_draws"]:
		if encoded.to_utf8_buffer().size() <= MAX_REPORT_BYTES:
			break
		var ref := _fourth_write_auxiliary_array("full_timing_" + key, document.get(key) as Array)
		if not bool(ref.get("accepted", false)):
			return {"accepted": false, "reason": "full_timing_auxiliary_failed", "field": key, "detail": ref}
		document[key] = ref
		encoded = JSON.stringify(document) + "\n"
	var bytes := encoded.to_utf8_buffer().size()
	if bytes > MAX_REPORT_BYTES:
		return {"accepted": false, "reason": "full_timing_exceeds_192KiB"}
	var filename := "full-confirm-frame-timing.json"
	var path := _capture_root.path_join(filename)
	if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
		return {"accepted": false, "reason": "full_timing_path_already_exists"}
	var output := FileAccess.open(path, FileAccess.WRITE)
	if output == null:
		return {"accepted": false, "reason": "full_timing_write_unavailable"}
	output.store_string(encoded)
	output.flush()
	var write_error := output.get_error()
	output.close()
	if write_error != OK:
		return {"accepted": false, "reason": "full_timing_write_failed"}
	var input := FileAccess.open(path, FileAccess.READ)
	if input == null:
		return {"accepted": false, "reason": "full_timing_readback_unavailable"}
	var actual_bytes := input.get_length()
	var actual_text := input.get_as_text()
	input.close()
	var sha := FileAccess.get_sha256(path)
	if actual_bytes != bytes or actual_bytes > MAX_REPORT_BYTES or actual_text != encoded or sha != encoded.sha256_text():
		return {"accepted": false, "reason": "full_timing_complete_byte_readback_mismatch"}
	var parsed: Variant = JSON.parse_string(actual_text)
	if not parsed is Dictionary:
		return {"accepted": false, "reason": "full_timing_stored_document_not_dictionary"}
	var stored := parsed as Dictionary
	if str(stored.get("schema", "")) != "V076BattleWholeConfirmationDrawTimingV1" or str(stored.get("actual_driver_sha256", "")) != str(document.get("actual_driver_sha256", "")):
		return {"accepted": false, "reason": "full_timing_stored_source_binding_mismatch"}
	var summary := stored.duplicate(true)
	summary.erase("retained_draws")
	summary.erase("prior_eight_draws")
	return {"accepted": true, "schema": "V076BattleWholeConfirmationDrawTimingReferenceV1",
		"path": path, "filename": filename, "bytes": bytes, "sha256": sha,
		"canonical_sha256": FourthIdentity.canonical_sha256(stored),
		"canonical_value_domain": "JSON.parse_string(stored UTF8), FourthIdentity.canonical_sha256",
		"actual_driver_sha256": document.get("actual_driver_sha256", ""),
		"complete": true, "complete_byte_readback_equal": true, "each_file_max_bytes": MAX_REPORT_BYTES,
		"large_arrays_retained_only_in_timing_artifact_or_verified_auxiliary_chunks": true,
		"summary": summary}

var _bf_result_gate_observation: Dictionary = {}


func _fourth_wait_for_private_goal() -> bool:
	var accepted := await super._fourth_wait_for_private_goal()
	if not accepted or not _chapter_coordinator.has_method("presentation_gate_snapshot"):
		return accepted
	var initial := _chapter_coordinator.call("presentation_gate_snapshot") as Dictionary
	var started := Time.get_ticks_usec()
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 6000)
	var modal_before_finish := false
	var result_window := _chapter_coordinator.get("_result_window") as Window
	while Time.get_ticks_msec() < deadline and _failures.is_empty() \
		and is_instance_valid(result_window) and not result_window.visible:
		await process_frame
		modal_before_finish = modal_before_finish or (result_window.visible and _x_finish_count == 0)
	var final := _chapter_coordinator.call("presentation_gate_snapshot") as Dictionary
	_bf_result_gate_observation = {
		"initial": initial, "final_at_first_modal": final,
		"wait_usec": Time.get_ticks_usec() - started,
		"modal_before_finish": modal_before_finish,
		"finish_count_at_modal": _x_finish_count,
		"typed_pacing_at_modal": _flow.call("pacing_snapshot"),
		"normal_result_visibility_wait_only": true,
		"no_forced_visibility_or_completion": true,
	}
	return _chapter_expect(
		is_instance_valid(result_window) and result_window.visible and not modal_before_finish \
			and _x_finish_count == 1 and int(final.get("gated_result_count", 0)) == 1 \
			and int(final.get("fallback_count", -1)) == 0 and int(final.get("popup_count", 0)) == 1,
		"real military result modal follows actual animation finish without timeout or duplicate popup"
	)
# Optional final navigation check after the already-proved same-world public
# action. All transitions use actual UI input, and never start a second goal.
var _bf_selector_return: Dictionary = {}

func _bf_return_to_candidate_selector() -> bool:
	const CANDIDATE_MAIN := "res://scenes/candidates/V076CombatFeedbackMain.tscn"
	const CANDIDATE_SURFACE := "res://scripts/ui/v076/v076_combat_feedback_surface_candidate.gd"
	const CANDIDATE_COORDINATOR := "res://scripts/v076/chapter/v076_chapter_combat_result_gate_candidate.gd"
	if not _chapter_expect(_bf_main == CANDIDATE_MAIN, "candidate return check requires the declared feedback Main"):
		return false
	_bf_stop_timing()
	var started := Time.get_ticks_usec()
	var before := _chapter_snapshot()
	var progress := before.get("progress", {}) as Dictionary
	var earned := (progress.get("completed_by_chapter", {}) as Dictionary).get(FOURTH_ID, {}) as Dictionary
	var saved_path := str(before.get("save_path", ""))
	var saved_sha := FileAccess.get_sha256(saved_path)
	var old_main := _application.get_instance_id()
	var old_coordinator := _chapter_coordinator.get_instance_id()
	if not _chapter_expect(progress == _chapter_first_progress and not earned.is_empty() and _fourth_completions.size() == 1 and earned == (_fourth_completions[0] as Dictionary), "normal return begins with exactly the locally earned and saved native fourth completion"):
		return false
	for path: String in [CANDIDATE_MAIN, CANDIDATE_SURFACE, CANDIDATE_COORDINATOR]:
		_x_sources[path.trim_prefix("res://")] = FileAccess.get_sha256(path).to_upper()
	var abort := _chapter_coordinator.call("abort_button") as Button
	if abort == null or not await _loop_click(abort, "normal_battle_feedback_end_practice"):
		_fail("normal End practice button was not delivered")
		return false
	await _frames(3)
	if not _chapter_expect(str(_chapter_coordinator.get("_status")) == "exit_confirmation", "normal End practice opens the real result confirmation"):
		return false
	if not await _chapter_click_result_and_rebind("chapters", "battle_candidate_completed_selector_reloaded"):
		return false
	var after := _chapter_snapshot()
	var restored := after.get("progress", {}) as Dictionary
	var restored_completion := (restored.get("completed_by_chapter", {}) as Dictionary).get(FOURTH_ID, {}) as Dictionary
	var surface_script := (_surface.get_script() as Script).resource_path
	var coordinator_script := (_chapter_coordinator.get_script() as Script).resource_path
	var row := _chapter_find_row(after.get("selector", {}) as Dictionary)
	var after_path := str(after.get("save_path", ""))
	var after_sha := FileAccess.get_sha256(after_path)
	_bf_selector_return = {
		"scope": "real End-practice and result Chapters pointers; fresh candidate selector; no second goal",
		"old_main_instance_id": old_main, "fresh_main_instance_id": _application.get_instance_id(),
		"old_coordinator_instance_id": old_coordinator, "fresh_coordinator_instance_id": _chapter_coordinator.get_instance_id(),
		"scene_file_path": _application.scene_file_path, "surface_script": surface_script,
		"coordinator_script": coordinator_script, "window": _chapter_visual_size,
		"saved_path_before": saved_path, "saved_path_after": after_path,
		"save_sha256_before": saved_sha, "save_sha256_after": after_sha,
		"progress_revision_before": progress.get("revision"), "progress_revision_after": restored.get("revision"),
		"progress_fingerprint_before": progress.get("progress_fingerprint"), "progress_fingerprint_after": restored.get("progress_fingerprint"),
		"earned_completion_sha256": FourthIdentity.canonical_sha256(earned),
		"restored_completion_sha256": FourthIdentity.canonical_sha256(restored_completion),
		"progress_load_count": after.get("progress_load_count"), "selector_completed": row.get("completed", false),
		"exact_saved_progress_restored": restored == progress,
		"source_bindings": {CANDIDATE_MAIN: FileAccess.get_sha256(CANDIDATE_MAIN), CANDIDATE_SURFACE: FileAccess.get_sha256(CANDIDATE_SURFACE), CANDIDATE_COORDINATOR: FileAccess.get_sha256(CANDIDATE_COORDINATOR)},
		"elapsed_usec": Time.get_ticks_usec() - started,
		"new_military_goal_count": 0, "direct_fresh_or_business_calls": 0,
		"frame_timing_not_restarted_for_fresh_Main": not _bf_timing_live,
	}
	return _chapter_expect(
		_application.scene_file_path == CANDIDATE_MAIN and surface_script == CANDIDATE_SURFACE \
		and coordinator_script == CANDIDATE_COORDINATOR and restored == progress \
		and restored_completion == earned and saved_path == after_path and not saved_sha.is_empty() \
		and saved_sha == after_sha and bool(row.get("completed", false)) \
		and int(after.get("progress_load_count", 0)) >= 1 and not _bf_timing_live,
		"fresh chapter selector retains candidate presentation and the exact earned saved progress"
	)
