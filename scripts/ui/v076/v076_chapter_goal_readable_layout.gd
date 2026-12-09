extends Control
## Presentation-only chapter goal layout for the existing planet-first table.
## The Coordinator alone owns HUD visibility, text, progress and abort callbacks.

signal layout_applied(snapshot: Dictionary)

const SCHEMA := "V076ChapterGoalReadableLayoutV1"
const HEADER_PATH := "RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow"
const PLANET_PATH := "RootMargin/Shell/TableArea/PlanetBoard"
const CHIP_HEIGHT := 36.0
const COMPACT_WIDTH := 700.0
const DETAIL_WIDTH := 408.0
const DETAIL_HEIGHT := 264.0

var _screen: Control
var _hud: PanelContainer
var _goal: Label
var _abort: Button
var _goal_row: Control
var _layout: Node
var _focus_controller: Node
var _primary: Control
var _brand: Label
var _phase: Control
var _planet: Control
var _toggle: Button
var _strip: HBoxContainer
var _table_candidate_enabled := false
var _detail: PanelContainer
var _detail_column: VBoxContainer
var _close: Button
var _scroll: ScrollContainer
var _enabled := false
var _expanded := false
var _compact_progress := ""
var _focus := false
var _pending := false
var _applying := false
var _exiting := false
var _saved: Dictionary = {}
var _connections: Array[Dictionary] = []
var _generation := 0
var _last_error := ""
var _last_restore_complete := true
var _original_panel_style: StyleBox


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)
	set_process_input(false)


func bind_hud(screen: Control, hud: PanelContainer, goal: Label, abort: Button) -> bool:
	if _exiting or not _connections.is_empty():
		return false
	_screen = screen
	_hud = hud
	_goal = goal
	_abort = abort
	if not is_instance_valid(screen) or not is_instance_valid(hud) \
		or not is_instance_valid(goal) or not is_instance_valid(abort):
		_last_error = "chapter_hud_binding_missing"
		return false
	_goal_row = goal.get_parent() as Control
	_layout = screen.get_node_or_null("PlanetFirstLayout")
	_focus_controller = screen.get_node_or_null("PlanetFocusZoom")
	_primary = screen.get_node_or_null(HEADER_PATH) as Control
	_brand = screen.get_node_or_null(HEADER_PATH + "/TitleStack/BrandLabel") as Label
	_phase = screen.get_node_or_null(HEADER_PATH + "/PhaseLabel") as Control
	_planet = screen.get_node_or_null(PLANET_PATH) as Control
	if _goal_row == null or _goal_row.get_parent() != hud or abort.get_parent() != _goal_row \
		or _layout == null or _primary == null or _brand == null or _phase == null or _planet == null:
		_last_error = "chapter_layout_surface_missing"
		return false
	_build_surface()
	_connect_signal(_layout, &"candidate_changed", _on_candidate_changed)
	_connect_signal(_layout, &"layout_applied", _on_table_layout_applied)
	_connect_signal(_focus_controller, &"focus_changed", _on_focus_changed)
	_connect_signal(_screen, &"resized", request_layout)
	_connect_signal(_screen.get_viewport(), &"size_changed", request_layout)
	# A restored header can move without a resize. Align the chapter chip
	# with its actual header after the table has finished switching back.
	_connect_signal(_screen, &"table_view_layout_settled", request_layout)
	_connect_signal(_primary, &"resized", request_layout)
	_connect_signal(_phase, &"resized", request_layout)
	_connect_signal(_brand, &"minimum_size_changed", request_layout)
	_connect_signal(_goal, &"minimum_size_changed", request_layout)
	_connect_signal(_hud, &"visibility_changed", request_layout)
	var initial: Dictionary = _layout.call("layout_snapshot")
	_focus = bool(initial.get("focus_enabled", false))
	_on_candidate_changed(bool(initial.get("candidate_enabled", false)))
	return true


func set_expanded(expanded: bool) -> void:
	_expanded = expanded and _enabled and not _focus and is_instance_valid(_hud) and _hud.is_visible_in_tree()
	set_process_input(_expanded)
	request_layout()


func request_layout() -> void:
	if _exiting or not _enabled or _pending or _applying or not is_inside_tree():
		return
	_pending = true
	call_deferred("_apply_layout")


func _on_candidate_changed(enabled: bool) -> void:
	_table_candidate_enabled = enabled
	# Normal-mode readability does not enable the separate table-layout
	# candidate, query gameplay authority, or alter chapter progress.
	_set_compact_enabled(true)


func _set_compact_enabled(enabled: bool) -> void:
	if _exiting or enabled == _enabled:
		return
	_expanded = false
	set_process_input(false)
	if enabled:
		_capture_original()
		_last_restore_complete = false
		_enabled = true
		# Move the existing presentation, including any chapter-specific overlay.
		# No goal string, rule button, or callback is copied.
		_goal_row.reparent(_scroll, false)
		_abort.reparent(_strip, false)
		_goal_row.custom_minimum_size = Vector2.ZERO
		_goal_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_goal.custom_minimum_size = Vector2.ZERO
		_goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_goal.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		_goal.max_lines_visible = -1
		_goal.clip_text = false
		_goal.add_theme_font_size_override("font_size", 15)
		_goal.add_theme_color_override("font_color", Color("#e2edf8"))
		_abort.custom_minimum_size = Vector2(96.0, CHIP_HEIGHT)
		_abort.add_theme_font_size_override("font_size", 13)
		_abort.size_flags_horizontal = Control.SIZE_SHRINK_END
		_hud.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud.clip_contents = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = not _focus
		request_layout()
	else:
		_enabled = false
		visible = false
		_detail.hide()
		_restore_original()
		_last_restore_complete = _restored_properties_match()
		_saved.clear()


func _on_table_layout_applied(snapshot: Dictionary) -> void:
	_focus = bool(snapshot.get("focus_enabled", _focus))
	_on_candidate_changed(bool(snapshot.get("candidate_enabled", _table_candidate_enabled)))
	if _focus:
		_expanded = false
		set_process_input(false)
	if _enabled:
		visible = not _focus
		request_layout()


func _on_focus_changed(active: bool) -> void:
	_focus = active
	if active:
		_expanded = false
		set_process_input(false)
	if _enabled:
		# Hide only this presentation wrapper. Never restore an old HUD-visible
		# value after completion or another Coordinator transition during focus.
		visible = not active
		request_layout()


func _apply_layout() -> void:
	_pending = false
	if _exiting or not _enabled or not is_instance_valid(_hud) or not is_inside_tree():
		return
	_applying = true
	var viewport := _screen.get_viewport_rect()
	var primary := _primary.get_global_rect()
	var brand := _brand.get_global_rect()
	var left := maxf(primary.position.x + 184.0, brand.position.x + _brand.get_minimum_size().x + 14.0)
	var right := minf(viewport.end.x - 12.0, _phase.get_global_rect().position.x - 10.0)
	var width := minf(COMPACT_WIDTH, maxf(1.0, right - left))
	var chip_rect := Rect2(Vector2(left, primary.position.y), Vector2(width, CHIP_HEIGHT))
	_hud.custom_minimum_size = Vector2.ZERO
	_hud.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_hud.position = chip_rect.position
	_hud.size = chip_rect.size
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toggle.text = _compact_caption()
	_toggle.tooltip_text = "查看本章完整目标；再次点击可收起"
	_toggle.set_pressed_no_signal(_expanded)
	var planet := _planet.get_global_rect()
	# Keep the expanded detail card clear of the Planet Map caption and strictly left
	# of the centered Goods flow / Overview / Fullscreen toolbar on compact 1280x720 screens.
	var detail_top_gap: float = 46.0 if planet.size.y >= 240.0 else 32.0
	var avail_h: float = maxf(120.0, planet.size.y - detail_top_gap - 8.0)
	var toolbar_left: float = planet.position.x + planet.size.x * 0.5 - 160.0
	var max_left_of_toolbar: float = maxf(240.0, toolbar_left - (planet.position.x + 12.0) - 10.0)
	var detail_size := Vector2(
		minf(DETAIL_WIDTH, minf(max_left_of_toolbar, maxf(1.0, planet.size.x - 24.0))),
		minf(DETAIL_HEIGHT, avail_h)
	)
	var detail_position := planet.position + Vector2(12.0, detail_top_gap)
	detail_position.x = clampf(detail_position.x, viewport.position.x + 8.0, maxf(viewport.position.x + 8.0, viewport.end.x - detail_size.x - 8.0))
	detail_position.y = clampf(detail_position.y, viewport.position.y + 8.0, maxf(viewport.position.y + 8.0, viewport.end.y - detail_size.y - 8.0))
	_detail.position = detail_position
	_detail.size = detail_size
	_detail.visible = _expanded and not _focus and _hud.is_visible_in_tree()
	visible = not _focus
	_generation += 1
	_applying = false
	layout_applied.emit(layout_snapshot())


func set_compact_progress(progress: String) -> void:
	_compact_progress = progress


func _compact_caption() -> String:
	# Consume only the Coordinator's already player-facing text. Full goals,
	# limits and progress sentences remain unchanged in the scrollable panel.
	var lines := _goal.text.split("\n", false)
	var title := str(lines[0]).strip_edges() if not lines.is_empty() else tr("当前章节")
	if title.contains("｜") or title.begins_with("Warehouse Practice"):
		title = tr("错峰仓储 · 策略练习")
	var chevron := " ▴" if _expanded else " ▾"
	if not _compact_progress.is_empty():
		return "%s · %s%s" % [title, _compact_progress, chevron]
	var progress: Array[String] = []
	for raw: String in lines:
		var line := raw.strip_edges()
		if line.begins_with(tr("建造进度：")):
			progress.append(line)
			continue
		if line.begins_with("购入：") or line.begins_with("购牌：") \
			or line.begins_with("活跃家族：") or line.begins_with("建成：") \
			or line.begins_with("付费建成：") or line.begins_with("已保有设施："):
			var short_line := line.get_slice("；", 0) if not line.begins_with("购入：") else line
			short_line = short_line.replace("购牌：已确认 ", "购牌 ").replace(" 张普通设施卡。", "").replace(" 张怪兽卡。", "")
			short_line = short_line.replace("购入：", "购入 ").replace(" 张 I 阶军队；抽回：", " · 抽回 ").replace(" 张。", "")
			progress.append(short_line)
	if not progress.is_empty():
		return "%s · %s%s" % [title, " · ".join(progress), chevron]
	return (tr("%s · 查看目标") % title) + chevron


func _build_surface() -> void:
	_strip = HBoxContainer.new()
	_strip.name = "ChapterGoalCompactStrip"
	_strip.add_theme_constant_override("separation", 6)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_strip)
	_toggle = Button.new()
	_toggle.name = "ChapterGoalToggleButton"
	_toggle.text = "当前章节 · 查看目标"
	_toggle.toggle_mode = true
	_toggle.clip_text = true
	_toggle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_toggle.add_theme_font_size_override("font_size", 13)
	_toggle.add_theme_color_override("font_color", Color("#eef4fc"))
	_toggle.add_theme_color_override("font_hover_color", Color("#fff6dd"))
	_toggle.add_theme_color_override("font_pressed_color", Color("#f5d68a"))
	_toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var chip_style := StyleBoxFlat.new()
	chip_style.bg_color = Color("#0b1626")
	chip_style.border_color = Color("#c4a258", 0.72)
	chip_style.set_border_width_all(1)
	chip_style.border_width_left = 3
	chip_style.content_margin_left = 10.0
	chip_style.content_margin_right = 10.0
	chip_style.content_margin_top = 3.0
	chip_style.content_margin_bottom = 3.0
	chip_style.set_corner_radius_all(6)
	var chip_hover := chip_style.duplicate() as StyleBoxFlat
	chip_hover.bg_color = Color("#13263e")
	chip_hover.border_color = Color("#e6c470", 0.94)
	var chip_pressed := chip_style.duplicate() as StyleBoxFlat
	chip_pressed.bg_color = Color("#142b47")
	chip_pressed.border_color = Color("#5fd3f3", 0.96)
	_toggle.add_theme_stylebox_override("normal", chip_style)
	_toggle.add_theme_stylebox_override("hover", chip_hover)
	_toggle.add_theme_stylebox_override("pressed", chip_pressed)
	_toggle.add_theme_stylebox_override("focus", chip_hover)
	_toggle.custom_minimum_size.y = CHIP_HEIGHT
	_toggle.pressed.connect(_on_toggle_pressed)
	_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strip.add_child(_toggle)
	_detail = PanelContainer.new()
	_detail.name = "ChapterGoalDetailPanel"
	_detail.visible = false
	_detail.mouse_filter = Control.MOUSE_FILTER_STOP
	_detail.clip_contents = true
	var detail_style := StyleBoxFlat.new()
	detail_style.bg_color = Color("#081322")
	detail_style.border_color = Color("#c4a258", 0.85)
	detail_style.set_border_width_all(1)
	detail_style.border_width_top = 2
	detail_style.set_content_margin_all(12.0)
	detail_style.set_corner_radius_all(8)
	detail_style.shadow_size = 14
	detail_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	_detail.add_theme_stylebox_override("panel", detail_style)
	add_child(_detail)
	_detail.set_as_top_level(true)
	_detail_column = VBoxContainer.new()
	_detail_column.name = "ChapterGoalDetailRows"
	_detail_column.add_theme_constant_override("separation", 7)
	_detail.add_child(_detail_column)
	var header := HBoxContainer.new()
	header.name = "ChapterGoalDetailHeader"
	_detail_column.add_child(header)
	var title := Label.new()
	title.text = "章节目标"
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color("#f3d58d"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_close = Button.new()
	_close.name = "ChapterGoalCloseButton"
	_close.text = "收起"
	_close.custom_minimum_size = Vector2(68.0, 28.0)
	_close.add_theme_font_size_override("font_size", 13)
	_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var close_sb := StyleBoxFlat.new()
	close_sb.bg_color = Color("#0f1f34")
	close_sb.border_color = Color("#4c647d")
	close_sb.set_border_width_all(1)
	close_sb.set_corner_radius_all(5)
	close_sb.content_margin_left = 10.0
	close_sb.content_margin_right = 10.0
	close_sb.content_margin_top = 3.0
	close_sb.content_margin_bottom = 3.0
	var close_hover := close_sb.duplicate() as StyleBoxFlat
	close_hover.bg_color = Color("#18304d")
	close_hover.border_color = Color("#c4a258")
	_close.add_theme_stylebox_override("normal", close_sb)
	_close.add_theme_stylebox_override("hover", close_hover)
	_close.add_theme_stylebox_override("pressed", close_sb)
	_close.add_theme_stylebox_override("focus", close_hover)
	_close.pressed.connect(_on_close_pressed)
	header.add_child(_close)
	var divider := HSeparator.new()
	var div_line := StyleBoxLine.new()
	div_line.color = Color("#c4a258", 0.28)
	div_line.thickness = 1
	divider.add_theme_stylebox_override("separator", div_line)
	_detail_column.add_child(divider)
	_scroll = ScrollContainer.new()
	_scroll.name = "ChapterGoalScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	_scroll.clip_contents = true
	_detail_column.add_child(_scroll)


func _on_toggle_pressed() -> void:
	set_expanded(not _expanded)


func _on_close_pressed() -> void:
	set_expanded(false)


func _input(event: InputEvent) -> void:
	if not _expanded or not _enabled:
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and (key.keycode == KEY_ESCAPE or key.is_action_pressed("ui_cancel")):
			set_expanded(false)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] \
			and not _detail.get_global_rect().has_point(button.position) \
			and not _toggle.get_global_rect().has_point(button.position):
			# The original card/map control still receives this same event.
			set_expanded(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN and _expanded:
		set_expanded(false)
	elif what == NOTIFICATION_TRANSLATION_CHANGED and _enabled:
		request_layout()


func _capture_original() -> void:
	_original_panel_style = _hud.get_theme_stylebox("panel")
	_saved = {
		"hud": _capture_control(_hud),
		"row": _capture_control(_goal_row),
		"row_parent": _goal_row.get_parent(),
		"row_index": _goal_row.get_index(),
		"goal": _capture_control(_goal),
		"abort": _capture_control(_abort),
		"abort_parent": _abort.get_parent(),
		"abort_index": _abort.get_index(),
		"hud_panel_override": _hud.has_theme_stylebox_override("panel"),
		"hud_panel": _hud.get_theme_stylebox("panel"),
		"goal_font_override": _goal.has_theme_font_size_override("font_size"),
		"goal_font_size": _goal.get_theme_font_size("font_size"),
		"abort_font_override": _abort.has_theme_font_size_override("font_size"),
		"abort_font_size": _abort.get_theme_font_size("font_size"),
		"goal_autowrap": _goal.autowrap_mode,
		"goal_overrun": _goal.text_overrun_behavior,
		"goal_max_lines": _goal.max_lines_visible,
		"goal_clip_text": _goal.clip_text,
	}


func _restore_original() -> void:
	if _saved.is_empty():
		return
	var row_parent := _saved.get("row_parent") as Node
	var abort_parent := _saved.get("abort_parent") as Node
	if is_instance_valid(_goal_row) and is_instance_valid(row_parent):
		_goal_row.reparent(row_parent, false)
		row_parent.move_child(_goal_row, int(_saved["row_index"]))
	if is_instance_valid(_abort) and is_instance_valid(abort_parent):
		_abort.reparent(abort_parent, false)
		abort_parent.move_child(_abort, int(_saved["abort_index"]))
	if bool(_saved["hud_panel_override"]):
		_hud.add_theme_stylebox_override("panel", _saved["hud_panel"] as StyleBox)
	else:
		_hud.remove_theme_stylebox_override("panel")
	if bool(_saved["goal_font_override"]):
		_goal.add_theme_font_size_override("font_size", int(_saved["goal_font_size"]))
	else:
		_goal.remove_theme_font_size_override("font_size")
	if bool(_saved["abort_font_override"]):
		_abort.add_theme_font_size_override("font_size", int(_saved["abort_font_size"]))
	else:
		_abort.remove_theme_font_size_override("font_size")
	_goal.autowrap_mode = int(_saved["goal_autowrap"])
	_goal.text_overrun_behavior = int(_saved["goal_overrun"])
	_goal.max_lines_visible = int(_saved["goal_max_lines"])
	_goal.clip_text = bool(_saved["goal_clip_text"])
	for pair in [[_hud, "hud"], [_goal_row, "row"], [_goal, "goal"], [_abort, "abort"]]:
		var control := pair[0] as Control
		if is_instance_valid(control):
			_restore_control(control, _saved[pair[1]] as Dictionary)


func _restored_properties_match() -> bool:
	if _saved.is_empty():
		return false
	var controls_match := true
	for pair in [[_hud, "hud"], [_goal_row, "row"], [_goal, "goal"], [_abort, "abort"]]:
		var control := pair[0] as Control
		controls_match = controls_match and is_instance_valid(control) and _capture_control(control) == _saved[pair[1]]
	return controls_match and _goal_row.get_parent() == _saved["row_parent"] \
		and _goal_row.get_index() == int(_saved["row_index"]) \
		and _abort.get_parent() == _saved["abort_parent"] and _abort.get_index() == int(_saved["abort_index"]) \
		and _hud.get_theme_stylebox("panel") == _original_panel_style \
		and _goal.get_theme_font_size("font_size") == int(_saved["goal_font_size"]) \
		and _goal.autowrap_mode == int(_saved["goal_autowrap"]) \
		and _goal.text_overrun_behavior == int(_saved["goal_overrun"]) \
		and _goal.max_lines_visible == int(_saved["goal_max_lines"]) \
		and _goal.clip_text == bool(_saved["goal_clip_text"])


func _capture_control(control: Control) -> Dictionary:
	# Visibility is deliberately excluded: chapter lifecycle owns it.
	return {
		"anchors": [control.anchor_left, control.anchor_top, control.anchor_right, control.anchor_bottom],
		"offsets": [control.offset_left, control.offset_top, control.offset_right, control.offset_bottom],
		"position": control.position,
		"size": control.size,
		"minimum": control.custom_minimum_size,
		"horizontal_flags": control.size_flags_horizontal,
		"vertical_flags": control.size_flags_vertical,
		"mouse_filter": control.mouse_filter,
		"clip_contents": control.clip_contents,
	}


func _restore_control(control: Control, saved: Dictionary) -> void:
	control.custom_minimum_size = saved["minimum"]
	control.size_flags_horizontal = int(saved["horizontal_flags"])
	control.size_flags_vertical = int(saved["vertical_flags"])
	control.mouse_filter = int(saved["mouse_filter"])
	control.clip_contents = bool(saved["clip_contents"])
	var anchors: Array = saved["anchors"]
	var offsets: Array = saved["offsets"]
	for side in range(4):
		control.set_anchor(side, float(anchors[side]), false)
		control.set_offset(side, float(offsets[side]))
	control.position = saved["position"]
	control.size = saved["size"]


func _connect_signal(source: Object, signal_name: StringName, callback: Callable) -> void:
	if not is_instance_valid(source) or not source.has_signal(signal_name):
		return
	source.connect(signal_name, callback)
	_connections.append({"source": weakref(source), "signal": signal_name, "callback": callback})


func layout_snapshot() -> Dictionary:
	return {
		"schema": SCHEMA,
		"candidate_enabled": _table_candidate_enabled,
		"compact_goal_enabled": _enabled,
		"compact_goal_default": true,
		"expanded": _expanded,
		"focus_enabled": _focus,
		"layout_pending": _pending,
		"generation": _generation,
		"last_error": _last_error,
		"hud_visible": is_instance_valid(_hud) and _hud.visible,
		"content_visible": _enabled and is_visible_in_tree(),
		"toggle_visible": is_instance_valid(_toggle) and _toggle.is_visible_in_tree(),
		"detail_visible": is_instance_valid(_detail) and _detail.is_visible_in_tree(),
		"toggle_rect": _toggle.get_global_rect() if is_instance_valid(_toggle) else Rect2(),
		"compact_rect": _toggle.get_global_rect() if is_instance_valid(_toggle) else Rect2(),
		"hud_rect": _hud.get_global_rect() if is_instance_valid(_hud) else Rect2(),
		"original_hud_restored": not _enabled and _last_restore_complete,
		"hud_style_matches_original": is_instance_valid(_hud) and (_original_panel_style == null or _hud.get_theme_stylebox("panel") == _original_panel_style),
		"detail_rect": _detail.get_global_rect() if is_instance_valid(_detail) else Rect2(),
		"goal_instance_id": _goal.get_instance_id() if is_instance_valid(_goal) else 0,
		"abort_instance_id": _abort.get_instance_id() if is_instance_valid(_abort) else 0,
		"goal_font_size": _goal.get_theme_font_size("font_size") if is_instance_valid(_goal) else 0,
		"goal_text": _goal.text if is_instance_valid(_goal) else "",
		"goal_parent_restored": is_instance_valid(_goal_row) and _goal_row.get_parent() == _hud,
		"abort_parent_restored": is_instance_valid(_abort) and _abort.get_parent() == _goal_row,
		"authority_queries": 0,
		"abort_signal_rebindings": 0,
	}


func _exit_tree() -> void:
	# Tree exit is not an OFF toggle; the parent may already be busy tearing down.
	_exiting = true
	_pending = false
	set_process_input(false)
	for connection in _connections:
		var source := (connection["source"] as WeakRef).get_ref() as Object
		var signal_name: StringName = connection["signal"]
		var callback: Callable = connection["callback"]
		if is_instance_valid(source) and source.is_connected(signal_name, callback):
			source.disconnect(signal_name, callback)
	_connections.clear()
