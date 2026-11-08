extends "res://tests/v076_natural_local_army_bounded_recovery_export_capture.gd"

## Adds presentation-only checks after the frozen C4 real purchase/draw/fee/
## damage/withdrawal, original window recovery and same-world public batch.
## All gameplay routes, budgets and original acceptance checks are inherited.
const ReadabilityDetail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")
const RD_BINDINGS := {
	"scripts/ui/v076/v076_chapter_goal_readable_layout.gd": "FF81AD7ACB0149A312832B1B5736F924F0EAEBB9C770941CBE846C9A70A7AD6C",
	"scripts/CardUI.gd": "6FE462F252C521819445F41C64339F46806195A904EB8E92BE6E9FC444320A57",
	"scripts/ui/v076/v076_readable_card_detail.gd": "0C9937B4E4DE5B7215FCBAD5561F1610A8A61C0661DF4FF1BD339D6F17FEFD89",
}
var _rd_stills: Array[Dictionary] = []
var _rd_events: Array[Dictionary] = []
var _rd_click_stage := ""
var _rd_control_ref: WeakRef
var _rd_input_rows: Array[Dictionary] = []


func _run() -> void:
	for path: String in RD_BINDINGS:
		if FileAccess.get_sha256("res://" + path).to_upper() != str(RD_BINDINGS[path]):
			_fail("current readability source binding differs: " + path)
	if not _failures.is_empty():
		await _finish()
		return
	await super._run()


func _chapter_bind_main() -> bool:
	var bound := super._chapter_bind_main()
	for path: String in RD_BINDINGS:
		_x_sources[path] = str(RD_BINDINGS[path])
	return bound


func _loop_click(control: Control, purpose: String, require_pressed: bool = true, card_id: String = "", target: Dictionary = {}, purchase_source: Dictionary = {}, purchase_receipt_start: int = -1) -> bool:
	if not purpose.begins_with("normal_readability_"):
		return await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)
	_rd_click_stage = purpose
	_rd_control_ref = weakref(control) if is_instance_valid(control) else null
	_rd_note_input("before_original_click")
	var ok := await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)
	_rd_note_input("after_original_click")
	if not ok:
		_x_recovery["readability_input_diagnostic"] = _rd_input_rows.duplicate(true)
		_x_recovery["readability_failure_stage"] = purpose
		_fail("actual readability GUI click failed at " + purpose)
		print("V076_READABILITY_INPUT_FAILURE|stage=" + purpose)
	_rd_click_stage = ""
	_rd_control_ref = null
	return ok


func _push_mouse_button(position: Vector2, pressed: bool) -> void:
	if not _rd_click_stage.is_empty():
		_rd_note_input("before_parse_down" if pressed else "before_parse_up", position)
	super._push_mouse_button(position, pressed)
	if not _rd_click_stage.is_empty():
		_rd_note_input("after_parse_down" if pressed else "after_parse_up", position)


func _rd_note_input(stage: String, pointer := Vector2(-999.0, -999.0)) -> void:
	if _rd_input_rows.size() >= 48:
		_fail("readability diagnostic exceeded its fixed small row bound")
		return
	var requested := _rd_control_ref.get_ref() as Control if _rd_control_ref != null else null
	var hovered := root.gui_get_hovered_control()
	var focus := root.gui_get_focus_owner()
	var focused_window := Window.get_focused_window()
	var layout := _chapter_coordinator.get("_goal_readable_layout") as Control if is_instance_valid(_chapter_coordinator) else null
	var public_rail := _screen.get("_central_public_action_arrangement") as Control if is_instance_valid(_screen) else null
	var windows: Array[Dictionary] = []
	if is_instance_valid(_application):
		for node: Node in _application.find_children("*", "Window", true, false):
			if windows.size() >= 32:
				_fail("readability window diagnostic exceeded its small fixed bound")
				break
			var window := node as Window
			windows.append({"name": str(window.name), "instance_id": window.get_instance_id(),
				"visible": window.visible, "position": _json_safe(window.position), "size": _json_safe(window.size),
				"exclusive": window.exclusive, "is_embedded": window.is_embedded(),
				"root_rect": _fourth_rect_data(Rect2(Vector2(window.position), Vector2(window.size)))})
	var row := {
		"stage": stage, "click_purpose": _rd_click_stage, "frame": Engine.get_process_frames(),
		"pointer": _json_safe(pointer), "input_handled_now": root.is_input_handled(),
		"root_mouse_position": _json_safe(root.get_mouse_position()), "root_gui_dragging": root.gui_is_dragging(),
		"left_pressed": Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT),
		"right_pressed": Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT),
		"wheel_down_pressed": Input.is_mouse_button_pressed(MOUSE_BUTTON_WHEEL_DOWN),
		"requested": _rd_control_row(requested), "hovered": _rd_control_row(hovered), "gui_focus": _rd_control_row(focus),
		"focused_window": {"name": str(focused_window.name), "visible": focused_window.visible,
			"instance_id": focused_window.get_instance_id(), "exclusive": focused_window.exclusive} if is_instance_valid(focused_window) else {},
		"goal": layout.call("layout_snapshot") if is_instance_valid(layout) else {},
		"public_drawer": {"expanded": public_rail.get("_popout_expanded"), "reason": public_rail.get("_last_user_toggle_reason"),
			"rect": _fourth_rect_data(public_rail.call("drawer_global_rect"))} if is_instance_valid(public_rail) else {},
		"screen_blocks_input": _screen.call("_v076_screen_steps_blocks_input") if is_instance_valid(_screen) else null,
		"screen_input_hold": _screen.get("_v076_screen_steps_input_hold") if is_instance_valid(_screen) else null,
		"actual_phase": _flow.call("runtime_phase") if is_instance_valid(_flow) else "unavailable",
		"tree_windows_including_hidden_result": windows,
	}
	_rd_input_rows.append(row)
	print("V076_READABILITY_INPUT_DIAGNOSTIC|" + JSON.stringify(_json_safe(row)))


func _rd_control_row(control: Control) -> Dictionary:
	if not is_instance_valid(control):
		return {"exists": false}
	return {"exists": true, "path": str(control.get_path()), "class": control.get_class(),
		"instance_id": control.get_instance_id(), "visible": control.is_visible_in_tree(),
		"rect": _fourth_rect_data(control.get_global_rect()), "mouse_filter": control.mouse_filter,
		"viewport_instance_id": control.get_viewport().get_instance_id(),
		"disabled": control.disabled if control is Button else null,
		"loop_control_live": _loop_control_live(control)}


func _x_restore_and_play() -> bool:
	if not await super._x_restore_and_play():
		return false
	var before := _x_authority()
	var progress := (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var selected_id := str(_screen.get("_selected_card_id"))
	var layout := _chapter_coordinator.get("_goal_readable_layout") as Control
	if not _chapter_expect(is_instance_valid(layout), "current normal-mode goal layout exists"):
		return false
	var toggle := layout.find_child("ChapterGoalToggleButton", true, false) as Button
	var close := layout.find_child("ChapterGoalCloseButton", true, false) as Button
	var goal_scroll := layout.find_child("ChapterGoalScroll", true, false) as ScrollContainer
	var goal := _chapter_coordinator.get("_goal_text") as Label
	var abort := _chapter_coordinator.call("abort_button") as Button
	var snapshot: Dictionary = layout.call("layout_snapshot")
	var planet := _screen.get_node_or_null("RootMargin/Shell/TableArea/PlanetBoard") as Control
	var viewport := root.get_visible_rect()
	var current_goal_text := goal.text if is_instance_valid(goal) else ""
	if not _chapter_expect(OS.get_environment("V076_EXPANDED_PLAYFIELD_LAYOUT") == "0"
		and bool(snapshot.get("compact_goal_enabled", false))
		and not bool(snapshot.get("candidate_enabled", true))
		and not bool(snapshot.get("expanded", true))
		and toggle != null and toggle.is_visible_in_tree()
		and abort != null and abort.is_visible_in_tree()
		and viewport.encloses(toggle.get_global_rect())
		and viewport.encloses(abort.get_global_rect())
		and planet != null and not toggle.get_global_rect().intersects(planet.get_global_rect())
		and not abort.get_global_rect().intersects(planet.get_global_rect())
		and toggle.text.contains("购入") and toggle.text.contains("抽回"),
		"normal flag 0 shows chapter progress and End practice above the map, collapsed"):
		return false
	await _rd_still("04-readable-goal-collapsed-map.png")
	if not await _loop_click(toggle, "normal_readability_expand_chapter_goal"):
		return false
	await _frames(3)
	snapshot = layout.call("layout_snapshot")
	if not _chapter_expect(bool(snapshot.get("expanded", false)) and bool(snapshot.get("detail_visible", false))
		and goal_scroll != null and goal_scroll.is_visible_in_tree()
		and goal.text == current_goal_text and viewport.encloses(snapshot.get("detail_rect", Rect2())),
		"real goal button expands unchanged complete chapter text within viewport"):
		return false
	if not await _rd_scroll_to_bottom(goal_scroll, "normal_readability_goal_scroll"):
		return false
	await _rd_still("05-readable-goal-expanded.png")
	if close == null or not await _loop_click(close, "normal_readability_close_chapter_goal"):
		return false
	await _frames(2)
	if not _chapter_expect(not bool((layout.call("layout_snapshot") as Dictionary).get("expanded", true))
		and abort.is_visible_in_tree(), "goal closes without hiding End practice"):
		return false
	var rail := _screen.get("_hand_rail") as Control
	var card: Control
	if is_instance_valid(rail):
		for item: Node in rail.get_children():
			if item is Control and (item as Control).is_visible_in_tree() and item.has_method("presentation_data"):
				card = item as Control
				break
	if not _chapter_expect(is_instance_valid(card), "a real surviving own hand card can be inspected"):
		return false
	var face := card.get_node_or_null("CardFace") as Control
	var hint := face.find_child("CardDetailHint", true, false) as Label if is_instance_valid(face) else null
	var hand := _screen.get_node_or_null("RootMargin/Shell/DockPanel/DockMargin/DockRows/DockBody/HandScroll") as Control
	if not _chapter_expect(hint != null and hint.is_visible_in_tree() and hint.text == "预览 · 右键全文"
		and viewport.encloses(hint.get_global_rect()) and hand != null
		and face.get_global_rect().encloses(hint.get_global_rect())
		and hand.get_global_rect().encloses(hint.get_global_rect()),
		"real card's full-text hint fits inside its own face and hand clipping area"):
		return false
	var data: Dictionary = card.call("presentation_data")
	var full_effect := str(data.get("full_effect", ""))
	var requirement := str(data.get("requirement", ""))
	var cost := str(data.get("cost", ""))
	var name := face.find_child("NameLabel", true, false) as Label
	var cost_label := face.find_child("CostLabel", true, false) as Label
	var rank := face.find_child("StatLabel", true, false) as Label
	if not _chapter_expect(name != null and cost_label != null and rank != null
		and name.text == str(data.get("name", "")) and cost_label.text == cost
		and not name.text.is_empty() and not cost.is_empty() and not rank.text.is_empty()
		and name.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING
		and cost_label.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING,
		"real own card keeps complete name and typed cost"):
		return false
	for label: Label in [name, cost_label, rank]:
		if not _chapter_expect(face.get_global_rect().encloses(label.get_global_rect())
			and hand.get_global_rect().encloses(label.get_global_rect()),
			"real own card title, cost and footer fit inside face and hand: " + str(label.name)):
			return false
	if not _chapter_expect(not full_effect.is_empty() and not requirement.is_empty()
		and full_effect != str(data.get("summary", "")),
		"real own card carries distinct complete effect and requirement, beyond its preview"):
		return false
	var expected := ReadabilityDetail.authorized_text(data)
	if not await _rd_right_click(face):
		return false
	await _frames(3)
	var panel := ReadabilityDetail.active_for(card) as Control
	var body := panel.find_child("ReadableCardDetailBody", true, false) as Label if is_instance_valid(panel) else null
	var card_scroll := panel.find_child("ReadableCardDetailScroll", true, false) as ScrollContainer if is_instance_valid(panel) else null
	if not _chapter_expect(is_instance_valid(panel) and panel.is_visible_in_tree()
		and viewport.encloses(panel.get_global_rect()) and body != null and body.text == expected
		and body.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING
		and body.get_theme_font_size("font_size") == 16
		and body.text.contains("费用：") and body.text.contains("限制：") and body.text.contains("效果：")
		and body.text.contains(full_effect) and body.text.contains(requirement) and body.text.contains(cost)
		and str(_screen.get("_selected_card_id")) == selected_id,
		"real right click opens full authorized cost, limits and effect without selecting or playing the card"):
		return false
	await _rd_still("06-readable-card-detail-top.png")
	if card_scroll == null or not await _rd_scroll_to_bottom(card_scroll, "normal_readability_card_scroll"):
		return false
	await _rd_still("07-readable-card-detail-bottom.png")
	var detail_close := panel.find_child("ReadableCardDetailCloseButton", true, false) as Button
	if detail_close == null or not await _loop_click(detail_close, "normal_readability_close_card_detail"):
		return false
	await _frames(2)
	var after := _x_authority()
	var unchanged := (before == after and progress == (_chapter_snapshot().get("progress", {}) as Dictionary)
		and str(_screen.get("_selected_card_id")) == selected_id
		and not is_instance_valid(ReadabilityDetail.active_for(card)))
	if not _chapter_expect(unchanged, "paused real goal and card reading preserve authority, progress and selection"):
		return false
	_x_recovery["readability"] = {
		"schema": "V076NaturalPostArmyReadabilityV1", "status": "PASS",
		"normal_table_flag": OS.get_environment("V076_EXPANDED_PLAYFIELD_LAYOUT"),
		"source_bindings": RD_BINDINGS, "real_own_card_read": true,
		"full_authorized_text_equal": true, "same_authority_and_progress": unchanged,
		"pointer_events": _rd_events, "local_static_stills": _rd_stills,
		"authority_writes": 0, "fps_or_animation_evidence": false,
		"anonymous_malformed_dto_not_tested_in_this_natural_run": true,
	}
	print("V076_NATURAL_POST_ARMY_READABILITY|status=PASS|static_stills=%d|reading_events=%d" % [_rd_stills.size(), _rd_events.size()])
	return true


func _rd_right_click(control: Control) -> bool:
	if not is_instance_valid(control) or not _loop_control_live(control):
		return false
	var position := control.get_global_rect().get_center()
	_push_mouse_motion(position, Vector2.ZERO)
	await process_frame
	var hovered := root.gui_get_hovered_control()
	if not is_instance_valid(hovered) or not (hovered == control or control.is_ancestor_of(hovered)):
		return _chapter_expect(false, "real own card right-click has a live GUI hit")
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = position
		event.global_position = position
		event.button_index = MOUSE_BUTTON_RIGHT
		event.button_mask = MOUSE_BUTTON_MASK_RIGHT if pressed else 0
		event.pressed = pressed
		Input.parse_input_event(event)
		_rd_events.append({"purpose": "normal_readability_right_click_own_hand", "pressed": pressed,
			"normal_input_parse": true, "frame": Engine.get_process_frames()})
		await process_frame
	return true


func _rd_scroll_to_bottom(scroll: ScrollContainer, purpose: String) -> bool:
	if not is_instance_valid(scroll) or not scroll.is_visible_in_tree():
		return false
	var position := scroll.get_global_rect().get_center()
	_push_mouse_motion(position, Vector2.ZERO)
	await process_frame
	var bar := scroll.get_v_scroll_bar()
	var overflow_before := maxf(0.0, bar.max_value - bar.page)
	var wheels := 0
	for index in range(48):
		if bar.value >= maxf(0.0, bar.max_value - bar.page) - 1.0:
			break
		for pressed: bool in [true, false]:
			var wheel := InputEventMouseButton.new()
			wheel.position = position
			wheel.global_position = position
			wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
			wheel.pressed = pressed
			Input.parse_input_event(wheel)
			_rd_events.append({"purpose": purpose, "wheel_down": true, "pressed": pressed,
				"wheel_pair": index, "position": _json_safe(position), "normal_input_parse": true,
				"wheel_down_pressed_after_parse": Input.is_mouse_button_pressed(MOUSE_BUTTON_WHEEL_DOWN),
				"frame": Engine.get_process_frames()})
		wheels += 1
		await process_frame
		if not _chapter_expect(not Input.is_mouse_button_pressed(MOUSE_BUTTON_WHEEL_DOWN),
			"real paired wheel press/release leaves no held wheel after a frame: " + purpose):
			return false
	var bottom := bar.value >= maxf(0.0, bar.max_value - bar.page) - 1.0
	var wheel_released := not Input.is_mouse_button_pressed(MOUSE_BUTTON_WHEEL_DOWN)
	_rd_events.append({"purpose": purpose, "overflow_before": overflow_before,
		"actual_wheel_pairs": wheels, "actual_wheel_events": wheels * 2,
		"wheel_down_released": wheel_released, "final_scroll_value": bar.value,
		"actual_scroll_bottom": bottom, "full_text_fits_without_scroll": overflow_before <= 1.0})
	return _chapter_expect(bottom and wheel_released and (overflow_before <= 1.0 or wheels > 0),
		("full readable text fits" if overflow_before <= 1.0 else "actual wheel scroll reaches readable bottom") + ": " + purpose)


func _rd_still(filename: String) -> void:
	if _rd_stills.size() >= 4 or _capture_root.is_empty() or _x_sampling:
		_fail("small readability still requires guarded E root, timing complete and bounded count")
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := _capture_root.path_join(filename)
	if image == null or image.is_empty() or FileAccess.file_exists(path) or image.save_png(path) != OK:
		_fail("small actual readability viewport still failed")
		return
	_rd_stills.append({"path": path, "sha256": FileAccess.get_sha256(path),
		"width": image.get_width(), "height": image.get_height(), "static_only": true,
		"sampling_animation_or_fps_evidence": false})
