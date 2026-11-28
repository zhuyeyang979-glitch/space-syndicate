extends "res://tests/v076_natural_combat_animation_capture.gd"

# Formal Main UI component. Existing menu/Start and tested buttons receive
# real mouse events. Region opening is an explicit local UI fixture using a
# current public region, not natural combat or a gameplay/state injection.
var _popup_checks := 0
var _popup_result: Dictionary = {}


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 55000
	_capture_root = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	_no_frame_readback = true
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
		_fail("explicit guarded E evidence root required")
		await _finish()
		return
	if DisplayServer.get_name() == "headless":
		_fail("real-pointer component requires headed or Hidden renderer")
		await _finish()
		return
	var width := int(OS.get_environment("V076_POPUP_TEST_WIDTH"))
	var size := Vector2i(1280, 800) if width == 1280 else Vector2i(1600, 960)
	root.size = size
	root.content_scale_size = size
	_application = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	_flow = _application.get_node_or_null("V075RuntimeComposition")
	_runtime = _flow.get_node_or_null("V075RuntimeOwner") if _flow != null else null
	_surface = _screen.find_child("CombatSurface", true, false) as Control if _screen != null else null
	if _screen == null or _flow == null or _runtime == null or _surface == null:
		_fail("actual Main bindings unavailable")
		await _finish()
		return
	if not await _start_from_normal_menu():
		await _finish()
		return
	if not await _wait_match_started(20000):
		_fail("normal menu and real Start did not produce a match")
		await _finish()
		return
	var skip := _visible_button("CoachSkipAll")
	if skip != null:
		_check(await _click_button(skip, "popup_component_coach_skip"), "visible coach skip receives real pointer")
		await _frames(6)
	var paused := _flow.call(
		"submit_intent",
		_flow.call("issue_intent", "ui.pacing.set", {"multiplier": 0})
	) as Dictionary
	_check(bool(paused.get("accepted", false)), "existing legal pacing pause accepted")
	await _frames(5)
	var snapshot := _screen.get("_snapshot") as Dictionary
	var rows: Array = snapshot.get("region_solar", []) as Array
	if rows.is_empty():
		_fail("actual current public region unavailable")
		await _finish()
		return
	var region_id := str((rows[0] as Dictionary).get("region_id", ""))
	if region_id.is_empty():
		_fail("actual current public region ID unavailable")
		await _finish()
		return
	var before := _popup_authority_bytes()
	_screen.call("_handle_region_selection", region_id, "planet_map")
	await _frames(3)
	var popup := _screen.get("_region_popup") as Control
	var panel := popup.get_node("Center/Panel") as Control
	_check_republished_inspector(region_id, popup)
	_check(popup.is_visible_in_tree(), "existing actual region inspector remains open")
	_check(popup.mouse_filter == Control.MOUSE_FILTER_IGNORE, "popup layout ignores empty-area pointer")
	_check((popup.get_node("Dim") as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE, "dimmer ignores pointer")
	_check((popup.get_node("Center") as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE, "centering layout ignores pointer")
	_check(panel.mouse_filter == Control.MOUSE_FILTER_STOP, "actual inspector panel retains original pointer boundary")
	var commodity := _visible_button("CommodityHandTabButton")
	_check(commodity != null, "actual commodity tab visible")
	if commodity != null:
		_check(not panel.get_global_rect().has_point(commodity.get_global_rect().get_center()), "commodity tab lies outside actual panel")
		_check(await _click_button(commodity, "post_combat_open_commodity_hand_tab"), "commodity tab receives separate-frame real press/release")
		_check(str(_screen.get("_active_hand_category")) == "commodity", "commodity category actually selected")
	_check(popup.is_visible_in_tree(), "tab browsing did not hide the inspector to bypass it")
	var general := _visible_button("GeneralHandTabButton")
	_check(general != null, "actual general tab visible")
	if general != null:
		_check(not panel.get_global_rect().has_point(general.get_global_rect().get_center()), "general tab lies outside actual panel")
		_check(await _click_button(general, "post_combat_return_general_hand_tab"), "general tab receives separate-frame real press/release")
		_check(str(_screen.get("_active_hand_category")) == "general", "general category actually selected")
	_check(popup.is_visible_in_tree(), "both tab clicks occurred with inspector open")
	var pause := _visible_button("PauseButton")
	_check(pause != null, "actual top-bar pause remains visible")
	if pause != null:
		_check(not panel.get_global_rect().has_point(pause.get_global_rect().get_center()), "top-bar pause lies outside actual panel")
		_check(await _click_button(pause, "normal_PauseButton"), "top-bar pause receives real pointer with inspector open")
		_check(int((_screen.get("_pacing_state") as Dictionary).get("effective_multiplier", -1)) == 0, "actual pause remains zero speed")
	_check(popup.is_visible_in_tree(), "pause click occurred with inspector open")
	var close := _visible_button("RegionPopupClose")
	_check(await _click_button(close, "region_inspector_real_close"), "actual inspector close retains real pointer delivery")
	_check(not popup.visible, "actual close handler hides region inspector")
	_screen.call("_refresh_targets")
	_check(not popup.visible, "a subsequent map refresh keeps a closed inspector closed")
	_check(_popup_authority_bytes() == before, "local inspector/tab/close operations change no authority facts")
	_popup_result = {
		"viewport": {"width": size.x, "height": size.y},
		"region_id": region_id,
		"phase": str(_runtime.get("_phase")),
		"final_category": str(_screen.get("_active_hand_category")),
		"popup_visible": popup.visible,
		"panel_rect": _json_safe(panel.get_global_rect()),
	}
	await _finish()


func _check_republished_inspector(region_id: String, popup: Control) -> void:
	var published: Dictionary = _flow.call("region_popup", region_id)
	var body := popup.find_child("RegionPopupBody", true, false) as RichTextLabel
	var close := popup.find_child("RegionPopupClose", true, false) as Button
	var expected := body.text
	var stale := published.duplicate(true)
	stale.erase("dto_fingerprint")
	stale.sunlit = not bool(published.sunlit)
	stale.solar_efficiency_multiplier_bps = 20000 if stale.sunlit else 10000
	var wire := preload("res://scripts/semantic/semantic_wire_v1.gd")
	stale = wire.sealed_copy(stale, "dto_fingerprint")
	# Only the inspector is painted with the older public presentation fixture.
	_screen.call("_set_public_region_copy", stale)
	_check(body.text != expected, "older displayed light differs from the current map row")
	close.grab_focus()
	var count := int((_screen.get("_interaction_counts") as Dictionary).get("region_popup", 0))
	_screen.call("_refresh_targets")
	_check(body.text == expected, "open inspector updates its light and multiplier in the same region")
	_check(popup.is_visible_in_tree() and close.has_focus(), "passive region refresh preserves focus and visibility")
	_check(count == int((_screen.get("_interaction_counts") as Dictionary).get("region_popup", 0)), "passive refresh does not count a second opening")
	body.text = "Other open action"
	_screen.call("_refresh_targets")
	_check(body.text == "Other open action", "shared panel keeps another action's body")
	_screen.call("_set_public_region_copy", published)


func _popup_authority_bytes() -> PackedByteArray:
	var dbg := {}
	for actor in (_runtime.get("_dbg_by_player") as Dictionary).keys():
		dbg[actor] = ((_runtime.get("_dbg_by_player") as Dictionary)[actor] as RefCounted).call("core_authority_snapshot")
	var track := _runtime.get("_track_core") as RefCounted
	return var_to_bytes({
		"map": _runtime.get("_map_genesis_receipt"),
		"sun": _runtime.get("_current_sun_direction"),
		"asset": _runtime.get("_asset_state"), "facility": _runtime.get("_facility_state"),
		"solar": _runtime.get("_solar_state"), "region_sunlit": _runtime.get("_region_sunlit"),
		"batch": _runtime.get("_batch_number"), "queued": _runtime.get("_queued_by_player"),
		"locks": _runtime.get("_locked_by_player"), "track": track.get("_state"), "dbg": dbg,
	})


func _check(ok: bool, label: String) -> void:
	_popup_checks += 1
	if not ok:
		_fail(label)


func _save_still(_name: String) -> void:
	# Preserve normal-menu path without pixel readback or large output.
	await process_frame


func _finish() -> void:
	if _finished:
		return
	_finished = true
	var report := {
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"scope": "actual_Main_region_inspector_real_pointer_component",
		"checks": _popup_checks, "failures": _failures,
		"result": _popup_result, "input_trace": _input_trace,
		"natural_gameplay": false, "natural_combat": false,
		"animation_fluidity_proven": false, "pixel_readback_count": 0,
		"authority_input_bypass": false,
		"region_open_is_explicit_UI_fixture": true,
	}
	if not _capture_root.is_empty() and DirAccess.make_dir_recursive_absolute(_capture_root) in [OK, ERR_ALREADY_EXISTS]:
		var file := FileAccess.open(_capture_root.path_join("region-popup-pointer-boundary-report.json"), FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t"))
	if is_instance_valid(_application):
		_application.queue_free()
		await _frames(2)
	print("V076_REGION_POPUP_POINTER|%s" % JSON.stringify(report))
	quit(0 if _failures.is_empty() else 1)
