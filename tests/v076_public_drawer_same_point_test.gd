extends "res://tests/v076_natural_second_chapter_commodity_chain_capture.gd"

# The inherited SceneTree._init() defers to this _run(). Only the standard new-game menu is used.
func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 60000
	root.size = Vector2i(1280, 960)
	root.content_scale_size = root.size
	await _frames(4)
	_application = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(16)
	var reason := await _check_drawer() if _loop_bind_main() else "formal Main could not bind"
	if reason.is_empty() and not _failures.is_empty():
		reason = _failures[0]
	print("V076_PUBLIC_DRAWER_SAME_POINT|status=%s%s" % ["PASS" if reason.is_empty() else "FAIL", "" if reason.is_empty() else "|reason=" + reason])
	quit(0 if reason.is_empty() else 1)


func _check_drawer() -> String:
	var lobby := _screen.find_child("MainMenuPlanetLobbyPanel", true, false)
	if not is_instance_valid(lobby) or not await _loop_click(lobby.call("get_action_button", "new_run") as Button, "new_game"):
		return "new-game menu"
	if not await _loop_click(_visible_button("StartConfiguredButton"), "start_standard"):
		return "standard start"
	await _frames(20)
	if not await _loop_click(_visible_button("CoachSkipAll"), "skip_coach"):
		return "coach"
	await _frames(20)
	if not await _goods_wait_for_input_publication("drawer input") or _loop_phase() != "submission":
		return "standard submission"
	var board := _screen.find_child("PlanetBoard", true, false)
	var drawer := _screen.find_child("CentralPublicActionArrangement", true, false)
	if not is_instance_valid(board) or not is_instance_valid(drawer):
		return "board or public arrangement missing"
	var map_view := board.call("get_embedded_map_view") as SpaceSyndicatePlanetMapView
	var panel := drawer.find_child("PublicArrangementCardTablePopout", true, false) as PanelContainer
	var handle := drawer.find_child("PublicArrangementDrawerHandle", true, false) as Button
	var toggle := drawer.find_child("PopoutToggle", true, false) as Button
	if not is_instance_valid(map_view) or not is_instance_valid(panel) or not is_instance_valid(handle) or not is_instance_valid(toggle):
		return "embedded map or drawer controls missing"
	if drawer.call("_submission_overlap_mounted") or drawer.get("_resolution_window_active") or _screen.get("_current_action_mode") != "idle":
		return "ordinary drawer unavailable"
	var toolbar := _visible_button("PublicPanelToggle")
	var toolbar_layout := is_instance_valid(toolbar)
	if not drawer.is_visible_in_tree():
		if not toolbar_layout or not await _loop_click(toolbar, "open_public_history"):
			return "public queue toolbar"
		await _frames(3)
	if not panel.is_visible_in_tree() and not await _loop_click(handle, "expand_drawer"):
		return "expand drawer"
	await _frames(3)
	if not panel.is_visible_in_tree() or not toggle.is_visible_in_tree() or int(panel.mouse_filter) != Control.MOUSE_FILTER_STOP:
		return "expanded panel unavailable"
	var ids := _screen.call("_active_region_ids") as Array
	var old_id := str(_screen.get("_selected_region_id"))
	var point := await _covered_map_point(map_view, panel, ids, old_id)
	var index := _district_under(map_view, point)
	if index < 0 or index >= ids.size():
		return "no covered district inside the displayed public drawer, panel=%s map=%s" % [panel.get_global_rect(), map_view.get_global_rect()]
	var camera := _drawer_camera(map_view)
	var selected: Array[int] = []
	map_view.district_selected.connect(func(hit: int) -> void: selected.append(hit))
	var count := int(_screen.get("_map_region_selection_count"))
	var receiver := root.gui_get_hovered_control()
	if not await _same_point_click(receiver, map_view, point, camera, index):
		return "covered click did not reach the drawer"
	if not selected.is_empty() or _screen.get("_map_region_selection_count") != count or _screen.get("_selected_region_id") != old_id:
		return "covered click selected a region"
	if toolbar_layout:
		if not toolbar.button_pressed or not await _loop_click(toolbar, "close_public_history"):
			return "public queue toolbar close"
	elif not await _loop_click(toggle, "collapse_drawer") or not handle.is_visible_in_tree():
		return "collapse toggle"
	_push_mouse_motion(point, Vector2.ZERO)
	await _frames(3)
	if panel.is_visible_in_tree() or root.gui_get_hovered_control() != map_view:
		return "collapsed drawer did not expose the same point"
	if not selected.is_empty() or _screen.get("_map_region_selection_count") != count or _screen.get("_selected_region_id") != old_id:
		return "collapse selected a region before the map click"
	if not await _same_point_click(map_view, map_view, point, camera, index):
		return "map did not receive the same click with the original camera"
	if selected != [index] or _screen.get("_map_region_selection_count") != count + 1 or _screen.get("_selected_region_id") != ids[index]:
		return "map release did not select the covered district exactly once"
	return ""


func _district_under(map_view: SpaceSyndicatePlanetMapView, point: Vector2) -> int:
	var local := map_view.get_global_transform_with_canvas().affine_inverse() * point
	return map_view.get_district_at_control_position(local)


func _drawer_camera(map_view: SpaceSyndicatePlanetMapView) -> Array:
	var debug := map_view.v074_planet_debug_snapshot()
	return [map_view.get_global_transform_with_canvas(), map_view.size, map_view.get("_view_center_m"),
		debug.view_zoom, debug.target_view_zoom, debug.globe_radius, debug.map_fingerprint]


func _covered_map_point(map_view: SpaceSyndicatePlanetMapView, panel: PanelContainer, ids: Array, old_id: String) -> Vector2:
	var overlap := panel.get_global_rect().intersection(map_view.get_global_rect()).intersection(root.get_visible_rect())
	# The nested panel can be wider than the visible public window. Only pixels
	# inside every clipping ancestor can receive its passive background.
	var ancestor := panel.get_parent()
	while ancestor is Control:
		var control := ancestor as Control
		if control.clip_contents:
			overlap = overlap.intersection(control.get_global_rect())
		ancestor = ancestor.get_parent()
	var middle := roundi(overlap.get_center().y)
	for y in range(middle - floori(overlap.size.y * 0.4), middle + floori(overlap.size.y * 0.4) + 1, 12):
		for x in range(floori(overlap.end.x - 3.0), ceili(overlap.position.x + 2.0), -8):
			var point := Vector2(x, y)
			var index := _district_under(map_view, point)
			if index < 0 or index >= ids.size() or str(ids[index]).is_empty() or str(ids[index]) == old_id:
				continue
			var map_point := map_view.get_global_transform_with_canvas().affine_inverse() * point
			if map_view._district_for_click_position(map_point) != index:
				continue
			_push_mouse_motion(point, Vector2.ZERO)
			await process_frame
			var receiver := root.gui_get_hovered_control()
			if receiver == null or (receiver != panel and not panel.is_ancestor_of(receiver)):
				continue
			if receiver is BaseButton or receiver is Range or receiver is LineEdit:
				continue
			return point
	return Vector2(-1, -1)


func _same_point_click(receiver: Control, map_view: SpaceSyndicatePlanetMapView, point: Vector2, camera: Array, index: int) -> bool:
	if not is_instance_valid(receiver) or root.gui_get_hovered_control() != receiver or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return false
	if _drawer_camera(map_view) != camera or _district_under(map_view, point) != index:
		return false
	var received: Array[bool] = []
	var record := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.double_click:
			if (receiver.get_global_transform_with_canvas() * event.position).is_equal_approx(point):
				received.append(event.pressed)
	receiver.gui_input.connect(record)
	_push_mouse_button(point, true)
	await _frames(2)
	# The map may automatically center on the newly selected region as soon as the release arrives.
	var ready := root.gui_get_hovered_control() == receiver and _drawer_camera(map_view) == camera and _district_under(map_view, point) == index
	_push_mouse_button(point, false)
	await _frames(3)
	receiver.gui_input.disconnect(record)
	return ready and received == [true, false]
