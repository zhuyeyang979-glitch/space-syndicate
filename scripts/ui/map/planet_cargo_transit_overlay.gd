extends Control
class_name SpaceSyndicatePlanetCargoTransitOverlay

## Presentation-only live cargo transit & sale confirmation overlay.
## Driven strictly by authoritative real match trade events (public_flow_snapshot &
## viewer's own standard_goods_own_sales). Never fakes trades, never mutates state,
## never blocks input (MOUSE_FILTER_IGNORE), never consumes the 30s clock.

const GoodsArt := preload("res://resources/presentation/alpha01_card_illustration_catalog.tres")

const DISPATCH_SECONDS := 0.45
const TRANSIT_SECONDS := 1.45
const ARRIVAL_SECONDS := 1.15
const TOTAL_SECONDS := DISPATCH_SECONDS + TRANSIT_SECONDS + ARRIVAL_SECONDS
const REDUCED_SECONDS := 2.25
const MAX_CONCURRENT := 6

var _map_view: SpaceSyndicatePlanetMapView
var _reduced_motion := false
var _active: Array[Dictionary] = []
var _played_ids: Dictionary = {}
var _toast_panel: PanelContainer
var _toast_icon: TextureRect
var _toast_label: Label
var _toast_tween: Tween


func _ready() -> void:
	name = "PlanetCargoTransitOverlay"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 28
	_build_settlement_toast()
	_sync_reduced_motion()
	set_process(false)


func bind_map_view(view: SpaceSyndicatePlanetMapView) -> void:
	_map_view = view


func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion = enabled
	queue_redraw()


func _sync_reduced_motion() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://presentation_settings.cfg") == OK:
		_reduced_motion = bool(cfg.get_value("presentation", "reduced_motion", false))


func reset_for_new_run() -> void:
	_active.clear()
	_played_ids.clear()
	if is_instance_valid(_toast_tween) and _toast_tween.is_valid():
		_toast_tween.kill()
	if is_instance_valid(_toast_panel):
		_toast_panel.visible = false
	set_process(false)
	queue_redraw()


func play_real_cargo_event(event: Dictionary) -> bool:
	var event_id := str(event.get("event_id", "")).strip_edges()
	var from_region_id := str(event.get("from_region_id", "")).strip_edges()
	var to_region_id := str(event.get("to_region_id", "")).strip_edges()
	if event_id.is_empty() or from_region_id.is_empty() or to_region_id.is_empty() or from_region_id == to_region_id:
		return false
	if _played_ids.has(event_id):
		return false
	_played_ids[event_id] = true
	var product_id := str(event.get("product_id", event.get("commodity_id", ""))).strip_edges()
	var gross_cents := int(event.get("gross_cents", 0))
	var is_own_sale := bool(event.get("is_own_sale", false))
	var item := {
		"event_id": event_id,
		"from_region_id": from_region_id,
		"to_region_id": to_region_id,
		"product_id": product_id,
		"icon": GoodsArt.commodity_icon_for_id(product_id),
		"gross_cents": gross_cents,
		"is_own_sale": is_own_sale,
		"elapsed": 0.0,
		"duration": REDUCED_SECONDS if _reduced_motion else TOTAL_SECONDS,
		"toast_shown": false,
	}
	_active.append(item)
	while _active.size() > MAX_CONCURRENT:
		_active.pop_front()
	set_process(true)
	queue_redraw()
	return true


func debug_snapshot() -> Dictionary:
	return {
		"active_count": _active.size(),
		"played_count": _played_ids.size(),
		"reduced_motion": _reduced_motion,
		"mouse_filter": mouse_filter,
	}


func _process(delta: float) -> void:
	if _active.is_empty():
		set_process(false)
		return
	var next_active: Array[Dictionary] = []
	for item in _active:
		var elapsed := float(item.get("elapsed", 0.0)) + delta
		var duration := float(item.get("duration", TOTAL_SECONDS))
		item["elapsed"] = elapsed
		var arrival_mark := 0.05 if _reduced_motion else (DISPATCH_SECONDS + TRANSIT_SECONDS)
		if elapsed >= arrival_mark and not bool(item.get("toast_shown", false)):
			item["toast_shown"] = true
			_show_settlement_toast(item)
		if elapsed < duration:
			next_active.append(item)
	_active = next_active
	if _active.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if _active.is_empty() or not is_instance_valid(_map_view):
		return
	var font := get_theme_font("font", "Label")
	for item in _active:
		var endpoints := _project_regions(str(item["from_region_id"]), str(item["to_region_id"]))
		if endpoints.is_empty():
			continue
		var p0: Vector2 = endpoints["from_position"]
		var p1: Vector2 = endpoints["to_position"]
		if p0.distance_to(p1) <= 2.0:
			continue
		var curve := _arc_points(p0, p1)
		var elapsed := float(item["elapsed"])
		var duration := float(item["duration"])
		var icon: Texture2D = item.get("icon", null) as Texture2D
		var gross_cents := int(item.get("gross_cents", 0))
		var is_own := bool(item.get("is_own_sale", false))

		if _reduced_motion:
			var fade := clampf((duration - elapsed) / 0.45, 0.0, 1.0)
			draw_polyline(curve, Color(0.953, 0.812, 0.478, 0.30 * fade), 8.0, true)
			draw_polyline(curve, Color(0.96, 0.84, 0.54, 0.92 * fade), 3.0, true)
			_draw_chevron(curve, 0.52, Color(1.0, 0.96, 0.84, 0.95 * fade))
			draw_arc(p0, 10.0, 0.0, TAU, 24, Color(0.89, 0.56, 0.30, 0.88 * fade), 2.0, true)
			draw_arc(p1, 14.0, 0.0, TAU, 28, Color(0.96, 0.84, 0.54, 0.96 * fade), 2.6, true)
			_draw_shuttle(curve[curve.size() / 2], 1.05, icon, fade)
			_draw_arrival_caption(p1, font, icon, gross_cents, is_own, 0.2, fade)
			continue

		if elapsed < DISPATCH_SECONDS:
			# Beat 1: Out of Factory (Dispatch pulse + lift-off)
			var u := elapsed / DISPATCH_SECONDS
			draw_polyline(curve, Color(0.898, 0.710, 0.353, 0.24 * u), 6.0, true)
			draw_arc(p0, lerpf(6.0, 28.0, u), 0.0, TAU, 36, Color(0.95, 0.68, 0.32, (1.0 - u) * 0.95), 3.0, true)
			draw_arc(p0, lerpf(4.0, 16.0, u), 0.0, TAU, 28, Color(1.0, 0.95, 0.78, (1.0 - u) * 0.82), 1.8, true)
			_draw_shuttle(_sample_curve(curve, u * 0.06), lerpf(0.55, 1.15, u), icon, 1.0)
		elif elapsed < DISPATCH_SECONDS + TRANSIT_SECONDS:
			# Beat 2: Traveling along the nautical trade arc
			var u := (elapsed - DISPATCH_SECONDS) / TRANSIT_SECONDS
			var t := clampf(0.05 + u * 0.91, 0.05, 0.96)
			draw_polyline(curve, Color(0.953, 0.812, 0.478, 0.26), 9.0, true)
			draw_polyline(curve, Color(0.953, 0.812, 0.478, 0.88), 3.2, true)
			draw_polyline(curve, Color(1.0, 0.98, 0.90, 0.64), 1.2, true)
			_draw_chevron(curve, maxf(0.14, t * 0.55), Color(1.0, 0.95, 0.82, 0.95))
			# Luminous wake
			for s in range(7):
				var w0 := maxf(0.0, t - float(s + 1) * 0.03)
				var w1 := maxf(0.0, t - float(s) * 0.03)
				draw_line(_sample_curve(curve, w0), _sample_curve(curve, w1), Color(0.98, 0.87, 0.54, (1.0 - float(s) / 7.0) * 0.84), 5.0 - float(s) * 0.5, true)
			draw_arc(p0, 9.0, 0.0, TAU, 24, Color(0.92, 0.64, 0.34, 0.68), 1.8, true)
			draw_arc(p1, 10.0 + sin(u * PI * 3.0) * 2.5, 0.0, TAU, 24, Color(0.96, 0.84, 0.54, 0.75), 1.8, true)
			_draw_shuttle(_sample_curve(curve, t), 1.15, icon, 1.0)
		else:
			# Beat 3: Arrival at Market & Sale Confirmation!
			var u := (elapsed - DISPATCH_SECONDS - TRANSIT_SECONDS) / ARRIVAL_SECONDS
			var fade := clampf(1.0 - maxf(0.0, (u - 0.55) / 0.45), 0.0, 1.0)
			draw_polyline(curve, Color(0.953, 0.812, 0.478, 0.42 * fade), 2.6, true)
			if u < 0.52:
				var bu := u / 0.52
				draw_arc(p1, lerpf(8.0, 34.0, bu), 0.0, TAU, 40, Color(0.98, 0.86, 0.50, (1.0 - bu) * 0.96), 3.4, true)
				draw_arc(p1, lerpf(5.0, 20.0, bu), 0.0, TAU, 32, Color(1.0, 0.98, 0.88, (1.0 - bu) * 0.82), 1.8, true)
				for sp in range(10):
					var ang := float(sp) * TAU / 10.0 + 0.15
					var dir := Vector2(cos(ang), sin(ang))
					draw_line(p1 + dir * (7.0 + bu * 12.0), p1 + dir * (13.0 + bu * 24.0), Color(1.0, 0.92, 0.62, (1.0 - bu) * 0.94), 2.0, true)
			_draw_arrival_caption(p1, font, icon, gross_cents, is_own, u, fade)


func _draw_shuttle(center: Vector2, sc: float, icon: Texture2D, alpha: float) -> void:
	var r := 13.0 * sc
	draw_circle(center, r + 4.5, Color(0.953, 0.812, 0.478, 0.34 * alpha))
	draw_circle(center, r, Color(0.043, 0.086, 0.157, 0.96 * alpha))
	draw_arc(center, r, 0.0, TAU, 30, Color(0.96, 0.84, 0.54, 0.98 * alpha), 2.2, true)
	if icon != null:
		var sz := Vector2.ONE * (18.0 * sc)
		draw_texture_rect(icon, Rect2(center - sz * 0.5, sz), false, Color(1.0, 1.0, 1.0, alpha))
	else:
		draw_circle(center, 4.5 * sc, Color(1.0, 0.95, 0.82, alpha))


func _draw_arrival_caption(dest: Vector2, font: Font, icon: Texture2D, gross_cents: int, is_own: bool, progress: float, alpha: float) -> void:
	if font == null or alpha <= 0.02:
		return
	var text := ("+%d.%02d Cr" % [gross_cents / 100, gross_cents % 100]) if (is_own and gross_cents > 0) else tr("成交", &"goods_flow")
	var lift := 22.0 + progress * 24.0
	var text_sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	var icon_w := 18.0 if icon != null else 0.0
	var box_w := text_sz.x + icon_w + (20.0 if icon != null else 16.0)
	var box_h := 26.0
	var box_pos := Vector2(dest.x - box_w * 0.5, dest.y - lift - box_h)
	var rect := Rect2(box_pos, Vector2(box_w, box_h))
	draw_rect(rect, Color(0.043, 0.086, 0.157, 0.92 * alpha), true)
	draw_rect(rect, Color(0.953, 0.812, 0.478, 0.95 * alpha), false, 1.6)
	var cursor_x := box_pos.x + 7.0
	if icon != null:
		draw_texture_rect(icon, Rect2(Vector2(cursor_x, box_pos.y + 4.0), Vector2(18.0, 18.0)), false, Color(1.0, 1.0, 1.0, alpha))
		cursor_x += 22.0
	draw_string(font, Vector2(cursor_x, box_pos.y + 18.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.94, 0.72, alpha))


func _build_settlement_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.name = "CargoSettlementToast"
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_top = 10.0
	_toast_panel.offset_left = -190.0
	_toast_panel.offset_right = 190.0
	_toast_panel.offset_bottom = 44.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0b1628", 0.94)
	style.border_color = Color("#f5d68a", 0.92)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.shadow_color = Color(0.0, 0.02, 0.06, 0.55)
	style.shadow_size = 10
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	_toast_panel.add_theme_stylebox_override("panel", style)
	add_child(_toast_panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	_toast_panel.add_child(row)
	_toast_icon = TextureRect.new()
	_toast_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_icon.custom_minimum_size = Vector2(18.0, 18.0)
	_toast_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_toast_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_toast_icon)
	_toast_label = Label.new()
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.add_theme_font_size_override("font_size", 13)
	_toast_label.add_theme_color_override("font_color", Color("#fff4d2"))
	row.add_child(_toast_label)


func _show_settlement_toast(item: Dictionary) -> void:
	if not is_instance_valid(_toast_panel) or not is_visible_in_tree():
		return
	var icon: Texture2D = item.get("icon", null) as Texture2D
	_toast_icon.texture = icon
	_toast_icon.visible = icon != null
	var prod_name := tr(str(item.get("product_id", "")), "deck_zones")
	var from_num := _region_num(str(item.get("from_region_id", "")))
	var to_num := _region_num(str(item.get("to_region_id", "")))
	var gross_cents := int(item.get("gross_cents", 0))
	if bool(item.get("is_own_sale", false)) and gross_cents > 0:
		_toast_label.text = "%s · %s → %s · +%d.%02d Cr" % [prod_name, from_num, to_num, gross_cents / 100, gross_cents % 100]
	else:
		_toast_label.text = "%s · %s → %s · %s" % [prod_name, from_num, to_num, tr("已售出", &"goods_flow")]
	_toast_panel.visible = true
	_toast_panel.modulate = Color(1.0, 1.0, 1.0, 0.0) if not _reduced_motion else Color.WHITE
	if is_instance_valid(_toast_tween) and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	if not _reduced_motion:
		_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.18)
	_toast_tween.tween_interval(2.4 if _reduced_motion else 3.0)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.25 if not _reduced_motion else 0.08)
	_toast_tween.tween_callback(_toast_panel.hide)


func _region_num(region_id: String) -> String:
	var suffix := region_id.trim_prefix("region.")
	if region_id.begins_with("region.") and suffix.is_valid_int():
		return "%02d" % (suffix.to_int() + 1)
	return region_id


func _project_regions(from_id: String, to_id: String) -> Dictionary:
	if not is_instance_valid(_map_view):
		return {}
	var w0 := _district_world_center(from_id)
	var w1 := _district_world_center(to_id)
	if w0 == Vector2.INF or w1 == Vector2.INF:
		return {}
	return _map_view.call("_sceneized_route_segment", w0, w1, false, true) as Dictionary


func _district_world_center(region_id: String) -> Vector2:
	var list: Array = _map_view.districts
	var suffix := region_id.trim_prefix("region.")
	if region_id.begins_with("region.") and suffix.is_valid_int():
		var idx := suffix.to_int()
		if idx >= 0 and idx < list.size() and list[idx] is Dictionary:
			var d: Dictionary = list[idx]
			return _extract_center(d)
	for entry_v in list:
		if entry_v is Dictionary:
			var d: Dictionary = entry_v
			if str(d.get("region_id", d.get("id", ""))) == region_id:
				return _extract_center(d)
	return Vector2.INF


func _extract_center(d: Dictionary) -> Vector2:
	var c: Variant = d.get("center", d.get("world_position", d.get("position", null)))
	if c is Vector2:
		return c as Vector2
	if c is Array and (c as Array).size() >= 2:
		return Vector2(float((c as Array)[0]), float((c as Array)[1]))
	if c is Dictionary:
		return Vector2(float((c as Dictionary).get("x", 0.0)), float((c as Dictionary).get("y", 0.0)))
	return Vector2.INF


func _arc_points(p0: Vector2, p1: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var offset := p1 - p0
	var dist := offset.length()
	var normal := Vector2(-offset.y, offset.x).normalized()
	var ctrl := (p0 + p1) * 0.5 - normal * clampf(dist * 0.22, 24.0, 86.0)
	for i in range(29):
		var t := float(i) / 28.0
		var inv := 1.0 - t
		pts.append(inv * inv * p0 + 2.0 * inv * t * ctrl + t * t * p1)
	return pts


func _sample_curve(points: PackedVector2Array, t: float) -> Vector2:
	var scaled := clampf(t, 0.0, 1.0) * float(points.size() - 1)
	var i0 := clampi(int(floor(scaled)), 0, points.size() - 1)
	var i1 := clampi(i0 + 1, 0, points.size() - 1)
	return points[i0].lerp(points[i1], scaled - float(i0))


func _draw_chevron(points: PackedVector2Array, t: float, color: Color) -> void:
	var idx := clampi(int(round(t * float(points.size() - 1))), 1, points.size() - 1)
	var tip := points[idx]
	var dir := (tip - points[idx - 1]).normalized()
	if dir.is_zero_approx():
		return
	var norm := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([
		tip + dir * 7.5,
		tip - dir * 5.2 + norm * 4.8,
		tip - dir * 1.8,
		tip - dir * 5.2 - norm * 4.8,
	]), color)
