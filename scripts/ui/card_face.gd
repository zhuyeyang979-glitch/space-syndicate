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


func _make_custom_tooltip(for_text: String) -> Object:
	var host := get_parent()
	if not is_instance_valid(host) or not host.has_method("payload"):
		return null
	var payload: Dictionary = host.call("payload")
	if payload.get("projection_role") != "private_hand_card" or payload.get("authority_zone") != "general_hand":
		return null
	var definition := str(payload.get("definition_id", ""))
	if not (definition.begins_with("starter.facility.factory.") or definition.begins_with("starter.facility.market.")):
		return null
	var available := maxf(1.0, get_viewport().get_visible_rect().size.x - 48.0)
	var font := get_theme_font(&"font", &"TooltipLabel")
	var size_px := get_theme_font_size(&"font_size", &"TooltipLabel")
	var longest := 0.0
	for line: String in for_text.split("\n"):
		longest = maxf(longest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x)
	if longest <= minf(760.0, available):
		return null
	var label := Label.new()
	label.theme_type_variation = &"TooltipLabel"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#101824")
	label.add_theme_stylebox_override(&"normal", background)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = minf(760.0, available)
	label.text = for_text
	return label


func _card_face_visual_contract() -> String:
	var presentation := str(get_meta("card_presentation_spec", presentation_mode)).strip_edges()
	if presentation == "":
		presentation = presentation_mode
	return "CardFace:%s:%s:%s" % [presentation, card_kind if card_kind != "" else "card", card_stats if card_stats != "" else "rank"]
