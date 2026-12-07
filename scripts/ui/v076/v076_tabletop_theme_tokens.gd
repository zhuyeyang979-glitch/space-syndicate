extends RefCounted
class_name V076TabletopThemeTokens

## Shared visual tokens for the 'Sci-Fi Tabletop x Nautical Star Chart' aesthetic.
## Presentation-only style factory; zero gameplay or authority ownership.

const BG_ABYSS := Color("#070e1a")
const BG_CHART_DEEP := Color("#0b1526")
const BG_SURFACE := Color("#101d30")
const BG_SURFACE_ELEVATED := Color("#162840")
const BG_CARD_STOCK := Color("#111f34")

const BRASS_BRIGHT := Color("#f5d68a")
const BRASS_GOLD := Color("#e5b55a")
const BRASS_MUTED := Color("#9e7e42")
const BRASS_SUBTLE := Color(0.898, 0.710, 0.353, 0.32)

const CHART_CYAN := Color("#56c6d8")
const CHART_TEAL := Color("#2c7c8e")
const CHART_BORDER := Color("#2e4863")
const CHART_BORDER_QUIET := Color("#21354a")

const INK_IVORY := Color("#f5f0e6")
const INK_SECONDARY := Color("#b8c7d8")
const INK_MUTED := Color("#7d92a8")
const INK_DISABLED := Color("#556678")

const HAZARD_CORAL := Color("#f06449")
const HAZARD_AMBER := Color("#f59e0b")
const SIGNAL_EMERALD := Color("#4fd199")


static func panel_style(
	bg: Color = BG_SURFACE,
	border: Color = CHART_BORDER,
	border_width: int = 1,
	radius: int = 8,
	shadow_px: int = 10,
	pad_h: float = 12.0,
	pad_v: float = 10.0
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	if shadow_px > 0:
		style.shadow_color = Color(0.01, 0.03, 0.07, 0.48)
		style.shadow_size = shadow_px
		style.shadow_offset = Vector2(0.0, maxf(2.0, float(shadow_px) * 0.4))
	style.content_margin_left = pad_h
	style.content_margin_right = pad_h
	style.content_margin_top = pad_v
	style.content_margin_bottom = pad_v
	return style


static func focus_ring_style(radius: int = 7, color: Color = BRASS_BRIGHT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = color
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.expand_margin_left = 2.0
	style.expand_margin_right = 2.0
	style.expand_margin_top = 2.0
	style.expand_margin_bottom = 2.0
	return style


static func hero_cta_style(state: String) -> StyleBoxFlat:
	var fill := Color("#2b2111")
	var border := BRASS_GOLD
	var shadow := 14
	match state:
		"hover":
			fill = Color("#3b2d16")
			border = BRASS_BRIGHT
			shadow = 18
		"pressed":
			fill = Color("#1f170c")
			border = BRASS_BRIGHT
			shadow = 6
		"disabled":
			fill = Color("#131c29")
			border = CHART_BORDER_QUIET
			shadow = 0
	var style := panel_style(fill, border, 2, 8, shadow, 18.0, 12.0)
	if state == "hover":
		style.shadow_color = Color(0.898, 0.710, 0.353, 0.24)
	return style


static func subtle_button_style(state: String, accent: Color = CHART_CYAN, radius: int = 6) -> StyleBoxFlat:
	var fill := Color(BG_SURFACE.r, BG_SURFACE.g, BG_SURFACE.b, 0.86)
	var border := CHART_BORDER
	match state:
		"hover":
			fill = BG_SURFACE_ELEVATED.lerp(accent, 0.14)
			fill.a = 0.96
			border = BRASS_GOLD.lerp(accent, 0.35)
		"pressed":
			fill = BG_CHART_DEEP.lerp(accent, 0.12)
			border = BRASS_BRIGHT
		"disabled":
			fill = Color(BG_CHART_DEEP.r, BG_CHART_DEEP.g, BG_CHART_DEEP.b, 0.62)
			border = CHART_BORDER_QUIET
	return panel_style(fill, border, 1, radius, 0, 12.0, 7.0)


static func apply_button_skin(button: Button, accent: Color = CHART_CYAN, hero: bool = false, font_size: int = 14) -> void:
	if button == null:
		return
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if hero:
		button.add_theme_stylebox_override("normal", hero_cta_style("normal"))
		button.add_theme_stylebox_override("hover", hero_cta_style("hover"))
		button.add_theme_stylebox_override("pressed", hero_cta_style("pressed"))
		button.add_theme_stylebox_override("disabled", hero_cta_style("disabled"))
		button.add_theme_stylebox_override("focus", focus_ring_style(9, BRASS_BRIGHT))
		button.add_theme_color_override("font_color", Color("#fffaf0"))
		button.add_theme_color_override("font_hover_color", Color("#ffffff"))
		button.add_theme_color_override("font_pressed_color", BRASS_BRIGHT)
		button.add_theme_color_override("font_disabled_color", INK_DISABLED)
	else:
		button.add_theme_stylebox_override("normal", subtle_button_style("normal", accent))
		button.add_theme_stylebox_override("hover", subtle_button_style("hover", accent))
		button.add_theme_stylebox_override("pressed", subtle_button_style("pressed", accent))
		button.add_theme_stylebox_override("disabled", subtle_button_style("disabled", accent))
		button.add_theme_stylebox_override("focus", focus_ring_style(7, BRASS_BRIGHT))
		button.add_theme_color_override("font_color", INK_IVORY)
		button.add_theme_color_override("font_hover_color", Color("#ffffff"))
		button.add_theme_color_override("font_pressed_color", BRASS_BRIGHT)
		button.add_theme_color_override("font_disabled_color", INK_DISABLED)
	button.add_theme_font_size_override("font_size", font_size)
