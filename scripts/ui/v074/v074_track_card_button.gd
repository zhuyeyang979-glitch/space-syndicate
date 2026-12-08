extends "res://scripts/ui/v073/v073_sample_card_button.gd"
class_name V074TrackCardButton

const TRACK_HOVER_SCALE := Vector2(1.025, 1.025)
const TabletopCardArtwork := preload("res://scripts/ui/v076/v076_tabletop_card_artwork.gd")

var _track_hover_tween: Tween
var _focus_ring := Node2D.new()
var _pressed_offer := ""
var _pressed_slot := -1
var _acquisition_publication_pending := false
var _acquisition_phase_rejection := ""
var _has_supply_details := false
var _base_supply_tooltip := ""
var _supply_rail_badge := false
var _configured_badge := ""
var _normal_supply_title_size := 11
var _base_badge := ""
var _base_claimability_label := ""


func _init() -> void:
	super._init()
	_normal_supply_title_size = _title.get_theme_font_size(&"font_size")
	_title.resized.connect(_fit_visible_supply_title)
	custom_minimum_size = Vector2(96.0, 106.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_focus_ring.name = "TrackFocusRing"
	_focus_ring.hide()
	add_child(_focus_ring, false, Node.INTERNAL_MODE_BACK)
	_focus_ring.draw.connect(_draw_focus_ring)
	focus_entered.connect(_focus_ring.show)
	focus_exited.connect(_focus_ring.hide)
	resized.connect(_focus_ring.queue_redraw)


func _draw_focus_ring() -> void:
	var ring := Rect2(Vector2.ZERO, size).grow(-5.0)
	_focus_ring.draw_rect(ring, Color("#101827"), false, 4.0)
	_focus_ring.draw_rect(ring, Color("#f8fafc"), false, 2.0)


func configure(
	payload: Dictionary,
	title_text: String,
	meta_text: String,
	art_texture: Texture2D,
	accent_color: Color,
	badge_text: String = ""
) -> void:
	if _supply_rail_badge:
		_title.add_theme_font_size_override(&"font_size", _normal_supply_title_size)
	_supply_rail_badge = false
	_configure_supply_display(payload, title_text, meta_text, art_texture, accent_color, badge_text)


func configure_supply(payload: Dictionary, title_text: String, art_texture: Texture2D, accent_color: Color) -> void:
	_supply_rail_badge = true
	_configure_supply_display(payload, title_text, "", art_texture, accent_color, "")


func _configure_supply_display(payload: Dictionary, title_text: String, meta_text: String, art_texture: Texture2D, accent_color: Color, badge_text: String) -> void:
	_configured_badge = badge_text
	_acquisition_publication_pending = false
	var resolved_art := art_texture
	if str(payload.get("card_kind", "normal_card")) != "commodity_card":
		var def_id := str(payload.get("card_definition_id", payload.get("definition_id", "")))
		var ctype := str(payload.get("card_type", ""))
		var tabletop_tex := TabletopCardArtwork.texture_for_definition(def_id, ctype)
		if tabletop_tex != null:
			resolved_art = tabletop_tex
	super.configure(
		payload,
		title_text,
		meta_text,
		resolved_art,
		accent_color,
		badge_text
	)
	refresh_supply_copy(title_text)


func refresh_supply_copy(title_text: String) -> void:
	var kind := str(_payload.get("card_kind", "normal_card"))
	var claimable := bool(_payload.get("claimable", false))
	var quoted_value: Variant = _payload.get("normal_card_cash_quote")
	var quote: Dictionary = quoted_value if quoted_value is Dictionary else {}
	var known: bool = (
		kind == "normal_card" and quote.get("schema_version") == "v076.normal_card_cash_quote.v1"
		and quote.get("cash_price") is int and quote["cash_price"] >= 0
		and quote.get("acquisition_route", "personal_discard") == "personal_discard"
	)
	var affordability_known := known and quote.get("credits_affordable") is bool
	var affordable := affordability_known and bool(quote["credits_affordable"])
	var reason := str(_payload.get("public_claim_disabled_reason", "track_item_not_claimable"))
	var lines := PackedStringArray()
	_title.text = title_text
	_fit_visible_supply_title()
	_badge.visible = _supply_rail_badge or not _configured_badge.is_empty()
	if kind == "commodity_card":
		_meta.text = tr("免费 · 商品库存") if claimable else tr("等待交接")
		_base_badge = tr("商品 · 可取得") if claimable else tr("商品 · 等待交接")
		_base_claimability_label = "可取得" if claimable else "交接后解锁"
		_badge.add_theme_color_override("font_color", Color("#86efac") if claimable else Color("#94a3b8"))
		if claimable:
			lines.append(tr("单击取得并进入商品库存"))
		elif reason in ["commodity_slot_unavailable", "insufficient_assets"]:
			_meta.text = tr("商品库存槽位已满") if reason == "commodity_slot_unavailable" else tr("对应颜色资产不足")
			_base_badge = tr("暂不可取")
			_base_claimability_label = "不可取得"
		else:
			lines.append(tr("共享轨交接后解锁；解锁后可单击取得并进入商品库存。"))
	else:
		_badge.add_theme_color_override("font_color", Color("#f9d56e"))
		_meta.text = tr("购买价待确认") if claimable else tr("当前不可购买")
		var status_source := "待报价" if claimable else "等待"
		_base_claimability_label = "可取得" if claimable and (not known or affordable) else "不可取得"
		if known:
			var price := int(quote.get("cash_price", 0))
			_meta.text = tr("现金 %d · 弃牌堆") % price
			if quote.get("credits_remaining") is int and quote["credits_remaining"] >= 0:
				lines.append(tr("购买费用：现金 %d（余款 %d）。") % [price, quote["credits_remaining"]])
			else:
				lines.append(tr("购买费用：现金 %d。") % price)
			if claimable:
				status_source = "待确认"
			lines.append(tr("先进入弃牌堆，之后洗牌抽回；打出资产费另计。"))
			if claimable and affordable:
				status_source = "可取得"
				lines.append(tr("单击购买。满手也可买入，不占当前手牌。"))
			elif claimable and affordability_known:
				status_source = "余额不足"
				_meta.text = tr("现金 %d · 现金不足") % price
				var disabled_copy := str(quote.get("disabled_text", "")).strip_edges()
				lines.append(tr(disabled_copy) if not disabled_copy.is_empty() else tr("现金不足"))
		else:
			lines.append(tr("购买价格未提供，请查看当前行动详情。"))
		var projected_level: Variant = _payload.get("level")
		if projected_level is int and projected_level > 0:
			_base_badge = tr("普通 L%d · %s") % [projected_level, tr(status_source)]
		else:
			_base_badge = tr("普通 · %s") % tr(status_source)
		if not _supply_rail_badge:
			_base_badge = _configured_badge
	if not claimable:
		var reason_text := str({
			"track_item_not_claimable": "等待共享轨滚动或合法报价",
			"insufficient_assets": "对应颜色资产不足",
			"commodity_slot_unavailable": "商品库存槽位已满",
			"track_replacement_locked_until_next_scroll": "等待交接",
		}.get(reason, "等待合法窗口"))
		lines.append(tr("当前不可取得 · %s") % tr(reason_text))
	set_meta("claimability_state", str(_payload.get("claimability_state", "")))
	_base_supply_tooltip = "%s\n%s\n%s" % [_title.text, _meta.text, "\n".join(lines)]
	tooltip_text = _base_supply_tooltip + _supply_detail_hint()
	_refresh_acquisition_affordance()


func _fit_visible_supply_title() -> void:
	# The vertical supply layout wraps names at its own font size. Re-fitting
	# those labels at handoff would collapse rows after the last tween frame.
	if not _supply_rail_badge or _title.size.x <= 0.0 or _title.autowrap_mode != TextServer.AUTOWRAP_OFF:
		return
	var available := floorf(_title.size.x - _title.get_theme_stylebox(&"normal").get_minimum_size().x)
	if available <= 0.0:
		return
	var font := _title.get_theme_font(&"font")
	var font_size := _normal_supply_title_size
	var minimum_size := mini(font_size, 9)
	while font_size > minimum_size and ceilf(font.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x) > available:
		font_size -= 1
	if _title.get_theme_font_size(&"font_size") != font_size:
		_title.add_theme_font_size_override(&"font_size", font_size)


func set_supply_details_available(enabled: bool) -> void:
	_has_supply_details = enabled
	tooltip_text = _base_supply_tooltip + _supply_detail_hint()


func _supply_detail_hint() -> String:
	return "\n" + tr("右键或按 Shift+F10 查看详情", &"supply_inspection") if _has_supply_details else ""


func _get_drag_data(at_position: Vector2) -> Variant:
	_pressed_offer = ""
	return super._get_drag_data(at_position)


func _gui_input(event: InputEvent) -> void:
	if _supply_rail_badge and event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			var offer := str(_payload.get("instance_id", ""))
			var slot := int(_payload.get("local_slot_index", -1))
			if mouse.pressed:
				_pressed_offer = offer
				_pressed_slot = slot
			else:
				var same_offer := not offer.is_empty() and offer == _pressed_offer and slot == _pressed_slot
				_pressed_offer = ""
				if same_offer and Rect2(Vector2.ZERO, size).has_point(mouse.position):
					activated.emit(payload())
			return
	if event is InputEventKey and has_focus() and event.is_action_pressed(&"ui_accept", false, true):
		accept_event()
		activated.emit(payload())
		return
	super._gui_input(event)


func set_acquisition_publication_pending(pending: bool) -> void:
	var blocked := pending and bool(_payload.get("claimable", false))
	if blocked == _acquisition_publication_pending:
		return
	_acquisition_publication_pending = blocked
	_refresh_acquisition_affordance()


func set_acquisition_phase_rejection(message: String) -> void:
	if _acquisition_phase_rejection == message:
		return
	_acquisition_phase_rejection = message
	_refresh_acquisition_affordance()


func _refresh_acquisition_affordance() -> void:
	var label := ""
	if not _acquisition_phase_rejection.is_empty():
		label = "暂不可取"
	elif _acquisition_publication_pending:
		label = "同步中"
	var blocked := not label.is_empty()
	_badge.text = tr(label) if blocked else _base_badge
	set_meta("human_claimability_label", label if blocked else _base_claimability_label)
	mouse_default_cursor_shape = Control.CURSOR_ARROW if blocked else Control.CURSOR_POINTING_HAND


func _get_tooltip(_position: Vector2) -> String:
	var rejection := _acquisition_phase_rejection
	if rejection.is_empty() and _acquisition_publication_pending:
		rejection = "正在同步已结算行动，请稍候再取得。"
	if rejection.is_empty():
		return tooltip_text
	return "%s\n%s\n%s%s" % [_title.text, _meta.text, tr(rejection), _supply_detail_hint()]


func _animate_scale(target: Vector2) -> void:
	if _track_hover_tween != null and _track_hover_tween.is_valid():
		_track_hover_tween.kill()
	# Supply cards fill the scroll clip. Scaling one moves its hit bounds
	# outside that clip between mouse press and release.
	if _supply_rail_badge:
		scale = Vector2.ONE
		return
	var resolved := (
		Vector2.ONE
		if target == Vector2.ONE
		else TRACK_HOVER_SCALE
	)
	_track_hover_tween = create_tween()
	_track_hover_tween.set_trans(Tween.TRANS_QUAD)
	_track_hover_tween.set_ease(Tween.EASE_OUT)
	_track_hover_tween.tween_property(self, "scale", resolved, 0.1)
