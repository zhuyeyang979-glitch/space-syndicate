extends "res://tests/v076_natural_local_army_planet_bounded_readability_capture_v6.gd"

## Diagnosis only: preserve the original summary assertion and all gameplay.
## One post-timing PNG uses its own bound, not the parent's three still slots.
const G7_PARENT_PATH := "tests/v076_natural_local_army_planet_bounded_readability_capture_v6.gd"
const G7_PARENT_SHA := "D0839028EE2DF1968ECCB97AB9C7BD29B450CD97B1F5B9D52CFB3BE685A8DE00"
var _g7_still_written := false


func _run() -> void:
	if FileAccess.get_sha256("res://" + G7_PARENT_PATH).to_upper() != G7_PARENT_SHA:
		_fail("summary geometry diagnostic requires the exact preserved v6 parent")
		await _finish()
		return
	await super._run()


func _chapter_bind_main() -> bool:
	var bound := super._chapter_bind_main()
	_x_sources[G7_PARENT_PATH] = G7_PARENT_SHA
	return bound


func _x_view_cycle() -> bool:
	var diagnosis := {"schema": "V076ActualCompletedSummaryGeometryV1", "classification": "DIAGNOSTIC_ONLY",
		"parent_sha256": G7_PARENT_SHA, "original_assertion_conditions_unchanged": true,
		"timeouts_and_input_routes_unchanged": true, "authority_writes": 0,
		"before_original_assertion": _g7_geometry("before_original_summary_cycle")}
	_x_recovery["actual_completed_summary_geometry_diagnostic"] = diagnosis
	await _g7_still(diagnosis)
	var ok := await super._x_view_cycle()
	# The parent assigns this row immediately before its combined geometry check.
	# Persist it even on failure, instead of only after the full recovery succeeds.
	diagnosis["original_summary_assertion_row"] = _pn_summary.duplicate(true)
	diagnosis["original_cycle_result"] = ok
	diagnosis["after_original_cycle"] = _g7_geometry("after_original_summary_cycle")
	print("V076_ACTUAL_SUMMARY_GEOMETRY_DIAGNOSTIC|" + JSON.stringify(_json_safe(diagnosis)))
	return ok


func _g7_geometry(stage: String) -> Dictionary:
	var record := _x_record()
	var popup := record.get("popup_window") as Window
	var panel := record.get("panel") as Control
	var body := record.get("body") as Control
	var track := _screen.get_node_or_null("RootMargin/Shell/TrackPanel") as Control
	var row := {"stage": stage, "frame": Engine.get_process_frames(),
		"wall_msec": Time.get_ticks_msec() - _started_msec, "receipt_id": _x_receipt_id,
		"popup_valid": is_instance_valid(popup), "panel_valid": is_instance_valid(panel), "track_valid": is_instance_valid(track),
		"event_kind": record.get("event_kind"), "expanded": record.get("expanded"), "pinned": record.get("pinned"),
		"hidden": record.get("hidden"), "popped_out": record.get("popped_out"), "animation_pending": record.get("animation_pending"),
		"automatic_summary_collapsed": record.get("automatic_summary_collapsed"),
		"manual_expansion_requested": record.get("manual_expansion_requested"), "user_presentation_choice": record.get("user_presentation_choice"),
		"finish_count": _x_finish_count, "animation_sampling_active": _x_sampling,
		"retained_panel_instance_id": panel.get_instance_id() if is_instance_valid(panel) else 0,
		"body_visible": body.is_visible_in_tree() if is_instance_valid(body) else null}
	if not is_instance_valid(popup) or not is_instance_valid(panel) or not is_instance_valid(track):
		return row
	var minimum := panel.get_combined_minimum_size()
	var expected_height := maxi(48, int(ceilf(minimum.y)))
	var client := Rect2(Vector2(popup.position), Vector2(popup.size))
	var border := popup.get_theme_stylebox("embedded_border")
	var title_height := popup.get_theme_constant("title_height")
	var margins: Array[float] = []
	var outer := client
	if border != null:
		margins = [border.get_margin(SIDE_LEFT), border.get_margin(SIDE_TOP), border.get_margin(SIDE_RIGHT), border.get_margin(SIDE_BOTTOM)]
		outer = client.grow_individual(margins[0], margins[1] + title_height, margins[2], margins[3])
	row.merge({"popup_instance_id": popup.get_instance_id(), "popup_visible": popup.visible,
		"actual_window_position": _json_safe(popup.position), "actual_window_size": _json_safe(popup.size),
		"actual_window_min_size": _json_safe(popup.min_size), "actual_window_max_size": _json_safe(popup.max_size),
		"content_scale_size": _json_safe(popup.content_scale_size), "content_scale_mode": popup.content_scale_mode,
		"panel_custom_minimum": _json_safe(panel.custom_minimum_size), "panel_combined_minimum": _json_safe(minimum),
		"panel_actual_size": _json_safe(panel.size), "panel_rect_inside_window": _fourth_rect_data(panel.get_global_rect()),
		"expected_collapsed_height": expected_height, "actual_client_rect": _fourth_rect_data(client),
		"embedded_border_present": border != null, "embedded_border_margins_left_top_right_bottom": margins,
		"live_theme_title_height": title_height, "theme_derived_outer_rect": _fourth_rect_data(outer),
		"actual_track_rect": _fourth_rect_data(track.get_global_rect()), "actual_root_viewport_rect": _fourth_rect_data(root.get_visible_rect()),
		"client_height_equals_expected": popup.size.y == expected_height,
		"window_min_height_equals_expected": popup.min_size.y == expected_height,
		"theme_outer_intersects_track": outer.intersects(track.get_global_rect()),
		"theme_outer_derivation_is_not_os_frame_query": true}, true)
	return row


func _g7_still(diagnosis: Dictionary) -> void:
	if _g7_still_written or _capture_root.is_empty() or _x_sampling or Time.get_ticks_msec() >= _deadline_msec:
		_fail("summary one-shot diagnostic PNG requires the original guarded E root, completed sampling and shared deadline")
		return
	_g7_still_written = true
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := _capture_root.path_join("11-actual-completed-summary-before-original-geometry-assertion.png")
	if image == null or image.is_empty() or FileAccess.file_exists(path) or image.save_png(path) != OK:
		_fail("summary one-shot actual viewport diagnostic PNG failed")
		return
	diagnosis["actual_static_still"] = {"path": path, "sha256": FileAccess.get_sha256(path),
		"width": image.get_width(), "height": image.get_height(), "static_only": true,
		"animation_or_fps_evidence": false, "independent_bound": 1, "original_parent_still_budget_unchanged": 3}
