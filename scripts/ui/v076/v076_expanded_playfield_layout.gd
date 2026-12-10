extends Control
## Reversible geometry for the existing table. No gameplay or projection owner.
## The production composition binds this module after the inherited screen is ready.
## Original node ancestry and card/target signals are deliberately retained.

signal candidate_changed(enabled: bool)
signal layout_applied(snapshot: Dictionary)

const QueuedActionsSideRailScript := preload("res://scripts/ui/v076/v076_queued_actions_side_rail.gd")
const FLAG := "V076_EXPANDED_PLAYFIELD_LAYOUT"
const SCHEMA := "V076ExpandedPlayfieldLayoutV1"
const GUTTER := 12.0
const GAP := 8.0
const WINDOW_HEADER := 34.0
const WINDOW_PADDING := 8.0
const PANEL_COPY := {
	"roster": ["玩家", "打开或收起玩家面板。"],
	"feed": ["行动记录", "打开或收起行动记录面板。"],
	"public": ["公开排列", "打开或收起公开排列面板。"],
	"combat": ["战斗与技能", "打开或收起战斗与技能面板。"],
}
const PATHS := {
	"root": "RootMargin",
	"shell": "RootMargin/Shell",
	"header": "RootMargin/Shell/Header",
	"supply": "RootMargin/Shell/TrackPanel",
	"table": "RootMargin/Shell/TableArea",
	"roster": "RootMargin/Shell/TableArea/RosterPanel",
	"planet": "RootMargin/Shell/TableArea/PlanetBoard",
	"planet_stage": "RootMargin/Shell/TableArea/PlanetBoard/PlanetRows/PlanetStageViewport",
	"sidebar": "RootMargin/Shell/TableArea/V075RightSidebar",
	"combat": "RootMargin/Shell/TableArea/V075RightSidebar/V075CombatStackHost",
	"combat_overlay": "RootMargin/Shell/TableArea/V075RightSidebar/V075CombatStackHost/V075CombatOverlay",
	"feed": "RootMargin/Shell/TableArea/V075RightSidebar/PublicActionFeedPanel",
	"target": "RootMargin/Shell/TargetPanel",
	"hand": "RootMargin/Shell/DockPanel",
	"assets": "RootMargin/Shell/DockPanel/DockMargin/DockRows/DockHeader/AssetRail",
	"public": "RootMargin/Shell/TableArea/PlanetBoard/PlanetRows/PlanetStageViewport/CentralPublicActionArrangement",
}

var _player_table := false
var _wallet_open := true
var _queued_actions_rail: V076QueuedActionsSideRail = null
var _wallet_button: Button
var _surface_styles := {}
var _region_center: CenterContainer
var _region_dim: ColorRect
var _screen: Control
var _nodes: Dictionary = {}
var _original: Array[Dictionary] = []
var _enabled := false
var _requested_enabled := false
var _focus := false
var _focus_visibility: Dictionary = {}
var _pending := false
var _applying := false
var _exiting := false
var _generation := 0
var _last_snapshot: Dictionary = {}
var _last_error := ""
var _toolbar: HBoxContainer
var _toolbar_spacer: Control
var _battle_actions: HBoxContainer
var _battle_actions_parent: Control
var _battle_actions_index := 0
var _toolbar_focus_links: Array[Dictionary] = []
var _supply_bottom_id: int = 0
var _supply_header_id: int = 0
var _panel_frames: Dictionary = {}
var _panel_buttons: Dictionary = {}
var _opened := {"roster": false, "feed": false, "public": false, "combat": false}
var _panel_positions: Dictionary = {}
var _temporary_public_drop := false
var _drag_panel := ""
var _drag_offset := Vector2.ZERO
var _front_sequence := 0


func _ready() -> void:
	set_process_input(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 80
	_build_surface()
	_requested_enabled = OS.get_environment(FLAG) == "1"
	if not is_instance_valid(_screen) and get_parent() is Control:
		var parent_control := get_parent() as Control
		if parent_control.has_node(NodePath(PATHS["planet"])):
			bind_screen(parent_control)
	set_candidate_enabled(_requested_enabled)


func bind_screen(screen: Control) -> bool:
	if _exiting:
		return false
	if screen == _screen and not _nodes.is_empty():
		return true
	if _enabled:
		set_candidate_enabled(false)
	_disconnect_screen()
	_nodes.clear()
	_original.clear()
	_screen = screen
	_last_error = ""
	if not is_instance_valid(screen):
		_last_error = "screen_missing"
		return false
	for key in PATHS:
		var node := screen.get_node_or_null(NodePath(str(PATHS[key]))) as Control
		if node == null:
			_last_error = "required_surface_missing:" + str(key)
			_nodes.clear()
			return false
		_nodes[key] = node
	# The floating drawer has its own title. Remember the optional embedded
	# heading with the other restored surfaces for the return to table view.
	var roster_title := (_nodes["roster"] as Control).get_node_or_null("RosterMargin/RosterRows/RosterTitle") as Label
	if roster_title != null:
		_nodes["roster_title"] = roster_title
	_battle_actions = screen.get_node_or_null("%WindowControls") as HBoxContainer
	if is_instance_valid(_battle_actions):
		_battle_actions_parent = _battle_actions.get_parent() as Control
		_battle_actions_index = _battle_actions.get_index()
	_region_center = screen.get_node_or_null("OverlayLayer/RegionPopup/Center") as CenterContainer
	_region_dim = screen.get_node_or_null("OverlayLayer/RegionPopup/Dim") as ColorRect
	if not screen.resized.is_connected(request_layout):
		screen.resized.connect(request_layout)
	var vp := screen.get_viewport()
	if vp != null and not vp.size_changed.is_connected(request_layout):
		vp.size_changed.connect(request_layout)
	if not screen.tree_exiting.is_connected(_on_screen_exiting):
		screen.tree_exiting.connect(_on_screen_exiting)
	# Only resize/minimum changes request work. Never subscribe to every
	# Container sort or rebuild/layout the table every frame.
	var hand := _nodes["hand"] as Control
	if not hand.minimum_size_changed.is_connected(request_layout):
		hand.minimum_size_changed.connect(request_layout)
	var arrangement := _nodes["public"] as V075PublicActionArrangement
	if is_instance_valid(arrangement) and not arrangement.resolution_window_changed.is_connected(request_layout):
		arrangement.resolution_window_changed.connect(request_layout)
	if _requested_enabled:
		set_candidate_enabled(true)
	return true


func set_candidate_enabled(enabled: bool) -> void:
	if _exiting:
		_requested_enabled = false
		_enabled = false
		return
	_requested_enabled = enabled
	if enabled == _enabled:
		if enabled:
			request_layout()
		return
	if enabled:
		if _nodes.is_empty() or not is_instance_valid(_screen):
			_last_error = "bind_screen_required"
			return
		_capture_original()
		if _nodes.has("roster_title"):
			(_nodes["roster_title"] as Label).hide()
		_enabled = true
		_focus = false
		_focus_visibility.clear()
		# Reuse the live resource rail outside the old crowded DockHeader HBox.
		# Original parent/path and every authority-owned child remain unchanged.
		(_nodes["assets"] as Control).set_as_top_level(true)
		refresh_asset_readability()
		((_nodes["assets"] as Control).get_parent() as Control).update_minimum_size()
		if _player_table:
			_apply_table_surfaces()
		refresh_panel_language()
		_wallet_button.visible = _player_table
		_toolbar.get_node("RestoreOriginalLayoutButton").visible = not _player_table
		_toolbar.visible = true
		_link_toolbar_focus()
		set_process_input(true)
		request_layout()
	else:
		_enabled = false
		_sync_battle_actions()
		_temporary_public_drop = false
		_focus = false
		_drag_panel = ""
		refresh_asset_readability()
		_unlink_toolbar_focus()
		if _player_table and is_instance_valid(_region_center):
			_region_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_region_dim.show()
		_restore_table_surfaces()
		_restore_original()
		_focus_visibility.clear()
		if is_instance_valid(_toolbar):
			_toolbar.visible = false
		if is_instance_valid(_queued_actions_rail):
			_queued_actions_rail.visible = false
		for frame in _panel_frames.values():
			(frame as Control).visible = false
		set_process_input(false)
	candidate_changed.emit(_enabled)


func open_player_table() -> void:
	# The ordinary Start Game control chooses the default table presentation.
	# The view switch remains available for returning to the horizontal table.
	_player_table = true
	_wallet_button.show()
	_toolbar.get_node("RestoreOriginalLayoutButton").hide()
	_opened["combat"] = false
	_wallet_open = true
	_wallet_button.set_pressed_no_signal(true)
	set_candidate_enabled(true)
	_apply_table_surfaces()
	request_layout()


func _apply_table_surfaces() -> void:
	for key in ["header", "supply", "hand", "target"]:
		var panel := _nodes[key] as PanelContainer
		if not is_instance_valid(panel) or _surface_styles.has(key):
			continue
		_surface_styles[key] = panel.get_theme_stylebox("panel") if panel.has_theme_stylebox_override("panel") else null
		var style := StyleBoxFlat.new()
		if key == "target":
			style.bg_color = Color("#0a1423", 0.72)
			style.border_color = Color("#2e4863", 0.50)
			style.set_border_width_all(1)
			style.set_corner_radius_all(5)
			style.content_margin_left = 8.0
			style.content_margin_right = 8.0
			style.content_margin_top = 2.0
			style.content_margin_bottom = 2.0
		else:
			style.bg_color = Color("#0b1526", 0.96)
			style.border_color = Color("#c9a255", 0.36) if key == "header" else Color("#28415a", 0.85)
			style.set_border_width_all(1)
			style.set_corner_radius_all(8)
			style.shadow_color = Color(0.0, 0.02, 0.06, 0.42)
			style.shadow_size = 8
			style.shadow_offset = Vector2(0.0, 3.0)
		panel.add_theme_stylebox_override("panel", style)


func _restore_table_surfaces() -> void:
	for key in _surface_styles:
		var panel := _nodes[key] as PanelContainer
		if _surface_styles[key] == null:
			panel.remove_theme_stylebox_override("panel")
		else:
			panel.add_theme_stylebox_override("panel", _surface_styles[key])
	_surface_styles.clear()


func _set_wallet_open(open: bool) -> void:
	_wallet_open = open
	request_layout()


func candidate_enabled() -> bool:
	return _enabled


func is_player_table_active() -> bool:
	return _enabled and _player_table


func queued_actions_rail() -> V076QueuedActionsSideRail:
	return _queued_actions_rail


func refresh_asset_readability() -> void:
	## Called once after the original owner rebuilds the six resource groups.
	## No per-frame or Container-sort subscription and no authority model lookup.
	if _exiting:
		return
	for group in _asset_readability_groups():
		group.call("set_readable_display_enabled", _enabled)
	request_layout()


func asset_readability_snapshot() -> Dictionary:
	var groups := _asset_readability_groups()
	var enabled_count := 0
	var minimum_name_size := 0
	var minimum_value_size := 0
	var maximum_group_width := 0.0
	var maximum_group_height := 0.0
	var value_parity := true
	var restored := true
	for group in groups:
		var facts := group.call("readable_display_snapshot") as Dictionary
		if bool(facts.get("enabled", false)):
			enabled_count += 1
			var name_size := int(facts.get("name_font_size", 0))
			var value_size := int(facts.get("value_font_size", 0))
			minimum_name_size = name_size if minimum_name_size == 0 else mini(minimum_name_size, name_size)
			minimum_value_size = value_size if minimum_value_size == 0 else mini(minimum_value_size, value_size)
		var group_minimum := facts.get("minimum", Vector2.ZERO) as Vector2
		maximum_group_width = maxf(maximum_group_width, group_minimum.x)
		maximum_group_height = maxf(maximum_group_height, group_minimum.y)
		value_parity = value_parity and bool(facts.get("value_matches_available_model", false))
		restored = restored and bool(facts.get("original_pip_row_restored", false)) and bool(facts.get("original_style_restored", false))
	return {
		"group_count": groups.size(), "enabled_group_count": enabled_count,
		"minimum_name_font_size": minimum_name_size,
		"minimum_value_font_size": minimum_value_size,
		"maximum_group_minimum_width": maximum_group_width,
		"maximum_group_minimum_height": maximum_group_height,
		"available_value_parity": value_parity,
		"original_groups_restored": restored,
	}


func _asset_readability_groups() -> Array[Control]:
	var result: Array[Control] = []
	var assets := _nodes.get("assets") as Control
	if not is_instance_valid(assets):
		return result
	for grid in assets.get_children():
		for group in grid.get_children():
			if group is Control and group.has_method("set_readable_display_enabled") and group.has_method("readable_display_snapshot"):
				result.append(group as Control)
				if result.size() >= 6:
					return result
	return result


func supply_host() -> Control:
	return _nodes.get("supply") as Control


func floating_host() -> Control:
	return self


func roster_button_rect() -> Rect2:
	var button := _panel_buttons.get("roster") as Button
	if _enabled and is_instance_valid(button) and button.is_visible_in_tree():
		return button.get_global_rect()
	return Rect2()


func get_supply_rect() -> Rect2:
	return _last_snapshot.get("supply_rect", Rect2()) as Rect2


func get_planet_rect() -> Rect2:
	return _last_snapshot.get("planet_rect", Rect2()) as Rect2


func set_planet_focus_enabled(enabled: bool) -> void:
	if not _enabled or enabled == _focus:
		return
	_drag_panel = ""
	if enabled:
		_focus_visibility.clear()
		for key in ["header", "supply", "target", "hand", "assets"]:
			_focus_visibility[key] = (_nodes[key] as Control).visible
	else:
		for key in _focus_visibility:
			var node := _nodes.get(key) as Control
			if is_instance_valid(node):
				node.visible = bool(_focus_visibility[key])
		_focus_visibility.clear()
	_focus = enabled
	if enabled:
		_unlink_toolbar_focus()
	else:
		_link_toolbar_focus()
	request_layout()


func show_hand_drop_target() -> void:
	if not _enabled or _focus or bool(_opened["public"]):
		return
	show_panel("public", true)
	if _player_table:
		_temporary_public_drop = true
		call_deferred("_retire_hand_drop_target")


func _retire_hand_drop_target() -> void:
	if not _temporary_public_drop or not is_inside_tree():
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or get_viewport().gui_is_dragging():
		return
	show_panel("public", false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and _temporary_public_drop:
		call_deferred("_retire_hand_drop_target")
	elif what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh_panel_language()


func show_panel(panel: String, show: bool = true) -> void:
	if not _enabled or not _opened.has(panel):
		return
	if panel == "public":
		_temporary_public_drop = false
	_opened[panel] = show
	# Information windows share a default location. Keep one of these open
	# at a time; combat remains independent and no owner state is discarded.
	if show and panel in ["roster", "feed", "public"]:
		for other in ["roster", "feed", "public"]:
			if other != panel:
				_opened[other] = false
	if show:
		_raise_panel(panel)
	if not show and _drag_panel == panel:
		_drag_panel = ""
	request_layout()


func request_layout() -> void:
	if _exiting or not _enabled or _pending or _applying or not is_inside_tree():
		return
	_pending = true
	call_deferred("_apply_requested_layout")


func layout_snapshot() -> Dictionary:
	var result := _last_snapshot.duplicate(true)
	result["schema"] = SCHEMA
	result["candidate_enabled"] = _enabled
	result["focus_enabled"] = _focus
	result["layout_pending"] = _pending
	result["generation"] = _generation
	result["last_error"] = _last_error
	result["original_parent_restored"] = _parents_match()
	result["opened_panels"] = _opened.duplicate()
	result["resource_readability"] = asset_readability_snapshot()
	return result


func _apply_requested_layout() -> void:
	_pending = false
	if _exiting or not _enabled or not is_instance_valid(_screen) or not is_inside_tree():
		return
	var viewport_size := _screen.get_viewport_rect().size
	if viewport_size.x < 1.0 or viewport_size.y < 1.0:
		return
	_applying = true
	var wide := viewport_size.x >= 1500.0 and viewport_size.y >= 880.0
	var safe := Rect2(Vector2(GUTTER, 10.0), viewport_size - Vector2(GUTTER * 2.0, 52.0))
	var header := _nodes["header"] as Control
	var hand := _nodes["hand"] as Control
	var target := _nodes["target"] as Control
	var assets := _nodes["assets"] as Control
	var header_height := maxf(78.0, header.get_minimum_size().y)
	var hand_height := maxf(198.0, hand.get_combined_minimum_size().y)
	var target_height := maxf(34.0, target.get_combined_minimum_size().y) if target.visible else 0.0
	var header_rect := Rect2(safe.position, Vector2(safe.size.x, header_height))
	_sync_battle_actions()
	var toolbar_minimum := _toolbar.get_combined_minimum_size()
	var asset_minimum := assets.get_combined_minimum_size()
	var show_wallet := not _player_table or _wallet_open
	assets.visible = show_wallet and not _focus
	var inline_resources := not show_wallet or toolbar_minimum.x + asset_minimum.x + GAP * 2.0 <= safe.size.x
	var toolbar_height := maxf(30.0, toolbar_minimum.y)
	if inline_resources and show_wallet:
		toolbar_height = maxf(toolbar_height, asset_minimum.y)
	var toolbar_rect := Rect2(Vector2(safe.position.x, header_rect.end.y + 4.0), Vector2(safe.size.x, toolbar_height))
	var hand_rect := Rect2(Vector2(safe.position.x, safe.end.y - hand_height), Vector2(safe.size.x, hand_height))
	var target_rect := Rect2(Vector2(safe.position.x, hand_rect.position.y - GAP - target_height), Vector2(safe.size.x, target_height))
	var table_bottom := target_rect.position.y - (GAP if target_height > 0.0 else 0.0)
	var resource_height := maxf(40.0, asset_minimum.y)
	var resource_y := toolbar_rect.end.y + 6.0
	var table_top := toolbar_rect.end.y + GAP if inline_resources else resource_y + resource_height + GAP
	var table_rect := Rect2(Vector2(safe.position.x, table_top), Vector2(safe.size.x, maxf(1.0, table_bottom - table_top)))
	var supply_width := 232.0 if wide else 204.0
	var supply_rect := Rect2(table_rect.position, Vector2(supply_width, maxf(1.0, safe.end.y - table_rect.position.y)))
	var planet_rect := Rect2(Vector2(supply_rect.end.x + GAP, table_rect.position.y), Vector2(maxf(1.0, table_rect.size.x - supply_width - GAP), table_rect.size.y))
	# Keep both columns when the live hand and target fit beside the supply.
	# Otherwise the bottom controls span the table and the supply scroll ends above them.
	var bottom_minimum := maxf(hand.get_combined_minimum_size().x, target.get_combined_minimum_size().x if target.visible else 0.0)
	if bottom_minimum <= planet_rect.size.x:
		hand_rect.position.x = planet_rect.position.x
		hand_rect.size.x = planet_rect.size.x
		target_rect.position.x = planet_rect.position.x
		target_rect.size.x = planet_rect.size.x
	else:
		supply_rect.size.y = table_rect.size.y
	var resource_rect := Rect2(Vector2(planet_rect.position.x, resource_y), Vector2(planet_rect.size.x, resource_height))
	if inline_resources:
		resource_rect = _toolbar_resource_rect(toolbar_rect)
	if _focus:
		planet_rect = Rect2(Vector2(GUTTER, 48.0), viewport_size - Vector2(GUTTER * 2.0, 60.0))
		for key in ["header", "supply", "target", "hand", "assets"]:
			(_nodes[key] as Control).visible = false
	if _player_table and is_instance_valid(_region_center):
		var panel := _region_center.get_node("Panel") as PanelContainer
		var region_width := minf(viewport_size.x, panel.get_combined_minimum_size().x + GAP * 2)
		_region_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_region_center.offset_left = viewport_size.x - region_width - GUTTER
		_region_center.offset_right = -GUTTER
		# Keep the detail beside the planet and clear of the hand category tabs.
		# Taller shared dialogs can use the full height of the window.
		if planet_rect.size.y >= panel.get_combined_minimum_size().y:
			_region_center.offset_top = planet_rect.position.y
			_region_center.offset_bottom = planet_rect.end.y - viewport_size.y
		else:
			var panel_bottom := minf(viewport_size.y, maxf(hand_rect.position.y - GAP, panel.get_combined_minimum_size().y))
			_region_center.offset_top = maxf(0.0, panel_bottom - panel.get_combined_minimum_size().y)
			_region_center.offset_bottom = panel_bottom - viewport_size.y
		_region_dim.hide()
	_toolbar.visible = not _focus
	_place(_nodes["root"] as Control, Rect2(Vector2.ZERO, viewport_size))
	var root_scroll := _nodes["root"] as ScrollContainer
	root_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_scroll.follow_focus = false
	root_scroll.clip_contents = true
	root_scroll.scroll_horizontal = 0
	root_scroll.scroll_vertical = 0
	_place(_nodes["shell"] as Control, safe)
	_place(header, header_rect)
	_place(_nodes["supply"] as Control, supply_rect)
	_place(_nodes["table"] as Control, table_rect)
	_place(_nodes["planet"] as Control, planet_rect)
	_place(target, target_rect)
	_place(hand, hand_rect)
	_place(_toolbar, toolbar_rect)
	_place(assets, resource_rect)
	# The stage remains a child of the original PlanetRows; its expand flag
	# gives it all free height after the original map title row.
	var stage := _nodes["planet_stage"] as Control
	stage.custom_minimum_size = Vector2.ZERO
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(_nodes["planet"] as Control).custom_minimum_size = Vector2.ZERO
	(_nodes["table"] as Control).custom_minimum_size = Vector2.ZERO
	# The table background must not intercept the separate left supply column.
	(_nodes["table"] as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_nodes["shell"] as Control).custom_minimum_size = Vector2.ZERO
	# Both children leave the HBox/VBox negotiation while retaining their exact
	# production paths. There is no new copy of a player projection or card.
	_place(_nodes["sidebar"] as Control, Rect2(Vector2(planet_rect.end.x - 324.0, table_rect.position.y), Vector2(324.0, table_rect.size.y)))
	(_nodes["sidebar"] as Control).custom_minimum_size = Vector2.ZERO
	(_nodes["sidebar"] as Control).clip_contents = false
	(_nodes["sidebar"] as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_floating_panel("roster", planet_rect, viewport_size)
	_apply_floating_panel("feed", planet_rect, viewport_size)
	_apply_floating_panel("public", planet_rect, viewport_size)
	_apply_floating_panel("combat", planet_rect, viewport_size)
	_layout_queued_actions_rail(planet_rect, viewport_size)
	_generation += 1
	_last_snapshot = {
		"schema": SCHEMA,
		"candidate_enabled": true,
		"viewport_size": viewport_size,
		"header_rect": header.get_global_rect(),
		"toolbar_rect": _toolbar.get_global_rect(),
		"resource_rect": assets.get_global_rect(),
		"resource_inline": inline_resources,
		"supply_rect": (_nodes["supply"] as Control).get_global_rect(),
		"planet_rect": (_nodes["planet"] as Control).get_global_rect(),
		"hand_rect": hand.get_global_rect(),
		"target_rect": target.get_global_rect(),
		"table_height": table_rect.size.y,
		"sidebar_width": 324.0,
		"main_table_single_viewport": true,
		"new_native_window_count": 0,
		"authority_reads": 0,
		"node_parent_changes": 0,
		"core_controls_in_bounds": _core_rects_in_bounds(viewport_size),
		"panel_rects": _panel_rects(),
	}
	_applying = false
	layout_applied.emit(layout_snapshot())


# Embedded battle windows render above the main canvas. Keep the actual
# navigation buttons beside Combat & Skills while the player uses that panel.
func _sync_battle_actions() -> void:
	if not is_instance_valid(_battle_actions) or not is_instance_valid(_battle_actions_parent):
		return
	var in_toolbar := _enabled and _player_table and bool(_opened["combat"])
	var parent: Control = _toolbar if in_toolbar else _battle_actions_parent
	if _battle_actions.get_parent() == parent:
		return
	_unlink_toolbar_focus()
	_battle_actions.reparent(parent, false)
	var index := _toolbar_spacer.get_index() if in_toolbar else _battle_actions_index
	parent.move_child(_battle_actions, mini(index, parent.get_child_count() - 1))
	if _enabled:
		_link_toolbar_focus()


func _toolbar_resource_rect(toolbar_rect: Rect2) -> Rect2:
	# Budget the same Spacer region from actual child minima. Container sorting
	# may still be deferred after resize, so never use its old physical width.
	var separation := float(_toolbar.get_theme_constant("separation"))
	var spacer_index := _toolbar_spacer.get_index()
	var left_width := separation * float(spacer_index)
	var right_count := _toolbar.get_child_count() - spacer_index - 1
	var right_width := separation * float(right_count)
	for index in range(spacer_index):
		var child := _toolbar.get_child(index) as Control
		left_width += child.get_combined_minimum_size().x
	for index in range(spacer_index + 1, _toolbar.get_child_count()):
		var child := _toolbar.get_child(index) as Control
		if not child.visible:
			continue
		right_width += child.get_combined_minimum_size().x
	return Rect2(
		toolbar_rect.position + Vector2(left_width + GAP, 0.0),
		Vector2(maxf(1.0, toolbar_rect.size.x - left_width - right_width - GAP * 2.0), toolbar_rect.size.y)
	)


func _apply_floating_panel(panel: String, planet_rect: Rect2, viewport_size: Vector2) -> void:
	var content := _nodes[panel] as Control
	var frame := _panel_frames[panel] as Control
	var show := bool(_opened[panel]) and not _focus
	frame.visible = show
	(_panel_buttons[panel] as Button).set_pressed_no_signal(bool(_opened[panel]))
	if panel == "public" and _player_table:
		var history := content as V075PublicActionArrangement
		if show:
			history.folded_table_anchor = null
		elif _focus:
			history.folded_table_anchor = _screen.get_node_or_null("PlanetFocusReturnButton") as Control
		else:
			history.folded_table_anchor = _panel_buttons["public"] as Control
	if panel == "public" and not show and not _player_table:
		var arrangement := content as V075PublicActionArrangement
		if is_instance_valid(arrangement) and arrangement.is_resolution_window_active():
			# Keep the right-hand resolution drawer on the planet while the optional
			# history window is closed. The drawer owns its cards, timing and input.
			_place(arrangement, planet_rect)
			arrangement.custom_minimum_size = Vector2.ZERO
			arrangement.clip_contents = true
			arrangement.z_as_relative = false
			arrangement.z_index = frame.z_index + 1
			arrangement.visible = true
			return
	content.visible = show
	if not show:
		# Hidden top-level descendants must also leave their old container's
		# minimum calculation, even before their first open.
		content.set_as_top_level(true)
		return
	var width := 324.0 if panel == "combat" else (420.0 if panel == "public" else (300.0 if panel == "feed" else 268.0))
	var available_body_height := maxf(46.0, planet_rect.size.y - WINDOW_HEADER - WINDOW_PADDING * 2.0)
	var desired_body_height := minf(320.0, available_body_height)
	if panel == "combat":
		var overlay := _nodes["combat_overlay"] as Control
		desired_body_height = minf(maxf(46.0, overlay.custom_minimum_size.y), available_body_height)
		if overlay.custom_minimum_size.y > available_body_height:
			overlay.custom_minimum_size.y = available_body_height
	var window_size := Vector2(width + WINDOW_PADDING * 2.0, desired_body_height + WINDOW_HEADER + WINDOW_PADDING * 2.0)
	var default_position := planet_rect.position + Vector2(GAP, GAP)
	if panel == "combat":
		default_position.x = planet_rect.end.x - window_size.x - GAP
	var position_value: Vector2 = _panel_positions.get(panel, default_position)
	var rect := _clamp_window(Rect2(position_value, window_size), viewport_size)
	_place(frame, rect)
	var body_rect := Rect2(rect.position + Vector2(WINDOW_PADDING, WINDOW_HEADER + WINDOW_PADDING), Vector2(rect.size.x - WINDOW_PADDING * 2.0, rect.size.y - WINDOW_HEADER - WINDOW_PADDING * 2.0))
	_place(content, body_rect)
	content.custom_minimum_size = Vector2.ZERO
	content.clip_contents = true
	content.z_as_relative = false
	content.z_index = frame.z_index + 1
	var header := frame.get_node("Header") as Control
	header.position = Vector2(8.0, 3.0)
	header.size = Vector2(rect.size.x - 16.0, WINDOW_HEADER - 6.0)


func _layout_queued_actions_rail(planet_rect: Rect2, viewport_size: Vector2) -> void:
	if not is_instance_valid(_queued_actions_rail):
		return
	var show_rail := _enabled and _player_table and not _focus and not bool(_opened.get("combat", false))
	_queued_actions_rail.visible = show_rail
	if not show_rail:
		return
	var effective_width := viewport_size.x
	var win_w := float(DisplayServer.window_get_size().x)
	if win_w > 0.0:
		effective_width = minf(effective_width, win_w)
	_queued_actions_rail.apply_responsive_default(effective_width)
	var rail_w := _queued_actions_rail.desired_width()
	var snap := _queued_actions_rail.debug_snapshot()
	var combat_busy := bool(snap.get("combat_flank_busy", false))
	var top_inset := 44.0
	var bottom_inset := 10.0
	var right_inset := 10.0
	var rail_h := maxf(68.0, planet_rect.size.y - top_inset - bottom_inset)
	if combat_busy:
		rail_h = V076QueuedActionsSideRail.SUMMARY_HEIGHT
		rail_w = minf(268.0, maxf(180.0, planet_rect.size.x * 0.34))
		top_inset = 6.0
	var rail_pos := Vector2(planet_rect.end.x - rail_w - right_inset, planet_rect.position.y + top_inset)
	_place(_queued_actions_rail, Rect2(rail_pos, Vector2(rail_w, rail_h)))


func _place(node: Control, rect: Rect2) -> void:
	node.set_as_top_level(true)
	node.set_anchors_preset(Control.PRESET_TOP_LEFT)
	if node.global_position != rect.position:
		node.global_position = rect.position
	if node.size != rect.size:
		node.size = rect.size


func _clamp_window(rect: Rect2, viewport_size: Vector2) -> Rect2:
	var result := rect
	result.size = result.size.min(viewport_size - Vector2(GUTTER * 2.0, 48.0))
	result.position.x = clampf(result.position.x, GUTTER, maxf(GUTTER, viewport_size.x - GUTTER - result.size.x))
	result.position.y = clampf(result.position.y, 44.0, maxf(44.0, viewport_size.y - GUTTER - result.size.y))
	return result


func _core_rects_in_bounds(viewport_size: Vector2) -> bool:
	var bounds := Rect2(Vector2.ZERO, viewport_size)
	for key in ["header", "supply", "planet", "target", "hand", "assets"]:
		var node := _nodes[key] as Control
		if node.visible and not bounds.grow(1.0).encloses(node.get_global_rect()):
			return false
	return true


func _panel_rects() -> Dictionary:
	var result := {}
	for panel in _panel_frames:
		var frame := _panel_frames[panel] as Control
		result[panel] = {"visible": frame.visible, "rect": frame.get_global_rect()}
	return result


func _capture_original() -> void:
	_original.clear()
	for key in _nodes:
		var node := _nodes[key] as Control
		var anchors: Array[float] = []
		var offsets: Array[float] = []
		for side in range(4):
			anchors.append(node.get_anchor(side))
			offsets.append(node.get_offset(side))
		var record := {
			"node": node, "parent": node.get_parent(), "index": node.get_index(),
			"anchors": anchors, "offsets": offsets,
			"top_level": node.is_set_as_top_level(), "visible": node.visible,
			"minimum": node.custom_minimum_size,
			"horizontal": node.size_flags_horizontal, "vertical": node.size_flags_vertical,
			"clip": node.clip_contents, "mouse_filter": node.mouse_filter,
			"z_index": node.z_index, "z_relative": node.z_as_relative,
		}
		if node is ScrollContainer:
			record["horizontal_scroll_mode"] = (node as ScrollContainer).horizontal_scroll_mode
			record["vertical_scroll_mode"] = (node as ScrollContainer).vertical_scroll_mode
			record["follow_focus"] = (node as ScrollContainer).follow_focus
			record["scroll_horizontal"] = (node as ScrollContainer).scroll_horizontal
			record["scroll_vertical"] = (node as ScrollContainer).scroll_vertical
		_original.append(record)


func _restore_original() -> void:
	if _exiting:
		_original.clear()
		return
	for record in _original:
		var node := record["node"] as Control
		var parent := record["parent"] as Node
		if not is_instance_valid(node) or not is_instance_valid(parent):
			continue
		if node.get_parent() != parent:
			node.reparent(parent, false)
		var restored_index := mini(int(record["index"]), parent.get_child_count() - 1)
		if node.get_index() != restored_index:
			parent.move_child(node, restored_index)
		node.set_as_top_level(bool(record["top_level"]))
		node.custom_minimum_size = record["minimum"] as Vector2
		node.size_flags_horizontal = int(record["horizontal"])
		node.size_flags_vertical = int(record["vertical"])
		node.clip_contents = bool(record["clip"])
		node.mouse_filter = int(record["mouse_filter"])
		node.z_index = int(record["z_index"])
		node.z_as_relative = bool(record["z_relative"])
		for side in range(4):
			node.set_anchor(side, float((record["anchors"] as Array)[side]), false, false)
			node.set_offset(side, float((record["offsets"] as Array)[side]))
		node.visible = bool(record["visible"])
		if node is ScrollContainer:
			var scroll := node as ScrollContainer
			scroll.horizontal_scroll_mode = int(record["horizontal_scroll_mode"])
			scroll.vertical_scroll_mode = int(record["vertical_scroll_mode"])
			scroll.follow_focus = bool(record["follow_focus"])
			scroll.scroll_horizontal = int(record["scroll_horizontal"])
			scroll.scroll_vertical = int(record["scroll_vertical"])
	_original.clear()


func _parents_match() -> bool:
	for record in _original:
		var node := record["node"] as Control
		if not is_instance_valid(node) or node.get_parent() != record["parent"] or node.get_index() != int(record["index"]):
			return false
	return true


func _build_surface() -> void:
	if is_instance_valid(_toolbar):
		return
	_toolbar = HBoxContainer.new()
	_toolbar.name = "InformationPanelDock"
	_toolbar.visible = false
	_toolbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toolbar.add_theme_constant_override("separation", 6)
	add_child(_toolbar)
	for panel in PANEL_COPY:
		var button := Button.new()
		button.name = str(panel).capitalize() + "PanelToggle"
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(100.0 if panel != "combat" else 116.0, 28.0)
		button.toggled.connect(_on_panel_toggled.bind(panel))
		_toolbar.add_child(button)
		_panel_buttons[panel] = button
		_build_panel(panel)
	if not is_instance_valid(_queued_actions_rail):
		_queued_actions_rail = QueuedActionsSideRailScript.new() as V076QueuedActionsSideRail
		_queued_actions_rail.visible = false
		_queued_actions_rail.z_index = 45
		# Wrapped queue text settles after its first width assignment on restore.
		_queued_actions_rail.minimum_size_changed.connect(request_layout)
		_queued_actions_rail.collapse_toggled.connect(func(_c: bool) -> void: request_layout())
		add_child(_queued_actions_rail)
	var spacer := Control.new()
	spacer.name = "ResourceRailSpace"
	_toolbar_spacer = spacer
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toolbar.add_child(spacer)
	_wallet_button = Button.new()
	_wallet_button.name = "WalletButton"
	_wallet_button.toggle_mode = true
	_wallet_button.visible = false
	_wallet_button.custom_minimum_size = Vector2(100, 30)
	_wallet_button.toggled.connect(_set_wallet_open)
	_toolbar.add_child(_wallet_button)
	var return_button := Button.new()
	return_button.name = "RestoreOriginalLayoutButton"
	return_button.custom_minimum_size = Vector2(92.0, 28.0)
	return_button.pressed.connect(_return_to_table.bind(return_button))
	_toolbar.add_child(return_button)
	refresh_panel_language()


func _build_panel(panel: String) -> void:
	var frame := Panel.new()
	frame.name = str(panel).capitalize() + "FloatingFrame"
	frame.visible = false
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.z_as_relative = false
	frame.z_index = 81
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0b1526", 0.97)
	style.border_color = Color("#c9a255", 0.78)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.shadow_size = 14
	style.shadow_offset = Vector2(0.0, 5.0)
	style.shadow_color = Color(0.0, 0.02, 0.06, 0.56)
	frame.add_theme_stylebox_override("panel", style)
	add_child(frame)
	var header := HBoxContainer.new()
	header.name = "Header"
	header.mouse_filter = Control.MOUSE_FILTER_STOP
	header.mouse_default_cursor_shape = Control.CURSOR_MOVE
	header.gui_input.connect(_on_window_header_input.bind(panel))
	frame.add_child(header)
	var label := Label.new()
	label.name = "PanelTitle"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.add_theme_font_size_override("font_size", 14)
	header.add_child(label)
	var close_button := Button.new()
	close_button.name = "DockWindowButton"
	close_button.custom_minimum_size = Vector2(52.0, 26.0)
	close_button.pressed.connect(show_panel.bind(panel, false))
	header.add_child(close_button)
	_panel_frames[panel] = frame


func refresh_panel_language() -> void:
	if not is_instance_valid(_toolbar):
		return
	_wallet_button.text = tr("资产余额", &"player_table")
	for panel in _panel_buttons:
		var copy: Array = PANEL_COPY[panel]
		var button := _panel_buttons[panel] as Button
		var frame := _panel_frames[panel] as Control
		button.text = tr(copy[0], &"planet_view")
		button.tooltip_text = tr(copy[1], &"planet_view")
		(frame.get_node("Header/PanelTitle") as Label).text = button.text
		var close := frame.get_node("Header/DockWindowButton") as Button
		close.text = tr("收起", &"planet_view")
		close.tooltip_text = tr("收起此面板。", &"planet_view")
	var return_button := _toolbar.get_node("RestoreOriginalLayoutButton") as Button
	return_button.text = tr("桌面视图", &"planet_view")
	return_button.tooltip_text = tr("返回桌面视图，恢复横向供给轨。", &"planet_view")
	if _enabled:
		request_layout()


func _supply_tab_stops() -> Array[Control]:
	var stops: Array[Control] = []
	var rail := _screen.get("_track_rail") as Control
	if not is_instance_valid(rail) or not rail.is_visible_in_tree():
		return stops
	for child in rail.get_children():
		var card := child as V074TrackCardButton
		if is_instance_valid(card) and not card.is_queued_for_deletion() and card.is_visible_in_tree() and card.focus_mode == Control.FOCUS_ALL:
			stops.append(card)
	return stops


func suspend_supply_tab_order() -> int:
	if not _enabled or _focus or _exiting:
		return -1
	var slot := -1
	var focused := _screen.get_viewport().gui_get_focus_owner() as V074TrackCardButton
	if is_instance_valid(focused) and focused.get_parent() == _screen.get("_track_rail"):
		slot = int(focused.get_meta("track_local_slot_index", -1))
	_unlink_toolbar_focus()
	return slot


func refresh_supply_tab_order(retired_slot: int = -1) -> void:
	if not _enabled or _focus or _exiting:
		return
	_unlink_toolbar_focus()
	_link_toolbar_focus()
	if retired_slot < 0 or _screen.get_viewport().gui_get_focus_owner() != null:
		return
	# The original rail already restores focus on a same-batch purchase. Only
	# recover a vacated focus when its actual button disappeared on rotation.
	var next: Control = _supply_bottom_anchor()
	for card: Control in _supply_tab_stops():
		next = card
		if int(card.get_meta("track_local_slot_index", -1)) >= retired_slot:
			break
	if is_instance_valid(next):
		next.grab_focus()


func refresh_supply_command_focus() -> void:
	if not _enabled or _focus or _exiting:
		return
	var bottom := _supply_bottom_anchor()
	var header := _supply_header_anchor()
	var bottom_id := bottom.get_instance_id() if is_instance_valid(bottom) else 0
	var header_id := header.get_instance_id() if is_instance_valid(header) else 0
	if bottom_id != _supply_bottom_id or header_id != _supply_header_id:
		refresh_supply_tab_order()


func _supply_bottom_anchor() -> Button:
	return _supply_focus_anchor(["%LockButton", "%FinishMaintenanceButton", "%CommodityHandTabButton", "%GeneralHandTabButton"])


func _supply_header_anchor() -> Button:
	return _supply_focus_anchor(["%CommercialMenuButton", "%GuideButton"])


func _supply_focus_anchor(paths: Array) -> Button:
	for path: String in paths:
		var button := _screen.get_node_or_null(path) as Button
		if is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled and button.focus_mode == Control.FOCUS_ALL:
			return button
	return null


func _link_toolbar_focus() -> void:
	if not _toolbar_focus_links.is_empty():
		return
	var header := _screen.get_node_or_null("%PlanetFirstLayoutButton") as Button
	var hand_tab := _screen.get_node_or_null("%GeneralHandTabButton") as Button
	if header == null or hand_tab == null:
		return
	# The top-level toolbar needs explicit links to the surrounding table.
	# The public history owns the Header switch's previous link.
	var order: Array[Control] = [header]
	for panel in PANEL_COPY:
		order.append(_panel_buttons[panel] as Button)
	if is_instance_valid(_battle_actions) and _battle_actions.get_parent() == _toolbar:
		for control in _battle_actions.get_children():
			if control is Button:
				order.append(control)
	order.append(_wallet_button if _player_table else _toolbar.get_node("RestoreOriginalLayoutButton") as Button)
	order.append(hand_tab)
	_connect_tab_order(order)
	# Join the existing bottom-hand and header loops. The Return-to-Hand
	# edge above and the history-owned previous link on the header stay intact.
	var supply_order: Array[Control] = []
	var bottom := _supply_bottom_anchor()
	var menu := _supply_header_anchor()
	_supply_bottom_id = bottom.get_instance_id() if is_instance_valid(bottom) else 0
	_supply_header_id = menu.get_instance_id() if is_instance_valid(menu) else 0
	if is_instance_valid(bottom):
		supply_order.append(bottom)
	supply_order.append_array(_supply_tab_stops())
	if is_instance_valid(menu):
		supply_order.append(menu)
	_connect_tab_order(supply_order)


func _connect_tab_order(order: Array[Control]) -> void:
	for i in range(order.size() - 1):
		var first := order[i]
		var second := order[i + 1]
		_toolbar_focus_links.append({"first": weakref(first), "second": weakref(second), "next": first.focus_next, "previous": second.focus_previous})
		first.focus_next = first.get_path_to(second)
		second.focus_previous = second.get_path_to(first)


func _unlink_toolbar_focus() -> void:
	for link in _toolbar_focus_links:
		var first := (link["first"] as WeakRef).get_ref() as Control
		var second := (link["second"] as WeakRef).get_ref() as Control
		if is_instance_valid(first):
			first.focus_next = link["next"]
		if is_instance_valid(second):
			second.focus_previous = link["previous"]
	_toolbar_focus_links.clear()


func _return_to_table(button: Button) -> void:
	var restore_header_focus := button.has_focus()
	set_candidate_enabled(false)
	if restore_header_focus and is_instance_valid(_screen):
		var header := _screen.get_node_or_null("%PlanetFirstLayoutButton") as Button
		if header != null and header.is_visible_in_tree() and not header.disabled:
			header.grab_focus()


func _on_panel_toggled(pressed: bool, panel: String) -> void:
	show_panel(panel, pressed)


func _raise_panel(panel: String) -> void:
	if not _panel_frames.has(panel):
		return
	_front_sequence = (_front_sequence + 1) % 8
	(_panel_frames[panel] as Control).z_index = 82 + _front_sequence * 2


func _on_window_header_input(event: InputEvent, panel: String) -> void:
	if not _enabled or _focus:
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
			var frame := _panel_frames[panel] as Control
			_drag_panel = panel
			_drag_offset = get_global_mouse_position() - frame.global_position
			_raise_panel(panel)
			header_accept_event(panel)


func header_accept_event(panel: String) -> void:
	var frame := _panel_frames.get(panel) as Control
	if is_instance_valid(frame):
		(frame.get_node("Header") as Control).accept_event()


func _input(event: InputEvent) -> void:
	if _temporary_public_drop and event is InputEventMouseButton:
		var release := event as InputEventMouseButton
		if release.button_index == MOUSE_BUTTON_LEFT and not release.pressed:
			call_deferred("_retire_hand_drop_target")
	if _drag_panel.is_empty() or not _enabled or _focus:
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT and not button.pressed:
			_drag_panel = ""
	elif event is InputEventMouseMotion:
		var frame := _panel_frames[_drag_panel] as Control
		var rect := _clamp_window(Rect2(get_global_mouse_position() - _drag_offset, frame.size), _screen.get_viewport_rect().size)
		_panel_positions[_drag_panel] = rect.position
		request_layout()
		get_viewport().set_input_as_handled()


func _disconnect_screen() -> void:
	_unlink_toolbar_focus()
	if is_instance_valid(_screen):
		if _screen.resized.is_connected(request_layout):
			_screen.resized.disconnect(request_layout)
		var vp := _screen.get_viewport()
		if vp != null and vp.size_changed.is_connected(request_layout):
			vp.size_changed.disconnect(request_layout)
		if _screen.tree_exiting.is_connected(_on_screen_exiting):
			_screen.tree_exiting.disconnect(_on_screen_exiting)
	var arrangement := _nodes.get("public") as V075PublicActionArrangement
	if is_instance_valid(arrangement) and arrangement.resolution_window_changed.is_connected(request_layout):
		arrangement.resolution_window_changed.disconnect(request_layout)
	var hand := _nodes.get("hand") as Control
	if is_instance_valid(hand) and hand.minimum_size_changed.is_connected(request_layout):
		hand.minimum_size_changed.disconnect(request_layout)


func _on_screen_exiting() -> void:
	_cancel_for_tree_exit()


func _exit_tree() -> void:
	_cancel_for_tree_exit()


func _cancel_for_tree_exit() -> void:
	# Tree exit is not a layout-mode switch: all original surfaces are already
	# leaving the scene. Moving/reparenting children here would mutate a busy
	# parent. Explicitly disable the candidate before a live module detachment.
	if _exiting:
		return
	_exiting = true
	_pending = false
	_applying = false
	_enabled = false
	_requested_enabled = false
	_focus = false
	_drag_panel = ""
	set_process_input(false)
	_disconnect_screen()
	_focus_visibility.clear()
	_original.clear()
	_nodes.clear()
	_screen = null
