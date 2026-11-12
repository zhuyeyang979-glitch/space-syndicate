extends "res://tests/v076_automatic_combat_placement_fixture.gd"

const SAME_PRESENTATION_COUNTS := [
	"combat_window_create_count", "combat_window_animation_started_count",
	"combat_window_animation_finished_count", "combat_window_auto_popout_count",
	"combat_window_popout_action_count", "combat_window_dock_action_count",
]


func _show_and_check_automatic_window(screen: Control, dimensions: Vector2i) -> void:
	await super._show_and_check_automatic_window(screen, dimensions)
	var compact_case := _military_summary and dimensions == Vector2i(1280, 800)
	_expect(compact_case and not _placement_rows.is_empty(), "manual Expand fixture starts with the compact actual Main result")
	if not compact_case or _placement_rows.is_empty():
		return
	var placement := _placement_rows.back() as Dictionary
	var receipt_id := str(placement["receipt_id"])
	var surface := screen.find_child("CombatSurface", true, false) as Control
	var original := _record(surface, receipt_id)
	var popup := original.get("popup_window") as Window
	var panel := original.get("panel") as Control
	var stage := original.get("attack_stage") as Control
	var body := original.get("body") as Control
	var expand := original.get("expand_button") as Button
	var compact_ready := is_instance_valid(popup) and is_instance_valid(panel) and is_instance_valid(stage) \
		and is_instance_valid(body) and is_instance_valid(expand) and popup.visible and popup.is_embedded() \
		and not body.visible and not expand.button_pressed and bool(original.get("automatic_summary_collapsed", false)) \
		and not original.has("expanded_popup_position") and not original.has("expanded_popup_size")
	_expect(compact_ready, "real compact result owns Expand and has no previously expanded position or size")
	if not compact_ready:
		return
	var before := surface.call("debug_snapshot") as Dictionary
	var compact := _geometry(popup)
	var expand_click := await _click_embedded_expand(expand, popup)
	_expect(bool(expand_click["delivered"]) and expand.button_pressed, "actual embedded Expand receives one hover-qualified down, up, press and toggle")
	await _frames(3)
	var expanded_record := _record(surface, receipt_id)
	var expanded := _geometry(popup)
	var actor_source := stage.get_node("Margin/Rows/Arena/SourceActor/SourceImage") as TextureRect
	var actor_target := stage.get_node("Margin/Rows/Arena/TargetActor/TargetImage") as TextureRect
	var outcome := stage.get_node("Margin/Rows/Outcome") as Label
	var pixels := {
		"source": _clip_measure(surface, actor_source), "target": _clip_measure(surface, actor_target),
		"outcome": _clip_measure(surface, outcome), "source_has_texture": actor_source.texture != null,
		"target_has_texture": actor_target.texture != null, "outcome_text": outcome.text,
	}
	_expect(_same_window_stage(expanded_record, popup, panel, stage) and body.visible and bool(expanded_record.get("expanded", false)) and bool(expanded_record.get("manual_expansion_requested", false)), "manual Expand shows the same settled receipt, panel, and stage")
	_expect(popup.size.y >= 380 and outcome.text == "伤害 7 · 已结算", "expanded client contains the exact existing public outcome")
	var must_fit := not OS.get_cmdline_user_args().has("--manual-expansion-baseline")
	if must_fit:
		_expect(bool(expanded["inside_viewport"]), "first manual Expand keeps the full embedded client and input chrome inside Main")
		_expect(float(pixels["source"]["visible_ratio"]) >= 0.98 and float(pixels["target"]["visible_ratio"]) >= 0.98 and float(pixels["outcome"]["visible_ratio"]) >= 0.98, "both actors and public outcome are readable after first manual Expand")
	await _save_expanded_still(dimensions)
	var expanded_size := popup.size
	var expanded_position := popup.position
	var collapse_click := await _click_embedded_expand(expand, popup)
	await _frames(3)
	var collapsed := _record(surface, receipt_id)
	_expect(bool(collapse_click["delivered"]) and not body.visible and not expand.button_pressed and collapsed.get("expanded_popup_size") == expanded_size and collapsed.get("expanded_popup_position") == expanded_position, "actual Collapse retains the first manual geometry")
	var restore_click := await _click_embedded_expand(expand, popup)
	await _frames(3)
	var restored := _record(surface, receipt_id)
	_expect(bool(restore_click["delivered"]) and expand.button_pressed and body.visible and popup.size == expanded_size and popup.position == expanded_position and _same_window_stage(restored, popup, panel, stage), "actual second Expand restores exactly the same position, size, panel and stage")
	var after := surface.call("debug_snapshot") as Dictionary
	var same_presentation := true
	for count: String in SAME_PRESENTATION_COUNTS:
		same_presentation = same_presentation and before.get(count) == after.get(count)
	_expect(same_presentation and int(after["combat_window_expand_action_count"]) - int(before["combat_window_expand_action_count"]) == 2 and int(after["combat_window_collapse_action_count"]) - int(before["combat_window_collapse_action_count"]) == 1, "both Expand gestures and one Collapse preserve the single completed animation")
	placement["manual_expand"] = {
		"must_fit": must_fit, "compact": compact, "expanded": expanded, "restored": _geometry(popup),
		"pixels": pixels, "first_expand": expand_click, "collapse": collapse_click, "second_expand": restore_click,
		"same_presentation_counts": same_presentation,
	}


func _same_window_stage(record: Dictionary, popup: Window, panel: Control, stage: Control) -> bool:
	return record.get("popup_window") == popup and record.get("panel") == panel and record.get("attack_stage") == stage and panel.get_parent() == popup


func _geometry(popup: Window) -> Dictionary:
	var chrome := _popup_input_rect(popup)
	return {
		"x": popup.position.x, "y": popup.position.y, "width": popup.size.x, "height": popup.size.y,
		"chrome": _rect_json(chrome), "viewport": _rect_json(root.get_visible_rect()),
		"inside_viewport": root.get_visible_rect().encloses(chrome),
	}


func _clip_measure(surface: Control, control: Control) -> Dictionary:
	var full := surface.call("_combat_observatory_control_rect", control) as Rect2
	var visible := surface.call("_combat_observatory_visible_control_rect", control) as Rect2
	return {"bounds": _rect_json(full), "visible": _rect_json(visible), "visible_ratio": visible.get_area() / maxf(1.0, full.get_area())}


func _click_embedded_expand(button: Button, popup: Window) -> Dictionary:
	var receipt := {"gui_down": 0, "gui_up": 0, "button_down": 0, "button_up": 0, "pressed": 0, "toggled": 0}
	var gui := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var key := "gui_down" if (event as InputEventMouseButton).pressed else "gui_up"
			receipt[key] = int(receipt[key]) + 1
	var pressed := func() -> void: receipt["pressed"] = int(receipt["pressed"]) + 1
	var toggled := func(_enabled: bool) -> void: receipt["toggled"] = int(receipt["toggled"]) + 1
	var button_down := func() -> void: receipt["button_down"] = int(receipt["button_down"]) + 1
	var button_up := func() -> void: receipt["button_up"] = int(receipt["button_up"]) + 1
	button.gui_input.connect(gui)
	button.button_down.connect(button_down)
	button.button_up.connect(button_up)
	button.pressed.connect(pressed)
	button.toggled.connect(toggled)
	var local := button.get_global_rect().get_center()
	var point := Vector2(popup.position) + local
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	Input.parse_input_event(motion)
	await process_frame
	var ready := root.get_visible_rect().has_point(point) and _expand_owns_pointer(button, popup, local, point)
	var release_ready := false
	if ready:
		_emit_embedder_button(point, true)
		await process_frame
		release_ready = _expand_owns_pointer(button, popup, local, point)
		_emit_embedder_button(point if release_ready else Vector2(popup.position) - Vector2(32, 32), false)
		await _frames(2)
	button.gui_input.disconnect(gui)
	button.button_down.disconnect(button_down)
	button.button_up.disconnect(button_up)
	button.pressed.disconnect(pressed)
	button.toggled.disconnect(toggled)
	receipt["position"] = str(point)
	receipt["live_before_down"] = ready
	receipt["live_before_up"] = release_ready
	receipt["delivered"] = ready and release_ready and receipt["gui_down"] == 1 and receipt["gui_up"] == 1 and receipt["button_down"] == 1 and receipt["button_up"] == 1 and receipt["pressed"] == 1 and receipt["toggled"] == 1
	return receipt


func _expand_owns_pointer(button: Button, popup: Window, local: Vector2, point: Vector2) -> bool:
	var hovered := popup.gui_get_hovered_control()
	return button.is_visible_in_tree() and not button.disabled and popup.visible and button.get_window() == popup \
		and button.get_global_rect().has_point(local) and (Vector2(popup.position) + local).is_equal_approx(point) \
		and is_instance_valid(hovered) and (hovered == button or button.is_ancestor_of(hovered))


func _emit_embedder_button(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	Input.parse_input_event(event)


func _save_expanded_still(dimensions: Vector2i) -> void:
	if _still_directory.is_empty():
		return
	var path := _still_directory.path_join("actual-main-%dx%d-manual-expanded.png" % [dimensions.x, dimensions.y])
	var path_ready := path.begins_with("E:/SpaceSyndicateData/evidence/") and not FileAccess.file_exists(path)
	_expect(path_ready, "manual expanded still uses a fresh E: path")
	if not path_ready:
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_expect(image != null and image.get_size() == dimensions and image.save_png(path) == OK, "manual expanded still matches actual Main viewport")
