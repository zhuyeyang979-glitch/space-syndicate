extends Control
class_name V076ChapterSelectionPanel

# Only declared chapter/variant IDs cross this presentation boundary. The
# production adapter owns Catalog lookup and normal new_game.start arguments.
signal chapter_start_requested(chapter_id: String)
signal chapter_variant_start_requested(chapter_id: String, variant_id: String)
signal close_requested()

const MAX_CHAPTERS := 16
const MAX_SETUP_LINES := 12
const SECOND_CHAPTER_ID := "chapter.02.normal_paid_facility"
const WAREHOUSE_PRESSURE_VARIANT_ID := "warehouse_pressure_v1"
const ACCENT := Color("#38bdf8")

@onready var _title: Label = %ChapterTitle
@onready var _subtitle: Label = %ChapterSubtitle
@onready var _close_button: Button = %ChapterCloseButton
@onready var _scroll: ScrollContainer = %ChapterScroll
@onready var _list: VBoxContainer = %ChapterList
@onready var _status: Label = %ChapterStatus

var _projection: Dictionary = {}
var _rows_by_id: Dictionary = {}
var _buttons_by_id: Dictionary = {}
var _variant_buttons_by_id: Dictionary = {}
var _focus_variant_id := ""
var _pending_id := ""
var _last_validation: Dictionary = {"accepted": false, "reason_code": "chapter_projection_missing"}
var _focus_chapter_id := ""
var _focus_epoch := 0


func _ready() -> void:
	_close_button.pressed.connect(_close)
	_style_button(_close_button, ACCENT)
	_render()
	if is_visible_in_tree():
		call_deferred("_focus_first_action")


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _pending_id.is_empty():
		_close()


func set_chapters(projection: Dictionary) -> Dictionary:
	var validation := _normalize_projection(projection)
	_last_validation = {
		"accepted": bool(validation.get("accepted", false)),
		"reason_code": str(validation.get("reason_code", "")),
	}
	_projection = (validation.get("projection", {}) as Dictionary).duplicate(true)
	if is_node_ready():
		_render()
	return _last_validation.duplicate(true)


func show_chapters(projection: Dictionary, preferred_chapter_id: String = "", preferred_variant_id: String = "") -> Dictionary:
	_pending_id = ""
	var result := set_chapters(projection)
	# A normal opening offers the next lesson; a return/rejection may name the
	# chapter the player selected. Neither changes progress or starts a game.
	_focus_chapter_id = _choose_focus_chapter(preferred_chapter_id)
	_focus_variant_id = preferred_variant_id if _focus_chapter_id == SECOND_CHAPTER_ID and preferred_variant_id == WAREHOUSE_PRESSURE_VARIANT_ID and _variant_buttons_by_id.has(preferred_variant_id) else ""
	show()
	if is_node_ready():
		call_deferred("_focus_first_action")
	return result


func finish_start_request(player_message: String = "") -> void:
	# The caller may restore the selector when a normal start was rejected.
	# This method never updates progress or submits a gameplay command.
	_pending_id = ""
	if not is_node_ready():
		return
	_refresh_button_states()
	_status.text = player_message if _valid_text(player_message, 400) else "请选择一个已解锁章节。"
	call_deferred("_focus_first_action")


func get_chapter_start_button(chapter_id: String) -> Button:
	return _buttons_by_id.get(chapter_id) as Button


func get_chapter_variant_start_button(chapter_id: String, variant_id: String) -> Button:
	if chapter_id != SECOND_CHAPTER_ID or variant_id != WAREHOUSE_PRESSURE_VARIANT_ID:
		return null
	return _variant_buttons_by_id.get(variant_id) as Button

func public_view_snapshot() -> Dictionary:
	return {
		"projection": _projection.duplicate(true),
		"validation": _last_validation.duplicate(true),
		"pending_chapter_id": _pending_id,
		"focused_variant_id": _focus_variant_id,
		"status_text": _status.text if is_node_ready() else "",
		"visible": is_visible_in_tree(),
	}


func _normalize_projection(source: Dictionary) -> Dictionary:
	if not source.has("chapters") or not source["chapters"] is Array:
		return _invalid_projection("chapter_list_missing")
	var chapters := source["chapters"] as Array
	if chapters.is_empty() or chapters.size() > MAX_CHAPTERS:
		return _invalid_projection("chapter_count_invalid")
	var rows: Array[Dictionary] = []
	var seen: Dictionary = {}
	for candidate in chapters:
		if not candidate is Dictionary:
			return _invalid_projection("chapter_row_invalid")
		var row := candidate as Dictionary
		for key in ["chapter_id", "title", "objective"]:
			if not _valid_text(row.get(key), 96 if key != "objective" else 600):
				return _invalid_projection("chapter_required_text_missing")
		var chapter_id := str(row["chapter_id"]).strip_edges()
		if seen.has(chapter_id):
			return _invalid_projection("chapter_id_duplicated")
		seen[chapter_id] = true
		if not row.has("unlocked") or not row["unlocked"] is bool:
			return _invalid_projection("chapter_unlock_state_missing")
		var unlocked := bool(row["unlocked"])
		if not unlocked and not _valid_text(row.get("lock_reason"), 400):
			return _invalid_projection("chapter_lock_reason_missing")
		if not row.get("initial_setup_lines") is Array:
			return _invalid_projection("chapter_initial_setup_missing")
		var source_lines := row["initial_setup_lines"] as Array
		if source_lines.is_empty() or source_lines.size() > MAX_SETUP_LINES:
			return _invalid_projection("chapter_initial_setup_missing")
		var setup_lines: Array[String] = []
		for value in source_lines:
			if not _valid_text(value, 400):
				return _invalid_projection("chapter_initial_setup_line_invalid")
			setup_lines.append(str(value).strip_edges())
		for key in ["completed", "attempted"]:
			if row.has(key) and not row[key] is bool:
				return _invalid_projection("chapter_progress_flag_invalid")
		var variant_result := _normalize_variants(row)
		if not bool(variant_result.get("accepted", false)):
			return _invalid_projection(str(variant_result.get("reason_code", "chapter_variant_invalid")))
		# No card payload, private role data, authority state, new-game args or
		# unknown source fields are retained, rendered, logged, or emitted.
		var normalized_row := {
			"chapter_id": chapter_id,
			"title": str(row["title"]).strip_edges(),
			"objective": str(row["objective"]).strip_edges(),
			"initial_setup_lines": setup_lines,
			"unlocked": unlocked,
			"lock_reason": "" if unlocked else str(row["lock_reason"]).strip_edges(),
			"completed": bool(row.get("completed", false)),
			"attempted": bool(row.get("attempted", false)),
		}
		var variants := variant_result.get("variants", []) as Array
		if not variants.is_empty():
			normalized_row["variants"] = variants
		rows.append(normalized_row)
	var title_value: Variant = source.get("title", "教学章节")
	var subtitle_value: Variant = source.get("subtitle", "按目标在正常对局中练习；自由新局仍从主菜单进入。")
	if not _valid_text(title_value, 96) or not _valid_text(subtitle_value, 400):
		return _invalid_projection("chapter_heading_invalid")
	return {"accepted": true, "reason_code": "chapter_projection_ready", "projection": {
		"title": str(title_value), "subtitle": str(subtitle_value), "chapters": rows,
	}}


func _normalize_variants(row: Dictionary) -> Dictionary:
	if not row.has("variants"):
		return {"accepted": true, "variants": []}
	if row.get("chapter_id") != SECOND_CHAPTER_ID or not row["variants"] is Array:
		return {"accepted": false, "reason_code": "chapter_variant_scope_invalid"}
	var source := row["variants"] as Array
	if source.size() != 1 or not source[0] is Dictionary:
		return {"accepted": false, "reason_code": "chapter_variant_count_invalid"}
	var variant := source[0] as Dictionary
	if variant.size() != 3 or variant.get("variant_id") != WAREHOUSE_PRESSURE_VARIANT_ID or not _valid_text(variant.get("title"), 96) or not _valid_text(variant.get("description"), 600):
		return {"accepted": false, "reason_code": "chapter_variant_declaration_invalid"}
	return {"accepted": true, "variants": [{
		"variant_id": WAREHOUSE_PRESSURE_VARIANT_ID,
		"title": str(variant["title"]).strip_edges(),
		"description": str(variant["description"]).strip_edges(),
	}]}

func _valid_text(value: Variant, maximum: int) -> bool:
	return value is String and not str(value).strip_edges().is_empty() and str(value).length() <= maximum


func _invalid_projection(reason: String) -> Dictionary:
	return {"accepted": false, "reason_code": reason, "projection": {}}


func _render() -> void:
	var previous_focus := _focused_chapter_id()
	if not previous_focus.is_empty():
		_focus_chapter_id = previous_focus
	# Old focus/layout requests must not scroll newly rebuilt children. Restore
	# keyboard follow-focus only after their real container layout has settled.
	_focus_epoch += 1
	_scroll.follow_focus = false
	_rows_by_id.clear()
	_buttons_by_id.clear()
	_variant_buttons_by_id.clear()
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	_title.text = str(_projection.get("title", "教学章节"))
	_subtitle.text = str(_projection.get("subtitle", "自由新局仍可从主菜单开始。"))
	_scroll.scroll_vertical = 0
	if not bool(_last_validation.get("accepted", false)):
		_status.text = "章节设置尚未就绪，请返回主菜单。"
		_wire_focus_chain()
		return
	for value in (_projection["chapters"] as Array):
		var row := value as Dictionary
		_rows_by_id[str(row["chapter_id"])] = row
		_add_chapter_card(row)
	_status.text = "请选择一个已解锁章节。"
	_refresh_button_states()
	if is_visible_in_tree():
		call_deferred("_focus_first_action")


func _add_chapter_card(row: Dictionary) -> void:
	var chapter_id := str(row["chapter_id"])
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0b1220")
	style.border_color = Color("#334155")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 16.0
	style.content_margin_top = 14.0
	style.content_margin_right = 16.0
	style.content_margin_bottom = 14.0
	panel.add_theme_stylebox_override("panel", style)
	_list.add_child(panel)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 10)
	panel.add_child(stack)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	stack.add_child(header)
	var title := _add_text(header, str(row["title"]), 22, Color("#f8fafc"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var state := "未解锁" if not bool(row["unlocked"]) else "已完成" if bool(row["completed"]) else "可开始"
	var chip := _add_text(header, state, 16, Color("#22c55e") if bool(row["unlocked"]) else Color("#fbbf24"))
	chip.custom_minimum_size.x = 76.0
	_add_text(stack, tr("目标：%s", "chapter_select") % tr(str(row["objective"])), 18, Color("#e2e8f0"))
	var setup_lines: Array[String] = []
	for line in row["initial_setup_lines"]:
		setup_lines.append(tr(str(line)))
	_add_text(stack, tr("初始设定：\n%s") % "\n".join(setup_lines), 16, Color("#cbd5e1"))
	var reason := "本章已完成，可以重新挑战。" if bool(row["completed"]) else "已解锁，可按以上设定开始。"
	if not bool(row["unlocked"]):
		reason = tr("解锁条件：%s") % tr(str(row["lock_reason"]))
	_add_text(stack, reason, 16, Color("#94a3b8") if bool(row["unlocked"]) else Color("#fbbf24"))
	var action_row := HBoxContainer.new()
	stack.add_child(action_row)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(spacer)
	var button := Button.new()
	button.name = "ChapterStartButton"
	button.custom_minimum_size = Vector2(180.0, 44.0)
	button.text = "重新挑战" if bool(row["attempted"]) or bool(row["completed"]) else "开始章节"
	button.tooltip_text = "使用本章公开初始设定开始一局。" if bool(row["unlocked"]) else str(row["lock_reason"])
	_style_button(button, ACCENT)
	action_row.add_child(button)
	_buttons_by_id[chapter_id] = button
	button.pressed.connect(_request_start.bind(chapter_id, button))
	for value in row.get("variants", []) as Array:
		var variant := value as Dictionary
		var description := tr(str(variant["description"]))
		_add_text(stack, description, 16, Color("#cbd5e1"))
		var variant_row := HBoxContainer.new()
		stack.add_child(variant_row)
		var variant_spacer := Control.new()
		variant_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		variant_row.add_child(variant_spacer)
		var variant_button := Button.new()
		variant_button.name = "WarehousePressureStartButton"
		variant_button.custom_minimum_size = Vector2(180.0, 44.0)
		variant_button.text = tr("%s（可选练习）") % tr(str(variant["title"]))
		variant_button.tooltip_text = description if bool(row["unlocked"]) else tr(str(row["lock_reason"]))
		_style_button(variant_button, ACCENT)
		variant_row.add_child(variant_button)
		var variant_id := str(variant["variant_id"])
		_variant_buttons_by_id[variant_id] = variant_button
		variant_button.pressed.connect(_request_variant_start.bind(chapter_id, variant_id, variant_button))


func _add_text(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _style_button(button: Button, accent: Color) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color("#f8fafc"))
	button.add_theme_color_override("font_disabled_color", Color("#94a3b8"))
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#08101f").lerp(accent, 0.16 if state != "disabled" else 0.04)
		style.border_color = accent.lightened(0.18) if state == "hover" else accent if state != "disabled" else Color("#475569")
		style.set_border_width_all(1)
		style.set_corner_radius_all(6)
		button.add_theme_stylebox_override(state, style)


func _refresh_button_states() -> void:
	for chapter_id in _buttons_by_id:
		var button := _buttons_by_id[chapter_id] as Button
		var row := _rows_by_id[chapter_id] as Dictionary
		button.disabled = not bool(row["unlocked"]) or not _pending_id.is_empty()
	for variant_id in _variant_buttons_by_id:
		var button := _variant_buttons_by_id[variant_id] as Button
		var row := _rows_by_id.get(SECOND_CHAPTER_ID, {}) as Dictionary
		button.disabled = not bool(row.get("unlocked", false)) or not _pending_id.is_empty()
	_wire_focus_chain()


func _wire_focus_chain() -> void:
	var controls: Array[Control] = [_close_button]
	for value in _buttons_by_id.values():
		var button := value as Button
		if not button.disabled:
			controls.append(button)
	for value in _variant_buttons_by_id.values():
		var button := value as Button
		if not button.disabled:
			controls.append(button)
	for index in range(controls.size()):
		controls[index].focus_next = controls[(index + 1) % controls.size()].get_path()
		controls[index].focus_previous = controls[(index + controls.size() - 1) % controls.size()].get_path()


func _focus_first_action() -> void:
	if not is_visible_in_tree():
		return
	_focus_epoch += 1
	call_deferred("_focus_after_layout", _focus_epoch, _choose_focus_chapter(_focus_chapter_id))


func _focused_chapter_id() -> String:
	var focused := get_viewport().gui_get_focus_owner()
	for chapter_id in _buttons_by_id:
		if _buttons_by_id[chapter_id] == focused:
			_focus_variant_id = ""
			return str(chapter_id)
	for variant_id in _variant_buttons_by_id:
		if _variant_buttons_by_id[variant_id] == focused:
			_focus_variant_id = str(variant_id)
			return SECOND_CHAPTER_ID
	return ""


func _choose_focus_chapter(preferred_chapter_id: String) -> String:
	if _rows_by_id.has(preferred_chapter_id) and bool((_rows_by_id[preferred_chapter_id] as Dictionary).get("unlocked", false)):
		return preferred_chapter_id
	for chapter_id in _rows_by_id:
		var row := _rows_by_id[chapter_id] as Dictionary
		if bool(row.get("unlocked", false)) and not bool(row.get("completed", false)):
			return str(chapter_id)
	for chapter_id in _rows_by_id:
		if bool((_rows_by_id[chapter_id] as Dictionary).get("unlocked", false)):
			return str(chapter_id)
	return ""


func _focus_after_layout(epoch: int, chapter_id: String) -> void:
	# ScrollContainer cannot reveal a child added this same frame. Two layout
	# frames also cover the nested autowrap/card containers in this selector.
	for unused_frame in range(2):
		if not is_inside_tree() or is_queued_for_deletion():
			return
		await get_tree().process_frame
	if epoch != _focus_epoch or not is_visible_in_tree() or not _pending_id.is_empty():
		return
	# grab_focus emits gui_focus_changed synchronously. Keep automatic follow
	# off until the single explicit reveal below has been requested; otherwise
	# both calls add the same pre-sort rect delta to the scrollbar.
	_scroll.follow_focus = false
	var candidate: Variant = _variant_buttons_by_id.get(_focus_variant_id) if chapter_id == SECOND_CHAPTER_ID and not _focus_variant_id.is_empty() else _buttons_by_id.get(chapter_id)
	if not is_instance_valid(candidate) or not candidate is Button or (candidate as Button).disabled:
		_scroll.follow_focus = true
		_close_button.grab_focus()
		return
	var button := candidate as Button
	_focus_chapter_id = chapter_id
	button.grab_focus()
	var card := button.get_parent().get_parent().get_parent() as Control
	if is_instance_valid(card) and card.size.y <= _scroll.size.y:
		_scroll.ensure_control_visible(card)
	else:
		_scroll.ensure_control_visible(button)
	# Setting follow_focus does not emit another focus event or repeat reveal.
	# Later normal keyboard focus changes keep the native follow behavior.
	_scroll.follow_focus = true


func _request_start(chapter_id: String, source_button: Button) -> void:
	if not is_visible_in_tree() or not _pending_id.is_empty():
		return
	if _buttons_by_id.get(chapter_id) != source_button or source_button.disabled:
		return
	var row := _rows_by_id.get(chapter_id, {}) as Dictionary
	if not bool(row.get("unlocked", false)):
		return
	_focus_chapter_id = chapter_id
	_focus_variant_id = ""
	_pending_id = chapter_id
	_status.text = tr("正在开始：%s") % tr(str(row["title"]))
	_refresh_button_states()
	_close_button.grab_focus()
	chapter_start_requested.emit(chapter_id)


func _request_variant_start(chapter_id: String, variant_id: String, source_button: Button) -> void:
	if not is_visible_in_tree() or not _pending_id.is_empty():
		return
	if chapter_id != SECOND_CHAPTER_ID or variant_id != WAREHOUSE_PRESSURE_VARIANT_ID or _variant_buttons_by_id.get(variant_id) != source_button or source_button.disabled:
		return
	var row := _rows_by_id.get(chapter_id, {}) as Dictionary
	if not bool(row.get("unlocked", false)):
		return
	_focus_chapter_id = chapter_id
	_focus_variant_id = variant_id
	_pending_id = chapter_id
	_status.text = tr("正在开始：%s") % tr("错峰仓储练习")
	_refresh_button_states()
	_close_button.grab_focus()
	chapter_variant_start_requested.emit(chapter_id, variant_id)

func _close() -> void:
	_focus_epoch += 1
	_pending_id = ""
	hide()
	close_requested.emit()
