extends ColorRect
class_name SpaceSyndicateMenuOverlay

const CodexTextLocalizerScript := preload("res://scripts/ui/codex/codex_text_localizer.gd")

signal continue_requested
signal main_menu_requested
signal catalog_step_requested(delta: int)
signal catalog_back_requested
signal quick_nav_action_requested(action_id: String)
signal codex_action_requested(action_id: String, payload: Dictionary)
signal application_intent_requested(intent: IntelApplicationIntent)

@onready var surface_panel: PanelContainer = %MenuSurfacePanel
@onready var shell_margin: MarginContainer = %MenuShellMargin
@onready var title_label: Label = %MenuTitleLabel
@onready var context_label: Label = %MenuContextLabel
@onready var quick_nav_row: HBoxContainer = %MenuQuickNavRow
@onready var quick_navigation: Control = %MenuQuickNavigation
@onready var hint_panel: PanelContainer = %MenuInteractionHintPanel
@onready var hint_label: Label = %MenuInteractionHintLabel
@onready var nav_row: HBoxContainer = %MenuNavRow
@onready var continue_button: Button = %MenuContinueButton
@onready var back_button: Button = %MenuBackButton
@onready var _default_continue_text := continue_button.text
@onready var _default_back_text := back_button.text
@onready var catalog_nav_row: HBoxContainer = %MenuCatalogNavRow
@onready var catalog_prev_button: Button = %MenuBestiaryPrevButton
@onready var catalog_next_button: Button = %MenuBestiaryNextButton
@onready var catalog_back_button: Button = %MenuBestiaryBackButton
@onready var content_scroll: ScrollContainer = %MenuContentScroll
@onready var content_box: VBoxContainer = %MenuContentBox
@onready var body_disclosure_button: Button = %MenuBodyDisclosureButton
@onready var body_label: Label = %MenuBodyLabel
@onready var preview_box: VBoxContainer = %MenuPreviewBox
@onready var codex_surface: Control = %CodexCompendiumSurface
@onready var run_save_label: Label = %MenuRunSaveLabel

@onready var _default_backdrop_color := color

var _root_table_menu := false
var _compact_page := false
var _body_detail_available := false
var _body_detail_expanded := false


func _ready() -> void:
	_style_shell()
	_connect_buttons()
	if not resized.is_connected(refresh_current_layout):
		resized.connect(refresh_current_layout)


func present_menu_shell(data: Dictionary) -> void:
	var title_text := str(data.get("title", "Space Syndicate"))
	var body_text := str(data.get("body", ""))
	var root_table_menu := bool(data.get("root_table_menu", false))
	var compact_page := bool(data.get("compact_page", false))
	color = Color(_default_backdrop_color, 1.0) if data.get("opaque_backdrop", false) else _default_backdrop_color
	_root_table_menu = root_table_menu
	_compact_page = compact_page
	title_label.text = title_text
	title_label.visible = bool(data.get("title_visible", not root_table_menu))
	context_label.text = str(data.get("context", ""))
	context_label.visible = bool(data.get("context_visible", not root_table_menu)) and not compact_page
	hint_label.text = str(data.get("hint", ""))
	hint_panel.visible = bool(data.get("hint_visible", not root_table_menu)) and not compact_page
	hint_panel.tooltip_text = hint_label.text
	var rendered_body := CodexTextLocalizerScript.localize_text(body_text) if (title_text == "卡牌图鉴" or body_text.begins_with("卡牌图鉴｜") or body_text.begins_with("卡牌详情｜")) else body_text
	body_label.text = rendered_body
	_body_detail_available = title_text == "经济总览" and body_text.strip_edges() != "" and not root_table_menu
	_body_detail_expanded = false
	body_disclosure_button.visible = _body_detail_available
	body_label.visible = body_text.strip_edges() != "" and not root_table_menu and not _body_detail_available
	_refresh_body_disclosure()
	if bool(data.get("clear_preview", true)):
		clear_preview()
	if content_scroll != null and bool(data.get("reset_scroll", true)):
		content_scroll.scroll_vertical = 0
	var button_labels := data.get("button_labels", {}) as Dictionary
	continue_button.text = str(button_labels.get("continue_text", _default_continue_text))
	back_button.text = str(button_labels.get("back_text", _default_back_text))
	continue_button.disabled = bool(data.get("continue_disabled", false))
	continue_button.visible = bool(data.get("continue_visible", false))
	back_button.visible = bool(data.get("back_visible", true))
	nav_row.visible = bool(data.get("nav_visible", true))
	run_save_label.visible = bool(data.get("run_save_visible", false))
	set_catalog_navigation({})
	set_quick_navigation({
		"entries": data.get("quick_nav", []),
		"active_id": str(data.get("quick_nav_active_id", "")),
		"visible": bool(data.get("quick_nav_visible", false)),
	})
	visible = true
	refresh_menu_layout(_dictionary_vector2(data, "viewport_size", Vector2.ZERO), root_table_menu, compact_page)


func clear_preview() -> void:
	if preview_box == null:
		return
	for child in preview_box.get_children():
		if child.is_in_group("persistent_menu_surface"):
			if child is CanvasItem:
				(child as CanvasItem).visible = false
			continue
		preview_box.remove_child(child)
		child.queue_free()
	preview_box.visible = false


func get_preview_host() -> VBoxContainer:
	return preview_box


func get_codex_surface() -> Control:
	return codex_surface


func present_codex_page(data: Dictionary) -> bool:
	clear_preview()
	if codex_surface == null or not codex_surface.has_method("set_page"):
		push_error("CodexCompendiumSurface is required; generated Codex fallbacks are disabled.")
		return false
	preview_box.visible = true
	codex_surface.visible = true
	hide_global_navigation()
	set_catalog_navigation(data.get("navigation", {}) as Dictionary if data.get("navigation", {}) is Dictionary else {})
	return bool(codex_surface.call("set_page", data.duplicate(true)))


func set_body_text(text: String, should_show: bool = true) -> void:
	var rendered := CodexTextLocalizerScript.localize_text(text) if (text.begins_with("卡牌图鉴｜") or text.begins_with("卡牌详情｜")) else text
	body_label.text = rendered
	body_label.visible = should_show and text.strip_edges() != "" and (not _body_detail_available or _body_detail_expanded)


func set_run_save_summary(text: String) -> void:
	run_save_label.text = text


func set_global_navigation(data: Dictionary) -> void:
	continue_button.disabled = bool(data.get("continue_disabled", continue_button.disabled))
	continue_button.visible = bool(data.get("continue_visible", continue_button.visible))
	back_button.visible = bool(data.get("back_visible", back_button.visible))
	nav_row.visible = bool(data.get("nav_visible", continue_button.visible or back_button.visible))
	run_save_label.visible = bool(data.get("run_save_visible", run_save_label.visible))


func set_quick_navigation(data: Dictionary) -> void:
	var should_show := bool(data.get("visible", false))
	quick_nav_row.visible = should_show
	if quick_navigation != null and quick_navigation.has_method("set_navigation"):
		quick_navigation.call("set_navigation", data)


func content_scroll_value() -> int:
	return content_scroll.scroll_vertical if content_scroll != null else 0


func set_content_scroll_value(value: int) -> void:
	if content_scroll != null:
		content_scroll.scroll_vertical = maxi(0, value)


func available_content_width(viewport_size: Vector2 = Vector2.ZERO) -> float:
	if viewport_size == Vector2.ZERO and get_viewport() != null:
		viewport_size = get_viewport().get_visible_rect().size
	if viewport_size == Vector2.ZERO:
		viewport_size = Vector2(960, 640)
	var panel_ratio := maxf(0.45, surface_panel.anchor_right - surface_panel.anchor_left)
	var side_padding := float(shell_margin.get_theme_constant("margin_left") + shell_margin.get_theme_constant("margin_right") + 42)
	return maxf(260.0, viewport_size.x * panel_ratio - side_padding)


func available_content_height(viewport_size: Vector2 = Vector2.ZERO) -> float:
	if viewport_size == Vector2.ZERO and get_viewport() != null:
		viewport_size = get_viewport().get_visible_rect().size
	if viewport_size == Vector2.ZERO:
		viewport_size = Vector2(960, 640)
	var panel_ratio := maxf(0.45, surface_panel.anchor_bottom - surface_panel.anchor_top)
	return maxf(260.0, viewport_size.y * panel_ratio - 170.0)


func refresh_current_layout(viewport_size: Vector2 = Vector2.ZERO) -> void:
	refresh_menu_layout(viewport_size, _root_table_menu, _compact_page)


func debug_snapshot() -> Dictionary:
	var quick_snapshot: Dictionary = {}
	if quick_navigation != null and quick_navigation.has_method("debug_snapshot"):
		var value: Variant = quick_navigation.call("debug_snapshot")
		quick_snapshot = value if value is Dictionary else {}
	return {
		"visible": visible,
		"title": title_label.text,
		"context": context_label.text,
		"root_table_menu": _root_table_menu,
		"compact_page": _compact_page,
		"quick_navigation": quick_snapshot,
		"codex_surface": codex_surface.call("debug_snapshot") if codex_surface != null and codex_surface.has_method("debug_snapshot") else {},
		"catalog_navigation_visible": catalog_nav_row.visible,
		"continue_visible": continue_button.visible,
		"back_visible": back_button.visible,
	}


func hide_global_navigation() -> void:
	continue_button.visible = false
	back_button.visible = false
	run_save_label.visible = false
	nav_row.visible = false


func set_catalog_navigation(data: Dictionary) -> void:
	catalog_prev_button.text = str(data.get("prev_text", "Previous"))
	catalog_next_button.text = str(data.get("next_text", "Next"))
	catalog_back_button.text = str(data.get("back_text", "返回"))
	catalog_prev_button.visible = bool(data.get("prev_visible", false))
	catalog_next_button.visible = bool(data.get("next_visible", false))
	catalog_back_button.visible = bool(data.get("back_visible", false))
	catalog_nav_row.visible = catalog_prev_button.visible or catalog_next_button.visible or catalog_back_button.visible


func refresh_menu_layout(viewport_size: Vector2 = Vector2.ZERO, root_table_menu: bool = false, compact_page: bool = false) -> void:
	if viewport_size == Vector2.ZERO and get_viewport() != null:
		viewport_size = get_viewport().get_visible_rect().size
	if viewport_size == Vector2.ZERO:
		viewport_size = Vector2(960, 640)
	var compact := viewport_size.x < 900.0 or viewport_size.y < 620.0
	var compact_height := viewport_size.y < 760.0
	var wide := viewport_size.x >= 1400.0 and viewport_size.y >= 780.0
	surface_panel.add_theme_stylebox_override("panel", _root_surface_style() if root_table_menu else _surface_style())
	var pause_dialog := not root_table_menu and title_label.text == "暂停菜单"
	var side_anchor := 0.025 if compact else (0.10 if wide else 0.07)
	var vertical_anchor := 0.025 if compact else (0.065 if wide else 0.055)
	if root_table_menu:
		side_anchor = 0.0
		vertical_anchor = 0.0
	elif pause_dialog:
		side_anchor = 0.27 if wide else (0.14 if compact else 0.22)
		vertical_anchor = 0.22 if wide else (0.12 if compact else 0.19)
	elif compact_page:
		side_anchor = 0.18 if wide else (0.12 if compact else 0.14)
		vertical_anchor = 0.12 if wide else (0.04 if compact_height else 0.09)
	surface_panel.anchor_left = side_anchor
	surface_panel.anchor_right = 1.0 - side_anchor
	surface_panel.anchor_top = vertical_anchor
	surface_panel.anchor_bottom = (0.72 if wide else (0.82 if compact else 0.74)) if pause_dialog else ((0.78 if wide else (0.96 if compact_height else 0.84)) if compact_page else 1.0 - vertical_anchor)
	surface_panel.custom_minimum_size = Vector2(540, 320) if pause_dialog else (Vector2(760, 430) if compact_page else (Vector2(760, 500) if root_table_menu or compact else Vector2(760, 520)))
	var horizontal_margin := 0 if root_table_menu else (14 if compact_page else (14 if compact else (28 if wide else 22)))
	var vertical_margin := 0 if root_table_menu else (10 if compact_page else (12 if compact else (22 if wide else 18)))
	shell_margin.add_theme_constant_override("margin_left", horizontal_margin)
	shell_margin.add_theme_constant_override("margin_right", horizontal_margin)
	shell_margin.add_theme_constant_override("margin_top", vertical_margin)
	shell_margin.add_theme_constant_override("margin_bottom", vertical_margin)
	title_label.add_theme_font_size_override("font_size", 30 if root_table_menu and compact else (44 if root_table_menu and wide else (38 if root_table_menu else (28 if compact_page else (29 if compact else (36 if wide else 33))))))
	context_label.add_theme_font_size_override("font_size", 12 if compact else 13)
	hint_label.add_theme_font_size_override("font_size", 12 if compact else 13)
	body_label.add_theme_font_size_override("font_size", 16 if compact else 17)
	content_box.size_flags_vertical = Control.SIZE_EXPAND_FILL if root_table_menu else Control.SIZE_FILL
	preview_box.size_flags_vertical = Control.SIZE_EXPAND_FILL if root_table_menu else Control.SIZE_FILL
	preview_box.custom_minimum_size = Vector2(0, maxf(520.0, viewport_size.y)) if root_table_menu else Vector2.ZERO
	if content_scroll != null:
		content_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if root_table_menu else ScrollContainer.SCROLL_MODE_AUTO
	nav_row.add_theme_constant_override("separation", 6 if compact else 10)
	quick_nav_row.add_theme_constant_override("separation", 4 if compact else 8)
	if quick_navigation != null and quick_navigation.has_method("set_compact"):
		quick_navigation.call("set_compact", compact)
	catalog_nav_row.add_theme_constant_override("separation", 6 if compact else 8)
	for button in [continue_button, back_button, catalog_prev_button, catalog_next_button, catalog_back_button]:
		button.custom_minimum_size = Vector2(136 if compact else 152, 40 if compact else 44)
		button.add_theme_font_size_override("font_size", 14 if compact else 16)


func _connect_buttons() -> void:
	if not continue_button.pressed.is_connected(_on_continue_pressed):
		continue_button.pressed.connect(_on_continue_pressed)
	if not back_button.pressed.is_connected(_on_back_pressed):
		back_button.pressed.connect(_on_back_pressed)
	if not catalog_prev_button.pressed.is_connected(_on_prev_pressed):
		catalog_prev_button.pressed.connect(_on_prev_pressed)
	if not catalog_next_button.pressed.is_connected(_on_next_pressed):
		catalog_next_button.pressed.connect(_on_next_pressed)
	if not catalog_back_button.pressed.is_connected(_on_catalog_back_pressed):
		catalog_back_button.pressed.connect(_on_catalog_back_pressed)
	if not body_disclosure_button.pressed.is_connected(_on_body_disclosure_pressed):
		body_disclosure_button.pressed.connect(_on_body_disclosure_pressed)
	if quick_navigation != null and quick_navigation.has_signal("action_requested"):
		var callback := Callable(self, "_on_quick_nav_action_requested")
		if not quick_navigation.is_connected("action_requested", callback):
			quick_navigation.connect("action_requested", callback)
	if codex_surface != null and codex_surface.has_signal("action_requested"):
		var codex_callback := Callable(self, "_on_codex_action_requested")
		if not codex_surface.is_connected("action_requested", codex_callback):
			codex_surface.connect("action_requested", codex_callback)


func _style_shell() -> void:
	surface_panel.add_theme_stylebox_override("panel", _surface_style())
	title_label.add_theme_font_size_override("font_size", 31)
	title_label.add_theme_color_override("font_color", Color("#f8fafc"))
	context_label.add_theme_font_size_override("font_size", 11)
	context_label.add_theme_color_override("font_color", Color("#94a3b8"))
	hint_label.add_theme_font_size_override("font_size", 10)
	hint_label.add_theme_color_override("font_color", Color("#dbeafe"))
	body_label.add_theme_font_size_override("font_size", 15)
	body_label.add_theme_color_override("font_color", Color("#cbd5e1"))
	run_save_label.add_theme_font_size_override("font_size", 12)
	run_save_label.add_theme_color_override("font_color", Color("#94a3b8"))
	_style_button(continue_button, Color("#22c55e"), true)
	_style_button(back_button, Color("#38bdf8"))
	_style_button(catalog_prev_button, Color("#93c5fd"))
	_style_button(catalog_next_button, Color("#93c5fd"))
	_style_button(catalog_back_button, Color("#facc15"))
	_style_button(body_disclosure_button, Color("#22d3ee"))
	body_disclosure_button.add_theme_font_size_override("font_size", 12)


func _style_button(button: Button, accent: Color, primary: bool = false) -> void:
	var fill := Color("#101d30").lerp(accent, 0.20 if primary else 0.10)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", _card_style(accent if primary else Color("#2e4863"), fill, 1, 7))
	button.add_theme_stylebox_override("hover", _card_style(Color("#e5b55a").lerp(accent, 0.35), fill.lightened(0.09), 1, 7))
	button.add_theme_stylebox_override("pressed", _card_style(Color("#f5d68a"), fill.darkened(0.08), 1, 7))
	button.add_theme_stylebox_override("disabled", _card_style(Color("#21354a"), Color("#070e1a"), 1, 7))
	var focus_style := StyleBoxFlat.new()
	focus_style.draw_center = false
	focus_style.border_color = Color("#f5d68a")
	focus_style.set_border_width_all(2)
	focus_style.set_corner_radius_all(8)
	focus_style.expand_margin_left = 2.0
	focus_style.expand_margin_right = 2.0
	focus_style.expand_margin_top = 2.0
	focus_style.expand_margin_bottom = 2.0
	button.add_theme_stylebox_override("focus", focus_style)
	button.add_theme_color_override("font_color", Color("#f5f0e6"))
	button.add_theme_color_override("font_disabled_color", Color("#556678"))
	button.add_theme_font_size_override("font_size", 15)


func _card_style(accent: Color, fill: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = accent
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	return style


func _surface_style() -> StyleBoxFlat:
	var style := _card_style(Color("#c9a255"), Color("#0b1526"), 2, 10)
	style.shadow_color = Color(0.0, 0.02, 0.05, 0.65)
	style.shadow_size = 16
	style.shadow_offset = Vector2(0, 6)
	return style


func _root_surface_style() -> StyleBoxFlat:
	var style := _card_style(Color("#070e1a"), Color("#070e1a"), 0, 0)
	style.set_content_margin(SIDE_LEFT, 0.0)
	style.set_content_margin(SIDE_RIGHT, 0.0)
	style.set_content_margin(SIDE_TOP, 0.0)
	style.set_content_margin(SIDE_BOTTOM, 0.0)
	return style


func _dictionary_vector2(data: Dictionary, key: String, fallback: Vector2) -> Vector2:
	var value: Variant = data.get(key, fallback)
	if value is Vector2:
		return value as Vector2
	return fallback


func _on_continue_pressed() -> void:
	continue_requested.emit()


func _on_back_pressed() -> void:
	main_menu_requested.emit()


func _on_prev_pressed() -> void:
	catalog_step_requested.emit(-1)


func _on_next_pressed() -> void:
	catalog_step_requested.emit(1)


func _on_catalog_back_pressed() -> void:
	catalog_back_requested.emit()


func _on_body_disclosure_pressed() -> void:
	if not _body_detail_available:
		return
	_body_detail_expanded = not _body_detail_expanded
	body_label.visible = _body_detail_expanded
	_refresh_body_disclosure()


func _refresh_body_disclosure() -> void:
	if body_disclosure_button == null:
		return
	body_disclosure_button.text = "收起详细经济证据" if _body_detail_expanded else "展开详细经济证据"
	body_disclosure_button.tooltip_text = "收起完整公开经济说明，回到摘要。" if _body_detail_expanded else "展开完整公开经济说明；仪表板摘要保持在页面上方。"


func _on_quick_nav_action_requested(action_id: String) -> void:
	if action_id == "intel":
		application_intent_requested.emit(IntelApplicationIntent.open())
	else:
		quick_nav_action_requested.emit(action_id)


func _on_codex_action_requested(action_id: String, payload: Dictionary) -> void:
	codex_action_requested.emit(action_id, payload.duplicate(true))
