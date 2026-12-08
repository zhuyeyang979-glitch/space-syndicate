extends MarginContainer
class_name SpaceSyndicateFullscreenDragCardSlot
## Thin presentation-only wrapper enabling direct Drag-to-Planet right from the
## Fullscreen Operations Dock hand strip (preserving click-to-select & hover tooltips).

signal drag_started(card_payload: Dictionary)

var _payload: Dictionary = {}
var _card_title := ""
var _accent := Color("#f5cd61")
var _disabled := false


func configure_drag(payload: Dictionary, card_title: String, accent: Color, disabled: bool) -> void:
	_payload = payload.duplicate(true)
	_card_title = card_title
	_accent = accent
	_disabled = disabled
	mouse_filter = Control.MOUSE_FILTER_PASS


func _get_drag_data(_at_position: Vector2) -> Variant:
	if _disabled or _payload.is_empty():
		return null
	var preview := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#0b182c", 0.94)
	st.border_color = _accent.lightened(0.18)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = 10.0
	st.content_margin_right = 10.0
	st.content_margin_top = 5.0
	st.content_margin_bottom = 5.0
	preview.add_theme_stylebox_override("panel", st)
	var lbl := Label.new()
	lbl.text = _card_title if not _card_title.is_empty() else tr("拖动放牌")
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color("#fef3c7"))
	preview.add_child(lbl)
	set_drag_preview(preview)
	drag_started.emit(_payload.duplicate(true))
	return {
		"drag_type": "v073_card",
		"payload": _payload.duplicate(true),
	}
