extends "res://tests/v076_natural_first_chapter_capture.gd"

## Production Main pointer QA for the reversible planet-first presentation.
## This harness never calls layout/focus mutation APIs, injects gameplay state,
## grants cards/assets/progress, or submits gameplay commands directly.
## Hidden viewport screenshots are static samples, not realtime motion evidence.

const PLANET_FIRST_EVIDENCE := "PRODUCTION_MAIN_PLANET_FIRST_NORMAL_POINTER_AUTOMATION"
const PfReadableDetail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")
const ORIGINAL_RAIL_PATH := "RootMargin/Shell/TrackPanel/TrackMargin/TrackRows/TrackScroll/TrackRail"
const SUPPLY_SCROLL_PATH := "RootMargin/Shell/TrackPanel/TrackMargin/TrackRows/TrackScroll"
const CORE_PATHS := {
	"header": "RootMargin/Shell/Header",
	"supply": "RootMargin/Shell/TrackPanel",
	"planet": "RootMargin/Shell/TableArea/PlanetBoard",
	"target": "RootMargin/Shell/TargetPanel",
	"hand": "RootMargin/Shell/DockPanel",
}
var _pf_layout: Node
var _pf_supply: Node
var _pf_focus: Node
var _pf_map: Control
var _pf_rail: BoxContainer
var _pf_scroll: ScrollContainer
var _pf_observations: Array[Dictionary] = []
var _pf_original_geometry: Dictionary = {}
var _pf_original_camera: Dictionary = {}
var _pf_original_supply: Dictionary = {}
var _pf_paused_authority_sha := ""
var _pf_paused_receipts := -1
var _pf_paused_resolutions := -1
var _pf_layout_completed := false
var _pf_goal_completed := false
var _pf_result_restored := false
var _pf_goal_layout: Node
var _pf_original_goal: Dictionary = {}
var _pf_original_focus_links: Array = []
var _pf_original_fonts: Array[Dictionary] = []
var _pf_usability_evidence: Array[Dictionary] = []
var _pf_readability_checks := 0
var _pf_readability_passed := 0
var _pf_detail_wheel_summary: Dictionary = {}


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + clampi(int(_loop_argument("--loop-wall-seconds", "600")), 120, 1200) * 1000
	_loop_phase_budget_ms = clampi(int(_loop_argument("--loop-phase-seconds", "180")), 30, 300) * 1000
	_loop_mode = "one_batch"
	_loop_strategy = "economy"
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
	var requested_size := _loop_argument("--loop-window", "1600x960")
	if requested_size == "1280x800":
		_chapter_visual_size = Vector2i(1280, 800)
	elif requested_size != "1600x960":
		_fail("planet-first supports only real 1280x800 and 1600x960 viewports")
		await _finish()
		return
	_capture_root = OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if _capture_root.is_empty():
		_capture_root = OS.get_environment("V076_LOOP_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if _capture_root.is_empty():
		_capture_root = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
		_fail("planet-first requires an explicit guarded E evidence destination")
		_capture_root = ""
		await _finish()
		return
	if DisplayServer.get_name() == "headless":
		_fail("planet-first pointer validation requires a headed Hidden Main")
		await _finish()
		return
	if FileAccess.file_exists(_capture_root.path_join("manifest.json")):
		_fail("refusing to overwrite a prior planet-first manifest")
		_capture_root = ""
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("planet-first evidence directory is unavailable")
		await _finish()
		return
	root.size = _chapter_visual_size
	root.content_scale_size = _chapter_visual_size
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("formal Main scene failed to load")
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
	if not await _chapter_start_selected() or not _pf_bind_production_surfaces():
		await _finish()
		return
	await _frames(8)
	if not await _pf_verify_reversible_layout():
		await _finish()
		return
	_pf_layout_completed = true
	# Keep the candidate ON for the real inherited card -> legal target ->
	# confirmation -> zero-asset Starter queue -> Lock -> complete batch.
	if not await _chapter_drive_goal(1):
		await _finish()
		return
	_pf_goal_completed = true
	_chapter_first_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	if not _chapter_check_saved_progress("planet_first_goal_saved"):
		await _finish()
		return
	if not await _chapter_click_result_and_rebind("chapters", "planet_first_result_selector_reloaded"):
		await _finish()
		return
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var view: Dictionary = selector.call("public_view_snapshot")
	var row := _chapter_find_row(view)
	if not _chapter_expect(bool(row.get("completed", false)) and bool(row.get("unlocked", false)), "candidate goal is actually saved and visible after fresh normal Main return"):
		await _finish()
		return
	var close := selector.find_child("ChapterCloseButton", true, false) as Button
	if close == null or not await _loop_click(close, "planet_first_selector_close_to_root"):
		_fail("candidate result return did not restore the normal root menu")
		await _finish()
		return
	await _frames(4)
	var lobby := _chapter_visible_lobby()
	var new_run := lobby.call("get_action_button", "new_run") as Button if lobby != null else null
	_pf_result_restored = _chapter_expect(new_run != null and _loop_control_live(new_run) and not new_run.disabled, "free New Run remains accessible after the candidate goal and normal result return")
	_chapter_final_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	if _failures.is_empty():
		_chapter_status = "PASS"
	await _finish()


func _pf_bind_production_surfaces() -> bool:
	_pf_layout = _screen.get_node_or_null("PlanetFirstLayout")
	_pf_supply = _screen.get_node_or_null("VerticalSupplyLayout")
	_pf_focus = _screen.get_node_or_null("PlanetFocusZoom")
	var board := _screen.get_node_or_null(CORE_PATHS["planet"]) as Control
	_pf_map = board.call("get_embedded_map_view") as Control if board != null and board.has_method("get_embedded_map_view") else null
	_pf_rail = _screen.get_node_or_null(ORIGINAL_RAIL_PATH) as BoxContainer
	_pf_scroll = _screen.get_node_or_null(SUPPLY_SCROLL_PATH) as ScrollContainer
	if not _chapter_expect(_pf_layout != null and _pf_supply != null and _pf_focus != null and _pf_map != null and _pf_rail != null and _pf_scroll != null, "formal Main owns the actual layout, source rail and the original embedded MapView"):
		return false
	for spec in [{"node": _pf_layout, "methods": ["candidate_enabled", "layout_snapshot", "get_planet_rect"]}, {"node": _pf_supply, "methods": ["layout_snapshot"]}, {"node": _pf_focus, "methods": ["focus_snapshot"]}]:
		for method in spec["methods"]:
			if not _chapter_expect((spec["node"] as Node).has_method(str(method)), "bound production presentation exposes observation API: " + str(method)):
				return false
	return _chapter_expect(not bool(_pf_layout.call("candidate_enabled")), "candidate starts OFF and preserves the original playable layout")


func _pf_verify_reversible_layout() -> bool:
	_pf_original_focus_links = _pf_toolbar_focus_edges(false)
	_pf_original_geometry = _pf_geometry()
	_pf_original_camera = _pf_camera_contract()
	_pf_original_supply = _pf_supply_identity()
	if not _chapter_expect((_pf_original_supply.get("rows", []) as Array).size() == 10, "the original authorized local supply has exactly ten physical visible slots"):
		return false
	_pf_paused_authority_sha = _pf_authority_sha()
	_pf_paused_receipts = _loop_receipts.size()
	_pf_paused_resolutions = _loop_resolutions.size()
	if not _pf_capture_original_readability():
		return false
	_pf_record("original_paused")
	await _pf_save_still("01-original")
	if not await _pf_toggle_candidate(true, "planet_first_header_enable"):
		return false
	var candidate := _pf_layout.call("layout_snapshot") as Dictionary
	var original_rect := _pf_original_geometry.get("planet", Rect2()) as Rect2
	var candidate_rect := _pf_layout.call("get_planet_rect") as Rect2
	if not _chapter_expect(candidate_rect.has_area() and candidate_rect.get_area() >= original_rect.get_area() * 1.20, "candidate enlarges the real central PlanetBoard area by at least twenty percent"):
		return false
	if not _chapter_expect(bool(candidate.get("core_controls_in_bounds", false)), "candidate header, supply, target and hand rectangles stay inside the actual viewport"):
		return false
	if not _chapter_expect(_pf_supply_identity() == _pf_original_supply and _pf_rail.vertical and _pf_rail.has_meta("v076_vertical_supply_layout"), "vertical candidate reuses all ten existing supply controls with the same local slot order and exact projected payload bytes"):
		return false
	var supply_view := _pf_supply.call("layout_snapshot") as Dictionary
	var supply_rect := candidate.get("supply_rect", Rect2()) as Rect2
	if not _chapter_expect(candidate.has("supply_rect") and supply_rect.has_area() and supply_rect.end.x <= candidate_rect.position.x + 1.0, "actual vertical supply stays left of the planet without horizontal overlap beyond one pixel"):
		return false
	var candidate_hand := candidate.get("hand_rect", Rect2()) as Rect2
	var candidate_target := candidate.get("target_rect", Rect2()) as Rect2
	if not _chapter_expect(not supply_rect.intersects(candidate_hand) and not supply_rect.intersects(candidate_target), "vertical supply leaves both actual bottom controls unobstructed"):
		return false
	if not _chapter_expect(float(supply_view.get("card_width_overflow", INF)) <= 1.0, "actual source supply cards fit their column with at most one pixel of width overflow"):
		return false
	if not _chapter_expect(bool(supply_view.get("active", false)) and str(supply_view.get("fault", "")) == "" and int(supply_view.get("card_clone_count", -1)) == 0 and int(supply_view.get("purchase_signal_rebindings", -1)) == 0, "vertical orientation is active without cloned cards or rebound purchase signals"):
		return false
	_pf_record("candidate_default")
	await _pf_save_still("02-planet-first")
	if not await _pf_verify_candidate_readability():
		return false
	if not await _pf_verify_information_panels():
		return false
	var scroll_before := _pf_scroll.scroll_vertical
	var zoom_before := float((_pf_map.call("get_projection_debug_snapshot") as Dictionary).get("target_view_zoom", -1.0))
	for index in range(3):
		if not await _pf_wheel(_pf_scroll, MOUSE_BUTTON_WHEEL_DOWN, "planet_first_supply_scroll_%d" % index, false):
			return false
	if not _chapter_expect(_pf_scroll.scroll_vertical > scroll_before and not bool((_pf_focus.call("focus_snapshot") as Dictionary).get("active", true)) and is_equal_approx(float((_pf_map.call("get_projection_debug_snapshot") as Dictionary).get("target_view_zoom", -2.0)), zoom_before), "wheel over the actual supply scrolls cards without zooming or focusing the planet"):
		return false
	if not _chapter_expect(_pf_supply_identity() == _pf_original_supply, "supply scrolling preserves payloads, ten local slots and original source instances"):
		return false
	if not await _pf_zoom_to_limit():
		return false
	var camera_before := _pf_camera_contract()
	var candidate_before_focus := _pf_geometry()
	# Reopen one previously verified own-card detail by normal RIGHT input.
	# The existing map wheel sequence, never a focus/layout call, must retire it.
	var focus_detail_source := _pf_visible_hand_card()
	if focus_detail_source == null:
		_fail("actual own-hand card is unavailable before normal wheel focus")
		return false
	var focus_detail_face := focus_detail_source.call("card_face") as Control
	if not await _pf_right_click(focus_detail_face, "own_hand_focus"):
		return false
	await _frames(4)
	var focus_detail_panel := PfReadableDetail.active_for(focus_detail_source)
	if focus_detail_panel == null or not focus_detail_panel.is_visible_in_tree():
		_fail("real own-hand RIGHT did not open a visible detail before map focus")
		return false
	_pf_usability_evidence.append({"stage": "own_hand_detail_before_real_focus", "panel_rect": _pf_rect4(focus_detail_panel.get_global_rect()), "opened_by_real_right": true})
	for index in range(3):
		if not await _pf_wheel(_pf_map, MOUSE_BUTTON_WHEEL_UP, "planet_first_map_extra_to_focus_%d" % index, true):
			return false
	await _frames(6)
	if not _chapter_expect(bool((_pf_focus.call("focus_snapshot") as Dictionary).get("active", false)), "three genuine extra map wheel gestures beyond its original maximum enter focus"):
		return false
	var focus_rect := _pf_layout.call("get_planet_rect") as Rect2
	if not _chapter_expect(focus_rect.size.x >= float(root.size.x) * 0.95 and focus_rect.size.y >= float(root.size.y) * 0.90 and root.get_visible_rect().encloses(focus_rect), "focus uses the original MapView in a bounded nearly-full viewport planet rectangle"):
		return false
	var focus_detail_closed: bool = PfReadableDetail.active_for(focus_detail_source) == null and not is_instance_valid(focus_detail_panel)
	_pf_usability_evidence.append({"stage": "own_hand_detail_after_real_focus", "closed_and_released": focus_detail_closed})
	if not _pf_expect_readability(focus_detail_closed, "normal map wheel focus closes and releases the genuinely opened own-hand card detail"):
		return false
	var focused_goal := _pf_goal_layout.call("layout_snapshot") as Dictionary
	if not _pf_expect_readability(not bool(focused_goal.get("content_visible", true)) and not bool(focused_goal.get("toggle_visible", true)) and not bool(focused_goal.get("detail_visible", true)), "actual planet focus hides the chapter chip and full goal content"):
		return false
	_pf_record("focused_by_map_wheel")
	await _pf_save_still("03-planet-focus")
	await _pf_escape()
	await _frames(8)
	if not _chapter_expect(not bool((_pf_focus.call("focus_snapshot") as Dictionary).get("active", true)) and _pf_camera_contract() == camera_before and _pf_geometry_approximately_equal(_pf_geometry(), candidate_before_focus), "real Esc restores pre-focus camera, selections and table geometry"):
		return false
	for index in range(3):
		if not await _pf_wheel(_pf_map, MOUSE_BUTTON_WHEEL_UP, "planet_first_map_reenter_%d" % index, true):
			return false
	await _frames(6)
	var return_button := _screen.find_child("PlanetFocusReturnButton", true, false) as Button
	if not _chapter_expect(bool((_pf_focus.call("focus_snapshot") as Dictionary).get("active", false)) and return_button != null and _loop_control_live(return_button), "second focus entry offers an actually visible and clickable return button"):
		return false
	if not await _loop_click(return_button, "planet_first_visible_focus_return"):
		_fail("visible focus return did not receive one genuine pointer press and release")
		return false
	await _frames(8)
	if not _chapter_expect(not bool((_pf_focus.call("focus_snapshot") as Dictionary).get("active", true)) and _pf_camera_contract() == camera_before and _pf_geometry_approximately_equal(_pf_geometry(), candidate_before_focus), "the visible return button restores the same camera and original candidate table"):
		return false
	if not await _pf_restore_original_zoom_by_wheel():
		return false
	_pf_record("original_zoom_restored_before_off")
	if not await _pf_toggle_candidate(false, "planet_first_header_disable"):
		return false
	if not _chapter_expect(_pf_geometry_approximately_equal(_pf_geometry(), _pf_original_geometry), "candidate OFF restores the original core rectangles within one pixel"):
		return false
	if not _chapter_expect(_screen.get_node_or_null(ORIGINAL_RAIL_PATH) == _pf_rail and not _pf_rail.vertical and _pf_supply_identity() == _pf_original_supply, "candidate OFF restores the original rail path, horizontal orientation and same ten instances/payloads"):
		return false
	if not _chapter_expect(not bool((_pf_supply.call("layout_snapshot") as Dictionary).get("active", true)) and not bool((_pf_focus.call("focus_snapshot") as Dictionary).get("active", true)), "OFF disables vertical and focus adapters"):
		return false
	if not _pf_verify_readability_restored():
		return false
	_pf_record("restored_original")
	if not await _pf_toggle_candidate(true, "planet_first_header_enable_for_toolbar_return"):
		return false
	if not await _pf_check_toolbar_return():
		return false
	if not await _pf_toggle_candidate(true, "planet_first_header_enable_for_real_action"):
		return false
	if not _chapter_expect(_pf_authority_sha() == _pf_paused_authority_sha and _loop_receipts.size() == _pf_paused_receipts and _loop_resolutions.size() == _pf_paused_resolutions and _loop_phase() == "submission", "all paused layout, popout, scroll, zoom and return gestures preserve exact authoritative state and accepted/resolved event counts"):
		return false
	_pf_record("candidate_ready_for_legal_starter")
	return true


func _pf_compact_goal_facts() -> Dictionary:
	var view := _pf_goal_layout.call("layout_snapshot") as Dictionary
	var facts := {}
	for key in ["candidate_enabled", "compact_goal_default", "compact_goal_enabled", "expanded", "focus_enabled", "hud_visible", "content_visible", "toggle_visible", "detail_visible", "original_hud_restored", "hud_style_matches_original", "goal_instance_id", "abort_instance_id", "goal_parent_restored", "abort_parent_restored"]:
		facts[key] = view[key]
	return facts


func _pf_check_view_copy(button: Button, planet_view_active: bool, stage: String) -> bool:
	var locale := TranslationServer.get_locale().get_slice("_", 0)
	var english := locale == "en"
	var title := ("Table View" if english else "桌面视图") if planet_view_active else ("Planet View" if english else "星球视图")
	var tooltip := ("Return to the table view and horizontal supply row." if english else "返回桌面视图，恢复横向供给轨。") if planet_view_active else ("Enlarge the planet and use panels to view table details." if english else "放大星球，使用浮窗查看桌面信息。")
	var available := button.size.x - button.get_theme_stylebox("normal").get_minimum_size().x
	var width := button.get_theme_font("font").get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
	var geometry_ok := root.get_visible_rect().encloses(button.get_global_rect()) and width <= available + 0.5
	_pf_usability_evidence.append({"stage": stage, "locale": locale, "path": str(button.get_path()), "planet_view": planet_view_active, "text": button.text, "tooltip": button.tooltip_text, "text_px": width, "available_px": available})
	return _chapter_expect(locale in ["en", "zh"] and button.text == title and button.tooltip_text == tooltip and geometry_ok, "localized view control and state-specific hint fit the visible viewport: " + stage)


func _pf_check_panel_copy(panel: String, button: Button, frame: Control, close: Button) -> bool:
	var locale := TranslationServer.get_locale().get_slice("_", 0)
	var title := frame.get_node_or_null("Header/PanelTitle") as Label
	if title == null or close == null:
		_fail("floating panel title or close control missing: " + panel)
		return false
	var english := locale == "en"
	var names := {"roster": ["玩家", "Players"], "feed": ["行动记录", "Action History"], "public": ["公开排列", "Public Queue"], "combat": ["战斗与技能", "Combat & Skills"]}
	var tips := {"roster": "Show or hide the players panel.", "feed": "Show or hide the action history panel.", "public": "Show or hide the public queue panel.", "combat": "Show or hide the combat and skills panel."}
	var name_wanted: String = names[panel][1 if english else 0]
	var tip_wanted: String = tips[panel] if english else "打开或收起%s面板。" % names[panel][0]
	_pf_usability_evidence.append({"stage": "panel_copy", "locale": locale, "panel": panel, "toggle": button.text, "tooltip": button.tooltip_text, "title": title.text, "close": close.text, "close_tooltip": close.tooltip_text})
	return _chapter_expect(locale in ["en", "zh"] and title.is_visible_in_tree() and _loop_control_live(close) and button.text == name_wanted and title.text == name_wanted and button.tooltip_text == tip_wanted and close.text == ("Collapse" if english else "收起") and close.tooltip_text == ("Close this panel." if english else "收起此面板。"), "actual dock toggle, panel title and close control present their localized text: " + panel)


func _pf_supply_focus_targets() -> Array[Control]:
	var targets: Array[Control] = []
	var rail := _screen.find_child("TrackRail", true, false) as Control
	if not is_instance_valid(rail) or not rail.is_visible_in_tree():
		return targets
	for child in rail.get_children():
		var card := child as V074TrackCardButton
		if is_instance_valid(card) and card.is_visible_in_tree() and not card.is_queued_for_deletion() and card.focus_mode == Control.FOCUS_ALL:
			targets.append(card)
	return targets


func _pf_send_tab(reverse: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_TAB
	event.physical_keycode = KEY_TAB
	event.shift_pressed = reverse
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate() as InputEventKey
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame


func _pf_walk_supply_tabs(offers: Array[Control]) -> bool:
	var bottom: Button
	for name: String in ["%LockButton", "%FinishMaintenanceButton", "%CommodityHandTabButton", "%GeneralHandTabButton"]:
		var candidate := _screen.get_node_or_null(name) as Button
		if is_instance_valid(candidate) and candidate.is_visible_in_tree() and not candidate.disabled and candidate.focus_mode == Control.FOCUS_ALL:
			bottom = candidate
			break
	var menu := _screen.get_node_or_null("%CommercialMenuButton") as Button
	if not _chapter_expect(is_instance_valid(bottom) and _loop_control_live(menu), "live table command and header menu bound the supply section"):
		return false
	var seen: Dictionary = {}
	while root.gui_get_focus_owner() != bottom:
		var owner := root.gui_get_focus_owner()
		var owner_id := owner.get_instance_id() if is_instance_valid(owner) else 0
		if seen.has(owner_id) or seen.size() >= 200:
			return _chapter_expect(false, "Tab did not reach the active table command")
		seen[owner_id] = true
		await _pf_send_tab(false)
	var order: Array[Control] = [bottom]
	order.append_array(offers)
	order.append(menu)
	var trace: Array = []
	for reverse in [false, true]:
		var targets := order.duplicate()
		if reverse:
			targets.reverse()
		for i in range(1, targets.size()):
			var expected := targets[i] as Control
			await _pf_send_tab(reverse)
			if not _chapter_expect(is_instance_valid(expected) and expected.is_visible_in_tree() and root.gui_get_focus_owner() == expected, "actual Tab reaches "+str(expected.name)+" in the active layout"):
				return false
			trace.append({"reverse":reverse, "path":str(expected.get_path())})
	_pf_usability_evidence.append({"stage":"real_table_supply_menu_tabs", "physical_targets":trace})
	return true


func _pf_toolbar_focus_edges(require_links: bool) -> Array:
	var order: Array[Control] = [_screen.get_node_or_null("%PlanetFirstLayoutButton") as Button]
	for name in ["RosterPanelToggle", "FeedPanelToggle", "PublicPanelToggle", "CombatPanelToggle", "RestoreOriginalLayoutButton"]:
		order.append(_pf_layout.get_node_or_null("InformationPanelDock/" + name) as Button)
	order.append(_screen.get_node_or_null("%GeneralHandTabButton") as Button)
	var edges := []
	for i in range(order.size() - 1):
		var first := order[i]
		var second := order[i + 1]
		if first == null or second == null:
			return []
		if require_links and (first.find_next_valid_focus() != second or second.find_prev_valid_focus() != first):
			return []
		edges.append([str(first.focus_next), str(second.focus_previous)])
	return edges


func _pf_check_toolbar_return() -> bool:
	var button := _pf_layout.get_node_or_null("InformationPanelDock/RestoreOriginalLayoutButton") as Button
	var header := _screen.get_node_or_null("%PlanetFirstLayoutButton") as Button
	if button == null or header == null or not _loop_control_live(button):
		_fail("the secondary toolbar return is unavailable")
		return false
	var active_links := _pf_toolbar_focus_edges(true)
	if not _chapter_expect(active_links.size() == 6 and _pf_original_focus_links.size() == 6, "visible toolbar and the first hand tab have six reciprocal native focus links"):
		return false
	if not _pf_check_view_copy(button, true, "toolbar_return"):
		return false
	var offers := _pf_supply_focus_targets()
	if not _chapter_expect(not offers.is_empty(), "ordinary visible supply has focusable current cards"):
		return false
	if not await _pf_walk_supply_tabs(offers):
		return false
	var focus_record := {"button_down_owned_focus": false}
	button.button_down.connect(func() -> void: focus_record["button_down_owned_focus"] = button.has_focus(), CONNECT_ONE_SHOT)
	if not await _loop_click(button, "planet_first_toolbar_return"):
		_fail("the floating panel toolbar return did not receive a normal press and release")
		return false
	await _frames(10)
	focus_record["stage"] = "toolbar_return_focus"
	focus_record["focused_header"] = header.has_focus()
	focus_record["return_hidden"] = not button.is_visible_in_tree()
	focus_record["original_links"] = _pf_original_focus_links
	focus_record["active_links"] = active_links
	focus_record["restored_links"] = _pf_toolbar_focus_edges(false)
	_pf_usability_evidence.append(focus_record)
	if not _chapter_expect(focus_record["original_links"] == focus_record["restored_links"] and focus_record["button_down_owned_focus"] == true and header.has_focus() and header.is_visible_in_tree() and not button.is_visible_in_tree() and not bool(_pf_layout.call("candidate_enabled")), "activated toolbar return restores table view and focus to its visible Header switch"):
		return false
	return _pf_check_view_copy(header, false, "header_after_toolbar_return")


func _pf_toggle_candidate(expected: bool, purpose: String) -> bool:
	var button := _screen.get_node_or_null("%PlanetFirstLayoutButton") as Button
	if button == null:
		button = _screen.find_child("PlanetFirstLayoutButton", true, false) as Button
	if not _chapter_expect(button != null and _loop_control_live(button), "layout switch is a real visible Header button: " + purpose):
		return false
	if not _pf_check_view_copy(button, not expected, "header_before"):
		return false
	if not await _loop_click(button, purpose):
		_fail("Header layout toggle did not accept normal pointer release: " + purpose)
		return false
	await _frames(10)
	if not _pf_check_view_copy(button, expected, "header_after"):
		return false
	return _chapter_expect(bool(_pf_layout.call("candidate_enabled")) == expected, "actual Header gesture changes the candidate state: " + purpose)


func _pf_verify_information_panels() -> bool:
	for panel in ["roster", "feed", "combat", "public"]:
		var button := _pf_layout.find_child(str(panel).capitalize() + "PanelToggle", true, false) as Button
		var frame := _pf_layout.find_child(str(panel).capitalize() + "FloatingFrame", true, false) as Control
		if not _chapter_expect(button != null and frame != null and _loop_control_live(button), "candidate has a real dock toggle for " + str(panel)):
			return false
		# Combat starts expanded; explicitly fold it before testing a reopen.
		if bool(((_pf_layout.call("layout_snapshot") as Dictionary).get("opened_panels", {}) as Dictionary).get(panel, false)):
			if not await _loop_click(button, "planet_first_initial_fold_" + str(panel)):
				_fail("initial panel fold did not receive a pointer gesture")
				return false
			await _frames(5)
		if not await _loop_click(button, "planet_first_open_" + str(panel)):
			_fail("information panel open did not receive a pointer gesture")
			return false
		await _frames(6)
		var hand := _screen.get_node_or_null(CORE_PATHS["hand"]) as Control
		var target := _screen.get_node_or_null(CORE_PATHS["target"]) as Control
		if not _chapter_expect(frame.is_visible_in_tree() and root.get_visible_rect().encloses(frame.get_global_rect()) and not frame.get_global_rect().intersects(hand.get_global_rect()) and not frame.get_global_rect().intersects(target.get_global_rect()), "opened " + str(panel) + " is bounded and leaves legal hand/target controls exposed"):
			return false
		var close := frame.get_node_or_null("Header/DockWindowButton") as Button
		if not _pf_check_panel_copy(str(panel), button, frame, close):
			return false
		if close == null or not await _loop_click(close, "planet_first_dock_" + str(panel)):
			_fail("floating window dock action is not actually clickable: " + str(panel))
			return false
		await _frames(6)
		if not _chapter_expect(not frame.is_visible_in_tree(), "real window dock action hides " + str(panel)):
			return false
		if not await _loop_click(button, "planet_first_reopen_" + str(panel)):
			_fail("floating window reopen did not receive a pointer gesture")
			return false
		await _frames(6)
		if not _chapter_expect(frame.is_visible_in_tree(), "dock toggle reopens the same real " + str(panel) + " content"):
			return false
		# Leave the map free for wheel QA using an actual final fold.
		if not await _loop_click(button, "planet_first_final_fold_" + str(panel)):
			_fail("final panel fold did not receive a pointer gesture")
			return false
		await _frames(5)
	_pf_record("information_panels_open_dock_reopen_fold")
	return true


func _pf_wheel(control: Control, button_index: int, purpose: String, require_direct_gui: bool) -> bool:
	if not is_instance_valid(control) or not control.is_visible_in_tree() or not control.get_global_rect().has_area():
		_fail("wheel target is unavailable: " + purpose)
		return false
	var point := control.get_global_rect().get_center()
	if not root.get_visible_rect().has_point(point):
		_fail("wheel target center is outside the viewport: " + purpose)
		return false
	_push_mouse_motion(point, Vector2.ZERO)
	await process_frame
	var hovered := root.gui_get_hovered_control()
	var routed := hovered != null and (hovered == control or control.is_ancestor_of(hovered))
	if not routed:
		_input_trace.append({"purpose": purpose, "route": "normal_Input.parse_input_event wheel", "point": point, "hovered_path": str(hovered.get_path()) if hovered != null else "", "target_path": str(control.get_path()), "ok": false})
		_fail("another real surface obstructs the wheel target: " + purpose)
		return false
	var observed := {"gui_wheel": 0}
	var on_gui := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == button_index:
			observed["gui_wheel"] = int(observed["gui_wheel"]) + 1
	control.gui_input.connect(on_gui)
	var wheel := InputEventMouseButton.new()
	wheel.position = point
	wheel.global_position = point
	wheel.button_index = button_index
	wheel.factor = 1.0
	wheel.pressed = true
	Input.parse_input_event(wheel)
	await process_frame
	wheel = wheel.duplicate() as InputEventMouseButton
	wheel.pressed = false
	Input.parse_input_event(wheel)
	await process_frame
	control.gui_input.disconnect(on_gui)
	var ok := not require_direct_gui or int(observed["gui_wheel"]) == 1
	if purpose.begins_with("planet_first_detail_"):
		var row := {"purpose": purpose, "point": point, "gui_wheel_count": observed["gui_wheel"], "ok": ok, "wall_msec": Time.get_ticks_msec() - _started_msec}
		_pf_detail_wheel_summary["total_steps"] = int(_pf_detail_wheel_summary.get("total_steps", 0)) + 1
		_pf_detail_wheel_summary["total_gui_wheel_count"] = int(_pf_detail_wheel_summary.get("total_gui_wheel_count", 0)) + int(observed["gui_wheel"])
		_pf_detail_wheel_summary["all_routed_exactly_once"] = bool(_pf_detail_wheel_summary.get("all_routed_exactly_once", true)) and ok and int(observed["gui_wheel"]) == 1
		var first := _pf_detail_wheel_summary.get("first_two", []) as Array
		var last := _pf_detail_wheel_summary.get("last_two", []) as Array
		if first.size() < 2:
			first.append(row)
		last.append(row)
		if last.size() > 2:
			last.pop_front()
	else:
		_input_trace.append({"purpose": purpose, "route": "normal_Input.parse_input_event wheel", "button_index": button_index, "point": point, "gui_wheel_count": observed["gui_wheel"], "target_path": str(control.get_path()), "ok": ok, "wall_msec": Time.get_ticks_msec() - _started_msec})
	if not ok:
		_fail("actual MapView did not receive exactly one wheel gesture: " + purpose)
	return ok


func _pf_zoom_to_limit() -> bool:
	for index in range(24):
		var projection := _pf_map.call("get_projection_debug_snapshot") as Dictionary
		if is_equal_approx(float(projection.get("target_view_zoom", 0.0)), float(projection.get("zoom_max", -1.0))):
			break
		if not await _pf_wheel(_pf_map, MOUSE_BUTTON_WHEEL_UP, "planet_first_regular_map_zoom_%d" % index, true):
			return false
	var maximum := float((_pf_map.call("get_projection_debug_snapshot") as Dictionary).get("zoom_max", -1.0))
	# The actual MapView interpolation advances by real delta, so fast Hidden
	# frames are not a duration budget. Wait bounded wall time for its own snap;
	# preserve strict equality and never assign or force its camera values.
	var smoothing_deadline := mini(_deadline_msec, Time.get_ticks_msec() + 5000)
	while Time.get_ticks_msec() < smoothing_deadline:
		if is_equal_approx(float((_pf_map.call("get_projection_debug_snapshot") as Dictionary).get("view_zoom", 0.0)), maximum):
			break
		await process_frame
	var after := _pf_map.call("get_projection_debug_snapshot") as Dictionary
	return _chapter_expect(is_equal_approx(float(after.get("target_view_zoom", 0.0)), maximum) and is_equal_approx(float(after.get("view_zoom", 0.0)), maximum) and not bool((_pf_focus.call("focus_snapshot") as Dictionary).get("active", true)), "normal map wheel reaches the original smooth zoom maximum without premature focus")


func _pf_restore_original_zoom_by_wheel() -> bool:
	# Compare OFF geometry in the same actual projection context as its baseline.
	# Restore through the original MapView's public wheel input, never camera writes.
	var original_target := float(_pf_original_camera.get("target_view_zoom", -1.0))
	var original_view := float(_pf_original_camera.get("view_zoom", -1.0))
	for index in range(24):
		var projection := _pf_map.call("get_projection_debug_snapshot") as Dictionary
		if is_equal_approx(float(projection.get("target_view_zoom", -2.0)), original_target):
			break
		if not await _pf_wheel(_pf_map, MOUSE_BUTTON_WHEEL_DOWN, "planet_first_map_restore_original_zoom_%d" % index, true):
			return false
	var smoothing_deadline := mini(_deadline_msec, Time.get_ticks_msec() + 5000)
	while Time.get_ticks_msec() < smoothing_deadline:
		if is_equal_approx(float((_pf_map.call("get_projection_debug_snapshot") as Dictionary).get("view_zoom", -2.0)), original_view):
			break
		await process_frame
	var after := _pf_map.call("get_projection_debug_snapshot") as Dictionary
	return _chapter_expect(is_equal_approx(float(after.get("target_view_zoom", -2.0)), original_target) and is_equal_approx(float(after.get("view_zoom", -2.0)), original_view) and not bool((_pf_focus.call("focus_snapshot") as Dictionary).get("active", true)), "real map wheel restores exact original target/view zoom before same-context OFF geometry comparison")


func _pf_escape() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.physical_keycode = KEY_ESCAPE
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate() as InputEventKey
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame
	_input_trace.append({"purpose": "planet_first_escape_focus_return", "route": "normal_Input.parse_input_event Escape", "ok": not bool((_pf_focus.call("focus_snapshot") as Dictionary).get("active", true)), "wall_msec": Time.get_ticks_msec() - _started_msec})


func _pf_geometry() -> Dictionary:
	var result := {}
	for key in CORE_PATHS:
		var control := _screen.get_node_or_null(str(CORE_PATHS[key])) as Control
		result[key] = control.get_global_rect() if control != null else Rect2()
	return result


func _pf_geometry_approximately_equal(left: Dictionary, right: Dictionary) -> bool:
	for key in CORE_PATHS:
		var a := left.get(key, Rect2()) as Rect2
		var b := right.get(key, Rect2()) as Rect2
		if a.position.distance_to(b.position) > 1.0 or a.size.distance_to(b.size) > 1.0:
			return false
	return true


func _pf_supply_identity() -> Dictionary:
	var rows: Array[Dictionary] = []
	for child in _pf_rail.get_children():
		if child is Control:
			var payload: Dictionary = child.call("payload") as Dictionary if child.has_method("payload") else {}
			rows.append({"node_id": child.get_instance_id(), "slot": int(child.get_meta("track_local_slot_index", -1)), "vacancy": bool(child.get_meta("track_vacancy", false)), "vacancy_id": str(child.get_meta("track_vacancy_identity", "")), "payload_sha256": var_to_bytes(payload).hex_encode().sha256_text()})
	return {"rail_instance_id": _pf_rail.get_instance_id(), "scroll_instance_id": _pf_scroll.get_instance_id(), "rows": rows}


func _pf_camera_contract() -> Dictionary:
	var projection := _pf_map.call("get_projection_debug_snapshot") as Dictionary
	return {"view_zoom": projection.get("view_zoom"), "target_view_zoom": projection.get("target_view_zoom"), "view_center_m": projection.get("view_center_m"), "focus_target_district": projection.get("focus_target_district"), "focus_target_center_m": projection.get("focus_target_center_m"), "selected_district": _pf_map.get("selected_district"), "pending_target_binding": (_screen.get("_pending_confirm_binding") as Dictionary).duplicate(true)}


func _pf_authority_sha() -> String:
	# Read only, with no private state serialized into the evidence.
	# Exact bytes include the authoritative rules/fees/RNG state and public slots.
	return var_to_bytes({"state": _runtime.get("_facility_state"), "slots": _runtime.get("_facility_slots"), "phase": _loop_phase(), "batch": _loop_batch()}).hex_encode().sha256_text()


func _pf_record(stage: String) -> void:
	var observation: Dictionary = {"stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec, "phase": _loop_phase(), "batch": _loop_batch(), "geometry": _pf_geometry(), "layout": _pf_layout.call("layout_snapshot"), "supply": _pf_supply.call("layout_snapshot"), "focus": _pf_focus.call("focus_snapshot"), "map_instance_id": _pf_map.get_instance_id(), "source_supply_identity": _pf_supply_identity(), "authority_sha256": _pf_authority_sha(), "accepted_receipt_count": _loop_receipts.size(), "resolved_receipt_count": _loop_resolutions.size()}
	if stage in ["original_paused", "failure_final"]:
		observation["control_minimum_observations"] = _pf_control_minimum_observations()
		observation["single_viewport_layout_snapshot"] = (_screen.get("_single_viewport_layout_snapshot") as Dictionary).duplicate(true)
	if stage in ["candidate_default", "candidate_goal_completed"]:
		observation["rendered_readability"] = _pf_readability_observations()
	_pf_observations.append(observation)



func _pf_hud_properties(hud: PanelContainer, goal: Label, abort: Button) -> Dictionary:
	return {
		"style_id": hud.get_theme_stylebox("panel").get_instance_id(),
		"goal_parent": goal.get_parent().get_instance_id(),
		"row_parent": goal.get_parent().get_parent().get_instance_id(),
		"abort_parent": abort.get_parent().get_instance_id(),
		"goal_font": goal.get_theme_font_size("font_size"),
		"abort_font": abort.get_theme_font_size("font_size"),
		"text": goal.text,
	}


func _pf_capture_original_readability() -> bool:
	_pf_goal_layout = _chapter_coordinator.find_child("ChapterGoalReadableLayout", true, false)
	var hud := _chapter_coordinator.get("_hud") as PanelContainer
	var goal := _chapter_coordinator.get("_goal_text") as Label
	var abort := _chapter_coordinator.call("abort_button") as Button
	if _pf_goal_layout == null or not _pf_goal_layout.has_method("layout_snapshot") or hud == null or goal == null or abort == null:
		_fail("actual coordinator goal/readability surface is unavailable")
		return false
	_pf_original_goal = {"rect": hud.get_global_rect(), "text": goal.text, "properties": _pf_hud_properties(hud, goal, abort)}
	_pf_original_goal["compact_facts"] = _pf_compact_goal_facts()
	_pf_original_fonts.clear()
	var hand := _pf_visible_hand_card()
	var supply := _pf_visible_supply_card()
	if hand == null or supply == null:
		_fail("actual own hand and current visible supply card are required for readability QA")
		return false
	var face := hand.call("card_face") as Control
	for node in [face.find_child("NameLabel", true, false), face.find_child("CostLabel", true, false), supply.get("_title"), supply.get("_meta"), supply.get("_badge")]:
		if not node is Label:
			_fail("actual mini-card name/cost/title/meta/badge label is unavailable")
			return false
		_pf_original_fonts.append({"node": node, "font": (node as Label).get_theme_font_size("font_size")})
	return true


func _pf_visible_hand_card() -> Control:
	var rail := _screen.get_node_or_null("RootMargin/Shell/DockPanel/DockMargin/DockRows/DockBody/HandScroll/HandRail") as Control
	var clip := _screen.find_child("HandScroll", true, false) as Control
	if rail == null or clip == null:
		return null
	for child in rail.get_children():
		if child is Control and child.has_method("presentation_data") and child.has_method("card_face") and (child as Control).is_visible_in_tree() and clip.get_global_rect().intersection((child as Control).get_global_rect()).size.x >= 40.0:
			return child as Control
	return null


func _pf_visible_supply_card() -> Control:
	for child in _pf_rail.get_children():
		if child is Control and child.has_method("payload") and not bool(child.get_meta("track_vacancy", false)) and (child as Control).is_visible_in_tree() and _pf_scroll.get_global_rect().intersection((child as Control).get_global_rect()).size.y >= 40.0:
			return child as Control
	return null


func _pf_verify_candidate_readability() -> bool:
	var resources := _pf_layout.call("asset_readability_snapshot") as Dictionary
	_pf_usability_evidence.append({"stage": "resources", "facts": resources})
	if not _pf_expect_readability(int(resources.get("group_count", -1)) == 6 and int(resources.get("enabled_group_count", -1)) == 6 and int(resources.get("minimum_name_font_size", 0)) >= 14 and int(resources.get("minimum_value_font_size", 0)) >= 16 and bool(resources.get("available_value_parity", false)), "six visible resources show readable name/value fonts and match their available model"):
		return false
	var hand := _pf_visible_hand_card()
	var supply := _pf_visible_supply_card()
	if hand == null or supply == null:
		_fail("candidate has no actual visible own hand/current supply detail source")
		return false
	var face := hand.call("card_face") as Control
	var mini_name := face.find_child("NameLabel", true, false) as Label
	var mini_cost := face.find_child("CostLabel", true, false) as Label
	var supply_title := supply.get("_title") as Label
	var supply_meta := supply.get("_meta") as Label
	var supply_badge := supply.get("_badge") as Label
	if not _pf_expect_readability(mini_name != null and mini_cost != null and supply_title != null and supply_meta != null and supply_badge != null and _pf_effective_font_size(mini_name) >= 14.0 and _pf_effective_font_size(mini_cost) >= 12.0 and _pf_effective_font_size(supply_title) >= 14.0 and _pf_effective_font_size(supply_meta) >= 12.0 and _pf_effective_font_size(supply_badge) >= 12.0, "actual own-hand name/cost and supply title/meta/badge use readable candidate fonts"):
		return false
	var toggle := _pf_goal_layout.find_child("ChapterGoalToggleButton", true, false) as Button
	if toggle == null or not await _loop_click(toggle, "planet_first_goal_expand"):
		_fail("actual chapter goal toggle did not accept a genuine pointer gesture")
		return false
	await _frames(4)
	var goal_view := _pf_goal_layout.call("layout_snapshot") as Dictionary
	var goal := _chapter_coordinator.get("_goal_text") as Label
	var goal_rect := goal_view.get("detail_rect", Rect2()) as Rect2
	var hand_rect := (_screen.get_node_or_null(CORE_PATHS["hand"]) as Control).get_global_rect()
	var supply_rect := (_screen.get_node_or_null(CORE_PATHS["supply"]) as Control).get_global_rect()
	if not _pf_expect_readability(bool(goal_view.get("expanded", false)) and bool(goal_view.get("detail_visible", false)) and goal.text == str(_pf_original_goal.get("text", "")) and _pf_effective_font_size(goal) >= 16.0 and goal.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and goal.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART and goal_rect.size.x <= 400.0 and goal_rect.size.y <= 220.0 and root.get_visible_rect().encloses(goal_rect) and not goal_rect.intersects(hand_rect) and not goal_rect.intersects(supply_rect), "real goal toggle opens bounded complete sixteen-point wrapped text without covering hand or supply"):
		return false
	_pf_usability_evidence.append({"stage": "goal_open", "rect": _pf_rect4(goal_rect), "text_sha256": goal.text.sha256_text(), "text_length": goal.text.length(), "font": _pf_effective_font_size(goal)})
	await _pf_save_still("06-goal-detail")
	var close := _pf_goal_layout.find_child("ChapterGoalCloseButton", true, false) as Button
	if close == null or not await _loop_click(close, "planet_first_goal_close"):
		_fail("actual chapter goal close did not accept a genuine pointer gesture")
		return false
	await _frames(4)
	goal_view = _pf_goal_layout.call("layout_snapshot") as Dictionary
	if not _pf_expect_readability(not bool(goal_view.get("expanded", true)) and not bool(goal_view.get("detail_visible", true)) and bool(goal_view.get("toggle_visible", false)) and not goal.is_visible_in_tree(), "real goal close restores the compact chip and hides its original full-content row"):
		return false
	var supply_payload := supply.call("payload") as Dictionary
	var current_item := _screen.call("_current_track_item", str(supply_payload.get("instance_id", ""))) as Dictionary
	if current_item.is_empty():
		_fail("visible clicked supply card is absent from the current authorized track projection")
		return false
	var supply_data := _screen.call("_planet_first_supply_detail_data", current_item) as Dictionary
	if not await _pf_verify_real_detail(supply, supply_data, supply_payload, "supply", false):
		return false
	var hand_data := hand.call("presentation_data") as Dictionary
	var hand_payload := hand.call("payload") as Dictionary
	return await _pf_verify_real_detail(hand, hand_data, hand_payload, "own_hand", true)


func _pf_verify_real_detail(source: Control, data: Dictionary, local_payload: Dictionary, role: String, save_sample: bool) -> bool:
	var expected := PfReadableDetail.authorized_text(data)
	var before_sha := _pf_authority_sha()
	var before_receipts := _loop_receipts.size()
	var before_resolutions := _loop_resolutions.size()
	var click_surface := source.call("card_face") as Control if source.has_method("card_face") else source
	if not await _pf_right_click(click_surface, role):
		return false
	await _frames(5)
	var panel := PfReadableDetail.active_for(source)
	var body := panel.find_child("ReadableCardDetailBody", true, false) as Label if panel != null else null
	var title := panel.find_child("ReadableCardDetailTitle", true, false) as Label if panel != null else null
	var private_free := body != null
	if body != null:
		for key in ["owner_id", "instance_id", "source_instance_id", "card_definition_id", "player_id"]:
			private_free = private_free and not body.text.contains(key)
		for key in ["instance_id", "definition_id", "card_definition_id"]:
			var local_id := str(local_payload.get(key, ""))
			if local_id.length() >= 6:
				private_free = private_free and not body.text.contains(local_id)
	if not _pf_expect_readability(panel != null and panel.is_visible_in_tree() and body != null and title != null and not expected.is_empty() and body.text == expected and private_free and _pf_effective_font_size(body) >= 16.0 and _pf_effective_font_size(title) >= 16.0 and body.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and body.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART, "real right click " + role + " opens complete authorized sixteen-point detail without source identities"):
		return false
	var hand_clip := _screen.find_child("HandScroll", true, false) as Control
	var scroll := panel.find_child("ReadableCardDetailScroll", true, false) as ScrollContainer
	if hand_clip == null or scroll == null:
		_fail("actual detail or safe hand-scroll boundary is unavailable")
		return false
	var bar := scroll.get_v_scroll_bar()
	_pf_detail_wheel_summary = {"purpose": "planet_first_detail_" + role + "_wheel_summary", "route": "normal_Input.parse_input_event wheel factor=1", "maximum_steps": 80, "total_steps": 0, "total_gui_wheel_count": 0, "all_routed_exactly_once": true, "first_two": [], "last_two": [], "initial_value": bar.value, "initial_max": bar.max_value, "initial_page": bar.page}
	_input_trace.append(_pf_detail_wheel_summary)
	for index in range(80):
		if float(scroll.scroll_vertical) >= maxf(0.0, bar.max_value - bar.page) - 1.0:
			break
		if not await _pf_wheel(scroll, MOUSE_BUTTON_WHEEL_DOWN, "planet_first_detail_%s_scroll_%d" % [role, index], true):
			return false
		await _frames(2)
	var at_bottom := float(scroll.scroll_vertical) >= maxf(0.0, bar.max_value - bar.page) - 1.0
	var inside_hand: bool = hand_clip.get_global_rect().encloses(panel.get_global_rect())
	var inside_viewport: bool = root.get_visible_rect().encloses(panel.get_global_rect())
	_pf_detail_wheel_summary.merge({"final_value": bar.value, "final_scroll_vertical": scroll.scroll_vertical, "final_max": bar.max_value, "final_page": bar.page, "inside_hand": inside_hand, "inside_viewport": inside_viewport, "at_bottom": at_bottom})
	_pf_usability_evidence.append({"stage": role + "_detail", "panel_rect": _pf_rect4(panel.get_global_rect()), "font": _pf_effective_font_size(body), "text_sha256": body.text.sha256_text(), "text_length": body.text.length(), "canonical_equal": body.text == expected, "source_ids_absent": private_free, "inside_hand": inside_hand, "inside_viewport": inside_viewport, "at_bottom": at_bottom, "bar_value": bar.value, "bar_max": bar.max_value, "bar_page": bar.page})
	if not _pf_expect_readability(hand_clip.get_global_rect().encloses(panel.get_global_rect()) and root.get_visible_rect().encloses(panel.get_global_rect()) and at_bottom, "real " + role + " detail remains inside the hand area and its complete body can be scrolled to the end"):
		return false
	if save_sample:
		await _pf_save_still("05-own-hand-detail")
	var close := panel.find_child("ReadableCardDetailCloseButton", true, false) as Button
	if close == null or not await _loop_click(close, "planet_first_detail_" + role + "_close"):
		_fail("actual " + role + " detail close button did not receive a normal gesture")
		return false
	await _frames(4)
	return _pf_expect_readability(PfReadableDetail.active_for(source) == null and _pf_authority_sha() == before_sha and _loop_receipts.size() == before_receipts and _loop_resolutions.size() == before_resolutions, "real " + role + " detail close restores gameplay with exact authority and receipt counts unchanged")


func _pf_right_click(source: Control, role: String) -> bool:
	if not is_instance_valid(source) or not source.is_visible_in_tree():
		_fail("right-click source is not actually visible: " + role)
		return false
	var rect := source.get_global_rect().intersection(root.get_visible_rect())
	var clip := _pf_scroll if role == "supply" else _screen.find_child("HandScroll", true, false) as Control
	if clip != null:
		rect = rect.intersection(clip.get_global_rect())
	var point := rect.get_center()
	if rect.size.x < 20.0 or rect.size.y < 20.0:
		_fail("right-click source lacks a genuine visible pointer area: " + role)
		return false
	_push_mouse_motion(point, Vector2.ZERO)
	await process_frame
	var hovered := root.gui_get_hovered_control()
	if hovered == null or not (hovered == source or source.is_ancestor_of(hovered)):
		var ancestors: Array[Dictionary] = []
		var cursor: Node = hovered
		for depth in range(3):
			if cursor == null:
				break
			ancestors.append({"path": str(cursor.get_path()).right(100), "rect": _pf_rect4((cursor as Control).get_global_rect()) if cursor is Control else [], "mouse_filter": (cursor as Control).mouse_filter if cursor is Control else -1, "visible": (cursor as Control).is_visible_in_tree() if cursor is Control else true})
			cursor = cursor.get_parent()
		_input_trace.append({"purpose": "planet_first_" + role + "_right_detail_obstruction", "route": "normal motion then one process_frame; RIGHT not dispatched", "point": point, "mouse_position": root.get_mouse_position(), "source_path": str(source.get_path()).right(140), "source_rect": _pf_rect4(source.get_global_rect()), "visible_click_rect": _pf_rect4(rect), "clip_rect": _pf_rect4(clip.get_global_rect()) if clip != null else [], "hovered_path": str(hovered.get_path()).right(140) if hovered != null else "", "hovered_ancestors_max3": ancestors, "ok": false})
		_fail("another real surface obstructs the detail right-click source: " + role)
		return false
	var observed := {"down": 0, "up": 0}
	var on_gui := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
			var key := "down" if (event as InputEventMouseButton).pressed else "up"
			observed[key] = int(observed[key]) + 1
	hovered.gui_input.connect(on_gui)
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate() as InputEventMouseButton
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame
	if is_instance_valid(hovered):
		hovered.gui_input.disconnect(on_gui)
	# Opening on RIGHT-down may route release to the new panel; do not fabricate
	# a release signal on the old source. The real down and actual detail are required.
	var ok := int(observed["down"]) == 1
	_input_trace.append({"purpose": "planet_first_" + role + "_right_detail", "route": "normal_Input.parse_input_event RIGHT press/release", "point": point, "observed_gui_down": observed["down"], "observed_gui_up": observed["up"], "ok": ok})
	if not ok:
		_fail("actual right-click source did not receive exactly one down: " + role)
	return ok


func _pf_verify_readability_restored() -> bool:
	var hud := _chapter_coordinator.get("_hud") as PanelContainer
	var goal := _chapter_coordinator.get("_goal_text") as Label
	var abort := _chapter_coordinator.call("abort_button") as Button
	var old_rect := _pf_original_goal.get("rect", Rect2()) as Rect2
	var current_properties := {}
	var current_rect := Rect2()
	if hud != null and goal != null and abort != null:
		current_properties = _pf_hud_properties(hud, goal, abort)
		current_rect = hud.get_global_rect()
	var hud_restored: bool = current_properties == _pf_original_goal["properties"] and current_rect.position.distance_to(old_rect.position) <= 1.0 and current_rect.size.distance_to(old_rect.size) <= 1.0
	var fonts_restored := true
	for row in _pf_original_fonts:
		var node := row.get("node") as Label
		fonts_restored = fonts_restored and is_instance_valid(node) and node.get_theme_font_size("font_size") == int(row.get("font", -1))
	var resources := _pf_layout.call("asset_readability_snapshot") as Dictionary
	var original_goal: Dictionary = _pf_original_goal["compact_facts"]
	var restored_goal := _pf_compact_goal_facts()
	_pf_usability_evidence.append({"stage": "off_readability_restore", "before_goal": original_goal, "restored_goal": restored_goal, "before_rect": _pf_rect4(old_rect), "restored_rect": _pf_rect4(current_rect), "before_properties": _pf_original_goal["properties"], "restored_properties": current_properties, "hud_restored": hud_restored, "fonts_restored": fonts_restored, "resources": resources})
	return _pf_expect_readability(hud_restored and fonts_restored and restored_goal == original_goal and original_goal["compact_goal_enabled"] == true and original_goal["toggle_visible"] == true and int(resources.get("enabled_group_count", -1)) == 0 and bool(resources.get("original_groups_restored", false)), "OFF restores original HUD geometry/style/parents/fonts and original card/resource presentation exactly")


func _pf_expect_readability(condition: bool, message: String) -> bool:
	_pf_readability_checks += 1
	var passed := _chapter_expect(condition, message)
	if passed:
		_pf_readability_passed += 1
	return passed


func _pf_readability_observations() -> Dictionary:
	# Only rendered local/public text. Compact new measurements only: preserve
	# the original evidence and 196608-byte whole-report ceiling unchanged.
	var budget := {"remaining": 60, "visited": 0, "row_bytes": 0}
	var hud := _chapter_coordinator.get("_hud") as Control
	var goal_text := _chapter_coordinator.get("_goal_text") as Label
	var abort := _chapter_coordinator.call("abort_button") as Button
	var hud_observation := {"rect": _pf_rect4(hud.get_global_rect()) if is_instance_valid(hud) else [], "visible": is_instance_valid(hud) and hud.is_visible_in_tree(), "text": goal_text.text.left(80) if is_instance_valid(goal_text) else "", "font_size": _pf_effective_font_size(goal_text) if is_instance_valid(goal_text) else 0.0, "abort_rect": _pf_rect4(abort.get_global_rect()) if is_instance_valid(abort) else [], "abort_text": abort.text.left(40) if is_instance_valid(abort) else "", "abort_font_size": _pf_effective_font_size(abort) if is_instance_valid(abort) else 0.0}
	budget["remaining"] = 60 - (1 if is_instance_valid(goal_text) else 0) - (1 if is_instance_valid(abort) else 0)
	var asset_rail := _screen.get_node_or_null("RootMargin/Shell/DockPanel/DockMargin/DockRows/DockHeader/AssetRail") as Control
	var assets := _pf_collect_rendered_text(asset_rail, budget)
	var supply_rows: Array[Dictionary] = []
	if _pf_rail.get_child_count() > 0:
		var supply_card := _pf_rail.get_child(0) as Control
		if supply_card != null:
			supply_rows.append(_pf_card_readability(supply_card, "supply_0", budget))
	var hand_rows: Array[Dictionary] = []
	var hand_rail := _screen.get_node_or_null("RootMargin/Shell/DockPanel/DockMargin/DockRows/DockBody/HandScroll/HandRail") as Control
	if hand_rail != null:
		for index in range(mini(5, hand_rail.get_child_count())):
			var card := hand_rail.get_child(index) as Control
			if card != null:
				hand_rows.append(_pf_card_readability(card, "hand_%d" % index, budget))
	var result := {"schema": "V076CompactReadabilityObservationV2", "columns": ["role", "relative_path", "text_sample", "font_size", "rect_xywh", "trim", "wrap", "ancestor_clipped"], "max_text_controls": 60, "max_sample_bytes": 12288, "text_sample_limit": 80, "hud": hud_observation, "asset_text": assets, "supply": supply_rows, "hand": hand_rows, "detail_methods_observed_only": _pf_readability_checks == 0, "detail_click_executed": _pf_readability_checks >= 10, "capped": int(budget["remaining"]) == 0}
	# Reserve six extra indentation bytes per line for embedding this object in
	# the existing pretty manifest. Trim only this newly added measurement.
	var encoded := JSON.stringify(result, "\t")
	while encoded.to_utf8_buffer().size() + encoded.count("\n") * 6 > 12288:
		var removed := false
		for groups in [hand_rows, supply_rows]:
			for index in range(groups.size() - 1, -1, -1):
				var labels := (groups[index] as Dictionary).get("text", []) as Array
				if not labels.is_empty():
					labels.pop_back()
					removed = true
					break
			if removed:
				break
		if not removed and not assets.is_empty():
			assets.pop_back()
			removed = true
		if not removed:
			break
		result["capped"] = true
		encoded = JSON.stringify(result, "\t")
	return result


func _pf_card_readability(card: Control, slot: String, budget: Dictionary) -> Dictionary:
	return {"slot": slot, "rect": _pf_rect4(card.get_global_rect()), "detail_method": card.has_method("open_readable_detail"), "text": _pf_collect_rendered_text(card, budget)}


func _pf_collect_rendered_text(source: Control, budget: Dictionary) -> Array[Array]:
	var rows: Array[Array] = []
	if not is_instance_valid(source):
		return rows
	var pending: Array[Node] = [source]
	while not pending.is_empty() and int(budget["remaining"]) > 0 and int(budget["visited"]) < 768:
		var node := pending.pop_front() as Node
		budget["visited"] = int(budget["visited"]) + 1
		if node is Label or node is RichTextLabel or node is Button:
			rows.append(_pf_text_readability(node as Control))
			budget["remaining"] = int(budget["remaining"]) - 1
		for child in node.get_children():
			pending.append(child)
	return rows


func _pf_text_readability(control: Control) -> Array:
	var rect := control.get_global_rect()
	var ancestor_clipped := not root.get_visible_rect().encloses(rect)
	var cursor := control.get_parent()
	var depth := 0
	while cursor != null and depth < 20:
		if cursor is Control and (cursor as Control).clip_contents and not (cursor as Control).get_global_rect().encloses(rect):
			ancestor_clipped = true
		cursor = cursor.get_parent()
		depth += 1
	var path := str(_screen.get_path_to(control))
	path = path if path.length() <= 40 else "…" + path.right(39)
	return [str(control.name).left(24), path, str(control.get("text")).left(80), _pf_effective_font_size(control), _pf_rect4(rect), (control as Label).text_overrun_behavior if control is Label else -1, (control as Label).autowrap_mode if control is Label else -1, ancestor_clipped]


func _pf_effective_font_size(control: Control) -> float:
	var font_key := "normal_font_size" if control is RichTextLabel else "font_size"
	return snappedf(float(control.get_theme_font_size(font_key)) * absf(control.get_global_transform_with_canvas().get_scale().y), 0.01)


func _pf_rect4(rect: Rect2) -> Array:
	return [snappedf(rect.position.x, 0.01), snappedf(rect.position.y, 0.01), snappedf(rect.size.x, 0.01), snappedf(rect.size.y, 0.01)]



func _pf_control_minimum_observations() -> Dictionary:
	# Two requested observation points only, with a fixed bounded path list.
	# Read presentation geometry/minima; do not recursively dump UI or payloads.
	var planet := "RootMargin/Shell/TableArea/PlanetBoard"
	var stage := planet + "/PlanetRows/PlanetStageViewport"
	var sidebar := "RootMargin/Shell/TableArea/V075RightSidebar"
	var combat := sidebar + "/V075CombatStackHost/V075CombatOverlay"
	var hand := "RootMargin/Shell/DockPanel"
	var paths := {
		"root": "RootMargin",
		"shell": "RootMargin/Shell",
		"header": CORE_PATHS["header"],
		"supply": CORE_PATHS["supply"],
		"supply_scroll": SUPPLY_SCROLL_PATH,
		"table": "RootMargin/Shell/TableArea",
		"roster": "RootMargin/Shell/TableArea/RosterPanel",
		"planet": planet,
		"planet_rows": planet + "/PlanetRows",
		"planet_hud": planet + "/PlanetRows/PlanetHudRow",
		"planet_stage": stage,
		"map_host": stage + "/MapHost",
		"map_view": stage + "/MapHost/PlanetMapView",
		"weather": planet + "/PlanetRows/WeatherForecastStrip",
		"central_public": stage + "/CentralPublicActionArrangement",
		"planet_left_space_rail": stage + "/PlanetLeftSpaceRail",
		"planet_right_space_rail": stage + "/PlanetRightSpaceRail",
		"sidebar": sidebar,
		"combat_stack": sidebar + "/V075CombatStackHost",
		"combat_overlay": combat,
		"combat_rows": combat + "/Margin/Rows",
		"combat_surface_host": combat + "/Margin/Rows/SurfaceHost",
		"combat_surface": combat + "/Margin/Rows/SurfaceHost/CombatSurface",
		"public_feed": sidebar + "/PublicActionFeedPanel",
		"target": CORE_PATHS["target"],
		"hand": hand,
		"hand_rows": hand + "/DockMargin/DockRows",
		"hand_scroll": hand + "/DockMargin/DockRows/DockBody/HandScroll",
		"hand_rail": hand + "/DockMargin/DockRows/DockBody/HandScroll/HandRail",
	}
	var result := {}
	for key in paths:
		var control := _screen.get_node_or_null(str(paths[key])) as Control
		if control == null:
			result[key] = {"path": paths[key], "present": false}
			continue
		result[key] = {"path": str(control.get_path()), "present": true, "instance_id": control.get_instance_id(), "class": control.get_class(), "rect": control.get_global_rect(), "custom_minimum_size": control.custom_minimum_size, "minimum_size": control.get_minimum_size(), "combined_minimum_size": control.get_combined_minimum_size(), "size_flags_horizontal": control.size_flags_horizontal, "size_flags_vertical": control.size_flags_vertical, "top_level": control.is_set_as_top_level(), "visible": control.visible, "visible_in_tree": control.is_visible_in_tree()}
	return result


func _chapter_capture_still(stage: String) -> void:
	# Suppress the parent's selector/genesis samples; preserve the four original
	# samples and add only authorized goal/own-hand detail static images.
	if stage == "chapter_completed":
		_pf_record("candidate_goal_completed")
		await _pf_save_still("04-candidate-goal-result")


func _pf_save_still(stage: String) -> void:
	if _loop_argument("--loop-small-stills", "false") != "true":
		return
	if _chapter_stills.size() >= 6:
		_fail("planet-first refuses more than six actual viewport screenshots")
		return
	await _frames(2)
	var rendered_image := root.get_texture().get_image()
	if rendered_image == null or rendered_image.is_empty():
		_fail("actual viewport screenshot unavailable: " + stage)
		return
	var path := _capture_root.path_join("planet-first-" + stage + ".png")
	if FileAccess.file_exists(path):
		_fail("refusing to overwrite actual viewport screenshot: " + stage)
		return
	var error := rendered_image.save_png(path)
	_chapter_stills.append({"stage": stage, "path": path, "save_error": error, "wall_msec": Time.get_ticks_msec() - _started_msec, "sampling": "actual Hidden Main viewport static screenshot; not realtime video"})
	if error != OK:
		_fail("actual viewport screenshot save failed: " + stage)


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if not _failures.is_empty():
		_chapter_status = "FAIL"
		# Failure evidence only after all actual production observers are bound.
		# No changed assertion, gameplay/UI mutation, or capture beyond six.
		var observers_bound := is_instance_valid(_screen) and is_instance_valid(_runtime) and is_instance_valid(_pf_layout) and is_instance_valid(_pf_supply) and is_instance_valid(_pf_focus) and is_instance_valid(_pf_map) and is_instance_valid(_pf_rail) and is_instance_valid(_pf_scroll)
		if observers_bound and _pf_layout.has_method("layout_snapshot") and _pf_supply.has_method("layout_snapshot") and _pf_focus.has_method("focus_snapshot"):
			_pf_record("failure_final")
			if not _capture_root.is_empty() and _chapter_stills.size() < 6:
				await _pf_save_still("failure-final")
	var manifest := {"schema": "V076NaturalPlanetFirstLayoutCaptureV1", "status": _chapter_status, "evidence_class": PLANET_FIRST_EVIDENCE, "main_scene": MAIN_SCENE, "chapter_id": FIRST_ID, "process_id": OS.get_process_id(), "scope": "reversible_candidate_layout_real_pointer_and_single_Chapter1_goal_not_whole_UI_or_fluidity_acceptance", "window_size": _chapter_visual_size, "headed": DisplayServer.get_name() != "headless", "natural_gameplay_automation": true, "normal_pointer_navigation_automation": true, "human_green": false, "visual_acceptance": false, "production_green": false, "fluidity_acceptance": false, "fixture_progress_count": 0, "direct_gameplay_command_count": 0, "direct_authority_state_write_count": 0, "direct_layout_mutation_call_count": 0, "frame_readback_count": _chapter_stills.size(), "small_viewport_stills": _chapter_stills, "video_count": 0, "native_diagnostic_capture_count": 0, "checks": _chapter_checks, "passed_checks": _chapter_passed_checks, "baseline_check_count": 96, "readability_checks": _pf_readability_checks, "readability_passed_checks": _pf_readability_passed, "readability_evidence": _pf_usability_evidence, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "candidate_layout_completed": _pf_layout_completed, "candidate_real_goal_completed": _pf_goal_completed, "normal_result_restored": _pf_result_restored, "paused_authority_sha256": _pf_paused_authority_sha, "original_geometry": _pf_original_geometry, "original_camera": _pf_original_camera, "original_supply_identity": _pf_original_supply, "layout_observations": _pf_observations, "progress_before": _chapter_baseline_progress, "progress_after_goal": _chapter_first_progress, "progress_after_result_return": _chapter_final_progress, "attempts": _chapter_attempts, "fresh_main_reloads": _chapter_reloads, "timeline": _chapter_timeline, "normal_pointer_input_trace": _input_trace, "accepted_human_plays": _loop_plays, "observed_application_receipt_count": _loop_receipts.size(), "observed_resolution_receipt_count": _loop_resolutions.size(), "failures": _failures}
	var encoded := JSON.stringify(_json_safe(manifest)) + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		_fail("planet-first JSON exceeded the inherited small report cap")
		_chapter_status = "FAIL"
	elif not _capture_root.is_empty():
		var path := _capture_root.path_join("manifest.json")
		if FileAccess.file_exists(path):
			_fail("refusing to replace a prior planet-first manifest")
			_chapter_status = "FAIL"
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("planet-first manifest cannot be persisted")
				_chapter_status = "FAIL"
			else:
				output.store_string(encoded)
				output.close()
	print("V076_NATURAL_PLANET_FIRST_LAYOUT|status=%s|checks=%d|failures=%d|layout=%s|goal=%s|restored=%s|root=%s|visual_acceptance=false|human_green=false|fluidity_acceptance=false" % [_chapter_status, _chapter_checks, _failures.size(), str(_pf_layout_completed), str(_pf_goal_completed), str(_pf_result_restored), _capture_root])
	if is_instance_valid(current_scene):
		var ending_scene := current_scene
		current_scene = null
		ending_scene.queue_free()
	await _frames(2)
	quit(0 if _chapter_status == "PASS" and _failures.is_empty() else 1)

