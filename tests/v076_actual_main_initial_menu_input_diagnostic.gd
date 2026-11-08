extends SceneTree

# A short real Main/menu probe. It never starts a game or simulates a terminal.
# Normal root-viewport events are the sole actions; all other work is read-only.
const TerminalGuiRouteObserver := preload("res://tests/v076_terminal_gui_route_readonly_observer.gd")
const MAIN_SCENE := "res://scenes/main.tscn"
const VIEWPORT_SIZE := Vector2i(1600, 960)
const TRACE_LIMIT := 128
const HIT_ROW_LIMIT := 192

class PassiveInputProbe:
	extends Node
	const ROW_LIMIT := 128
	var tag: String = ""
	var sink: Array[Dictionary] = []
	var selected_stage: Dictionary = {}
	var overflow: Dictionary = {}

	func _input(event: InputEvent) -> void:
		_observe("_input", event)

	func _unhandled_input(event: InputEvent) -> void:
		_observe("_unhandled_input", event)

	func _observe(callback: String, event: InputEvent) -> void:
		if not (event is InputEventMouse):
			return
		if sink.size() >= ROW_LIMIT:
			overflow["count"] = int(overflow.get("count", 0)) + 1
			return
		var mouse := event as InputEventMouse
		var row: Dictionary = {
			"observer": tag, "callback": callback,
			"gesture_stage": str(selected_stage.get("name", "initialization")),
			"event_class": event.get_class(), "event_device": event.device,
			"window_id": mouse.window_id,
			"event_position": {"x": mouse.position.x, "y": mouse.position.y},
			"input_handled_when_observed": get_viewport().is_input_handled(),
			"process_frame": Engine.get_process_frames(),
			"observer_does_not_handle_input": true,
		}
		if event is InputEventMouseButton:
			row["button_index"] = (event as InputEventMouseButton).button_index
			row["pressed"] = (event as InputEventMouseButton).pressed
		sink.append(row)

var _application: Node
var _evidence_root: String = ""
var _input_trace: Array[Dictionary] = []
var _gui_trace: Array[Dictionary] = []
var _trace_overflow: Dictionary = {"count": 0}
var _gesture_stage: Dictionary = {"name": "initialization"}
var _connections: Array[Dictionary] = []
var _dispatch: Dictionary = {"motion": 0, "press": 0, "release": 0}
var _button_probe: Dictionary = {"gui_left_press_count": 0, "pressed_count": 0, "local_press_inside": false}
var _report: Dictionary = {
	"schema": "V076ActualMainInitialMenuInputDiagnosticV1",
	"scope": "actual_Main_initial_root_lobby_only_not_terminal_or_complete_run",
	"fixture": false, "terminal_condition_reproduced": false,
	"authority_write_or_direct_start": false,
	"signal_emission_or_direct_GUI_callback": false,
	"os_mouse_keyboard_or_focus_api_used": false,
	"no_pixels_captured": true,
	"full_state_or_debug_snapshots_constructed": false,
}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_evidence_root = OS.get_environment("V076_MENU_INPUT_DIAGNOSTIC_ROOT").replace("\\", "/").trim_suffix("/")
	if not _evidence_root.is_absolute_path() or not _evidence_root.to_lower().begins_with("e:/"):
		_fail("requires absolute E: evidence root")
		return
	if not OS.get_cmdline_user_args().has("--terminal-hidden-input=true") or DisplayServer.get_name() == "headless":
		_fail("requires explicit managed-hidden opt-in and headed renderer")
		return
	var directory_error: Error = DirAccess.make_dir_recursive_absolute(_evidence_root)
	if directory_error not in [OK, ERR_ALREADY_EXISTS]:
		_fail("cannot create E: evidence directory")
		return
	root.size = VIEWPORT_SIZE
	root.content_scale_size = VIEWPORT_SIZE
	_add_passive_probe("observer_added_before_actual_Main")
	var packed: PackedScene = load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("official Main did not load")
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	_add_passive_probe("observer_added_after_actual_Main")
	for unused in range(12):
		await process_frame
	var deadline: int = Time.get_ticks_msec() + 5000
	var lobby: Control
	var button: Button
	while Time.get_ticks_msec() < deadline:
		lobby = current_scene.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
		if is_instance_valid(lobby) and lobby.has_method("get_action_button"):
			button = lobby.call("get_action_button", "new_run") as Button
			if is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled and button.size.x > 0 and button.size.y > 0:
				break
		await process_frame
	if not is_instance_valid(button) or not is_instance_valid(lobby):
		_fail("actual initial root lobby/new_run unavailable")
		return
	var first_main_id: int = current_scene.get_instance_id()
	var actual_screen: Control = current_scene.get_node_or_null("V075GameScreen") as Control
	var actual_surface: Control = actual_screen.find_child("CombatSurface", true, false) as Control if is_instance_valid(actual_screen) else null
	if not is_instance_valid(actual_surface) or actual_surface.get_viewport() != root or not actual_surface.has_method("_combat_observatory_visible_control_rect"):
		_fail("actual root clipped-button geometry reader unavailable")
		return
	var clipped_rect: Rect2 = actual_surface.call("_combat_observatory_visible_control_rect", button)
	var center: Vector2 = clipped_rect.get_center()
	var button_size: Vector2 = button.size
	if not clipped_rect.has_area() or button.get_viewport() != root or button.get_window() != root or button.mouse_filter == Control.MOUSE_FILTER_IGNORE or not root.get_visible_rect().has_point(center) or not Rect2(Vector2.ZERO, button.size).has_point(button.get_global_transform_with_canvas().affine_inverse() * center):
		_fail("actual root-owned visible button target guard failed")
		return
	_report["target"] = {"button_path": TerminalGuiRouteObserver.safe_node_path(button), "button_instance_id": button.get_instance_id(), "lobby_getter_identity_same": lobby.call("get_action_button", "new_run") == button, "clipped_rect": _rect(clipped_rect), "center": _vector(center), "button_size": _vector(button.size)}
	_report["before_motion"] = _snapshot(center, button)
	var menu: Control = current_scene.find_child("MenuModalOverlay", true, false) as Control
	_report["menu_visible_before"] = is_instance_valid(menu) and menu.is_visible_in_tree()
	_connect_menu_gui_observers(menu)
	var button_ref: WeakRef = weakref(button)
	var press_observer: Callable = func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mouse := event as InputEventMouseButton
			if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
				_button_probe["gui_left_press_count"] = int(_button_probe["gui_left_press_count"]) + 1
				_button_probe["local_press_inside"] = Rect2(Vector2.ZERO, button_size).has_point(mouse.position)
				_button_probe["delivered_position"] = _vector(mouse.position)
				_button_probe["delivered_window_id"] = mouse.window_id
	var pressed_observer: Callable = func() -> void:
		_button_probe["pressed_count"] = int(_button_probe["pressed_count"]) + 1
	button.gui_input.connect(press_observer)
	button.pressed.connect(pressed_observer)
	_connections.append({"ref": button_ref, "signal": "gui_input", "callable": press_observer})
	_connections.append({"ref": button_ref, "signal": "pressed", "callable": pressed_observer})
	var window_id: int = root.get_window_id()
	var motion := InputEventMouseMotion.new()
	motion.window_id = window_id
	motion.position = center
	motion.global_position = center
	motion.relative = Vector2.ZERO
	motion.button_mask = 0
	_gesture_stage["name"] = "motion"
	root.push_input(motion, true)
	_dispatch["motion"] = 1
	_report["immediately_after_motion"] = _snapshot(center, button)
	await process_frame
	_report["before_press_next_frame"] = _snapshot(center, button)
	if not is_instance_valid(button) or button.is_queued_for_deletion() or not button.is_visible_in_tree() or button.disabled or not is_instance_valid(current_scene) or current_scene.get_instance_id() != first_main_id:
		_fail("actual button/Main changed before the single press")
		return
	var clipped_before_press: Rect2 = actual_surface.call("_combat_observatory_visible_control_rect", button)
	if not clipped_before_press.has_area() or not clipped_before_press.get_center().is_equal_approx(center):
		_fail("actual clipped target changed before the single press")
		return
	var press := InputEventMouseButton.new()
	press.window_id = window_id
	press.position = center
	press.global_position = center
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	_gesture_stage["name"] = "press"
	root.push_input(press, true)
	_dispatch["press"] = 1
	_report["immediately_after_press"] = _snapshot(center, button)
	await process_frame
	# Finish this exact normal gesture, even if its callback replaced Main.
	var release := InputEventMouseButton.new()
	release.window_id = window_id
	release.position = center
	release.global_position = center
	release.button_index = MOUSE_BUTTON_LEFT
	release.button_mask = 0
	release.pressed = false
	_gesture_stage["name"] = "release"
	root.push_input(release, true)
	_dispatch["release"] = 1
	_report["immediately_after_release"] = _snapshot(center, button_ref.get_ref() as Button)
	deadline = Time.get_ticks_msec() + 3000
	var normal_callback_observed: bool = false
	while Time.get_ticks_msec() < deadline:
		var setup: Dictionary = _owned_setup_observation()
		var current_menu: Control = current_scene.find_child("MenuModalOverlay", true, false) as Control if is_instance_valid(current_scene) else null
		var current_menu_hidden: bool = is_instance_valid(current_menu) and not current_menu.is_visible_in_tree()
		normal_callback_observed = int(_button_probe["gui_left_press_count"]) == 1 and int(_button_probe["pressed_count"]) == 1 and _button_probe["local_press_inside"] == true and setup.get("visible") == true and _report.get("menu_visible_before") == true and current_menu_hidden
		if normal_callback_observed:
			break
		await process_frame
	_report["after_wait"] = _snapshot(center, button_ref.get_ref() as Button)
	_report["normal_initial_menu_callback_observed"] = normal_callback_observed
	_report["actual_Main_replaced"] = is_instance_valid(current_scene) and current_scene.get_instance_id() != first_main_id
	_report["official_new_match_genesis_not_tested"] = true
	_disconnect_observers()
	_finish(normal_callback_observed)


func _add_passive_probe(tag: String) -> void:
	var probe := PassiveInputProbe.new()
	probe.name = "MenuDiagnosticPassiveInput" + str(root.get_child_count())
	probe.tag = tag
	probe.sink = _input_trace
	probe.selected_stage = _gesture_stage
	probe.overflow = _trace_overflow
	probe.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(probe)
	probe.set_process_input(true)
	probe.set_process_unhandled_input(true)


func _connect_menu_gui_observers(menu: Control) -> void:
	if not is_instance_valid(menu):
		return
	var controls: Array[Node] = menu.find_children("*", "Control", true, false)
	controls.push_front(menu)
	var count: int = 0
	for node: Node in controls:
		if count >= HIT_ROW_LIMIT:
			break
		var control: Control = node as Control
		var callback: Callable = _observe_menu_gui.bind(weakref(control), TerminalGuiRouteObserver.safe_node_path(control))
		control.gui_input.connect(callback)
		_connections.append({"ref": weakref(control), "signal": "gui_input", "callable": callback})
		count += 1
	_report["menu_gui_observer_count"] = count
	_report["menu_gui_observer_count_limit"] = HIT_ROW_LIMIT
	_report["menu_gui_observers_truncated"] = controls.size() > HIT_ROW_LIMIT


func _observe_menu_gui(event: InputEvent, control_ref: WeakRef, original_path: String) -> void:
	if not (event is InputEventMouse):
		return
	if _gui_trace.size() >= TRACE_LIMIT:
		_trace_overflow["count"] = int(_trace_overflow.get("count", 0)) + 1
		return
	var control: Control = control_ref.get_ref() as Control
	var mouse := event as InputEventMouse
	var row: Dictionary = {"control_path": original_path, "control_valid": is_instance_valid(control), "gesture_stage": str(_gesture_stage.get("name", "")), "event_class": event.get_class(), "delivered_local_position": _vector(mouse.position), "window_id": mouse.window_id, "input_handled_when_observed": root.is_input_handled(), "process_frame": Engine.get_process_frames(), "observer_does_not_handle_input": true}
	if event is InputEventMouseButton:
		row["button_index"] = (event as InputEventMouseButton).button_index
		row["pressed"] = (event as InputEventMouseButton).pressed
	_gui_trace.append(row)


func _snapshot(center: Vector2, button: Button) -> Dictionary:
	var hovered: Control = root.gui_get_hovered_control()
	var row: Dictionary = {"process_frame": Engine.get_process_frames(), "scene_tree_paused": paused, "root_input_disabled": root.is_input_disabled(), "root_input_handled": root.is_input_handled(), "root_gui_dragging": root.gui_is_dragging(), "root_mouse_position": _vector(root.get_mouse_position()), "root_visible_rect": _rect(root.get_visible_rect()), "root_final_transform": _transform(root.get_final_transform()), "root_screen_transform": _transform(root.get_screen_transform()), "root_position": _vector(root.position), "root_visible": root.visible, "hovered_control_path": TerminalGuiRouteObserver.safe_node_path(hovered) if is_instance_valid(hovered) else "", "setup": _owned_setup_observation(), "windows": _window_observations(), "visible_controls_containing_center": _visible_hit_rows(center)}
	if root.get_window_id() >= 0:
		row["native_window_position"] = _vector(DisplayServer.window_get_position(root.get_window_id()))
	if is_instance_valid(button) and button.is_inside_tree():
		row["button"] = {"path": TerminalGuiRouteObserver.safe_node_path(button), "can_process": TerminalGuiRouteObserver.safe_can_process(button), "process_mode": button.process_mode, "visible": button.is_visible_in_tree(), "disabled": button.disabled, "mouse_filter": button.mouse_filter, "transform": _transform(button.get_global_transform_with_canvas()), "ancestors": _ancestor_observations(button)}
	return row


func _owned_setup_observation() -> Dictionary:
	if not is_instance_valid(current_scene) or not current_scene.is_inside_tree() or current_scene.scene_file_path != MAIN_SCENE:
		return {"visible": false, "actual_Main_available": false}
	var screen: Control = current_scene.get_node_or_null("V075GameScreen") as Control
	if not is_instance_valid(screen):
		return {"visible": false, "actual_Screen_available": false}
	var overlay: Control = screen.get_node_or_null("%StartOverlay") as Control
	var start: Button = screen.get_node_or_null("%StartConfiguredButton") as Button
	var owned: bool = is_instance_valid(overlay) and is_instance_valid(start) and screen.get("_start_overlay") == overlay and overlay.is_ancestor_of(start) and start.get_viewport() == root
	return {"visible": owned and overlay.is_visible_in_tree() and start.is_visible_in_tree(), "owned_Setup_identity": owned, "actual_Main_instance_id": current_scene.get_instance_id(), "overlay_instance_id": overlay.get_instance_id() if is_instance_valid(overlay) else -1, "start_button_instance_id": start.get_instance_id() if is_instance_valid(start) else -1, "start_button_disabled": start.disabled if is_instance_valid(start) else true}


func _window_observations() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var windows: Array[Node] = root.find_children("*", "Window", true, false)
	windows.push_front(root)
	for node: Node in windows:
		if result.size() >= 64:
			break
		var window: Window = node as Window
		result.append({"path": TerminalGuiRouteObserver.safe_node_path(window), "class": window.get_class(), "visible": window.visible, "exclusive": window.exclusive, "transient": window.transient, "embedded": window.is_embedded(), "window_id": window.get_window_id(), "position": _vector(window.position), "size": _vector(window.size), "can_process": TerminalGuiRouteObserver.safe_can_process(window), "input_disabled": window.is_input_disabled()})
	return result


func _visible_hit_rows(center: Vector2) -> Dictionary:
	var rows: Array[Dictionary] = []
	var total: int = 0
	if not is_instance_valid(current_scene) or not current_scene.is_inside_tree():
		return {"rows": rows, "total": total}
	for node: Node in current_scene.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if not control.is_visible_in_tree() or control.get_viewport() != root:
			continue
		var transform: Transform2D = control.get_global_transform_with_canvas()
		if absf(transform.determinant()) <= 0.000001:
			continue
		if not Rect2(Vector2.ZERO, control.size).has_point(transform.affine_inverse() * center):
			continue
		total += 1
		if rows.size() < HIT_ROW_LIMIT:
			rows.append({"path": TerminalGuiRouteObserver.safe_node_path(control), "class": control.get_class(), "mouse_filter": control.mouse_filter, "can_process": TerminalGuiRouteObserver.safe_can_process(control), "process_mode": control.process_mode, "z_index": control.z_index, "top_level": control.is_set_as_top_level(), "clip_contents": control.clip_contents, "local_center": _vector(transform.affine_inverse() * center), "size": _vector(control.size)})
	return {"rows": rows, "total": total, "limit": HIT_ROW_LIMIT, "truncated": total > HIT_ROW_LIMIT, "not_an_exact_engine_hit_test": true}


func _ancestor_observations(button: Button) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var node: Node = button
	while is_instance_valid(node) and rows.size() < 32:
		rows.append({"path": TerminalGuiRouteObserver.safe_node_path(node), "class": node.get_class(), "process_mode": node.process_mode, "can_process": TerminalGuiRouteObserver.safe_can_process(node)})
		if node == root or not node.is_inside_tree():
			break
		node = node.get_parent()
	return rows


func _disconnect_observers() -> void:
	for connection: Dictionary in _connections:
		var target: Object = (connection["ref"] as WeakRef).get_ref()
		var signal_name: StringName = StringName(str(connection["signal"]))
		var callback: Callable = connection["callable"]
		if is_instance_valid(target) and target.is_connected(signal_name, callback):
			target.disconnect(signal_name, callback)
	_connections.clear()


func _vector(value: Variant) -> Dictionary:
	return {"x": value.x, "y": value.y}


func _rect(value: Rect2) -> Dictionary:
	return {"x": value.position.x, "y": value.position.y, "width": value.size.x, "height": value.size.y}


func _transform(value: Transform2D) -> Dictionary:
	return {"x": _vector(value.x), "y": _vector(value.y), "origin": _vector(value.origin)}


func _fail(reason: String) -> void:
	_report["failure_reason"] = reason
	_disconnect_observers()
	_finish(false)


func _finish(accepted: bool) -> void:
	_report["gesture_dispatch"] = _dispatch
	_report["normal_button_delivery"] = _button_probe
	_report["passive_input_trace"] = _input_trace
	_report["actual_menu_gui_delivery_trace"] = _gui_trace
	_report["trace_limit"] = TRACE_LIMIT
	_report["trace_overflow_count"] = int(_trace_overflow.get("count", 0))
	_report["gesture_callback_pass"] = accepted
	_report["status"] = "PASS" if accepted else "FAIL"
	if not _evidence_root.is_empty() and DirAccess.dir_exists_absolute(_evidence_root):
		var output := FileAccess.open(_evidence_root + "/actual-main-initial-menu-input.json", FileAccess.WRITE)
		if output != null:
			output.store_string(JSON.stringify(_report, "\t") + "\n")
			output.flush()
			output.close()
	print("V076_MAIN_MENU_INPUT_DIAGNOSTIC|status=%s|scope=initial_actual_Main_only|motion=%d|press=%d|release=%d|gui_press=%d|pressed=%d|terminal_tested=false|genesis_tested=false" % ["PASS" if accepted else "FAIL", int(_dispatch["motion"]), int(_dispatch["press"]), int(_dispatch["release"]), int(_button_probe["gui_left_press_count"]), int(_button_probe["pressed_count"])])
	quit(0 if accepted else 1)
