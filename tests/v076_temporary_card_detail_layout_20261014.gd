extends "res://tests/v076_natural_first_chapter_capture.gd"

## UNAPPLIED E DRAFT: temporary detail-layout experiment, not old qualification.
## One fresh production Main and legal chapter start, actual read-only UI first,
## Then one normal legal Starter target/confirm to prove recovery. No resolution.
## No full-batch loop, purchases, grants, injected cards, direct commands, or
## operating-system input. Headed Hidden execution is supported by the runner.
const ActualDetail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")
const MAX_LIGHT_REPORT_BYTES := 65536
const GEOMETRY_TOLERANCE := 1.0

var _detail_checks := 0
var _detail_measurements: Array[Dictionary] = []
var _detail_input_trace: Array[Dictionary] = []
var _detail_stills: Array[Dictionary] = []
var _detail_state_before: Dictionary = {}
var _detail_state_after: Dictionary = {}
var _detail_status := "INCOMPLETE"
var _layout_geometry: Array[Dictionary] = []
var _layout_legacy_faces: Array[Dictionary] = []
var _layout_lifecycle: Array[Dictionary] = []
var _layout_anonymous_component_checks := 0
var _layout_recovery: Dictionary = {}
var _layout_mode := "candidate"


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 90000
	_loop_phase_budget_ms = 30000
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
	_layout_mode = _loop_argument("--layout-mode", "candidate")
	if _layout_mode not in ["baseline", "candidate"]:
		_fail("layout-mode must be baseline or candidate")
		await _finish()
		return
	var requested := _loop_argument("--loop-window", "1600x960")
	if requested not in ["1600x960", "1280x800"]:
		_fail("readability window must be 1600x960 or 1280x800")
		await _finish()
		return
	_chapter_visual_size = Vector2i(1280, 800) if requested == "1280x800" else Vector2i(1600, 960)
	_capture_root = OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
		_fail("an explicit guarded E evidence path is required")
		_capture_root = ""
		await _finish()
		return
	if DisplayServer.get_name() == "headless":
		_fail("actual pointer and font geometry need a headed viewport")
		await _finish()
		return
	if FileAccess.file_exists(_capture_root.path_join("manifest.json")):
		_fail("refusing to overwrite an existing evidence manifest")
		_capture_root = ""
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("evidence directory unavailable")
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
	if not _chapter_bind_main() or not await _chapter_open_from_root_menu() or not await _chapter_start_selected():
		await _finish()
		return
	_detail_state_before = _read_only_state()
	await _frames(6)
	var source := _find_actual_own_card()
	if not _detail_expect(source != null, "formal private hand exposes an actual visible Starter card"):
		await _finish()
		return
	var dto: Dictionary = source.call("presentation_data")
	var payload: Dictionary = source.call("payload")
	var face := source.call("card_face") as Control
	if not _detail_expect(face != null, "actual owned wrapper uses the canonical CardFace"):
		await _finish()
		return
	for card in (_screen.get("_hand_rail") as Control).get_children():
		if not (card is Control) or not card.has_method("presentation_data") or not card.has_method("card_face"):
			continue
		var actual_face: Control = card.call("card_face")
		if not _loop_control_live(actual_face):
			continue
		var actual_dto: Dictionary = card.call("presentation_data")
		_measure_label(actual_face.find_child("NameLabel", true, false) as Label, str(actual_dto.get("name", "")), actual_face, "actual private-hand name")
		_measure_label(actual_face.find_child("CostLabel", true, false) as Label, str(actual_dto.get("cost", "")), actual_face, "actual private-hand asset cost")
	if not _failures.is_empty() or not await _right_click_actual(face, "open_actual_detail"):
		await _finish()
		return
	await _frames(6)
	var panel := ActualDetail.active_for(source) as PanelContainer
	if not _detail_expect(is_instance_valid(panel) and panel.is_visible_in_tree(), "real right pointer opens the formal scrollable detail"):
		await _finish()
		return
	var body := panel.find_child("ReadableCardDetailBody", true, false) as Label
	var scroll := panel.find_child("ReadableCardDetailScroll", true, false) as ScrollContainer
	var close := panel.find_child("ReadableCardDetailCloseButton", true, false) as Button
	_detail_expect(body != null and body.text == ActualDetail.authorized_text(dto), "body contains the complete actual authorized card description")
	_detail_expect(body != null and body.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and body.max_lines_visible == -1, "body neither truncates text nor limits its line count")
	_detail_expect(body != null and not body.text.contains(str(payload.get("instance_id", ""))) and not body.text.contains(str(payload.get("definition_id", "private-definition-sentinel"))), "actual detail omits raw card instance and definition identities")
	var hand := _screen.find_child("HandScroll", true, false) as Control
	_layout_measure_geometry(panel, hand, "cold_requested_size")
	_detail_expect(scroll != null and close != null, "actual scroll and close controls are present")
	await _small_still("actual_detail_top")
	if scroll != null:
		var bar := scroll.get_v_scroll_bar()
		_detail_expect(bar.max_value > bar.page, "current complete facility text needs and exposes vertical scrolling")
		for _step in range(12):
			await _wheel_down_actual(scroll)
		await _frames(3)
		_detail_expect(scroll.scroll_vertical > 0 and absf(float(scroll.scroll_vertical) - (bar.max_value - bar.page)) <= 2.0, "real pointer wheel can reach the final text page")
		_detail_expect(body != null and body.get_global_rect().end.y <= scroll.get_global_rect().end.y + 2.0, "final description line is reachable within the scroll viewport")
	await _small_still("actual_detail_final_page")
	if close != null:
		_detail_expect(await _loop_click(close, "normal_readable_detail_close"), "actual close button receives its normal pointer click")
		await _frames(3)
		_detail_expect(ActualDetail.active_for(source) == null, "close action removes the detail")
	_detail_expect(await _right_click_actual(face, "reopen_actual_detail"), "the same unchanged owned card accepts a second real right click")
	await _frames(3)
	_detail_expect(is_instance_valid(ActualDetail.active_for(source)), "detail can be reopened")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await process_frame
	escape = InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = false
	Input.parse_input_event(escape)
	await _frames(3)
	_detail_expect(ActualDetail.active_for(source) == null, "actual Escape input closes the reopened detail")
	_detail_expect(source.call("payload") == payload, "reading preserves the actual owned-card payload")
	await _layout_additional_read_checks()
	_detail_state_after = _read_only_state()
	_detail_expect(_detail_state_before == _detail_state_after, "read, scroll, close and reopen preserve own hand/assets/queued cards/objective/progress")
	_detail_expect(_loop_plays.is_empty() and _loop_purchases.is_empty() and _loop_resolutions.is_empty(), "reading issues no gameplay card/purchase action or resolution")
	if _loop_phase() == "submission":
		await _layout_legal_recovery_after_close()
	_detail_status = "PASS" if _failures.is_empty() else "FAIL"
	await _finish()


func _chapter_start_selected() -> bool:
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var start := selector.call("get_chapter_start_button", FIRST_ID) as Button
	if start == null:
		return false
	# Use the real production focus/scroll path; never write scroll offsets.
	for attempt in range(12):
		if _loop_control_live(start):
			return await super._chapter_start_selected()
		var press := InputEventKey.new()
		press.keycode = KEY_TAB
		press.pressed = true
		Input.parse_input_event(press)
		await process_frame
		press = press.duplicate() as InputEventKey
		press.pressed = false
		Input.parse_input_event(press)
		await _frames(3)
		_detail_input_trace.append({"purpose": "normal_first_selector_tab_scroll_%d" % attempt, "route": "Input.parse_input_event Tab with production follow_focus", "target_has_focus": start.has_focus(), "target_rect": str(start.get_global_rect()), "live": _loop_control_live(start)})
	_fail("first chapter start is not reachable through bounded normal focus scrolling")
	return false

func _find_actual_own_card() -> Control:
	var rail := _screen.get("_hand_rail") as Control
	if rail == null:
		return null
	for child in rail.get_children():
		if child is Control and child.has_method("card_face") and child.has_method("payload") and child.has_method("presentation_data"):
			var face: Control = child.call("card_face")
			var payload: Dictionary = child.call("payload")
			if _loop_control_live(face) and str(payload.get("authority_zone", "")) == "general_hand":
				return child as Control
	return null


func _right_click_actual(control: Control, purpose: String) -> bool:
	if not is_instance_valid(control) or not _loop_control_live(control):
		return false
	var observed := {"down": 0, "up": 0}
	var on_gui := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
			var key := "down" if (event as InputEventMouseButton).pressed else "up"
			observed[key] = int(observed[key]) + 1
	control.gui_input.connect(on_gui)
	var position := control.get_global_rect().get_center()
	_push_mouse_motion(position, Vector2.ZERO)
	await _frames(3)
	var hovered := root.gui_get_hovered_control()
	var ready := hovered != null and (hovered == control or control.is_ancestor_of(hovered))
	if ready:
		for pressed in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = position
			event.global_position = position
			event.button_index = MOUSE_BUTTON_RIGHT
			event.button_mask = MOUSE_BUTTON_MASK_RIGHT if pressed else 0
			event.pressed = pressed
			Input.parse_input_event(event)
			await process_frame
	if is_instance_valid(control) and control.gui_input.is_connected(on_gui):
		control.gui_input.disconnect(on_gui)
	var accepted := ready and int(observed["down"]) == 1
	# Opening the new detail may legitimately route button-up to that panel.
	_detail_input_trace.append({"purpose": purpose, "route": "normal_Input.parse_input_event", "button": "right", "live_hover_before_down": ready, "source_down": observed["down"], "source_up": observed["up"], "release_dispatched": ready, "accepted": accepted})
	return accepted


func _wheel_down_actual(scroll: ScrollContainer) -> void:
	var position := scroll.get_global_rect().get_center()
	_push_mouse_motion(position, Vector2.ZERO)
	await process_frame
	var wheel := InputEventMouseButton.new()
	wheel.position = position
	wheel.global_position = position
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.factor = 3.0
	wheel.pressed = true
	Input.parse_input_event(wheel)
	await process_frame
	wheel = wheel.duplicate() as InputEventMouseButton
	wheel.pressed = false
	Input.parse_input_event(wheel)
	await process_frame
	_detail_expect(not Input.is_mouse_button_pressed(MOUSE_BUTTON_WHEEL_DOWN), "normal wheel release clears held-button state")


func _measure_label(label: Label, expected: String, face: Control, context: String) -> void:
	# Old small-card diagnostics remain visible but cannot veto this one-file
	# detail experiment before its actual detail is opened. No old PASS claim.
	var entry := {"context": context, "visible": is_instance_valid(label) and label.is_visible_in_tree(), "expected_nonempty": not expected.is_empty(), "legacy_contract_pass": false}
	if not is_instance_valid(label):
		_layout_legacy_faces.append(entry)
		return
	entry["full_text_retained"] = label.text == expected
	entry["untrimmed"] = label.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and label.max_lines_visible == -1
	entry["font_size"] = label.get_theme_font_size("font_size")
	entry["label_rect"] = str(label.get_global_rect())
	entry["card_rect"] = str(face.get_global_rect())
	var font := label.get_theme_font("font")
	var font_size := int(entry["font_size"])
	if font != null and font_size > 0:
		var paragraph := TextParagraph.new()
		paragraph.width = label.size.x
		paragraph.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		paragraph.line_spacing = float(label.get_theme_constant("line_spacing"))
		paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		paragraph.add_string(expected, font, font_size)
		var widest := 0.0
		for index in range(paragraph.get_line_count()):
			widest = maxf(widest, paragraph.get_line_width(index))
		entry["shaped_width"] = widest
		entry["shaped_height"] = paragraph.get_size().y
		entry["shape_fits"] = widest <= label.size.x + GEOMETRY_TOLERANCE and paragraph.get_size().y <= label.size.y + GEOMETRY_TOLERANCE
		entry["all_lines_visible"] = label.get_visible_line_count() == label.get_line_count() and label.get_line_count() > 0
		entry["enclosed_by_card"] = face.get_global_rect().grow(GEOMETRY_TOLERANCE).encloses(label.get_global_rect())
		entry["legacy_contract_pass"] = bool(entry["visible"]) and bool(entry["expected_nonempty"]) and bool(entry["full_text_retained"]) and bool(entry["untrimmed"]) and bool(entry["shape_fits"]) and bool(entry["all_lines_visible"]) and bool(entry["enclosed_by_card"])
	_layout_legacy_faces.append(entry)


func _read_only_state() -> Dictionary:
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	var facts := (snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var chapter := _chapter_snapshot()
	return {"hand_sha256": JSON.stringify(_json_safe(facts.get("hand", []))).sha256_text(), "own_assets": _chapter_local_assets(), "pending_public_ids": (_screen.get("_pending_public_card_instance_ids") as Dictionary).keys(), "owned_facilities": _loop_owned_facilities(), "objective": chapter.get("objective", {}), "progress": chapter.get("progress", {}), "phase": _loop_phase(), "batch": _loop_batch()}


func _detail_expect(condition: bool, message: String) -> bool:
	_detail_checks += 1
	if not condition:
		_fail(message)
	return condition


func _small_still(stage: String) -> void:
	if _loop_argument("--readability-stills", "false") != "true" or _detail_stills.size() >= 2:
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null:
		_fail("actual viewport still unavailable")
		return
	var path := _capture_root.path_join(stage + ".png")
	if FileAccess.file_exists(path) or image.save_png(path) != OK:
		_fail("actual viewport still could not be saved without replacement")
		return
	var bytes := FileAccess.get_file_as_bytes(path)
	_detail_stills.append({"stage": stage, "path": path, "bytes": bytes.size(), "width": image.get_width(), "height": image.get_height(), "evidence_kind": "actual_viewport_static_still_not_video"})

func _layout_measure_geometry(panel: PanelContainer, hand: Control, stage: String, require_compact_gain := true) -> void:
	if not _detail_expect(is_instance_valid(panel) and is_instance_valid(hand), stage + " actual reading controls exist"):
		return
	var actual := panel.get_global_rect()
	var viewport := root.get_visible_rect()
	var original := hand.get_global_rect().intersection(viewport).grow(-6.0)
	var map := _screen.call("_presentation_planet_map_view") as Control
	var compact := viewport.size == Vector2(1280.0, 800.0)
	var entry := {"stage": stage, "viewport": str(viewport), "actual_rect": str(actual), "old_hand_rect": str(original), "actual_height": actual.size.y, "old_hand_height": original.size.y, "height_gain": actual.size.y - original.size.y, "old_hand_enclosure": hand.get_global_rect().grow(GEOMETRY_TOLERANCE).encloses(actual), "old_map_nonoverlap": is_instance_valid(map) and not actual.intersects(map.get_global_rect()), "approved_map_occlusion_tradeoff": compact}
	_detail_expect(viewport.grow(GEOMETRY_TOLERANCE).encloses(actual), stage + " detail stays inside the actual viewport")
	if compact and require_compact_gain and _layout_mode == "candidate":
		_detail_expect(actual.size.x <= 400.0 + GEOMETRY_TOLERANCE and actual.size.x >= 240.0 - GEOMETRY_TOLERANCE, stage + " compact detail width follows its usable 240-400 bounds")
		_detail_expect(actual.size.y >= 160.0 - GEOMETRY_TOLERANCE and actual.size.y <= 360.0 + GEOMETRY_TOLERANCE, stage + " compact detail height follows its usable 160-360 bounds")
		_detail_expect(actual.size.y > original.size.y + GEOMETRY_TOLERANCE, stage + " compact reading is actually higher than the old hand-only rectangle; fallback is not improvement")
	elif not compact:
		_detail_expect(bool(entry["old_hand_enclosure"]), stage + " original full hand-enclosure contract remains")
		_detail_expect(bool(entry["old_map_nonoverlap"]), stage + " original map nonoverlap contract remains")
		_detail_expect(actual.position.distance_to(original.position) <= GEOMETRY_TOLERANCE and absf(actual.size.y - original.size.y) <= GEOMETRY_TOLERANCE and absf(actual.size.x - minf(520.0, original.size.x)) <= GEOMETRY_TOLERANCE, stage + " original algorithm's exact rectangle remains")
	entry["high_window_required"] = compact and require_compact_gain and _layout_mode == "candidate"
	entry["compact_fallback_observed"] = compact and actual.size.y <= original.size.y + GEOMETRY_TOLERANCE
	var protected_geometry: Array[Dictionary] = []
	for name in ["TrackPanel", "TargetPanel", "CurrentActionConfirmButton", "V074VirtualizedTargetRail", "V074TargetRailFloat", "PublicArrangementCardTablePopout", "PublicFloatingFrame"]:
		var control := _screen.find_child(name, true, false) as Control
		if not is_instance_valid(control):
			protected_geometry.append({"name": name, "available": false})
			continue
		var visible := control.is_visible_in_tree()
		var overlap := actual.intersects(control.get_global_rect())
		protected_geometry.append({"name": name, "available": true, "visible": visible, "rect": str(control.get_global_rect()), "detail_overlap": overlap})
		if visible:
			_detail_expect(not overlap, stage + " detail leaves visible " + name + " clear")
	entry["protected_geometry"] = protected_geometry
	_layout_geometry.append(entry)


func _layout_additional_read_checks() -> void:
	await _layout_actual_anonymous_detail()
	# Natural owned-card route: button, Escape and outside click close again.
	for method in ["button", "escape", "outside"]:
		var source := _find_actual_own_card()
		if not _detail_expect(source != null, "repeat " + method + " has a real visible owned source"):
			return
		var face := source.call("card_face") as Control
		if not _detail_expect(await _right_click_actual(face, "repeat_open_" + method), "repeat right pointer opens before " + method):
			return
		await _frames(3)
		var panel := ActualDetail.active_for(source)
		if not _detail_expect(is_instance_valid(panel), "repeat " + method + " panel exists"):
			return
		if method == "button":
			var close := panel.find_child("ReadableCardDetailCloseButton", true, false) as Button
			_detail_expect(close != null and await _loop_click(close, "repeat_close_button"), "repeat button click is received")
		elif method == "escape":
			for pressed in [true, false]:
				var key := InputEventKey.new()
				key.keycode = KEY_ESCAPE
				key.pressed = pressed
				Input.parse_input_event(key)
				await process_frame
		else:
			var tab := _visible_button("GeneralHandTabButton")
			_detail_expect(tab != null and not panel.get_global_rect().intersects(tab.get_global_rect()) and await _loop_click(tab, "repeat_outside_detail_to_general_tab"), "outside click closes and reaches its real existing button")
		await _frames(4)
		_detail_expect(not is_instance_valid(panel), "repeat " + method + " releases the old panel without leftovers")
		_layout_lifecycle.append({"case": "repeat_" + method, "natural_gui": true, "panel_freed": not is_instance_valid(panel)})
	# Malformed anonymous display DTOs are component-only negative inputs. They
	# do not become cards or leak into Main, and are not natural public evidence.
	var expected := ActualDetail.authorized_text({"name": "匿名牌", "type": "牌背"})
	for back in [{"name": "匿名牌", "type": "secret-type"}, {"name": "secret-name", "type": "牌背"}]:
		var malformed: Dictionary = back.duplicate(true)
		for field in ["cost", "full_effect", "effect", "target", "target_type", "source_id", "instance_id", "definition_id", "requirement", "disabled_reason"]:
			malformed[field] = "LAYOUT_ANONYMOUS_SECRET_SENTINEL"
		var text := ActualDetail.authorized_text(malformed)
		_detail_expect(text == expected and not text.contains("LAYOUT_ANONYMOUS_SECRET_SENTINEL"), "component anonymous guard keeps malformed private fields hidden")
		_layout_anonymous_component_checks += 1
	# There is no normal whole-HandScroll hide button in this Main. This case
	# changes only actual Control visibility, restores it, and is clearly
	# lifecycle stress rather than a natural player gesture or authority write.
	var source := _find_actual_own_card()
	if not _detail_expect(source != null, "hidden-hand lifecycle has a real owned source"):
		return
	var face := source.call("card_face") as Control
	var dto: Dictionary = source.call("presentation_data")
	var hand := _screen.find_child("HandScroll", true, false) as Control
	if not _detail_expect(is_instance_valid(hand) and await _right_click_actual(face, "hidden_hand_open_before_stress"), "real pointer opens before hidden-hand UI stress"):
		return
	await _frames(3)
	var panel := ActualDetail.active_for(source)
	var was_visible := hand.visible
	var expect_hidden_guard := (_layout_mode == "candidate" and root.get_visible_rect().size == Vector2(1280.0, 800.0)) or (is_instance_valid(panel) and bool(panel.get("_readable_profile")))
	hand.hide()
	await _frames(4)
	var closed := not is_instance_valid(panel)
	var blocked_open := ActualDetail.open_for(source, dto) == null
	hand.visible = was_visible
	await _frames(6)
	if expect_hidden_guard:
		_detail_expect(closed and blocked_open, "guarded hidden-hand UI lifecycle closes the panel and prevents opening")
	# The legacy non-readable 1600 branch is intentionally unchanged; record
	# its observed behavior rather than claim this one-file draft repairs it.
	ActualDetail.close_for(source)
	await _frames(3)
	_layout_lifecycle.append({"case": "whole_hand_visibility", "natural_gui": false, "ui_only_mutation_restored": hand.visible == was_visible, "authority_write": false, "closed": closed, "open_blocked": blocked_open, "close_guard_required_by_this_candidate": expect_hidden_guard, "legacy_1600_behavior_unchanged_not_a_new_privacy_pass": not expect_hidden_guard})
	_detail_expect(hand.visible == was_visible, "hidden-hand UI state is precisely restored")
	if _loop_argument("--layout-skip-resize", "false") != "true":
		# Resize only this QA process, restore the requested viewport before ending.
		source = _find_actual_own_card()
		if not _detail_expect(source != null, "resize round trip has a real owned source"):
			return
		face = source.call("card_face") as Control
		if not _detail_expect(await _right_click_actual(face, "resize_roundtrip_detail_open"), "normal pointer opens before QA window resize"):
			return
		await _frames(3)
		panel = ActualDetail.active_for(source)
		var original_size := root.size
		var original_scale := root.content_scale_size
		var other := Vector2i(1600, 960) if original_size == Vector2i(1280, 800) else Vector2i(1280, 800)
		root.size = other
		root.content_scale_size = other
		await _frames(10)
		_layout_measure_geometry(panel, hand, "resized_other_size")
		root.size = original_size
		root.content_scale_size = original_scale
		await _frames(10)
		_layout_measure_geometry(panel, hand, "restored_requested_size")
		var close := panel.find_child("ReadableCardDetailCloseButton", true, false) as Button if is_instance_valid(panel) else null
		_detail_expect(close != null and await _loop_click(close, "resize_roundtrip_detail_close"), "normal close works after resizing and restoring")
		await _frames(3)
		_detail_expect(not is_instance_valid(panel) and root.size == original_size and root.content_scale_size == original_scale, "QA window and panel state restore after round trip")
	else:
		_layout_lifecycle.append({"case": "resize_round_trip", "covered": false, "reason": "separate fresh-1280 recovery run; full resize failures retained in earlier run"})
	# Normal tab switches exercise source destruction rather than whole-hand
	# hide. The new own card must use the same normal reading route afterward.
	source = _find_actual_own_card()
	if not _detail_expect(source != null, "owner-exit GUI has a real owned source"):
		return
	face = source.call("card_face") as Control
	if not _detail_expect(await _right_click_actual(face, "owner_exit_detail_open"), "normal pointer opens before owner-exit GUI"):
		return
	await _frames(3)
	panel = ActualDetail.active_for(source)
	var commodity := _visible_button("CommodityHandTabButton")
	var general := _visible_button("GeneralHandTabButton")
	_layout_lifecycle.append({"case": "commodity_tab_geometry_before_click", "viewport_rect": str(root.get_visible_rect()), "control_available": is_instance_valid(commodity), "control_rect": str(commodity.get_global_rect()) if is_instance_valid(commodity) else "", "entire_control_live": _loop_control_live(commodity) if is_instance_valid(commodity) else false})
	_detail_expect(commodity != null and await _loop_click(commodity, "normal_commodity_tab_for_owner_exit"), "normal commodity tab accepts its own click")
	await _frames(6)
	_detail_expect(not is_instance_valid(panel), "normal category rebuilding destroys the old owner and releases detail")
	_detail_expect(general != null and await _loop_click(general, "normal_general_tab_after_owner_exit"), "normal general tab restores actual private hand")
	await _frames(6)
	_layout_lifecycle.append({"case": "normal_tab_source_exit", "natural_gui": true, "panel_freed": not is_instance_valid(panel), "new_own_source_available": _find_actual_own_card() != null})
	await _layout_public_drawer_check()

func _layout_public_drawer_check() -> void:
	var handle := _visible_button("PublicArrangementDrawerHandle")
	if handle == null:
		_layout_lifecycle.append({"case": "public_drawer_normal_toggle", "covered": false, "reason": "real visible drawer handle unavailable"})
		return
	if not _detail_expect(await _loop_click(handle, "normal_public_drawer_open_for_reading_bounds"), "existing public drawer handle receives its actual normal click"):
		return
	await _frames(6)
	var source := _find_actual_own_card()
	if not _detail_expect(source != null, "expanded public drawer leaves an actual owned reading source reachable"):
		return
	var face := source.call("card_face") as Control
	if not _detail_expect(await _right_click_actual(face, "normal_detail_with_existing_public_drawer"), "actual owned-card right click works with the public drawer expanded"):
		return
	await _frames(6)
	var panel := ActualDetail.active_for(source)
	var hand := _screen.find_child("HandScroll", true, false) as Control
	# A protected public drawer may legitimately force the old hand rectangle.
	# Record that as no high-window improvement, never an unconditional gain.
	_layout_measure_geometry(panel, hand, "actual_public_drawer_open", false)
	var drawer := _screen.find_child("PublicArrangementCardTablePopout", true, false) as Control
	_layout_lifecycle.append({"case": "public_drawer_normal_toggle", "covered": is_instance_valid(drawer) and drawer.is_visible_in_tree(), "natural_gui": true, "drawer_rect": str(drawer.get_global_rect()) if is_instance_valid(drawer) else "", "reader_panel_present": is_instance_valid(panel)})
	var close := panel.find_child("ReadableCardDetailCloseButton", true, false) as Button if is_instance_valid(panel) else null
	_detail_expect(close != null and await _loop_click(close, "normal_detail_close_with_public_drawer"), "actual detail close remains reachable with public drawer")
	await _frames(4)
	if is_instance_valid(drawer) and drawer.is_visible_in_tree():
		var toggle := drawer.find_child("PopoutToggle", true, false) as Button
		_detail_expect(toggle != null and await _loop_click(toggle, "normal_public_drawer_collapse_after_reading"), "existing public drawer closes using its normal toggle")
		await _frames(4)
	_detail_expect(not is_instance_valid(panel), "public drawer check leaves no detail panel behind")



func _layout_legal_recovery_after_close() -> void:
	var before := _loop_plays.size()
	var input_before := _input_trace.size()
	var receipts_before := _loop_receipts.size()
	_detail_expect(_loop_phase() == "submission", "read-only layout checks leave the normal submission phase")
	var attempted := await _loop_try_play(_loop_batch())
	var accepted := _loop_plays.size() == before + 1
	var row: Dictionary = _loop_plays.back().duplicate(true) if accepted else {}
	_detail_expect(attempted and accepted and str(row.get("domain", "")) == "facility", "after closing the reader, real legal Starter drag, target choice and confirm receives its accepted receipt")
	_layout_recovery = {"normal_gui_route": true, "accepted": accepted, "queued_not_resolved": true, "play": row, "new_pointer_actions": _input_trace.size() - input_before, "new_application_receipts": _loop_receipts.size() - receipts_before, "post_action_state": _read_only_state(), "scope": "legal_target_and_confirm_recovery_only_not_a_full_loop"}



func _finish() -> void:
	if _finished:
		return
	_finished = true
	if not _failures.is_empty():
		_detail_status = "FAIL"
	var manifest := {"schema": "V076TemporaryCardDetailLayoutExperimentV2", "status": _detail_status, "main_scene": MAIN_SCENE, "window_size": _chapter_visual_size, "headed": DisplayServer.get_name() != "headless", "scope": "temporary_one_file_detail_geometry_and_legal_target_recovery_not_small_card_repair", "normal_main_entry": true, "normal_pointer_automation": true, "natural_complete_loop": false, "human_green": false, "visual_acceptance": false, "production_green": false, "experiment_mode": _layout_mode, "old_driver_unchanged": true, "old_1280_layout_contract_pass_claimed": false, "old_small_card_name_cost_contract_pass_claimed": false, "legacy_small_card_diagnostics": _layout_legacy_faces, "reading_geometry": _layout_geometry, "reading_lifecycle": _layout_lifecycle, "anonymous_negative_inputs_component_only": _layout_anonymous_component_checks, "natural_anonymous_public_detail_checked": false, "legal_target_recovery_after_close": _layout_recovery, "fixture_card_count": 0, "direct_gameplay_command_count": 0, "direct_authority_write_count": 0, "operating_system_input_count": 0, "checks": _detail_checks + _chapter_checks, "passed_checks": _detail_checks + _chapter_checks - _failures.size(), "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "actual_label_measurements": _detail_measurements, "detail_pointer_input": _detail_input_trace, "main_pointer_input": _input_trace, "state_before": _detail_state_before, "state_after": _detail_state_after, "actual_viewport_stills": _detail_stills, "failures": _failures}
	manifest["resize_round_trip_intentionally_skipped"] = _loop_argument("--layout-skip-resize", "false") == "true"
	manifest["natural_anonymous_public_detail_checked"] = _layout_lifecycle.any(func(item: Dictionary) -> bool: return str(item.get("case", "")) == "actual_anonymous_public_detail" and bool(item.get("anonymous_only", false)))
	manifest["source_hashes"] = {
		"detail_disk": FileAccess.get_sha256("res://scripts/ui/v076/v076_readable_card_detail.gd").to_upper(),
		"detail_loaded": (ActualDetail as Script).source_code.sha256_text().to_upper(),
		"runtime_disk": FileAccess.get_sha256("res://scripts/v075_runtime/v075_runtime_owner.gd").to_upper(),
		"runtime_loaded": (_runtime.get_script() as Script).source_code.sha256_text().to_upper() if is_instance_valid(_runtime) else "",
	}
	var encoded := JSON.stringify(_json_safe(manifest), "\t") + "\n"
	if encoded.to_utf8_buffer().size() > MAX_LIGHT_REPORT_BYTES:
		_fail("readability report exceeded the small-file cap")
		_detail_status = "FAIL"
	elif not _capture_root.is_empty():
		var output := FileAccess.open(_capture_root.path_join("manifest.json"), FileAccess.WRITE)
		if output == null:
			_fail("small readability manifest could not be written")
			_detail_status = "FAIL"
		else:
			output.store_string(encoded)
			output.close()
	print("V076_NATURAL_CARD_DETAIL|status=%s|checks=%d|failures=%d|window=%s|elapsed_msec=%d|visual_acceptance=false|human_green=false" % [_detail_status, _detail_checks + _chapter_checks, _failures.size(), str(_chapter_visual_size), Time.get_ticks_msec() - _started_msec])
	if is_instance_valid(current_scene):
		var ending := current_scene
		current_scene = null
		ending.queue_free()
	await _frames(2)
	quit(0 if _detail_status == "PASS" and _failures.is_empty() else 1)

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


func _layout_actual_anonymous_detail() -> void:
	var arrangement := _screen.find_child("CentralPublicActionArrangement", true, false) as Control

	if is_instance_valid(arrangement) and not bool(arrangement.get("_popout_expanded")):
		var handle := _visible_button("PublicArrangementDrawerHandle")
		if handle != null:
			_detail_expect(await _loop_click(handle, "actual_anonymous_public_drawer_open"), "anonymous preview opens the actual public drawer through its existing GUI")
			await _frames(4)
	var wrappers: Array[Node] = arrangement.find_children("*", "", true, false) if is_instance_valid(arrangement) else []
	var source: Control
	var face: Control
	var dto: Dictionary = {}
	var visible_rect := Rect2()
	for wrapper: Node in wrappers:
		if not wrapper is Control or not wrapper.has_method("presentation_data") or not wrapper.has_method("card_face"):
			continue
		var data: Dictionary = wrapper.call("presentation_data")
		if str(data.get("name", "")) != "\u533f\u540d\u724c" and str(data.get("type", "")) != "\u724c\u80cc":
			continue
		var actual_face: Control = wrapper.call("card_face")
		if not is_instance_valid(actual_face) or not actual_face.is_visible_in_tree():
			continue
		var area := actual_face.get_global_rect().intersection(root.get_visible_rect())
		var cursor: Node = actual_face.get_parent()
		while cursor != null:
			if cursor is Control and (cursor as Control).clip_contents:
				area = area.intersection((cursor as Control).get_global_rect())
			cursor = cursor.get_parent()
		area = area.grow(-2.0)
		if area.size.x < 16.0 or area.size.y < 16.0:
			continue
		source = wrapper as Control
		face = actual_face
		dto = data
		visible_rect = area
		break
	if not _detail_expect(is_instance_valid(source) and is_instance_valid(face), "real public rail exposes a visible anonymous card without card injection"):
		return
	var observed := {"down": 0, "up": 0}
	var on_gui := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
			var key := "down" if (event as InputEventMouseButton).pressed else "up"
			observed[key] = int(observed[key]) + 1
	face.gui_input.connect(on_gui)
	_push_mouse_motion(visible_rect.get_center(), Vector2.ZERO)
	await _frames(3)
	var hovered := root.gui_get_hovered_control()
	var actual_hover := is_instance_valid(hovered) and (hovered == face or face.is_ancestor_of(hovered))
	if actual_hover:
		for pressed in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = visible_rect.get_center()
			event.global_position = event.position
			event.button_index = MOUSE_BUTTON_RIGHT
			event.button_mask = MOUSE_BUTTON_MASK_RIGHT if pressed else 0
			event.pressed = pressed
			Input.parse_input_event(event)
			await process_frame
	if is_instance_valid(face) and face.gui_input.is_connected(on_gui):
		face.gui_input.disconnect(on_gui)
	await _frames(3)
	var panel := ActualDetail.active_for(source)
	var body := panel.find_child("ReadableCardDetailBody", true, false) as Label if is_instance_valid(panel) else null
	var expected := ActualDetail.authorized_text(dto)
	var anonymous_only := body != null and body.text == expected and body.text.begins_with("\u533f\u540d\u724c")
	_detail_expect(actual_hover and int(observed["down"]) == 1 and is_instance_valid(panel), "real clipped public-card right click reaches production GUI and opens detail")
	_detail_expect(anonymous_only, "actual anonymous public DTO displays only the existing anonymous guard text")
	var close := panel.find_child("ReadableCardDetailCloseButton", true, false) as Button if is_instance_valid(panel) else null
	_detail_expect(close != null and await _loop_click(close, "actual_anonymous_public_detail_close"), "real anonymous detail close button remains reachable")
	await _frames(3)
	_detail_expect(not is_instance_valid(panel), "real anonymous detail closes without a lingering panel")
	_layout_lifecycle.append({"case": "actual_anonymous_public_detail", "natural_gui": true, "injected_cards": 0, "dto_name": dto.get("name"), "dto_type": dto.get("type"), "actual_visible_face_rect": str(visible_rect), "source_right_gui_events": observed, "anonymous_only": anonymous_only, "panel_freed": not is_instance_valid(panel)})
