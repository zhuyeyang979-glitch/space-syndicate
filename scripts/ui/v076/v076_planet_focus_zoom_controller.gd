extends Node
class_name V076PlanetFocusZoomController
## Presentation-only adapter: the existing MapView remains the sole wheel/zoom owner.
## The layout changes the same PlanetBoard's rectangle; no second map or runtime data.

signal focus_changed(active: bool)

const FEATURE_ENV := "V076_EXPANDED_PLAYFIELD_LAYOUT"
const EXTRA_WHEEL_COUNT := 3
const EXTRA_ZOOM_THRESHOLD := 0.20
const EXTRA_WHEEL_WINDOW_MS := 900
const ZOOM_LIMIT_EPSILON := 0.0001
const CAMERA_FIELDS := [
	"_view_zoom", "_target_view_zoom", "_view_center_m",
	"_focus_start_center_m", "_focus_target_center_m", "_focus_target_district",
	"_focus_rotation_elapsed", "_focus_rotation_duration", "_focus_beacon_elapsed",
]

var _screen: Control
var _layout: Node
var _board: Control
var _map_view: Control
var _return_button: Button
var _candidate_requested: bool = OS.get_environment(FEATURE_ENV) == "1"
var _active := false
var _saved_camera: Dictionary = {}
var _saved_gui_focus: WeakRef
var _before_wheel: Dictionary = {}
var _last_target_zoom := 0.0
var _extra_wheel_count := 0
var _extra_zoom := 0.0
var _first_extra_ms := -1
var _last_extra_ms := -1
var _exit_zoom_threshold := 0.0
var _exit_queued := false
var _entry_count := 0
var _leave_count := 0
var _last_reason := "unbound"


func _ready() -> void:
	set_process(false)
	set_process_input(_candidate_requested)


func bind_screen(screen: Control) -> void:
	leave_focus("screen_rebound")
	_disconnect_map()
	if is_instance_valid(_return_button):
		_return_button.queue_free()
	_return_button = null
	_screen = screen
	_board = null
	_map_view = null
	if is_instance_valid(_screen):
		_board = _screen.get_node_or_null("%PlanetBoard") as Control
		if _board == null:
			_board = _screen.find_child("PlanetBoard", true, false) as Control
		if _board != null and _board.has_method("get_embedded_map_view"):
			_map_view = _board.call("get_embedded_map_view") as Control
	if is_instance_valid(_map_view) and _candidate_requested:
		_map_view.gui_input.connect(_on_map_gui_input)
		_map_view.mouse_exited.connect(_reset_wheel_intent)
		_last_target_zoom = float(_projection().get("target_view_zoom", 0.0))
	_reset_wheel_intent()
	set_process_input(_candidate_requested)
	_last_reason = "bound"


func bind_layout(layout: Node) -> void:
	leave_focus("layout_rebound")
	if is_instance_valid(_layout) and _layout.has_signal("layout_applied"):
		if _layout.is_connected("layout_applied", _on_layout_applied):
			_layout.disconnect("layout_applied", _on_layout_applied)
	_layout = layout
	if is_instance_valid(_layout) and _layout.has_signal("layout_applied"):
		_layout.connect("layout_applied", _on_layout_applied)


func set_candidate_enabled(enabled: bool) -> void:
	if not enabled:
		leave_focus("candidate_disabled")
	_candidate_requested = enabled
	_reset_wheel_intent()
	_before_wheel.clear()
	if enabled and is_instance_valid(_map_view):
		if not _map_view.gui_input.is_connected(_on_map_gui_input):
			_map_view.gui_input.connect(_on_map_gui_input)
		if not _map_view.mouse_exited.is_connected(_reset_wheel_intent):
			_map_view.mouse_exited.connect(_reset_wheel_intent)
		_last_target_zoom = float(_projection().get("target_view_zoom", 0.0))
	elif not enabled:
		_disconnect_map()
	set_process_input(enabled)


func candidate_enabled() -> bool:
	return (
		_candidate_requested
		and is_instance_valid(_screen)
		and is_instance_valid(_map_view)
		and is_instance_valid(_layout)
		and _layout.has_method("candidate_enabled")
		and bool(_layout.call("candidate_enabled"))
		and _layout.has_method("set_planet_focus_enabled")
		and _layout.has_method("get_planet_rect")
	)


func enter_focus(reason: String = "requested") -> bool:
	if _active:
		return true
	if not candidate_enabled() or not _screen.is_visible_in_tree() or not _map_view.is_visible_in_tree():
		return false
	var projection := _projection()
	if projection.is_empty():
		return false
	_saved_camera.clear()
	for field in CAMERA_FIELDS:
		_saved_camera[field] = _map_view.get(field)
	var previous_focus := _screen.get_viewport().gui_get_focus_owner()
	_saved_gui_focus = weakref(previous_focus) if previous_focus != null else null
	_exit_zoom_threshold = maxf(
		float(projection.get("zoom_min", 0.72)),
		float(projection.get("target_view_zoom", 1.85)) - 3.0 * float(projection.get("zoom_step", 0.08))
	)
	_active = true
	_layout.call("set_planet_focus_enabled", true)
	_ensure_return_button()
	_return_button.show()
	_map_view.grab_focus()
	_entry_count += 1
	_last_reason = reason
	_reset_wheel_intent()
	set_process(true)
	focus_changed.emit(true)
	return true


func leave_focus(reason: String = "requested") -> bool:
	if not _active:
		_reset_wheel_intent()
		return false
	_active = false
	_exit_queued = false
	if is_instance_valid(_return_button):
		_return_button.hide()
	if is_instance_valid(_layout) and _layout.has_method("set_planet_focus_enabled"):
		_layout.call("set_planet_focus_enabled", false)
	if is_instance_valid(_map_view):
		# Continuous zoom return: preserve the player's navigated camera position
		# (_view_center_m), live selected region, and active commodity flow filter.
		# Smoothly settle zoom to an ergonomic embedded distance if needed.
		var proj := _projection()
		var zoom_min := float(proj.get("zoom_min", 0.72))
		var zoom_max := float(proj.get("zoom_max", 1.85))
		var cur_zoom := clampf(float(proj.get("target_view_zoom", 1.15)), zoom_min, zoom_max * 0.92)
		_map_view.set("_view_zoom", cur_zoom)
		_map_view.set("_target_view_zoom", cur_zoom)
		if _map_view.has_method("_mark_interaction_detail_dirty"):
			_map_view.call("_mark_interaction_detail_dirty")
		_map_view.queue_redraw()
		if _map_view.has_method("_update_sceneized_projection_nodes"):
			_map_view.call_deferred("_update_sceneized_projection_nodes")
		_last_target_zoom = float(_projection().get("target_view_zoom", 0.0))
	if _saved_gui_focus != null:
		var previous_focus := _saved_gui_focus.get_ref() as Control
		if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree():
			previous_focus.grab_focus()
	_saved_gui_focus = null
	_saved_camera.clear()
	_leave_count += 1
	_last_reason = reason
	_reset_wheel_intent()
	set_process(false)
	focus_changed.emit(false)
	return true


func focus_snapshot() -> Dictionary:
	var projection := _projection()
	return {
		"candidate_requested": _candidate_requested,
		"candidate_enabled": candidate_enabled(),
		"active": _active,
		"extra_wheel_count": _extra_wheel_count,
		"extra_zoom": _extra_zoom,
		"extra_wheel_required": EXTRA_WHEEL_COUNT,
		"extra_zoom_threshold": EXTRA_ZOOM_THRESHOLD,
		"extra_wheel_window_ms": EXTRA_WHEEL_WINDOW_MS,
		"exit_zoom_threshold": _exit_zoom_threshold,
		"entry_count": _entry_count,
		"leave_count": _leave_count,
		"last_reason": _last_reason,
		"view_zoom": float(projection.get("view_zoom", 0.0)),
		"target_view_zoom": float(projection.get("target_view_zoom", 0.0)),
		"map_instance_id": _map_view.get_instance_id() if is_instance_valid(_map_view) else 0,
		"return_button_visible": is_instance_valid(_return_button) and _return_button.is_visible_in_tree(),
		"return_button_rect": _return_button.get_global_rect() if is_instance_valid(_return_button) else Rect2(),
		"camera_state_persisted": false,
		"wheel_zoom_owner": "existing_map_view",
	}


func _input(event: InputEvent) -> void:
	if _active and event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and (key.keycode == KEY_ESCAPE or key.is_action_pressed("ui_cancel")):
			leave_focus("escape")
			get_viewport().set_input_as_handled()
			return
	_before_wheel.clear()
	if not candidate_enabled():
		_reset_wheel_intent()
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_before_wheel = {
				"button": mouse.button_index,
				"point": mouse.position,
				"projection": _projection(),
			}
			if not _planet_contains(mouse.position):
				_reset_wheel_intent()
	elif event is InputEventMouseMotion:
		if not _planet_contains((event as InputEventMouseMotion).position):
			_reset_wheel_intent()


func _on_map_gui_input(event: InputEvent) -> void:
	if not candidate_enabled() or not event is InputEventMouseButton:
		return
	var mouse := event as InputEventMouseButton
	if not mouse.pressed or not mouse.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return
	var global_point := _map_view.get_global_transform_with_canvas() * mouse.position
	if not _planet_contains(global_point):
		_reset_wheel_intent()
		return
	var hovered := _screen.get_viewport().gui_get_hovered_control()
	if hovered != _map_view and (hovered == null or not _map_view.is_ancestor_of(hovered)):
		_reset_wheel_intent()
		return
	var projection := _projection()
	# GUI receives a transformed event copy, so match coordinates and button,
	# then consume the before-snapshot once instead of comparing object IDs.
	var before: Dictionary = {}
	if int(_before_wheel.get("button", 0)) == mouse.button_index:
		var before_point: Vector2 = _before_wheel.get("point", Vector2.INF)
		if before_point.distance_squared_to(global_point) <= 4.0:
			before = _before_wheel.get("projection", {})
	_before_wheel.clear()
	var target_before := float(before.get("target_view_zoom", _last_target_zoom))
	var zoom_max := float(projection.get("zoom_max", 1.85))
	var zoom_step := float(projection.get("zoom_step", 0.08))
	_last_target_zoom = clampf(
		target_before + (zoom_step if mouse.button_index == MOUSE_BUTTON_WHEEL_UP else -zoom_step),
		float(projection.get("zoom_min", 0.72)), zoom_max
	)
	if mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_reset_wheel_intent()
		# The signal may precede the native _gui_input callback. Defer restoration
		# so the original downward wheel finishes exactly once before leaving.
		if _active and target_before - zoom_step <= _exit_zoom_threshold + ZOOM_LIMIT_EPSILON and not _exit_queued:
			_exit_queued = true
			call_deferred("_leave_after_zoom_out")
		return
	if _active or target_before < zoom_max - ZOOM_LIMIT_EPSILON:
		_reset_wheel_intent()
		return
	var now_ms := Time.get_ticks_msec()
	if _first_extra_ms < 0 or now_ms - _first_extra_ms > EXTRA_WHEEL_WINDOW_MS:
		_reset_wheel_intent()
		_first_extra_ms = now_ms
	_last_extra_ms = now_ms
	_extra_wheel_count += 1
	_extra_zoom += zoom_step * clampf(mouse.factor, 0.0, 1.0)
	if _extra_wheel_count >= EXTRA_WHEEL_COUNT and _extra_zoom >= EXTRA_ZOOM_THRESHOLD:
		# Changing layout is deferred until the existing GUI wheel completes.
		call_deferred("_enter_after_extra_wheel")


func _enter_after_extra_wheel() -> void:
	if _extra_wheel_count < EXTRA_WHEEL_COUNT or _last_extra_ms < 0:
		return
	if Time.get_ticks_msec() - _last_extra_ms <= EXTRA_WHEEL_WINDOW_MS:
		enter_focus("extra_wheel_at_limit")


func _leave_after_zoom_out() -> void:
	_exit_queued = false
	if _active and float(_projection().get("target_view_zoom", INF)) <= _exit_zoom_threshold + ZOOM_LIMIT_EPSILON:
		leave_focus("zoom_out")


func _planet_contains(point: Vector2) -> bool:
	if not is_instance_valid(_map_view) or not _map_view.is_visible_in_tree():
		return false
	var planet_rect: Rect2 = _layout.call("get_planet_rect") if is_instance_valid(_layout) and _layout.has_method("get_planet_rect") else Rect2()
	return planet_rect.has_area() and planet_rect.has_point(point) and _map_view.get_global_rect().has_point(point)


func _projection() -> Dictionary:
	if is_instance_valid(_map_view) and _map_view.has_method("get_projection_debug_snapshot"):
		return _map_view.call("get_projection_debug_snapshot") as Dictionary
	return {}


func _reset_wheel_intent() -> void:
	_extra_wheel_count = 0
	_extra_zoom = 0.0
	_first_extra_ms = -1
	_last_extra_ms = -1


func _ensure_return_button() -> void:
	if is_instance_valid(_return_button):
		return
	_return_button = Button.new()
	_return_button.name = "PlanetFocusReturnButton"
	_return_button.text = tr("返回桌面 · Esc")
	_return_button.tooltip_text = tr("返回桌面；向下滚动也可返回")
	_return_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_return_button.focus_mode = Control.FOCUS_ALL
	_return_button.add_theme_font_size_override("font_size", 14)
	_return_button.custom_minimum_size = Vector2(168.0, 34.0)
	_screen.add_child(_return_button)
	_return_button.set_as_top_level(true)
	_return_button.z_index = 100
	_return_button.position = _screen.get_global_rect().position + Vector2(16.0, 8.0)
	_return_button.size = Vector2(168.0, 34.0)
	_return_button.pressed.connect(_on_return_pressed)


func _on_return_pressed() -> void:
	leave_focus("return_button")


func _on_layout_applied(_snapshot: Dictionary) -> void:
	if _active and not candidate_enabled():
		leave_focus("layout_disabled")
	if _active and is_instance_valid(_return_button):
		_return_button.position = _screen.get_global_rect().position + Vector2(16.0, 8.0)


func _process(_delta: float) -> void:
	if _active and (not candidate_enabled() or not _screen.is_visible_in_tree() or not _map_view.is_visible_in_tree()):
		leave_focus("screen_hidden")


func _disconnect_map() -> void:
	if is_instance_valid(_map_view):
		if _map_view.gui_input.is_connected(_on_map_gui_input):
			_map_view.gui_input.disconnect(_on_map_gui_input)
		if _map_view.mouse_exited.is_connected(_reset_wheel_intent):
			_map_view.mouse_exited.disconnect(_reset_wheel_intent)


func _exit_tree() -> void:
	leave_focus("controller_exit")
	_disconnect_map()
	if is_instance_valid(_return_button):
		_return_button.queue_free()
