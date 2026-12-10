extends PanelContainer
class_name SpaceSyndicateMenuRootLobby

signal action_requested(action_id: String)
signal setup_requested()
signal rules_requested()
signal compendium_requested()

const ThemeTokens := preload("res://scripts/ui/v076/v076_tabletop_theme_tokens.gd")

@onready var title_label: Label = %MainMenuLobbyTitle
@onready var status_label: Label = %MainMenuLobbyStatus
@onready var backdrop_art: Control = %MainMenuPlanetBackdrop
@onready var planet_panel: PanelContainer = %MainMenuPlanetMedallion
@onready var planet_art: Control = %MainMenuPlanetArt
@onready var planet_mark_label: Label = %MainMenuPlanetMark
@onready var planet_title_label: Label = %MainMenuPlanetTitle
@onready var planet_hint_label: Label = %MainMenuPlanetHint
@onready var chip_rail: Container = %MainMenuLobbyChipRail
@onready var right_column: VBoxContainer = %MainMenuLobbyRightColumn
@onready var table_line_label: Label = %MainMenuLobbyTableLine
@onready var action_grid: GridContainer = %MainMenuLobbyActionGrid
@onready var utility_rail: HFlowContainer = %MainMenuUtilityRail

var _buttons_by_id: Dictionary = {}
var primary_button: Button
var _restore_readout: Label
var _restore_bar: ProgressBar


func _ready() -> void:
	set_lobby({})


func set_lobby(data: Dictionary) -> void:
	_buttons_by_id = {}
	primary_button = null
	_restore_readout = null
	_restore_bar = null
	var accent := _dictionary_color(data, "accent", ThemeTokens.BRASS_GOLD)
	tooltip_text = str(data.get("tooltip", ""))
	add_theme_stylebox_override("panel", _transparent_style())
	planet_panel.add_theme_stylebox_override("panel", _transparent_style())
	_configure_commercial_lobby_layout()
	if backdrop_art != null and backdrop_art.has_method("set_art"):
		backdrop_art.call("set_art", data)
	if planet_art != null:
		planet_art.visible = false
	var compact_h := _is_compact_height_viewport()
	title_label.text = str(data.get("title", "SPACE SYNDICATE"))
	title_label.tooltip_text = str(data.get("title_tooltip", title_label.text))
	title_label.add_theme_font_size_override("font_size", 36 if compact_h else 44)
	title_label.add_theme_color_override("font_color", ThemeTokens.INK_IVORY)
	title_label.add_theme_color_override("font_shadow_color", Color(0.01, 0.03, 0.08, 0.85))
	title_label.add_theme_constant_override("shadow_offset_x", 0)
	title_label.add_theme_constant_override("shadow_offset_y", 2)

	status_label.text = str(data.get("status", ""))
	status_label.tooltip_text = str(data.get("status_tooltip", status_label.text))
	status_label.add_theme_font_size_override("font_size", 12)
	status_label.add_theme_color_override("font_color", ThemeTokens.BRASS_GOLD)

	planet_title_label.text = str(data.get("planet_title", ""))
	planet_hint_label.text = str(data.get("planet_hint", ""))
	table_line_label.text = str(data.get("planet_hint", data.get("table_line", "")))
	table_line_label.tooltip_text = str(data.get("table_tooltip", table_line_label.text))
	table_line_label.add_theme_font_size_override("font_size", 13)
	table_line_label.add_theme_color_override("font_color", ThemeTokens.INK_SECONDARY)
	table_line_label.visible = not table_line_label.text.strip_edges().is_empty()

	_render_chips(data.get("chips", []))
	_render_hierarchy(data.get("actions", []), data.get("utilities", []), accent)
	action_grid.columns = 1


func _is_compact_height_viewport() -> bool:
	var vp_height := get_viewport().get_visible_rect().size.y if get_viewport() != null else 800.0
	return vp_height > 0.0 and vp_height < 780.0


func _configure_commercial_lobby_layout() -> void:
	var compact_h := _is_compact_height_viewport()
	var lobby_margin := get_node_or_null("MainMenuPlanetLobbyMargin") as MarginContainer
	if lobby_margin != null:
		lobby_margin.add_theme_constant_override("margin_left", 28 if compact_h else 44)
		lobby_margin.add_theme_constant_override("margin_right", 36 if compact_h else 64)
		lobby_margin.add_theme_constant_override("margin_top", 20 if compact_h else 36)
		lobby_margin.add_theme_constant_override("margin_bottom", 20 if compact_h else 36)
	if right_column != null:
		right_column.size_flags_horizontal = Control.SIZE_SHRINK_END
		right_column.custom_minimum_size = Vector2(400 if compact_h else 452, 0)
		right_column.add_theme_constant_override("separation", 10 if compact_h else 14)
	if action_grid != null:
		action_grid.add_theme_constant_override("v_separation", 8 if compact_h else 10)
	if utility_rail != null:
		utility_rail.add_theme_constant_override("h_separation", 7)
		utility_rail.add_theme_constant_override("v_separation", 6 if compact_h else 8)


func show_restore_progress(state: Dictionary) -> void:
	if state.is_empty() or not is_instance_valid(primary_button) or primary_button != get_load_run_button():
		return
	if not is_instance_valid(_restore_readout):
		var box := primary_button.get_parent()
		primary_button.tooltip_text = ""
		var command_card := box.get_parent() as PanelContainer
		if command_card != null:
			command_card.tooltip_text = ""
		get_viewport().update_mouse_cursor_state.call_deferred()
		var previous := box.get_node_or_null("MainMenuCommandDetail") as Label
		if is_instance_valid(previous):
			previous.hide()
		_restore_readout = Label.new()
		_restore_readout.name = "SavedMatchProgressText"
		_restore_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_restore_readout.add_theme_font_size_override("font_size", 16)
		_restore_readout.add_theme_color_override("font_color", ThemeTokens.INK_IVORY)
		box.add_child(_restore_readout)
		_restore_bar = ProgressBar.new()
		_restore_bar.name = "SavedMatchProgress"
		_restore_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_restore_bar.show_percentage = false
		_restore_bar.custom_minimum_size.y = 7.0
		for style_name: String in ["background", "fill"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("#344156") if style_name == "background" else ThemeTokens.BRASS_GOLD
			style.set_corner_radius_all(3)
			_restore_bar.add_theme_stylebox_override(style_name, style)
		box.add_child(_restore_bar)
	var is_replaying: bool = state.stage == "replaying"
	_restore_bar.visible = is_replaying
	if is_replaying:
		_restore_bar.value = state.percent
		_restore_readout.text = tr("正在重现对局 · %d%%", &"save_recovery") % state.percent
	elif state.stage == "finishing":
		_restore_readout.text = tr("正在核对存档…", &"save_recovery")
	else:
		_restore_readout.text = tr("正在准备牌桌…", &"save_recovery")


func get_load_run_button() -> Button:
	return _buttons_by_id.get("load_run", null) as Button


func get_action_button(action_id: String) -> Button:
	return _buttons_by_id.get(action_id, null) as Button


func _render_chips(entries_variant: Variant) -> void:
	_clear_children(chip_rail)
	# Keep the hero artwork completely unobstructed; chips stay hidden on cover.
	if chip_rail != null:
		chip_rail.visible = false
	if not (entries_variant is Array):
		return


func _render_hierarchy(actions_variant: Variant, utilities_variant: Variant, _accent: Color) -> void:
	_clear_children(action_grid)
	_clear_children(utility_rail)
	var actions: Array[Dictionary] = []
	if actions_variant is Array:
		for item in actions_variant:
			if item is Dictionary:
				actions.append((item as Dictionary).duplicate(true))
	var utilities: Array[Dictionary] = []
	if utilities_variant is Array:
		for item in utilities_variant:
			if item is Dictionary:
				utilities.append((item as Dictionary).duplicate(true))

	# A live table or saved standard game takes priority over starting another game.
	var hero_entry: Dictionary = {}
	var secondary_entries: Array[Dictionary] = []
	var remaining_utilities: Array[Dictionary] = []

	for util in utilities:
		var resume_live: bool = util.get("id") == "continue" and not bool(util.get("disabled", true))
		var resume_saved: bool = util.get("id") == "load_run" and bool(util.get("featured", false))
		if hero_entry.is_empty() and (resume_live or resume_saved):
			hero_entry = util
		else:
			remaining_utilities.append(util)

	if hero_entry.is_empty():
		for act in actions:
			if str(act.get("id", "")) == "new_run" and not bool(act.get("disabled", false)):
				hero_entry = act
			else:
				secondary_entries.append(act)
		if hero_entry.is_empty() and not secondary_entries.is_empty():
			hero_entry = secondary_entries.pop_front()
	else:
		secondary_entries = actions

	if not hero_entry.is_empty():
		_add_hero_command_card(hero_entry)

	# Subordinate secondary links (Tutorial / Card Library / etc.) in clean quiet maritime slate rows.
	for entry in secondary_entries:
		_add_secondary_row(entry)

	# Quiet utility links at bottom.
	for util in remaining_utilities:
		_add_utility_button(util)


func _add_hero_command_card(entry: Dictionary) -> void:
	var compact_h := _is_compact_height_viewport()
	var panel := PanelContainer.new()
	panel.name = "MainMenuCommandCard"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.tooltip_text = str(entry.get("tooltip", entry.get("detail", "")))
	panel.add_theme_stylebox_override("panel", ThemeTokens.panel_style(
		Color("#131f33", 0.92),
		ThemeTokens.BRASS_GOLD,
		2,
		10,
		16,
		14.0,
		12.0 if compact_h else 14.0
	))
	action_grid.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6 if compact_h else 8)
	panel.add_child(box)

	var button := _action_button(entry, ThemeTokens.BRASS_GOLD, true)
	primary_button = button
	button.custom_minimum_size = Vector2(0, 48 if compact_h else 56)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(button)

	var detail_text := str(entry.get("detail", entry.get("tooltip", ""))).strip_edges()
	if not detail_text.is_empty():
		var meta := Label.new()
		meta.name = "MainMenuCommandDetail"
		meta.text = detail_text
		meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var recovery: bool = entry.get("recovery", false)
		meta.add_theme_font_size_override("font_size", 16 if recovery else 12)
		meta.add_theme_color_override("font_color", ThemeTokens.INK_IVORY if recovery else ThemeTokens.INK_SECONDARY)
		box.add_child(meta)


func _add_secondary_row(entry: Dictionary) -> void:
	var compact_h := _is_compact_height_viewport()
	var accent := _dictionary_color(entry, "accent", ThemeTokens.CHART_CYAN)
	var button := _action_button(entry, accent, false)
	button.name = "MainMenuSecondaryButton"
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 36 if compact_h else 40)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 14)
	action_grid.add_child(button)


func _add_utility_button(entry: Dictionary) -> void:
	var accent := _dictionary_color(entry, "accent", ThemeTokens.CHART_CYAN)
	var button := _action_button(entry, accent, false)
	button.name = "MainMenuUtilityButton"
	button.custom_minimum_size = Vector2(106, 30)
	button.add_theme_font_size_override("font_size", 12)
	if str(entry.get("id", "")) == "continue" and button.disabled:
		button.hide()
	utility_rail.add_child(button)


func _action_button(entry: Dictionary, accent: Color, hero: bool) -> Button:
	var button := Button.new()
	var action_id := str(entry.get("id", ""))
	button.text = str(entry.get("label", action_id))
	button.tooltip_text = str(entry.get("tooltip", entry.get("detail", button.text)))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if hero else Control.SIZE_SHRINK_BEGIN
	button.disabled = bool(entry.get("disabled", false))
	ThemeTokens.apply_button_skin(button, accent, hero and not button.disabled, 18 if hero else 13)
	if action_id != "":
		_buttons_by_id[action_id] = button
		if action_id == "new_run":
			button.pressed.connect(_emit_setup)
		elif action_id == "rules":
			button.pressed.connect(_emit_rules)
		elif action_id == "compendium":
			button.pressed.connect(_emit_compendium)
		else:
			button.pressed.connect(_emit_action.bind(action_id))
	return button


func _emit_action(action_id: String) -> void:
	action_requested.emit(action_id)


func _emit_setup() -> void:
	setup_requested.emit()


func _emit_rules() -> void:
	rules_requested.emit()


func _emit_compendium() -> void:
	compendium_requested.emit()


func _dictionary_color(data: Dictionary, key: String, fallback: Color) -> Color:
	var value: Variant = data.get(key, fallback)
	if value is Color:
		return value as Color
	return fallback


func _transparent_style() -> StyleBoxEmpty:
	return StyleBoxEmpty.new()


func _clear_children(node: Node) -> void:
	if node == null:
		return
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
