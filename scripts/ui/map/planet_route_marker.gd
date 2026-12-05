@tool
extends PanelContainer
class_name SpaceSyndicatePlanetRouteMarker

const GoodsArt := preload("res://resources/presentation/alpha01_card_illustration_catalog.tres")

@onready var product_icon: TextureRect = %ProductIcon
@onready var product_label: Label = %RouteMarkerProductLabel
@onready var status_label: Label = %RouteMarkerStatusLabel
@onready var length_label: Label = %RouteMarkerLengthLabel

var _compact_mode := false
var _diagnostic_product := ""
var _anchor_local := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_meta("mcp_sceneized_component", "PlanetRouteMarker")


func configure(data: Dictionary) -> void:
	_compact_mode = bool(data.get("compact", false))
	name = "PlanetRouteMarker_%s" % str(data.get("product", "route"))
	var product_id := str(data.get("product", "通用商品"))
	var route_count := int(data.get("route_count", 1))
	var has_icon := false
	if product_icon != null:
		var art_key := GoodsArt.presentation_key_for_commodity_id(product_id)
		if art_key.is_empty() and product_id.begins_with("commodity."):
			art_key = GoodsArt.presentation_key_for_card(product_id)
		product_icon.texture = GoodsArt.texture_for_key(art_key)
		has_icon = product_icon.texture != null
		product_icon.visible = has_icon
		product_icon.custom_minimum_size = Vector2.ONE * 18
	var product_name := tr(product_id, "deck_zones")
	var show_group_count := _compact_mode and route_count > 1
	_diagnostic_product = "%s ×%d" % [product_name, route_count] if show_group_count else product_name
	if product_label != null:
		product_label.visible = not has_icon or show_group_count
		if show_group_count:
			product_label.text = ("×%d" % route_count) if has_icon else ("%s ×%d" % [product_name, route_count])
		else:
			product_label.text = product_name
		product_label.add_theme_font_size_override("font_size", 10 if _compact_mode else 12)
	if status_label != null:
		status_label.text = _status_text(data)
		status_label.visible = not _compact_mode
	if length_label != null:
		length_label.text = "路径节点 %d" % int(data.get("point_count", 0))
		length_label.visible = not _compact_mode
	tooltip_text = "%s｜%s｜%s｜%d 条真实流｜代表路径 %d 个节点。" % [
		product_name,
		_status_text(data),
		_transport_text(data),
		route_count,
		int(data.get("point_count", 0)),
	]
	_refresh_style(Color(str(data.get("accent", "#38bdf8"))), bool(data.get("disrupted", false)), _compact_mode)
	var target_size := Vector2(88, 26) if _compact_mode else Vector2(120, 50)
	if _compact_mode and has_icon:
		target_size.x = 44.0 if show_group_count else 28.0
	custom_minimum_size = target_size
	update_minimum_size()
	reset_size()
	size = target_size
	var anchor := _as_vector2(data.get("screen_position", Vector2.ZERO))
	place_caption(anchor, anchor)


func place_caption(anchor: Vector2, center: Vector2) -> void:
	position = center - size * 0.5
	var anchor_local := anchor - position
	if anchor_local != _anchor_local:
		_anchor_local = anchor_local
		queue_redraw()


func _draw() -> void:
	if Rect2(Vector2.ZERO, size).has_point(_anchor_local):
		return
	var edge := _anchor_local.clamp(Vector2.ZERO, size)
	if not edge.is_equal_approx(_anchor_local):
		draw_line(_anchor_local, edge, get_theme_color("font_color", "Label").darkened(0.25), 1.0, true)


func debug_snapshot() -> Dictionary:
	return {
		"kind": "route",
		"route_anchor": position + _anchor_local,
		"leader_visible": not Rect2(Vector2.ZERO, size).has_point(_anchor_local),
		"product": _diagnostic_product,
		"compact": _compact_mode,
	}


func _status_text(data: Dictionary) -> String:
	if bool(data.get("congested", false)):
		return "当前拥堵"
	if bool(data.get("capacity_limited", false)):
		return "容量受限"
	match str(data.get("flow_kind", "market_sale")):
		"warehouse_inbound":
			return "仓库入库"
		"warehouse_outbound":
			return "仓库出库"
		"ambient_consumption":
			return "区域基础消费"
	match str(data.get("strength", "weak")):
		"strong":
			return "当前流量较高"
		"medium":
			return "当前流量中等"
	return "当前流量较低"


func _transport_text(data: Dictionary) -> String:
	if str(data.get("flow_kind", "")) == "ambient_consumption":
		return "相邻陆地直供"
	var value: Variant = data.get("transport_modes", [])
	if not (value is Array):
		return "运输方式未标注"
	var modes: Array[String] = []
	for mode_variant in value:
		var mode := str(mode_variant).strip_edges()
		if not mode.is_empty():
			modes.append(mode)
	return " / ".join(modes) if not modes.is_empty() else "运输方式未标注"


func _refresh_style(accent: Color, disrupted: bool, compact: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#111827", 0.72 if compact else 0.82)
	style.border_color = Color("#f97316") if disrupted else accent
	style.set_border_width_all(1)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 5 if compact else 7
	style.content_margin_right = 5 if compact else 7
	style.content_margin_top = 3 if compact else 5
	style.content_margin_bottom = 3 if compact else 5
	add_theme_stylebox_override("panel", style)


func _as_vector2(value: Variant) -> Vector2:
	if value is Vector2:
		return value as Vector2
	if value is Array and (value as Array).size() >= 2:
		return Vector2(float((value as Array)[0]), float((value as Array)[1]))
	if value is Dictionary:
		var dict := value as Dictionary
		return Vector2(float(dict.get("x", 0.0)), float(dict.get("y", 0.0)))
	return Vector2.ZERO
