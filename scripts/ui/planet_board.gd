extends PanelContainer
class_name SpaceSyndicatePlanetBoard

signal district_selected(index: int)
signal district_double_clicked(index: int)
signal map_background_clicked
signal camera_interacted(kind: String)
signal fullscreen_changed(open: bool)
signal fullscreen_hand_card_selected(card_payload: Dictionary)
signal fullscreen_confirm_requested
signal fullscreen_cancel_requested
signal fullscreen_lock_requested
signal fullscreen_hand_card_drag_started(card_payload: Dictionary)
signal planet_card_dropped_on_region(card_payload: Dictionary, district_index: int)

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
const DragDropOverlayScript := preload("res://scripts/ui/map/planet_drag_drop_overlay.gd")
const CombatImpactOverlayScript := preload("res://scripts/ui/map/planet_combat_impact_overlay.gd")
const PlayerIdentityVisuals := preload("res://scripts/ui/v076/v076_player_identity_visuals.gd")
const FullscreenCardFaceScene := preload("res://scenes/ui/v075/V075InteractiveCardFace.tscn")
const GOODS_VOLUME_LABELS := {
	"trace":"微量", "low":"低货量", "medium":"中货量", "high":"高货量", "bulk":"大宗货量",
}
var _goods_name_keys: Array[String] = ["隐藏商品流", "全部商品"]
var _goods_filter_by_product: Dictionary = {}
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
var _pending_fullscreen_surface_fingerprint := ""
var _map_action_hint := ""
var _reset_overview_count := 0
var _fullscreen_open_count := 0
var _fullscreen_close_count := 0
var _cargo_overlays: Array[Control] = []
var _drag_overlays: Array[SpaceSyndicatePlanetDragDropOverlay] = []
var _combat_impact_overlays: Array[Control] = []
var _fs_lock_button: Button = null
var _public_owner_visuals: Dictionary = {}
var _rmb_dragging_view: Control = null
var _rmb_drag_start := Vector2.ZERO
var _rmb_last_pos := Vector2.ZERO
var _rmb_drag_moved := false
var _rmb_drag_count := 0
var _rmb_drag_motion_count := 0
var _rmb_handlers_by_view: Dictionary = {}
var _fs_status_bar: PanelContainer = null
var _fs_timer_label: Label = null
var _fs_account_menu: MenuButton
var _fs_meta_label: Label = null
var _fs_feedback_panel: PanelContainer = null
var _fs_feedback_label: Label = null
var _fs_feedback_token := 0
var _fs_ops_dock: PanelContainer = null
var _fs_avatar_frame: PanelContainer = null
var _fs_avatar_badge_label: Label = null
var _fs_hand_rail: HBoxContainer = null
var _fs_hand_hint_label: Label = null
var _fs_action_title: Label = null
var _fs_action_detail: Label = null
var _fs_action_reason: Label = null
var _fs_confirm_button: Button = null
var _fs_cancel_button: Button = null
var _fs_last_ops_state: Dictionary = {}
var _fs_hand_signature := ""
var _fs_submission_locked := false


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
	_ensure_combat_impact_overlay(embedded_map_view as SpaceSyndicatePlanetMapView)
	_ensure_drag_drop_overlay(embedded_map_view as SpaceSyndicatePlanetMapView)
	if fullscreen_map_view != null:
		bind_fullscreen_map_target(fullscreen_map_view as SpaceSyndicatePlanetMapView)
		_connect_map_signals(fullscreen_map_view)
		_ensure_cargo_overlay(fullscreen_map_view as SpaceSyndicatePlanetMapView)
		_ensure_combat_impact_overlay(fullscreen_map_view as SpaceSyndicatePlanetMapView)
		_ensure_drag_drop_overlay(fullscreen_map_view as SpaceSyndicatePlanetMapView)
		if not fullscreen_map_view.gui_input.is_connected(_on_fullscreen_map_gui_input):
			fullscreen_map_view.gui_input.connect(_on_fullscreen_map_gui_input)
		fullscreen_map_view.process_mode = Node.PROCESS_MODE_DISABLED
	if reset_overview_button != null:
		reset_overview_button.pressed.connect(reset_to_planet_overview)
	if fullscreen_button != null:
		fullscreen_button.pressed.connect(open_fullscreen_map)
		fullscreen_button.tooltip_text = tr("进入全屏星球操作台（快捷键 F · 滚轮缩放 · Esc 退出）")
	if fullscreen_close_button != null:
		fullscreen_close_button.pressed.connect(close_fullscreen_map)
	_ensure_fullscreen_ops_dock()
	call_deferred("_fit_square_stage")
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		left_rail_signature = ""
		right_rail_signature = ""
		for button in _goods_buttons:
			_refresh_goods_labels(button)
		if fullscreen_button != null:
			fullscreen_button.tooltip_text = tr("进入全屏星球操作台（快捷键 F · 滚轮缩放 · Esc 退出）")
		_refresh_fullscreen_ops_copy()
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
			var product_id := str(card.get("machine", {}).get("effect_payload", {}).get("product_id", ""))
			if not product_id.is_empty():
				_goods_filter_by_product[product_id] = _goods_name_keys.size()
			_goods_filter_by_product[card_id] = _goods_name_keys.size()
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


func add_district_delivery(popup: PopupMenu, row: Dictionary) -> void:
	var index: int = _goods_filter_by_product.get(row.commodity_id, -1)
	var named := index >= 2 and not _goods_buttons.is_empty()
	var product_name := tr(_goods_name_keys[index], &"deck_zones") if named else tr("其他商品", &"goods_flow")
	var label := "%s · %s → %s · %s" % [
		product_name, _goods_region_name(row.from_region_id, true),
		_goods_region_name(row.to_region_id, true), tr(GOODS_VOLUME_LABELS[row.delivered_units_band], &"goods_flow"),
	]
	var count: int = row.event_ids.size()
	if count > 1:
		label += " · " + tr("%d 笔交付", &"goods_flow") % count
	if not named:
		popup.add_item(label)
		popup.set_item_disabled(popup.item_count - 1, true)
		return
	popup.add_icon_item(_goods_buttons[0].get_popup().get_item_icon(index), label)
	var item := popup.item_count - 1
	popup.set_item_icon_max_width(item, 20)
	popup.set_item_metadata(item, row)


func show_delivered_product(product_id: String) -> void:
	var index: int = _goods_filter_by_product.get(product_id, -1)
	if index < 2 or _goods_buttons.is_empty():
		return
	_select_goods_flow(index)
	var visible_filter := _goods_buttons[1] if is_fullscreen_open() else _goods_buttons[0]
	visible_filter.grab_focus()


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
	_apply_owner_visuals_to_views()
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
	if _fullscreen_map_target != target:
		_pending_fullscreen_surface_fingerprint = ""
	_fullscreen_map_target = target
	if target != null and is_instance_valid(target):
		target.set_meta("v076_map_presentation_role", "fullscreen")
		target.set_meta("v076_map_presentation_board_id", get_instance_id())
		_set_view_action_hint(target)


func _apply_map_snapshot_to_target(target: SpaceSyndicatePlanetMapView, snapshot: MapPresentationSnapshot) -> void:
	target.begin_sceneized_projection_batch()
	if target == _fullscreen_map_target:
		_pending_fullscreen_surface_fingerprint = snapshot.geometry_fingerprint
		if fullscreen_overlay.is_visible_in_tree():
			_apply_pending_fullscreen_surface()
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


func _apply_pending_fullscreen_surface() -> void:
	if _pending_fullscreen_surface_fingerprint.is_empty() or not is_instance_valid(_fullscreen_map_target):
		return
	var embedded := get_embedded_map_view() as SpaceSyndicatePlanetMapView
	if embedded == null or embedded == _fullscreen_map_target:
		return
	# Both boards use the public terrain and hit cells from the same validated map.
	var surface := embedded.v074_authoritative_surface_snapshot()
	if surface.get("map_fingerprint") == _pending_fullscreen_surface_fingerprint and _fullscreen_map_target.set_v074_authoritative_surface(surface):
		_pending_fullscreen_surface_fingerprint = ""


func bind_presentation_viewer(viewer_index: int, authorization_revision: int) -> void:
	if _presentation_authorized_viewer_index != viewer_index or _presentation_authorization_revision != authorization_revision:
		_pending_fullscreen_surface_fingerprint = ""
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
	var view_id := target.get_instance_id()
	if not _rmb_handlers_by_view.has(view_id):
		var rmb_cb := Callable(self, "_on_map_view_rmb_gui_input").bind(target)
		_rmb_handlers_by_view[view_id] = rmb_cb
		if not target.gui_input.is_connected(rmb_cb):
			target.gui_input.connect(rmb_cb)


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
	target.selected_district = source.selected_district
	target._cancel_focus_rotation()
	target._mark_interaction_detail_dirty()
	target.queue_redraw()
	_refresh_carried_camera.call_deferred(target)


func _refresh_carried_camera(target: SpaceSyndicatePlanetMapView) -> void:
	if not is_instance_valid(target) or not target.is_visible_in_tree():
		return
	# A filter change can retire the old routes in this same input frame.
	# Its pending rebuild will project the new nodes with the carried camera.
	if not target._sceneized_sync_queued:
		target._update_sceneized_projection_nodes()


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
		_apply_pending_fullscreen_surface()
		_fullscreen_map_target.prepare_bounded_fullscreen_open()
		if not fullscreen_overlay.visible:
			_carry_map_orientation(get_embedded_map_view() as SpaceSyndicatePlanetMapView, _fullscreen_map_target)
	fullscreen_overlay.visible = true
	_ensure_fullscreen_ops_dock()
	_apply_owner_visuals_to_views()
	if not _fs_last_ops_state.is_empty():
		sync_fullscreen_operations(_fs_last_ops_state)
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


func _input(event: InputEvent) -> void:
	if _rmb_dragging_view == null:
		return
	if not is_instance_valid(_rmb_dragging_view):
		_rmb_dragging_view = null
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_RIGHT and not mouse.pressed:
			var view := _rmb_dragging_view
			_rmb_dragging_view = null
			if is_instance_valid(view):
				view.call("_mark_interaction_detail_dirty")
				view.queue_redraw()
			get_viewport().set_input_as_handled()


func _on_map_view_rmb_gui_input(event: InputEvent, view: Control) -> void:
	if not is_instance_valid(view):
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_RIGHT:
			if mouse.pressed:
				_rmb_dragging_view = view
				_rmb_drag_start = mouse.position
				_rmb_last_pos = mouse.position
				_rmb_drag_moved = false
				_rmb_drag_count += 1
				if view.has_method("_cancel_focus_rotation"):
					view.call("_cancel_focus_rotation")
				camera_interacted.emit("rmb_drag_start")
				view.accept_event()
				return
			else:
				_rmb_dragging_view = null
				if view.has_method("_mark_interaction_detail_dirty"):
					view.call("_mark_interaction_detail_dirty")
				view.queue_redraw()
				camera_interacted.emit("rmb_drag_end")
				view.accept_event()
				return
	if event is InputEventMouseMotion and _rmb_dragging_view == view:
		var motion := event as InputEventMouseMotion
		var delta := motion.position - _rmb_last_pos
		if motion.position.distance_to(_rmb_drag_start) > 3.0:
			_rmb_drag_moved = true
		if view.has_method("_pan_view"):
			view.call("_pan_view", delta)
		_rmb_last_pos = motion.position
		_rmb_drag_motion_count += 1
		if view.has_method("_mark_interaction_detail_dirty"):
			view.call("_mark_interaction_detail_dirty")
		view.queue_redraw()
		camera_interacted.emit("rmb_drag")
		view.accept_event()


func set_public_owner_visuals(owner_map: Dictionary) -> void:
	_public_owner_visuals = owner_map.duplicate(true)
	_apply_owner_visuals_to_views()


func _apply_owner_visuals_to_views() -> void:
	for view_variant in [get_embedded_map_view(), _fullscreen_map_target]:
		var view := view_variant as Control
		if not is_instance_valid(view):
			continue
		view.set_meta("v076_public_owner_visuals", _public_owner_visuals)
		var markers_v: Variant = view.get("_sceneized_city_marker_nodes")
		if markers_v is Array:
			for marker_v in markers_v as Array:
				var marker := marker_v as Node
				if is_instance_valid(marker) and marker.has_method("refresh_public_owner_visuals"):
					marker.call("refresh_public_owner_visuals")


func is_fullscreen_open() -> bool:
	return fullscreen_overlay != null and fullscreen_overlay.visible


func _ensure_combat_impact_overlay(view: SpaceSyndicatePlanetMapView) -> void:
	if not is_instance_valid(view):
		return
	var existing := view.get_node_or_null("PlanetCombatImpactOverlay") as Control
	if is_instance_valid(existing):
		return
	var overlay := CombatImpactOverlayScript.new() as Control
	overlay.call("bind_map_view", view)
	view.add_child(overlay)
	_combat_impact_overlays.append(overlay)


func play_combat_impact_event(event: Dictionary) -> int:
	var played := 0
	for overlay in _combat_impact_overlays:
		if is_instance_valid(overlay) and bool(overlay.call("play_real_combat_impact", event)):
			played += 1
	return played


func set_combat_impact_reduced_motion(enabled: bool) -> void:
	for overlay in _combat_impact_overlays:
		if is_instance_valid(overlay):
			overlay.call("set_reduced_motion", enabled)


func reset_combat_impacts() -> void:
	for overlay in _combat_impact_overlays:
		if is_instance_valid(overlay):
			overlay.call("reset_for_new_run")


func combat_impact_debug_snapshot() -> Dictionary:
	var active := 0
	var played := 0
	for overlay in _combat_impact_overlays:
		if is_instance_valid(overlay):
			var snap := overlay.call("debug_snapshot") as Dictionary
			active = maxi(active, int(snap.get("active_count", 0)))
			played = maxi(played, int(snap.get("played_count", 0)))
	return {
		"overlay_count": _combat_impact_overlays.size(),
		"active_count": active,
		"played_count": played,
	}


func _ensure_drag_drop_overlay(view: SpaceSyndicatePlanetMapView) -> void:
	if not is_instance_valid(view):
		return
	var existing := view.get_node_or_null("PlanetDragDropOverlay") as SpaceSyndicatePlanetDragDropOverlay
	if is_instance_valid(existing):
		return
	var overlay := DragDropOverlayScript.new() as SpaceSyndicatePlanetDragDropOverlay
	overlay.bind_map_view(view)
	overlay.card_dropped_on_region.connect(func(payload: Dictionary, dist_idx: int) -> void:
		end_card_drag()
		planet_card_dropped_on_region.emit(payload, dist_idx)
	)
	view.add_child(overlay)
	_drag_overlays.append(overlay)


func begin_card_drag(
	card_payload: Dictionary,
	legal_indices: Array,
	region_names: Dictionary,
	card_title: String,
	accent: Color
) -> void:
	for overlay in _drag_overlays:
		if is_instance_valid(overlay):
			overlay.begin_card_drag(card_payload, legal_indices, region_names, card_title, accent)


func end_card_drag() -> void:
	for overlay in _drag_overlays:
		if is_instance_valid(overlay):
			overlay.end_card_drag()


func set_queue_preview_target(district_index: int, badge_text: String, accent: Color = Color("#38bdf8")) -> void:
	for overlay in _drag_overlays:
		if is_instance_valid(overlay) and overlay.has_method("set_queue_preview_target"):
			overlay.call("set_queue_preview_target", district_index, badge_text, accent)


func clear_queue_preview_target() -> void:
	for overlay in _drag_overlays:
		if is_instance_valid(overlay) and overlay.has_method("clear_queue_preview_target"):
			overlay.call("clear_queue_preview_target")


func set_hover_card_legal_preview(legal_indices: Array, card_title: String, accent: Color = Color("#f5d68a")) -> void:
	for overlay in _drag_overlays:
		if is_instance_valid(overlay) and overlay.has_method("set_hover_card_legal_preview"):
			overlay.call("set_hover_card_legal_preview", legal_indices, card_title, accent)


func clear_hover_card_legal_preview() -> void:
	for overlay in _drag_overlays:
		if is_instance_valid(overlay) and overlay.has_method("clear_hover_card_legal_preview"):
			overlay.call("clear_hover_card_legal_preview")


func drag_drop_debug_snapshot() -> Dictionary:
	var active_any := false
	var total_drops := 0
	var legal_count := 0
	for overlay in _drag_overlays:
		if is_instance_valid(overlay):
			var snap := overlay.debug_snapshot()
			active_any = active_any or bool(snap.get("active", false))
			total_drops += int(snap.get("drop_count", 0))
			legal_count = maxi(legal_count, int(snap.get("legal_count", 0)))
	return {
		"overlay_count": _drag_overlays.size(),
		"active": active_any,
		"legal_count": legal_count,
		"drop_count": total_drops,
	}


func _ensure_fullscreen_ops_dock() -> void:
	if fullscreen_overlay == null or is_instance_valid(_fs_ops_dock):
		return
	# Reserve space for the actual filter caption, including a selected delivery.
	_fs_status_bar = PanelContainer.new()
	_fs_status_bar.name = "FullscreenTopStatusBar"
	_fs_status_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fs_status_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var bar_style := _panel_style(Color("#c9a255", 0.68), Color("#081326", 0.94), 1, 8)
	bar_style.content_margin_left = 10.0
	bar_style.content_margin_right = 10.0
	bar_style.content_margin_top = 5.0
	bar_style.content_margin_bottom = 5.0
	_fs_status_bar.add_theme_stylebox_override("panel", bar_style)
	var header := %FullscreenGoodsFlowMenu.get_parent() as HBoxContainer
	header.add_child(_fs_status_bar)
	header.move_child(_fs_status_bar, 0)
	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 12)
	_fs_status_bar.add_child(top_row)
	_fs_timer_label = Label.new()
	_fs_timer_label.name = "FullscreenTimerLabel"
	_fs_timer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fs_timer_label.add_theme_font_size_override("font_size", 16)
	_fs_timer_label.add_theme_color_override("font_color", Color("#f8d77a"))
	_fs_timer_label.text = ""
	top_row.add_child(_fs_timer_label)
	_fs_account_menu = MenuButton.new()
	_fs_account_menu.name = "FullscreenAccountMenu"
	_fs_account_menu.focus_mode = Control.FOCUS_ALL
	_fs_account_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_fs_account_menu.flat = false
	_fs_account_menu.visible = false
	top_row.add_child(_fs_account_menu)
	_fs_meta_label = Label.new()
	_fs_meta_label.name = "FullscreenMetaLabel"
	_fs_meta_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fs_meta_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fs_meta_label.add_theme_font_size_override("font_size", 14)
	_fs_meta_label.add_theme_color_override("font_color", Color("#cbd5e1"))
	_fs_meta_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_fs_meta_label.text = tr("右键拖动旋转 · 滚轮缩放", &"table_region")
	header.add_child(_fs_meta_label)
	header.move_child(_fs_meta_label, 1)

	# Inline feedback toast inside fullscreen (for illegal-target clicks & confirmations)
	_fs_feedback_panel = PanelContainer.new()
	_fs_feedback_panel.name = "FullscreenFeedbackBanner"
	_fs_feedback_panel.visible = false
	_fs_feedback_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fs_feedback_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_fs_feedback_panel.offset_left = -240.0
	_fs_feedback_panel.offset_top = 80.0
	_fs_feedback_panel.offset_right = 240.0
	_fs_feedback_panel.offset_bottom = 114.0
	var fb_style := _panel_style(Color("#f59e0b", 0.90), Color("#1e120a", 0.92), 2, 8)
	fb_style.content_margin_left = 12.0
	fb_style.content_margin_right = 12.0
	fb_style.content_margin_top = 5.0
	fb_style.content_margin_bottom = 5.0
	_fs_feedback_panel.add_theme_stylebox_override("panel", fb_style)
	fullscreen_overlay.add_child(_fs_feedback_panel)
	_fs_feedback_label = Label.new()
	_fs_feedback_label.name = "FullscreenFeedbackLabel"
	_fs_feedback_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fs_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fs_feedback_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fs_feedback_label.add_theme_font_size_override("font_size", 13)
	_fs_feedback_label.add_theme_color_override("font_color", Color("#fef3c7"))
	_fs_feedback_panel.add_child(_fs_feedback_label)

	# The map's active target prompt needs a clear row below the toolbar and toast.
	var full_map := fullscreen_map_view as SpaceSyndicatePlanetMapView
	if full_map != null and is_instance_valid(full_map.scale_hint):
		full_map.scale_hint.position.y = _fs_feedback_panel.offset_bottom

	# 2. Bottom floating Operations Dock: Avatar + Image-First Hand + Inline Confirm/Cancel
	_fs_ops_dock = PanelContainer.new()
	_fs_ops_dock.name = "FullscreenOpsDock"
	_fs_ops_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	_fs_ops_dock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_fs_ops_dock.offset_left = 36.0
	_fs_ops_dock.offset_right = -36.0
	_fs_ops_dock.offset_top = -126.0
	_fs_ops_dock.offset_bottom = -20.0
	var dock_style := _panel_style(Color("#c9a255", 0.72), Color("#081426", 0.92), 2, 10)
	dock_style.content_margin_left = 10.0
	dock_style.content_margin_right = 10.0
	dock_style.content_margin_top = 6.0
	dock_style.content_margin_bottom = 6.0
	_fs_ops_dock.add_theme_stylebox_override("panel", dock_style)
	fullscreen_overlay.add_child(_fs_ops_dock)

	var dock_row := HBoxContainer.new()
	dock_row.add_theme_constant_override("separation", 10)
	_fs_ops_dock.add_child(dock_row)

	# Local commander avatar pill inside fullscreen dock
	_fs_avatar_frame = PanelContainer.new()
	_fs_avatar_frame.name = "FullscreenLocalAvatar"
	_fs_avatar_frame.custom_minimum_size = Vector2(64.0, 88.0)
	var av_vis := PlayerIdentityVisuals.seat_visual(0)
	var av_style := _panel_style(av_vis.get("color", Color("#38bdf8")) as Color, Color("#0a192f", 0.96), 2, 8)
	av_style.content_margin_left = 4.0
	av_style.content_margin_right = 4.0
	av_style.content_margin_top = 4.0
	av_style.content_margin_bottom = 3.0
	_fs_avatar_frame.add_theme_stylebox_override("panel", av_style)
	dock_row.add_child(_fs_avatar_frame)
	var av_col := VBoxContainer.new()
	av_col.alignment = BoxContainer.ALIGNMENT_CENTER
	av_col.add_theme_constant_override("separation", 2)
	_fs_avatar_frame.add_child(av_col)
	var av_tex := TextureRect.new()
	av_tex.name = "FullscreenAvatarPortrait"
	av_tex.custom_minimum_size = Vector2(52.0, 52.0)
	av_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	av_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	av_tex.texture = PlayerIdentityVisuals.local_avatar_texture()
	av_col.add_child(av_tex)
	_fs_avatar_badge_label = Label.new()
	_fs_avatar_badge_label.name = "FullscreenAvatarBadge"
	_fs_avatar_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fs_avatar_badge_label.add_theme_font_size_override("font_size", 11)
	_fs_avatar_badge_label.add_theme_color_override("font_color", Color("#f8e3a3"))
	_fs_avatar_badge_label.text = tr("我", &"player_roster")
	av_col.add_child(_fs_avatar_badge_label)

	# Hand cards scroll strip
	var hand_scroll := ScrollContainer.new()
	hand_scroll.name = "FullscreenHandScroll"
	hand_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hand_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	dock_row.add_child(hand_scroll)
	_fs_hand_rail = HBoxContainer.new()
	_fs_hand_rail.name = "FullscreenHandRail"
	_fs_hand_rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fs_hand_rail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_fs_hand_rail.alignment = BoxContainer.ALIGNMENT_CENTER
	_fs_hand_rail.add_theme_constant_override("separation", 8)
	hand_scroll.add_child(_fs_hand_rail)
	_fs_hand_hint_label = Label.new()
	_fs_hand_hint_label.visible = false
	_fs_hand_hint_label.add_theme_font_size_override("font_size", 12)
	_fs_hand_hint_label.add_theme_color_override("font_color", Color("#94a3b8"))
	_fs_hand_rail.add_child(_fs_hand_hint_label)

	# Right inline Confirm / Cancel control box
	var action_panel := PanelContainer.new()
	action_panel.name = "FullscreenActionBox"
	action_panel.custom_minimum_size = Vector2(300.0, 0.0)
	var act_style := _panel_style(Color("#35506d", 0.85), Color("#0c1b30", 0.94), 1, 8)
	act_style.content_margin_left = 8.0
	act_style.content_margin_right = 8.0
	act_style.content_margin_top = 5.0
	act_style.content_margin_bottom = 5.0
	action_panel.add_theme_stylebox_override("panel", act_style)
	dock_row.add_child(action_panel)
	var act_rows := VBoxContainer.new()
	act_rows.add_theme_constant_override("separation", 3)
	action_panel.add_child(act_rows)
	_fs_action_title = Label.new()
	_fs_action_title.name = "FullscreenActionTitle"
	_fs_action_title.add_theme_font_size_override("font_size", 12)
	_fs_action_title.add_theme_color_override("font_color", Color("#f8e3a3"))
	_fs_action_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	act_rows.add_child(_fs_action_title)
	_fs_action_detail = Label.new()
	_fs_action_detail.name = "FullscreenActionDetail"
	_fs_action_detail.add_theme_font_size_override("font_size", 11)
	_fs_action_detail.add_theme_color_override("font_color", Color("#e2e8f0"))
	_fs_action_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	act_rows.add_child(_fs_action_detail)
	_fs_action_reason = Label.new()
	_fs_action_reason.name = "FullscreenActionReason"
	_fs_action_reason.add_theme_font_size_override("font_size", 10)
	_fs_action_reason.add_theme_color_override("font_color", Color("#93c5fd"))
	_fs_action_reason.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	act_rows.add_child(_fs_action_reason)
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	act_rows.add_child(btn_row)
	_fs_confirm_button = Button.new()
	_fs_confirm_button.name = "FullscreenConfirmButton"
	_fs_confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fs_confirm_button.custom_minimum_size = Vector2(110.0, 28.0)
	_fs_confirm_button.text = tr("确认出牌")
	_fs_confirm_button.disabled = true
	_fs_confirm_button.pressed.connect(_on_fullscreen_confirm_pressed)
	btn_row.add_child(_fs_confirm_button)
	_fs_cancel_button = Button.new()
	_fs_cancel_button.name = "FullscreenCancelButton"
	_fs_cancel_button.custom_minimum_size = Vector2(64.0, 28.0)
	_fs_cancel_button.text = tr("取消")
	_fs_cancel_button.disabled = true
	_fs_cancel_button.pressed.connect(_on_fullscreen_cancel_pressed)
	btn_row.add_child(_fs_cancel_button)
	_fs_lock_button = Button.new()
	_fs_lock_button.name = "FullscreenLockBatchButton"
	_fs_lock_button.custom_minimum_size = Vector2(118.0, 28.0)
	_fs_lock_button.text = tr("锁定并结算")
	_fs_lock_button.tooltip_text = tr("本轮可连续排多张牌，全部排完后点一次锁定并结算。")
	_fs_lock_button.pressed.connect(func() -> void: fullscreen_lock_requested.emit())
	btn_row.add_child(_fs_lock_button)


func _on_fullscreen_confirm_pressed() -> void:
	if _fs_submission_locked or (_fs_confirm_button != null and _fs_confirm_button.disabled):
		return
	_fs_submission_locked = true
	if _fs_confirm_button != null:
		_fs_confirm_button.disabled = true
	fullscreen_confirm_requested.emit()


func _on_fullscreen_cancel_pressed() -> void:
	fullscreen_cancel_requested.emit()


func _refresh_fullscreen_ops_copy() -> void:
	if is_instance_valid(_fs_avatar_badge_label):
		_fs_avatar_badge_label.text = tr("我", &"player_roster")
	if not _fs_last_ops_state.is_empty():
		_fs_hand_signature = ""
		sync_fullscreen_operations(_fs_last_ops_state)


func show_fullscreen_feedback(message: String, positive: bool = false) -> void:
	_ensure_fullscreen_ops_dock()
	if not is_instance_valid(_fs_feedback_panel) or not is_instance_valid(_fs_feedback_label):
		return
	var clean := message.strip_edges()
	if clean.is_empty():
		_fs_feedback_panel.visible = false
		return
	_fs_feedback_token += 1
	var token := _fs_feedback_token
	var accent := Color("#34d399") if positive else Color("#f59e0b")
	var fill := Color("#072219", 0.94) if positive else Color("#24140a", 0.94)
	var fb_style := _panel_style(accent, fill, 2, 8)
	fb_style.content_margin_left = 12.0
	fb_style.content_margin_right = 12.0
	fb_style.content_margin_top = 5.0
	fb_style.content_margin_bottom = 5.0
	_fs_feedback_panel.add_theme_stylebox_override("panel", fb_style)
	_fs_feedback_label.add_theme_color_override("font_color", Color("#d1fae5") if positive else Color("#fef3c7"))
	_fs_feedback_label.text = clean
	_fs_feedback_panel.visible = true
	if is_inside_tree():
		get_tree().create_timer(3.2).timeout.connect(func() -> void:
			if token == _fs_feedback_token and is_instance_valid(_fs_feedback_panel):
				_fs_feedback_panel.visible = false
		)


func dismiss_trade_menus() -> void:
	if is_instance_valid(_fs_account_menu):
		_fs_account_menu.get_popup().hide()
	for button in _goods_buttons:
		button.get_popup().hide()


func _sync_fullscreen_account(account: Dictionary) -> void:
	var rows: Array = account.get("industries", [])
	var cash := str(account.get("cash", ""))
	var popup := _fs_account_menu.get_popup()
	_fs_account_menu.visible = not cash.is_empty() or not rows.is_empty()
	_fs_account_menu.disabled = rows.is_empty()
	var label := tr("资产", &"fullscreen_wallet")
	_fs_account_menu.text = label if cash.is_empty() else "%s · %s" % [label, cash]
	_fs_account_menu.tooltip_text = str(account.get("cash_hint", ""))
	if rows.is_empty():
		popup.hide()
		popup.clear()
		return
	var sale: Dictionary = account.get("latest_sale", {})
	var sale_header := rows.size() + 1
	if popup.item_count != sale_header + (3 if not sale.is_empty() else 0):
		popup.clear()
		popup.add_separator()
		for row: Dictionary in rows:
			popup.add_icon_item(row.icon, row.text)
			popup.set_item_icon_max_width(popup.item_count - 1, 22)
		if not sale.is_empty():
			popup.add_separator()
			popup.add_item("")
			popup.add_item("")
	if not sale.is_empty():
		popup.set_item_text(sale_header, sale.amount)
		popup.set_item_text(sale_header + 1, sale.goods)
		popup.set_item_text(sale_header + 2, sale.route)
	popup.set_item_text(0, tr("可用资产", &"fullscreen_wallet"))
	for index in rows.size():
		var row: Dictionary = rows[index]
		if popup.get_item_text(index + 1) != row.text:
			popup.set_item_text(index + 1, row.text)


func set_fullscreen_clock(caption: String) -> void:
	if not _fs_last_ops_state.is_empty():
		_fs_last_ops_state["timer_text"] = caption
	if is_instance_valid(_fs_timer_label) and _fs_timer_label.text != caption:
		_fs_timer_label.text = caption


func sync_fullscreen_operations(state: Dictionary) -> void:
	_fs_last_ops_state = state.duplicate(true)
	_ensure_fullscreen_ops_dock()
	if not is_instance_valid(_fs_ops_dock):
		return
	_fs_submission_locked = bool(state.get("submission_pending", false))
	set_fullscreen_clock(str(state.get("timer_text", "")))
	_sync_fullscreen_account(state.get("account", {}))
	_fs_meta_label.text = tr("右键拖动旋转 · 滚轮缩放", &"table_region")
	if is_instance_valid(_fs_avatar_frame):
		var seat_idx := int(state.get("local_seat_index", 0))
		var vis := PlayerIdentityVisuals.seat_visual(seat_idx)
		var av_style := _panel_style(vis.get("color", Color("#38bdf8")) as Color, Color("#0a192f", 0.96), 2, 8)
		av_style.content_margin_left = 4.0
		av_style.content_margin_right = 4.0
		av_style.content_margin_top = 4.0
		av_style.content_margin_bottom = 3.0
		_fs_avatar_frame.add_theme_stylebox_override("panel", av_style)
	if is_instance_valid(_fs_action_title):
		_fs_action_title.text = str(state.get("action_title", tr("选择手牌后左键点星球放置")))
	if is_instance_valid(_fs_action_detail):
		_fs_action_detail.text = str(state.get("action_detail", "")).replace("\n", " · ")
	if is_instance_valid(_fs_action_reason):
		_fs_action_reason.text = str(state.get("action_reason", ""))
	if is_instance_valid(_fs_confirm_button):
		_fs_confirm_button.text = str(state.get("confirm_label", tr("确认出牌")))
		_fs_confirm_button.disabled = _fs_submission_locked or not bool(state.get("can_confirm", false))
	if is_instance_valid(_fs_cancel_button):
		_fs_cancel_button.text = tr("取消")
		_fs_cancel_button.disabled = _fs_submission_locked or not bool(state.get("can_cancel", false))
	if is_instance_valid(_fs_lock_button):
		var fs_lock_label := str(state.get("lock_label", tr("锁定并结算")))
		var fs_can_lock := bool(state.get("can_lock", false))
		var fs_queued_n := int(state.get("own_queued_count", 0))
		_fs_lock_button.text = fs_lock_label
		_fs_lock_button.disabled = not fs_can_lock
		var lstyle := _panel_style(Color("#f8d77a", 0.96) if (fs_can_lock and fs_queued_n > 0) else Color("#3b5575", 0.80), Color("#3b2a0c", 0.94) if (fs_can_lock and fs_queued_n > 0) else Color("#0e1d33", 0.92), 2 if (fs_can_lock and fs_queued_n > 0) else 1, 6)
		_fs_lock_button.add_theme_stylebox_override("normal", lstyle)
		_fs_lock_button.add_theme_color_override("font_color", Color("#fef3c7") if (fs_can_lock and fs_queued_n > 0) else Color("#cbd5e1"))
	var cards: Array = state.get("hand_cards", []) if state.get("hand_cards", []) is Array else []
	var selected_id := str(state.get("selected_card_id", ""))
	var next_sig := var_to_str([selected_id, cards])
	if next_sig == _fs_hand_signature:
		return
	_fs_hand_signature = next_sig
	var faces := {}
	for child in _fs_hand_rail.get_children():
		if child is V075InteractiveCardFace:
			faces[child.get_meta("fullscreen_card_instance_id")] = child
	var order := 0
	for entry_value in cards:
		if not entry_value is Dictionary:
			continue
		var entry := entry_value as Dictionary
		var card_payload: Dictionary = entry.get("payload", {})
		var face_data: Dictionary = entry.get("face_data", {})
		var instance_id := str(card_payload.get("instance_id", ""))
		if instance_id.is_empty():
			continue
		var card := faces.get(instance_id) as V075InteractiveCardFace
		var disabled := bool(face_data.get("disabled", false))
		if card == null:
			card = FullscreenCardFaceScene.instantiate() as V075InteractiveCardFace
			card.name = "FullscreenHandCard_%s" % instance_id.replace(".", "_")
			card.set_meta("fullscreen_card_instance_id", instance_id)
			card.custom_minimum_size = Vector2(72, 90)
			card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			card.activated.connect(fullscreen_hand_card_selected.emit)
			card.drag_started.connect(fullscreen_hand_card_drag_started.emit)
			var face := card.get_node("%CardFace") as SpaceSyndicateCardFace
			face.custom_minimum_size = Vector2.ZERO
			face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			face.set_image_first_mode(true)
			_fs_hand_rail.add_child(card)
			face.card_clicked.connect(_show_fullscreen_card_block.bind(card))
		card.configure(card_payload, face_data, not disabled)
		card.set_selected(not selected_id.is_empty() and selected_id == instance_id)
		var hit := card.get_node("%CardFace") as Control
		hit.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN if disabled else Control.CURSOR_POINTING_HAND
		_fs_hand_rail.move_child(card, order + 1)
		order += 1
		faces.erase(instance_id)
	for obsolete: Control in faces.values():
		_fs_hand_rail.remove_child(obsolete)
		obsolete.queue_free()
	_fs_hand_hint_label.visible = order == 0
	if order == 0:
		_fs_hand_hint_label.text = tr("当前无可用手牌")


func _show_fullscreen_card_block(_data: Dictionary, card: V075InteractiveCardFace) -> void:
	if card.is_play_disabled():
		var reason := str(card.presentation_data().get("disabled_reason", tr("当前无法使用这张牌")))
		show_fullscreen_feedback(reason, false)


func fullscreen_operations_debug_snapshot() -> Dictionary:
	var hand_count := 0
	if is_instance_valid(_fs_hand_rail):
		for child in _fs_hand_rail.get_children():
			if child != _fs_hand_hint_label:
				hand_count += 1
	return {
		"fullscreen_open": is_fullscreen_open(),
		"rmb_drag_count": _rmb_drag_count,
		"rmb_drag_motion_count": _rmb_drag_motion_count,
		"rmb_dragging": _rmb_dragging_view != null,
		"fullscreen_hand_count": hand_count,
		"selected_card_id": str(_fs_last_ops_state.get("selected_card_id", "")),
		"confirm_disabled": _fs_confirm_button.disabled if is_instance_valid(_fs_confirm_button) else true,
		"cancel_disabled": _fs_cancel_button.disabled if is_instance_valid(_fs_cancel_button) else true,
		"feedback_visible": _fs_feedback_panel.visible if is_instance_valid(_fs_feedback_panel) else false,
		"feedback_text": _fs_feedback_label.text if is_instance_valid(_fs_feedback_label) else "",
	}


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
