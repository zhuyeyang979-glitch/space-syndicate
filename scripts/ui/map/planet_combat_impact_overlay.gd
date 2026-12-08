extends Control
class_name SpaceSyndicatePlanetCombatImpactOverlay
## Presentation-only real-time on-globe combat & trample impact spectacle overlay.
## Mounted over both embedded and fullscreen PlanetMapViews (zero edits to SHA-locked
## map_view / planet_map_view). Driven strictly by authoritative public combat receipts;
## never mutates state, never leaks anonymous identity, never blocks pointer input.

const MAX_CONCURRENT := 8
const NORMAL_DURATION := 2.05
const TRAMPLE_DURATION := 2.45
const REDUCED_DURATION := 1.65

var _map_view: Control = null
var _reduced_motion := false
var _active: Array[Dictionary] = []
var _played_ids: Dictionary = {}


func _ready() -> void:
	name = "PlanetCombatImpactOverlay"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	z_index = 34
	set_process(false)


func bind_map_view(view: Control) -> void:
	_map_view = view


func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion = enabled
	queue_redraw()


func reset_for_new_run() -> void:
	_active.clear()
	_played_ids.clear()
	set_process(false)
	queue_redraw()


func play_real_combat_impact(event: Dictionary) -> bool:
	var receipt_id := str(event.get("receipt_id", "")).strip_edges()
	var region_id := str(event.get("region_id", "")).strip_edges()
	if region_id.is_empty():
		return false
	if not receipt_id.is_empty():
		if _played_ids.has(receipt_id):
			return false
		_played_ids[receipt_id] = true
	var kind := str(event.get("event_kind", "combat_impact")).strip_edges()
	var is_trample := kind == "monster_trample_resolved"
	var dmg := int(event.get("damage_amount", 0))
	var accent: Color = event.get("accent", _default_accent(kind, str(event.get("military_unit_kind", "")))) as Color
	var badge := str(event.get("badge_text", "")).strip_edges()
	if badge.is_empty():
		if is_trample:
			badge = (tr("践踏 -%d") % dmg) if dmg > 0 else tr("践踏")
		elif dmg > 0:
			badge = "-%d" % dmg
		elif kind == "monster_downed":
			badge = tr("倒地")
		elif kind == "monster_destroyed":
			badge = tr("击毁")
		elif kind == "monster_deployed":
			badge = tr("部署")
	var duration := REDUCED_DURATION if _reduced_motion else (TRAMPLE_DURATION if is_trample else NORMAL_DURATION)
	_active.append({
		"receipt_id": receipt_id,
		"region_id": region_id,
		"event_kind": kind,
		"military_unit_kind": str(event.get("military_unit_kind", "")).to_lower(),
		"damage_amount": dmg,
		"accent": accent,
		"badge": badge,
		"elapsed": 0.0,
		"duration": duration,
	})
	while _active.size() > MAX_CONCURRENT:
		_active.pop_front()
	set_process(true)
	queue_redraw()
	return true


func _default_accent(kind: String, mil_kind: String) -> Color:
	if kind == "monster_trample_resolved":
		return Color("#f97316")
	if kind.begins_with("military_"):
		if mil_kind.contains("air") or mil_kind.contains("fighter"):
			return Color("#fbbf24")
		if mil_kind.contains("sub"):
			return Color("#2dd4bf")
		return Color("#38bdf8")
	if kind == "facility_combat_damaged":
		return Color("#fb7185")
	return Color("#f59e0b")


func _process(delta: float) -> void:
	if _active.is_empty():
		set_process(false)
		return
	var keep: Array[Dictionary] = []
	for item in _active:
		item["elapsed"] = float(item.get("elapsed", 0.0)) + delta
		if float(item["elapsed"]) < float(item.get("duration", NORMAL_DURATION)):
			keep.append(item)
	_active = keep
	if _active.is_empty():
		set_process(false)
	queue_redraw()


func _project_region(region_id: String) -> Dictionary:
	if not is_instance_valid(_map_view):
		return {}
	var districts_v: Variant = _map_view.get("districts")
	if not (districts_v is Array):
		return {}
	var districts := districts_v as Array
	var world_center := Vector2.INF
	var suffix := region_id.trim_prefix("region.")
	if region_id.begins_with("region.") and suffix.is_valid_int():
		var idx := suffix.to_int()
		if idx >= 0 and idx < districts.size() and districts[idx] is Dictionary:
			var c: Variant = (districts[idx] as Dictionary).get("center", null)
			if c is Vector2:
				world_center = c as Vector2
	if world_center == Vector2.INF:
		for d_v in districts:
			if d_v is Dictionary and str((d_v as Dictionary).get("region_id", (d_v as Dictionary).get("id", ""))) == region_id:
				var c2: Variant = (d_v as Dictionary).get("center", null)
				if c2 is Vector2:
					world_center = c2 as Vector2
					break
	if world_center == Vector2.INF or not _map_view.has_method("_project_globe"):
		return {}
	var proj := _map_view.call("_project_globe", world_center) as Dictionary
	if not bool(proj.get("visible", false)):
		return {}
	var map_pt: Vector2 = proj.get("position", Vector2.ZERO)
	var local_pt := get_global_transform_with_canvas().affine_inverse() * (_map_view.get_global_transform_with_canvas() * map_pt)
	return {"visible": true, "pos": local_pt}


func _draw() -> void:
	if _active.is_empty() or size.x < 4.0 or size.y < 4.0:
		return
	var font := get_theme_default_font()
	for item in _active:
		var proj := _project_region(str(item.get("region_id", "")))
		if not bool(proj.get("visible", false)):
			continue
		var pt: Vector2 = proj["pos"]
		var elapsed := float(item.get("elapsed", 0.0))
		var dur := maxf(0.2, float(item.get("duration", NORMAL_DURATION)))
		var u := clampf(elapsed / dur, 0.0, 1.0)
		var fade := clampf(1.0 - maxf(0.0, (u - 0.55) / 0.45), 0.0, 1.0)
		var col: Color = item.get("accent", Color("#f59e0b")) as Color
		var kind := str(item.get("event_kind", ""))
		var mil_kind := str(item.get("military_unit_kind", ""))
		var badge := str(item.get("badge", ""))
		if _reduced_motion:
			draw_circle(pt, 18.0, Color(col.r, col.g, col.b, 0.16 * fade))
			draw_arc(pt, 20.0, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.90 * fade), 2.4, true)
			_draw_badge(font, pt + Vector2(0.0, -24.0), badge, col, fade)
			continue
		if kind == "monster_trample_resolved":
			var r1 := lerpf(10.0, 56.0, minf(1.0, u * 1.45))
			var r2 := lerpf(6.0, 38.0, minf(1.0, maxf(0.0, u - 0.14) * 1.55))
			draw_circle(pt, r2 * 0.72, Color("#dc2626", 0.22 * (1.0 - u)))
			draw_arc(pt, r1, 0.0, TAU, 36, Color("#f97316", 0.95 * (1.0 - u * 0.85)), 3.6, true)
			draw_arc(pt, r2, 0.0, TAU, 32, Color("#fef08a", 0.92 * fade), 2.4, true)
			for i in range(8):
				var ang := float(i) * TAU / 8.0 + 0.22
				var d := Vector2(cos(ang), sin(ang))
				draw_line(pt + d * (8.0 + u * 16.0), pt + d * (18.0 + u * 34.0), Color("#fed7aa", 0.88 * fade), 2.2, true)
		elif kind.begins_with("military_"):
			if u < 0.42:
				var bu := u / 0.42
				if mil_kind.contains("sub"):
					draw_line(pt + Vector2(0.0, 12.0), pt + Vector2(0.0, -44.0 * bu), Color("#2dd4bf", 0.75 * (1.0 - bu * 0.3)), 7.0, true)
					draw_line(pt + Vector2(0.0, 10.0), pt + Vector2(0.0, -40.0 * bu), Color("#f0fdfa", 0.95), 2.4, true)
				elif mil_kind.contains("air") or mil_kind.contains("fighter"):
					draw_line(pt + Vector2(-46.0, -34.0), pt, Color("#fbbf24", 0.82 * (1.0 - bu * 0.3)), 5.0, true)
					draw_line(pt + Vector2(-46.0, -34.0), pt, Color("#fffbeb", 0.95), 2.0, true)
				else:
					draw_line(pt + Vector2(0.0, -76.0), pt, Color("#38bdf8", 0.78 * (1.0 - bu * 0.25)), 8.5, true)
					draw_line(pt + Vector2(0.0, -76.0), pt, Color("#f0f9ff", 0.98), 2.8, true)
			var rm := lerpf(8.0, 44.0, minf(1.0, u * 1.4))
			draw_circle(pt, rm * 0.55, Color(col.r, col.g, col.b, 0.20 * fade))
			draw_arc(pt, rm, 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.92 * fade), 2.8, true)
		else:
			var rg := lerpf(8.0, 38.0, minf(1.0, u * 1.4))
			draw_circle(pt, rg * 0.50, Color(col.r, col.g, col.b, 0.18 * fade))
			draw_arc(pt, rg, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.90 * fade), 2.6, true)
		_draw_badge(font, pt + Vector2(0.0, -22.0 - u * 26.0), badge, col, fade)


func _draw_badge(font: Font, anchor: Vector2, text: String, accent: Color, alpha: float) -> void:
	if font == null or text.is_empty() or alpha <= 0.03:
		return
	var fsz := 13
	var tsz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
	var pad := Vector2(8.0, 3.0)
	var box_sz := tsz + pad * 2.0
	var pos := anchor - Vector2(box_sz.x * 0.5, box_sz.y)
	draw_rect(Rect2(pos, box_sz), Color("#081222", 0.92 * alpha), true)
	draw_rect(Rect2(pos, box_sz), Color(accent.r, accent.g, accent.b, 0.95 * alpha), false, 1.8)
	draw_string(font, pos + Vector2(pad.x, pad.y + font.get_ascent(fsz)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color("#fff7ed", alpha))


func debug_snapshot() -> Dictionary:
	return {
		"active_count": _active.size(),
		"played_count": _played_ids.size(),
		"reduced_motion": _reduced_motion,
		"mouse_filter": mouse_filter,
	}
