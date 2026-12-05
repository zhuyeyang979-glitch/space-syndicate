@tool
extends Control
class_name SpaceSyndicatePlanetMapEventEffect

const CombatWindowGeometry := preload("res://scripts/ui/v076/v076_combat_window_focus_policy.gd")

var _drawn_trample_caption := Rect2()
var _kind := "impact"
var _from_position := Vector2.ZERO
var _to_position := Vector2.ZERO
var _position := Vector2.ZERO
var _accent := Color("#fbbf24")
var _label := ""
var _motion_family := ""
var _effect_layer := ""
var _card_style := ""
var _radius_px := 28.0
var _life := 1.0
var _duration := 1.0
var _effect_index := -1
var _reduced_motion := false
var _instant_test_mode := false
var _screen_shake_enabled := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_meta("mcp_sceneized_component", "PlanetMapEventEffect")


func set_presentation_motion_policy(
	reduced_motion: bool,
	screen_shake_enabled: bool = true,
	instant_test_mode: bool = false
) -> void:
	_reduced_motion = reduced_motion
	_screen_shake_enabled = screen_shake_enabled
	_instant_test_mode = instant_test_mode
	if _duration > 0.0:
		var next_duration := _policy_duration(_duration)
		_duration = next_duration
		_life = minf(_life, next_duration)
	queue_redraw()


func configure(data: Dictionary) -> void:
	_kind = str(data.get("kind", "impact"))
	_from_position = _as_vector2(data.get("from_position", Vector2.ZERO))
	_to_position = _as_vector2(data.get("to_position", _from_position))
	_position = _as_vector2(data.get("screen_position", _to_position))
	_accent = Color(str(data.get("accent", "#fbbf24")))
	_label = str(data.get("label", ""))
	_motion_family = str(data.get("motion_family", ""))
	_effect_layer = str(data.get("effect_layer", ""))
	_card_style = str(data.get("card_style", ""))
	_radius_px = maxf(10.0, float(data.get("radius_px", 28.0)))
	_duration = _policy_duration(maxf(0.01, float(data.get("duration", 1.0))))
	_life = clampf(float(data.get("life", _duration)), 0.0, _duration)
	_effect_index = int(data.get("effect_index", -1))
	name = "PlanetMapEventEffect_%s_%02d" % [_kind, max(0, _effect_index)]
	set_process(not Engine.is_editor_hint())
	queue_redraw()


func update_projection(data: Dictionary) -> void:
	"""Move an existing effect without restarting its presentation lifetime."""
	_from_position = _as_vector2(data.get("from_position", _from_position))
	_to_position = _as_vector2(data.get("to_position", _to_position))
	_position = _as_vector2(data.get("screen_position", _to_position))
	visible = bool(data.get("visible", true)) and _life > 0.0
	queue_redraw()


func debug_snapshot() -> Dictionary:
	return {
		"kind": "map_event_effect",
		"effect_kind": _kind,
		"label": _label,
		"motion_family": _motion_family,
		"effect_layer": _effect_layer,
		"trample_caption_rect": _drawn_trample_caption,
		"military_caption_rect": (
			_military_caption_rect(get_theme_default_font(), get_theme_default_font_size())
			if not _label.is_empty() and _motion_family in ["military_region_assault", "military_monster_assault"]
			else Rect2()
		),
		"from_position": _from_position,
		"to_position": _to_position,
		"screen_position": _position,
		"life": _life,
		"duration": _duration,
		"visible": visible,
		"motion_mode": _motion_mode(),
		"reduced_motion": _reduced_motion,
		"instant_test_mode": _instant_test_mode,
		"screen_shake_profile": (
			"none"
			if _reduced_motion or _instant_test_mode or not _screen_shake_enabled
			else "source_requested"
		),
		"production_ui_instant_test_mode_reachable": false,
	}


func _process(delta: float) -> void:
	if _life <= 0.0:
		visible = false
		set_process(false)
		return
	_life = maxf(0.0, _life - delta)
	queue_redraw()


func _draw() -> void:
	var alpha := clampf(_life / maxf(0.01, _duration), 0.0, 1.0)
	if alpha <= 0.0:
		return
	var progress := 1.0 - alpha
	if _kind == "laser" or _kind == "beam":
		_draw_beam(alpha, progress)
	elif _kind == "melee":
		_draw_melee(alpha, progress)
	else:
		_draw_local(alpha, progress)
	_draw_label(alpha)


func _draw_beam(alpha: float, progress: float) -> void:
	if _reduced_motion or _instant_test_mode:
		_draw_local(alpha, progress)
		return
	if _from_position.distance_to(_to_position) <= 1.0:
		_draw_local(alpha, progress)
		return
	var glow := _accent
	glow.a = 0.14 + alpha * 0.28
	var core := _accent.lightened(0.28)
	core.a = 0.50 + alpha * 0.42
	var hot := Color("#f8fafc")
	hot.a = 0.40 + alpha * 0.42
	var width := 3.0 + alpha * 4.5
	draw_line(_from_position, _to_position, glow, width + 9.0, true)
	draw_line(_from_position, _to_position, core, width, true)
	draw_line(_from_position, _to_position, hot, maxf(1.2, width * 0.34), true)
	_draw_arrow_head(_from_position, _to_position, core, alpha, 0.9)
	var spark_pos := _from_position.lerp(_to_position, clampf(0.12 + progress * 0.86, 0.0, 1.0))
	draw_circle(spark_pos, 4.0 + alpha * 5.0, hot)
	_draw_burst(_to_position, alpha, progress, 1.0)


func _draw_melee(alpha: float, progress: float) -> void:
	if _reduced_motion or _instant_test_mode:
		_draw_local(alpha, progress)
		return
	var angle := (_to_position - _from_position).angle()
	var sweep := _accent.lightened(0.10)
	sweep.a = 0.28 + alpha * 0.46
	var sweep_radius := clampf(_radius_px * (0.62 + progress * 0.52), 18.0, 48.0)
	draw_arc(_to_position, sweep_radius, angle - 1.05, angle + 1.05, 28, sweep, 4.0 + alpha * 2.0, true)
	var trace := _accent
	trace.a = 0.16 + alpha * 0.26
	draw_line(_from_position, _to_position, trace, 1.2 + alpha * 1.6, true)
	_draw_burst(_to_position, alpha, progress, 0.82)


func _draw_local(alpha: float, progress: float) -> void:
	if _motion_family == "monster_trample" and _effect_layer == "combat" and _kind in ["impact", "stomp"]:
		_draw_trample_stamp(alpha, progress)
		return
	var ring := _accent
	ring.a = 0.22 + alpha * 0.48
	var fill := _accent
	fill.a = 0.08 + alpha * 0.18
	draw_circle(_position, _radius_px * (0.30 + progress * 0.18), fill)
	match _kind:
		"repair", "shield":
			draw_arc(_position, _radius_px * (0.64 + progress * 0.32), 0.0, TAU, 40, ring, 2.4, true)
			draw_line(_position + Vector2(-8.0, 0.0), _position + Vector2(8.0, 0.0), Color("#dcfce7", alpha), 2.0, true)
			draw_line(_position + Vector2(0.0, -8.0), _position + Vector2(0.0, 8.0), Color("#dcfce7", alpha), 2.0, true)
		"stomp", "impact":
			draw_arc(_position, _radius_px * (0.72 + progress * 0.95), 0.0, TAU, 46, ring, 3.0 + alpha * 2.0, true)
			for i in range(5):
				var angle := TAU * float(i) / 5.0 + progress * 0.7
				var start := _position + Vector2(cos(angle), sin(angle)) * _radius_px * 0.30
				var end := _position + Vector2(cos(angle), sin(angle)) * _radius_px * (0.72 + progress * 0.35)
				draw_line(start, end, ring, 1.8, true)
		"weather", "storm", "miasma":
			for i in range(3):
				var radius := _radius_px * (0.46 + float(i) * 0.20 + progress * 0.18)
				draw_arc(_position, radius, -0.55 + progress, PI * 1.4 + progress, 34, ring, 1.5 + alpha, true)
		_:
			draw_arc(_position, _radius_px * (0.70 + progress * 0.70), 0.0, TAU, 48, ring, 2.2 + alpha * 1.4, true)
	_draw_card_style(alpha, progress)


func _draw_trample_stamp(alpha: float, progress: float) -> void:
	# The stamp is pinned to the committed impact region, never to the travel route.
	var radius := clampf(_radius_px * 0.65, 14.0, 30.0)
	var backdrop := Color("#101521", alpha * 0.82)
	var ink := _accent.lightened(0.48)
	ink.a = alpha * 0.95
	draw_circle(_position, radius * 0.69, backdrop, true)
	draw_circle(_position + Vector2(0.0, radius * 0.14), radius * 0.24, ink, true)
	for finger in range(3):
		var offset := float(finger - 1)
		var toe := _position + Vector2(offset * radius * 0.28, -radius * (0.32 - absf(offset) * 0.08))
		draw_circle(toe, radius * 0.115, ink, true)
	if _reduced_motion or _instant_test_mode:
		draw_arc(_position, radius * 0.69, 0.0, TAU, 32, ink, 1.4, true)
		return
	# A local shock fades out first; the footprint and existing damage label linger.
	var shock_phase := minf(progress * 3.0, 1.0)
	var shock := ink
	shock.a *= (1.0 - shock_phase) * 0.74
	if shock.a <= 0.0:
		return
	var spread := radius * (0.72 + shock_phase * 0.95)
	draw_arc(_position, spread, 0.0, TAU, 42, shock, 1.8, true)
	for i in range(6):
		var ray := Vector2.from_angle(float(i) * TAU / 6.0 + 0.34)
		var drift := _position + ray * spread
		draw_line(drift, drift + ray * radius * (0.10 + 0.16 * (1.0 - shock_phase)), shock, 1.5, true)


func _draw_card_style(alpha: float, progress: float) -> void:
	if _card_style == "":
		return
	var glyph := _accent.lightened(0.22)
	glyph.a = 0.42 + alpha * 0.38
	match _card_style:
		"finance", "contract":
			for i in range(3):
				var x := (float(i) - 1.0) * 6.0
				var h := 8.0 + float(i) * 4.0
				draw_line(_position + Vector2(x, 8.0), _position + Vector2(x, 8.0 - h), glyph, 1.8, true)
			draw_line(_position + Vector2(-14.0, 9.0), _position + Vector2(14.0, 9.0), glyph, 1.4, true)
		"route", "movement":
			for i in range(2):
				var y := (float(i) - 0.5) * 7.0
				draw_line(_position + Vector2(-14.0, y), _position + Vector2(10.0, y), glyph, 1.7, true)
				_draw_arrow_head(_position + Vector2(2.0, y), _position + Vector2(14.0, y), glyph, alpha, 0.46)
		_:
			draw_arc(_position, _radius_px * (0.30 + progress * 0.10), 0.0, TAU, 32, glyph, 1.6, true)


func _draw_burst(pos: Vector2, alpha: float, progress: float, strength: float) -> void:
	var burst := _accent
	burst.a = 0.22 + alpha * 0.42
	var radius := _radius_px * strength * (0.42 + progress * 0.70)
	draw_arc(pos, radius, 0.0, TAU, 32, burst, 2.0 + alpha * 2.0, true)
	for i in range(6):
		var angle := TAU * float(i) / 6.0 + progress * 0.8
		var inner := pos + Vector2(cos(angle), sin(angle)) * radius * 0.52
		var outer := pos + Vector2(cos(angle), sin(angle)) * radius
		draw_line(inner, outer, burst, 1.4 + alpha, true)



func _military_caption_rect(font: Font, font_size: int) -> Rect2:
	var width := minf(maxf(size.x - 8.0, 1.0), font_size * 11.0)
	var measured := font.get_multiline_string_size(_label, HORIZONTAL_ALIGNMENT_CENTER, width, font_size)
	var left := clampf(_position.x - width * 0.5, 4.0, maxf(4.0, size.x - width - 4.0))
	var top := clampf(_position.y - 16.0 - measured.y, 3.0, maxf(3.0, size.y - measured.y - 3.0))
	return Rect2(Vector2(left, top), Vector2(width, measured.y))


func _trample_caption_rect(font: Font, font_size: int) -> Rect2:
	var extent := font.get_string_size(_label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var inset := Vector2(4.0, 4.0)
	var limit := (size - extent - inset).max(inset)
	var preferred := _position + Vector2(9.0, -20.0 - font.get_ascent(font_size))
	var original := Rect2(preferred.clamp(inset, limit), extent)
	var inverse := get_global_transform_with_canvas().affine_inverse()
	var barriers: Array[Rect2] = [Rect2(_position - Vector2(4, 4), Vector2(8, 8))]
	for popup in get_viewport().get_embedded_subwindows():
		if popup.visible and popup.is_embedded():
			# Include the frame and text outline, in the same coordinates as _draw.
			var frame: Rect2 = inverse * CombatWindowGeometry.decorated_frame(popup)
			barriers.append(frame.grow(4.0))
	var best := original
	var least_overlap := INF
	var candidates := [original.position, Vector2(_position.x - extent.x * 0.5, preferred.y)]
	var below := _position.y + 12.0
	candidates.append(Vector2(preferred.x, below))
	for frame in barriers:
		candidates.append(Vector2(frame.position.x - extent.x, preferred.y))
		candidates.append(Vector2(frame.end.x, preferred.y))
		candidates.append(Vector2(frame.position.x - extent.x, below))
		candidates.append(Vector2(frame.end.x, below))
	for placement: Vector2 in candidates:
		var candidate := Rect2(placement.clamp(inset, limit), extent)
		var overlap := 0.0
		for frame in barriers:
			overlap += candidate.intersection(frame).get_area()
		if overlap < least_overlap:
			best = candidate
			least_overlap = overlap
			if is_zero_approx(overlap):
				break
	return best


func _draw_label(alpha: float) -> void:
	if _label == "":
		return
	var font := get_theme_default_font()
	var label_color := _accent.lightened(0.12)
	label_color.a = clampf(0.28 + alpha * 0.66, 0.0, 1.0)
	if _motion_family in ["military_region_assault", "military_monster_assault"]:
		var font_size := get_theme_default_font_size()
		var bounds := _military_caption_rect(font, font_size)
		var width := bounds.size.x
		var baseline := bounds.position + Vector2(0.0, font.get_ascent(font_size))
		draw_multiline_string_outline(font, baseline, _label, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, -1, 3, Color(0.02, 0.04, 0.07, label_color.a))
		draw_multiline_string(font, baseline, _label, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, -1, label_color)
		return
	if _motion_family == "monster_trample":
		var font_size := get_theme_default_font_size()
		_drawn_trample_caption = _trample_caption_rect(font, font_size)
		var nearest := _position.clamp(_drawn_trample_caption.position, _drawn_trample_caption.end)
		if nearest.distance_to(_position) > 24.0:
			draw_line(_position.move_toward(nearest, 8.0), nearest, label_color, 1.0, true)
		var baseline := _drawn_trample_caption.position + Vector2(0.0, font.get_ascent(font_size))
		draw_string_outline(font, baseline, _label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color(0.02, 0.04, 0.07, label_color.a))
		draw_string(font, baseline, _label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, label_color)
		return
	draw_string(font, _position + Vector2(9.0, -20.0), _short_text(_label, 12), HORIZONTAL_ALIGNMENT_LEFT, 96.0, 11, label_color)


func _draw_arrow_head(from_screen: Vector2, to_screen: Vector2, color: Color, alpha: float, size_scale: float) -> void:
	var offset := to_screen - from_screen
	if offset.length() <= 1.0:
		return
	var forward := offset.normalized()
	var normal := Vector2(-forward.y, forward.x)
	var size_px := 10.0 * size_scale
	var head_color := color
	head_color.a = minf(1.0, 0.34 + alpha * 0.55)
	draw_colored_polygon(PackedVector2Array([
		to_screen,
		to_screen - forward * size_px + normal * size_px * 0.44,
		to_screen - forward * size_px - normal * size_px * 0.44,
	]), head_color)


func _short_text(text: String, max_characters: int) -> String:
	if text.length() <= max_characters:
		return text
	return text.left(maxi(1, max_characters - 1)) + "..."


func _as_vector2(value: Variant) -> Vector2:
	if value is Vector2:
		return value as Vector2
	if value is Array and (value as Array).size() >= 2:
		return Vector2(float((value as Array)[0]), float((value as Array)[1]))
	if value is Dictionary:
		var dict := value as Dictionary
		return Vector2(float(dict.get("x", 0.0)), float(dict.get("y", 0.0)))
	return Vector2.ZERO


func _motion_mode() -> String:
	if _instant_test_mode:
		return "INSTANT_TEST_MODE"
	return "REDUCED_MOTION" if _reduced_motion else "FULL_MOTION"


func _policy_duration(full_seconds: float) -> float:
	if _instant_test_mode:
		return 0.01
	return minf(full_seconds, 0.22) if _reduced_motion else full_seconds
