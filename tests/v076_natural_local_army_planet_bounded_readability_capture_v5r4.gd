extends "res://tests/v076_natural_local_army_readability_recovery_capture_v4.gd"

## Small natural-gameplay leaf: original mission, windows, Starter and reading
## remain inherited. Added map queries occur only at paused acceptance edges.
const PN_BINDINGS := {
	"tests/v076_natural_local_army_readability_recovery_capture_v4.gd": "0952495F5AF5A49F36A85C99FA87FDC79ED46FF7DB875701794FE0FE73C6C3BB",
	"scripts/ui/planet_map_view.gd": "89D6EF9C232CA84D46362E76FFCEDD661BB731259A583D0860A81CE29B587C0D",
	"scripts/ui/map/planet_city_marker.gd": "FB1500DA5D9ECD8902F72928A96F6B73E9AE589EAB4FBA0B7B57CB5CF0E23B51",
	"scripts/ui/planet_board.gd": "24747AE99AE3C83BB58845A015FD5234293F8E8726A909A3E3D625BD48E27841",
	"scripts/ui/v074/v074_sample_game_screen.gd": "0EB38127FEF11651BB45B999417C02B8B6D8E10015A9096C2682EDD5E2D60603",
	"scripts/ui/v075/v075_sample_game_screen.gd": "B468162E9B7CA3C6571AD3598CC715D0C8E72F509DD825D481D0983B28CE95C6",
	"scripts/ui/v075/v075_combat_player_surface.gd": "3AAD1CEA916A2DB6151B0B9B08356728FD3B97936A48D3515F7E8E6E8FA13A29",
	"scripts/ui/v076/v076_combat_window_focus_policy.gd": "2187AF7D695950611D361925D4B19BA8C06991DD111875B0CBF3060069D42691",
	"scripts/v076/chapter/v076_chapter_coordinator.gd": "1022E5399468191ADBD251BDB155151EA3BCFB3DD7B62CA05E51AAA103FEF6DA",
	"scripts/map_view.gd": "98419C35EC7A3F5B50FF306BEFC9CE6DF8168CA7816443C0CE3F1950752B6969",
	"scripts/ui/map/planet_district_node.gd": "DF907533864D385C0E69C1709924A3F3FA3EA69850EDC2215D8080926BC0C06C",
	"scenes/ui/PlanetBoard.tscn": "F187EF008CF4FD60130261F92A008781CAD73ED189FA134C81ED42F91B3B4273",
	"scenes/ui/PlanetMapView.tscn": "BA9C576444A90A083700B3E0022E8B6B83D7E943B3CC16E70B7662D72E578B07",
	"scenes/ui/map/PlanetDistrictNode.tscn": "58DD92D0A3F94F648FC9EB750FC49736D6C955F50E8249008B73604023446349",
}
const PN_RETAINED_FIELDS := ["districts", "map_width_m", "map_height_m", "selected_district", "palette",
	"movement_trails", "action_callouts", "map_event_effects", "auto_monster_markers", "city_markers",
	"_presentation_seed", "_geometry_fingerprint", "_public_solar_snapshot", "_last_legacy_trade_product", "visual_layer_focus"]
var _pn_baseline: Dictionary = {}
var _pn_public_start_sha := ""
var _pn_rows: Array[Dictionary] = []
var _pn_stills: Array[Dictionary] = []
var _pn_summary: Dictionary = {}
var _pn_authorized_reference: Dictionary = {}


func _run() -> void:
	for path: String in PN_BINDINGS:
		if FileAccess.get_sha256("res://" + path).to_upper() != str(PN_BINDINGS[path]):
			_fail("bounded planet natural leaf source binding differs: " + path)
	if OS.get_environment("V076_PLANET_BOUNDED_UI_REFRESH") != "1":
		_fail("bounded planet natural leaf requires declared candidate flag 1")
	if not _failures.is_empty():
		await _finish()
		return
	await super._run()


func _chapter_bind_main() -> bool:
	var bound := super._chapter_bind_main()
	for path: String in PN_BINDINGS:
		_x_sources[path] = str(PN_BINDINGS[path])
	_x_sources[get_script().resource_path.trim_prefix("res://")] = FileAccess.get_sha256(get_script().resource_path).to_upper()
	return bound


func _chapter_start_selected() -> bool:
	if not await super._chapter_start_selected():
		return false
	var board := _screen.get("_planet_board") as Control
	var full := board.get("fullscreen_map_view") as Control if is_instance_valid(board) else null
	if not _chapter_expect(full != null and full.has_method("bounded_ui_refresh_debug_snapshot"),
		"real normal Start and Pause bind the native retained full planet map"):
		return false
	_pn_baseline = full.call("bounded_ui_refresh_debug_snapshot")
	_pn_public_start_sha = _pn_public_sha(full)
	_pn_note("paused_natural_start", full)
	return _chapter_expect(bool(_pn_baseline.get("enabled", false)) and bool(_pn_baseline.get("fullscreen_role", false))
		and not bool(_pn_baseline.get("visible", true)) and int(_pn_baseline.get("fullscreen_hydration_count", -1)) == 0
		and int(_pn_baseline.get("district_node_count", -1)) == 0 and int(_pn_baseline.get("district_polygon_count", -1)) == 0,
		"fresh hidden full map has not constructed actual district or polygon nodes")


func _x_restore_and_play() -> bool:
	if not await super._x_restore_and_play():
		return false
	var before := _x_authority()
	var progress := (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var selected_id := str(_screen.get("_selected_card_id"))
	var board := _screen.get("_planet_board") as Control
	var full := board.get("fullscreen_map_view") as Control
	var embedded := board.call("get_embedded_map_view") as Control
	var open := board.get("fullscreen_button") as Button
	var close := board.get("fullscreen_close_button") as Button
	var hidden: Dictionary = full.call("bounded_ui_refresh_debug_snapshot")
	_pn_note("after_natural_military_and_public_starter_hidden", full)
	if not _chapter_expect(not bool(hidden.get("visible", true)) and bool(hidden.get("dirty", false))
		and int(hidden.get("hidden_deferral_count", 0)) > int(_pn_baseline.get("hidden_deferral_count", 0))
		and int(hidden.get("fullscreen_hydration_count", -1)) == int(_pn_baseline.get("fullscreen_hydration_count", -2))
		and int(hidden.get("district_node_count", -1)) == int(_pn_baseline.get("district_node_count", -2))
		and int(hidden.get("district_polygon_count", -1)) == int(_pn_baseline.get("district_polygon_count", -2))
		and _pn_public_start_sha != _pn_public_sha(full) and _pn_retained_equal(full, embedded),
		"real events change hidden map retained public state without constructing nodes; latest state matches embedded map"):
		return false
	var steps: Dictionary = _screen.call("screen_projection_steps_snapshot")
	var timing: Dictionary = _screen.get("_v076_projection_section_timings")
	if not _chapter_expect(bool(steps.get("planet_bounded_enabled", false))
		and int(steps.get("parent_section_count", -1)) == (10 if bool(steps.get("planet_substeps_active", false)) else 8)
		and not bool(steps.get("pending", true)) and not bool(steps.get("input_hold", true)),
		"completed presentation has no pending or held event; paused cancellation reports its actual active-section layout"):
		return false
	for section: String in ["planet_bounded_prepare", "planet_bounded_apply", "planet_bounded_combat_sync"]:
		if not _chapter_expect(int((timing.get(section, {}) as Dictionary).get("count", 0)) > 0,
			"real event executed bounded planet substep: " + section):
			return false
	for cycle in range(2):
		if not await _loop_click(open, "normal_planet_open_full_map_%d" % cycle):
			return false
		await _frames(3)
		var expanded: Dictionary = full.call("bounded_ui_refresh_debug_snapshot")
		_pn_note("first_expanded_latest_payload" if cycle == 0 else "reopened_same_current_payload", full)
		if not _chapter_expect(bool(expanded.get("visible", false)) and not bool(expanded.get("dirty", true))
			and not bool(expanded.get("full_sync_queued", true)) and not bool(expanded.get("dynamic_sync_queued", true))
			and int(expanded.get("fullscreen_hydration_count", 0)) > int(hidden.get("fullscreen_hydration_count", 0))
			and _pn_retained_equal(full, embedded) and _pn_check_actual_districts(full),
			"real full-map button shows fully built current public districts and legal-target state before interaction"):
			return false
		if cycle == 0:
			await _pn_still("08-real-full-planet-latest-public-state.png")
		if not await _loop_click(close, "normal_planet_close_full_map_%d" % cycle):
			return false
		await _frames(3)
		if not _chapter_expect(not bool((full.call("bounded_ui_refresh_debug_snapshot") as Dictionary).get("visible", true)),
			"real full-map Close restores the same normal planet controls"):
			return false
	_pn_note("closed_after_real_reopen", full)
	await _pn_still("09-real-full-planet-closed-restored-map.png")
	if not _chapter_expect(before == _x_authority() and progress == (_chapter_snapshot().get("progress", {}) as Dictionary)
		and selected_id == str(_screen.get("_selected_card_id")) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		and not Input.is_mouse_button_pressed(MOUSE_BUTTON_WHEEL_DOWN),
		"paused real full-map open, Close and reopen preserve authority, progress, selection and released input"):
		return false
	_x_recovery["bounded_planet_ui"] = {"schema": "V076NaturalBoundedPlanetUiV1", "status": "PASS",
		"flag": OS.get_environment("V076_PLANET_BOUNDED_UI_REFRESH"), "source_bindings": PN_BINDINGS,
		"actual_boundary_rows": _pn_rows, "static_stills": _pn_stills, "screen_steps": steps, "actual_completed_summary": _pn_summary,
		"retained_field_names": PN_RETAINED_FIELDS, "direct_signals_or_commands": 0, "authority_writes": 0,
		"per_frame_getter_sampling_added": 0, "setter_each_event_runtime_count_not_claimed": true,
		"animation_fluency_or_human_fun_acceptance": false}
	return true


func _x_view_cycle() -> bool:
	await _frames(3)
	var record := _x_record()
	var popup := record.get("popup_window") as Window
	var panel := record.get("panel") as Control
	var body := record.get("body") as Control
	var track := _screen.get_node_or_null("RootMargin/Shell/TrackPanel") as Control
	if not _chapter_expect(is_instance_valid(popup) and is_instance_valid(panel) and is_instance_valid(body)
		and is_instance_valid(track) and popup.visible and bool(record.get("automatic_summary_collapsed", false))
		and not bool(record.get("expanded", true)) and not bool(record.get("pinned", true))
		and not bool(record.get("manual_expansion_requested", true)) and not bool(record.get("user_presentation_choice", true))
		and not body.is_visible_in_tree() and _x_finish_count == 1,
		"untouched automatic mission completes once and becomes a real retained collapsed summary"):
		return false
	var client := Rect2(Vector2(popup.position), Vector2(popup.size))
	var focused_border := popup.get_theme_stylebox("embedded_border") as StyleBoxFlat
	var unfocused_border := popup.get_theme_stylebox("embedded_unfocused_border") as StyleBoxFlat
	var title_height := popup.get_theme_constant("title_height")
	var resize_margin := popup.get_theme_constant("resize_margin")
	if not _chapter_expect(focused_border != null and unfocused_border != null and title_height > 0 and resize_margin >= 0,
		"actual embedded Window exposes supported live flat decoration themes and input margins"):
		return false
	# Viewport draws each border using the client rect. Content margins are not
	# drawing expansion; title_height belongs to title/input routing separately.
	var focused_draw := _pn_flat_draw_bounds(focused_border, client)
	var unfocused_draw := _pn_flat_draw_bounds(unfocused_border, client)
	var visual_bounds: Rect2 = (focused_draw["draw_rect"] as Rect2).merge(unfocused_draw["draw_rect"] as Rect2)
	var input_bounds := client.grow_individual(resize_margin, title_height + resize_margin, resize_margin, resize_margin)
	var protected_bounds := visual_bounds.merge(input_bounds)
	var track_rect := track.get_global_rect()
	var min_height := maxi(48, int(ceilf(panel.get_combined_minimum_size().y)))
	_pn_summary = {"popup_instance_id": popup.get_instance_id(), "actual_client_rect": _fourth_rect_data(client),
		"actual_window_size": _json_safe(popup.size), "actual_window_min_size": _json_safe(popup.min_size),
		"collapsed_panel_min_height": min_height, "live_theme_title_height": title_height,
		"live_theme_resize_margin": resize_margin,
		"focused_border_expand_margins_left_top_right_bottom": focused_draw["expand_margins"],
		"focused_border_shadow_size": focused_draw["shadow_size"], "focused_border_shadow_offset": _json_safe(focused_draw["shadow_offset"]),
		"unfocused_border_expand_margins_left_top_right_bottom": unfocused_draw["expand_margins"],
		"unfocused_border_shadow_size": unfocused_draw["shadow_size"], "unfocused_border_shadow_offset": _json_safe(unfocused_draw["shadow_offset"]),
		"focused_border_draw_rect": _fourth_rect_data(focused_draw["draw_rect"]),
		"unfocused_border_draw_rect": _fourth_rect_data(unfocused_draw["draw_rect"]),
		"focused_unfocused_visual_bounds": _fourth_rect_data(visual_bounds),
		"title_and_resize_input_bounds": _fourth_rect_data(input_bounds),
		"visual_and_input_protected_rect": _fourth_rect_data(protected_bounds), "public_track_rect": _fourth_rect_data(track_rect),
		"visual_bounds_intersect_public_track": visual_bounds.intersects(track_rect),
		"input_bounds_intersect_public_track": input_bounds.intersects(track_rect),
		"protected_bounds_intersect_public_track": protected_bounds.intersects(track_rect),
		"bounds_derivation": "Godot 4.7 Viewport draws the live flat border at client rect; exact flat expand/shadow formula plus title/resize input routing; both focus themes protected",
		"same_terminal_stage_not_replayed": true, "finish_count": _x_finish_count}
	# Persist the measured row before the hard assertion, including failure.
	_x_recovery["actual_collapsed_summary_visual_and_input_geometry"] = _pn_summary
	print("V076_ACTUAL_SUMMARY_RENDER_INPUT_GEOMETRY|" + JSON.stringify(_json_safe(_pn_summary)))
	if not _chapter_expect(title_height > 0 and popup.size.y == min_height and popup.min_size.y == min_height
		and not protected_bounds.intersects(track_rect) and _x_identity("automatic_collapsed_summary"),
		"actual Window shrinks to header height and its live visual and input bounds avoid the public rail"):
		return false
	await _pn_still("10-real-completed-army-summary-public-rail-clear.png")
	if not await _x_reveal() or not await _x_view_click(_x_button("ExpandWindow"), "view_explicit_expand_completed_summary"):
		return false
	await _frames(3)
	var retained_stage := _x_record().get("attack_stage") as Control
	if not _chapter_expect(bool(_x_record().get("expanded", false)) and bool(_x_record().get("manual_expansion_requested", false))
		and body.is_visible_in_tree() and is_instance_valid(retained_stage) and retained_stage.is_visible_in_tree()
		and _x_identity("explicit_expanded_completed_summary"),
		"normal Expand restores the same retained completed stage before original window controls"):
		return false
	return await super._x_view_cycle()


func _pn_flat_draw_bounds(style: StyleBoxFlat, client: Rect2) -> Dictionary:
	# Exact C++ StyleBoxFlat::get_draw_rect equivalent. The C++ helper is not
	# bound as a GDScript method in Godot 4.7; unsupported styles fail above.
	# Official source: scene/resources/style_box_flat.cpp, lines 408-417.
	var margins: Array[float] = [style.get_expand_margin(SIDE_LEFT), style.get_expand_margin(SIDE_TOP),
		style.get_expand_margin(SIDE_RIGHT), style.get_expand_margin(SIDE_BOTTOM)]
	var draw_rect := client.grow_individual(margins[0], margins[1], margins[2], margins[3])
	var shadow_size := style.get_shadow_size()
	var shadow_offset := style.get_shadow_offset()
	if shadow_size > 0:
		var shadow_rect := draw_rect.grow(shadow_size)
		shadow_rect.position += shadow_offset
		draw_rect = draw_rect.merge(shadow_rect)
	return {"draw_rect": draw_rect, "expand_margins": margins, "shadow_size": shadow_size, "shadow_offset": shadow_offset}


func _x_reopen() -> bool:
	if not await super._x_reopen():
		return false
	await _frames(3)
	var record := _x_record()
	_pn_summary["real_pin_and_manual_reopen_preserve_expanded"] = bool(record.get("pinned", false)) \
		and bool(record.get("expanded", false)) and bool(record.get("user_presentation_choice", false))
	return _chapter_expect(bool(_pn_summary["real_pin_and_manual_reopen_preserve_expanded"])
		and _x_identity("pinned_manual_reopen_stays_expanded"),
		"real pin and manual reopen retain the requested expanded state without replay or later automatic collapse")


func _pn_retained_equal(full: Control, embedded: Control) -> bool:
	# The embedded view receives additional local focus/combat overlays after
	# the common Board fan-out. Compare against the authorized common source;
	# never suppress a field or force an applier/refresh to make equality pass.
	if _pn_authorized_reference.is_empty():
		var steps_before: Dictionary = _screen.call("screen_projection_steps_snapshot")
		var publication_before: Dictionary = _flow.call("projection_publication_snapshot")
		if not _chapter_expect(not bool(steps_before.get("pending", true))
			and not bool(steps_before.get("input_hold", true))
			and not bool(publication_before.get("pending", true))
			and int(_flow.get("_playtest_pace_multiplier")) == 0
			and int(_flow.get("_effective_playtest_pace_multiplier")) == 0,
			"authorized common-map comparison is queried only once while paused without pending publication"):
			return false
		var authority_before := _x_authority()
		var progress_before: Dictionary = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
		var selected_card_id := str(_screen.get("_selected_card_id"))
		var selected_region_id := str(_screen.get("_selected_region_id"))
		var payload: Dictionary = _flow.call("planet_map_view_payload", selected_card_id, selected_region_id)
		var authority_after := _x_authority()
		var progress_after: Dictionary = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
		var publication_after: Dictionary = _flow.call("projection_publication_snapshot")
		if not _chapter_expect(authority_before == authority_after and progress_before == progress_after
			and publication_before == publication_after,
			"one read-only authorized map query preserves authority, observer publication and teaching progress"):
			return false
		var value: Variant = payload.get("snapshot", null)
		if not _chapter_expect(value is MapPresentationSnapshot,
			"ordinary production map RPC returns its native authorized common snapshot"):
			return false
		var reference := value as MapPresentationSnapshot
		var board := _screen.get("_planet_board") as Control
		if not _chapter_expect(reference.get_script() == load("res://scripts/presentation/map_presentation_snapshot.gd")
			and reference.is_valid()
			and reference.viewer_index == int(board.get("_presentation_authorized_viewer_index"))
			and reference.authorization_revision == int(board.get("_presentation_authorization_revision")),
			"common snapshot has the same expected viewer and authorization revision as the actual Board consumer"):
			return false
		_pn_authorized_reference = {
			"districts": reference.districts.duplicate(true),
			"map_width_m": maxf(1.0, reference.width_m),
			"map_height_m": maxf(1.0, reference.height_m),
			"selected_district": reference.selected_district,
			"palette": reference.palette.duplicate(),
			"movement_trails": reference.movement_trails.duplicate(true),
			"action_callouts": reference.action_callouts.duplicate(true),
			"map_event_effects": reference.map_event_effects.duplicate(true),
			"auto_monster_markers": reference.unit_markers.duplicate(true),
			"city_markers": reference.city_markers.duplicate(true),
			"_presentation_seed": reference.presentation_seed,
			"_geometry_fingerprint": reference.geometry_fingerprint,
			"_public_solar_snapshot": reference.solar_presentation.duplicate(true),
			"_last_legacy_trade_product": reference.selected_trade_product,
			"visual_layer_focus": reference.selected_map_layer_focus,
			# Match the original Map optional-route presentation transformation.
			"trade_route_markers": full.call("_compose_optional_route_markers", reference.districts),
			"trade_product": full.call("_optional_route_selected_product"),
		}
		_pn_summary["authorized_common_map_query"] = {
			"query_count": 1,
			"source": "original paused ApplicationFlow.planet_map_view_payload",
			"applier_or_screen_prepare_called": false,
			"authority_unchanged": authority_before == authority_after,
			"observer_publication_unchanged": publication_before == publication_after,
			"teaching_progress_unchanged": progress_before == progress_after,
			"viewer_index": reference.viewer_index,
			"authorization_revision": reference.authorization_revision,
			"screen_selected_region_id": selected_region_id,
			"expected_common_selected_district": reference.selected_district,
			"actual_full_selected_district": int(full.get("selected_district")),
			"actual_embedded_local_selected_district": int(embedded.get("selected_district")),
			"embedded_local_selection_independent": full.get("selected_district") != embedded.get("selected_district"),
			"all_original_retained_fields_required": true,
			"additional_actual_route_fields_required": true,
		}
	for field: String in PN_RETAINED_FIELDS:
		if full.get(field) != _pn_authorized_reference[field]:
			_fail("latest authorized common map setter state differs at field: " + field)
			_pn_summary["first_common_mismatch"] = {
				"field": field, "full_json": JSON.stringify(full.get(field)),
				"expected_json": JSON.stringify(_pn_authorized_reference[field]),
			}
			return false
	for field: String in ["trade_route_markers", "trade_product"]:
		if full.get(field) != _pn_authorized_reference[field]:
			_fail("latest authorized common map optional-route state differs at field: " + field)
			return false
	return true


func _pn_public_sha(map: Control) -> String:
	var value: Dictionary = {}
	for field: String in PN_RETAINED_FIELDS:
		value[field] = map.get(field)
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(var_to_bytes(value))
	return hash.finish().hex_encode().to_upper()


func _pn_check_actual_districts(full: Control) -> bool:
	var districts: Array = full.get("districts")
	var nodes: Array = full.get("_sceneized_district_nodes")
	var polygons: Array = full.get("_sceneized_district_polygon_nodes")
	if districts.is_empty() or nodes.size() != districts.size() or polygons.size() != districts.size():
		return false
	var visible := 0
	for index in range(districts.size()):
		var entry := districts[index] as Dictionary
		var node := nodes[index] as Control
		var name := node.get("name_label") as Label if is_instance_valid(node) else null
		var tint := Color.WHITE if bool(entry.get("legal_target", true)) else Color(0.62, 0.67, 0.74, 0.58)
		if not is_instance_valid(node) or node.is_queued_for_deletion() or not node.is_inside_tree() \
			or int(node.get("_region_index")) != index or name == null or name.text != str(entry.get("name", "未命名区域")) \
			or node.modulate != tint or not node.tooltip_text.contains("共享生命 %d" % int(entry.get("hp", 0))) \
			or not node.tooltip_text.contains("警戒 %d%%" % int(entry.get("panic", 0))):
			_fail("actual full map district presentation differs from current public data: %d" % index)
			return false
		visible += 1 if node.is_visible_in_tree() else 0
	return visible > 0


func _pn_note(stage: String, map: Control) -> void:
	_pn_rows.append({"stage": stage, "frame": Engine.get_process_frames(),
		"actual_map_instance_id": map.get_instance_id(), "bounded_state": map.call("bounded_ui_refresh_debug_snapshot"),
		"retained_public_payload_sha256": _pn_public_sha(map)})


func _pn_still(filename: String) -> void:
	if _pn_stills.size() >= 3 or _capture_root.is_empty() or _x_sampling:
		_fail("bounded map still requires existing guarded E root and completed timing")
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := _capture_root.path_join(filename)
	if image == null or image.is_empty() or FileAccess.file_exists(path) or image.save_png(path) != OK:
		_fail("real bounded map small still failed")
		return
	_pn_stills.append({"path": path, "sha256": FileAccess.get_sha256(path), "static_only": true,
		"animation_or_fps_evidence": false, "width": image.get_width(), "height": image.get_height()})
