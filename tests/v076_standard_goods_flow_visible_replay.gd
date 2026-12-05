extends "res://tests/v076_standard_cross_region_trade_a2_test.gd"

const MAIN := preload("res://scenes/main.tscn")
var table: Node

func _run() -> void:
	var profile := ProjectSettings.globalize_path("user://").replace("\\", "/").to_lower()
	var app_data := OS.get_environment("APPDATA").replace("\\", "/").to_lower().trim_suffix("/")
	if not app_data.ends_with("/appdata-roaming") or not app_data.get_base_dir().get_file().begins_with("goods-map-qa-") or not profile.begins_with(app_data + "/"):
		printerr("Visible trade replay requires a disposable goods-map-qa profile.")
		quit(1)
		return
	var qa_args := OS.get_cmdline_user_args()
	if qa_args.has("--filter-indicator-1280"):
		root.size = Vector2i(1280, 800)
		root.content_scale_size = Vector2i(1280, 800)
	if qa_args.has("--goods-filter-zh"):
		var language_file := "user://presentation_language.cfg"
		if FileAccess.file_exists(language_file):
			printerr("Use a fresh goods-map-qa profile for the Chinese check.")
			quit(1)
			return
		var config := ConfigFile.new()
		config.set_value("presentation", "language", "zh-Hans")
		if config.save(language_file) != OK:
			quit(1)
			return
	table = MAIN.instantiate()
	root.add_child(table)
	for frame in 3:
		await process_frame
	var flow := table.get_node("%V075RuntimeComposition")
	flow.set_process(false)
	await _test_four_seat_seed_900626427_natural_08_to_11_trade(flow, _inspect_live_sale)
	print("GOODS_MAP_LIVE_SALE|", JSON.stringify({"checks":_checks,"failures":_failures}))
	table.queue_free()
	await process_frame
	quit(0 if _failures.is_empty() else 1)

func _inspect_live_sale(public_row: Dictionary) -> void:
	_expect(not public_row.is_empty() and public_row.from_region_id == "region.007" and public_row.to_region_id == "region.010", "one real directed public sale")
	if public_row.is_empty():
		return
	var board := table.get_node("%V075GameScreen").get("_planet_board") as SpaceSyndicatePlanetBoard
	var small := board.get_embedded_map_view() as SpaceSyndicatePlanetMapView
	var large := board.fullscreen_map_view as SpaceSyndicatePlanetMapView
	var menu := board.get_node("%GoodsFlowMenu") as MenuButton
	var popup := menu.get_popup()
	table.get_node("%CommercialMenuLifecycleApplicationFlowController").close_to_table()
	var selected := -1
	for i in range(2, popup.item_count):
		if popup.get_item_metadata(i) == "commodity.dream_fragrance.rank_1":
			selected = i
	_expect(selected >= 2 and menu.is_visible_in_tree(), "standard table shows the per-product control")
	if selected < 2:
		return
	popup.index_pressed.emit(selected)
	for frame in 4:
		await process_frame
	for view: SpaceSyndicatePlanetMapView in [small, large]:
		var matched := false
		for marker: Dictionary in view.trade_route_markers:
			if marker.flow_event_id == public_row.flow_event_id:
				matched = marker.product == public_row.commodity_id and marker.from_region_id == public_row.from_region_id and marker.to_region_id == public_row.to_region_id and marker.delivered_units_band == public_row.delivered_units_band
		_expect(matched, "production map received the exact public sale " + str(view.name))
	if not _failures.is_empty():
		print("GOODS_MAP_LIVE_STATE|", JSON.stringify({"small":small.optional_route_presentation_snapshot(),"large":large.optional_route_presentation_snapshot(),"region_count":small.districts.size()}))
		return
	var heading := menu.text
	var expanded_menu := board.get_node("%FullscreenGoodsFlowMenu") as MenuButton
	var expanded_heading := expanded_menu.text
	var catalog := preload("res://resources/presentation/alpha01_card_illustration_catalog.tres")
	var dedicated_icon := catalog.texture_for_key(&"icon.commodity.dream_fragrance")
	var card_art := catalog.texture_for_key(catalog.presentation_key_for_card("commodity.dream_fragrance.rank_1"))
	var button_art := popup.get_item_icon(selected)
	_expect(dedicated_icon != null and dedicated_icon.resource_path == "res://assets/art/ui/goods/dream_fragrance.svg" and card_art != null and card_art != dedicated_icon,
		"dedicated Dream Fragrance icon is distinct from preserved original card art")
	_expect(button_art != null and button_art == dedicated_icon and menu.icon == button_art and expanded_menu.icon == button_art and expanded_menu.get_popup().get_item_icon(selected) == button_art and heading.ends_with("▾")
		and not menu.expand_icon and not expanded_menu.expand_icon
		and menu.get_theme_constant("icon_max_width") == 18 and expanded_menu.get_theme_constant("icon_max_width") == 18,
		"both dropdown buttons retain the exact selected dedicated 18px icon and disclosure cue")
	_expect(heading.contains("08 → 11") and expanded_heading == heading, "selected product names the real route before opening details")
	var caption_rect := menu.get_global_rect()
	var next_control := (board.get_node("%ResetOverviewButton") as Button).get_global_rect()
	_expect(root.get_visible_rect().encloses(caption_rect) and not caption_rect.intersects(next_control),
		"selected route caption fits on the table without covering Overview")
	small.focus_district(7)
	for frame in 42:
		await process_frame
	var filter_name := popup.get_item_text(selected)
	_expect(not filter_name.is_empty() and heading.contains(filter_name)
		and expanded_menu.get_popup().get_item_text(selected) == filter_name,
		"the two map controls retain the readable name beside the selected catalog art")
	_check_icon_only_sale_marker(small, button_art, filter_name)
	await _capture("goods-flow-board")
	board.open_fullscreen_map()
	for frame in 4:
		await process_frame
	_check_icon_only_sale_marker(large, button_art, filter_name)
	await _capture("goods-flow-expanded")
	var fullscreen_menu := board.get_node("%FullscreenGoodsFlowMenu") as MenuButton
	fullscreen_menu.show_popup()
	var expanded_popup := fullscreen_menu.get_popup()
	_expect(expanded_popup.item_count >= 15 and expanded_popup.is_item_separator(14), "selected product exposes its public route detail")
	await _capture("goods-flow-detail")
	expanded_popup.hide()
	board.close_fullscreen_map()
	popup.index_pressed.emit(1)
	_expect(menu.icon == null and expanded_menu.icon == null and menu.text.ends_with("▾"),
		"all goods keeps the filter entry without a stale single-good icon")
	popup.index_pressed.emit(0)
	_expect(menu.icon == null and expanded_menu.icon == null and menu.text.ends_with("▾"),
		"hidden flow keeps the filter entry without a stale single-good icon")
	_expect(small.trade_route_markers.is_empty() and large.trade_route_markers.is_empty(), "hiding removes the actual flow from both maps")
	print("GOODS_MAP_PUBLIC_ROW|", JSON.stringify({"id":public_row.flow_event_id,"product":public_row.commodity_id,"from":public_row.from_region_id,"to":public_row.to_region_id,"band":public_row.delivered_units_band}))

func _check_icon_only_sale_marker(view: SpaceSyndicatePlanetMapView, art: Texture2D, product_name: String) -> void:
	for marker: SpaceSyndicatePlanetRouteMarker in view.get("_sceneized_route_marker_nodes"):
		if not marker.is_visible_in_tree() or art == null or marker.product_icon.texture != art:
			continue
		var compact := bool(marker.debug_snapshot().get("compact", false))
		_expect(marker.product_icon.is_visible_in_tree() and marker.product_icon.custom_minimum_size == Vector2.ONE * 18 and not marker.product_label.is_visible_in_tree()
			and marker.tooltip_text.contains(product_name) and marker.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"single visible settlement shows its 18px dedicated icon without a redundant map name: " + str(view.name))
		_expect((compact and marker.size.x <= 30.0 and marker.size.y >= 26.0)
			or (not compact and marker.status_label.is_visible_in_tree() and marker.length_label.is_visible_in_tree()),
			"compact capsule shrinks without removing local route-state details: " + str(view.name))
		return
	_expect(false, "no visible marker showed the selected catalog artwork: " + str(view.name))


func _capture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	_expect(frame != null and not frame.is_empty() and frame.save_png("user://" + label + ".png") == OK, "rendered " + label)
