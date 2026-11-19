extends "res://tests/v076_natural_first_chapter_capture.gd"

## One fresh production Main and legal chapter start, then read-only actual UI.
## No full-batch loop, purchases, grants, injected cards, direct commands, or
## operating-system input. Headed Hidden execution is supported by the runner.
const ActualDetail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")
const MAX_LIGHT_REPORT_BYTES := 65536
const GEOMETRY_TOLERANCE := 1.0

var _detail_checks := 0
var _detail_measurements: Array[Dictionary] = []
var _detail_input_trace: Array[Dictionary] = []
var _detail_stills: Array[Dictionary] = []
var _detail_keyboard: Dictionary = {}
var _detail_state_before: Dictionary = {}
var _detail_state_after: Dictionary = {}
var _detail_status := "INCOMPLETE"


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 90000
	_loop_phase_budget_ms = 30000
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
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
	_detail_expect(hand != null and hand.get_global_rect().grow(GEOMETRY_TOLERANCE).encloses(panel.get_global_rect()), "detail stays within the production hand area")
	_detail_expect(root.get_visible_rect().grow(GEOMETRY_TOLERANCE).encloses(panel.get_global_rect()), "detail stays within the requested viewport")
	var map := _screen.call("_presentation_planet_map_view") as Control
	_detail_expect(map != null and not panel.get_global_rect().intersects(map.get_global_rect()), "detail does not overlap the actual legal map-target surface")
	var confirm := _screen.find_child("CurrentActionConfirmButton", true, false) as Control
	_detail_expect(confirm != null and not panel.get_global_rect().intersects(confirm.get_global_rect()), "detail does not overlap the existing confirmation control")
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
	if _failures.is_empty():
		await _check_keyboard_detail(source, payload)
	_detail_state_after = _read_only_state()
	_detail_expect(_detail_state_before == _detail_state_after, "read, scroll, close and reopen preserve own hand/assets/queued cards/objective/progress")
	_detail_expect(_loop_plays.is_empty() and _loop_purchases.is_empty() and _loop_resolutions.is_empty(), "reading issues no gameplay card/purchase action or resolution")
	_detail_status = "PASS" if _failures.is_empty() else "FAIL"
	await _finish()


func _detail_key(keycode: Key, pressed: bool, shift := false) -> void:
	var key := InputEventKey.new()
	key.window_id = root.get_window_id()
	key.keycode = keycode
	key.physical_keycode = keycode
	key.pressed = pressed
	key.shift_pressed = shift
	Input.parse_input_event(key)
	await process_frame


func _detail_tap(keycode: Key, shift := false) -> void:
	await _detail_key(keycode, true, shift)
	await _detail_key(keycode, false, shift)


func _check_keyboard_detail(source: Control, payload: Dictionary) -> void:
	_push_mouse_motion(Vector2(4, 4), Vector2.ZERO)
	await _frames(2)
	var id := str(payload.get("instance_id", ""))
	var visited := false
	for backwards in [false, true]:
		for _step in range(96):
			await _detail_tap(KEY_TAB, backwards)
			if root.gui_get_focus_owner() == source:
				visited = true
				break
		if visited:
			break
	if not _detail_expect(visited and not id.is_empty() and _screen.call("_hand_card_control_by_id", id) == source, "Tab reaches the same physical hand card after pointer inspection"):
		return
	var activation_before := int(_screen.get("_hand_card_activation_count"))
	var selection_before := str(_screen.get("_selected_card_id"))
	var receipts_before := _loop_receipts.size()
	await _detail_key(KEY_SHIFT, true, true)
	await _detail_tap(KEY_F10, true)
	await _detail_key(KEY_SHIFT, false)
	await _frames(2)
	var panel := ActualDetail.active_for(source)
	if not _detail_expect(is_instance_valid(panel) and panel.is_visible_in_tree() and panel.get("_source_instance_id") == source.get_instance_id(), "Shift+F10 opens the owned card's actual detail"):
		return
	var scroll := panel.find_child("ReadableCardDetailScroll", true, false) as ScrollContainer
	if not _detail_expect(scroll != null and root.gui_get_focus_owner() == scroll, "keyboard inspection moves focus into the readable detail"):
		return
	var start_offset := scroll.scroll_vertical
	await _detail_tap(KEY_PAGEDOWN)
	await _frames(2)
	var end_offset := scroll.scroll_vertical
	_detail_expect(end_offset > start_offset, "Page Down advances the actual detail scroll position")
	await _detail_tap(KEY_ENTER)
	var reading: bool = is_instance_valid(panel) and panel.is_visible_in_tree() and root.gui_get_focus_owner() == scroll
	_detail_expect(reading and _screen.get("_hand_card_activation_count") == activation_before and _screen.get("_selected_card_id") == selection_before and _loop_receipts.size() == receipts_before, "Enter in the reading area neither activates the hand card nor submits an action")
	await _detail_tap(KEY_ESCAPE)
	await _frames(2)
	var owner := root.gui_get_focus_owner()
	var returned: bool = is_instance_valid(owner) and owner == _screen.call("_hand_card_control_by_id", id)
	_detail_expect(ActualDetail.active_for(source) == null and returned, "Escape closes keyboard detail and restores the same hand card")
	_detail_keyboard = {"source_id": id, "tab_reached": visited, "page_from": start_offset, "page_to": end_offset,
		"enter_retained_reading_focus": reading, "activation_before": activation_before, "activation_after": _screen.get("_hand_card_activation_count"),
		"receipt_delta": _loop_receipts.size() - receipts_before, "returned_to_source": returned}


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
	if not _detail_expect(label != null and label.is_visible_in_tree(), context + " uses its visible real Label"):
		return
	_detail_expect(label.text == expected and not expected.is_empty(), context + " retains the complete card string")
	_detail_expect(label.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and label.max_lines_visible == -1, context + " does not trim or hide lines")
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	if not _detail_expect(font != null and font_size > 0, context + " has an actual measurable font"):
		return
	var paragraph := TextParagraph.new()
	paragraph.width = label.size.x
	paragraph.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	paragraph.line_spacing = float(label.get_theme_constant("line_spacing"))
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(expected, font, font_size)
	var widest := 0.0
	for index in range(paragraph.get_line_count()):
		widest = maxf(widest, paragraph.get_line_width(index))
	_detail_expect(widest <= label.size.x + GEOMETRY_TOLERANCE and paragraph.get_size().y <= label.size.y + GEOMETRY_TOLERANCE, context + " shaped width and height fit its actual rectangle")
	_detail_expect(label.get_visible_line_count() == label.get_line_count() and label.get_line_count() > 0, context + " exposes every shaped line")
	_detail_expect(face.get_global_rect().grow(GEOMETRY_TOLERANCE).encloses(label.get_global_rect()), context + " stays inside the actual card")
	_detail_measurements.append({"context": context, "text": expected, "font_size": font_size, "unwrapped_width": font.get_string_size(expected, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, "shaped_width": widest, "shaped_height": paragraph.get_size().y, "label_rect": str(label.get_global_rect()), "card_rect": str(face.get_global_rect())})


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


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if not _failures.is_empty():
		_detail_status = "FAIL"
	var manifest := {"schema": "V076NaturalCardDetailReadabilityV1", "status": _detail_status, "main_scene": MAIN_SCENE, "window_size": _chapter_visual_size, "headed": DisplayServer.get_name() != "headless", "scope": "one_real_genesis_private_hand_detail_only", "normal_main_entry": true, "normal_pointer_automation": true, "natural_complete_loop": false, "human_green": false, "visual_acceptance": false, "production_green": false, "fixture_card_count": 0, "direct_gameplay_command_count": 0, "direct_authority_write_count": 0, "operating_system_input_count": 0, "checks": _detail_checks + _chapter_checks, "passed_checks": _detail_checks + _chapter_checks - _failures.size(), "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "actual_label_measurements": _detail_measurements, "detail_pointer_input": _detail_input_trace, "detail_keyboard": _detail_keyboard, "main_pointer_input": _input_trace, "state_before": _detail_state_before, "state_after": _detail_state_after, "actual_viewport_stills": _detail_stills, "failures": _failures}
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
