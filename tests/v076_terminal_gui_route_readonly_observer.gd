extends RefCounted

# Test-only, one-call UI routing evidence. No input, callbacks, rule reads/writes.
const NODE_SCAN_LIMIT := 4096
const WINDOW_ROW_LIMIT := 32
const CONTROL_ROW_LIMIT := 64
const ANCESTOR_ROW_LIMIT := 32


static func safe_node_path(node: Node) -> String:
	if not is_instance_valid(node):
		return "<freed>"
	if not node.is_inside_tree():
		return "<detached:%d>" % node.get_instance_id()
	return str(node.get_path())


static func safe_can_process(node: Node) -> Variant:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return null
	return node.can_process()


static func capture(root_window: Window, button: Button, center: Vector2) -> Dictionary:
	var started_usec: int = Time.get_ticks_usec()
	var result: Dictionary = {
		"schema": "V076TerminalGuiRouteReadonlySnapshotV1",
		"diagnostic_only": true,
		"authority_or_playback_writes": false,
		"full_state_or_debug_snapshot_constructed": false,
		"os_mouse_keyboard_or_focus_api_used": false,
		"no_input_dispatch_or_signal_emission": true,
		"per_frame_sampling": false,
		"requested_center": _vector(center),
		"root_valid_and_in_tree": is_instance_valid(root_window) and root_window.is_inside_tree(),
		"geometry_rows_are_not_exact_engine_hit_test": true,
	}
	if not is_instance_valid(root_window) or not root_window.is_inside_tree():
		result["read_elapsed_usec"] = Time.get_ticks_usec() - started_usec
		return result
	var hovered: Control = root_window.gui_get_hovered_control()
	result["root"] = {
		"path": safe_node_path(root_window),
		"input_disabled": root_window.is_input_disabled(),
		"input_handled_immediately_after_press": root_window.is_input_handled(),
		"scene_tree_paused": root_window.get_tree().paused,
		"gui_dragging": root_window.gui_is_dragging(),
		"hovered_control_path": safe_node_path(hovered),
		"visible": root_window.visible,
		"mouse_position": _vector(root_window.get_mouse_position()),
		"final_transform": _transform(root_window.get_final_transform()),
		"screen_transform": _transform(root_window.get_screen_transform()),
		"cached_position": _vector(root_window.position),
		"native_window_id": root_window.get_window_id(),
		"can_process": safe_can_process(root_window),
	}
	if root_window.get_window_id() >= 0 and DisplayServer.get_name() != "headless":
		(result["root"] as Dictionary)["native_position"] = _vector(DisplayServer.window_get_position(root_window.get_window_id()))
	result["button"] = _button_observation(button)
	var stack: Array[Node] = [root_window]
	var nodes_scanned: int = 0
	var window_total: int = 0
	var hit_total: int = 0
	var window_rows: Array[Dictionary] = []
	var hit_rows: Array[Dictionary] = []
	var child_nodes_not_enqueued: int = 0
	while not stack.is_empty() and nodes_scanned < NODE_SCAN_LIMIT:
		var node: Node = stack.pop_back()
		if not is_instance_valid(node) or not node.is_inside_tree():
			continue
		nodes_scanned += 1
		var child_count: int = node.get_child_count(true)
		var enqueue_count: int = mini(child_count, maxi(NODE_SCAN_LIMIT - nodes_scanned - stack.size(), 0))
		child_nodes_not_enqueued += child_count - enqueue_count
		for child_index: int in range(child_count - enqueue_count, child_count):
			stack.append(node.get_child(child_index, true))
		if node is Window:
			window_total += 1
			if window_rows.size() < WINDOW_ROW_LIMIT:
				var window := node as Window
				window_rows.append({"path": safe_node_path(window), "class": window.get_class(), "visible": window.visible, "exclusive": window.exclusive, "transient": window.transient, "embedded": window.is_embedded(), "window_id": window.get_window_id(), "position": _vector(window.position), "size": _vector(window.size), "can_process": safe_can_process(window), "input_disabled": window.is_input_disabled(), "queued_for_deletion": window.is_queued_for_deletion()})
		if not (node is Control):
			continue
		var control := node as Control
		if not control.is_visible_in_tree() or control.get_viewport() != root_window:
			continue
		var transform: Transform2D = control.get_global_transform_with_canvas()
		if absf(transform.determinant()) <= 0.000001 or not Rect2(Vector2.ZERO, control.size).has_point(transform.affine_inverse() * center):
			continue
		hit_total += 1
		if hit_rows.size() < CONTROL_ROW_LIMIT:
			var layer: CanvasLayer = control.get_canvas_layer_node()
			hit_rows.append({"path": safe_node_path(control), "class": control.get_class(), "mouse_filter": control.mouse_filter, "can_process": safe_can_process(control), "process_mode": control.process_mode, "z_index": control.z_index, "top_level": control.is_set_as_top_level(), "clip_contents": control.clip_contents, "local_center": _vector(transform.affine_inverse() * center), "size": _vector(control.size), "canvas_layer": layer.layer if is_instance_valid(layer) else 0, "canvas_layer_path": safe_node_path(layer), "queued_for_deletion": control.is_queued_for_deletion()})
	result["scene_nodes_scanned"] = nodes_scanned
	result["node_scan_limit"] = NODE_SCAN_LIMIT
	result["node_scan_truncated"] = not stack.is_empty() or child_nodes_not_enqueued > 0
	result["child_nodes_not_enqueued"] = child_nodes_not_enqueued
	result["traversal"] = "bounded_reverse_child_preorder_not_exact_canvas_or_engine_hit_order"
	result["window_rows"] = window_rows
	result["window_count_in_scanned_prefix"] = window_total
	result["window_row_limit"] = WINDOW_ROW_LIMIT
	result["window_rows_truncated"] = window_total > WINDOW_ROW_LIMIT
	result["visible_controls_containing_center"] = hit_rows
	result["control_hit_count_in_scanned_prefix"] = hit_total
	result["control_row_limit"] = CONTROL_ROW_LIMIT
	result["control_rows_truncated"] = hit_total > CONTROL_ROW_LIMIT
	result["read_elapsed_usec"] = Time.get_ticks_usec() - started_usec
	return result


static func _button_observation(button: Button) -> Dictionary:
	var result: Dictionary = {"valid": is_instance_valid(button)}
	if not is_instance_valid(button):
		return result
	result["instance_id"] = button.get_instance_id()
	result["in_tree"] = button.is_inside_tree()
	result["path"] = safe_node_path(button)
	result["queued_for_deletion"] = button.is_queued_for_deletion()
	if not button.is_inside_tree():
		return result
	result["can_process"] = safe_can_process(button)
	result["visible"] = button.is_visible_in_tree()
	result["disabled"] = button.disabled
	result["mouse_filter"] = button.mouse_filter
	result["transform"] = _transform(button.get_global_transform_with_canvas())
	var ancestors: Array[Dictionary] = []
	var node: Node = button
	while is_instance_valid(node) and ancestors.size() < ANCESTOR_ROW_LIMIT:
		ancestors.append({"path": safe_node_path(node), "class": node.get_class(), "in_tree": node.is_inside_tree(), "can_process": safe_can_process(node), "process_mode": node.process_mode})
		if not node.is_inside_tree():
			break
		node = node.get_parent()
	result["ancestors"] = ancestors
	return result


static func _vector(value: Variant) -> Dictionary:
	return {"x": value.x, "y": value.y}


static func _transform(value: Transform2D) -> Dictionary:
	return {"x": _vector(value.x), "y": _vector(value.y), "origin": _vector(value.origin)}
