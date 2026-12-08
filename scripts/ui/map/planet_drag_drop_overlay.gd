extends Control
class_name SpaceSyndicatePlanetDragDropOverlay
## Presentation-only direct Drag-to-Planet drop zone mounted over embedded and
## fullscreen planet map views (zero edits to SHA-locked map_view / planet_map_view).
## Activates only during a live hand-card drag: highlights every legal target region
## on the globe, draws a curved targeting beam and magnetic snap reticle, shows a
## clear floating release prompt at the cursor, and emits card_dropped_on_region.

signal card_dropped_on_region(card_payload: Dictionary, district_index: int)

var _map_view: Control = null
var _active := false
var _card_payload: Dictionary = {}
var _card_title := ""
var _accent := Color("#f5cd61")
var _legal_indices: Dictionary = {}
var _region_names: Dictionary = {}
var _hover_pos := Vector2.ZERO
var _hover_district := -1
var _pulse_time := 0.0
var _drop_count := 0
var _queue_preview_district := -1
var _queue_preview_label := ""
var _queue_preview_accent := Color("#38bdf8")
var _hover_legal_indices: Array[int] = []
var _hover_card_title := ""
var _hover_card_accent := Color("#f5d68a")


func _ready() -> void:
	name = "PlanetDragDropOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	z_index = 48
	set_process(false)


func bind_map_view(map_view: Control) -> void:
	_map_view = map_view


func begin_card_drag(
	card_payload: Dictionary,
	legal_indices: Array,
	region_names: Dictionary,
	card_title: String,
	accent: Color
) -> void:
	_card_payload = card_payload.duplicate(true)
	_card_title = card_title.strip_edges()
	_accent = accent
	_legal_indices.clear()
	for idx_v in legal_indices:
		_legal_indices[int(idx_v)] = true
	_region_names = region_names.duplicate(true)
	_active = true
	_pulse_time = 0.0
	_hover_pos = get_local_mouse_position()
	_hover_district = _pick_district(_hover_pos)
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_process(true)
	queue_redraw()


func _has_idle_telemetry() -> bool:
	return _queue_preview_district >= 0 or not _hover_legal_indices.is_empty()


func end_card_drag() -> void:
	if not _active:
		return
	_active = false
	_card_payload.clear()
	_legal_indices.clear()
	_hover_district = -1
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(_has_idle_telemetry())
	queue_redraw()


func set_queue_preview_target(district_index: int, badge_text: String, accent: Color = Color("#38bdf8")) -> void:
	_queue_preview_district = district_index
	_queue_preview_label = badge_text.strip_edges()
	_queue_preview_accent = accent
	if not _active:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(_active or _has_idle_telemetry())
	queue_redraw()


func clear_queue_preview_target() -> void:
	if _queue_preview_district < 0 and _queue_preview_label.is_empty():
		return
	_queue_preview_district = -1
	_queue_preview_label = ""
	if not _active:
		set_process(_has_idle_telemetry())
	queue_redraw()


func set_hover_card_legal_preview(legal_indices: Array, card_title: String, accent: Color = Color("#f5d68a")) -> void:
	_hover_legal_indices.clear()
	for idx_v in legal_indices:
		var idx := int(idx_v)
		if idx >= 0 and not _hover_legal_indices.has(idx):
			_hover_legal_indices.append(idx)
	_hover_card_title = card_title.strip_edges()
	_hover_card_accent = accent
	if not _active:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(_active or _has_idle_telemetry())
	queue_redraw()


func clear_hover_card_legal_preview() -> void:
	if _hover_legal_indices.is_empty() and _hover_card_title.is_empty():
		return
	_hover_legal_indices.clear()
	_hover_card_title = ""
	if not _active:
		set_process(_has_idle_telemetry())
	queue_redraw()


func is_drag_active() -> bool:
	return _active


func _process(delta: float) -> void:
	if not _active and not _has_idle_telemetry():
		set_process(false)
		return
	_pulse_time += delta
	if not _active:
		queue_redraw()
		return
	var vp := get_viewport()
	if vp != null and not vp.gui_is_dragging() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		# Safety guard if drag ended outside viewport
		if _pulse_time > 0.25:
			end_card_drag()
			return
	_hover_pos = get_local_mouse_position()
	_hover_district = _pick_district(_hover_pos)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and _active:
		call_deferred("end_card_drag")


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	if not _active or not (data is Dictionary):
		return false
	var env := data as Dictionary
	if str(env.get("drag_type", "")) != "v073_card":
		return false
	_hover_pos = at_position
	_hover_district = _pick_district(at_position)
	queue_redraw()
	return true


func _drop_data(at_position: Vector2, data: Variant) -> void:
	if not (data is Dictionary):
		end_card_drag()
		return
	var env := data as Dictionary
	if str(env.get("drag_type", "")) != "v073_card":
		end_card_drag()
		return
	var payload := (env.get("payload", _card_payload) as Dictionary).duplicate(true)
	var idx := _pick_district(at_position)
	_drop_count += 1
	end_card_drag()
	card_dropped_on_region.emit(payload, idx)


func _pick_district(local_pos: Vector2) -> int:
	if not is_instance_valid(_map_view):
		return -1
	if not _map_view.has_method("_district_for_click_position"):
		return -1
	var map_local := _map_view.get_global_transform_with_canvas().affine_inverse() * (get_global_transform_with_canvas() * local_pos)
	return int(_map_view.call("_district_for_click_position", map_local))


func _project_district_center(district_index: int) -> Dictionary:
	if not is_instance_valid(_map_view):
		return {}
	var districts_v: Variant = _map_view.get("districts")
	if not (districts_v is Array):
		return {}
	var districts := districts_v as Array
	if district_index < 0 or district_index >= districts.size():
		return {}
	var dist := districts[district_index] as Dictionary
	var center: Vector2 = dist.get("center", Vector2.ZERO)
	if not _map_view.has_method("_project_globe"):
		return {}
	var proj := _map_view.call("_project_globe", center) as Dictionary
	if not bool(proj.get("visible", false)):
		return {}
	var map_pt: Vector2 = proj.get("position", proj.get("screen", Vector2.ZERO))
	var overlay_pt := get_global_transform_with_canvas().affine_inverse() * (_map_view.get_global_transform_with_canvas() * map_pt)
	return {"visible": true, "pos": overlay_pt, "facing": float(proj.get("z", proj.get("facing", 0.5)))}


func _draw_queue_preview_beacon() -> void:
	if _queue_preview_district < 0 or size.x < 4.0 or size.y < 4.0:
		return
	var proj := _project_district_center(_queue_preview_district)
	var pulse := 0.5 + 0.5 * sin(_pulse_time * 5.6)
	var col := _queue_preview_accent
	var font := get_theme_default_font()
	if bool(proj.get("visible", false)):
		var pt: Vector2 = proj.get("pos", Vector2.ZERO)
		var r1 := 18.0 + pulse * 7.0
		var r2 := 30.0 + pulse * 10.0
		draw_circle(pt, r1, Color(col.r, col.g, col.b, 0.20))
		draw_arc(pt, r1, 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.96), 2.6, true)
		draw_arc(pt, r2, 0.0, TAU, 36, Color("#fde68a", 0.58 * (1.0 - pulse * 0.45)), 1.8, true)
		# Cardinal crosshair ticks
		for ang in [0.0, PI * 0.5, PI, PI * 1.5]:
			var dir := Vector2(cos(ang), sin(ang))
			draw_line(pt + dir * (r1 + 3.0), pt + dir * (r1 + 11.0), Color("#fef3c7", 0.92), 2.0, true)
		if font != null and not _queue_preview_label.is_empty():
			var fsz := 12
			var tsize := font.get_string_size(_queue_preview_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
			var pad := Vector2(10.0, 5.0)
			var box_size := tsize + pad * 2.0
			var anchor := pt + Vector2(-box_size.x * 0.5, -r2 - box_size.y - 6.0)
			anchor.x = clampf(anchor.x, 10.0, maxf(10.0, size.x - box_size.x - 10.0))
			anchor.y = clampf(anchor.y, 10.0, maxf(10.0, size.y - box_size.y - 10.0))
			var box := Rect2(anchor, box_size)
			draw_rect(box, Color("#071528", 0.95), true)
			draw_rect(box, Color(col.r, col.g, col.b, 0.94), false, 1.8)
			draw_string(font, anchor + Vector2(pad.x, pad.y + font.get_ascent(fsz)), _queue_preview_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color("#e0f2fe"))
	elif font != null and not _queue_preview_label.is_empty():
		var hint := tr("↻ 目标在星球背面：%s（按住右键拖动旋转查看）") % _queue_preview_label
		var fsz := 12
		var tsize := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		var pad := Vector2(11.0, 5.0)
		var box_size := tsize + pad * 2.0
		var back_bottom_pad := 124.0 if size.y >= 680.0 else 14.0
		var anchor := Vector2((size.x - box_size.x) * 0.5, maxf(12.0, size.y - box_size.y - back_bottom_pad))
		var box := Rect2(anchor, box_size)
		draw_rect(box, Color("#071528", 0.94), true)
		draw_rect(box, Color("#f5d68a", 0.88), false, 1.6)
		draw_string(font, anchor + Vector2(pad.x, pad.y + font.get_ascent(fsz)), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color("#fef3c7"))


func _draw_hover_card_legal_preview() -> void:
	if _hover_legal_indices.is_empty() or size.x < 4.0 or size.y < 4.0:
		return
	var pulse := 0.5 + 0.5 * sin(_pulse_time * 4.4)
	var col := _hover_card_accent
	var visible_count := 0
	for idx in _hover_legal_indices:
		var proj := _project_district_center(idx)
		if not bool(proj.get("visible", false)):
			continue
		visible_count += 1
		var pt: Vector2 = proj.get("pos", Vector2.ZERO)
		var r := 12.0 + pulse * 4.0
		draw_circle(pt, r, Color(col.r, col.g, col.b, 0.14))
		draw_arc(pt, r, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.78), 1.9, true)
		draw_circle(pt, 3.2, Color("#fef9c3", 0.90))
	var font := get_theme_default_font()
	if font != null and not _hover_card_title.is_empty():
		var pill_text := tr("✦ %s · 可部署 %d 个地区（拖牌或点击星球放置）") % [_hover_card_title, _hover_legal_indices.size()]
		var fsz := 12
		var tsize := font.get_string_size(pill_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		var pad := Vector2(11.0, 5.0)
		var box_size := tsize + pad * 2.0
		var hover_bottom_pad := 124.0 if size.y >= 680.0 else 12.0
		var anchor := Vector2((size.x - box_size.x) * 0.5, maxf(12.0, size.y - box_size.y - hover_bottom_pad))
		var box := Rect2(anchor, box_size)
		draw_rect(box, Color("#071426", 0.92), true)
		draw_rect(box, Color(col.r, col.g, col.b, 0.85), false, 1.5)
		draw_string(font, anchor + Vector2(pad.x, pad.y + font.get_ascent(fsz)), pill_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color("#fef3c7"))


func _draw() -> void:
	if size.x < 4.0 or size.y < 4.0:
		return
	if not _active:
		if _queue_preview_district >= 0:
			_draw_queue_preview_beacon()
		elif not _hover_legal_indices.is_empty():
			_draw_hover_card_legal_preview()
		return
	var pulse := 0.5 + 0.5 * sin(_pulse_time * 5.2)

	# 1. Highlight every visible legal target region with pulsing emerald-gold beacons
	var hovered_center := Vector2.ZERO
	var hovered_has_center := false
	for idx_v in _legal_indices.keys():
		var idx := int(idx_v)
		var proj := _project_district_center(idx)
		if not bool(proj.get("visible", false)):
			continue
		var pt: Vector2 = proj.get("pos", Vector2.ZERO)
		var is_hovered := idx == _hover_district
		if is_hovered:
			hovered_center = pt
			hovered_has_center = true
		var r_outer := (22.0 + pulse * 6.0) if is_hovered else (14.0 + pulse * 4.0)
		var col := Color("#34d399") if is_hovered else Color("#f8d77a")
		draw_circle(pt, r_outer, Color(col.r, col.g, col.b, 0.24 if is_hovered else 0.13))
		draw_arc(pt, r_outer, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.92 if is_hovered else 0.72), 2.4 if is_hovered else 1.7, true)
		# Inner diamond pin
		var d := 6.0 if is_hovered else 4.2
		var diamond := PackedVector2Array([
			pt + Vector2(0.0, -d), pt + Vector2(d, 0.0), pt + Vector2(0.0, d), pt + Vector2(-d, 0.0),
		])
		draw_colored_polygon(diamond, Color(col.r, col.g, col.b, 0.95))

	# 2. Curved targeting arc from bottom hand dock up to pointer / snapped legal region
	var cursor_in_bounds := Rect2(Vector2.ZERO, size).has_point(_hover_pos)
	var is_legal_hover := _hover_district >= 0 and _legal_indices.has(_hover_district)
	var target_pt := hovered_center if (is_legal_hover and hovered_has_center) else _hover_pos
	if cursor_in_bounds:
		var origin := Vector2(size.x * 0.5, size.y - 6.0)
		var mid := origin.lerp(target_pt, 0.5) + Vector2(0.0, -minf(90.0, origin.distance_to(target_pt) * 0.28))
		var arc_col := Color("#34d399", 0.92) if is_legal_hover else (Color("#f87171", 0.80) if _hover_district >= 0 else Color("#f5cd61", 0.75))
		var pts := PackedVector2Array()
		var segs := 20
		for i in range(segs + 1):
			var t := float(i) / float(segs)
			pts.append(origin.bezier_interpolate(mid, mid, target_pt, t))
		draw_polyline(pts, Color(arc_col.r, arc_col.g, arc_col.b, 0.28), 6.0, true)
		draw_polyline(pts, arc_col, 2.5, true)
		# Arrowhead / Reticle at tip
		if is_legal_hover:
			var lock_r := 28.0 + pulse * 3.0
			draw_arc(target_pt, lock_r, 0.0, TAU, 32, Color("#6ee7b7", 0.96), 2.8, true)
		elif _hover_district >= 0:
			draw_arc(target_pt, 18.0, 0.0, TAU, 24, Color("#f87171", 0.92), 2.4, true)
			draw_line(target_pt + Vector2(-7, -7), target_pt + Vector2(7, 7), Color("#fca5a5", 0.95), 2.4, true)
			draw_line(target_pt + Vector2(7, -7), target_pt + Vector2(-7, 7), Color("#fca5a5", 0.95), 2.4, true)

	# 3. Clear floating release prompt badge right above cursor / target
	var font := get_theme_default_font()
	if font == null:
		return
	var rname := str(_region_names.get(_hover_district, tr("区域 %02d") % (_hover_district + 1))) if _hover_district >= 0 else ""
	var banner_text := ""
	var border_col := Color("#f5cd61", 0.90)
	var bg_col := Color("#081426", 0.94)
	var text_col := Color("#fef3c7")
	if is_legal_hover:
		banner_text = tr("✓ 松开排入：%s → %s") % [_card_title, rname]
		border_col = Color("#34d399", 0.96)
		bg_col = Color("#06201a", 0.95)
		text_col = Color("#d1fae5")
	elif _hover_district >= 0:
		banner_text = tr("✕ %s不可放此牌 · 请拖到高亮地区") % rname
		border_col = Color("#f87171", 0.94)
		bg_col = Color("#240c10", 0.94)
		text_col = Color("#fecaca")
	else:
		banner_text = tr("拖到星球高亮地区松开即可排入队列（%s）") % _card_title
	var fsz := 13
	var tsize := font.get_string_size(banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
	var pad := Vector2(12.0, 6.0)
	var box_size := tsize + pad * 2.0
	var anchor := target_pt + Vector2(-box_size.x * 0.5, -box_size.y - 34.0) if cursor_in_bounds else Vector2((size.x - box_size.x) * 0.5, 16.0)
	anchor.x = clampf(anchor.x, 12.0, maxf(12.0, size.x - box_size.x - 12.0))
	anchor.y = clampf(anchor.y, 12.0, maxf(12.0, size.y - box_size.y - 12.0))
	var box := Rect2(anchor, box_size)
	draw_rect(box, bg_col, true)
	draw_rect(box, border_col, false, 2.0)
	draw_string(font, anchor + Vector2(pad.x, pad.y + font.get_ascent(fsz)), banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, text_col)


func debug_snapshot() -> Dictionary:
	return {
		"active": _active,
		"legal_count": _legal_indices.size(),
		"hover_district": _hover_district,
		"drop_count": _drop_count,
		"card_title": _card_title,
		"queue_preview_district": _queue_preview_district,
		"queue_preview_label": _queue_preview_label,
		"hover_legal_count": _hover_legal_indices.size(),
		"hover_card_title": _hover_card_title,
	}
