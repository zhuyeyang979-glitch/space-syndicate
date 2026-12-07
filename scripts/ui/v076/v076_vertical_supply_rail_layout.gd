extends Control
class_name V076VerticalSupplyRailLayout
## Presentation-only orientation for the existing authorized supply rail.
## No card payload, owner, purchase signal, or supply authority is accessed.

@export var source_panel_path := NodePath("RootMargin/Shell/TrackPanel")
@export var source_rail_path := NodePath("RootMargin/Shell/TrackPanel/TrackMargin/TrackRows/TrackScroll/TrackRail")
@export var source_scroll_path := NodePath("RootMargin/Shell/TrackPanel/TrackMargin/TrackRows/TrackScroll")
@export var source_header_path := NodePath("RootMargin/Shell/TrackPanel/TrackMargin/TrackRows/TrackHeader")
@export_range(0, 20, 1) var vertical_separation := 8

const AXIS_META := &"v076_vertical_supply_layout"

@onready var _content: Control = $Content

var _screen: Control
var _panel: Control
var _rail: BoxContainer
var _scroll: ScrollContainer
var _header: BoxContainer
var _preferences: Button
var _preference_visibility := {}
var _active := false
var _reconcile_scheduled := false
var _reconciling := false
var _saved: Dictionary = {}
var _focus_saved: Dictionary = {}
var _width_saved: Dictionary = {}
var _requested_column_width := 0.0
var _column_width := 0.0
var _card_width := 0.0
var _max_card_minimum_width := 0.0
var _fault := ""
var _activation_count := 0
var _reconcile_count := 0


func bind_screen(screen: Control) -> bool:
	if _active:
		deactivate()
	_screen = screen
	_fault = ""
	if not is_instance_valid(_screen):
		_fault = "supply_screen_missing"
		return false
	_panel = _screen.get_node_or_null(source_panel_path) as Control
	_scroll = _screen.get_node_or_null(source_scroll_path) as ScrollContainer
	_rail = _screen.get_node_or_null(source_rail_path) as BoxContainer
	_header = _screen.get_node_or_null(source_header_path) as BoxContainer
	if _panel == null or _scroll == null or _rail == null or _header == null:
		_fault = "supply_layout_nodes_missing"
		return false
	if _rail is HBoxContainer or _rail is VBoxContainer \
		or _header is HBoxContainer or _header is VBoxContainer:
		_fault = "supply_box_orientation_fixed"
		return false
	if _rail.get_parent() != _scroll:
		_fault = "supply_rail_parent_unexpected"
		return false
	return true


func set_column_width(width: float) -> void:
	_requested_column_width = clampf(width, 120.0, 400.0) if width > 0.0 else 0.0
	_schedule_reconcile()


func _effective_column_width() -> float:
	if _requested_column_width > 0.0:
		return _requested_column_width
	var viewport_size := _screen.get_viewport_rect().size
	return 232.0 if viewport_size.x >= 1500.0 and viewport_size.y >= 880.0 else 204.0


func activate(dock_parent: Control) -> bool:
	if _active:
		return dock_parent == _panel
	if not is_instance_valid(_content) or not is_instance_valid(_rail) \
		or not is_instance_valid(_header) or dock_parent != _panel:
		_fault = "supply_dock_binding_missing"
		return false
	# Finish only a pre-existing presentation tween through its original callback.
	# The rule owner and authority sequence are never advanced by the layout.
	_settle_original_handoff()
	_saved = {
		"rail": _capture_control(_rail),
		"header": _capture_control(_header),
		"panel": _capture_control(_panel),
		"scroll": _capture_control(_scroll),
		"rail_parent": _rail.get_parent(),
		"rail_index": _rail.get_index(),
		"rail_vertical": _rail.vertical,
		"header_vertical": _header.vertical,
		"rail_meta_present": _rail.has_meta(AXIS_META),
		"rail_meta": _rail.get_meta(AXIS_META) if _rail.has_meta(AXIS_META) else null,
		"rail_separation_override": _rail.has_theme_constant_override("separation"),
		"rail_separation": _rail.get_theme_constant("separation"),
		"scroll_horizontal_mode": _scroll.horizontal_scroll_mode,
		"scroll_vertical_mode": _scroll.vertical_scroll_mode,
		"scroll_horizontal": _scroll.scroll_horizontal,
		"scroll_vertical": _scroll.scroll_vertical,
		"scroll_follow_focus": _scroll.follow_focus,
		"labels": [],
	}
	for child in _header.get_children():
		var label := child as Label
		if label != null:
			(_saved["labels"] as Array).append({
				"control": label,
				"autowrap_mode": label.autowrap_mode,
				"horizontal_flags": label.size_flags_horizontal,
			})
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.size_flags_horizontal = Control.SIZE_FILL
	_rail.reparent(_content, false)
	_content.reparent(_scroll, false)
	_content.visible = true
	_content.mouse_filter = Control.MOUSE_FILTER_PASS
	_rail.vertical = true
	_header.vertical = true
	if not is_instance_valid(_preferences):
		_preferences = Button.new()
		_preferences.name = "SupplySettingsToggle"
		_preferences.toggle_mode = true
		_preferences.toggled.connect(_set_preferences_open)
		_header.add_child(_preferences)
		_header.move_child(_preferences, _header.get_node("StanceLabel").get_index())
	_preferences.text = tr("补给偏好", &"player_table")
	_preferences.show()
	_preferences.set_pressed_no_signal(false)
	for key in ["StanceLabel", "IncreaseOption", "DecreaseOption", "ApplyStanceButton"]:
		_preference_visibility[key] = (_header.get_node(key) as Control).visible
	_set_preferences_open(false)
	_rail.set_meta(AXIS_META, true)
	_rail.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_rail.position = Vector2.ZERO
	_rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rail.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_rail.add_theme_constant_override("separation", vertical_separation)
	_scroll.scroll_horizontal = 0
	_scroll.scroll_vertical = 0
	_scroll.follow_focus = true
	_active = true
	_activation_count += 1
	_connect_layout_signals()
	_reconcile()
	_schedule_reconcile()
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_instance_valid(_preferences):
		_preferences.text = tr("补给偏好", &"player_table")


func _set_preferences_open(open: bool) -> void:
	for key in _preference_visibility:
		(_header.get_node(key) as Control).visible = open and bool(_preference_visibility[key])


func deactivate() -> void:
	if not _active:
		return
	_settle_original_handoff()
	_active = false
	_set_preferences_open(true)
	_preference_visibility.clear()
	if is_instance_valid(_preferences):
		_preferences.hide()
	_disconnect_layout_signals()
	for value in _focus_saved.values():
		var record := value as Dictionary
		var source_ref := record.get("control") as WeakRef
		var card := source_ref.get_ref() as Control if source_ref != null else null
		if is_instance_valid(card):
			card.focus_neighbor_top = record["top"]
			card.focus_neighbor_bottom = record["bottom"]
	_focus_saved.clear()
	for value in _width_saved.values():
		var record := value as Dictionary
		var source_ref := record.get("control") as WeakRef
		var source := source_ref.get_ref() as Control if source_ref != null else null
		if not is_instance_valid(source):
			continue
		source.custom_minimum_size = record["custom_minimum_size"]
		if source is Label:
			var label := source as Label
			label.autowrap_mode = int(record["autowrap_mode"])
			label.text_overrun_behavior = int(record["text_overrun_behavior"])
			label.clip_text = bool(record["clip_text"])
			label.max_lines_visible = int(record["max_lines_visible"])
			if bool(record["font_size_override_present"]):
				label.add_theme_font_size_override("font_size", int(record["font_size_override"]))
			else:
				label.remove_theme_font_size_override("font_size")
	_width_saved.clear()
	var original_parent := _saved.get("rail_parent") as Node
	if is_instance_valid(_rail) and is_instance_valid(original_parent):
		_rail.reparent(original_parent, false)
		original_parent.move_child(_rail, clampi(int(_saved["rail_index"]), 0, original_parent.get_child_count() - 1))
		_rail.vertical = bool(_saved["rail_vertical"])
		if bool(_saved["rail_meta_present"]):
			_rail.set_meta(AXIS_META, _saved["rail_meta"])
		else:
			_rail.remove_meta(AXIS_META)
		if bool(_saved["rail_separation_override"]):
			_rail.add_theme_constant_override("separation", int(_saved["rail_separation"]))
		else:
			_rail.remove_theme_constant_override("separation")
		_restore_control(_rail, _saved["rail"])
	if is_instance_valid(_content):
		_content.reparent(self, false)
		_content.visible = false
	if is_instance_valid(_header):
		_header.vertical = bool(_saved["header_vertical"])
		_restore_control(_header, _saved["header"])
	for value in _saved.get("labels", []):
		var record := value as Dictionary
		var label := record.get("control") as Label
		if is_instance_valid(label):
			label.autowrap_mode = int(record["autowrap_mode"])
			label.size_flags_horizontal = int(record["horizontal_flags"])
	if is_instance_valid(_panel):
		_restore_control(_panel, _saved["panel"])
	if is_instance_valid(_scroll):
		_restore_control(_scroll, _saved["scroll"])
		_scroll.horizontal_scroll_mode = int(_saved["scroll_horizontal_mode"])
		_scroll.vertical_scroll_mode = int(_saved["scroll_vertical_mode"])
		_scroll.follow_focus = bool(_saved["scroll_follow_focus"])
		_scroll.scroll_horizontal = int(_saved["scroll_horizontal"])
		_scroll.scroll_vertical = int(_saved["scroll_vertical"])
	if is_instance_valid(_rail):
		_rail.queue_sort()
	_saved.clear()


func _exit_tree() -> void:
	deactivate()


func _settle_original_handoff() -> void:
	if is_instance_valid(_screen) and _screen.has_method("_settle_active_track_handoff_before_projection_refresh"):
		_screen.call("_settle_active_track_handoff_before_projection_refresh")


func _connect_layout_signals() -> void:
	_rail.sort_children.connect(_schedule_reconcile)
	_scroll.resized.connect(_schedule_reconcile)
	_content.resized.connect(_schedule_reconcile)


func _disconnect_layout_signals() -> void:
	for source in [_rail, _scroll, _content]:
		if not is_instance_valid(source):
			continue
		var signal_name := &"sort_children" if source == _rail else &"resized"
		if source.is_connected(signal_name, _schedule_reconcile):
			source.disconnect(signal_name, _schedule_reconcile)


func _schedule_reconcile() -> void:
	if not _active or _reconcile_scheduled or _reconciling:
		return
	_reconcile_scheduled = true
	call_deferred("_reconcile")


func _reconcile() -> void:
	_reconcile_scheduled = false
	if not _active or _reconciling or not is_instance_valid(_rail) \
		or not is_instance_valid(_scroll) or not is_instance_valid(_content):
		return
	_reconciling = true
	# Existing snapshot refresh sets legacy clipping policy on this same scroll.
	# Reapply only presentation properties after its native deferred rail sort.
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.clip_contents = true
	_panel.clip_contents = true
	_rail.clip_contents = false
	_column_width = _effective_column_width()
	# Use the requested column, never a width already enlarged by child text.
	var panel_style := _panel.get_theme_stylebox("panel")
	var panel_inset := panel_style.get_minimum_size().x if panel_style != null else 0.0
	var track_margin := _scroll.get_parent().get_parent() as MarginContainer
	var margin_inset := float(track_margin.get_theme_constant("margin_left") + track_margin.get_theme_constant("margin_right")) if track_margin != null else 0.0
	var bar := _scroll.get_v_scroll_bar()
	var scrollbar_width := maxf(16.0, bar.get_combined_minimum_size().x)
	_card_width = maxf(96.0, _column_width - panel_inset - margin_inset - scrollbar_width)
	_reconcile_card_widths()
	_rail.custom_minimum_size.x = 0.0
	_scroll.custom_minimum_size.x = 0.0
	var minimum := _rail.get_combined_minimum_size()
	# The wrapper scrolls vertically; its own x minimum must not propagate the
	# former horizontal rail's text widths into the panel.
	_content.custom_minimum_size = Vector2(0.0, minimum.y)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_rail.size = Vector2(_card_width, minimum.y)
	_panel.size.x = _column_width
	_reconcile_focus()
	_reconcile_count += 1
	_reconciling = false


func _reconcile_card_widths() -> void:
	var current_ids := {}
	_max_card_minimum_width = 0.0
	for child in _rail.get_children():
		var card := child as Control
		if card == null:
			continue
		var descendants: Array[Control] = [card]
		var cursor := 0
		while cursor < descendants.size():
			var control := descendants[cursor]
			cursor += 1
			for nested in control.get_children():
				if nested is Control:
					descendants.append(nested as Control)
			var control_id := control.get_instance_id()
			current_ids[control_id] = true
			if not _width_saved.has(control_id):
				var record := {
					"control": weakref(control),
					"custom_minimum_size": control.custom_minimum_size,
				}
				if control is Label:
					var label := control as Label
					record["autowrap_mode"] = label.autowrap_mode
					record["text_overrun_behavior"] = label.text_overrun_behavior
					record["clip_text"] = label.clip_text
					record["max_lines_visible"] = label.max_lines_visible
					record["font_size_override_present"] = label.has_theme_font_size_override("font_size")
					record["font_size_override"] = label.get_theme_font_size("font_size")
				_width_saved[control_id] = record
			var width_limit := _card_width if control == card else maxf(0.0, _card_width - 16.0)
			control.custom_minimum_size.x = minf(control.custom_minimum_size.x, width_limit)
			if control == card and card.has_meta("vertical_supply_row_height"):
				control.custom_minimum_size.y = maxf(
					(_width_saved[control_id]["custom_minimum_size"] as Vector2).y,
					float(card.get_meta("vertical_supply_row_height"))
				)
			if control is Label:
				# Keep names, price and restrictions visible by growing rows;
				# do not trim their text or replace the original card payload.
				var label := control as Label
				label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
				label.clip_text = false
				label.max_lines_visible = -1
				if card is V074TrackCardButton:
					# Identify semantic labels by their owned references, never text or payload.
					var title := card.get("_title") as Label
					var meta := card.get("_meta") as Label
					var badge := card.get("_badge") as Label
					if label == title or label == meta or label == badge:
						label.add_theme_font_size_override("font_size", 14 if label == title else 12)
		_max_card_minimum_width = maxf(_max_card_minimum_width, card.get_combined_minimum_size().x)
	for old_id in _width_saved.keys():
		if not current_ids.has(old_id):
			_width_saved.erase(old_id)


func _reconcile_focus() -> void:
	var focusable: Array[Control] = []
	var current_ids := {}
	for child in _rail.get_children():
		var card := child as Control
		if card == null or card.focus_mode == Control.FOCUS_NONE:
			continue
		var card_id := card.get_instance_id()
		current_ids[card_id] = true
		if not _focus_saved.has(card_id):
			_focus_saved[card_id] = {
				"control": weakref(card),
				"top": card.focus_neighbor_top,
				"bottom": card.focus_neighbor_bottom,
			}
		focusable.append(card)
	for old_id in _focus_saved.keys():
		if not current_ids.has(old_id):
			_focus_saved.erase(old_id)
	for index in range(focusable.size()):
		var card := focusable[index]
		card.focus_neighbor_top = card.get_path_to(focusable[index - 1]) if index > 0 else NodePath("")
		card.focus_neighbor_bottom = card.get_path_to(focusable[index + 1]) if index + 1 < focusable.size() else NodePath("")


func _capture_control(control: Control) -> Dictionary:
	return {
		"custom_minimum_size": control.custom_minimum_size,
		"horizontal_flags": control.size_flags_horizontal,
		"vertical_flags": control.size_flags_vertical,
		"clip_contents": control.clip_contents,
		"position": control.position,
		"size": control.size,
		"anchor_left": control.anchor_left,
		"anchor_top": control.anchor_top,
		"anchor_right": control.anchor_right,
		"anchor_bottom": control.anchor_bottom,
		"offset_left": control.offset_left,
		"offset_top": control.offset_top,
		"offset_right": control.offset_right,
		"offset_bottom": control.offset_bottom,
	}


func _restore_control(control: Control, saved: Dictionary) -> void:
	control.custom_minimum_size = saved["custom_minimum_size"]
	control.size_flags_horizontal = int(saved["horizontal_flags"])
	control.size_flags_vertical = int(saved["vertical_flags"])
	control.clip_contents = bool(saved["clip_contents"])
	control.anchor_left = float(saved["anchor_left"])
	control.anchor_top = float(saved["anchor_top"])
	control.anchor_right = float(saved["anchor_right"])
	control.anchor_bottom = float(saved["anchor_bottom"])
	control.offset_left = float(saved["offset_left"])
	control.offset_top = float(saved["offset_top"])
	control.offset_right = float(saved["offset_right"])
	control.offset_bottom = float(saved["offset_bottom"])


func layout_snapshot() -> Dictionary:
	var child_ids: Array[int] = []
	var slot_order: Array[int] = []
	var focusable_count := 0
	if is_instance_valid(_rail):
		for child in _rail.get_children():
			if child is Control:
				child_ids.append(child.get_instance_id())
				slot_order.append(int(child.get_meta("track_local_slot_index", -1)))
				focusable_count += 1 if (child as Control).focus_mode != Control.FOCUS_NONE else 0
	return {
		"schema": "V076VerticalSupplyRailLayoutV1",
		"active": _active,
		"axis": "y" if _active else "x",
		"fault": _fault,
		"activation_count": _activation_count,
		"reconcile_count": _reconcile_count,
		"rail_instance_id": _rail.get_instance_id() if is_instance_valid(_rail) else 0,
		"scroll_instance_id": _scroll.get_instance_id() if is_instance_valid(_scroll) else 0,
		"source_child_control_ids": child_ids,
		"source_slot_order": slot_order,
		"focusable_card_count": focusable_count,
		"scroll_vertical": _scroll.scroll_vertical if is_instance_valid(_scroll) else 0,
		"scroll_viewport_rect": _scroll.get_global_rect() if is_instance_valid(_scroll) else Rect2(),
		"content_height": _content.size.y if is_instance_valid(_content) else 0.0,
		"requested_column_width": _column_width,
		"card_available_width": _card_width,
		"maximum_card_minimum_width": _max_card_minimum_width,
		"card_width_overflow": maxf(0.0, _max_card_minimum_width - _card_width),
		"rail_minimum_width": _rail.get_combined_minimum_size().x if is_instance_valid(_rail) else 0.0,
		"header_minimum_width": _header.get_combined_minimum_size().x if is_instance_valid(_header) else 0.0,
		"existing_controls_reused": true,
		"card_clone_count": 0,
		"purchase_signal_rebindings": 0,
		"owner_rule_data_reads": 0,
	}
