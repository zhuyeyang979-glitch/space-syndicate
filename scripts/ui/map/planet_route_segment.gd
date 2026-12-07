@tool
extends Control
class_name SpaceSyndicatePlanetRouteSegment

const GoodsArt := preload("res://resources/presentation/alpha01_card_illustration_catalog.tres")

var route_index := -1
var world_from := Vector2.ZERO
var world_to := Vector2.ZERO

var _from_position := Vector2.ZERO
var _to_position := Vector2.ZERO
var _accent := Color("#e5b55a")
var _disrupted := false
var _product := ""
var _product_icon: Texture2D
var _segment_index := -1
var _flow_kind := "market_sale"
var _strength := "weak"
var _low_emphasis := false
var _capacity_limited := false
var _congested := false
var _transport_modes: Array = []
var _reduced_motion := false
var _phase := 0.0
var _cycle_seconds := 2.75


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_meta("mcp_sceneized_component", "PlanetRouteSegment")
	_sync_reduced_motion()
	set_process(not Engine.is_editor_hint() and not _reduced_motion)


func _sync_reduced_motion() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://presentation_settings.cfg") == OK:
		_reduced_motion = bool(cfg.get_value("presentation", "reduced_motion", false))


func set_presentation_motion_policy(reduced_motion: bool, _screen_shake_enabled: bool = true, _instant_test_mode: bool = false) -> void:
	_reduced_motion = reduced_motion
	set_process(not Engine.is_editor_hint() and not _reduced_motion)
	queue_redraw()


func configure(data: Dictionary) -> void:
	_from_position = _as_vector2(data.get("from_position", Vector2.ZERO))
	_to_position = _as_vector2(data.get("to_position", Vector2.ZERO))
	_accent = Color(str(data.get("accent", "#e5b55a")))
	_disrupted = bool(data.get("disrupted", false))
	_product = str(data.get("product", "route"))
	_product_icon = GoodsArt.commodity_icon_for_id(_product)
	_segment_index = int(data.get("segment_index", -1))
	_flow_kind = str(data.get("flow_kind", "market_sale"))
	_strength = str(data.get("strength", "weak"))
	_low_emphasis = bool(data.get("low_emphasis", false))
	_capacity_limited = bool(data.get("capacity_limited", false))
	_congested = bool(data.get("congested", false))
	_transport_modes = (data.get("transport_modes", []) as Array).duplicate(true) if data.get("transport_modes", []) is Array else []
	_phase = fposmod(float(maxi(0, _segment_index)) * 0.27, 1.0)
	_cycle_seconds = 3.4 if (_congested or _capacity_limited) else (2.4 if _strength == "strong" else 2.85)
	name = "PlanetRouteSegment_%s_%02d" % [_product, max(0, _segment_index)]
	_sync_reduced_motion()
	set_process(not Engine.is_editor_hint() and not _reduced_motion)
	queue_redraw()


func set_screen_endpoints(start: Vector2, finish: Vector2) -> void:
	if _from_position == start and _to_position == finish:
		return
	_from_position = start
	_to_position = finish
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or not is_visible_in_tree() or _from_position.distance_to(_to_position) <= 2.0:
		return
	_phase = fposmod(_phase + delta / maxf(0.8, _cycle_seconds), 1.0)
	queue_redraw()


func debug_snapshot() -> Dictionary:
	return {
		"kind": "route_segment",
		"product": _product,
		"segment_index": _segment_index,
		"disrupted": _disrupted,
		"flow_kind": _flow_kind,
		"strength": _strength,
		"low_emphasis": _low_emphasis,
		"capacity_limited": _capacity_limited,
		"congested": _congested,
		"transport_modes": _transport_modes.duplicate(true),
		"transit_phase": _phase,
		"reduced_motion": _reduced_motion,
	}


func _draw() -> void:
	if _from_position.distance_to(_to_position) <= 2.0:
		return
	var lane_color := Color("#f06449") if (_disrupted or _congested) else (_accent.lerp(Color("#f5d68a"), 0.24))
	lane_color.a = _route_alpha()
	var curve := _flight_curve_points(_from_position, _to_position)
	var width := _route_width()

	# 1. Nautical x Mini-Metro shipping lane foundation (glow + high-contrast ribbon + ivory core)
	if _flow_kind in ["warehouse_inbound", "warehouse_outbound"] or _disrupted:
		_draw_dashed_curve(curve, lane_color, width)
	else:
		draw_polyline(curve, Color(lane_color.r, lane_color.g, lane_color.b, 0.14 if _low_emphasis else 0.22), width * 3.0, true)
		draw_polyline(curve, lane_color, width, true)
		draw_polyline(curve, Color(1.0, 0.97, 0.88, 0.34 if _low_emphasis else 0.56), maxf(1.0, width * 0.32), true)

	# 2. Marching Mini-Metro directional chevrons (conveys direction + congestion without hanging text)
	var chevron_count := 3 if _strength == "strong" else 2
	var chevron_shift := 0.0 if _reduced_motion else fposmod(_phase * 0.75, 1.0)
	for c_idx in range(chevron_count):
		var t_pos := fposmod((float(c_idx) + 0.35) / float(chevron_count) + chevron_shift * (0.45 / float(chevron_count)), 0.86) + 0.07
		_draw_chevron_at(curve, t_pos, Color("#ffae52") if (_congested or _capacity_limited) else Color("#fff4d2"), 1.0 if not _low_emphasis else 0.72)

	# 3. Brass-framed origin factory & destination market port beacons
	_draw_port_beacon(_from_position, Color("#e07c48"), false)
	_draw_port_beacon(_to_position, Color("#f5d68a"), true)

	# 4. Live 3-beat cargo transit visual: Dispatch (0..0.18) -> Transit (0.18..0.80) -> Arrival (0.80..1.00)
	if _low_emphasis:
		return
	if _reduced_motion:
		# Reduced-motion fallback: crisp static cargo icon perched mid-route + destination confirmation halo
		var mid_pt := _sample_curve(curve, 0.50)
		_draw_cargo_shuttle(mid_pt, 1.0, lane_color)
		draw_arc(_to_position, 12.5, 0.0, TAU, 28, Color("#f5d68a", 0.75), 1.8, true)
		return

	if _phase < 0.18:
		# Beat 1: Factory dispatch expanding ring & shuttle lift-off
		var u := _phase / 0.18
		var ring_r := lerpf(6.0, 22.0, u)
		draw_arc(_from_position, ring_r, 0.0, TAU, 32, Color("#f5b85c", (1.0 - u) * 0.88), 2.4, true)
		var lift_pt := _sample_curve(curve, u * 0.08)
		_draw_cargo_shuttle(lift_pt, lerpf(0.55, 1.05, u), lane_color)
	elif _phase < 0.80:
		# Beat 2: Shuttle traveling along nautical arc with glowing comet wake
		var u := (_phase - 0.18) / 0.62
		var travel_t := clampf(0.06 + u * 0.88, 0.06, 0.94)
		_draw_shuttle_wake(curve, travel_t, lane_color)
		var pt := _sample_curve(curve, travel_t)
		_draw_cargo_shuttle(pt, 1.0, lane_color)
	else:
		# Beat 3: Arrival reception golden ring & 8 restrained radial sparks at destination market
		var u := (_phase - 0.80) / 0.20
		var ring_r := lerpf(7.0, 26.0, u)
		var alpha := (1.0 - u)
		draw_arc(_to_position, ring_r, 0.0, TAU, 36, Color("#f6d788", alpha * 0.94), 2.8, true)
		draw_arc(_to_position, ring_r * 0.64, 0.0, TAU, 28, Color("#fff7dc", alpha * 0.68), 1.4, true)
		for sp in range(8):
			var ang := float(sp) * TAU / 8.0 + 0.22
			var dir := Vector2(cos(ang), sin(ang))
			var p_in := _to_position + dir * (6.0 + u * 10.0)
			var p_out := _to_position + dir * (11.0 + u * 18.0)
			draw_line(p_in, p_out, Color("#ffe8a3", alpha * 0.88), 1.8, true)


func _draw_dashed_curve(points: PackedVector2Array, color: Color, width: float) -> void:
	for index in range(points.size() - 1):
		if index % 4 < 2:
			draw_line(points[index], points[index + 1], color, width, true)


func _draw_shuttle_wake(points: PackedVector2Array, t: float, color: Color) -> void:
	var segs := 6
	for s in range(segs):
		var t0 := maxf(0.0, t - float(s + 1) * 0.025)
		var t1 := maxf(0.0, t - float(s) * 0.025)
		var a := (1.0 - float(s) / float(segs)) * 0.65
		draw_line(_sample_curve(points, t0), _sample_curve(points, t1), Color(color.r, color.g, color.b, a), maxf(1.5, 4.4 - float(s) * 0.5), true)


func _draw_cargo_shuttle(center: Vector2, sc: float, accent: Color) -> void:
	var r := 11.5 * sc
	draw_circle(center, r + 3.5, Color(accent.r, accent.g, accent.b, 0.28))
	draw_circle(center, r, Color("#0b1628", 0.95))
	draw_arc(center, r, 0.0, TAU, 28, Color("#f5d68a", 0.96), 1.8, true)
	if _product_icon != null:
		var icon_sz := Vector2.ONE * (15.0 * sc)
		draw_texture_rect(_product_icon, Rect2(center - icon_sz * 0.5, icon_sz), false)
	else:
		draw_circle(center, 4.2 * sc, Color("#fff3cf"))


func _draw_chevron_at(points: PackedVector2Array, t: float, color: Color, sc: float) -> void:
	if points.size() < 2:
		return
	var f_idx := clampf(t * float(points.size() - 1), 1.0, float(points.size() - 1))
	var idx := clampi(int(round(f_idx)), 1, points.size() - 1)
	var tip := points[idx]
	var dir := (tip - points[idx - 1]).normalized()
	if dir.is_zero_approx():
		return
	var norm := Vector2(-dir.y, dir.x)
	var sz := 6.5 * sc
	draw_colored_polygon(PackedVector2Array([
		tip + dir * sz,
		tip - dir * (sz * 0.72) + norm * (sz * 0.65),
		tip - dir * (sz * 0.22),
		tip - dir * (sz * 0.72) - norm * (sz * 0.65),
	]), Color(color.r, color.g, color.b, 0.92))


func _draw_port_beacon(point: Vector2, color: Color, is_dest: bool) -> void:
	draw_circle(point, 5.5 if is_dest else 4.8, Color("#070e1a", 0.92))
	draw_arc(point, 5.2 if is_dest else 4.5, 0.0, TAU, 20, Color(color, 0.92), 1.6, true)
	draw_circle(point, 2.2, Color("#fff5d6") if is_dest else color.lightened(0.22))


func _flight_curve_points(from_point: Vector2, to_point: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	var offset := to_point - from_point
	var distance := offset.length()
	var normal := Vector2(-offset.y, offset.x).normalized()
	var lift_sign := -1.0 if _segment_index % 2 == 0 else 1.0
	var control := (from_point + to_point) * 0.5 + normal * clampf(distance * 0.20, 22.0, 82.0) * lift_sign
	for index in range(29):
		var t := float(index) / 28.0
		var inverse := 1.0 - t
		result.append(inverse * inverse * from_point + 2.0 * inverse * t * control + t * t * to_point)
	return result


func _sample_curve(points: PackedVector2Array, t: float) -> Vector2:
	if points.is_empty():
		return Vector2.ZERO
	var scaled := clampf(t, 0.0, 1.0) * float(points.size() - 1)
	var i0 := clampi(int(floor(scaled)), 0, points.size() - 1)
	var i1 := clampi(i0 + 1, 0, points.size() - 1)
	return points[i0].lerp(points[i1], scaled - float(i0))


func _route_alpha() -> float:
	if _low_emphasis:
		return 0.34
	if _disrupted:
		return 0.84
	match _strength:
		"strong":
			return 0.92
		"medium":
			return 0.78
	return 0.68


func _route_width() -> float:
	if _low_emphasis:
		return 1.8
	match _strength:
		"strong":
			return 4.6
		"medium":
			return 3.5
	return 2.6


func _as_vector2(value: Variant) -> Vector2:
	if value is Vector2:
		return value as Vector2
	if value is Array and (value as Array).size() >= 2:
		return Vector2(float((value as Array)[0]), float((value as Array)[1]))
	if value is Dictionary:
		var dict := value as Dictionary
		return Vector2(float(dict.get("x", 0.0)), float(dict.get("y", 0.0)))
	return Vector2.ZERO
