extends "res://scripts/CardUI.gd"
class_name SpaceSyndicateCardFace

# Thin UI-scene wrapper around the existing prototype card data adapter.
# Keep rules and settlement logic outside this component.

var card_kind: String = ""
var card_stats: String = ""


func set_card(data: Dictionary) -> void:
	set_card_data(data)


func set_card_data(data: Dictionary) -> void:
	card_kind = str(data.get("card_kind", data.get("kind", ""))).strip_edges()
	card_stats = str(data.get("card_stats", data.get("stats", data.get("rank", "")))).strip_edges()
	set_meta("card_kind", card_kind)
	set_meta("card_stats", card_stats)
	super.set_card_data(data)
	set_meta("card_face_visual_contract", _card_face_visual_contract())


func _get_tooltip(_at_position: Vector2) -> String:
	var host := get_parent()
	if (readable_profile_enabled() or image_first_mode_enabled()) and is_instance_valid(host) and host.has_method("hand_hover_tooltip"):
		return str(host.call("hand_hover_tooltip", tooltip_text))
	return tooltip_text


func _make_custom_tooltip(for_text: String) -> Object:
	if for_text.is_empty():
		return null
	if readable_profile_enabled():
		var hint := Label.new()
		hint.theme_type_variation = &"TooltipLabel"
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var backing := StyleBoxFlat.new()
		backing.bg_color = Color("#101824")
		backing.content_margin_left = 6.0
		backing.content_margin_right = 6.0
		backing.content_margin_top = 3.0
		backing.content_margin_bottom = 3.0
		hint.add_theme_stylebox_override(&"normal", backing)
		hint.text = tr("右键或 Shift+F10 查看卡牌详情", &"player_table")
		return hint
	var host := get_parent()
	if not is_instance_valid(host) or not host.has_method("payload"):
		return null
	var payload: Dictionary = host.call("payload")
	var definition := str(payload.get("definition_id", ""))
	var starter: bool = (
		payload.get("projection_role") == "private_hand_card" and payload.get("authority_zone") == "general_hand"
		and (definition.begins_with("starter.facility.factory.") or definition.begins_with("starter.facility.market."))
	)
	# The generic inventory fallback has no rank. Only an authorized catalog
	# face supplies its own ranked text for the native inventory tooltip.
	var owned_goods: bool = (
		_card_data.get("owned_inventory_face") == true and _card_data.get("rank") in ["I", "II", "III"]
		and payload.get("projection_role") == "private_commodity_card" and payload.get("authority_zone") == "commodity_hand"
		and not str(payload.get("instance_id", "")).is_empty() and payload.get("card_face_mode", "face") == "face"
		and not bool(payload.get("anonymous", false)) and str(payload.get("anonymous_action_id", "")).is_empty()
		and not for_text.is_empty() and for_text == _card_data.get("tooltip")
	)
	if not starter and not owned_goods:
		return null
	var available := maxf(1.0, get_viewport().get_visible_rect().size.x - 48.0)
	var font := get_theme_font(&"font", &"TooltipLabel")
	var size_px := get_theme_font_size(&"font_size", &"TooltipLabel")
	var longest := 0.0
	for line: String in for_text.split("\n"):
		longest = maxf(longest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x)
	var maximum_width := minf(760.0, available)
	if starter and longest <= maximum_width:
		return null
	var label := Label.new()
	label.theme_type_variation = &"TooltipLabel"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#101824")
	label.add_theme_stylebox_override(&"normal", background)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = minf(longest, maximum_width)
	label.text = for_text
	return label


func _card_face_visual_contract() -> String:
	var presentation := str(get_meta("card_presentation_spec", presentation_mode)).strip_edges()
	if presentation == "":
		presentation = presentation_mode
	return "CardFace:%s:%s:%s" % [presentation, card_kind if card_kind != "" else "card", card_stats if card_stats != "" else "rank"]
