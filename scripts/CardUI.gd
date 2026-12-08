extends Control
class_name CardUI

signal card_double_clicked(card_data: Dictionary)
signal card_clicked(card_data: Dictionary)

@export var cost_text: String = "3"
@export var card_name: String = "轨道融资"
@export_multiline var effect_text: String = "提升一座城市的现金流。"
@export var card_type: String = "经济"
@export var stats_text: String = "I"
@export var accent_color: Color = Color(0.45, 0.65, 0.95, 1.0)
@export var presentation_mode: String = "full"

const PlayerActionFeedback := preload("res://scripts/ui/v076/v076_player_action_feedback.gd")
const PRESENTATION_MINI_HAND := "mini_hand"
const PRESENTATION_DOCK_MINI := "dock_mini"
const READABLE_PROFILE_META := &"v076_readable_card_profile"
const PRESENTATION_INSPECTOR_FULL := "inspector_full"
const PRESENTATION_CODEX_FULL := "codex_full"
const CARD_FEEL_V3_STATE_KEYS := ["hovered", "selected", "dragging", "pressed", "returning", "disabled", "drop_valid", "drop_invalid", "resolving"]
const DEFAULT_CARD_THEME: Theme = preload("res://themes/GameTheme.tres")
const PREMIUM_CARD_THEME: Theme = preload("res://themes/CardUISkinLabTheme.tres")
const PRESENTATION_ASSET_CATALOG: CardIllustrationCatalogResource = preload("res://resources/presentation/alpha01_card_illustration_catalog.tres")
const ALLOWED_ILLUSTRATION_PREFIXES := [
	"res://assets/art/cards/",
	"res://assets/third_party/game_icons_ccby/",
	"res://assets/third_party/superpowers_cc0/",
]

var _dock_name_in_rows := false
var _dock_detail_hint: Label
var _readable_profile := false
var _image_first_mode := false
var _image_first_status_pill: Label
var _image_first_title_ribbon: PanelContainer
var _image_first_title_label: Label
var _card_data: Dictionary = {}
var _interaction_state: Dictionary = {
	"hovered": false,
	"selected": false,
	"dragging": false,
	"pressed": false,
	"returning": false,
	"disabled": false,
	"drop_valid": true,
	"drop_invalid": false,
	"resolving": false,
}

@onready var cost_label: Label = %CostLabel
@onready var name_label: Label = %NameLabel
@onready var commercial_frame_texture: NinePatchRect = get_node_or_null("%CommercialFrameTexture") as NinePatchRect
@onready var commercial_accent_strip: ColorRect = get_node_or_null("%CommercialAccentStrip") as ColorRect
@onready var route_glyph_badge: PanelContainer = get_node_or_null("%RouteGlyphBadge") as PanelContainer
@onready var route_glyph_label: Label = get_node_or_null("%RouteGlyphLabel") as Label
@onready var art_panel: PanelContainer = %ArtPanel
@onready var art_view: Control = get_node_or_null("%ArtView") as Control
@onready var illustration_layer: SpaceSyndicateCardIllustrationLayer = get_node_or_null("%IllustrationLayer") as SpaceSyndicateCardIllustrationLayer
@onready var art_label: Label = %ArtLabel
@onready var keyword_chip_rail: HFlowContainer = %KeywordChipRail
@onready var effect_label: Label = %EffectLabel
@onready var type_label: Label = %TypeLabel
@onready var stat_label: Label = %StatLabel

func set_readable_profile(enabled: bool) -> void:
	if enabled == _readable_profile:
		_sync_readable_profile_marker()
		return
	_readable_profile = enabled
	_sync_readable_profile_marker()
	if not is_node_ready():
		return
	# The semantic wrapper may have installed its complete authorized tooltip.
	# Rebuilding presentation must not replace that text with the base face hint.
	var authorized_tooltip := tooltip_text
	_apply_data()
	tooltip_text = authorized_tooltip


func readable_profile_enabled() -> bool:
	return _readable_profile and _is_dock_mini_card() and not _image_first_mode


func set_image_first_mode(enabled: bool) -> void:
	if enabled == _image_first_mode:
		set_meta("v076_image_first_mode", image_first_mode_enabled())
		return
	_image_first_mode = enabled
	set_meta("v076_image_first_mode", image_first_mode_enabled())
	_sync_readable_profile_marker()
	if not is_node_ready():
		return
	var authorized_tooltip := tooltip_text
	_apply_data()
	tooltip_text = authorized_tooltip


func image_first_mode_enabled() -> bool:
	return _image_first_mode and _is_dock_mini_card()


func _sync_readable_profile_marker() -> void:
	var enabled := readable_profile_enabled()
	if enabled:
		set_meta(READABLE_PROFILE_META, true)
	else:
		remove_meta(READABLE_PROFILE_META)
	var wrapper := get_parent()
	if wrapper != null and wrapper.has_method("card_face"):
		if enabled:
			wrapper.set_meta(READABLE_PROFILE_META, true)
		else:
			wrapper.remove_meta(READABLE_PROFILE_META)


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_make_descendants_mouse_transparent()
	_apply_data()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_apply_density_for_size()
	elif what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and not _card_data.is_empty():
		var wrapper := get_parent()
		var preserve_wrapper_tooltip := wrapper != null and wrapper.has_method("card_face")
		var authorized_tooltip := tooltip_text
		_apply_data()
		if preserve_wrapper_tooltip and not authorized_tooltip.is_empty():
			tooltip_text = authorized_tooltip


func set_card_data(data: Dictionary) -> void:
	_card_data = data.duplicate(true)
	cost_text = str(data.get("cost", data.get("price", data.get("play_cost", cost_text))))
	card_name = str(data.get("name", card_name))
	effect_text = str(data.get("effect", data.get("text", data.get("description", effect_text))))
	card_type = str(data.get("type", data.get("category", card_type)))
	stats_text = str(data.get("rank", data.get("stats", stats_text)))
	presentation_mode = str(data.get("presentation", data.get("display_mode", presentation_mode)))
	if data.has("accent") and data["accent"] is Color:
		accent_color = data["accent"]
	elif data.has("accent") and data["accent"] is String and str(data["accent"]).begins_with("#"):
		accent_color = Color(str(data["accent"]))
	else:
		accent_color = _accent_for_type(card_type)
	_apply_data()


func _make_descendants_mouse_transparent() -> void:
	for child in get_children():
		_set_descendant_mouse_filter_recursive(child)


func _set_descendant_mouse_filter_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_set_descendant_mouse_filter_recursive(child)


func get_card_data() -> Dictionary:
	return _card_data.duplicate(true)


func set_interaction_state(state: Dictionary) -> void:
	var previous_border := _interaction_border_width()
	_interaction_state = {
		"hovered": bool(state.get("hovered", false)),
		"selected": bool(state.get("selected", false)),
		"dragging": bool(state.get("dragging", false)),
		"pressed": bool(state.get("pressed", false)),
		"returning": bool(state.get("returning", false)),
		"disabled": bool(state.get("disabled", false)),
		"drop_valid": bool(state.get("drop_valid", true)),
		"drop_invalid": bool(state.get("drop_invalid", false)),
		"resolving": bool(state.get("resolving", false)),
		"tokens": state.get("tokens", []),
	}
	set_meta("card_interaction_state", _interaction_state.duplicate(true))
	set_meta("card_visual_state", _card_visual_state_label())
	_apply_frame_style()
	if image_first_mode_enabled():
		_update_image_first_status_pill()
	var fit_border: bool = _card_data.get("owned_inventory_face") == true or _card_data.has("starter_face_effect") or readable_profile_enabled()
	if previous_border != _interaction_border_width() and fit_border and _is_dock_mini_card() and size.y <= 156.0:
		_apply_density_for_size()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			if mouse_event.double_click:
				card_double_clicked.emit(get_card_data())
			else:
				card_clicked.emit(get_card_data())
			accept_event()


func _apply_data() -> void:
	if not is_node_ready():
		return
	_sync_readable_profile_marker()
	theme = PREMIUM_CARD_THEME if _is_premium_skin() else DEFAULT_CARD_THEME
	var display_type := _player_facing_type_label(card_type)
	var hand_mini := _is_mini_hand_card()
	var dock_mini := _is_dock_mini_card()
	var inspector_full := _is_inspector_full_card()
	var owned_goods: bool = dock_mini and _card_data.get("owned_inventory_face") == true
	var type_glyph := tr("货", &"owned_goods") if owned_goods else _card_type_glyph(display_type)
	# A production hand card has a narrow header. Runtime cost descriptions can
	# be explanatory sentences (for example, "现金 4；打出免费"); putting that
	# whole sentence in the cost badge makes the HBox consume the name column and
	# leaves the card looking blank/garbled. Keep the full source value for the
	# tooltip and inspector, but use one compact, typed token in hand density.
	cost_label.text = _compact_cost_text() if (hand_mini or _is_codex_full_card()) else cost_text
	cost_label.tooltip_text = tr(cost_text)
	name_label.text = _short_card_text(card_name, 12) if hand_mini else card_name
	effect_label.text = _dock_effect_line() if dock_mini else (_mini_effect_line() if hand_mini else (_inspector_full_effect_text() if inspector_full else effect_text))
	type_label.text = display_type if dock_mini else (_mini_route_text(display_type) if hand_mini else (_inspector_full_route_text(display_type) if inspector_full else display_type))
	if owned_goods:
		type_label.text = card_type
	var starter_mini := dock_mini and card_type == "起始设施牌"
	if starter_mini:
		type_label.text = tr("起始", &"compact_starter_card")
	type_label.tooltip_text = tr(card_type) if starter_mini else (_mini_route_text(display_type) if hand_mini else tr(display_type))
	stat_label.text = _mini_rank_text() if hand_mini else stats_text
	if route_glyph_label != null:
		route_glyph_label.text = type_glyph
		route_glyph_label.tooltip_text = tr("牌型：%s") % tr(display_type)
	if route_glyph_badge != null:
		route_glyph_badge.tooltip_text = tr("牌型：%s") % tr(display_type)
	tooltip_text = "%s\n%s\n%s" % [tr(card_name), tr(display_type), tr(effect_text)]
	art_label.text = _mini_status_text() if hand_mini else (_inspector_status_text() if inspector_full else _art_hint_for_type(card_type))
	_apply_card_art(display_type, hand_mini)
	if art_view != null:
		art_label.text = _short_card_text(_mini_status_text(), 10) if hand_mini else ""
	# Dedicated miniature semantics are in the existing rows, not on the art.
	art_label.visible = not dock_mini
	if dock_mini:
		art_label.text = ""
	_render_keyword_chips(hand_mini, inspector_full)
	_make_descendants_mouse_transparent()
	set_meta("card_presentation_spec", _presentation_spec())
	set_meta("card_primary_action_label", _primary_action_label())
	set_meta("card_type_glyph", type_glyph)
	_apply_density_for_size()
	_apply_frame_style()


func _apply_frame_style() -> void:
	if not is_node_ready():
		return
	var state_accent := _interaction_accent()
	var state_border_width := _interaction_border_width()
	var is_selected := bool(_interaction_state.get("selected", false))
	var is_hovered := bool(_interaction_state.get("hovered", false))
	var is_disabled := bool(_interaction_state.get("disabled", false))
	var frame := get_node_or_null("CardFrame") as PanelContainer
	if frame != null:
		var frame_style := StyleBoxFlat.new()
		var base_fill := Color("#111f34") if not is_disabled else Color("#09111e")
		frame_style.bg_color = base_fill.lerp(state_accent, minf(0.24, _interaction_fill_weight() + 0.06))
		var brass_edge := Color("#f5d68a") if (is_selected or is_hovered) else Color("#7d6c48").lerp(state_accent, 0.58)
		frame_style.border_color = Color("#2e4054") if is_disabled else brass_edge
		frame_style.border_width_left = state_border_width
		frame_style.border_width_right = state_border_width
		frame_style.border_width_top = maxi(state_border_width, 3 if not is_disabled else 1)
		frame_style.border_width_bottom = state_border_width
		frame_style.set_corner_radius_all(9)
		frame_style.shadow_color = Color(0.898, 0.710, 0.353, 0.30) if is_selected else Color(0.0, 0.02, 0.06, 0.72)
		frame_style.shadow_size = 16 if is_selected else (13 if is_hovered else 9)
		frame_style.shadow_offset = Vector2(0, 2 if is_selected else 5)
		frame.add_theme_stylebox_override("panel", frame_style)
	_apply_commercial_frame_texture()
	if commercial_accent_strip != null:
		commercial_accent_strip.visible = true
		commercial_accent_strip.color = state_accent.lightened(0.14) if not is_disabled else Color("#334155")
	var art_style := StyleBoxFlat.new()
	art_style.bg_color = Color("#0a1424").lerp(state_accent, 0.28 if _is_mini_hand_card() else 0.22)
	art_style.border_color = Color(state_accent.r, state_accent.g, state_accent.b, 0.78)
	art_style.set_border_width_all(1)
	art_style.set_corner_radius_all(6)
	art_panel.add_theme_stylebox_override("panel", art_style)
	var cost_badge := get_node_or_null("CardFrame/CardMargin/CardRows/Header/CostBadge") as PanelContainer
	if cost_badge != null:
		var cost_style := StyleBoxFlat.new()
		cost_style.bg_color = Color("#1d170c").lerp(state_accent, 0.22)
		cost_style.border_color = Color("#e5b55a").lerp(state_accent, 0.35)
		cost_style.set_border_width_all(1)
		cost_style.set_corner_radius_all(5)
		cost_badge.add_theme_stylebox_override("panel", cost_style)
	if route_glyph_badge != null:
		var glyph_style := StyleBoxFlat.new()
		glyph_style.bg_color = Color("#0c1829").lerp(state_accent, 0.36)
		glyph_style.border_color = Color("#f5d68a").lerp(state_accent, 0.5)
		glyph_style.set_border_width_all(1)
		glyph_style.set_corner_radius_all(6)
		route_glyph_badge.add_theme_stylebox_override("panel", glyph_style)
	modulate = Color(0.56, 0.63, 0.72, 0.78) if is_disabled else Color.WHITE


func _apply_commercial_frame_texture() -> void:
	if commercial_frame_texture == null:
		return
	var frame_key := StringName(str(_card_data.get("card_frame_key", "")).strip_edges())
	var texture := PRESENTATION_ASSET_CATALOG.resource_for_asset_key(frame_key) as Texture2D \
		if frame_key != StringName() else null
	commercial_frame_texture.texture = texture
	commercial_frame_texture.visible = texture != null
	commercial_frame_texture.modulate = _commercial_frame_tint(frame_key)
	if commercial_accent_strip != null:
		commercial_accent_strip.visible = frame_key != StringName()
		commercial_accent_strip.color = accent_color
	set_meta("commercial_card_frame_key", str(frame_key))
	set_meta("commercial_card_frame_active", texture != null)


func _commercial_frame_tint(frame_key: StringName) -> Color:
	match frame_key:
		&"card.frame.normal":
			return Color("#263445")
		&"card.frame.commodity":
			return Color("#98a3b3")
		&"card.frame.bound_action":
			return Color("#111c2d")
	return Color.WHITE


func _apply_density_for_size() -> void:
	if not is_node_ready():
		return
	var hand_mini := _is_mini_hand_card()
	var dock_mini := _is_dock_mini_card()
	var inspector_full := _is_inspector_full_card()
	var codex_full := _is_codex_full_card()
	var spacious_full := inspector_full or codex_full
	var is_mini_card := hand_mini or (not spacious_full and (size.x <= 94.0 or size.y <= 118.0))
	var compact := is_mini_card or (not spacious_full and (size.x <= 122.0 or size.y <= 150.0))
	var frame := get_node_or_null("CardFrame") as Control
	if frame != null:
		frame.clip_contents = true
	var margin := get_node_or_null("CardFrame/CardMargin") as MarginContainer
	if margin != null:
		var margin_value := 3 if is_mini_card else (9 if codex_full else (8 if inspector_full else (5 if compact else 8)))
		margin.add_theme_constant_override("margin_left", margin_value)
		margin.add_theme_constant_override("margin_top", margin_value)
		margin.add_theme_constant_override("margin_right", margin_value)
		margin.add_theme_constant_override("margin_bottom", margin_value)
	var rows := get_node_or_null("CardFrame/CardMargin/CardRows") as VBoxContainer
	if rows != null:
		rows.add_theme_constant_override("separation", 2 if is_mini_card else (7 if codex_full else (6 if inspector_full else (3 if compact else 6))))
	var cost_badge := get_node_or_null("CardFrame/CardMargin/CardRows/Header/CostBadge") as Control
	if cost_badge != null:
		cost_badge.custom_minimum_size = Vector2(20, 18) if is_mini_card else (Vector2(22, 20) if compact else Vector2(28, 26))
		cost_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if hand_mini else Control.SIZE_FILL
	var header := get_node_or_null("CardFrame/CardMargin/CardRows/Header") as HBoxContainer
	if header != null:
		header.add_theme_constant_override("separation", 3 if hand_mini else (6 if not compact else 4))
	if name_label != null:
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if route_glyph_badge != null:
		route_glyph_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if hand_mini else Control.SIZE_FILL
	if cost_label != null:
		cost_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if hand_mini else Control.SIZE_FILL
	if route_glyph_label != null:
		route_glyph_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if hand_mini else Control.SIZE_FILL
	if route_glyph_badge != null:
		route_glyph_badge.custom_minimum_size = Vector2(18, 18) if is_mini_card else (Vector2(21, 20) if compact else Vector2(24, 26))
	# dock_mini is the production hand face, not a debug thumbnail.  It must
	# retain a readable art cue and semantic rows without requiring Hover.
	# Keep the smaller hand density for narrow cards, but reserve explicit room
	# for the target/legal chips below the art.
	var dock_art_height := clampf(size.y - 108.0, 12.0, 48.0)
	art_panel.custom_minimum_size = Vector2(0, dock_art_height if dock_mini else (30 if hand_mini else (104 if codex_full else (58 if inspector_full else (28 if is_mini_card else (42 if compact else 70))))))
	if keyword_chip_rail != null:
		# The previous dock_mini branch hid every chip, making target and
		# legality hover-only.  Keep a compact two-chip rail; the helper below
		# prioritizes target and state entries from the existing semantic payload.
		keyword_chip_rail.visible = true
		keyword_chip_rail.custom_minimum_size = Vector2(0, 18 if dock_mini else (18 if hand_mini else (22 if compact else 24)))
		keyword_chip_rail.add_theme_constant_override("h_separation", 3 if hand_mini else 4)
		keyword_chip_rail.add_theme_constant_override("v_separation", 1 if hand_mini else 2)
	effect_label.custom_minimum_size = Vector2(0, 16 if dock_mini else (34 if hand_mini else (96 if codex_full else (92 if inspector_full else (34 if is_mini_card else (42 if compact else 58))))))
	effect_label.max_lines_visible = 1 if dock_mini else (3 if hand_mini else (5 if codex_full else (7 if inspector_full else (3 if is_mini_card else (3 if compact else 4)))))
	effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stat_label.custom_minimum_size = Vector2(22, 0) if is_mini_card else (Vector2(26, 0) if compact else Vector2(36, 0))
	var font_size := 10 if hand_mini else (12 if spacious_full else (10 if is_mini_card else (11 if compact else 15)))
	cost_label.add_theme_font_size_override("font_size", font_size)
	if route_glyph_label != null:
		route_glyph_label.add_theme_font_size_override("font_size", font_size)
	name_label.add_theme_font_size_override("font_size", font_size + (2 if dock_mini else (1 if hand_mini else 0)))
	art_label.add_theme_font_size_override("font_size", 8 if hand_mini else font_size)
	effect_label.add_theme_font_size_override("font_size", font_size)
	type_label.add_theme_font_size_override("font_size", font_size)
	type_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if (dock_mini or codex_full) else TextServer.OVERRUN_NO_TRIMMING
	type_label.clip_text = dock_mini or codex_full
	if codex_full and frame != null:
		frame.grow_horizontal = Control.GROW_DIRECTION_END
	stat_label.add_theme_font_size_override("font_size", font_size)
	effect_label.visible = true
	var wrapped_goods_title := false
	if dock_mini and not readable_profile_enabled() and _card_data.get("owned_inventory_face") == true and size.y <= 156.0 and margin != null:
		var title_width := size.x - 2.0 * _interaction_border_width() - margin.get_theme_constant("margin_left") - margin.get_theme_constant("margin_right")
		var font := name_label.get_theme_font(&"font")
		wrapped_goods_title = title_width > 0.0 and font.get_string_size(card_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > title_width
		if wrapped_goods_title and size.y <= 132.0:
			margin.add_theme_constant_override("margin_top", 1)
			margin.add_theme_constant_override("margin_bottom", 1)
	_apply_dock_text_layout(dock_mini, wrapped_goods_title)
	if image_first_mode_enabled():
		_apply_image_first_dock_layout(margin, rows)
		return
	if is_instance_valid(_image_first_status_pill):
		_image_first_status_pill.hide()
	if is_instance_valid(_image_first_title_ribbon):
		_image_first_title_ribbon.hide()
	name_label.show()
	if readable_profile_enabled():
		_apply_readable_dock_layout()
	var starter := dock_mini and _card_data.has("starter_face_effect")
	# A face can be reused after a shorter view or a two-line translated name.
	(type_label.get_parent() as Control).show()
	if starter:
		_apply_starter_dock_layout(margin, rows)
	elif dock_mini and margin != null and rows != null and size.y <= 156.0 and (readable_profile_enabled() or _card_data.get("owned_inventory_face") == true):
		_fit_dock_card_to_height(margin, rows)


func _apply_starter_dock_layout(margin: MarginContainer, rows: VBoxContainer) -> void:
	var restriction := str(_card_data.get("disabled_reason", "")).strip_edges()
	if bool(_card_data.get("disabled", false)) and not restriction.is_empty():
		effect_label.text = PlayerActionFeedback.display_message(restriction, false)
	else:
		effect_label.text = tr(str(_card_data["starter_face_effect"]))
	effect_label.visible = true
	effect_label.max_lines_visible = -1
	effect_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	var available := size.x - 2.0 * _interaction_border_width() - margin.get_theme_constant("margin_left") - margin.get_theme_constant("margin_right")
	var font := effect_label.get_theme_font(&"font")
	var pixels := effect_label.get_theme_font_size("font_size")
	while pixels > 10 and font.get_string_size(effect_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > available:
		pixels -= 1
	effect_label.add_theme_font_size_override("font_size", pixels)
	if available <= 0.0:
		return
	# The normal table already reserves one complete summary row. Its child's
	# HFlow minimum can still describe a zero-width rail during the initial
	# configure/resize. A one-line caption needs no change to vertical layout.
	if not readable_profile_enabled() and font.get_string_size(effect_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x <= available:
		if size.x >= 132.0 and size.y >= 156.0:
			return
	# Keep the real pointer and keyboard detail actions. Only their repeated
	# hint and decorations may yield when the translated essential rows need it.
	var optional_rows: Array[Control] = [_dock_detail_hint, art_panel]
	# Once a translated title wraps, the generic legal action repeats the
	# chooser and full detail. Yield that repetition before hiding rank/type.
	if not bool(_card_data.get("disabled", false)) and _card_data.get("starter_face_effect") == "建造或修复":
		optional_rows.append(effect_label)
	optional_rows.append(type_label.get_parent() as Control)
	_fit_dock_rows_to_height(margin, rows, available, optional_rows, true)


func _fit_dock_card_to_height(margin: MarginContainer, rows: VBoxContainer) -> void:
	var available := size.x - 2.0 * _interaction_border_width() - margin.get_theme_constant("margin_left") - margin.get_theme_constant("margin_right")
	if available <= 0.0 or size.y <= 0.0:
		return
	var optional_rows: Array[Control] = []
	if is_instance_valid(_dock_detail_hint):
		optional_rows.append(_dock_detail_hint)
	optional_rows.append(art_panel)
	_fit_dock_rows_to_height(margin, rows, available, optional_rows, true)


func _measure_dock_rows_deficit(margin: MarginContainer, rows: VBoxContainer, available: float) -> Dictionary:
	var gap := rows.get_theme_constant("separation")
	var required := float(2 * _interaction_border_width() + margin.get_theme_constant("margin_top") + margin.get_theme_constant("margin_bottom"))
	var visible_count := 0
	for child in rows.get_children():
		var row := child as Control
		if row == null or not row.visible:
			continue
		visible_count += 1
		if row == name_label or row == effect_label:
			required += _starter_label_height(row as Label, available)
		elif row == keyword_chip_rail:
			required += _starter_chip_height(available)
		elif row == cost_label.get_parent().get_parent():
			var badge := cost_label.get_parent() as PanelContainer
			var border := badge.get_theme_stylebox("panel").get_minimum_size()
			var glyph := route_glyph_badge.get_combined_minimum_size()
			var cost_width := maxf(1.0, available - glyph.x - row.get_theme_constant("separation") - border.x)
			required += maxf(glyph.y, maxf(badge.custom_minimum_size.y, _starter_label_height(cost_label, cost_width) + border.y))
		else:
			required += row.get_combined_minimum_size().y
	var gaps := maxi(0, visible_count - 1)
	return {"deficit": ceili(required + gaps * gap - size.y), "gaps": gaps, "gap": gap}


func _fit_dock_rows_to_height(margin: MarginContainer, rows: VBoxContainer, available: float, optional_rows: Array[Control], allow_name_step_down: bool) -> void:
	# Preserve the normal layout when it fits. A translated title can acquire
	# a second line from the selected border before the containers settle.
	var measured := _measure_dock_rows_deficit(margin, rows, available)
	var deficit := int(measured["deficit"])
	var gaps := int(measured["gaps"])
	var gap := int(measured["gap"])
	if deficit <= 0:
		return
	if gaps > 0:
		var reduce_gap := mini(gap, ceili(float(deficit) / gaps))
		rows.add_theme_constant_override("separation", gap - reduce_gap)
		gap -= reduce_gap
		deficit -= reduce_gap * gaps
	for edge: StringName in [&"margin_top", &"margin_bottom"]:
		if deficit <= 0:
			return
		var original := margin.get_theme_constant(edge)
		var reclaim := mini(deficit, maxi(0, original - 1))
		margin.add_theme_constant_override(edge, original - reclaim)
		deficit -= reclaim
	if deficit > 0 and art_panel.visible:
		var reclaim := mini(deficit, maxi(0, floori(art_panel.custom_minimum_size.y) - 12))
		art_panel.custom_minimum_size.y -= reclaim
		deficit -= reclaim
	var footer_row := type_label.get_parent() as Control
	var deferred_rows: Array[Control] = []
	for optional: Control in optional_rows:
		if deficit <= 0:
			return
		if (optional == footer_row or optional == effect_label) and allow_name_step_down:
			deferred_rows.append(optional)
			continue
		if is_instance_valid(optional) and optional.visible:
			deficit -= floori(optional.get_combined_minimum_size().y) + gap
			optional.hide()
	# If a multi-word translated title still overflows a compact card after
	# yielding optional decoration, step name font down cleanly before hiding
	# effect/footer rows (keeping readable-dock floor >=12px and compact floor >=11px).
	if allow_name_step_down and deficit > 0:
		var min_name_px := 12 if readable_profile_enabled() else 11
		var name_px := name_label.get_theme_font_size("font_size")
		while name_px > min_name_px:
			name_px -= 1
			name_label.add_theme_font_size_override("font_size", name_px)
			deficit = int(_measure_dock_rows_deficit(margin, rows, available)["deficit"])
			if deficit <= 0:
				return
	for deferred: Control in deferred_rows:
		if deficit <= 0:
			return
		if is_instance_valid(deferred) and deferred.visible:
			deficit -= floori(deferred.get_combined_minimum_size().y) + gap
			deferred.hide()


func _starter_chip_height(width: float) -> float:
	# The rail may still have its earlier width when the face resizes. Its one
	# or two authored badges already expose their individual current minima.
	var content_width := 0.0
	var height := keyword_chip_rail.custom_minimum_size.y
	for child in keyword_chip_rail.get_children():
		var chip := child as Control
		if chip == null or not chip.visible:
			continue
		if content_width > 0.0:
			content_width += keyword_chip_rail.get_theme_constant("h_separation")
		var minimum := chip.get_combined_minimum_size()
		content_width += minimum.x
		height = maxf(height, minimum.y)
	return height if content_width <= width else keyword_chip_rail.get_combined_minimum_size().y


func _starter_label_height(label: Label, width: float) -> float:
	var paragraph := TextParagraph.new()
	paragraph.width = width
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.line_spacing = label.get_theme_constant("line_spacing")
	if label.max_lines_visible > 0:
		paragraph.max_lines_visible = label.max_lines_visible
		paragraph.text_overrun_behavior = label.text_overrun_behavior
	paragraph.add_string(label.tr(label.text), label.get_theme_font("font"), label.get_theme_font_size("font_size"))
	return maxf(label.custom_minimum_size.y, ceilf(paragraph.get_size().y))


func _apply_image_first_dock_layout(margin: MarginContainer, rows: VBoxContainer) -> void:
	# Image-first hand/commodity thumbnails: illustration or commodity icon fills the face.
	# Full name, cost, rules and consequences appear on hover, keyboard focus, or detail click.
	if margin != null:
		margin.add_theme_constant_override("margin_left", 4)
		margin.add_theme_constant_override("margin_right", 4)
		margin.add_theme_constant_override("margin_top", 5)
		margin.add_theme_constant_override("margin_bottom", 4)
	if rows != null:
		rows.add_theme_constant_override("separation", 3)
	var header := get_node_or_null("CardFrame/CardMargin/CardRows/Header") as HBoxContainer
	var cost_badge := get_node_or_null("CardFrame/CardMargin/CardRows/Header/CostBadge") as Control
	if name_label != null:
		name_label.visible = false
	if effect_label != null:
		effect_label.visible = false
	if keyword_chip_rail != null:
		keyword_chip_rail.visible = false
	if is_instance_valid(_dock_detail_hint):
		_dock_detail_hint.visible = false
	if type_label != null and type_label.get_parent() is Control:
		(type_label.get_parent() as Control).visible = false
	if route_glyph_badge != null:
		route_glyph_badge.visible = true
		route_glyph_badge.custom_minimum_size = Vector2(20, 18)
		route_glyph_badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if route_glyph_label != null:
		route_glyph_label.add_theme_font_size_override("font_size", 10)
	if cost_badge != null:
		var compact_cost := _compact_cost_text()
		if cost_label != null:
			cost_label.text = compact_cost
			cost_label.autowrap_mode = TextServer.AUTOWRAP_OFF
			cost_label.clip_text = false
			cost_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
			cost_label.max_lines_visible = 1
			cost_label.add_theme_font_size_override("font_size", 10)
		cost_badge.visible = true
		cost_badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var cost_width := 40.0 if compact_cost.length() >= 3 else 28.0
		cost_badge.custom_minimum_size = Vector2(cost_width, 18.0)
	if header != null:
		if not is_instance_valid(_image_first_status_pill):
			_image_first_status_pill = Label.new()
			_image_first_status_pill.name = "ImageFirstStatusPill"
			_image_first_status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_image_first_status_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_image_first_status_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_image_first_status_pill.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_image_first_status_pill.add_theme_font_size_override("font_size", 10)
			header.add_child(_image_first_status_pill)
		_image_first_status_pill.visible = true
		_update_image_first_status_pill()
	if art_panel != null:
		art_panel.visible = true
		art_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		art_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		art_panel.custom_minimum_size = Vector2(0.0, maxf(54.0, size.y - 30.0))
		_ensure_image_first_title_ribbon()
	if art_label != null:
		art_label.visible = false
	set_meta("v076_image_first_mode", true)


func _ensure_image_first_title_ribbon() -> void:
	if art_panel == null:
		return
	if not is_instance_valid(_image_first_title_ribbon):
		_image_first_title_ribbon = PanelContainer.new()
		_image_first_title_ribbon.name = "ImageFirstTitleRibbon"
		_image_first_title_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_image_first_title_ribbon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_image_first_title_ribbon.size_flags_vertical = Control.SIZE_SHRINK_END
		_image_first_title_ribbon.z_index = 4
		_image_first_title_label = Label.new()
		_image_first_title_label.name = "ImageFirstTitleLabel"
		_image_first_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_image_first_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_image_first_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_image_first_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_image_first_title_label.clip_text = true
		_image_first_title_label.max_lines_visible = 1
		_image_first_title_label.add_theme_font_size_override("font_size", 10)
		_image_first_title_label.add_theme_color_override("font_color", Color("#f8fafc"))
		_image_first_title_ribbon.add_child(_image_first_title_label)
		art_panel.add_child(_image_first_title_ribbon)
	var rib_style := StyleBoxFlat.new()
	rib_style.bg_color = Color("#060e1c", 0.86)
	rib_style.border_color = accent_color.lightened(0.18)
	rib_style.border_width_top = 1
	rib_style.border_width_left = 0
	rib_style.border_width_right = 0
	rib_style.border_width_bottom = 0
	rib_style.content_margin_left = 4.0
	rib_style.content_margin_right = 4.0
	rib_style.content_margin_top = 2.0
	rib_style.content_margin_bottom = 2.0
	_image_first_title_ribbon.add_theme_stylebox_override("panel", rib_style)
	var short_title := tr(card_name.strip_edges())
	_image_first_title_label.text = short_title
	_image_first_title_ribbon.visible = not short_title.is_empty()


func _update_image_first_status_pill() -> void:
	if not is_instance_valid(_image_first_status_pill):
		return
	var is_selected := bool(_interaction_state.get("selected", false))
	var is_disabled := bool(_interaction_state.get("disabled", false))
	var rank_badge := _mini_rank_text()
	if is_selected:
		_image_first_status_pill.text = "✓"
		_image_first_status_pill.add_theme_color_override("font_color", Color("#fde68a"))
	elif is_disabled:
		_image_first_status_pill.text = "—"
		_image_first_status_pill.add_theme_color_override("font_color", Color("#94a3b8"))
	else:
		_image_first_status_pill.text = rank_badge if not rank_badge.is_empty() else "●"
		_image_first_status_pill.add_theme_color_override("font_color", Color("#86efac"))


func _apply_readable_dock_layout() -> void:
	# Names, typed costs and the current state outrank decorative or long text.
	# Full effects and restrictions remain in the unchanged tooltip/detail DTO.
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.custom_minimum_size.y = 16.0
	cost_label.add_theme_font_size_override("font_size", 12)
	var cost_badge := get_node_or_null("CardFrame/CardMargin/CardRows/Header/CostBadge") as Control
	if cost_badge != null:
		cost_badge.custom_minimum_size.y = 22.0
	if route_glyph_label != null:
		route_glyph_label.add_theme_font_size_override("font_size", 12)
	type_label.add_theme_font_size_override("font_size", 12)
	stat_label.add_theme_font_size_override("font_size", 12)
	keyword_chip_rail.custom_minimum_size.y = 20.0
	_refresh_readable_keyword_widths()
	var is_starter_dock := _card_data.has("starter_face_effect")
	art_panel.visible = (not is_starter_dock and size.y >= 152.0) or (is_starter_dock and size.y >= 186.0)
	art_panel.custom_minimum_size = Vector2(0.0, 32.0 if art_panel.visible else 0.0)
	effect_label.visible = size.y >= 132.0
	effect_label.text = _dock_effect_line()
	effect_label.add_theme_font_size_override("font_size", 12)
	effect_label.custom_minimum_size = Vector2(0.0, 16.0)
	effect_label.max_lines_visible = 1
	effect_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _refresh_readable_keyword_widths() -> void:
	# configure can precede the hand's final size. Refresh only existing chip
	# widths after resize so a zero-width first pass cannot permanently clip state.
	for child in keyword_chip_rail.get_children():
		var chip := child as Control
		if chip == null:
			continue
		var label := chip.find_child("CardFaceKeywordChipLabel", true, false) as Label
		if label == null:
			continue
		var font := label.get_theme_font("font")
		var text_width := float(label.text.length()) * 12.0
		if font != null:
			text_width = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		chip.custom_minimum_size.x = clampf(text_width + 8.0, 28.0, maxf(28.0, minf(size.x - 12.0, 110.0)))


func _apply_dock_text_layout(dock_mini: bool, wrapped_goods_title: bool) -> void:
	var rows := get_node_or_null("CardFrame/CardMargin/CardRows") as VBoxContainer
	var header := get_node_or_null("CardFrame/CardMargin/CardRows/Header") as HBoxContainer
	var cost_badge := get_node_or_null("CardFrame/CardMargin/CardRows/Header/CostBadge") as Control
	if rows == null or header == null or cost_badge == null:
		return
	if dock_mini:
		if not is_instance_valid(_dock_detail_hint):
			_dock_detail_hint = Label.new()
			_dock_detail_hint.name = "CardDetailHint"
			_dock_detail_hint.text = "预览 · 右键全文"
			_dock_detail_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_dock_detail_hint.add_theme_font_size_override("font_size", 10)
			_dock_detail_hint.add_theme_color_override("font_color", Color("#95b7c9"))
			rows.add_child(_dock_detail_hint)
			var footer := rows.get_node_or_null("Footer")
			if footer != null:
				rows.move_child(_dock_detail_hint, footer.get_index())
		var is_public_back := str(_card_data.get("kind", "")) == "public_projection"
		# Keep the full title at 12px. A wrapped goods name or public face-down
		# back uses the vertical budget cleanly without clipping the detail hint.
		_dock_detail_hint.visible = size.y > 116.0 and not wrapped_goods_title and not is_public_back
		if not _dock_name_in_rows:
			_dock_name_in_rows = true
			name_label.reparent(rows, false)
			rows.move_child(name_label, 0)
		rows.add_theme_constant_override("separation", 0 if wrapped_goods_title and size.y <= 132.0 else 2)
		# A dedicated full-width title and a separate cost row avoid the old
		# glyph/cost/name competition. Preserve complete DTO strings.
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		name_label.text = card_name
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		name_label.max_lines_visible = -1
		name_label.custom_minimum_size = Vector2(0, 14)
		name_label.add_theme_font_size_override("font_size", 12)
		# dock_mini also satisfies _is_mini_hand_card(): its legacy density
		# shrinks wrapped Labels to their zero-width minimum. Reset the inner
		# cost Label itself, not just its expanding badge, before text shaping.
		cost_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cost_label.size_flags_vertical = Control.SIZE_FILL
		cost_label.text = cost_text
		var compact_cost := size.x <= 104.0 and cost_label.atr(cost_text).length() >= 8
		cost_label.autowrap_mode = TextServer.AUTOWRAP_OFF if compact_cost else TextServer.AUTOWRAP_WORD_SMART
		cost_label.clip_text = compact_cost
		cost_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if compact_cost else TextServer.OVERRUN_NO_TRIMMING
		cost_label.max_lines_visible = 1 if compact_cost else -1
		cost_label.add_theme_font_size_override("font_size", 9 if compact_cost else 10)
		cost_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cost_badge.custom_minimum_size = Vector2(0, 20)
		if route_glyph_badge != null:
			route_glyph_badge.custom_minimum_size = Vector2(18, 20)
		var restriction := str(_card_data.get("disabled_reason", _card_data.get("block_reason", ""))).strip_edges()
		if not restriction.is_empty():
			restriction = PlayerActionFeedback.display_message(restriction, false)
		var has_restriction := bool(_card_data.get("disabled", false)) and not restriction.is_empty()
		# At 116px tall, textual semantics take priority over decorative art.
		var text_reserve := 148.0 if has_restriction else (136.0 if is_public_back else 132.0)
		art_panel.visible = size.y > text_reserve
		art_panel.custom_minimum_size = Vector2(0, maxf(0.0, size.y - text_reserve))
		effect_label.add_theme_font_size_override("font_size", 10 if (size.y <= 132.0 or is_public_back) else 12)
		if has_restriction:
			effect_label.text = restriction
			effect_label.max_lines_visible = -1
			effect_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		elif is_public_back:
			effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			effect_label.max_lines_visible = 2
			effect_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	else:
		if is_instance_valid(_dock_detail_hint):
			_dock_detail_hint.hide()
		if _dock_name_in_rows:
			_dock_name_in_rows = false
			name_label.reparent(header, false)
		name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.max_lines_visible = -1
		name_label.custom_minimum_size = Vector2.ZERO
		cost_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		cost_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		art_panel.visible = true


func _compact_cost_text() -> String:
	var clean := cost_text.strip_edges()
	if clean.is_empty():
		return "—"
	if (clean.contains("免费") or clean.to_lower().contains("free")) and not clean.contains("0"):
		return tr("免费")
	var digits := RegEx.new()
	if digits.compile("\\d+(?:\\.\\d+)?") == OK:
		var match := digits.search(clean)
		if match != null:
			return match.get_string()
	return _short_card_text(clean, 2)


func _art_hint_for_type(value: String) -> String:
	return _player_facing_type_label(value)


func _apply_card_art(display_type: String, hand_mini: bool) -> void:
	_apply_external_illustration()
	if art_view == null or not art_view.has_method("set_card"):
		return
	var kind := str(_card_data.get("kind", _card_data.get("card_kind", card_type))).strip_edges()
	if kind == "":
		kind = card_type
	var route := str(_card_data.get("route", _card_data.get("family", display_type))).strip_edges()
	art_view.call("set_card", card_name, kind, route, accent_color, _rank_number(), hand_mini, _art_stats_text(display_type), not _is_dock_mini_card())
	art_view.set_meta("card_face_visual_anchor", true)


func _apply_external_illustration() -> void:
	if illustration_layer == null:
		return
	set_meta("external_illustration_active", false)
	set_meta("authored_illustration_active", false)
	set_meta("illustration_fallback_reason", "no_external_asset")
	set_meta("illustration_visual_source_id", "")
	set_meta("illustration_source_type", "")
	illustration_layer.clear_illustration()
	if art_view != null:
		art_view.visible = true
	var illustration_key := StringName(str(_card_data.get("illustration_key", "")).strip_edges())
	if illustration_key != StringName():
		var activated := illustration_layer.set_illustration_key(illustration_key, accent_color)
		if not activated:
			set_meta("illustration_fallback_reason", "key_unavailable")
			_warn_illustration_fallback("CardUI could not resolve an approved illustration key; semantic art remains active.")
			return
		illustration_layer.visible = true
		if art_view != null:
			art_view.visible = false
		set_meta("external_illustration_active", true)
		set_meta("authored_illustration_active", illustration_layer.is_authored_key(illustration_key))
		set_meta("illustration_fallback_reason", "")
		return
	var illustration_path := str(_card_data.get("illustration_path", "")).strip_edges()
	if illustration_path == "":
		return
	var profile_variant: Variant = _card_data.get("illustration_profile", {})
	var profile: Dictionary = profile_variant if profile_variant is Dictionary else {}
	if not _is_allowed_illustration_path(illustration_path, profile):
		set_meta("illustration_fallback_reason", "path_not_allowed")
		_warn_illustration_fallback("CardUI rejected an illustration outside the approved card-art sources.")
		return
	if not ResourceLoader.exists(illustration_path, "Texture2D"):
		set_meta("illustration_fallback_reason", "missing_texture")
		_warn_illustration_fallback("CardUI could not load an approved card illustration; procedural art remains active.")
		return
	var texture_resource := load(illustration_path) as Texture2D
	if texture_resource == null:
		set_meta("illustration_fallback_reason", "invalid_texture")
		_warn_illustration_fallback("CardUI received an invalid approved card illustration; procedural art remains active.")
		return
	illustration_layer.set_illustration(texture_resource, accent_color, profile)
	illustration_layer.visible = true
	if art_view != null:
		art_view.visible = false
	set_meta("external_illustration_active", true)
	set_meta("authored_illustration_active", true)
	set_meta("illustration_fallback_reason", "")
	set_meta("illustration_visual_source_id", str(profile.get("visual_source_id", "")))
	set_meta("illustration_source_type", str(profile.get("source_type", "")))


func _is_allowed_illustration_path(path: String, profile: Dictionary) -> bool:
	if not path.begins_with("res://") or path.contains("\\"):
		return false
	for segment_variant in path.trim_prefix("res://").split("/"):
		var segment := str(segment_variant)
		if segment == "." or segment == "..":
			return false
	var prefix_allowed := false
	for prefix_variant in ALLOWED_ILLUSTRATION_PREFIXES:
		if path.begins_with(str(prefix_variant)):
			prefix_allowed = true
			break
	if not prefix_allowed:
		return false
	if path.begins_with("res://assets/third_party/"):
		return str(profile.get("source_type", "")) == "open_source_placeholder" and str(profile.get("visual_source_id", "")).strip_edges() != ""
	return true


func _warn_illustration_fallback(message: String) -> void:
	if bool(_card_data.get("illustration_silent_fallback", false)):
		return
	push_warning(message)


func _rank_number() -> int:
	var rank := stats_text.strip_edges().to_upper()
	match rank:
		"I":
			return 1
		"II":
			return 2
		"III":
			return 3
		"IV":
			return 4
	var parsed := int(rank)
	return maxi(1, parsed)


func _art_stats_text(display_type: String) -> String:
	var chips := _card_keyword_entries()
	var parts: Array[String] = [display_type]
	for entry_variant in chips:
		var entry: Dictionary = entry_variant if entry_variant is Dictionary else {}
		var text := str(entry.get("text", "")).strip_edges()
		if text != "":
			parts.append(text)
		if parts.size() >= 4:
			break
	return "｜".join(parts)


func _player_facing_type_label(value: String) -> String:
	var trimmed := value.strip_edges()
	if trimmed.is_empty():
		return "行动"
	match trimmed:
		"怪兽", "怪兽牌", "怪兽与军队单位牌":
			return "怪兽"
		"设施", "公共设施", "设施牌", "公共设施牌", "起始设施牌":
			return "公共设施"
		"订单", "订单牌":
			return "订单"
		"供货", "供货牌":
			return "供货"
		"反制", "反制牌", "玩家互动与反制牌":
			return "反制"
		"商品牌":
			return "商品"
		"条件式供需牌":
			return "供需"
		"金融":
			return "金融"
		"经济":
			return "经济"
		"情报":
			return "情报"
		"军队":
			return "军队"
		"合约":
			return "合约"
		"商品":
			return "商品"
		"天气":
			return "天气"
		"商路":
			return "商路"
		"互动":
			return "互动"
		"行动":
			return "行动"
	var normalized := trimmed.to_lower()
	match normalized:
		"monster", "monster_bound_action":
			return "怪兽"
		"facility", "public_facility", "infrastructure":
			return "公共设施"
		"order", "demand_order":
			return "订单"
		"supply", "global_supply":
			return "供货"
		"counter", "counterplay", "reaction":
			return "反制"
		"finance", "financial", "futures":
			return "金融"
		"economy", "economic":
			return "经济"
		"intel", "intelligence", "intel_supply":
			return "情报"
		"military", "force", "military_force", "military_command":
			return "军队"
		"contract", "pact", "contract_route":
			return "合约"
		"goods", "product", "commodity":
			return "商品"
		"weather", "weather_control":
			return "天气"
		"route", "trade", "trade_route":
			return "商路"
		"interaction", "direct_interaction":
			return "互动"
		"action", "card", "skill":
			return "行动"
	if _contains_cjk(trimmed):
		return trimmed
	return "行动"


func _card_type_glyph(display_type: String) -> String:
	match display_type:
		"怪兽":
			return "兽"
		"公共设施":
			return "站"
		"订单":
			return "需"
		"供货":
			return "供"
		"反制":
			return "反"
		"供需":
			return "流"
		"金融":
			return "¥"
		"经济":
			return "城"
		"情报":
			return "讯"
		"军队":
			return "军"
		"合约":
			return "约"
		"商品":
			return "货"
		"天气":
			return "气"
		"商路":
			return "路"
		"互动":
			return "拆"
	return "行"


func _contains_cjk(value: String) -> bool:
	for index in range(value.length()):
		var code := value.unicode_at(index)
		if code >= 0x4e00 and code <= 0x9fff:
			return true
	return false


func _is_mini_hand_card() -> bool:
	var normalized := presentation_mode.strip_edges().to_lower()
	return normalized == PRESENTATION_DOCK_MINI \
		or normalized == "mini_hand" or normalized == "hand_mini" or normalized == "mini"


func _is_dock_mini_card() -> bool:
	return presentation_mode.strip_edges().to_lower() == PRESENTATION_DOCK_MINI


func _is_inspector_full_card() -> bool:
	var normalized := presentation_mode.strip_edges().to_lower()
	return normalized == PRESENTATION_INSPECTOR_FULL or normalized == "full_inspector" or normalized == "inspector"


func _is_codex_full_card() -> bool:
	var normalized := presentation_mode.strip_edges().to_lower()
	return normalized == PRESENTATION_CODEX_FULL or normalized == "codex"


func _presentation_spec() -> String:
	if _is_mini_hand_card():
		return "MiniCard"
	if _is_inspector_full_card():
		return "inspector_full"
	if _is_codex_full_card():
		return "codex_full"
	return "full"


func _dock_effect_line() -> String:
	# Preserve every clause of the existing short effect and the original full
	# tooltip. Do not prepend another type/use-case label inside this small row.
	var line := str(_card_data.get("summary", _card_data.get("short_effect", effect_text))).replace("\n", " ").strip_edges()
	return _short_card_text(line, 48) if not line.is_empty() else _card_use_case_text()


func _mini_effect_line() -> String:
	var explicit := str(_card_data.get("summary", _card_data.get("short_effect", ""))).strip_edges()
	var use_case := _card_use_case_text()
	if explicit != "":
		return _short_card_text(_effect_with_use_case_prefix(use_case, explicit), 48)
	var effect := effect_text.replace("\n", " ").strip_edges()
	if effect == "":
		return _short_card_text("%s｜点选查看详情" % use_case, 48) if use_case != "" else "点选查看详情"
	return _short_card_text(_effect_with_use_case_prefix(use_case, effect), 48)


func _render_keyword_chips(hand_mini: bool, inspector_full: bool) -> void:
	if keyword_chip_rail == null:
		return
	_clear_children(keyword_chip_rail)
	var entries := _card_keyword_entries()
	var dock_mini := _is_dock_mini_card()
	if dock_mini:
		# Match the two semantic roles separately. A use-case containing
		# "目标" must not displace the actual target or legality state.
		var prioritized: Array = []
		var semantic_fields: Array = ["legality_state"] if readable_profile_enabled() else ["target_type", "legality_state"]
		for field in semantic_fields:
			var expected := str(_card_data.get(field, "")).strip_edges()
			if expected.is_empty():
				continue
			for entry_variant in entries:
				if entry_variant is Dictionary and str((entry_variant as Dictionary).get("text", "")).strip_edges() == expected:
					_append_keyword_entry_if_new(prioritized, entry_variant as Dictionary)
					break
		if not prioritized.is_empty():
			entries = prioritized
		else:
			entries = entries.slice(0, 2)
	var limit := (1 if readable_profile_enabled() else 2) if dock_mini else (4 if hand_mini else (8 if inspector_full else 6))
	for index in range(mini(limit, entries.size())):
		var entry := entries[index] as Dictionary
		_add_keyword_chip(entry, hand_mini)
	set_meta("card_keyword_chip_count", mini(limit, entries.size()))


func _card_keyword_entries() -> Array:
	var entries: Array = []
	var provided: Variant = _card_data.get("keywords", _card_data.get("keyword_chips", _card_data.get("chips", [])))
	if bool(_card_data.get("keywords_authoritative", false)):
		var explanations: Dictionary = _card_data.get("keyword_explanations", {}) if _card_data.get("keyword_explanations", {}) is Dictionary else {}
		if provided is Array:
			for entry_variant in provided:
				var entry := _normalize_keyword_entry(entry_variant)
				var keyword_text := str(entry.get("text", "")).strip_edges()
				if keyword_text != "" and str(entry.get("tooltip", "")).strip_edges() == "":
					entry["tooltip"] = str(explanations.get(keyword_text, ""))
				if not entry.is_empty():
					_append_keyword_entry_if_new(entries, entry)
		return entries
	var use_case := _card_use_case_text()
	if use_case != "":
		var localized_use := _localized_keyword_value(use_case)
		_append_keyword_entry_if_new(entries, {"text": "◎%s" % _short_card_text(localized_use, 4), "tooltip": tr("用途：%s") % localized_use, "accent": Color("#fde68a")})
	var target := str(_card_data.get("target", _card_data.get("target_type", ""))).strip_edges()
	if target != "":
		_append_keyword_entry_if_new(entries, {"text": _keyword_target_text(target), "tooltip": tr("目标：%s") % tr(target), "accent": Color("#bfdbfe")})
	var flow_required := int(_card_data.get("required_city_flow", _card_data.get("flow_required", _card_data.get("required_flow", 0))))
	var product := str(_card_data.get("required_product", _card_data.get("product", ""))).strip_edges()
	if flow_required > 0:
		var localized_product := tr(product, &"deck_zones") if product != "" else tr("流动")
		_append_keyword_entry_if_new(entries, {"text": "◇%s %d" % [_short_card_text(localized_product, 4), flow_required], "tooltip": tr("打出门槛：需要对应商品流动，商品不消耗。"), "accent": Color("#86efac")})
	else:
		_append_keyword_entry_if_new(entries, {"text": tr("免门槛"), "tooltip": tr("打出时不需要商品流动。"), "accent": Color("#cbd5e1")})
	var duration := int(_card_data.get("seconds", _card_data.get("duration_seconds", 0)))
	if duration > 0:
		_append_keyword_entry_if_new(entries, {"text": "%ds" % duration, "tooltip": tr("按秒生效或观察，不按回合结算。"), "accent": Color("#fde68a")})
	var persistent := bool(_card_data.get("persistent", _card_data.get("reusable", false)))
	_append_keyword_entry_if_new(entries, {"text": tr("固定", &"card_keyword") if persistent else tr("一次", &"card_keyword"), "tooltip": tr("固定技能可重复使用；一次性牌结算后离手。"), "accent": Color("#fef3c7") if persistent else Color("#94a3b8")})
	if provided is Array:
		for entry_variant in provided:
			var entry := _normalize_keyword_entry(entry_variant)
			if not entry.is_empty():
				_append_keyword_entry_if_new(entries, entry)
	return entries


func _append_keyword_entry_if_new(entries: Array, entry: Dictionary) -> void:
	var text := str(entry.get("text", "")).strip_edges()
	if text == "":
		return
	for existing in entries:
		if existing is Dictionary and str((existing as Dictionary).get("text", "")).strip_edges() == text:
			return
	entries.append(entry)


func _normalize_keyword_entry(entry_variant: Variant) -> Dictionary:
	if entry_variant is Dictionary:
		var entry: Dictionary = entry_variant
		var entry_text := str(entry.get("text", entry.get("label", ""))).strip_edges()
		if entry_text == "":
			return {}
		return {
			"text": entry_text,
			"tooltip": str(entry.get("tooltip", entry.get("tip", ""))),
			"accent": _variant_color(entry.get("accent", entry.get("fg", Color("#cbd5e1"))), Color("#cbd5e1")),
		}
	var text := str(entry_variant).strip_edges()
	if text == "":
		return {}
	return {"text": text, "tooltip": "", "accent": Color("#cbd5e1")}


func _localized_keyword_value(raw: String) -> String:
	const INDUSTRY_LABELS := {
		"life": "生命",
		"energy": "能源",
		"industry": "工业",
		"technology": "科技",
		"commerce": "商业",
		"shipping": "航运",
	}
	var lower := raw.to_lower()
	if INDUSTRY_LABELS.has(lower):
		return tr(str(INDUSTRY_LABELS[lower]), &"public_action_feed")
	return tr(raw)


func _keyword_target_text(target: String) -> String:
	if target.contains("怪兽"):
		return tr("◆怪兽")
	if target.contains("玩家"):
		return tr("◎玩家")
	if target.contains("区") or target.contains("城市"):
		return tr("▣区域")
	return _short_card_text(tr(target), 5)


func _add_keyword_chip(entry: Dictionary, hand_mini: bool) -> void:
	var dock_mini := _is_dock_mini_card()
	var source := str(entry.get("text", "")).strip_edges()
	var text := tr(source)
	var public_mini: bool = dock_mini and not readable_profile_enabled() and _card_data.get("public_mini_badges") == true
	if public_mini and TranslationServer.get_locale().get_slice("_", 0) == "en":
		var badge_text := tr(source, &"public_action_mini")
		if badge_text != source:
			text = badge_text
	if dock_mini and not readable_profile_enabled() and TranslationServer.get_locale().get_slice("_", 0) != "en":
		text = _short_card_text(text, 5)
	if text == "":
		return
	var accent := _variant_color(entry.get("accent", Color("#cbd5e1")), Color("#cbd5e1"))
	var chip := PanelContainer.new()
	chip.name = "CardFaceKeywordChip"
	chip.custom_minimum_size = Vector2(clampf(float(text.length()) * (9.0 if dock_mini else (8.0 if hand_mini else 9.0)) + (8.0 if dock_mini else 14.0), 28.0, 82.0), 18 if dock_mini else (16 if hand_mini else 18))
	if readable_profile_enabled():
		chip.custom_minimum_size = Vector2(clampf(float(text.length()) * 12.0 + 10.0, 28.0, maxf(28.0, minf(size.x - 12.0, 110.0))), 20.0)
	chip.tooltip_text = str(entry.get("tooltip", ""))
	chip.add_theme_stylebox_override("panel", _keyword_chip_style(accent))
	keyword_chip_rail.add_child(chip)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 3 if dock_mini else 5)
	margin.add_theme_constant_override("margin_top", 1)
	margin.add_theme_constant_override("margin_right", 3 if dock_mini else 5)
	margin.add_theme_constant_override("margin_bottom", 1)
	chip.add_child(margin)
	var label := Label.new()
	label.name = "CardFaceKeywordChipLabel"
	label.text = text if readable_profile_enabled() or dock_mini else _short_card_text(text, 8 if hand_mini else 10)
	label.tooltip_text = chip.tooltip_text
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", 12 if readable_profile_enabled() else (9 if dock_mini else (7 if hand_mini else 8)))
	label.add_theme_color_override("font_color", accent.lightened(0.18))
	margin.add_child(label)
	if dock_mini and not readable_profile_enabled():
		# The label clips overflowing glyphs, so its built-in minimum omits their
		# width. Size this badge from the actual translated text and font.
		var font := label.get_theme_font(&"font")
		var pixels := label.get_theme_font_size(&"font_size")
		var ink := ceilf(font.get_string_size(label.tr(label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x)
		var padding := margin.get_theme_constant(&"margin_left") + margin.get_theme_constant(&"margin_right")
		var border := chip.get_theme_stylebox(&"panel").get_minimum_size().x
		chip.custom_minimum_size.x = clampf(ink + padding + border, 28.0, 82.0)


func _keyword_chip_style(accent: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#020617").lerp(accent, 0.18)
	style.border_color = accent.darkened(0.08)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	return style


func _variant_color(value: Variant, fallback: Color) -> Color:
	if value is Color:
		return value as Color
	if value is String and str(value).begins_with("#"):
		return Color(str(value))
	return fallback


func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _mini_status_text() -> String:
	for key in ["play_state", "action_state", "state", "status", "verdict"]:
		var value := str(_card_data.get(key, "")).strip_edges()
		if value != "":
			return _short_card_text(value, 10)
	return "点选详情"


func _mini_route_text(display_type: String) -> String:
	var localized_type := tr(display_type)
	for key in ["route", "lane", "family", "target", "district"]:
		var value := str(_card_data.get(key, "")).strip_edges()
		if value != "":
			var route := _short_card_text(tr(value), 4)
			return _short_card_text("%s｜%s" % [localized_type, route], 12)
	return _short_card_text(localized_type, 12)


func _mini_rank_text() -> String:
	var rank := stats_text.strip_edges()
	if rank == "":
		rank = str(_card_data.get("tier", _card_data.get("level", ""))).strip_edges()
	if rank == "":
		rank = str(_card_data.get("speed", _card_data.get("timing", ""))).strip_edges()
	return _short_card_text(rank, 5) if rank != "" else "I"


func _inspector_full_effect_text() -> String:
	var lines: Array[String] = []
	var use_case := _card_use_case_text()
	var target := str(_card_data.get("target", _card_data.get("target_type", ""))).strip_edges()
	var requirement := str(_card_data.get("requirement", _card_data.get("play_requirement", _card_data.get("condition", "")))).strip_edges()
	var disabled_reason := str(_card_data.get("disabled_reason", _card_data.get("block_reason", ""))).strip_edges()
	var primary_action := _primary_action_label()
	if use_case != "":
		lines.append("用途｜%s" % use_case)
	if target != "":
		lines.append("目标｜%s" % target)
	if requirement != "":
		lines.append("条件｜%s" % requirement)
	if effect_text.strip_edges() != "":
		lines.append("效果｜%s" % effect_text.strip_edges())
	if primary_action != "":
		lines.append("主动作｜%s" % primary_action)
	if disabled_reason != "":
		lines.append("暂不可用｜%s" % disabled_reason)
	if lines.is_empty():
		lines.append("点选手牌后在这里查看完整说明。")
	return "\n".join(lines)


func _card_use_case_text() -> String:
	for key in ["use_case", "table_use", "when_to_use", "purpose", "route", "lane", "family"]:
		var value := str(_card_data.get(key, "")).strip_edges()
		if value != "":
			return _short_card_text(value, 10)
	var lower_type := "%s %s" % [card_type.to_lower(), str(_card_data.get("kind", "")).to_lower()]
	if lower_type.contains("monster") or card_type.contains("怪兽"):
		return "制造地图压力"
	if lower_type.contains("military") or card_type.contains("军"):
		return "指挥军队"
	if lower_type.contains("contract") or card_type.contains("合约"):
		return "连接供需"
	if lower_type.contains("intel") or card_type.contains("情报"):
		return "获取线索"
	if lower_type.contains("weather") or card_type.contains("天气"):
		return "改变天气"
	if lower_type.contains("finance") or lower_type.contains("gdp") or card_type.contains("金融"):
		return "押注涨跌"
	if lower_type.contains("product") or card_type.contains("商品"):
		return "操盘商品"
	if lower_type.contains("route") or card_type.contains("商路"):
		return "改写商路"
	if lower_type.contains("direct") or card_type.contains("互动"):
		return "干扰对手"
	if card_type.contains("经济"):
		return "提升现金流"
	return _short_card_text(_player_facing_type_label(card_type), 10)


func _effect_with_use_case_prefix(use_case: String, effect: String) -> String:
	var clean_effect := effect.strip_edges()
	if use_case == "" or clean_effect == "":
		return clean_effect
	if clean_effect.begins_with(use_case) or clean_effect.begins_with("用途｜"):
		return clean_effect
	return "%s｜%s" % [_short_card_text(use_case, 6), clean_effect]


func _inspector_full_route_text(display_type: String) -> String:
	var route := str(_card_data.get("route", _card_data.get("family", ""))).strip_edges()
	if route != "":
		return "%s｜%s" % [display_type, _short_card_text(route, 12)]
	return display_type


func _inspector_status_text() -> String:
	var state := _mini_status_text()
	if state != "":
		return state
	return "完整说明"


func _primary_action_label() -> String:
	var actions: Array = _card_data.get("actions", []) if _card_data.get("actions", []) is Array else []
	for action_variant in actions:
		if not (action_variant is Dictionary):
			continue
		var action: Dictionary = action_variant
		if bool(action.get("disabled", false)):
			continue
		var label := str(action.get("label", "")).strip_edges()
		if label != "":
			return label
		push_warning("CardUI action is missing a localized label; the internal action id was not shown.")
	return ""


func _card_visual_state_label() -> String:
	if bool(_interaction_state.get("resolving", false)):
		return "resolving"
	if bool(_interaction_state.get("disabled", false)):
		return "disabled"
	if bool(_interaction_state.get("drop_invalid", false)):
		return "invalid_drop"
	if bool(_interaction_state.get("dragging", false)) and bool(_interaction_state.get("drop_valid", false)):
		return "valid_drop"
	if bool(_interaction_state.get("dragging", false)):
		return "dragging"
	if bool(_interaction_state.get("pressed", false)):
		return "pressed"
	if bool(_interaction_state.get("returning", false)):
		return "returning"
	if bool(_interaction_state.get("hovered", false)):
		return "hovered"
	if bool(_interaction_state.get("selected", false)):
		return "selected"
	return "idle"


func _interaction_accent() -> Color:
	if bool(_interaction_state.get("resolving", false)):
		return Color("#fbbf24")
	if bool(_interaction_state.get("disabled", false)):
		return Color("#64748b")
	if bool(_interaction_state.get("drop_invalid", false)):
		return Color("#fb7185")
	if bool(_interaction_state.get("dragging", false)) and bool(_interaction_state.get("drop_valid", false)):
		return Color("#2dd4bf")
	if bool(_interaction_state.get("dragging", false)):
		return Color("#38bdf8")
	if bool(_interaction_state.get("selected", false)):
		return Color("#facc15")
	if bool(_interaction_state.get("hovered", false)):
		return accent_color.lightened(0.16)
	return accent_color


func _interaction_border_width() -> int:
	if bool(_interaction_state.get("resolving", false)):
		return 3
	if bool(_interaction_state.get("drop_invalid", false)) or bool(_interaction_state.get("dragging", false)):
		return 3
	if bool(_interaction_state.get("selected", false)) or bool(_interaction_state.get("hovered", false)):
		return 2
	return 1


func _interaction_fill_weight() -> float:
	if bool(_interaction_state.get("resolving", false)):
		return 0.24
	if bool(_interaction_state.get("disabled", false)):
		return 0.05
	if bool(_interaction_state.get("drop_invalid", false)):
		return 0.20
	if bool(_interaction_state.get("dragging", false)):
		return 0.18
	if bool(_interaction_state.get("selected", false)):
		return 0.16
	if _is_mini_hand_card():
		return 0.10
	return 0.07


func _interaction_border_weight() -> float:
	if bool(_interaction_state.get("resolving", false)):
		return 0.98
	if bool(_interaction_state.get("disabled", false)):
		return 0.34
	if bool(_interaction_state.get("drop_invalid", false)) or bool(_interaction_state.get("dragging", false)):
		return 0.92
	if bool(_interaction_state.get("selected", false)) or bool(_interaction_state.get("hovered", false)):
		return 0.82
	return 0.72 if _is_mini_hand_card() else 0.48


func _short_card_text(value: String, limit: int) -> String:
	var text := tr(value.strip_edges())
	if text.length() <= limit:
		return text
	return "%s..." % text.left(maxi(1, limit - 3))


func _accent_for_type(value: String) -> Color:
	match _player_facing_type_label(value):
		"怪兽":
			return Color("#fb7185")
		"公共设施":
			return Color("#22d3ee")
		"订单":
			return Color("#f59e0b")
		"供货":
			return Color("#34d399")
		"反制":
			return Color("#a78bfa")
		"供需":
			return Color("#34d399")
		"金融":
			return Color("#facc15")
		"经济":
			return Color("#22c55e")
		"情报":
			return Color("#c084fc")
		"军队":
			return Color("#93c5fd")
		"合约":
			return Color("#f472b6")
		"商品":
			return Color("#fb923c")
		"天气":
			return Color("#38bdf8")
		"商路":
			return Color("#a3e635")
		"互动":
			return Color("#818cf8")
	return accent_color


func _is_premium_skin() -> bool:
	return str(_card_data.get("skin_variant", "")).strip_edges().to_lower() == "orbital_table_premium"
