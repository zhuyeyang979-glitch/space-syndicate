extends PanelContainer
class_name V076ReadableCardDetail
## Read-only presentation. Card text comes only from allowlisted display fields;
## no payload, catalog lookup, source ID, raw runtime data, or gameplay command.

const DETAIL_NAME := "ReadableCardDetail"
const PlayerActionFeedback := preload("res://scripts/ui/v076/v076_player_action_feedback.gd")

static var _v076_close_prefilter_skips: int = 0
var _source_instance_id := 0
var _hand_ref: WeakRef
var _detail_body: Label
var _title_label: Label
var _close_button: Button
var _keyboard_scroll: ScrollContainer
var _readable_profile: bool = false
var _from_keyboard: bool = false
var _last_presentation: Dictionary = {}
var _bounds_refresh_scheduled := false


static func _display_text(data: Dictionary, key: String, fallback := "") -> String:
	var value: Variant = data.get(key, fallback)
	return str(value).strip_edges() if value is String or value is StringName else ""


static func _translate_display(raw: String) -> String:
	if raw.is_empty():
		return ""
	var translated := TranslationServer.translate(raw)
	if translated != raw:
		return translated
	for ctx in [&"deck_zones", &"public_action_feed", &"standard_install"]:
		var contextual := TranslationServer.translate(raw, ctx)
		if contextual != raw:
			return contextual
	return raw


static func hand_preview_text(data: Dictionary) -> String:
	# Use the same hidden-card boundary and labels as the full description.
	if _is_hidden_face(data):
		return authorized_text(data)
	var preview := {"name": _display_text(data, "name"), "cost": _display_text(data, "cost")}
	var reason := _display_text(data, "disabled_reason")
	if reason.is_empty():
		reason = _display_text(data, "block_reason")
	if not reason.is_empty():
		preview["disabled_reason"] = reason
	else:
		for key in ["use_case", "purpose", "short_effect", "summary"]:
			var purpose := _display_text(data, key)
			if not purpose.is_empty():
				preview["use_case"] = purpose
				break
		preview["target"] = _display_text(data, "target")
		preview["target_type"] = _display_text(data, "target_type")
	return authorized_text(preview)


static func _is_hidden_face(data: Dictionary) -> bool:
	return _display_text(data, "type") in ["牌背", TranslationServer.translate("牌背")] or _display_text(data, "name") in ["匿名牌", TranslationServer.translate("匿名牌")]


static func authorized_text(data: Dictionary) -> String:
	# A public back stays anonymous even if a malformed DTO contains extra fields.
	if _is_hidden_face(data):
		return TranslationServer.translate("匿名牌\n牌面尚未公开。\n名称、费用、效果和目标保持隐藏。")
	var lines: Array[String] = []
	var name := _display_text(data, "name")
	if not name.is_empty():
		lines.append(_translate_display(name))
	for field in [["费用", "cost"], ["类型", "type"], ["等级", "rank"], ["路线", "route"]]:
		var value := _display_text(data, str(field[1]))
		if not value.is_empty():
			lines.append(TranslationServer.translate("%s：%s") % [TranslationServer.translate(str(field[0])), _translate_display(value)])
	for field in [
		["用途", "use_case", "purpose"], ["目标", "target", "target_type"],
		["状态", "legality_state", "action_state"],
		["限制", "requirement", "play_requirement"],
		["当前限制", "disabled_reason", "block_reason"],
	]:
		var value := _display_text(data, str(field[1]))
		if value.is_empty():
			value = _display_text(data, str(field[2]))
		if value.is_empty() and str(field[1]) == "legality_state":
			value = _display_text(data, "play_state")
		if value.is_empty() and str(field[1]) == "requirement":
			value = _display_text(data, "condition")
		if str(field[1]) == "disabled_reason" and not value.is_empty():
			value = PlayerActionFeedback.display_message(value, false)
		if not value.is_empty():
			lines.append(TranslationServer.translate("%s：%s") % [TranslationServer.translate(str(field[0])), _translate_display(value)])
	var effect := _display_text(data, "full_effect")
	if effect.is_empty():
		effect = _display_text(data, "effect")
	if effect.is_empty():
		effect = _display_text(data, "summary")
	if not effect.is_empty():
		lines.append(TranslationServer.translate("效果：%s") % _translate_display(effect))
	return "\n".join(lines)


static func _scope_for(source: Control) -> Control:
	if not is_instance_valid(source):
		return null
	var cursor: Node = source
	while cursor != null:
		# A Container would resize its direct children over the whole dock.
		if cursor is Control and not (cursor is Container) and (
			cursor.name == &"PlanetFullscreenOverlay" or cursor.find_child("HandScroll", true, false) is Control
		):
			return cursor as Control
		cursor = cursor.get_parent()
	return null


static func active_for(source: Control) -> PanelContainer:
	var scope := _scope_for(source)
	if not is_instance_valid(scope):
		return null
	return scope.get_node_or_null(NodePath(DETAIL_NAME)) as PanelContainer


static func refresh_open_for(source: Control, presentation: Dictionary) -> void:
	var active := active_for(source) as V076ReadableCardDetail
	if not is_instance_valid(active) or not active.is_visible_in_tree() or active._source_instance_id != source.get_instance_id():
		return
	active._last_presentation = presentation.duplicate(true)
	if is_instance_valid(active._detail_body):
		# Keep this panel, its focused Control and its ScrollContainer. Godot
		# clamps the existing offset only if the new content ends sooner.
		active._detail_body.text = authorized_text(presentation)


static func close_for(source: Control) -> void:
	var active := active_for(source)
	if is_instance_valid(active):
		active.hide()
		active.name = "ClosingReadableCardDetail"
		active.queue_free()


static func close_prefilter_snapshot() -> Dictionary:
	return {"no_panel_shortcuts": _v076_close_prefilter_skips}

static func close_owned_by(source: Control) -> void:
	if OS.get_environment("V076_CARD_DETAIL_OWNED_CLOSE_PREFILTER") == "1":
		if not is_instance_valid(source):
			return
		# The original active_for can only return a directly named panel on
		# one of these same ancestors. With no such panel anywhere, no scope
		# scan, owner check or close can succeed. A possible panel retains
		# the entire original nearest-HandScroll/ownership algorithm below.
		var cursor: Node = source
		var possible_panel := false
		while cursor != null:
			if cursor is Control and not (cursor is Container) and cursor.get_node_or_null(NodePath(DETAIL_NAME)) is PanelContainer:
				possible_panel = true
				break
			cursor = cursor.get_parent()
		if not possible_panel:
			_v076_close_prefilter_skips += 1
			return
	var active := active_for(source)
	if is_instance_valid(active) and int(active.get("_source_instance_id")) == source.get_instance_id():
		close_for(source)


static func open_for(
	source: Control, presentation: Dictionary, readable_profile := false, from_keyboard := false
) -> PanelContainer:
	var scope := _scope_for(source)
	if not is_instance_valid(scope):
		return null
	readable_profile = readable_profile or bool(source.get_meta(&"v076_readable_card_profile", false))
	var fullscreen := scope.name == &"PlanetFullscreenOverlay"
	var hand := scope.find_child("FullscreenHandScroll" if fullscreen else "HandScroll", true, false) as Control
	readable_profile = readable_profile or fullscreen
	if not is_instance_valid(hand) or (readable_profile and not hand.is_visible_in_tree()):
		return null
	var viewport_rect := source.get_viewport().get_visible_rect()
	var safe_rect := hand.get_global_rect().intersection(viewport_rect).grow(-6.0)
	if safe_rect.size.x < 160.0 or safe_rect.size.y < 72.0:
		return null
	close_for(source)
	var panel := V076ReadableCardDetail.new()
	panel.name = DETAIL_NAME
	panel._source_instance_id = source.get_instance_id()
	panel._hand_ref = weakref(hand)
	panel._readable_profile = readable_profile
	panel._from_keyboard = from_keyboard
	panel._last_presentation = presentation.duplicate(true)
	panel.z_index = 100
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.clip_contents = true
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#071321")
	style.border_color = Color("#52d6b8")
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	var margin := MarginContainer.new()
	for edge in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 5)
	panel.add_child(margin)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	margin.add_child(rows)
	var header := HBoxContainer.new()
	rows.add_child(header)
	var title := Label.new()
	title.name = "ReadableCardDetailTitle"
	panel._title_label = title
	title.text = TranslationServer.translate("卡牌详情 · ↑↓滚动") if from_keyboard else TranslationServer.translate("卡牌详情 · 滚轮阅读全文")
	title.add_theme_font_size_override("font_size", 13)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button := Button.new()
	close_button.name = "ReadableCardDetailCloseButton"
	panel._close_button = close_button
	close_button.text = TranslationServer.translate("关闭")
	close_button.tooltip_text = TranslationServer.translate("关闭详情，继续选择或拖动卡牌（Esc）")
	close_button.custom_minimum_size = Vector2(54, 22)
	close_button.add_theme_font_size_override("font_size", 12)
	if from_keyboard:
		close_button.pressed.connect(panel._dismiss_keyboard_detail)
	else:
		close_button.pressed.connect(panel.queue_free)
	header.add_child(close_button)
	var scroll := ScrollContainer.new()
	scroll.name = "ReadableCardDetailScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	rows.add_child(scroll)
	var body := Label.new()
	body.name = "ReadableCardDetailBody"
	panel._detail_body = body
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	body.add_theme_font_size_override("font_size", 13)
	body.add_theme_constant_override("line_spacing", 0)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.text = authorized_text(presentation)
	scroll.add_child(body)
	# The expanded hand is a top-level GUI root. Give its reader the same
	# input priority as its visual placement, including the ordinary table.
	panel.set_as_top_level(true)
	scope.add_child(panel)
	if readable_profile:
		hand.visibility_changed.connect(panel._on_hand_visibility_changed)
	scope.resized.connect(panel._queue_bounds_refresh)
	hand.resized.connect(panel._queue_bounds_refresh)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	panel.size = Vector2(minf(580.0, safe_rect.size.x), safe_rect.size.y)
	panel.global_position = safe_rect.position
	if from_keyboard:
		panel._keyboard_scroll = scroll
		scroll.focus_mode = Control.FOCUS_ALL
		scroll.tooltip_text = "↑↓ 逐行滚动，PgUp / PgDn 翻页，Esc 返回手牌"
		scroll.grab_focus()
	return panel


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		if is_instance_valid(_title_label):
			_title_label.text = TranslationServer.translate("卡牌详情 · ↑↓滚动") if _from_keyboard else TranslationServer.translate("卡牌详情 · 滚轮阅读全文")
		if is_instance_valid(_close_button):
			_close_button.text = TranslationServer.translate("关闭")
			_close_button.tooltip_text = TranslationServer.translate("关闭详情，继续选择或拖动卡牌（Esc）")
		if is_instance_valid(_keyboard_scroll):
			_keyboard_scroll.tooltip_text = TranslationServer.translate("↑↓ 逐行滚动，PgUp / PgDn 翻页，Esc 返回手牌")
		if is_instance_valid(_detail_body) and not _last_presentation.is_empty():
			_detail_body.text = authorized_text(_last_presentation)


func _on_hand_visibility_changed() -> void:
	if not _readable_profile:
		return
	var hand := _hand_ref.get_ref() as Control if _hand_ref != null else null
	if is_instance_valid(hand) and hand.is_visible_in_tree():
		return
	hide()
	name = "ClosingReadableCardDetail"
	queue_free()


func _queue_bounds_refresh() -> void:
	if _bounds_refresh_scheduled:
		return
	_bounds_refresh_scheduled = true
	call_deferred("_sync_bounds")


func _sync_bounds() -> void:
	_bounds_refresh_scheduled = false
	var hand := _hand_ref.get_ref() as Control if _hand_ref != null else null
	if _readable_profile and (not is_instance_valid(hand) or not hand.is_visible_in_tree()):
		_on_hand_visibility_changed()
		return
	if not is_instance_valid(hand):
		queue_free()
		return
	var safe_rect := hand.get_global_rect().intersection(get_viewport().get_visible_rect()).grow(-6.0)
	if safe_rect.size.x < 160.0 or safe_rect.size.y < 72.0:
		hide()
		queue_free()
		return
	size = Vector2(minf(580.0, safe_rect.size.x), safe_rect.size.y)
	global_position = safe_rect.position


func _keyboard_focus_inside() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return focused != null and (focused == self or is_ancestor_of(focused))


func _dismiss_keyboard_detail() -> void:
	var return_focus := _keyboard_focus_inside()
	hide()
	queue_free()
	if not return_focus or not is_instance_id_valid(_source_instance_id):
		return
	var source := instance_from_id(_source_instance_id) as Control
	var next_focus := get_viewport().gui_get_focus_owner()
	if next_focus != null and not is_ancestor_of(next_focus):
		return
	if source != null and not source.is_queued_for_deletion() and source.is_visible_in_tree() \
			and source.focus_mode == Control.FOCUS_ALL and source.get_viewport() == get_viewport() \
			and _scope_for(source) == get_parent():
		source.grab_focus()


func _scroll_keyboard_detail(key: Key) -> bool:
	var body := _keyboard_scroll.get_node("ReadableCardDetailBody") as Label
	var line_step := maxi(1, body.get_line_height(0) + body.get_theme_constant("line_spacing"))
	var page_step := maxi(line_step, int(_keyboard_scroll.get_v_scroll_bar().page) - line_step)
	match key:
		KEY_UP:
			_keyboard_scroll.scroll_vertical -= line_step
		KEY_DOWN:
			_keyboard_scroll.scroll_vertical += line_step
		KEY_PAGEUP:
			_keyboard_scroll.scroll_vertical -= page_step
		KEY_PAGEDOWN:
			_keyboard_scroll.scroll_vertical += page_step
		_:
			return false
	return true


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or is_queued_for_deletion():
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT and not get_global_rect().has_point(button.position):
			# Leave the click unhandled so map targets and confirmation still work.
			hide()
			queue_free()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed:
			return
		if key.keycode == KEY_ESCAPE:
			if is_instance_valid(_keyboard_scroll):
				var inside := _keyboard_focus_inside()
				_dismiss_keyboard_detail()
				if inside:
					get_viewport().set_input_as_handled()
			else:
				hide()
				queue_free()
				get_viewport().set_input_as_handled()
		elif is_instance_valid(_keyboard_scroll) and _keyboard_focus_inside() \
				and not key.ctrl_pressed and not key.alt_pressed and not key.meta_pressed and not key.shift_pressed:
			if _keyboard_scroll.has_focus() and key.is_action(&"ui_accept"):
				get_viewport().set_input_as_handled()
			elif _scroll_keyboard_detail(key.keycode):
				get_viewport().set_input_as_handled()
