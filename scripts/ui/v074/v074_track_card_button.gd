extends "res://scripts/ui/v073/v073_sample_card_button.gd"
class_name V074TrackCardButton

const TRACK_HOVER_SCALE := Vector2(1.025, 1.025)

var _track_hover_tween: Tween
var _focus_ring := Node2D.new()
var _acquisition_publication_pending := false
var _acquisition_phase_rejection := ""
var _base_badge := ""
var _base_claimability_label := ""


func _init() -> void:
	super._init()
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
	_acquisition_publication_pending = false
	super.configure(
		payload,
		title_text,
		meta_text,
		art_texture,
		accent_color,
		badge_text
	)
	var kind := str(payload.get("card_kind", "normal_card"))
	var claimable := bool(payload.get("claimable", false))
	var claimability_state := str(payload.get("claimability_state", ""))
	var cash_quote := payload.get("normal_card_cash_quote", {}) as Dictionary
	var price_known := (
		kind == "normal_card"
		and str(cash_quote.get("schema_version", "")) == "v076.normal_card_cash_quote.v1"
	)
	var cash_affordable := bool(cash_quote.get("credits_affordable", false)) if price_known else true
	var affordance := (
		"单击购买；满手也可取得并进入弃牌堆"
		if kind == "normal_card"
		else "单击取得并进入商品库存"
	)
	# Claimability is a player-facing decision, not a tooltip-only diagnostic.
	# Keep the owner/segment identity private while making the legal opportunity
	# legible on the card face itself.
	if kind == "commodity_card":
		_meta.text = (
			"免费 · 商品库存"
			if claimable
			else "等待交接"
		)
		_badge.text = "COMMODITY · 可取得" if claimable else "COMMODITY · 等待交接"
		_badge.add_theme_color_override(
			"font_color",
			Color("#86efac") if claimable else Color("#94a3b8")
		)
		set_meta("human_claimability_label", "可取得" if claimable else "交接后解锁")
		set_meta("claimability_state", claimability_state)
		if not claimable:
			affordance += "\n共享轨交接后解锁；解锁后可单击取得并进入商品库存。"
	else:
		_meta.text = "购买价待确认" if claimable else "当前不可购买"
		affordance += "\n购买价格未提供，请查看当前行动详情。"
		if price_known:
			var price := int(cash_quote.get("cash_price", 0))
			_meta.text = "现金 %d · 弃牌堆" % price
			affordance = (
				"购买费用：现金 %d（余款 %d）。\n先进入弃牌堆，之后洗牌抽回；打出资产费另计。"
				% [price, int(cash_quote.get("credits_remaining", 0))]
			)
			if claimable and cash_affordable:
				affordance += "\n单击购买。满手也可买入，不占当前手牌。"
			elif claimable:
				_meta.text = "现金 %d · 现金不足" % price
				affordance += "\n%s" % str(cash_quote.get("disabled_text", "现金不足"))
		set_meta("human_claimability_label", "可取得" if claimable and cash_affordable else "不可取得")
		set_meta("claimability_state", claimability_state)
	if not claimable:
		var reason_code := str(payload.get(
			"public_claim_disabled_reason",
			"track_item_not_claimable"
		))
		var reason_text := {
			"track_item_not_claimable": "等待共享轨滚动或合法报价",
			"insufficient_assets": "对应颜色资产不足",
			"commodity_slot_unavailable": "商品库存槽位已满",
		}.get(reason_code, "等待合法窗口") as String
		affordance += "\n当前不可取得 · %s" % reason_text
	tooltip_text = "%s\n%s\n%s" % [title_text, _meta.text, affordance]
	_base_badge = _badge.text
	_base_claimability_label = str(get_meta("human_claimability_label", ""))
	_refresh_acquisition_affordance()


func _gui_input(event: InputEvent) -> void:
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
	var kind := "COMMODITY" if _payload.get("card_kind") == "commodity_card" else "NORMAL"
	_badge.text = "%s · %s" % [kind, label] if blocked else _base_badge
	set_meta("human_claimability_label", label if blocked else _base_claimability_label)
	mouse_default_cursor_shape = Control.CURSOR_ARROW if blocked else Control.CURSOR_POINTING_HAND


func _get_tooltip(_position: Vector2) -> String:
	var rejection := _acquisition_phase_rejection
	if rejection.is_empty() and _acquisition_publication_pending:
		rejection = "正在同步已结算行动，请稍候再取得。"
	if rejection.is_empty():
		return tooltip_text
	var detail_hint := "\n右键查看完整详情" if tooltip_text.ends_with("\n右键查看完整详情") else ""
	return "%s\n%s\n%s%s" % [_title.text, _meta.text, rejection, detail_hint]


func _animate_scale(target: Vector2) -> void:
	if _track_hover_tween != null and _track_hover_tween.is_valid():
		_track_hover_tween.kill()
	var resolved := (
		Vector2.ONE
		if target == Vector2.ONE
		else TRACK_HOVER_SCALE
	)
	_track_hover_tween = create_tween()
	_track_hover_tween.set_trans(Tween.TRANS_QUAD)
	_track_hover_tween.set_ease(Tween.EASE_OUT)
	_track_hover_tween.tween_property(self, "scale", resolved, 0.1)
