extends Control
class_name V075InteractiveCardFace

signal activated(payload: Dictionary)
signal hover_summary(payload: Dictionary)
signal hover_ended
signal drag_started(payload: Dictionary)
signal selection_presentation_finished(
	receipt_id: String,
	evidence: Dictionary
)

const ReadableCardDetail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")
const DragCardFaceScene := preload("res://scenes/ui/CardFace.tscn")

const HOVER_SCALE := 1.08
const HOVER_LIFT_PX := 18.0
const HOVER_SECONDS := 0.12
const SELECT_SCALE := 1.04
const SELECT_LIFT_PX := 8.0
const SELECT_SECONDS := 0.12
const DRAG_DEADZONE_PX := 10.0

@onready var _face: SpaceSyndicateCardFace = %CardFace

var activating_from_keyboard := false

var _payload: Dictionary = {}
var _presentation_data: Dictionary = {}
var _selected := false
var _draggable := false
var _has_configured_inputs := false
var _hovered := false
var _motion_tween: Tween
var _selection_tween: Tween
var _drag_candidate := false
var _drag_gesture_started := false
var _drag_start_position := Vector2.ZERO
var _selection_presentation_generation := 0
var _active_selection_receipt_id := ""
var _active_selection_start_rect := Rect2()
var _hand_keyboard_blocked := false
var _hand_focus_outline: Panel
var _hover_inspector_panel: PanelContainer
var _pinned_detail: PanelContainer
var _hotkey_badge_panel: PanelContainer
var _hotkey_badge_label: Label
var _hotkey_slot_num := 0


func _ready() -> void:
	_face.custom_minimum_size = Vector2.ZERO
	_face.card_clicked.connect(_on_face_clicked)
	_face.mouse_entered.connect(_on_mouse_entered)
	_face.mouse_exited.connect(_on_mouse_exited)
	_face.gui_input.connect(_on_face_gui_input)
	focus_entered.connect(_show_hand_focus_outline)
	focus_exited.connect(_hide_hand_focus_outline)
	if not _presentation_data.is_empty():
		_face.set_card_data(_presentation_data)
		tooltip_text = str(_presentation_data.get(
			"tooltip",
			_face.tooltip_text
		))
		_face.tooltip_text = tooltip_text
	_apply_visual_state(false)


func _exit_tree() -> void:
	_hide_image_first_hover_inspector()
	ReadableCardDetail.close_owned_by(self)
	if not _active_selection_receipt_id.is_empty():
		if _selection_tween != null and _selection_tween.is_valid():
			_selection_tween.kill()
		_finish_active_selection_presentation("INTERRUPTED_BY_EXIT_TREE")


func configure(
	payload: Dictionary,
	presentation_data: Dictionary,
	draggable := false
) -> void:
	var inputs_unchanged := _has_configured_inputs \
		and _payload == payload \
		and _presentation_data == presentation_data \
		and _draggable == draggable
	if _has_configured_inputs and not inputs_unchanged:
		ReadableCardDetail.close_owned_by(self)
	_payload = payload.duplicate(true)
	_presentation_data = presentation_data.duplicate(true)
	_draggable = draggable
	_has_configured_inputs = true
	_update_hand_keyboard_focus_mode()
	if is_node_ready():
		# Preserve interaction, tooltip, Tween, and receipt behavior below. Only
		# the identical card-face data rebuild is redundant on this owned node.
		if not inputs_unchanged:
			_face.set_card_data(_presentation_data)
		tooltip_text = str(_presentation_data.get(
			"tooltip",
			_face.tooltip_text
		))
		_face.tooltip_text = tooltip_text
		_apply_visual_state(false)


func refresh_language_copy(copy: Dictionary) -> void:
	if not _has_configured_inputs or not is_node_ready():
		return
	# Preserve visual staging, input gates, metadata, current selection and leases.
	for field: String in ["name", "type", "rank", "cost", "route", "effect", "short_effect", "summary", "full_effect", "requirement", "use_case", "purpose", "target", "target_type", "actions", "keywords", "tooltip"]:
		if copy.has(field):
			_presentation_data[field] = copy[field]
	if copy.get("owned_inventory_face") == true and _presentation_data.get("owned_inventory_face") == true:
		for field: String in ["legality_state", "play_state", "disabled_reason"]:
			_presentation_data[field] = copy[field]
	_face.set_card_data(_presentation_data)
	tooltip_text = str(_presentation_data.get("tooltip", _face.tooltip_text))
	_face.tooltip_text = tooltip_text
	ReadableCardDetail.refresh_open_for(self, _presentation_data)


func payload() -> Dictionary:
	return _payload.duplicate(true)


func presentation_data() -> Dictionary:
	return _presentation_data.duplicate(true)


func set_selected(value: bool) -> void:
	if _selected and not value:
		cancel_authorized_selection_presentation("INTERRUPTED_BY_DESELECT")
	_selected = value
	if is_node_ready():
		_apply_visual_state(false)


func play_authorized_selection_presentation(
	receipt_id: String,
	reduced_motion := false
) -> bool:
	if (
		receipt_id.is_empty()
		or not _selected
		or not is_inside_tree()
		or not is_instance_valid(_face)
	):
		return false
	if not _active_selection_receipt_id.is_empty():
		cancel_authorized_selection_presentation("INTERRUPTED_BY_REPLAY")
	_selection_presentation_generation += 1
	var generation := _selection_presentation_generation
	if _motion_tween != null and _motion_tween.is_valid():
		_motion_tween.kill()
	var start_rect := _face.get_global_rect()
	_active_selection_receipt_id = receipt_id
	_active_selection_start_rect = start_rect
	var target_scale := Vector2.ONE * (
		SELECT_SCALE if not _hovered else HOVER_SCALE
	)
	var target_position := Vector2(
		0.0,
		-HOVER_LIFT_PX if _hovered else -SELECT_LIFT_PX
	)
	_face.pivot_offset = _face.size * 0.5
	_face.scale = target_scale * (0.985 if reduced_motion else 0.92)
	_face.position = target_position + Vector2(0.0, 2.0 if reduced_motion else 7.0)
	_selection_tween = create_tween()
	_selection_tween.set_parallel(true)
	_selection_tween.set_trans(Tween.TRANS_BACK)
	_selection_tween.set_ease(Tween.EASE_OUT)
	var duration := 0.04 if reduced_motion else SELECT_SECONDS
	_selection_tween.tween_property(_face, "scale", target_scale, duration)
	_selection_tween.tween_property(_face, "position", target_position, duration)
	_selection_tween.finished.connect(
		_on_selection_presentation_tween_finished.bind(
			generation, receipt_id, start_rect
		),
		CONNECT_ONE_SHOT
	)
	return true


func cancel_authorized_selection_presentation(
	reason := "INTERRUPTED_BY_SURFACE"
) -> bool:
	if _active_selection_receipt_id.is_empty():
		return false
	if _selection_tween != null and _selection_tween.is_valid():
		_selection_tween.kill()
	_selection_tween = null
	_finish_active_selection_presentation(reason)
	return true


func hand_hover_tooltip(authored_text: String) -> String:
	if find_parent("PlanetFullscreenOverlay") != null:
		return ""
	if is_instance_valid(_pinned_detail) and _pinned_detail.is_visible_in_tree():
		return ""
	if is_instance_valid(_hover_inspector_panel) and _hover_inspector_panel.is_visible_in_tree():
		return ""
	if _selected and _hand_keyboard_inspectable() and is_instance_valid(_face) and _face.readable_profile_enabled():
		return ""
	return authored_text


func _get_tooltip(_at_position: Vector2) -> String:
	return hand_hover_tooltip(tooltip_text)


func set_hotkey_badge(slot_num: int) -> void:
	_hotkey_slot_num = slot_num
	if not is_node_ready() or not is_instance_valid(_face):
		return
	if slot_num <= 0 or slot_num > 5 or is_owned_goods_face():
		if is_instance_valid(_hotkey_badge_panel):
			_hotkey_badge_panel.visible = false
		return
	if not is_instance_valid(_hotkey_badge_panel):
		_hotkey_badge_panel = PanelContainer.new()
		_hotkey_badge_panel.name = "HandHotkeyBadge"
		_hotkey_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hotkey_badge_panel.z_index = 8
		_hotkey_badge_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_hotkey_badge_panel.offset_left = -19.0
		_hotkey_badge_panel.offset_right = -3.0
		_hotkey_badge_panel.offset_top = 3.0
		_hotkey_badge_panel.offset_bottom = 18.0
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#061120", 0.88)
		st.border_color = Color("#c9a255", 0.78)
		st.set_border_width_all(1)
		st.set_corner_radius_all(3)
		st.content_margin_left = 2.0
		st.content_margin_right = 2.0
		st.content_margin_top = 0.0
		st.content_margin_bottom = 0.0
		_hotkey_badge_panel.add_theme_stylebox_override("panel", st)
		_hotkey_badge_label = Label.new()
		_hotkey_badge_label.name = "HandHotkeyBadgeLabel"
		_hotkey_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hotkey_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hotkey_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_hotkey_badge_label.add_theme_font_size_override("font_size", 9)
		_hotkey_badge_label.add_theme_color_override("font_color", Color("#f5d68a"))
		_hotkey_badge_panel.add_child(_hotkey_badge_label)
		_face.add_child(_hotkey_badge_panel)
	_hotkey_badge_label.text = str(slot_num)
	_hotkey_badge_panel.visible = true


func card_face() -> SpaceSyndicateCardFace:
	return _face


func debug_snapshot() -> Dictionary:
	var disabled := is_play_disabled()
	return {
		"instance_id": str(_payload.get("instance_id", "")),
		"card_definition_id": str(_payload.get(
			"card_definition_id",
			_payload.get("definition_id", "")
		)),
		"authority_zone": str(_payload.get("authority_zone", "")),
		"projection_role": str(_payload.get("projection_role", "")),
		"selected": _selected,
		"hovered": _hovered,
		"draggable": _draggable,
		"drag_candidate": _drag_candidate,
		"drag_gesture_started": _drag_gesture_started,
		"disabled": disabled,
		"legality_state": str(_presentation_data.get(
			"legality_state",
			_presentation_data.get("play_state", "")
		)),
		"purpose_readable": not str(_presentation_data.get(
			"summary",
			_presentation_data.get("effect", "")
		)).strip_edges().is_empty(),
		"semantic_fields_present": [
			"name", "cost", "type", "rank", "effect", "summary",
			"use_case", "target_type", "legality_state",
		],
		"hover_scale": HOVER_SCALE,
		"hover_lift_px": HOVER_LIFT_PX,
		"uses_card_face": true,
		"layout_reflow_count": 0,
	}


func _on_face_clicked(_data: Dictionary) -> void:
	ReadableCardDetail.close_for(self)
	if _is_inspection_only_card():
		open_readable_detail()
	if is_play_disabled():
		return
	activated.emit(_payload.duplicate(true))


func set_hand_keyboard_blocked(blocked: bool) -> void:
	if _hand_keyboard_blocked == blocked:
		return
	_hand_keyboard_blocked = blocked
	if blocked and is_owned_goods_face():
		_hide_image_first_hover_inspector()
		ReadableCardDetail.close_owned_by(self)
	_update_hand_keyboard_focus_mode()


func is_play_disabled() -> bool:
	return bool(_presentation_data.get("disabled", _payload.get("disabled", false)))


func can_start_card_drag() -> bool:
	return _draggable and not _payload.is_empty() and not is_play_disabled()


func _hand_keyboard_inspectable() -> bool:
	return not _hand_keyboard_blocked \
		and _payload.get("authority_zone") == "general_hand" \
		and _payload.get("projection_role") == "private_hand_card"


func is_owned_goods_face() -> bool:
	return _payload.get("authority_zone") == "commodity_hand" \
		and _payload.get("projection_role") == "private_commodity_card" \
		and not str(_payload.get("instance_id", "")).is_empty() \
		and _presentation_data.get("owned_inventory_face") == true


func _keyboard_detail_allowed() -> bool:
	return _hand_keyboard_inspectable() or (not _hand_keyboard_blocked and is_owned_goods_face())


func _update_hand_keyboard_focus_mode() -> void:
	var enabled := _keyboard_detail_allowed()
	var next_mode := Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	if focus_mode == next_mode:
		return
	if not enabled and has_focus():
		release_focus()
	focus_mode = next_mode


func _show_image_first_hover_inspector() -> void:
	if _hand_keyboard_blocked and is_owned_goods_face():
		return
	if is_instance_valid(_pinned_detail) and _pinned_detail.is_visible_in_tree():
		return
	if not is_inside_tree() or not is_instance_valid(_face) or not _face.image_first_mode_enabled():
		return
	if _presentation_data.is_empty():
		return
	_hide_image_first_hover_inspector()
	var vp := get_viewport()
	if vp == null:
		return
	var root_ctrl := get_tree().current_scene as Control
	var host: Node = root_ctrl if is_instance_valid(root_ctrl) else vp
	var fullscreen := find_parent("PlanetFullscreenOverlay")
	if fullscreen != null:
		var reader := ReadableCardDetail.active_for(self)
		if is_instance_valid(reader) and reader.is_visible_in_tree():
			return
		_hide_other_hand_previews()
		host = fullscreen
	var panel := PanelContainer.new()
	panel.name = "V076ImageFirstHoverInspector"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_as_top_level(true)
	panel.z_index = 140
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#081426", 0.96)
	style.border_color = Color("#e5b55a", 0.88)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.shadow_color = Color(0.0, 0.02, 0.06, 0.65)
	style.shadow_size = 10
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", style)
	var hand_preview := _hand_keyboard_inspectable()
	var detail_text := ReadableCardDetail.hand_preview_text(_presentation_data) if hand_preview else ReadableCardDetail.authorized_text(_presentation_data)
	var body_width := 284.0
	var body := Label.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(body_width, 0.0)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("font_size", 12)
	body.add_theme_color_override("font_color", Color("#f1f5f9"))
	body.text = detail_text
	if hand_preview:
		body.max_lines_visible = 5
		body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var scroll := ScrollContainer.new()
	scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if hand_preview else ScrollContainer.SCROLL_MODE_AUTO
	scroll.add_child(body)
	var hint_height := 0.0
	if hand_preview:
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(scroll)
		var hint := Label.new()
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint.text = tr("右键或 Shift+F10 查看卡牌详情", &"player_table")
		hint.add_theme_font_size_override("font_size", 12)
		hint.add_theme_color_override("font_color", Color("#b4d7de"))
		column.add_child(hint)
		panel.add_child(column)
		hint_height = hint.get_combined_minimum_size().y + column.get_theme_constant("separation")
	else:
		panel.add_child(scroll)
	host.add_child(panel)
	var font := body.get_theme_font(&"font")
	var measured_h := 96.0
	if font != null:
		var para := TextParagraph.new()
		para.width = body_width - 4.0
		para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
		para.add_string(detail_text, font, 12)
		measured_h = ceilf(para.get_size().y) + 8.0
	var scroll_h := clampf(measured_h, 26.0, 94.0) if hand_preview else clampf(measured_h, 64.0, 214.0)
	scroll.custom_minimum_size = Vector2(body_width + 8.0, scroll_h)
	var card_rect := get_global_rect()
	var vp_size := get_viewport_rect().size
	var p_size := Vector2(body_width + 30.0, scroll_h + hint_height + 18.0)
	panel.custom_minimum_size = p_size
	panel.size = p_size
	var px := clampf(card_rect.get_center().x - p_size.x * 0.5, 10.0, maxf(10.0, vp_size.x - p_size.x - 10.0))
	var py := card_rect.position.y - p_size.y - 16.0
	if py < 12.0:
		py = minf(vp_size.y - p_size.y - 12.0, card_rect.end.y + 8.0)
	panel.global_position = Vector2(px, maxf(12.0, py))
	_hover_inspector_panel = panel


func _hide_other_hand_previews() -> void:
	for sibling in get_parent().get_children():
		if sibling is V075InteractiveCardFace and sibling != self:
			sibling._hide_image_first_hover_inspector()


func _hide_image_first_hover_inspector() -> void:
	if is_instance_valid(_hover_inspector_panel):
		_hover_inspector_panel.hide()
		_hover_inspector_panel.queue_free()
	_hover_inspector_panel = null


func _show_hand_focus_outline() -> void:
	if not is_instance_valid(_hand_focus_outline):
		_hand_focus_outline = Panel.new()
		_hand_focus_outline.name = "HandKeyboardFocusOutline"
		_hand_focus_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var outline := StyleBoxFlat.new()
		outline.draw_center = false
		outline.border_color = Color("#ffe4a1")
		outline.set_border_width_all(3)
		outline.set_corner_radius_all(7)
		_hand_focus_outline.add_theme_stylebox_override("panel", outline)
		_face.add_child(_hand_focus_outline)
		_hand_focus_outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hand_focus_outline.show()
	_show_image_first_hover_inspector()


func _hide_hand_focus_outline() -> void:
	if is_instance_valid(_hand_focus_outline):
		_hand_focus_outline.hide()
	if not _hovered:
		_hide_image_first_hover_inspector()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey and has_focus() and focus_mode == Control.FOCUS_ALL:
		var key := event as InputEventKey
		if key.pressed and key.keycode == KEY_F10 and key.shift_pressed \
				and not key.ctrl_pressed and not key.alt_pressed and not key.meta_pressed and _keyboard_detail_allowed():
			if not key.echo:
				var active_panel: PanelContainer = ReadableCardDetail.active_for(self) if is_owned_goods_face() else null
				if not is_instance_valid(active_panel) or not active_panel.is_visible_in_tree() \
						or int(active_panel.get("_source_instance_id")) != get_instance_id():
					open_readable_detail(true)
			accept_event()
			return
		if is_owned_goods_face() and key.is_action(&"ui_accept"):
			accept_event()
			return
		if key.is_action_pressed(&"ui_accept") and not key.is_echo():
			if not is_play_disabled():
				activating_from_keyboard = true
				_on_face_clicked(_payload)
				activating_from_keyboard = false
			accept_event()
			return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
			open_readable_detail()
			accept_event()
			return
		if button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
			_on_face_clicked(_payload)
			accept_event()


func _on_mouse_entered() -> void:
	_hovered = true
	z_index = 40
	_apply_visual_state(true)
	_show_image_first_hover_inspector()
	hover_summary.emit(_payload.duplicate(true))


func _on_mouse_exited() -> void:
	_hovered = false
	z_index = 1 if _selected else 0
	_apply_visual_state(true)
	if not has_focus():
		_hide_image_first_hover_inspector()
	hover_ended.emit()


func _on_face_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var detail_button := event as InputEventMouseButton
		if detail_button.pressed and detail_button.button_index == MOUSE_BUTTON_RIGHT:
			open_readable_detail()
			_face.accept_event()
			return
		if detail_button.pressed and detail_button.button_index == MOUSE_BUTTON_LEFT and not _is_inspection_only_card():
			ReadableCardDetail.close_for(self)
	if is_play_disabled():
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index != MOUSE_BUTTON_LEFT:
			return
		if button.pressed:
			_drag_candidate = can_start_card_drag()
			_drag_gesture_started = false
			_drag_start_position = button.position
		else:
			_drag_candidate = false
			_drag_gesture_started = false
			_apply_visual_state(true)
		return
	if not _draggable or not (event is InputEventMouseMotion):
		return
	var motion := event as InputEventMouseMotion
	if (
		not _drag_candidate
		or (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0
		or motion.position.distance_to(_drag_start_position) < DRAG_DEADZONE_PX
	):
		return
	_drag_candidate = false
	_drag_gesture_started = true
	ReadableCardDetail.close_for(self)
	cancel_authorized_selection_presentation("INTERRUPTED_BY_DRAG")
	_apply_visual_state(true)
	var envelope := _drag_envelope()
	var preview := _drag_preview()
	# CardFace is the actual STOP-filter hit control in the production scene.
	# Starting the native drag here keeps Godot's real drag discovery path alive
	# even though the semantic wrapper owns the payload and telemetry.
	_face.force_drag(envelope, preview)
	drag_started.emit(_payload.duplicate(true))


func _drag_envelope() -> Dictionary:
	return {
		"drag_type": "v073_card",
		"payload": _payload.duplicate(true),
	}


func _drag_preview() -> Control:
	# Render the authorized display DTO in a fresh canonical face. A live card
	# has runtime layout children and active Tweens which must not be duplicated
	# while the scene copier is walking its original child list.
	var preview := Control.new()
	preview.custom_minimum_size = size
	preview.size = size
	var face := DragCardFaceScene.instantiate() as SpaceSyndicateCardFace
	face.custom_minimum_size = Vector2.ZERO
	face.set_card_data(_presentation_data)
	preview.add_child(face)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.modulate = Color(1.0, 1.0, 1.0, 0.86)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return preview


func _get_drag_data(_at_position: Vector2) -> Variant:
	if not can_start_card_drag():
		return null
	ReadableCardDetail.close_for(self)
	set_drag_preview(_drag_preview())
	return _drag_envelope()


func _apply_visual_state(animated: bool) -> void:
	if not is_instance_valid(_face):
		return
	if (
		_active_selection_receipt_id.is_empty()
		and _motion_tween != null
		and _motion_tween.is_valid()
	):
		_motion_tween.kill()
	var target_scale := Vector2.ONE * (
		HOVER_SCALE if _hovered else SELECT_SCALE if _selected else 1.0
	)
	var target_position := Vector2(
		0.0,
		-HOVER_LIFT_PX if _hovered else -SELECT_LIFT_PX if _selected else 0.0
	)
	_face.pivot_offset = _face.size * 0.5
	var disabled := is_play_disabled()
	var drop_valid := bool(_presentation_data.get(
		"drop_valid",
		not disabled
	))
	_face.set_interaction_state({
		"hovered": _hovered,
		"selected": _selected,
		"dragging": _drag_gesture_started,
		"pressed": false,
		"returning": false,
		"disabled": disabled,
		"drop_valid": drop_valid,
		"drop_invalid": not drop_valid,
		"resolving": bool(_payload.get("resolving", false)),
	})
	if not _active_selection_receipt_id.is_empty():
		return
	if not animated or not is_inside_tree():
		_face.scale = target_scale
		_face.position = target_position
		return
	_motion_tween = create_tween()
	_motion_tween.set_parallel(true)
	_motion_tween.set_trans(Tween.TRANS_CUBIC)
	_motion_tween.set_ease(Tween.EASE_OUT)
	_motion_tween.tween_property(_face, "scale", target_scale, HOVER_SECONDS)
	_motion_tween.tween_property(_face, "position", target_position, HOVER_SECONDS)


func _on_selection_presentation_tween_finished(
	generation: int,
	receipt_id: String,
	start_rect: Rect2
) -> void:
	if generation != _selection_presentation_generation:
		return
	if receipt_id != _active_selection_receipt_id:
		return
	_selection_tween = null
	_finish_active_selection_presentation("SETTLED", start_rect)
	if is_inside_tree():
		call_deferred("_apply_visual_state", false)


func _finish_active_selection_presentation(
	terminal_status: String,
	start_rect := Rect2()
) -> void:
	var receipt_id := _active_selection_receipt_id
	if receipt_id.is_empty():
		return
	var resolved_start_rect := (
		start_rect
		if start_rect.has_area()
		else _active_selection_start_rect
	)
	_active_selection_receipt_id = ""
	_active_selection_start_rect = Rect2()
	_selection_presentation_generation += 1
	selection_presentation_finished.emit(receipt_id, {
		"schema": "V076CardSelectionPresentationEvidenceV1",
		"receipt_id": receipt_id,
		"card_instance_id": str(_payload.get("instance_id", "")),
		"start_rect": resolved_start_rect,
		"end_rect": _face.get_global_rect(),
		"selected": _selected,
		"terminal_status": terminal_status,
		"presentation_only": true,
		"gameplay_mutation_count": 0,
		"rng_draw_delta": 0,
		"authority_sequence_delta": 0,
	})


func open_readable_detail(from_keyboard := false) -> bool:
	_pinned_detail = ReadableCardDetail.open_for(self, _presentation_data, false, from_keyboard)
	if not is_instance_valid(_pinned_detail):
		return false
	if find_parent("PlanetFullscreenOverlay") != null:
		_hide_other_hand_previews()
	_hide_image_first_hover_inspector()
	return true


func close_readable_detail() -> void:
	ReadableCardDetail.close_for(self)


func _is_inspection_only_card() -> bool:
	var actions: Variant = _presentation_data.get("actions", [])
	if not (actions is Array) or actions.size() != 1:
		return false
	var action: Variant = actions[0]
	return action is Dictionary and str(action.get("label", "")) == "查看公开详情"
