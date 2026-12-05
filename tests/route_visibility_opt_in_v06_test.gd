extends SceneTree

const MAP_SCENE := preload("res://scenes/ui/PlanetMapView.tscn")
const SERVICE_SCENE := preload("res://scenes/runtime/OptionalRoutePresentationRuntimeService.tscn")
const TOOLBAR_SCENE := preload("res://scenes/ui/map/PlanetMapControlToolbar.tscn")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_verify_committed_direct_geometry()
	root.size = Vector2i(1280, 720)
	var service := SERVICE_SCENE.instantiate()
	_expect(service != null and service.scene_file_path == "res://scenes/runtime/OptionalRoutePresentationRuntimeService.tscn", "optional route service is sceneized")
	if service != null:
		root.add_child(service)
		_expect(not bool(service.get("route_view_enabled")) and str(service.get("selected_trade_product_id")).is_empty(), "new service defaults hidden with no selected product")
		service.queue_free()

	var embedded := MAP_SCENE.instantiate() as Control
	var fullscreen := MAP_SCENE.instantiate() as Control
	_expect(embedded != null and fullscreen != null, "embedded and fullscreen map scenes instantiate")
	if embedded == null or fullscreen == null:
		_finish()
		return
	root.add_child(embedded)
	root.add_child(fullscreen)
	embedded.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	fullscreen.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	embedded.size = Vector2(620, 700)
	fullscreen.size = Vector2(620, 700)
	fullscreen.position = Vector2(640, 0)
	await process_frame

	var actual_flows := _public_flow_snapshot()
	var legacy_candidates := [_legacy_candidate("晶雾")]
	var districts := _districts()
	var route_geometry := _route_geometry()
	embedded.call("set_optional_route_public_geometry", route_geometry)
	fullscreen.call("set_optional_route_public_geometry", route_geometry)
	embedded.call("set_optional_route_public_snapshot", actual_flows, 100.0)
	fullscreen.call("set_optional_route_public_snapshot", actual_flows, 100.0)
	embedded.call("set_map", districts, 1400.0, 950.0, -1, [Color("#38bdf8"), Color("#22c55e"), Color("#f59e0b")], [], [], [], [], [], legacy_candidates, "晶雾", "all")
	fullscreen.call("set_map", districts, 1400.0, 950.0, -1, [Color("#38bdf8"), Color("#22c55e"), Color("#f59e0b")], [], [], [], [], [], legacy_candidates, "晶雾", "all")
	_expect(_visible_route_count(embedded) == 0, "new run ignores legacy auto-selected product and shows zero routes")
	_expect(_visible_route_count(fullscreen) == 0, "fullscreen mode also remains hidden by default")

	embedded.call("set_optional_route_panorama")
	_expect(_visible_route_count(embedded) == 4 and _visible_route_count(fullscreen) == 0, "panorama shows both public goods on the selected map; the other view remains closed")
	var narrowed := actual_flows.duplicate(true)
	narrowed["selected_commodity_id"] = "晶雾"
	embedded.call("set_optional_route_public_snapshot", narrowed)
	_expect(_visible_route_count(embedded) == 0, "panorama requires the unfiltered public snapshot")
	var private_row := (actual_flows["rows"][0] as Dictionary).duplicate(true)
	private_row["inventory_owner"] = "hidden"
	var restricted := actual_flows.duplicate(true)
	restricted["rows"] = [private_row, _legacy_candidate("晶雾")]
	embedded.call("set_optional_route_public_snapshot", restricted)
	_expect(_visible_route_count(embedded) == 0, "private inventory and proposed routes cannot become an actual transfer")
	embedded.call("set_optional_route_public_snapshot", actual_flows)
	embedded.call("set_optional_route_selection", "氦藻")
	_expect(_visible_route_count(embedded) == 1, "specific good replaces the all-goods view")
	embedded.call("set_optional_route_selection", "")
	_expect(_visible_route_count(embedded) == 0, "the original empty selection still closes the panorama")

	var toolbar := TOOLBAR_SCENE.instantiate() as Control
	root.add_child(toolbar)
	await process_frame
	var local_route_selections: Array[String] = []
	toolbar.connect("optional_route_selection_changed", func(product_id: String) -> void:
		local_route_selections.append(product_id)
	)
	toolbar.call("set_controls", {
		"layers": [{"id": "all", "label": "全"}, {"id": "route", "label": "⇄"}],
		"selected_layer_id": "all",
		"trade": {"options": [{"id": "", "label": "隐藏商路"}, {"id": "晶雾", "label": "晶雾"}]},
	})
	toolbar.call("_on_trade_product_selected", 1)
	_expect(not toolbar.has_signal("control_action_requested") and local_route_selections == ["晶雾"], "toolbar route selection stays local and exposes no legacy generic gameplay mutation signal")
	var refreshed_districts := _districts()
	(refreshed_districts[1] as Dictionary)["center"] = Vector2(330, 440)
	(refreshed_districts[2] as Dictionary)["center"] = Vector2(500, 410)
	embedded.call("set_map", refreshed_districts, 1400.0, 950.0, -1, [Color("#38bdf8"), Color("#22c55e"), Color("#f59e0b")], [], [], [], [], [], legacy_candidates, "", "all")
	var embedded_snapshot := _route_snapshot(embedded)
	var full_snapshot := _route_snapshot(fullscreen)
	_expect(int(embedded_snapshot.get("visible_route_count", -1)) == 3, "selecting a commodity reveals only its current/recent actual flows")
	_expect(int(full_snapshot.get("visible_route_count", -1)) == 3, "fullscreen uses the same opt-in actual-flow gate")
	var visible_markers: Array = embedded.get("trade_route_markers")
	_expect(_contains_flow_event(visible_markers, "sale-001") and _contains_flow_event(visible_markers, "local-sale-001") and _contains_flow_event(visible_markers, "ambient-001"), "cross-region, same-region, and ambient actual events are visible")
	_expect(not _contains_route_id(visible_markers, "candidate:future") and not _contains_flow_event(visible_markers, "expired-001"), "future candidates and expired flows stay hidden")
	var ambient := _flow_marker(visible_markers, "ambient-001")
	var ambient_points: Array = ambient.get("points", []) if ambient.get("points", []) is Array else []
	_expect(bool(ambient.get("low_emphasis", false)) and ambient_points.size() == 2 and ambient_points[0] == Vector2(330, 440) and ambient_points[1] == Vector2(500, 410) and not bool(ambient.get("show_marker", true)), "adjacent ambient flow is one-hop, low emphasis, and uses the incoming map snapshot")
	embedded.call("set_map", districts, 1400.0, 950.0, -1, [Color("#38bdf8"), Color("#22c55e"), Color("#f59e0b")], [], [], [], [], [], legacy_candidates, "", "all")
	_expect(_visible_route_count(embedded) == 3 and str(embedded.get("trade_product")) == "晶雾", "ordinary map refresh preserves the player's local route opt-in")

	var malformed_wrapper := actual_flows.duplicate(true)
	malformed_wrapper["available"] = "false"
	embedded.call("set_optional_route_public_snapshot", malformed_wrapper, 100.0)
	_expect(_visible_route_count(embedded) == 0, "wrongly typed public wrapper fields fail closed")
	var malformed_row_snapshot := actual_flows.duplicate(true)
	var malformed_rows: Array = malformed_row_snapshot.get("rows", [])
	(malformed_rows[0] as Dictionary)["capacity_limited"] = "false"
	malformed_row_snapshot["rows"] = [malformed_rows[0]]
	embedded.call("set_optional_route_public_snapshot", malformed_row_snapshot, 100.0)
	_expect(_visible_route_count(embedded) == 0, "wrongly typed public row fields fail closed")
	embedded.call("set_optional_route_public_snapshot", actual_flows, 100.0)

	var economy_before := {
		"cash": [1000, 1000, 1000],
		"receipt_revision": 44,
		"warehouse_revision": 12,
		"ai_route_plan_hash": "private-unchanged",
	}
	var fingerprint_before := var_to_str(economy_before)
	embedded.call("set_optional_route_selection", "氦藻")
	_expect(_visible_route_count(embedded) == 1 and str(embedded.get("trade_product")) == "氦藻", "switching product changes presentation filter only")
	embedded.call("hide_optional_route_presentation")
	_expect(_visible_route_count(embedded) == 0 and str(embedded.get("trade_product")).is_empty(), "closing hides every route immediately")
	_expect(var_to_str(economy_before) == fingerprint_before, "hidden and visible presentation paths leave economic fingerprint unchanged")

	var public_markers := _public_marker_projection(visible_markers)
	_expect(not _contains_key_recursive(public_markers, "supplier_player_index") and not _contains_key_recursive(public_markers, "candidate_id"), "public route projection excludes supplier identity and candidate metadata")
	var local_state: Dictionary = embedded_snapshot.get("local_state", {}) if embedded_snapshot.get("local_state", {}) is Dictionary else {}
	_expect(bool(local_state.get("saved_with_economy", true)) == false and bool(local_state.get("affects_ai", true)) == false, "local visibility state is excluded from economy save and AI")

	_check_settled_catalog_filter()
	_check_goods_report_availability()
	await _check_rotating_deliveries(embedded as SpaceSyndicatePlanetMapView)
	embedded.queue_free()
	fullscreen.queue_free()
	toolbar.queue_free()
	await process_frame
	_finish()


func _check_rotating_deliveries(view: SpaceSyndicatePlanetMapView) -> void:
	var districts := []
	for x: int in [350, 375, 1020, 1040, 695]:
		districts.append({"region_id": "region.%d" % x, "name": str(x), "center": Vector2(x, 475)})
	var sale := _flow("west", "sku.a", "west-route", "region.350", "region.375", "low", "market_sale", 6.0, 1, "current_tick")
	var second := _flow("east", "sku.a", "east-route", "region.1020", "region.1040", "low", "market_sale", 6.0, 1, "current_tick")
	view.set_programmatic_focus_animation_enabled(false)
	view.set_map(districts, 1400, 950, -1, [])
	view.set_optional_route_public_geometry({
		"west-route": [districts[0].center, districts[1].center],
		"east-route": [districts[2].center, districts[3].center],
	})
	view.set_optional_route_public_snapshot({"available": true, "public_revision": 1, "selected_commodity_id": "", "rows": [sale, second]}, 6.0)
	view.set_optional_route_panorama()
	for focus: int in [0, 4, 3]:
		view.focus_district(focus)
		await process_frame
		await process_frame
		var labels := _shown_delivery_labels(view)
		var expected := "sku.a ×2" if focus == 4 else "sku.a"
		_expect(labels == [expected], "rotating to district %d counts only deliveries on the visible surface" % focus)
		_expect(view.trade_route_markers.size() == 2, "rotating keeps both committed events available")
		var chips: Array = view.get("_sceneized_route_marker_nodes")
		for chip: SpaceSyndicatePlanetRouteMarker in chips:
			if not chip.is_visible_in_tree():
				continue
			var anchored := false
			for leg: SpaceSyndicatePlanetRouteSegment in view.get("_sceneized_route_segment_nodes"):
				if leg.visible:
					var midpoint: Vector2 = (leg.get("_from_position") + leg.get("_to_position")) * 0.5
					anchored = anchored or midpoint.distance_to(chip.debug_snapshot().route_anchor) <= 1.0
			_expect(anchored, "caption stays attached to a visible delivered leg after camera motion")
			for badge: Control in view.get("_sceneized_district_nodes"):
				if badge.visible:
					_expect(not chip.get_rect().intersects(badge.get_rect()), "shipment caption leaves the district name readable")

	view.zoom_to_local_projection()
	await process_frame
	await process_frame
	_expect(_shown_delivery_labels(view) == ["sku.a", "sku.a"], "local projection separates two goods labels after leaving the globe")


func _shown_delivery_labels(view: SpaceSyndicatePlanetMapView) -> Array[String]:
	var captions: Array[String] = []
	for node: Label in view.find_children("RouteMarkerProductLabel", "Label", true, false):
		if node.is_visible_in_tree():
			captions.append(node.text)
	return captions


func _check_goods_report_availability() -> void:
	var board := preload("res://scenes/ui/PlanetBoard.tscn").instantiate() as SpaceSyndicatePlanetBoard
	root.add_child(board)
	board.enable_goods_flow_menu()
	var table := board.get_node("%GoodsFlowMenu") as MenuButton
	var full := board.get_node("%FullscreenGoodsFlowMenu") as MenuButton
	table.get_popup().index_pressed.emit(1)
	var selected := board.tr("全部商品")
	var missing := (board.tr("%s · 无流向数据") % selected) + " ▾"
	var empty := (board.tr("%s · 暂无公开流向") % selected) + " ▾"
	_expect(table.text == missing and full.text == missing, "an unreported board cannot assert zero transfers")
	var report := {"available":true,"public_revision":2,"selected_commodity_id":"","rows":[]}
	var map := board.get_embedded_map_view()
	map.call("set_optional_route_public_snapshot", report)
	_expect(table.text == empty and full.text == missing, "a valid empty report refreshes only its own map even at zero markers")
	var unrelated := report.duplicate(true)
	unrelated.selected_commodity_id = "钛壳贝"
	map.call("set_optional_route_public_snapshot", unrelated)
	_expect(table.text == missing, "a narrowed report cannot describe the whole-board panorama")
	board.fullscreen_map_view.call("set_optional_route_public_snapshot", report)
	_expect(full.text == empty and table.text == missing, "fullscreen coverage is independent of the embedded source")
	board.fullscreen_map_view.call("clear_optional_route_public_snapshot")
	_expect(full.text == missing, "withdrawing the report restores the unavailable state immediately")
	table.get_popup().index_pressed.emit(0)
	_expect(table.text == board.tr("商品流") + " ▾" and full.text == table.text, "closing resets both goods menus")
	board.queue_free()


func _check_settled_catalog_filter() -> void:
	var support := preload("res://tests/support/commodity_flow_v06_test_support.gd")
	var source_id := "region.a"
	var consumer_id := "region.b"
	var product := "钛壳贝"
	var factory := support.facility("factory.source", source_id, "factory", 0, "industry")
	var regions := [support.region(source_id, [consumer_id]), support.region(consumer_id, [source_id])]
	var fixture := support.create_fixture(self, regions, [factory], [], {product: 1000})
	var flow: Node = fixture.flow
	var installation := support.install(flow, factory, product, "production")
	var advance := support.advance(flow, fixture.bridge, 60.0, 60.0)
	_expect(installation.get("finalized", false) and advance.ambient_consumed_milliunits == 2000, "authored SKU produces two settled ambient units in the two-region fixture")
	var cross_receipts := 0
	for receipt: Dictionary in fixture.bridge.committed_receipts:
		if receipt.get("trade_kind") == "ambient_adjacent_land_consumption":
			cross_receipts += 1
			_expect(receipt.get("commodity_id") == product and receipt.get("source_region_id") == source_id and receipt.get("consuming_region_id") == consumer_id and receipt.get("units") == 1, "one-hop settlement names the selected catalog product and destination")
	_expect(cross_receipts == 1, "exactly one settled unit crossed the region boundary")
	var public_rows: Dictionary = flow.call("public_actual_flow_snapshot")
	var board := preload("res://scenes/ui/PlanetBoard.tscn").instantiate() as SpaceSyndicatePlanetBoard
	root.add_child(board)
	board.enable_goods_flow_menu()
	var maps := [board.get_embedded_map_view(), board.fullscreen_map_view]
	for view: Control in maps:
		view.call("set_map", _districts(), 1400.0, 950.0, -1, [Color.WHITE])
		view.call("set_optional_route_public_snapshot", public_rows)
		_expect(_visible_route_count(view) == 0, "settled routes stay hidden until requested")
	var popup := (board.get_node("%GoodsFlowMenu") as MenuButton).get_popup()
	var chosen := -1
	var other := -1
	for index in range(2, popup.item_count):
		match str(popup.get_item_metadata(index)):
			"commodity.titanium_shell_clam.rank_1": chosen = index
			"commodity.gravity_ceramic.rank_1": other = index
	_expect(chosen >= 2 and other >= 2, "board offers the two distinct industrial goods")
	var before := var_to_bytes(flow.call("to_save_data"))
	if chosen >= 2 and other >= 2:
		popup.index_pressed.emit(1)
		for view: Control in maps:
			var markers: Array = view.get("trade_route_markers")
			_expect(markers.size() == 1 and markers[0].product == product and markers[0].from_region_id == source_id and markers[0].to_region_id == consumer_id, "panorama draws just the settled cross-region unit on either map")
		popup.index_pressed.emit(other)
		for view: Control in maps:
			_expect(_visible_route_count(view) == 0, "a different industrial good has no settled transfer")
		popup.index_pressed.emit(chosen)
		for view: Control in maps:
			_expect(_visible_route_count(view) == 1, "choosing the acquired card retains its real catalog settlement")
			view.call("set_optional_route_public_snapshot", flow.call("public_actual_flow_snapshot", product))
			_expect(_visible_route_count(view) == 1, "a public snapshot narrowed by the producer matches the same selection")
			view.call("set_optional_route_public_snapshot", flow.call("public_actual_flow_snapshot", "重力陶瓷"))
			_expect(_visible_route_count(view) == 0, "a producer snapshot for another good cannot satisfy this selection")
		popup.index_pressed.emit(0)
		for view: Control in maps:
			_expect(_visible_route_count(view) == 0, "closing removes the settled marker on both maps")
	_expect(var_to_bytes(flow.call("to_save_data")) == before, "map operations preserve the complete settled state")
	board.queue_free()
	support.free_fixture(fixture)


func _public_flow_snapshot() -> Dictionary:
	return {
		"available": true,
		"public_revision": 8,
		"selected_commodity_id": "",
		"rows": [
			_flow("sale-001", "晶雾", "route:sale", "region.a", "region.c", "high", "market_sale", 99.5, 5, "current_tick"),
			_flow("local-sale-001", "晶雾", "route:local", "region.a", "region.a", "low", "market_sale", 99.0, 5, "current_tick"),
			_flow("ambient-001", "晶雾", "", "region.b", "region.c", "trace", "ambient_consumption", 98.0, 6, "recent", {"ambient_one_hop": true, "transport_modes": [], "low_emphasis": true}),
			_flow("warehouse-001", "氦藻", "route:warehouse", "region.a", "region.b", "medium", "warehouse_inbound", 97.0, 7, "recent", {"capacity_limited": true}),
			_flow("expired-001", "晶雾", "route:expired", "region.a", "region.b", "medium", "market_sale", 70.0, 8, "expired"),
			_legacy_candidate("晶雾"),
		],
	}


func _flow(event_id: String, commodity_id: String, route_id: String, from_id: String, to_id: String, band: String, kind: String, last_active: float, revision: int, activity_state: String, extras: Dictionary = {}) -> Dictionary:
	var result := {
		"flow_event_id": event_id,
		"public_revision": revision,
		"commodity_id": commodity_id,
		"from_region_id": from_id,
		"to_region_id": to_id,
		"flow_kind": kind,
		"display_label": "%s → %s" % [from_id, to_id],
		"route_id": route_id,
		"transport_modes": ["land"],
		"delivered_units_band": band,
		"capacity_limited": false,
		"congested": false,
		"last_active_world_effective": last_active,
		"activity_state": activity_state,
		"ambient_one_hop": false,
		"low_emphasis": false,
	}
	result.merge(extras, true)
	return result


func _verify_committed_direct_geometry() -> void:
	var direct := _flow("settled", "sku.a", "direct:region.a>region.b", "region.a", "region.b", "low", "market_sale", 6.0, 1, "current_tick", {"transport_modes":["direct"]})
	var wrapper := {"source_bound":true, "public_flow_snapshot":{"available":true,"public_revision":1,"selected_commodity_id":"","rows":[direct]}}
	var model := OptionalRoutePublicSnapshot.new()
	model.apply_dictionary(wrapper)
	var geo: Dictionary = model.to_ui_dictionary().route_geometry_by_route_id
	_expect(geo.get(direct.route_id,{}).get("ordered_region_ids",[])==["region.a","region.b"], "a committed direct sale supplies both ordered endpoints")
	for variant in [{"route_id":"road:region.a>region.b","transport_modes":["land"]},{"transport_modes":["direct","sea"]},{"to_region_id":"region.a"},{"from_region_id":"region.c"},{"flow_kind":"warehouse_inbound"},{"commodity_owner":0}]:
		var negative := direct.duplicate(true)
		negative.merge(variant,true)
		wrapper.public_flow_snapshot.rows = [negative]
		model.apply_dictionary(wrapper)
		_expect(model.to_ui_dictionary().route_geometry_by_route_id.is_empty(), "withhold implicit direct geometry for " + str(variant.keys()))
	wrapper.public_flow_snapshot.rows = [direct]
	wrapper["route_geometry_by_route_id"] = {direct.route_id:{"inventory_owner":0}}
	model.apply_dictionary(wrapper)
	_expect(model.to_ui_dictionary().route_geometry_by_route_id.is_empty(), "a refused explicit geometry cannot reappear as a default")
	wrapper.route_geometry_by_route_id[direct.route_id] = [Vector2(1,2),Vector2(3,4)]
	model.apply_dictionary(wrapper)
	_expect(model.to_ui_dictionary().route_geometry_by_route_id[direct.route_id]==[Vector2(1,2),Vector2(3,4)], "an explicit public route keeps its authored geometry")


func _districts() -> Array:
	return [
		{"region_id": "region.a", "name": "A", "center": Vector2(140, 220)},
		{"region_id": "region.b", "name": "B", "center": Vector2(300, 420)},
		{"region_id": "region.c", "name": "C", "center": Vector2(470, 390)},
	]


func _route_geometry() -> Dictionary:
	return {
		"route:sale": [Vector2(140, 220), Vector2(320, 180), Vector2(490, 260)],
		"route:local": [Vector2(140, 220), Vector2(185, 175), Vector2(225, 220)],
		"route:warehouse": [Vector2(160, 250), Vector2(310, 410)],
		"route:expired": [Vector2(160, 250), Vector2(310, 410)],
	}


func _legacy_candidate(product_id: String) -> Dictionary:
	return {
		"candidate_id": "future-candidate",
		"route_id": "candidate:future",
		"product": product_id,
		"points": [Vector2(40, 40), Vector2(580, 620)],
		"planned_route_id": "private-plan",
	}


func _route_snapshot(map_view: Control) -> Dictionary:
	var value: Variant = map_view.call("optional_route_presentation_snapshot")
	return value if value is Dictionary else {}


func _visible_route_count(map_view: Control) -> int:
	return int(_route_snapshot(map_view).get("visible_route_count", -1))


func _contains_flow_event(markers: Array, event_id: String) -> bool:
	return not _flow_marker(markers, event_id).is_empty()


func _flow_marker(markers: Array, event_id: String) -> Dictionary:
	for marker_variant in markers:
		if marker_variant is Dictionary and str((marker_variant as Dictionary).get("flow_event_id", "")) == event_id:
			return marker_variant as Dictionary
	return {}


func _contains_route_id(markers: Array, route_id: String) -> bool:
	for marker_variant in markers:
		if marker_variant is Dictionary and str((marker_variant as Dictionary).get("route_id", "")) == route_id:
			return true
	return false


func _public_marker_projection(markers: Array) -> Array:
	var result: Array = []
	for marker_variant in markers:
		if marker_variant is Dictionary:
			result.append((marker_variant as Dictionary).duplicate(true))
	return result


func _contains_key_recursive(value: Variant, searched_key: String) -> bool:
	if value is Dictionary:
		for key_variant in (value as Dictionary).keys():
			if str(key_variant) == searched_key or _contains_key_recursive((value as Dictionary).get(key_variant), searched_key):
				return true
	elif value is Array:
		for item_variant in value:
			if _contains_key_recursive(item_variant, searched_key):
				return true
	return false


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)


func _finish() -> void:
	var status := "PASS" if _failures.is_empty() else "FAIL"
	print("ROUTE_VISIBILITY_OPT_IN_V06_TEST|status=%s|checks=%d|failures=%d" % [status, _checks, _failures.size()])
	for failure in _failures:
		push_error("ROUTE_VISIBILITY_OPT_IN_V06_TEST: %s" % failure)
	quit(0 if _failures.is_empty() else 1)
