extends RefCounted
class_name V076PlayerIdentityVisuals
## Public-only visual identity palette + geometric emblem contours for players.
## Strictly neutral for anonymous facilities, anonymous cards, and anonymous actions.
## Never reads or infers private ownership.

const LOCAL_COMMANDER_AVATAR_PATH := "res://assets/art/ui/avatars/local_commander_avatar.svg"

const NEUTRAL_COLOR := Color("#8b9db0")
const NEUTRAL_COLOR_HEX := "#8b9db0"
const NEUTRAL_EMBLEM := "neutral_ring"

const SEAT_SPECS: Array[Dictionary] = [
	{"color_hex": "#38bdf8", "emblem": "diamond", "code": "P1"},
	{"color_hex": "#f59e0b", "emblem": "chevron", "code": "P2"},
	{"color_hex": "#fb7185", "emblem": "hex", "code": "P3"},
	{"color_hex": "#34d399", "emblem": "shield", "code": "P4"},
	{"color_hex": "#c084fc", "emblem": "star", "code": "P5"},
	{"color_hex": "#fb923c", "emblem": "bars", "code": "P6"},
	{"color_hex": "#818cf8", "emblem": "crown", "code": "P7"},
	{"color_hex": "#f472b6", "emblem": "cross", "code": "P8"},
]

static var _cached_avatar_texture: Texture2D = null


static func local_avatar_texture() -> Texture2D:
	if _cached_avatar_texture != null:
		return _cached_avatar_texture
	if ResourceLoader.exists(LOCAL_COMMANDER_AVATAR_PATH):
		var loaded := load(LOCAL_COMMANDER_AVATAR_PATH)
		if loaded is Texture2D:
			_cached_avatar_texture = loaded as Texture2D
			return _cached_avatar_texture
	var image := Image.new()
	if image.load(ProjectSettings.globalize_path(LOCAL_COMMANDER_AVATAR_PATH)) == OK:
		_cached_avatar_texture = ImageTexture.create_from_image(image)
		return _cached_avatar_texture
	return null


static func seat_visual(seat_index: int) -> Dictionary:
	if seat_index < 0:
		return neutral_visual()
	var spec: Dictionary = SEAT_SPECS[seat_index % SEAT_SPECS.size()]
	var hex := str(spec.get("color_hex", NEUTRAL_COLOR_HEX))
	return {
		"is_anonymous": false,
		"seat_index": seat_index,
		"color_hex": hex,
		"color": Color(hex),
		"emblem": str(spec.get("emblem", "diamond")),
		"code": str(spec.get("code", "P%d" % (seat_index + 1))),
	}


static func neutral_visual() -> Dictionary:
	return {
		"is_anonymous": true,
		"seat_index": -1,
		"color_hex": NEUTRAL_COLOR_HEX,
		"color": NEUTRAL_COLOR,
		"emblem": NEUTRAL_EMBLEM,
		"code": "",
		"display_alias": "",
		"is_local_player": false,
	}


static func is_anonymous_owner_id(owner_public_id: String, anonymous_flag: bool = false, owner_hidden: bool = false) -> bool:
	if anonymous_flag or owner_hidden:
		return true
	var clean := owner_public_id.strip_edges().to_lower()
	if clean.is_empty():
		return true
	return clean == "anonymous" or clean == "unknown" or clean == "hidden" or clean.begins_with("anon")


static func build_public_roster_map(roster: Array, alias_resolver: Callable = Callable()) -> Dictionary:
	var map := {}
	for idx in range(roster.size()):
		var row_variant: Variant = roster[idx]
		if not (row_variant is Dictionary):
			continue
		var row := row_variant as Dictionary
		var player_id := str(row.get("player_id", row.get("actor_id", ""))).strip_edges()
		if is_anonymous_owner_id(player_id):
			continue
		var seat_index := int(row.get("public_order_index", idx))
		var is_local := bool(row.get("is_local_player", false))
		var alias := ""
		if alias_resolver.is_valid():
			alias = str(alias_resolver.call(row))
		if alias.is_empty():
			alias = TranslationServer.translate("你") if is_local else (TranslationServer.translate("席位 %d") % (seat_index + 1))
		var vis := seat_visual(seat_index)
		vis["player_id"] = player_id
		vis["is_local_player"] = is_local
		vis["display_alias"] = alias
		map[player_id] = vis
	return map


static func resolve_public_owner(
	owner_public_id: String,
	public_roster_map: Dictionary,
	anonymous_flag: bool = false,
	owner_hidden: bool = false
) -> Dictionary:
	if is_anonymous_owner_id(owner_public_id, anonymous_flag, owner_hidden):
		return neutral_visual()
	var key := owner_public_id.strip_edges()
	if public_roster_map.has(key) and public_roster_map[key] is Dictionary:
		return (public_roster_map[key] as Dictionary).duplicate(true)
	return neutral_visual()


static func draw_emblem(
	canvas: CanvasItem,
	center: Vector2,
	radius: float,
	emblem_kind: String,
	fill: Color,
	stroke: Color = Color("#fff7e2"),
	stroke_width: float = 1.25
) -> void:
	if canvas == null or radius <= 1.0:
		return
	var r := radius
	match emblem_kind:
		"diamond":
			var pts := PackedVector2Array([
				center + Vector2(0.0, -r),
				center + Vector2(r * 0.85, 0.0),
				center + Vector2(0.0, r),
				center + Vector2(-r * 0.85, 0.0),
			])
			canvas.draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			canvas.draw_polyline(pts, stroke, stroke_width, true)
		"chevron":
			var pts := PackedVector2Array([
				center + Vector2(0.0, -r),
				center + Vector2(r * 0.92, r * 0.72),
				center + Vector2(0.0, r * 0.22),
				center + Vector2(-r * 0.92, r * 0.72),
			])
			canvas.draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			canvas.draw_polyline(pts, stroke, stroke_width, true)
		"hex":
			var pts := PackedVector2Array()
			for i in range(6):
				var a := -PI * 0.5 + TAU * float(i) / 6.0
				pts.append(center + Vector2(cos(a) * r, sin(a) * r))
			canvas.draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			canvas.draw_polyline(pts, stroke, stroke_width, true)
		"shield":
			var pts := PackedVector2Array([
				center + Vector2(-r * 0.82, -r * 0.82),
				center + Vector2(r * 0.82, -r * 0.82),
				center + Vector2(r * 0.76, r * 0.14),
				center + Vector2(0.0, r),
				center + Vector2(-r * 0.76, r * 0.14),
			])
			canvas.draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			canvas.draw_polyline(pts, stroke, stroke_width, true)
		"star":
			var pts := PackedVector2Array()
			for i in range(8):
				var a := -PI * 0.5 + TAU * float(i) / 8.0
				var rr := r if (i % 2 == 0) else r * 0.44
				pts.append(center + Vector2(cos(a) * rr, sin(a) * rr))
			canvas.draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			canvas.draw_polyline(pts, stroke, stroke_width, true)
		"bars":
			var left_rect := Rect2(center + Vector2(-r * 0.78, -r * 0.76), Vector2(r * 0.58, r * 1.52))
			var right_rect := Rect2(center + Vector2(r * 0.20, -r * 0.76), Vector2(r * 0.58, r * 1.52))
			canvas.draw_rect(left_rect, fill, true)
			canvas.draw_rect(left_rect, stroke, false, stroke_width)
			canvas.draw_rect(right_rect, fill, true)
			canvas.draw_rect(right_rect, stroke, false, stroke_width)
		"crown":
			var pts := PackedVector2Array([
				center + Vector2(-r * 0.88, r * 0.68),
				center + Vector2(-r * 0.88, -r * 0.58),
				center + Vector2(-r * 0.34, -r * 0.05),
				center + Vector2(0.0, -r * 0.86),
				center + Vector2(r * 0.34, -r * 0.05),
				center + Vector2(r * 0.88, -r * 0.58),
				center + Vector2(r * 0.88, r * 0.68),
			])
			canvas.draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			canvas.draw_polyline(pts, stroke, stroke_width, true)
		"cross":
			var w := r * 0.42
			var h_rect := Rect2(center + Vector2(-r * 0.86, -w), Vector2(r * 1.72, w * 2.0))
			var v_rect := Rect2(center + Vector2(-w, -r * 0.86), Vector2(w * 2.0, r * 1.72))
			canvas.draw_rect(h_rect, fill, true)
			canvas.draw_rect(v_rect, fill, true)
			canvas.draw_rect(h_rect, stroke, false, stroke_width * 0.9)
			canvas.draw_rect(v_rect, stroke, false, stroke_width * 0.9)
		_:
			canvas.draw_circle(center, r * 0.78, Color("#182738", 0.92))
			canvas.draw_arc(center, r * 0.78, 0.0, TAU, 16, NEUTRAL_COLOR, stroke_width, true)


static func draw_emblem_badge(
	canvas: CanvasItem,
	center: Vector2,
	badge_radius: float,
	visual: Dictionary
) -> void:
	if canvas == null or badge_radius <= 1.0:
		return
	var is_anon := bool(visual.get("is_anonymous", true))
	var col := visual.get("color", NEUTRAL_COLOR) as Color
	var emblem := str(visual.get("emblem", NEUTRAL_EMBLEM))
	canvas.draw_circle(center, badge_radius + 1.2, Color(0.02, 0.05, 0.11, 0.90))
	if is_anon:
		canvas.draw_arc(center, badge_radius, 0.0, TAU, 18, NEUTRAL_COLOR, 1.2, true)
		canvas.draw_circle(center, badge_radius * 0.34, NEUTRAL_COLOR)
		return
	canvas.draw_arc(center, badge_radius, 0.0, TAU, 18, col, 1.5, true)
	draw_emblem(canvas, center, badge_radius * 0.76, emblem, col, Color("#fff7e2"), 1.1)
