extends PanelContainer
class_name V076QueuedActionsSideRail
## Default-visible, collapsible compact queued-actions side rail on the planet's right flank.
## Displays queued cards waiting to execute (NOT the left supply track).
## Strictly neutral for anonymous actions (zero player color, emblem, avatar, or tooltip clue).
## Yields gracefully to combat animations with a compact Queue Summary and restores scroll position.

signal collapse_toggled(collapsed: bool)
signal lock_batch_requested()
signal queue_row_hovered(district_index: int, badge_text: String)
signal queue_row_unhovered()
signal queue_row_cancel_requested(action_id: String)

const PlayerIdentityVisuals := preload("res://scripts/ui/v076/v076_player_identity_visuals.gd")

const EXPANDED_WIDTH := 214.0
const SLIM_WIDTH := 54.0
const SUMMARY_HEIGHT := 34.0
const PRIVATE_FORBIDDEN_KEYS := [
	"actor_id", "owner_id", "player_id", "seat", "player_index", "owner_player_id",
]

var _header_row: HBoxContainer
var _title_label: Label
var _count_badge: Label
var _toggle_button: Button
var _summary_label: Label
var _scroll: ScrollContainer
var _rows_box: VBoxContainer
var _empty_label: Label
var _slim_box: VBoxContainer
var _slim_count_label: Label
var _slim_head_dot: Label
var _footer_box: VBoxContainer
var _batch_rule_hint: Label
var _lock_cta_button: Button
var _own_queued_count := 0
var _submission_locked := false
var _can_finish_maintenance := false

var _collapsed := false
var _user_override_collapsed := false
var _combat_flank_busy := false
var _was_collapsed_before_combat := false
var _saved_scroll_vertical := 0
var _entries: Array[Dictionary] = []
var _last_phase := "submission"
var _last_signature := ""
var _anonymous_row_count := 0
var _anonymous_leak_count := 0
var _executing_count := 0
var _queue_head_label := ""


func _ready() -> void:
	name = "QueuedActionsSideRail"
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_build_ui()
	_apply_rail_style()
	_refresh_mode_visibility()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_last_signature = ""
		_render_entries()


func _build_ui() -> void:
	var root_margin := MarginContainer.new()
	root_margin.name = "RailMargin"
	root_margin.add_theme_constant_override("margin_left", 7)
	root_margin.add_theme_constant_override("margin_right", 7)
	root_margin.add_theme_constant_override("margin_top", 6)
	root_margin.add_theme_constant_override("margin_bottom", 6)
	add_child(root_margin)

	var outer := VBoxContainer.new()
	outer.name = "RailOuter"
	outer.add_theme_constant_override("separation", 5)
	root_margin.add_child(outer)

	# Header row
	_header_row = HBoxContainer.new()
	_header_row.name = "RailHeader"
	_header_row.add_theme_constant_override("separation", 5)
	outer.add_child(_header_row)

	_title_label = Label.new()
	_title_label.name = "RailTitle"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override("font_size", 12)
	_title_label.add_theme_color_override("font_color", Color("#f5d68a"))
	_title_label.text = tr("行动队列")
	_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_header_row.add_child(_title_label)

	_count_badge = Label.new()
	_count_badge.name = "RailCount"
	_count_badge.add_theme_font_size_override("font_size", 11)
	_count_badge.add_theme_color_override("font_color", Color("#bae6fd"))
	_count_badge.text = "0"
	_header_row.add_child(_count_badge)

	_toggle_button = Button.new()
	_toggle_button.name = "RailToggleButton"
	_toggle_button.custom_minimum_size = Vector2(24.0, 22.0)
	_toggle_button.text = "▸"
	_toggle_button.tooltip_text = tr("收起或展开行动队列")
	_toggle_button.pressed.connect(_on_toggle_pressed)
	_header_row.add_child(_toggle_button)

	# Compact 1-line summary shown while combat animation uses this flank
	_summary_label = Label.new()
	_summary_label.name = "CombatYieldSummaryLabel"
	_summary_label.visible = false
	_summary_label.add_theme_font_size_override("font_size", 11)
	_summary_label.add_theme_color_override("font_color", Color("#fde68a"))
	_summary_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	outer.add_child(_summary_label)

	# Slim collapsed vertical rail body (for narrow screens / manual collapse)
	_slim_box = VBoxContainer.new()
	_slim_box.name = "SlimCollapsedBox"
	_slim_box.visible = false
	_slim_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_slim_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slim_box.add_theme_constant_override("separation", 6)
	outer.add_child(_slim_box)

	_slim_count_label = Label.new()
	_slim_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slim_count_label.add_theme_font_size_override("font_size", 12)
	_slim_count_label.add_theme_color_override("font_color", Color("#f5d68a"))
	_slim_count_label.text = "0"
	_slim_box.add_child(_slim_count_label)

	_slim_head_dot = Label.new()
	_slim_head_dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slim_head_dot.add_theme_font_size_override("font_size", 10)
	_slim_head_dot.add_theme_color_override("font_color", Color("#94a3b8"))
	_slim_head_dot.text = tr("队列")
	_slim_box.add_child(_slim_head_dot)

	# Scrollable compact list of queued/executing actions
	_scroll = ScrollContainer.new()
	_scroll.name = "QueueScroll"
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	outer.add_child(_scroll)

	_rows_box = VBoxContainer.new()
	_rows_box.name = "QueueRows"
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_box.add_theme_constant_override("separation", 5)
	_scroll.add_child(_rows_box)

	_empty_label = Label.new()
	_empty_label.name = "QueueEmptyLabel"
	_empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty_label.add_theme_font_size_override("font_size", 11)
	_empty_label.add_theme_color_override("font_color", Color("#94a3b8"))
	_empty_label.text = tr("拖牌到星球即可连续排入本轮行动，全部排完点下方「锁定并结算」。")
	_rows_box.add_child(_empty_label)

	# Prominent Batch Lock / Resolve Command Footer (clarifies multi-card plan -> lock ONCE)
	_footer_box = VBoxContainer.new()
	_footer_box.name = "QueueBatchLockFooter"
	_footer_box.add_theme_constant_override("separation", 4)
	outer.add_child(_footer_box)

	_batch_rule_hint = Label.new()
	_batch_rule_hint.name = "BatchRuleHintLabel"
	_batch_rule_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_batch_rule_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_batch_rule_hint.add_theme_font_size_override("font_size", 10)
	_batch_rule_hint.add_theme_color_override("font_color", Color("#94a3b8"))
	_batch_rule_hint.text = tr("可连出多张 · 排完点一次锁定")
	_footer_box.add_child(_batch_rule_hint)

	_lock_cta_button = Button.new()
	_lock_cta_button.name = "QueueLockBatchButton"
	_lock_cta_button.custom_minimum_size = Vector2(0.0, 34.0)
	_lock_cta_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lock_cta_button.text = tr("锁定并结算")
	_lock_cta_button.tooltip_text = tr("本轮可连续排多张牌，全部排完后点一次锁定并同步结算。")
	_lock_cta_button.pressed.connect(func() -> void: lock_batch_requested.emit())
	_footer_box.add_child(_lock_cta_button)


func _apply_rail_style() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#081426", 0.90)
	style.border_color = Color("#c9a255", 0.56)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.shadow_color = Color(0.0, 0.02, 0.06, 0.45)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0.0, 3.0)
	add_theme_stylebox_override("panel", style)


func _on_toggle_pressed() -> void:
	if _combat_flank_busy:
		return
	_user_override_collapsed = true
	_collapsed = not _collapsed
	_refresh_mode_visibility()
	collapse_toggled.emit(_collapsed)


func apply_responsive_default(viewport_width: float) -> void:
	if _user_override_collapsed or _combat_flank_busy:
		return
	var should_collapse := viewport_width <= 1320.0
	if should_collapse != _collapsed:
		_collapsed = should_collapse
		_refresh_mode_visibility()


func set_collapsed(collapsed: bool, user_initiated: bool = true) -> void:
	if user_initiated:
		_user_override_collapsed = true
	_collapsed = collapsed
	_refresh_mode_visibility()


func is_collapsed() -> bool:
	return _collapsed


func desired_width() -> float:
	if _combat_flank_busy:
		return EXPANDED_WIDTH
	return SLIM_WIDTH if _collapsed else EXPANDED_WIDTH


func set_combat_flank_busy(busy: bool) -> void:
	if busy == _combat_flank_busy:
		return
	_combat_flank_busy = busy
	if busy:
		# Save scroll position BEFORE yielding the right flank to combat animation!
		if is_instance_valid(_scroll):
			_saved_scroll_vertical = _scroll.scroll_vertical
		_was_collapsed_before_combat = _collapsed
		_refresh_mode_visibility()
		_refresh_combat_summary_copy()
	else:
		_collapsed = _was_collapsed_before_combat
		_refresh_mode_visibility()
		call_deferred("_restore_saved_scroll")


func _restore_saved_scroll() -> void:
	if not _combat_flank_busy and is_instance_valid(_scroll):
		_scroll.scroll_vertical = _saved_scroll_vertical


func _refresh_mode_visibility() -> void:
	if not is_node_ready():
		return
	if _combat_flank_busy:
		_header_row.visible = false
		_scroll.visible = false
		_slim_box.visible = false
		if is_instance_valid(_footer_box):
			_footer_box.visible = false
		_summary_label.visible = true
		_refresh_combat_summary_copy()
		return
	_summary_label.visible = false
	_header_row.visible = true
	_title_label.visible = not _collapsed
	_count_badge.visible = not _collapsed
	_toggle_button.text = "◂" if _collapsed else "▸"
	_slim_box.visible = _collapsed
	_scroll.visible = not _collapsed
	if is_instance_valid(_footer_box):
		_footer_box.visible = not _collapsed


func _refresh_combat_summary_copy() -> void:
	if not is_instance_valid(_summary_label):
		return
	var count := _entries.size()
	if count == 0:
		_summary_label.text = tr("队列 0 · 战斗演示中")
	else:
		var head := _queue_head_label if not _queue_head_label.is_empty() else tr("匿名行动")
		_summary_label.text = tr("队列 %d · 队首：%s") % [count, head]


func update_batch_lock_state(phase: String, own_queued_count: int, submission_locked: bool, can_finish_maintenance: bool) -> void:
	var lock_changed := (_submission_locked != submission_locked) or (_last_phase != phase)
	_last_phase = phase
	_own_queued_count = maxi(0, own_queued_count)
	_submission_locked = submission_locked
	_can_finish_maintenance = can_finish_maintenance
	_refresh_batch_lock_footer()
	if lock_changed and is_node_ready() and not _entries.is_empty():
		_render_entries()


func _refresh_batch_lock_footer() -> void:
	if not is_instance_valid(_lock_cta_button) or not is_instance_valid(_batch_rule_hint):
		return
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(6)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	if _last_phase == "maintenance":
		_batch_rule_hint.text = tr("维护阶段：可合成卡牌或进入下一批")
		_lock_cta_button.text = tr("完成维护 · 下一批")
		_lock_cta_button.disabled = not _can_finish_maintenance
		style.bg_color = Color("#0b3a2e", 0.96) if _can_finish_maintenance else Color("#122033", 0.85)
		style.border_color = Color("#34d399", 0.95) if _can_finish_maintenance else Color("#334155", 0.70)
		style.set_border_width_all(2 if _can_finish_maintenance else 1)
		_lock_cta_button.add_theme_color_override("font_color", Color("#d1fae5") if _can_finish_maintenance else Color("#94a3b8"))
	elif _last_phase != "submission":
		_batch_rule_hint.text = tr("本批全员行动正在同步结算")
		_lock_cta_button.text = tr("同步结算中...")
		_lock_cta_button.disabled = true
		style.bg_color = Color("#0f2238", 0.90)
		style.border_color = Color("#38bdf8", 0.65)
		style.set_border_width_all(1)
		_lock_cta_button.add_theme_color_override("font_color", Color("#bae6fd"))
	elif _submission_locked:
		_batch_rule_hint.text = tr("已锁定本轮计划 · 等待其他玩家")
		_lock_cta_button.text = tr("✓ 已锁定（%d 张）") % _own_queued_count
		_lock_cta_button.disabled = true
		style.bg_color = Color("#092b24", 0.94)
		style.border_color = Color("#34d399", 0.85)
		style.set_border_width_all(1)
		_lock_cta_button.add_theme_color_override("font_color", Color("#a7f3d0"))
	elif _own_queued_count > 0:
		_batch_rule_hint.text = tr("可继续出牌 · 或立即结算全部 %d 张") % _own_queued_count
		_lock_cta_button.text = tr("锁定并结算（已排 %d 张）") % _own_queued_count
		_lock_cta_button.disabled = false
		style.bg_color = Color("#4a3208", 0.98)
		style.border_color = Color("#facc15", 0.98)
		style.set_border_width_all(2)
		_lock_cta_button.add_theme_color_override("font_color", Color("#fef9c3"))
	else:
		_batch_rule_hint.text = tr("可连出多张 · 排完点一次锁定")
		_lock_cta_button.text = tr("结束本轮（空过 0 张）")
		_lock_cta_button.disabled = false
		style.bg_color = Color("#132238", 0.94)
		style.border_color = Color("#4b6a8d", 0.82)
		style.set_border_width_all(1)
		_lock_cta_button.add_theme_color_override("font_color", Color("#e2e8f0"))
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = style.bg_color.lightened(0.14)
	_lock_cta_button.add_theme_stylebox_override("normal", style)
	_lock_cta_button.add_theme_stylebox_override("hover", hover)
	_lock_cta_button.add_theme_stylebox_override("pressed", style)
	_lock_cta_button.add_theme_stylebox_override("disabled", style)


func apply_queue_projection(raw_entries: Array, phase: String) -> void:
	_last_phase = phase
	var filtered: Array[Dictionary] = []
	for row_v in raw_entries:
		if not (row_v is Dictionary):
			continue
		var row := row_v as Dictionary
		var lane := str(row.get("lane", row.get("kind", ""))).to_lower()
		var st := str(row.get("state", "")).to_upper()
		# Focus on executing + queued items waiting to resolve (exclude old history unless empty)
		if lane == "history" or st in ["RESOLVED", "FIZZLED", "已结算", "PASS"]:
			continue
		filtered.append(_sanitize_queue_row(row))
	var sig := var_to_str([phase, filtered])
	if sig == _last_signature:
		return
	_last_signature = sig
	_entries = filtered
	_render_entries()


func _sanitize_queue_row(row: Dictionary) -> Dictionary:
	var owner_hint := str(row.get("owner_hint", "匿名")).strip_edges()
	var face_mode := str(row.get("card_face_mode", "")).to_lower()
	var is_own := (
		(owner_hint == "你" or owner_hint == "You" or bool(row.get("viewer_owned", false)))
		and face_mode != "card_back"
		and not bool(row.get("anonymous", false))
	)
	var lane := str(row.get("lane", row.get("kind", "queued"))).to_lower()
	var st := str(row.get("state", "")).to_upper()
	var is_executing := lane == "active" or st in ["RESOLVING", "ACTIVE", "正在结算"]
	var label_text := ""
	var detail_text := ""
	if is_own:
		label_text = str(row.get("label", row.get("title", tr("你的行动")))).strip_edges()
		detail_text = str(row.get("detail", row.get("summary", ""))).strip_edges()
	else:
		# STRICT ANONYMITY: rival / anonymous items never expose player identity, color, emblem, or card face!
		label_text = tr("匿名行动")
		detail_text = tr("正在结算") if is_executing else tr("等待按序执行")
	return {
		"id": str(row.get("id", row.get("anonymous_action_id", ""))),
		"is_own": is_own,
		"is_anonymous": not is_own,
		"is_executing": is_executing,
		"label": label_text,
		"detail": detail_text,
		"resolution_id": int(row.get("resolution_id", 0)),
		"action_id": str(row.get("action_id", "")) if is_own else "",
		"district_index": int(row.get("district_index", -1)) if is_own else -1,
		"can_cancel": bool(row.get("can_cancel", false)) if is_own else false,
	}


func _render_entries() -> void:
	if not is_node_ready():
		return
	var prev_scroll := _scroll.scroll_vertical if is_instance_valid(_scroll) else 0
	_title_label.text = tr("行动队列")
	_slim_head_dot.text = tr("队列")
	var count := _entries.size()
	_count_badge.text = str(count)
	_slim_count_label.text = str(count)
	for child in _rows_box.get_children():
		if child == _empty_label:
			continue
		_rows_box.remove_child(child)
		child.queue_free()
	_empty_label.visible = count == 0
	_empty_label.text = tr("拖牌到星球即可连续排入本轮行动，全部排完点下方「锁定并结算」。")
	_anonymous_row_count = 0
	_anonymous_leak_count = 0
	_executing_count = 0
	_queue_head_label = ""
	var found_head := false
	for idx in range(count):
		var item := _entries[idx]
		var is_exec := bool(item.get("is_executing", false))
		var is_anon := bool(item.get("is_anonymous", true))
		var is_head := false
		if is_exec:
			_executing_count += 1
		elif not found_head:
			found_head = true
			is_head = true
			_queue_head_label = str(item.get("label", ""))
		if is_anon:
			_anonymous_row_count += 1
		var card := _build_queue_row_card(idx + 1, item, is_head, is_exec)
		_rows_box.add_child(card)
	if _queue_head_label.is_empty() and count > 0:
		_queue_head_label = str(_entries[0].get("label", ""))
	_refresh_combat_summary_copy()
	if is_instance_valid(_scroll) and not _combat_flank_busy:
		_scroll.scroll_vertical = prev_scroll


func _build_queue_row_card(order_num: int, item: Dictionary, is_head: bool, is_exec: bool) -> PanelContainer:
	var is_anon := bool(item.get("is_anonymous", true))
	var panel := PanelContainer.new()
	panel.name = "QueueRow_%02d" % order_num
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.set_meta("queue_order", order_num)
	panel.set_meta("queue_is_head", is_head)
	panel.set_meta("queue_is_executing", is_exec)
	panel.set_meta("queue_is_anonymous", is_anon)
	var border_col := Color("#38bdf8") if is_exec else (Color("#f5d68a") if is_head else (PlayerIdentityVisuals.NEUTRAL_COLOR if is_anon else Color("#4a6b8a")))
	var bg_col := Color("#0e253e", 0.96) if is_exec else (Color("#1b1910", 0.95) if is_head else Color("#0c1829", 0.90))
	var style := StyleBoxFlat.new()
	style.bg_color = bg_col
	style.border_color = border_col
	style.set_border_width_all(2 if (is_exec or is_head) else 1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 7.0
	style.content_margin_right = 7.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	panel.add_theme_stylebox_override("panel", style)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	panel.add_child(rows)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	rows.add_child(top)
	var ord_lbl := Label.new()
	ord_lbl.add_theme_font_size_override("font_size", 10)
	if is_exec:
		ord_lbl.text = tr("▶ 执行中")
		ord_lbl.add_theme_color_override("font_color", Color("#7dd3fc"))
	elif is_head:
		ord_lbl.text = tr("#%d 队首") % order_num
		ord_lbl.add_theme_color_override("font_color", Color("#fde68a"))
	else:
		ord_lbl.text = "#%d" % order_num
		ord_lbl.add_theme_color_override("font_color", Color("#94a3b8"))
	top.add_child(ord_lbl)
	var badge := Label.new()
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge.add_theme_font_size_override("font_size", 10)
	badge.text = tr("◇ 匿名") if is_anon else tr("我")
	badge.add_theme_color_override("font_color", PlayerIdentityVisuals.NEUTRAL_COLOR if is_anon else Color("#7dd3fc"))
	top.add_child(badge)
	var act_id := str(item.get("action_id", ""))
	var can_cancel := (not is_anon) and bool(item.get("can_cancel", false)) and (not act_id.is_empty()) and (not _submission_locked) and _last_phase == "submission"
	if can_cancel:
		var cancel_btn := Button.new()
		cancel_btn.name = "QueueRowCancelButton"
		cancel_btn.custom_minimum_size = Vector2(20.0, 18.0)
		cancel_btn.text = "✕"
		cancel_btn.tooltip_text = tr("撤回此排队行动并退回手牌")
		cancel_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cancel_btn.add_theme_font_size_override("font_size", 10)
		cancel_btn.add_theme_color_override("font_color", Color("#fca5a5"))
		var c_st := StyleBoxFlat.new()
		c_st.bg_color = Color("#2a1219", 0.92)
		c_st.border_color = Color("#f87171", 0.72)
		c_st.set_border_width_all(1)
		c_st.set_corner_radius_all(4)
		c_st.content_margin_left = 3.0
		c_st.content_margin_right = 3.0
		c_st.content_margin_top = 0.0
		c_st.content_margin_bottom = 0.0
		var c_hov := c_st.duplicate() as StyleBoxFlat
		c_hov.bg_color = Color("#4a1824", 0.96)
		cancel_btn.add_theme_stylebox_override("normal", c_st)
		cancel_btn.add_theme_stylebox_override("hover", c_hov)
		cancel_btn.add_theme_stylebox_override("pressed", c_st)
		cancel_btn.pressed.connect(func() -> void:
			queue_row_unhovered.emit()
			queue_row_cancel_requested.emit(act_id)
		)
		top.add_child(cancel_btn)
	var title := Label.new()
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color("#e2e8f0") if not is_anon else Color("#cbd5e1"))
	title.text = str(item.get("label", tr("匿名行动")))
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rows.add_child(title)
	var detail_text := str(item.get("detail", "")).strip_edges()
	if not detail_text.is_empty():
		var det := Label.new()
		det.add_theme_font_size_override("font_size", 10)
		det.add_theme_color_override("font_color", Color("#94a3b8"))
		det.text = detail_text
		det.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		rows.add_child(det)
	# Tooltip strictly neutral for anonymous items!
	panel.tooltip_text = (
		tr("#%d · 匿名行动\n归属与牌面在公开前保持隐藏。") % order_num
		if is_anon
		else "%s · %s\n%s" % [ord_lbl.text, title.text, detail_text]
	)
	var dist_idx := int(item.get("district_index", -1))
	if not is_anon and dist_idx >= 0:
		panel.set_meta("queue_district_index", dist_idx)
		var hover_badge := "%s · %s (%s)" % [ord_lbl.text, title.text, detail_text] if not detail_text.is_empty() else "%s · %s" % [ord_lbl.text, title.text]
		var hover_style := style.duplicate() as StyleBoxFlat
		hover_style.border_color = Color("#38bdf8", 0.98)
		hover_style.bg_color = bg_col.lightened(0.08)
		panel.mouse_entered.connect(func() -> void:
			panel.add_theme_stylebox_override("panel", hover_style)
			queue_row_hovered.emit(dist_idx, hover_badge)
		)
		panel.mouse_exited.connect(func() -> void:
			panel.add_theme_stylebox_override("panel", style)
			queue_row_unhovered.emit()
		)
	return panel


func debug_snapshot() -> Dictionary:
	return {
		"visible": visible,
		"collapsed": _collapsed,
		"combat_flank_busy": _combat_flank_busy,
		"saved_scroll_vertical": _saved_scroll_vertical,
		"current_scroll_vertical": _scroll.scroll_vertical if is_instance_valid(_scroll) else 0,
		"queued_count": _entries.size(),
		"executing_count": _executing_count,
		"queue_head_label": _queue_head_label,
		"anonymous_row_count": _anonymous_row_count,
		"anonymous_leak_count": _anonymous_leak_count,
		"summary_text": _summary_label.text if is_instance_valid(_summary_label) else "",
		"global_rect": get_global_rect(),
	}
