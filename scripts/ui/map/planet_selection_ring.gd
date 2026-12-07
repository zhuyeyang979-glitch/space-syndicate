@tool
extends Control
class_name SpaceSyndicatePlanetSelectionRing

const RING_SIZE := Vector2(44.0, 44.0)

var _region_index := -1
var _accent := Color("#facc15")
var _last_data: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_meta("mcp_sceneized_component", "PlanetSelectionRing")
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and not _last_data.is_empty():
		_apply_localized_tooltip(_last_data)


func _localized_name(raw_name: String) -> String:
	if raw_name.begins_with("区域 "):
		return tr("区域 %s", &"public_action_feed") % raw_name.trim_prefix("区域 ")
	return tr(raw_name)


func _localized_detail(raw_detail: String) -> String:
	if raw_detail.begins_with("当前焦点｜"):
		var terrain := raw_detail.trim_prefix("当前焦点｜")
		return tr("当前焦点｜%s", &"table_region") % tr(terrain, &"table_region")
	return tr(raw_detail)


func _apply_localized_tooltip(data: Dictionary) -> void:
	tooltip_text = "%s\n%s" % [
		_localized_name(str(data.get("name", "Selected region"))),
		_localized_detail(str(data.get("detail", "active focus"))),
	]


func configure(data: Dictionary) -> void:
	_last_data = data.duplicate(true)
	_region_index = int(data.get("index", -1))
	_accent = Color(str(data.get("accent", "#facc15")))
	custom_minimum_size = RING_SIZE
	size = RING_SIZE
	position = _as_vector2(data.get("screen_position", Vector2.ZERO)) - RING_SIZE * 0.5
	name = "PlanetSelectionRing_%02d" % max(0, _region_index)
	_apply_localized_tooltip(data)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var brass := Color("#f5d68a").lerp(_accent, 0.25)
	draw_circle(center, 20.0, Color(brass.r, brass.g, brass.b, 0.12))
	draw_arc(center, 19.0, 0.0, TAU, 64, Color(brass, 0.94), 2.4, true)
	draw_arc(center, 13.5, 0.0, TAU, 48, Color(brass, 0.42), 1.1, true)
	for idx in range(4):
		var ang := float(idx) * PI * 0.5
		var dir := Vector2(cos(ang), sin(ang))
		draw_line(center + dir * 15.0, center + dir * 22.0, Color("#fff3cf", 0.94), 2.0, true)
	draw_circle(center, 3.2, Color("#fff5d6", 0.96))


func debug_snapshot() -> Dictionary:
	return {
		"index": _region_index,
		"kind": "selection",
		"visible": visible,
		"text_panel_count": 0,
	}


func _as_vector2(value: Variant) -> Vector2:
	if value is Vector2:
		return value as Vector2
	if value is Array and (value as Array).size() >= 2:
		return Vector2(float((value as Array)[0]), float((value as Array)[1]))
	if value is Dictionary:
		var dict := value as Dictionary
		return Vector2(float(dict.get("x", 0.0)), float(dict.get("y", 0.0)))
	return Vector2.ZERO