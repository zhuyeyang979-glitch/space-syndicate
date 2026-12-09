extends PanelContainer
class_name SpaceSyndicateProductCodexMarketBadge

const GOODS_ART := preload("res://resources/presentation/alpha01_card_illustration_catalog.tres")
const EN_TO_ZH_COMMODITY := {
	"Blue Tide Algae": "蓝潮藻",
	"Deep-Sea Fungal Mat": "深海菌毯",
	"Dream Fragrance": "梦境香氛",
	"Gravity Ceramic": "重力陶瓷",
	"Living Chip": "活体芯片",
	"Photosynthetic Gel": "光合凝胶",
	"Ring Crystal Battery": "环晶电池",
	"Solar Scale": "太阳鳞片",
	"Canned Star Whale": "星鲸罐头",
	"Storm Pearl": "风暴珍珠",
	"Titanium Shell Clam": "钛壳贝",
	"Trajectory Ink": "轨迹墨水",
}

@onready var glyph_label: Label = %ProductCodexMarketGlyph
var _icon_center: CenterContainer
var _icon_frame: PanelContainer
var _icon_rect: TextureRect
@onready var name_label: Label = %ProductCodexMarketBadgeName
@onready var profile_label: Label = %ProductCodexMarketProfileLine
@onready var terrain_label: Label = %ProductCodexMarketTerrainLine
@onready var price_label: Label = %ProductCodexMarketPriceLine
@onready var meter_label: Label = %ProductCodexMarketMeter
@onready var weather_label: Label = %ProductCodexMarketWeatherLine
@onready var use_label: Label = %ProductCodexMarketUseLine


func set_badge(data: Dictionary, fallback_accent: Color = Color("#22c55e"), fallback_secondary: Color = Color("#f8fafc")) -> void:
	var accent := _dictionary_color(data, "accent", fallback_accent)
	var secondary := _dictionary_color(data, "secondary", fallback_secondary)
	var selected := bool(data.get("selected", false))
	custom_minimum_size = Vector2(210, 206)
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_theme_stylebox_override("panel", _card_style(secondary if selected else accent, Color("#0b1120").lerp(accent, 0.18), 3 if selected else 2, 8))
	glyph_label.text = str(data.get("glyph", "◇"))
	glyph_label.add_theme_color_override("font_color", secondary)
	var raw_name := str(data.get("name", "Product")).strip_edges()
	name_label.text = raw_name
	_apply_unified_commodity_icon(raw_name, accent)
	profile_label.text = str(data.get("profile", "Product | trade line"))
	terrain_label.text = str(data.get("terrain", "Terrain: Any"))
	price_label.text = str(data.get("price", "$0 | base $0 | stable"))
	meter_label.text = str(data.get("meter", "Supply 0 Demand 0 Risk 0 Vol 0"))
	var weather_text := str(data.get("weather", "No weather pressure"))
	weather_label.text = _short_text(weather_text, 76)
	weather_label.tooltip_text = weather_text
	var use_text := str(data.get("use", "Read supply, contracts, storage, and monster preference."))
	use_label.text = _short_text(use_text, 72)
	use_label.tooltip_text = use_text


func _resolve_commodity_icon(raw_name: String) -> Texture2D:
	if GOODS_ART == null:
		return null
	var direct := GOODS_ART.commodity_icon_for_id(raw_name)
	if direct != null:
		return direct
	var mapped := str(EN_TO_ZH_COMMODITY.get(raw_name, ""))
	if not mapped.is_empty():
		return GOODS_ART.commodity_icon_for_id(mapped)
	for zh_key in GOODS_ART.active_commodity_ids:
		if raw_name.contains(zh_key):
			return GOODS_ART.commodity_icon_for_id(zh_key)
	return null


func _apply_unified_commodity_icon(raw_name: String, accent: Color) -> void:
	var icon := _resolve_commodity_icon(raw_name)
	if icon == null:
		if is_instance_valid(_icon_center):
			_icon_center.visible = false
		glyph_label.visible = true
		return
	if not is_instance_valid(_icon_center):
		var parent_stack := glyph_label.get_parent()
		if not is_instance_valid(parent_stack):
			return
		_icon_center = CenterContainer.new()
		_icon_center.name = "ProductCodexIconCenter"
		_icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon_frame = PanelContainer.new()
		_icon_frame.name = "ProductCodexIconFrame"
		_icon_frame.custom_minimum_size = Vector2(56.0, 56.0)
		_icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon_center.add_child(_icon_frame)
		var pad := MarginContainer.new()
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_theme_constant_override("margin_left", 6)
		pad.add_theme_constant_override("margin_right", 6)
		pad.add_theme_constant_override("margin_top", 6)
		pad.add_theme_constant_override("margin_bottom", 6)
		_icon_frame.add_child(pad)
		_icon_rect = TextureRect.new()
		_icon_rect.name = "ProductCodexCommodityIcon"
		_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon_rect.custom_minimum_size = Vector2(42.0, 42.0)
		_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pad.add_child(_icon_rect)
		parent_stack.add_child(_icon_center)
		parent_stack.move_child(_icon_center, glyph_label.get_index())
	var frame_style := _card_style(accent.lightened(0.18), Color("#061122").lerp(accent, 0.14), 2, 12)
	frame_style.shadow_color = Color(accent.r, accent.g, accent.b, 0.25)
	frame_style.shadow_size = 8
	_icon_frame.add_theme_stylebox_override("panel", frame_style)
	_icon_rect.texture = icon
	_icon_center.visible = true
	glyph_label.visible = false


func _card_style(accent: Color, fill: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = accent
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	return style


func _dictionary_color(data: Dictionary, key: String, fallback: Color) -> Color:
	var value: Variant = data.get(key, fallback)
	if value is Color:
		return value as Color
	if value is String:
		var text_value := str(value)
		if text_value.begins_with("#"):
			return Color(text_value)
	return fallback


func _short_text(value: String, limit: int) -> String:
	if limit <= 0 or value.length() <= limit:
		return value
	return value.substr(0, max(0, limit - 1)) + "..."
