@tool
extends PanelContainer
class_name SpaceSyndicatePlanetDistrictNode

signal district_pressed(index: int)
signal district_double_pressed(index: int)

@onready var name_label: Label = %DistrictNameLabel
@onready var meta_label: Label = %DistrictMetaLabel
@onready var product_label: Label = %DistrictProductLabel
@onready var state_label: Label = %DistrictStateLabel

var _region_index := -1
var _compact_mode := false
var _last_data: Dictionary = {}


func _ready() -> void:
	# The sceneized label owns the district click. Its presentation-only rows must
	# not consume the event before it reaches this control.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_descendant_mouse_filter_ignore(self)
	gui_input.connect(_on_gui_input)
	set_meta("mcp_sceneized_component", "PlanetDistrictNode")


func _set_descendant_mouse_filter_ignore(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_set_descendant_mouse_filter_ignore(child)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and not _last_data.is_empty():
		configure(_last_data)


func _localized_district_name(raw_name: String) -> String:
	if raw_name.is_empty() or raw_name == "未命名区域":
		return tr("未命名区域", &"table_region")
	if raw_name.begins_with("区域 "):
		return tr("区域 %s", &"public_action_feed") % raw_name.trim_prefix("区域 ")
	return tr(raw_name)


func configure(data: Dictionary) -> void:
	_last_data = data.duplicate(true)
	_region_index = int(data.get("index", -1))
	var is_selected := bool(data.get("selected", false))
	var is_legal_target := bool(data.get("legal_target", true))
	var is_sunlit := bool(data.get("sunlit", false))
	var integrity_status := str(data.get("region_integrity_status", "legacy"))
	var terrain := tr(_terrain_label(str(data.get("terrain", "地表区"))), &"table_region")
	var product_text := _product_caption(data)
	_compact_mode = bool(data.get("compact", false)) and not is_selected
	var show_plate := is_selected
	modulate = Color.WHITE if is_legal_target else Color(0.62, 0.67, 0.74, 0.58)
	var target_size := Vector2(24, 24) if not show_plate else Vector2(174, 58)
	name = "PlanetDistrictNode_%02d" % max(0, _region_index)
	if name_label != null:
		name_label.text = str(data.get("name", "未命名区域"))
		name_label.add_theme_font_size_override("font_size", 12)
		name_label.add_theme_color_override("font_color", Color("#f7f1e3"))
		name_label.visible = show_plate
	if integrity_status == "legacy":
		_configure_legacy_text(data, is_selected, is_sunlit, terrain, product_text)
	else:
		_configure_region_integrity_text(
			data,
			integrity_status,
			is_selected,
			terrain,
			product_text
		)
	if meta_label != null:
		meta_label.visible = show_plate
		meta_label.add_theme_color_override("font_color", Color("#cbd5e1"))
	if product_label != null:
		product_label.text = product_text
		product_label.visible = show_plate
		product_label.add_theme_color_override("font_color", Color("#e5b55a"))
	if state_label != null:
		state_label.visible = show_plate
		state_label.add_theme_color_override("font_color", Color("#93e5c7"))
	_refresh_style(Color(str(data.get("accent", "#e5b55a"))), is_selected, not show_plate)
	if is_selected and product_label != null and not product_text.is_empty():
		var face := product_label.get_theme_font("font")
		var font_size := product_label.get_theme_font_size("font_size")
		var caption_width := face.get_string_size(product_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var panel_width := get_theme_stylebox("panel").get_minimum_size().x
		target_size.x = clampf(ceilf(caption_width + panel_width + 2.0), target_size.x, 220.0)
	custom_minimum_size = target_size
	# Hidden rows stop contributing to the container minimum only after their
	# visibility changes, so apply the compact rect after updating all children.
	update_minimum_size()
	reset_size()
	size = target_size
	position = _as_vector2(data.get("screen_position", Vector2.ZERO)) - size * 0.5


func _product_caption(data: Dictionary) -> String:
	var text := _joined_strings(data.get("products", []))
	if text in ["日照", "暗面"]:
		return tr(text, &"table_region")
	var fields := text.split("｜", true, 1)
	if fields.size() != 2 or fields[0] not in ["日照", "暗面"]:
		return text
	var light := tr(fields[0], &"table_region")
	if fields[1] == "待同步":
		return tr("%s｜待同步", &"table_region") % light
	if fields[1].begins_with("实际 ×"):
		var amount := fields[1].trim_prefix("实际 ×")
		if amount.is_valid_float():
			var multiplier := amount.to_float()
			if is_finite(multiplier) and multiplier >= 0.0 and amount == "%.2f" % multiplier:
				return tr("%s｜实际 ×%.2f", &"table_region") % [light, multiplier]
	return text


func _configure_legacy_text(
	data: Dictionary,
	is_selected: bool,
	is_sunlit: bool,
	terrain: String,
	product_text: String
) -> void:
	var hp := int(data.get("hp", 0))
	var panic := int(data.get("panic", 0))
	if meta_label != null:
		meta_label.text = tr("%s｜共享生命 %d｜警戒 %d%%", &"table_region") % [terrain, hp, panic]
	if state_label != null:
		state_label.text = (
			tr("当前选区", &"table_region") if is_selected
			else (tr("日照 ×2.0", &"table_region") if is_sunlit else tr("暗面 ×1.0", &"table_region"))
		)
	tooltip_text = tr("%s｜%s｜共享生命 %d｜警戒 %d%%｜产出 %s", &"table_region") % [
		_localized_district_name(str(data.get("name", "未命名区域"))),
		terrain,
		hp,
		panic,
		product_text,
	]


func _configure_region_integrity_text(
	data: Dictionary,
	integrity_status: String,
	is_selected: bool,
	terrain: String,
	product_text: String
) -> void:
	var prefix := tr("已选 · ", &"table_region") if is_selected else ""
	var district_name := _localized_district_name(str(data.get("name", "未命名区域")))
	if integrity_status == "known":
		var current_hp := int(data.get("hp", 0))
		var max_hp := int(data.get("max_hp", 0))
		var integrity_bp := clampi(
			int(data.get("region_integrity_basis_points", 0)),
			0,
			10000
		)
		var integrity_percent := int(round(float(integrity_bp) / 100.0))
		var efficiency := float(data.get("facility_efficiency_multiplier", 0.0))
		if meta_label != null:
			meta_label.text = tr("%s｜区域生命 %d/%d", &"table_region") % [terrain, current_hp, max_hp]
		if state_label != null:
			state_label.text = "%s%s %d%%" % [
				prefix,
				_integrity_bar(integrity_bp),
				integrity_percent,
			]
		tooltip_text = tr("%s｜%s｜区域生命 %d/%d｜%s %d%%｜实际效率 ×%.2f｜产出 %s", &"table_region") % [
			district_name,
			terrain,
			current_hp,
			max_hp,
			_integrity_bar(integrity_bp),
			integrity_percent,
			efficiency,
			product_text,
		]
		return
	if meta_label != null:
		meta_label.text = terrain
	if integrity_status == "empty":
		if state_label != null:
			state_label.text = tr("尚无设施", &"table_region")
		tooltip_text = tr("%s｜%s｜尚无设施｜产出 %s", &"table_region") % [
			district_name,
			terrain,
			product_text,
		]
		return
	if state_label != null:
		state_label.text = prefix + tr("区域生命待同步", &"table_region")
	tooltip_text = tr("%s｜%s｜区域生命待同步｜产出 %s", &"table_region") % [
		district_name,
		terrain,
		product_text,
	]


func _integrity_bar(integrity_bp: int) -> String:
	var filled := clampi(
		int(round(float(integrity_bp) * 5.0 / 10000.0)),
		0,
		5
	)
	return "■".repeat(filled) + "□".repeat(5 - filled)

func update_projection(
	screen_position: Variant,
	compact_mode: bool
) -> bool:
	if compact_mode != _compact_mode:
		return false
	var target_size := size
	if target_size.x <= 0.0 or target_size.y <= 0.0:
		target_size = custom_minimum_size
	position = _as_vector2(screen_position) - target_size * 0.5
	return true


func _terrain_label(terrain_id: String) -> String:
	return str({
		"land": "陆地",
		"ocean": "海洋",
		"sea": "海洋",
		"coast": "海岸",
		"city": "城区",
	}.get(terrain_id.to_lower(), terrain_id))


func debug_snapshot() -> Dictionary:
	return {
		"index": _region_index,
		"name": name_label.text if name_label != null else "",
		"kind": "district",
		"compact": _compact_mode,
	}


func _refresh_style(accent: Color, is_selected: bool, hidden_plate: bool) -> void:
	if hidden_plate:
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		return
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0a1526", 0.90)
	style.border_color = Color("#f5d68a") if is_selected else accent.lightened(0.18)
	style.set_border_width_all(2 if is_selected else 1)
	style.set_corner_radius_all(7)
	style.shadow_color = Color(0.0, 0.02, 0.06, 0.56)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0.0, 3.0)
	style.content_margin_left = 9
	style.content_margin_right = 9
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	add_theme_stylebox_override("panel", style)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			if mouse_event.double_click:
				district_double_pressed.emit(_region_index)
			else:
				district_pressed.emit(_region_index)
			accept_event()


func _as_vector2(value: Variant) -> Vector2:
	if value is Vector2:
		return value as Vector2
	if value is Array and (value as Array).size() >= 2:
		return Vector2(float((value as Array)[0]), float((value as Array)[1]))
	if value is Dictionary:
		var dict := value as Dictionary
		return Vector2(float(dict.get("x", 0.0)), float(dict.get("y", 0.0)))
	return Vector2.ZERO


func _joined_strings(value: Variant) -> String:
	var result := PackedStringArray()
	if value is Array:
		for item in value:
			result.append(str(item))
	return " / ".join(result)
