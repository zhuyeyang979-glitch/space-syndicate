extends PanelContainer
class_name SpaceSyndicatePlanetBoard

signal district_selected(index: int)
signal district_double_clicked(index: int)
signal map_background_clicked
signal camera_interacted(kind: String)
signal fullscreen_changed(open: bool)

@onready var title_label: Label = %PlanetTitle
@onready var hint_label: Label = %PlanetHint
@onready var weather_forecast_strip: Control = %WeatherForecastStrip
@onready var stage_viewport: Control = %PlanetStageViewport
@onready var map_host: Control = %MapHost
@onready var embedded_map_view: Control = get_node_or_null("%PlanetMapView") as Control
@onready var playtest_flow_compass: PanelContainer = %PlaytestFlowCompass
@onready var playtest_flow_compass_title: Label = %PlaytestFlowCompassTitle
@onready var playtest_flow_compass_step_rail: HFlowContainer = %PlaytestFlowCompassStepRail
@onready var playtest_flow_compass_next_label: Label = %PlaytestFlowCompassNextLabel
@onready var left_space_rail: PanelContainer = %PlanetLeftSpaceRail
@onready var right_space_rail: PanelContainer = %PlanetRightSpaceRail
@onready var left_rail_stack: VBoxContainer = %LeftRailStack
@onready var right_rail_stack: VBoxContainer = %RightRailStack
@onready var left_rail_title: Label = %LeftRailTitle
@onready var right_rail_title: Label = %RightRailTitle
@onready var left_rail_fallback: Label = %LeftRailText
@onready var right_rail_fallback: Label = %RightRailText
@onready var reset_overview_button: Button = get_node_or_null("%ResetOverviewButton") as Button
@onready var fullscreen_button: Button = get_node_or_null("%FullscreenButton") as Button
@onready var fullscreen_overlay: Control = get_node_or_null("%PlanetFullscreenOverlay") as Control
@onready var fullscreen_close_button: Button = get_node_or_null("%FullscreenCloseButton") as Button
@onready var fullscreen_map_view: Control = get_node_or_null("%FullscreenMapView") as Control

const GoodsManifest := preload("res://resources/content/alpha01/alpha01_content_manifest.tres")
const GoodsCatalog := preload("res://resources/cards/runtime/card_runtime_catalog_v06.tres")
const GoodsArt := preload("res://resources/presentation/alpha01_card_illustration_catalog.tres")
const CargoTransitOverlayScript := preload("res://scripts/ui/map/planet_cargo_transit_overlay.gd")
const GOODS_VOLUME_LABELS := {
	"trace":"微量", "low":"低货量", "medium":"中货量", "high":"高货量", "bulk":"大宗货量",
}
var _goods_name_keys: Array[String] = ["隐藏商品流", "全部商品"]
var _goods_mode := 0
var _goods_buttons: Array[MenuButton] = []

const STAGE_STAR_COUNT := 54
const SIDE_RAIL_GAP := 8.0
const SIDE_RAIL_MIN_WIDTH := 120.0
const SIDE_RAIL_MAX_WIDTH := 216.0
const SIDE_RAIL_MAX_HEIGHT := 310.0
const PLANET_TABLE_SAFE_CORE_RATIO := 0.64
const SIDE_RAIL_LEFT_Y_RATIO := 0.10
const SIDE_RAIL_RIGHT_Y_RATIO := 0.46
const SIDE_RAIL_MIN_STAGGER_PIXELS := 34.0
const DEFAULT_FLOW_STEPS := ["点区", "首召", "建城", "买牌", "出牌", "牌轨", "经济", "路线"]

var left_rail_signature: String = ""
var right_rail_signature: String = ""
var right_rail_suppressed := false
var _map_presentation_target_revision := 0
var _map_presentation_target_count := 0
var _presentation_authorized_viewer_index := -1
var _presentation_authorization_revision := 0
var _fullscreen_map_target: SpaceSyndicatePlanetMapView
var _map_action_hint := ""
var _reset_overview_count := 0
var _fullscreen_open_count := 0
var _fullscreen_close_count := 0
var _cargo_overlays: Array[Control] = []


func _ready() -> void:
	_style_board()
	if weather_forecast_strip != null:
		if weather_forecast_strip.has_method("set_compact_mode"):
			weather_forecast_strip.call("set_compact_mode", true)
		if weather_forecast_strip.has_signal("region_jump_requested"):
			weather_forecast_strip.connect("region_jump_requested", Callable(self, "_on_weather_region_jump_requested"))
	if map_host != null:
		map_host.clip_contents = true
		map_host.mouse_filter = Control.MOUSE_FILTER_PASS
	if stage_viewport != null:
		stage_viewport.clip_contents = true
		stage_viewport.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_configure_pointer_passthrough_layers()
	_connect_map_signals(embedded_map_view)
	_ensure_cargo_overlay(embedded_map_view as SpaceSyndicatePlanetMapView)
	if fullscreen_map_view != null:
		bind_fullscreen_map_target(fullscreen_map_view as SpaceSyndicatePlanetMapView)
		_connect_map_signals(fullscreen_map_view)
		_ensure_cargo_overlay(fullscreen_map_view as SpaceSyndicatePlanetMapView)
		if not fullscreen_map_view.gui_input.is_connected(_on_fullscreen_map_gui_input):
			fullscreen_map_view.gui_input.connect(_on_fullscreen_map_gui_input)
		fullscreen_map_view.process_mode = Node.PROCESS_MODE_DISABLED
	if reset_overview_button != null:
		reset_overview_button.pressed.connect(reset_to_planet_overview)
	if fullscreen_button != null:
		fullscreen_button.pressed.connect(open_fullscreen_map)
	if fullscreen_close_button != null:
		fullscreen_close_button.pressed.connect(close_fullscreen_map)
	call_deferred("_fit_square_stage")
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		left_rail_signature = ""
		right_rail_signature = ""
		for button in _goods_buttons:
			_refresh_goods_labels(button)
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_SORT_CHILDREN:
		call_deferred("_fit_square_stage")
		queue_redraw()


func set_board_state(data: Dictionary) -> void:
	title_label.text = str(data.get("title", "星球牌桌"))
	hint_label.text = str(data.get("hint", "拖拽旋转 · 滚轮缩放 · 双击聚焦"))
	hint_label.add_theme_font_size_override("font_size", 10)
	_set_weather_strip(data.get("weather", {}))
	_configure_pointer_passthrough_layers()
	call_deferred("_fit_square_stage")


func enable_goods_flow_menu() -> void:
	if not _goods_buttons.is_empty():
		return
	_goods_buttons.assign([%GoodsFlowMenu, %FullscreenGoodsFlowMenu])
	var product_ids: Array[String] = []
	for card_id in GoodsManifest.acquisition_card_ids():
		if not card_id.begins_with("commodity."):
			continue
		var card := GoodsCatalog.card_snapshot(card_id)
		var name_key := str((card.get("player", {}) as Dictionary).get("name", ""))
		if not name_key.is_empty():
			product_ids.append(card_id)
			_goods_name_keys.append(name_key)
	for button in _goods_buttons:
		button.visible = true
		# Keep room for the icon in the button minimum even when its report text is long.
		button.expand_icon = false
		button.add_theme_constant_override("icon_max_width", 18)
		var popup := button.get_popup()
		for index in range(_goods_name_keys.size()):
			popup.add_radio_check_item(_goods_name_keys[index])
			if index >= 2:
				var card_id := product_ids[index - 2]
				popup.set_item_metadata(index, card_id)
				var artwork := GoodsArt.commodity_icon_for_id(card_id)
				popup.set_item_icon(index, artwork)
				popup.set_item_icon_max_width(index, 20)
		popup.about_to_popup.connect(_open_goods_menu.bind(button))
		popup.set_item_checked(0, true)
		popup.index_pressed.connect(_select_goods_flow)
		button.gui_input.connect(_on_goods_menu_key.bind(button))
		var view := get_embedded_map_view() if button == _goods_buttons[0] else fullscreen_map_view
		view.connect("goods_flow_count_changed", _update_goods_button.bind(button))
		_refresh_goods_labels(button)


func _refresh_goods_labels(button: MenuButton) -> void:
	var popup := button.get_popup()
	for index in range(_goods_name_keys.size()):
		var key := _goods_name_keys[index]
		popup.set_item_text(index, tr(key, "deck_zones") if index >= 2 else tr(key))
	var view := get_embedded_map_view() if button == _goods_buttons[0] else fullscreen_map_view
	var state: Dictionary = view.call("optional_route_presentation_snapshot")
	_update_goods_button(int(state.get("visible_route_count", 0)), button)


func _on_goods_menu_key(event: InputEvent, button: MenuButton) -> void:
	if not event is InputEventKey or not event.is_action("ui_accept") or not button.has_focus():
		return
	button.accept_event()
	if event.is_pressed() and not event.is_echo():
		button.show_popup()
		button.get_popup().set_focused_item(_goods_mode)


func _open_goods_menu(button: MenuButton) -> void:
	var popup := button.get_popup()
	while popup.item_count > _goods_name_keys.size():
		popup.remove_item(popup.item_count - 1)
	_refresh_goods_labels(button)
	if _goods_mode < 2:
		return
	var view := (get_embedded_map_view() if button == _goods_buttons[0] else fullscreen_map_view) as SpaceSyndicatePlanetMapView
	for line in _goods_report_lines(view):
		popup.add_separator(line)


func _goods_report_lines(view: SpaceSyndicatePlanetMapView, compact := false) -> Array[String]:
	var lines: Array[String] = []
	if view == null or not view.has_goods_flow_report():
		return lines
	for row: Dictionary in view.trade_route_markers:
		var origin := str(row.get("from_region_id", ""))
		var destination := str(row.get("to_region_id", ""))
		var band := str(row.get("delivered_units_band", ""))
		if origin.is_empty() or destination.is_empty() or origin == destination or not GOODS_VOLUME_LABELS.has(band):
			continue
		var detail := "%s → %s · %s" % [_goods_region_name(origin, compact), _goods_region_name(destination, compact), tr(GOODS_VOLUME_LABELS[band], "goods_flow")]
		if not lines.has(detail):
			lines.append(detail)
	return lines


func refresh_selected_goods_report() -> void:
	if _goods_mode < 2:
		return
	for button in _goods_buttons:
		if button.get_popup().visible:
			_open_goods_menu(button)
		else:
			var view := (get_embedded_map_view() if button == _goods_buttons[0] else fullscreen_map_view) as SpaceSyndicatePlanetMapView
			_update_goods_button(view.trade_route_markers.size(), button)


func _goods_region_name(region_id: String, compact: bool) -> String:
	var suffix := region_id.trim_prefix("region.")
	if region_id.begins_with("region.") and suffix.is_valid_int():
		var number := "%02d" % (suffix.to_int() + 1)
		return number if compact else tr("区域 %s", "public_action_feed") % number
	return region_id


func _ensure_cargo_overlay(view: SpaceSyndicatePlanetMapView) -> void:
	if not is_instance_valid(view):
		return
	var existing := view.get_node_or_null("PlanetCargoTransitOverlay") as Control
	if is_instance_valid(existing):
		if not _cargo_overlays.has(existing):
			_cargo_overlays.append(existing)
		return
	var overlay := CargoTransitOverlayScript.new() as Control
	view.add_child(overlay)
	overlay.call("bind_map_view", view)
	_cargo_overlays.append(overlay)


func play_real_cargo_transit(event: Dictionary) -> void:
	_ensure_cargo_overlay(get_embedded_map_view() as SpaceSyndicatePlanetMapView)
	_ensure_cargo_overlay(_fullscreen_map_target)
	for overlay in _cargo_overlays:
		if is_instance_valid(overlay) and overlay.has_method("play_real_cargo_event"):
			overlay.call("play_real_cargo_event", event)


func set_cargo_transit_reduced_motion(enabled: bool) -> void:
	for overlay in _cargo_overlays:
		if is_instance_valid(overlay) and overlay.has_method("set_reduced_motion"):
			overlay.call("set_reduced_motion", enabled)
	for view_v in [get_embedded_map_view(), _fullscreen_map_target]:
		var view := view_v as SpaceSyndicatePlanetMapView
		if is_instance_valid(view):
			for seg in view.get("_sceneized_route_segment_nodes"):
				if is_instance_valid(seg) and seg.has_method("set_presentation_motion_policy"):
					seg.call("set_presentation_motion_policy", enabled)


func reset_goods_flow_menu() -> void:
	for overlay in _cargo_overlays:
		if is_instance_valid(overlay) and overlay.has_method("reset_for_new_run"):
			overlay.call("reset_for_new_run")
	if _goods_buttons.is_empty():
		return
	for view: Control in [get_embedded_map_view(), fullscreen_map_view]:
		var state: Dictionary = view.call("optional_route_presentation_snapshot")
		if _goods_mode != 0 or state.get("explicit_public_source", false):
			view.call("reset_optional_route_presentation_for_new_run")
	if _goods_mode != 0:
		_select_goods_flow(0)


func _select_goods_flow(index: int) -> void:
	if index < 0 or index >= _goods_name_keys.size():
		return
	_goods_mode = index
	for button in _goods_buttons:
		var popup := button.get_popup()
		for item in range(_goods_name_keys.size()):
			popup.set_item_checked(item, item == index)
		var view := get_embedded_map_view() if button == _goods_buttons[0] else fullscreen_map_view
		if index == 1:
			view.call("set_optional_route_panorama")
		else:
			var product_id := str(popup.get_item_metadata(index)) if index > 1 else ""
			view.call("set_optional_route_selection", product_id)
		var state: Dictionary = view.call("optional_route_presentation_snapshot")
		_update_goods_button(int(state.get("visible_route_count", 0)), button)


func _update_goods_button(count: int, button: MenuButton) -> void:
	var popup := button.get_popup()
	button.icon = popup.get_item_icon(_goods_mode) if _goods_mode >= 2 and _goods_mode < popup.item_count else null
	const MENU_CUE := " ▾"
	if _goods_mode == 0:
		button.text = tr("商品流") + MENU_CUE
		button.tooltip_text = tr("查看地图上已公开的商品流向。")
		return
	var key := _goods_name_keys[_goods_mode]
	var selected := tr(key, "deck_zones") if _goods_mode >= 2 else tr(key)
	var view := (get_embedded_map_view() if button == _goods_buttons[0] else fullscreen_map_view) as SpaceSyndicatePlanetMapView
	if count == 0 and (view == null or not view.has_goods_flow_report()):
		button.text = (tr("%s · 无流向数据") % selected) + MENU_CUE
		button.tooltip_text = tr("当前视图没有已公开的运输报告。")
		return
	if _goods_mode >= 2 and count > 0:
		var reports := _goods_report_lines(view, true)
		if not reports.is_empty():
			button.text = "%s · %s" % [selected, reports[0]]
			if reports.size() > 1:
				button.text += " …"
			button.text += MENU_CUE
			button.tooltip_text = "\n".join(_goods_report_lines(view))
			return
	if count == 0:
		button.text = tr("%s · 暂无公开流向") % selected
	elif count == 1:
		button.text = tr("%s · 1 条流向") % selected
	else:
		button.text = tr("%s · %d 条流向") % [selected, count]
	button.text += MENU_CUE
	button.tooltip_text = tr("仅显示已公开的实际流量。可按图鉴商品筛选。")


func set_layout_mode(mode: String) -> void:
	var compact := mode == "COMPACT_DESKTOP"
	if weather_forecast_strip != null:
		weather_forecast_strip.visible = false
		if weather_forecast_strip.has_method("set_compact_mode"):
			weather_forecast_strip.call("set_compact_mode", true)
	hint_label.visible = not compact
	call_deferred("_fit_square_stage")


# Default-OFF same-payload presentation experiment. This Board resolves its own
# exact embedded target; no caller-supplied "already applied" assertion is trusted.
# Unknown/derived targets and unauthorized snapshots retain the caller's old chain.
func try_apply_v074_map_payload_once(payload: Dictionary) -> Dictionary:
	var board_validation_started_usec := Time.get_ticks_usec()
	if OS.get_environment("V076_SINGLE_EMBEDDED_PLANET_PAYLOAD") != "1" or get_script() != load("res://scripts/ui/planet_board.gd"):
		return {"handled": false}
	var target := get_embedded_map_view() as SpaceSyndicatePlanetMapView
	if target == null or target.get_script() != load("res://scripts/ui/planet_map_view.gd"):
		return {"handled": false}
	# Read the exact target's real nesting, not a caller assertion. Reuse the
	# V074 outer batch (depth 1); direct calls at depth 0 own their local batch.
	# Map.apply adds its existing inner batch, keeping its solar callback at 2.
	var batch_depth := int(target.get("_sceneized_projection_batch_depth"))
	if batch_depth not in [0, 1] or not _v076_single_payload_solar_callback_known(target):
		return {"handled": false}
	var snapshot_variant: Variant = payload.get("snapshot", null)
	if not (snapshot_variant is MapPresentationSnapshot):
		return {"handled": false}
	var snapshot := snapshot_variant as MapPresentationSnapshot
	if snapshot.get_script() != load("res://scripts/presentation/map_presentation_snapshot.gd") or not snapshot.is_valid() \
		or snapshot.viewer_index != _presentation_authorized_viewer_index \
		or snapshot.authorization_revision != _presentation_authorization_revision:
		return {"handled": false}
	var board_validation_usec := Time.get_ticks_usec() - board_validation_started_usec
	var owns_projection_batch := batch_depth == 0
	if owns_projection_batch:
		target.begin_sceneized_projection_batch()
	# Preserve authoritative-surface validation and the first embedded setter
	# order, including the preview note. One payload never spans two events.
	var embedded_started_usec := Time.get_ticks_usec()
	var embedded_applied := target.apply_v074_map_view_payload(payload)
	var embedded_usec := Time.get_ticks_usec() - embedded_started_usec
	if not embedded_applied:
		if owns_projection_batch:
			target.end_sceneized_projection_batch()
		return {"handled": true, "embedded_applied": false, "embedded_usec": embedded_usec, "board_fanout_usec": board_validation_usec}
	var board_fanout_started_usec := Time.get_ticks_usec()
	# These are the Board-only setters omitted by apply_v074_map_view_payload.
	# Only the verified native solar callback permits removing its second call.
	target.set_weather_overlay_view_model(snapshot.weather_overlay)
	target.set_weather_overlay_motion_mode(snapshot.motion_mode)
	target.set_solar_camera_motion_mode(snapshot.motion_mode)
	# Every other target still receives the complete original fan-out, including
	# hidden fullscreen targets. Visibility never substitutes for payload delivery.
	if _fullscreen_map_target != null and _fullscreen_map_target != target:
		_apply_map_snapshot_to_target(_fullscreen_map_target, snapshot)
	set_weather_presentation(snapshot.weather_forecast, snapshot.weather_overlay, snapshot.motion_mode)
	_map_presentation_target_revision += 1
	_map_presentation_target_count += 1
	if owns_projection_batch:
		target.end_sceneized_projection_batch()
	return {
		"handled": true,
		"embedded_applied": true,
		"embedded_usec": embedded_usec,
		"board_fanout_usec": board_validation_usec + Time.get_ticks_usec() - board_fanout_started_usec,
		"target_revision": _map_presentation_target_revision,
	}


func _v076_single_payload_solar_callback_known(target: SpaceSyndicatePlanetMapView) -> bool:
	# Match the Map's current fresh-source solar qualification, without changing
	# its depth guard or trusting an external identity/"safe callback" boolean.
	var target_script := target.get_script() as Script
	var own_source := target_script.source_code
	var own_digest := "f75b572ca19840c4512423d63f2c914c0c5f446b8f2f39bb9a86f93b0b2781eb"
	if own_source.count(own_digest) != 1 or own_source.replace(own_digest, "0".repeat(64)).sha256_text() != own_digest:
		return false
	var controller := target.get("solar_camera_controller") as Node
	if not is_instance_valid(controller) or controller.get_script() != preload("res://scripts/ui/map/planet_solar_camera_controller.gd") or controller.get("_map_view") != target:
		return false
	var callback_script := controller.get_script() as Script
	if callback_script.source_code.sha256_text() != "75a583d3196e24adce968536da28ce64b7ff39d255b641f6e5c20938c98cc35d":
		return false
	var camera_base := target_script.get_base_script()
	return camera_base != null and camera_base.source_code.sha256_text() == "98419c35ec7a3f5b50ff306befc9ce6df8168ca7816443c0ce3f1950752b6969"


func apply_map_presentation(snapshot: MapPresentationSnapshot) -> int:
	if snapshot == null or not snapshot.is_valid() \
		or snapshot.viewer_index != _presentation_authorized_viewer_index \
		or snapshot.authorization_revision != _presentation_authorization_revision:
		return _map_presentation_target_revision
	var target := get_embedded_map_view() as SpaceSyndicatePlanetMapView
	if target == null:
		return _map_presentation_target_revision
	_apply_map_snapshot_to_target(target, snapshot)
	if _fullscreen_map_target != null and _fullscreen_map_target != target:
		_apply_map_snapshot_to_target(_fullscreen_map_target, snapshot)
	set_weather_presentation(snapshot.weather_forecast, snapshot.weather_overlay, snapshot.motion_mode)
	_map_presentation_target_revision += 1
	_map_presentation_target_count += 1
	return _map_presentation_target_revision


func set_map_action_hint(value: String) -> void:
	if value == _map_action_hint:
		return
	_map_action_hint = value
	_set_view_action_hint(get_embedded_map_view() as SpaceSyndicatePlanetMapView)
	_set_view_action_hint(_fullscreen_map_target)


func _set_view_action_hint(view: SpaceSyndicatePlanetMapView) -> void:
	if is_instance_valid(view):
		var hint := view.scale_hint as SpaceSyndicatePlanetMapScaleHint
		if is_instance_valid(hint):
			hint.set_action_hint(_map_action_hint)


func bind_fullscreen_map_target(target: SpaceSyndicatePlanetMapView) -> void:
	if _fullscreen_map_target != null and is_instance_valid(_fullscreen_map_target) 			and _fullscreen_map_target != target:
		_fullscreen_map_target.remove_meta("v076_map_presentation_role")
		_fullscreen_map_target.remove_meta("v076_map_presentation_board_id")
	_fullscreen_map_target = target
	if target != null and is_instance_valid(target):
		target.set_meta("v076_map_presentation_role", "fullscreen")
		target.set_meta("v076_map_presentation_board_id", get_instance_id())
		_set_view_action_hint(target)


func _apply_map_snapshot_to_target(target: SpaceSyndicatePlanetMapView, snapshot: MapPresentationSnapshot) -> void:
	target.begin_sceneized_projection_batch()
	target.set_presentation_identity(snapshot.presentation_seed, snapshot.geometry_fingerprint)
	target.set_map(
		snapshot.districts,
		snapshot.width_m,
		snapshot.height_m,
		snapshot.selected_district,
		snapshot.palette,
		snapshot.movement_trails,
		snapshot.action_callouts,
		snapshot.map_event_effects,
		snapshot.unit_markers,
		snapshot.city_markers,
		snapshot.route_markers,
		snapshot.selected_trade_product,
		snapshot.selected_map_layer_focus
	)
	target.set_solar_presentation_snapshot(snapshot.solar_presentation)
	target.set_weather_overlay_view_model(snapshot.weather_overlay)
	target.set_weather_overlay_motion_mode(snapshot.motion_mode)
	target.set_solar_camera_motion_mode(snapshot.motion_mode)
	target.end_sceneized_projection_batch()


func bind_presentation_viewer(viewer_index: int, authorization_revision: int) -> void:
	_presentation_authorized_viewer_index = viewer_index
	_presentation_authorization_revision = authorization_revision


func map_presentation_target_debug_snapshot() -> Dictionary:
	return {
		"target_revision": _map_presentation_target_revision,
		"apply_count": _map_presentation_target_count,
		"mouse_filter": mouse_filter,
		"authorized_viewer_index": _presentation_authorized_viewer_index,
		"authorization_revision": _presentation_authorization_revision,
		"fullscreen_target_bound": _fullscreen_map_target != null,
		"fullscreen_open": fullscreen_overlay != null and fullscreen_overlay.visible,
		"fixed_left_rail_visible_count": 1 if left_space_rail != null and left_space_rail.visible else 0,
		"fixed_right_rail_visible_count": 1 if right_space_rail != null and right_space_rail.visible else 0,
		"flow_compass_map_overlap_count": 1 if playtest_flow_compass != null and playtest_flow_compass.visible else 0,
		"reset_overview_count": _reset_overview_count,
		"fullscreen_open_count": _fullscreen_open_count,
		"fullscreen_close_count": _fullscreen_close_count,
		"owns_gameplay_state": false,
	}


func _draw() -> void:
	_draw_stage_space()


func attach_runtime_map(map_node: Control) -> void:
	if map_node == null or map_host == null:
		return
	for child in map_host.get_children():
		if child is Control and child != map_node and (child.name == "PlanetMapView" or (child as Control).has_method("set_map")):
			(child as Control).visible = false
	var current_parent := map_node.get_parent()
	if current_parent != null:
		current_parent.remove_child(map_node)
	if map_node.name == "" or map_node.name == "Control":
		map_node.name = "RuntimeMapView"
	map_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_node.focus_mode = Control.FOCUS_ALL
	map_node.mouse_filter = Control.MOUSE_FILTER_STOP
	map_node.set_meta("runtime_focus_kind", "planet_map")
	map_node.clip_contents = true
	map_node.visible = true
	map_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_host.add_child(map_node)
	embedded_map_view = map_node
	map_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fit_square_stage()


func _connect_map_signals(target: Control) -> void:
	if target == null:
		return
	var bindings := {
		"district_selected": Callable(self, "_on_map_district_selected"),
		"district_double_clicked": Callable(self, "_on_map_district_double_clicked"),
		"map_background_clicked": Callable(self, "_on_map_background_clicked"),
		"camera_presentation_interacted": Callable(self, "_on_map_camera_interacted"),
	}
	for signal_name in bindings:
		var callback: Callable = bindings[signal_name]
		if target.has_signal(signal_name) and not target.is_connected(signal_name, callback):
			target.connect(signal_name, callback)


func _on_map_district_selected(index: int) -> void:
	district_selected.emit(index)


func _on_map_district_double_clicked(index: int) -> void:
	district_double_clicked.emit(index)


func _on_map_background_clicked() -> void:
	map_background_clicked.emit()


func _on_map_camera_interacted(kind: String) -> void:
	camera_interacted.emit(kind)


func reset_to_planet_overview() -> void:
	_reset_overview_count += 1
	var map_view := get_embedded_map_view()
	if map_view != null and map_view.has_method("reset_to_planet_overview"):
		map_view.call("reset_to_planet_overview")
	if _fullscreen_map_target != null and _fullscreen_map_target != map_view:
		_fullscreen_map_target.reset_to_planet_overview()
	camera_interacted.emit("reset_overview")


func _carry_map_orientation(source: SpaceSyndicatePlanetMapView, target: SpaceSyndicatePlanetMapView) -> void:
	if source == null or target == null or source.districts.is_empty() or target.districts.is_empty():
		return
	if source.map_width_m != target.map_width_m or source.map_height_m != target.map_height_m:
		return
	target._view_center_m = source._view_center_m
	target._view_zoom = source._view_zoom
	target._target_view_zoom = source._target_view_zoom
	target.selected_district = source.selected_district
	target._cancel_focus_rotation()
	target._mark_interaction_detail_dirty()
	target.queue_redraw()
	target.call_deferred("_update_sceneized_projection_nodes")


func _on_fullscreen_map_gui_input(event: InputEvent) -> void:
	if fullscreen_overlay == null or not fullscreen_overlay.visible or _fullscreen_map_target == null:
		return
	if not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		var proj := _fullscreen_map_target.get_projection_debug_snapshot()
		var zoom_min := float(proj.get("zoom_min", 0.72))
		var cur_target := float(proj.get("target_view_zoom", 1.0))
		if cur_target <= zoom_min + 0.01:
			call_deferred("close_fullscreen_map")


func open_fullscreen_map() -> void:
	if fullscreen_overlay == null:
		return
	if not fullscreen_overlay.visible:
		_fullscreen_open_count += 1
	# Build the latest received public state before any fullscreen input is possible.
	if _fullscreen_map_target != null:
		_fullscreen_map_target.prepare_bounded_fullscreen_open()
		if not fullscreen_overlay.visible:
			_carry_map_orientation(get_embedded_map_view() as SpaceSyndicatePlanetMapView, _fullscreen_map_target)
	fullscreen_overlay.visible = true
	if fullscreen_map_view != null:
		fullscreen_map_view.process_mode = Node.PROCESS_MODE_INHERIT
		fullscreen_map_view.grab_focus()
	fullscreen_changed.emit(true)


func close_fullscreen_map() -> void:
	if fullscreen_overlay == null:
		return
	if fullscreen_overlay.visible:
		_fullscreen_close_count += 1
		_carry_map_orientation(_fullscreen_map_target, get_embedded_map_view() as SpaceSyndicatePlanetMapView)
	fullscreen_overlay.visible = false
	if fullscreen_map_view != null:
		fullscreen_map_view.process_mode = Node.PROCESS_MODE_DISABLED
	var map_view := get_embedded_map_view()
	if map_view != null:
		map_view.grab_focus()
	fullscreen_changed.emit(false)


func _unhandled_input(event: InputEvent) -> void:
	if fullscreen_overlay != null and fullscreen_overlay.visible and event.is_action_pressed("ui_cancel"):
		close_fullscreen_map()
		get_viewport().set_input_as_handled()


func _configure_pointer_passthrough_layers() -> void:
	for node in [
		playtest_flow_compass,
		left_space_rail,
		right_space_rail,
	]:
		_set_mouse_filter_recursive(node, Control.MOUSE_FILTER_IGNORE)


func _set_mouse_filter_recursive(node: Node, filter: Control.MouseFilter) -> void:
	if node == null:
		return
	if node is Control:
		(node as Control).mouse_filter = filter
	for child in node.get_children():
		_set_mouse_filter_recursive(child, filter)


func get_runtime_map_focus_control() -> Control:
	if map_host == null:
		return null
	for child in map_host.get_children():
		if child is Control and (child as Control).has_method("focus_district"):
			return child as Control
	return map_host


func get_embedded_map_view() -> Control:
	if embedded_map_view != null:
		return embedded_map_view
	if map_host == null:
		return null
	for child in map_host.get_children():
		if child is Control and child.name == "PlanetMapView":
			embedded_map_view = child as Control
			return embedded_map_view
	return null


func _fit_square_stage() -> void:
	if stage_viewport == null or map_host == null:
		return
	var available := stage_viewport.size
	if available.x <= 1.0 or available.y <= 1.0:
		return
	map_host.position = Vector2.ZERO
	map_host.size = available
	map_host.custom_minimum_size = Vector2.ZERO
	map_host.clip_contents = true
	if embedded_map_view != null:
		embedded_map_view.custom_minimum_size = Vector2.ZERO
		embedded_map_view.clip_contents = true
		embedded_map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layout_flow_compass(Rect2(Vector2.ZERO, available), available)
	_layout_space_rail(left_space_rail, true, Rect2(Vector2.ZERO, available), available)
	_layout_space_rail(right_space_rail, false, Rect2(Vector2.ZERO, available), available)


func _layout_flow_compass(_map_rect: Rect2, _available: Vector2) -> void:
	if playtest_flow_compass != null:
		playtest_flow_compass.visible = false


func _layout_space_rail(rail: PanelContainer, _left_side: bool, _map_rect: Rect2, _available: Vector2) -> void:
	if rail != null:
		rail.visible = false


func _visible_rail_entry_count(left_side: bool) -> int:
	var stack := left_rail_stack if left_side else right_rail_stack
	if stack == null:
		return 3
	var count := 0
	var prefix := "PlanetLeftRailEntry" if left_side else "PlanetRightRailEntry"
	for child in stack.get_children():
		if child.name.begins_with(prefix):
			count += 1
	return maxi(3, count)


func _style_board() -> void:
	var board_style := _panel_style(Color("#c9a255", 0.55), Color("#070f1d"), 1, 8)
	board_style.content_margin_left = 8.0
	board_style.content_margin_right = 8.0
	board_style.content_margin_top = 6.0
	board_style.content_margin_bottom = 6.0
	add_theme_stylebox_override("panel", board_style)
	if left_space_rail != null:
		var left_fill := Color("#020617").lerp(Color("#38bdf8"), 0.05)
		left_fill.a = 0.78
		left_space_rail.add_theme_stylebox_override("panel", _panel_style(Color("#334155"), left_fill, 1, 6))
	if right_space_rail != null:
		var right_fill := Color("#020617").lerp(Color("#f59e0b"), 0.05)
		right_fill.a = 0.78
		right_space_rail.add_theme_stylebox_override("panel", _panel_style(Color("#334155"), right_fill, 1, 6))
	title_label.add_theme_font_size_override("font_size", 13)
	title_label.add_theme_color_override("font_color", Color("#f8fafc"))
	hint_label.add_theme_font_size_override("font_size", 10)
	hint_label.add_theme_color_override("font_color", Color("#94a3b8"))
	for label in [left_rail_title, right_rail_title]:
		if label != null:
			label.add_theme_font_size_override("font_size", 11)
			label.add_theme_color_override("font_color", Color("#f8fafc"))
	for stack in [left_rail_stack, right_rail_stack]:
		if stack != null:
			stack.add_theme_constant_override("separation", 3)
			var margin := stack.get_parent() as MarginContainer
			if margin != null:
				margin.add_theme_constant_override("margin_left", 6)
				margin.add_theme_constant_override("margin_top", 5)
				margin.add_theme_constant_override("margin_right", 6)
				margin.add_theme_constant_override("margin_bottom", 5)
	for label in [left_rail_fallback, right_rail_fallback]:
		if label != null:
			label.add_theme_font_size_override("font_size", 10)
			label.add_theme_color_override("font_color", Color("#cbd5e1"))
	if playtest_flow_compass != null:
		playtest_flow_compass.add_theme_stylebox_override("panel", _panel_style(Color("#facc15"), Color("#020617").lerp(Color("#facc15"), 0.10), 1, 6))
	if playtest_flow_compass_title != null:
		playtest_flow_compass_title.add_theme_font_size_override("font_size", 10)
		playtest_flow_compass_title.add_theme_color_override("font_color", Color("#fde68a"))
	if playtest_flow_compass_next_label != null:
		playtest_flow_compass_next_label.add_theme_font_size_override("font_size", 9)
		playtest_flow_compass_next_label.add_theme_color_override("font_color", Color("#fde68a"))
		playtest_flow_compass_next_label.clip_text = true


func _left_rail_source(data: Dictionary) -> Dictionary:
	var source := _first_rail_dictionary(data, ["left_rail", "public_intel_rail", "surface_rail"])
	if not source.is_empty():
		return source
	return {
		"title": "轨道情报",
		"entries": _first_rail_entries(data, ["left_entries", "public_intel", "surface_entries"], [
			{"label": "星区", "value": "未扫描", "active": false, "accent": Color("#38bdf8"), "tooltip": "开局后显示公开星区数量。"},
			{"label": "选区", "value": "未选区", "active": false, "accent": Color("#facc15"), "tooltip": "点选中央星球区域后显示当前选区。"},
			{"label": "牌架", "value": "待查看", "active": false, "accent": Color("#c084fc"), "tooltip": "当前选区的公开牌架状态。"},
		]),
	}


func _right_rail_source(data: Dictionary) -> Dictionary:
	var source := _first_rail_dictionary(data, ["right_rail", "outer_pressure_rail", "space_rail"])
	if not source.is_empty():
		return source
	return {
		"title": "外围宇宙",
		"entries": _first_rail_entries(data, ["right_entries", "outer_pressure", "space_entries"], [
			{"label": "怪兽", "value": "0", "active": false, "accent": Color("#fb7185"), "tooltip": "公开怪兽压力。"},
			{"label": "天气", "value": "平稳", "active": false, "accent": Color("#38bdf8"), "tooltip": "公开天气预报与当前天气。"},
			{"label": "牌轨", "value": "空闲", "active": false, "accent": Color("#f59e0b"), "tooltip": "公共牌轨和竞价节奏。"},
		]),
	}


func _first_rail_dictionary(data: Dictionary, keys: Array) -> Dictionary:
	for key in keys:
		if not data.has(key):
			continue
		var value: Variant = data.get(key)
		if value is Dictionary:
			return (value as Dictionary).duplicate(true)
	return {}


func _first_rail_entries(data: Dictionary, keys: Array, fallback: Array) -> Array:
	for key in keys:
		if not data.has(key):
			continue
		var value: Variant = data.get(key)
		if value is Array:
			return value
	return fallback


func _set_space_rail(stack: VBoxContainer, title: Label, fallback: Label, rail_data: Dictionary, left_side: bool) -> void:
	if stack == null:
		return
	var entries: Array = rail_data.get("entries", rail_data.get("items", [])) if rail_data.get("entries", rail_data.get("items", [])) is Array else []
	if entries.is_empty():
		entries = _left_rail_source({}).get("entries", []) if left_side else _right_rail_source({}).get("entries", [])
	var title_text := str(rail_data.get("title", "轨道情报" if left_side else "外围宇宙"))
	var next_signature := var_to_str([title_text, entries])
	if left_side:
		if next_signature == left_rail_signature:
			return
		left_rail_signature = next_signature
	else:
		if next_signature == right_rail_signature:
			return
		right_rail_signature = next_signature
	if title != null:
		title.text = title_text
	if fallback != null:
		fallback.visible = false
	_clear_rail_entries(stack)
	var limit := mini(entries.size(), 4)
	for index in range(limit):
		var entry: Dictionary = entries[index] if entries[index] is Dictionary else {"label": str(entries[index])}
		_add_rail_entry(stack, entry, left_side, index)
	call_deferred("_fit_square_stage")


func _set_weather_strip(data_variant: Variant) -> void:
	var data: Dictionary = data_variant if data_variant is Dictionary else {}
	if weather_forecast_strip != null:
		weather_forecast_strip.tooltip_text = tr(str(data.get("tooltip", "公开天气预报将在开局保护期后出现。")))


func set_weather_presentation(forecast_view_model: Dictionary, overlay_view_model: Dictionary, motion_mode: String) -> void:
	if weather_forecast_strip != null:
		if weather_forecast_strip.has_method("set_view_model"):
			weather_forecast_strip.call("set_view_model", forecast_view_model)
		if weather_forecast_strip.has_method("set_motion_mode"):
			weather_forecast_strip.call("set_motion_mode", motion_mode)
	var map_view := _active_map_view()
	if map_view != null:
		if map_view.has_method("set_weather_overlay_view_model"):
			map_view.call("set_weather_overlay_view_model", overlay_view_model)
		if map_view.has_method("set_weather_overlay_motion_mode"):
			map_view.call("set_weather_overlay_motion_mode", motion_mode)


func _on_weather_region_jump_requested(region_index: int) -> void:
	var map_view := _active_map_view()
	if map_view != null and map_view.has_method("focus_weather_region"):
		map_view.call("focus_weather_region", region_index)


func _active_map_view() -> Control:
	if map_host != null:
		for child in map_host.get_children():
			if child is Control and (child as Control).visible and (child as Control).has_method("set_map"):
				return child as Control
	return get_embedded_map_view()


func _set_flow_compass(data_variant: Variant) -> void:
	var data: Dictionary = data_variant if data_variant is Dictionary else {}
	playtest_flow_compass_title.text = tr(str(data.get("title", "试玩 罗盘")))
	var steps := _flow_compass_entries(data)
	_clear_compass_steps()
	for step_variant in steps:
		if step_variant is Dictionary:
			_add_flow_compass_chip(playtest_flow_compass_step_rail, step_variant as Dictionary, data)
	if playtest_flow_compass_next_label != null:
		playtest_flow_compass_next_label.text = _flow_compass_next_text(data, steps)
		playtest_flow_compass_next_label.tooltip_text = tr(str(data.get("tooltip", "第一局只要顺着这条小轨走到“选路线”。")))


func _flow_compass_entries(data: Dictionary) -> Array:
	var raw_steps: Array = data.get("steps", DEFAULT_FLOW_STEPS) if data.get("steps", []) is Array else DEFAULT_FLOW_STEPS
	var entries: Array = []
	var first_unfinished := -1
	for index in range(raw_steps.size()):
		var entry := _flow_compass_entry(raw_steps[index], index)
		if first_unfinished < 0 and not bool(entry.get("done", false)):
			first_unfinished = index
		entries.append(entry)
	var explicit_current := int(data.get("current_index", -1))
	var has_current := false
	for index in range(entries.size()):
		var entry: Dictionary = entries[index]
		if explicit_current == index:
			entry["current"] = true
		has_current = has_current or bool(entry.get("current", false))
		entries[index] = entry
	if not has_current and first_unfinished >= 0 and first_unfinished < entries.size():
		var current_entry: Dictionary = entries[first_unfinished]
		current_entry["current"] = true
		entries[first_unfinished] = current_entry
	return entries


func _flow_compass_entry(value: Variant, index: int) -> Dictionary:
	var entry: Dictionary = value.duplicate(true) if value is Dictionary else {"label": str(value)}
	var fallback_labels := DEFAULT_FLOW_STEPS
	var label := str(entry.get("label", entry.get("text", fallback_labels[index] if index < fallback_labels.size() else "步骤"))).strip_edges()
	if label == "":
		label = fallback_labels[index] if index < fallback_labels.size() else "步骤"
	var localized_label := tr(label)
	entry["label"] = _short_text(localized_label, 8)
	entry["done"] = bool(entry.get("done", entry.get("active", false)))
	entry["current"] = bool(entry.get("current", false)) and not bool(entry.get("done", false))
	entry["accent"] = _entry_color(entry, _flow_step_fallback_accent(index))
	entry["tooltip"] = tr(str(entry.get("tooltip", entry.get("tip", "")))) if entry.has("tooltip") or entry.has("tip") else (tr("试玩步骤：%s") % localized_label)
	return entry


func _add_flow_compass_chip(parent: Container, entry: Dictionary, data: Dictionary) -> void:
	var accent: Color = entry.get("accent", Color("#facc15")) as Color
	var done := bool(entry.get("done", false))
	var current := bool(entry.get("current", false))
	var prefix := "✓" if done else ("▶" if current else "□")
	var fg := Color("#e0f2fe") if done else (accent.lightened(0.20) if current else Color("#94a3b8"))
	var bg := Color("#064e3b") if done else Color("#020617").lerp(accent, 0.28 if current else 0.10)
	var chip := PanelContainer.new()
	chip.name = "PlaytestFlowCompassStepChip"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.tooltip_text = str(entry.get("tooltip", data.get("tooltip", "试玩步骤")))
	chip.add_theme_stylebox_override("panel", _panel_style(accent if current or done else Color("#334155"), bg, 1, 5))
	parent.add_child(chip)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 4)
	margin.add_theme_constant_override("margin_top", 1)
	margin.add_theme_constant_override("margin_right", 4)
	margin.add_theme_constant_override("margin_bottom", 1)
	chip.add_child(margin)
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = "%s%s" % [prefix, str(entry.get("label", "步骤"))]
	label.tooltip_text = chip.tooltip_text
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", fg)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	margin.add_child(label)


func _flow_compass_next_text(data: Dictionary, steps: Array) -> String:
	var explicit := str(data.get("next_text", data.get("next", ""))).strip_edges()
	if explicit != "":
		return _short_text(explicit, 18)
	for step_variant in steps:
		if not (step_variant is Dictionary):
			continue
		var entry: Dictionary = step_variant
		if bool(entry.get("current", false)) or not bool(entry.get("done", false)):
			return tr("下一步：%s") % tr(str(entry.get("label", "行动")))
	return tr("下一步：冲终局")


func _flow_step_fallback_accent(index: int) -> Color:
	match index:
		0:
			return Color("#38bdf8")
		1:
			return Color("#fb7185")
		2:
			return Color("#4ade80")
		3:
			return Color("#facc15")
		4:
			return Color("#c084fc")
		5:
			return Color("#f59e0b")
		6:
			return Color("#38bdf8")
		7:
			return Color("#22c55e")
		_:
			return Color("#94a3b8")


func _clear_compass_steps() -> void:
	for child in playtest_flow_compass_step_rail.get_children():
		playtest_flow_compass_step_rail.remove_child(child)
		child.queue_free()


func _clear_rail_entries(stack: VBoxContainer) -> void:
	for child in stack.get_children():
		if child.name.begins_with("PlanetLeftRailEntry") or child.name.begins_with("PlanetRightRailEntry"):
			stack.remove_child(child)
			child.queue_free()


func _add_rail_entry(stack: VBoxContainer, entry: Dictionary, left_side: bool, index: int) -> void:
	var accent := _entry_color(entry, Color("#38bdf8") if left_side else Color("#f59e0b"))
	var active := bool(entry.get("active", false))
	var panel := PanelContainer.new()
	panel.name = ("PlanetLeftRailEntry%d" if left_side else "PlanetRightRailEntry%d") % index
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(0, 26)
	panel.tooltip_text = tr(str(entry.get("tooltip", entry.get("tip", ""))))
	panel.add_theme_stylebox_override("panel", _rail_entry_style(accent, active))
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_top", 1)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_bottom", 1)
	panel.add_child(margin)
	var rows := VBoxContainer.new()
	rows.name = "PlanetRailEntryRows"
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 0)
	margin.add_child(rows)
	var label := Label.new()
	label.name = "PlanetRailEntryLabel"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = _short_text(tr(str(entry.get("label", entry.get("text", "情报")))), 10)
	label.tooltip_text = panel.tooltip_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", Color("#cbd5e1"))
	rows.add_child(label)
	var value := Label.new()
	value.name = "PlanetRailEntryValue"
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value.text = _short_text(tr(_entry_value_text(entry)), 14)
	value.tooltip_text = panel.tooltip_text
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	value.add_theme_font_size_override("font_size", 10)
	value.add_theme_color_override("font_color", Color("#f8fafc") if active else Color("#e2e8f0"))
	rows.add_child(value)
	stack.add_child(panel)


func _entry_value_text(entry: Dictionary) -> String:
	for key in ["value", "state", "summary", "count"]:
		if not entry.has(key):
			continue
		var value := str(entry.get(key, "")).strip_edges()
		if value != "":
			return value
	return str(entry.get("label", entry.get("text", "--")))


func _rail_entry_style(accent: Color, active: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#020617").lerp(accent, 0.20 if active else 0.08)
	style.border_color = accent if active else Color("#334155")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	return style


func _entry_color(entry: Dictionary, fallback: Color) -> Color:
	var value: Variant = entry.get("accent", entry.get("color", fallback))
	if value is Color:
		return value
	if value is String:
		var text := str(value)
		if text.begins_with("#"):
			return Color(text)
	return fallback


func _short_text(value: String, limit: int) -> String:
	var text := value.strip_edges()
	if text.length() <= limit:
		return text
	return "%s..." % text.left(maxi(1, limit - 3))


func _draw_stage_space() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color("#070f1d"), true)
	for i in range(STAGE_STAR_COUNT):
		var star_position := rect.position + Vector2(
			fposmod(float(i * 113 + 31), maxf(1.0, rect.size.x)),
			fposmod(float(i * 67 + 19), maxf(1.0, rect.size.y))
		)
		var star := Color("#e0f2fe")
		star.a = 0.16 + float((i * 7) % 6) * 0.05
		draw_circle(star_position, 0.7 + float(i % 3) * 0.24, star)

func _panel_style(accent: Color, fill: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = accent
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	return style
