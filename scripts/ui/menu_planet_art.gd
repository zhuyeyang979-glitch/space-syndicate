extends Control
class_name SpaceSyndicateMenuPlanetArt

const COVER_ART_TEXTURE: Texture2D = preload("res://assets/art/ui/cover/space_syndicate_cover_key_art.png")

var accent: Color = Color("#e5b55a")
var _elapsed := 0.0
var _reduced_motion := false


func _ready() -> void:
	custom_minimum_size = Vector2(300, 210)
	_sync_motion_preference()
	set_process(not _reduced_motion)


func set_art(data: Dictionary) -> void:
	var value: Variant = data.get("accent", accent)
	if value is Color:
		accent = value as Color
	if data.has("reduced_motion"):
		_reduced_motion = bool(data.get("reduced_motion", false))
	else:
		_sync_motion_preference()
	set_process(not _reduced_motion)
	queue_redraw()


func _sync_motion_preference() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://presentation_settings.cfg") == OK:
		_reduced_motion = bool(cfg.get_value("presentation", "reduced_motion", false))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_elapsed += delta
	queue_redraw()


func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#070e1a"), true)
	if COVER_ART_TEXTURE != null:
		var cover_rect := _cover_aspect_rect(COVER_ART_TEXTURE.get_size(), size)
		draw_texture_rect(COVER_ART_TEXTURE, cover_rect, false)
		_draw_live_nautical_accents(cover_rect)


func _cover_aspect_rect(tex_size: Vector2, view_size: Vector2) -> Rect2:
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return Rect2(Vector2.ZERO, view_size)
	var scale_factor := maxf(view_size.x / tex_size.x, view_size.y / tex_size.y)
	var drawn_size := tex_size * scale_factor
	var offset := (view_size - drawn_size) * 0.5
	return Rect2(offset, drawn_size)


func _draw_live_nautical_accents(cover_rect: Rect2) -> void:
	# Subtle alive astrolabe sweep & traveling golden cargo beacons matching the cover's exact planet coordinates.
	var planet_center := cover_rect.position + Vector2(cover_rect.size.x * 0.365, cover_rect.size.y * 0.51)
	var planet_r := cover_rect.size.y * (352.0 / 1080.0)
	var phase := 0.0 if _reduced_motion else _elapsed

	# Slowly drifting outer brass astrolabe arc segment
	var arc_r := planet_r * 1.19
	var base_angle := -0.45 + phase * 0.055
	var brass_sweep := Color(0.953, 0.812, 0.478, 0.42)
	draw_arc(planet_center, arc_r, base_angle, base_angle + 0.52, 28, brass_sweep, 1.8, true)
	draw_arc(planet_center, arc_r, base_angle + PI, base_angle + PI + 0.38, 22, Color(0.337, 0.776, 0.847, 0.34), 1.4, true)
	var needle_pt := planet_center + Vector2.from_angle(base_angle + 0.52) * arc_r
	draw_circle(needle_pt, 2.8, Color(0.98, 0.88, 0.62, 0.85))

	# Two subtle glowing cargo shuttles gliding along the cover's primary nautical shipping arcs
	var sx := cover_rect.size.x / 1920.0
	var sy := cover_rect.size.y / 1080.0
	var p_factory := planet_center + Vector2(-182.0 * sx, -112.0 * sy)
	var p_market_top := planet_center + Vector2(148.0 * sx, -142.0 * sy)
	var p_market_bot := planet_center + Vector2(108.0 * sx, 58.0 * sy)

	_draw_arc_cargo_spark(p_factory, p_market_top, -94.0 * sy, fposmod(phase * 0.14 + 0.18, 1.0), Color("#f6d788"))
	_draw_arc_cargo_spark(p_factory, p_market_bot, 76.0 * sy, fposmod(phase * 0.11 + 0.62, 1.0), Color("#6be0f0"))


func _draw_arc_cargo_spark(p0: Vector2, p1: Vector2, lift: float, t: float, col: Color) -> void:
	var delta := p1 - p0
	var dist := maxf(1.0, delta.length())
	var normal := Vector2(-delta.y, delta.x) / dist
	var ctrl := (p0 + p1) * 0.5 + normal * lift
	var pos := _quad_bezier(p0, ctrl, p1, t)
	var tail := _quad_bezier(p0, ctrl, p1, maxf(0.0, t - 0.06))
	var fade := sin(clampf(t, 0.0, 1.0) * PI)
	if fade <= 0.05:
		return
	draw_line(tail, pos, Color(col.r, col.g, col.b, 0.55 * fade), 2.4, true)
	draw_circle(pos, 6.2, Color(col.r, col.g, col.b, 0.24 * fade))
	draw_circle(pos, 2.8, Color(1.0, 0.98, 0.90, 0.92 * fade))


func _quad_bezier(p0: Vector2, ctrl: Vector2, p1: Vector2, t: float) -> Vector2:
	var inv := 1.0 - t
	return inv * inv * p0 + 2.0 * inv * t * ctrl + t * t * p1
