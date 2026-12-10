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
	if qa_args.has("--inspect-install-order"):
		await _check_install_order(flow)
		print("INSTALL_ORDER_UI|status=%s|checks=%d|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks, str(_failures)])
	else:
		await _test_four_seat_seed_900626427_natural_08_to_11_trade(flow, _inspect_live_sale)
		if _failures.is_empty() and qa_args.has("--repeated-district-deliveries"):
			await _inspect_repeated_deliveries(flow)
		print("GOODS_MAP_LIVE_SALE|", JSON.stringify({"checks":_checks,"failures":_failures}))
	table.queue_free()
	await process_frame
	quit(0 if _failures.is_empty() else 1)

func _start_four_seat_trade(composition: Node) -> Dictionary:
	var screen := table.get_node("%V075GameScreen")
	var shell := table.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var lobby: Control = shell.get("_root_lobby")
	var new_game := lobby.call("get_action_button", "new_run") as Button
	if new_game == null or not new_game.is_visible_in_tree():
		_expect(false, "the ordinary lobby must offer New Game")
		return {}
	new_game.pressed.emit()
	for frame in 4:
		await process_frame
	var trade := screen.find_child("ScenarioPreset_first_trade", true, false) as Button
	var ocean := screen.find_child("ScenarioPreset_oceanic_frontier", true, false) as Button
	var start := screen.get_node("%StartConfiguredButton") as Button
	var seed := screen.get_node("%SeedInput") as LineEdit
	var economy := screen.get_node("%StandardEconomicModeOption") as OptionButton
	var hint := screen.find_child("TradeOpeningHint", true, false) as Label
	if trade == null or not trade.is_visible_in_tree() or not start.is_visible_in_tree():
		_expect(false, "the trade opening must be visible in normal setup")
		return {}
	var prior_seed := seed.text
	economy.select(1)
	economy.item_selected.emit(1)
	trade.pressed.emit()
	_expect(seed.text == "900626427" and economy.selected == 0 and hint.is_visible_in_tree(), "the optional trade start chooses the real standard economy and fixed seed")
	ocean.pressed.emit()
	_expect(seed.text == prior_seed and not hint.is_visible_in_tree(), "switching back restores the previous seed and removes the trade guidance")
	trade.pressed.emit()
	seed.text = "123456"
	seed.text_changed.emit(seed.text)
	_expect(not hint.is_visible_in_tree(), "editing the deal removes the fixed-opening claim")
	ocean.pressed.emit()
	_expect(seed.text == "123456", "a player's edited seed is preserved")
	trade.pressed.emit()
	var draft: Dictionary = screen.call("_map_parameters", screen.call("_selected_player_count"))
	_expect(draft == {"player_count": 4, "seed": 900626427, "map_seed": 900626427, "region_count": 16, "geography_complexity":"STANDARD", "land_ocean_profile":"BALANCED"}, "the player's visible settings reproduce the known four-seat market")
	var previous_size := root.size
	var previous_content_size := root.content_scale_size
	for viewport_size: Vector2i in [Vector2i(960, 640), Vector2i(1280, 800)]:
		root.size = viewport_size
		root.content_scale_size = viewport_size
		for frame in 5:
			await process_frame
		var bounds := root.get_visible_rect()
		var panel := screen.get_node("%StartOverlay/Center/Panel") as Control
		_expect(bounds.encloses(panel.get_global_rect()), "the entire setup panel including its back button fits " + str(viewport_size))
		_expect(bounds.encloses(trade.get_global_rect()) and bounds.encloses(start.get_global_rect()) and bounds.encloses(hint.get_global_rect()) and not start.get_global_rect().intersects(hint.get_global_rect()), "the opening, its objective and Start fit " + str(viewport_size))
		await _capture("first-trade-setup-%d" % viewport_size.x)
	root.size = previous_size
	root.content_scale_size = previous_content_size
	_expect(composition.call("runtime_phase") == "idle", "choosing an opening never starts or advances a match")
	var starts: Array[Dictionary] = []
	var on_receipt := func(row: Dictionary) -> void:
		if row.get("intent_kind") == "new_game.start":
			starts.append(row)
	composition.connect("receipt_ready", on_receipt)
	start.pressed.emit()
	for frame in 6:
		await process_frame
	composition.disconnect("receipt_ready", on_receipt)
	_expect(starts.size() == 1, "the ordinary Start button submits this opening exactly once")
	if starts.size() == 1:
		await _check_opening_goods_browser(screen, composition)
	return starts[0] if starts.size() == 1 else {}


func _check_opening_goods_browser(screen: Control, flow: Node) -> void:
	var before: Dictionary = flow.call("local_snapshot")
	_expect((screen.call("_latest_own_sale", before) as Dictionary).is_empty(), "a fresh game has no sale to claim in the wallet")
	var zh := OS.get_cmdline_user_args().has("--goods-filter-zh")
	var both := "你的起手牌有同产业的工厂和市场。" if zh else "Your opening hand has a matching factory and market."
	var partial := "你的起手牌有同产业的市场。" if zh else "Your opening hand has a matching market."
	var explanations := {}
	for row: Dictionary in before.unified_track.viewer_private_facts.own_segment_items:
		if row.get("claimable") == true and row.get("card_kind") == "commodity_card":
			var detail: Dictionary = screen.call("_planet_first_supply_detail_data", {"instance_id":row.instance_id})
			explanations[row.card_definition_id] = str(detail.get("use_case", ""))
	_expect(str(explanations.get("commodity.ring_crystal_battery.rank_1", "")).contains(partial), "the visible battery describes only the market in this deal")
	_expect(str(explanations.get("commodity.dream_fragrance.rank_1", "")).contains(both), "the visible fragrance describes both starter roles in this deal")
	var tab := screen.get_node("%CommodityHandTabButton") as Button
	tab.pressed.emit()
	await process_frame
	var link := screen.find_child("BrowseSupplyGoods", true, false) as Button
	_expect(is_instance_valid(link) and link.is_visible_in_tree(), "the empty inventory offers supply browsing")
	if is_instance_valid(link):
		link.grab_focus()
		link.pressed.emit()
		for frame in 3:
			await process_frame
		var focus := root.gui_get_focus_owner() as V074TrackCardButton
		_expect(focus != null and focus.payload().get("card_definition_id") == "commodity.dream_fragrance.rank_1", "the inventory finds the first good matching both roles ahead of a one-role offer")
		if focus != null:
			var viewport := focus.find_parent("TrackScroll") as ScrollContainer
			var viewport_bounds := viewport.get_global_rect() if viewport != null else Rect2()
			_expect(viewport_bounds.encloses(focus.get_global_rect()), "the chosen card scrolls fully into view: %s inside %s" % [focus.get_global_rect(), viewport_bounds])
		var status := screen.get("_action_status") as Label
		_expect(status.text == both, "the table explains why it focused this card")
		var after: Dictionary = flow.call("local_snapshot")
		for field in ["unified_track","personal_dbg","v076_own_track_purchase_quotes","legal_actions"]:
			_expect(after[field] == before[field], "browsing preserves " + field)
		await _capture("first-trade-supply-match")
	(screen.get_node("%GeneralHandTabButton") as Button).pressed.emit()
	await process_frame


func _check_install_order(flow: Node) -> void:
	var owner := flow.get_node("V075RuntimeOwner")
	var kernel := flow.get_node("V076DeterministicKernel")
	var screen := table.get_node("%V075GameScreen") as Control
	var started: Dictionary = flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {
		"player_count": 4, "seed": 900626427, "map_seed": 900626427, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	}))
	_expect(started.get("accepted") == true, "start the normal four-seat economy")
	var actor: String = owner.call("local_player_id")
	var offer_id := ""
	var opening: Dictionary = owner.call("player_snapshot", actor)
	var quotes: Dictionary = opening.standard_trade_public.public_market_snapshot.quotes_by_product
	var cents: int = quotes["梦境香氛"].price_cents
	var seen_price := "$%d.%02d" % [cents / 100, cents % 100]
	for item: Dictionary in opening.unified_track.viewer_private_facts.own_segment_items:
		if item.get("card_definition_id") == "commodity.dream_fragrance.rank_1" and item.get("claimable") == true:
			offer_id = str(item.instance_id)
			break
	for frame in 4:
		await process_frame
	var supply_detail: Dictionary = screen.call("_planet_first_supply_detail_data", {"instance_id": offer_id})
	_expect(not offer_id.is_empty() and cents > 0 and str(supply_detail.get("use_case", "")).contains(seen_price), "the real unclaimed offer quotes its current public unit price: " + seen_price)
	_expect(str(screen.call("_standard_goods_quote_text", "梦境香氛", "commodity.storm_pearl.rank_1")).is_empty(), "another commodity cannot borrow a quoted price")
	var claim := _claim_track_def(flow, opening, "commodity.dream_fragrance.rank_1")
	_expect(claim.get("accepted") == true, "the selected good was claimed from its real shared slot")
	for site in [["factory", "region.007"], ["market", "region.010"]]:
		var build := _queue_hand_build(flow, owner, actor, "starter.facility.%s.commerce.rank_1" % site[0], site[1], site[0], "commerce")
		_expect(build.get("accepted") == true, "build " + str(site[0]))
	if not _failures.is_empty():
		return
	_advance_to_next_submission(flow, owner, kernel, 2)
	table.get_node("%CommercialMenuLifecycleApplicationFlowController").close_to_table()
	for frame in 12:
		await process_frame
	var coach := screen.find_child("CoachSkipAll", true, false) as Button
	if coach != null and coach.is_visible_in_tree():
		coach.pressed.emit()
	for frame in 4:
		await process_frame
	var snap: Dictionary = flow.call("local_snapshot")
	var inventory: Array = snap.personal_dbg.facts.commodity_inventory
	_expect(inventory.size() == 1, "the same owned good reaches the next round")
	if inventory.size() != 1:
		return
	var chinese := OS.get_cmdline_user_args().has("--goods-filter-zh")
	var public_seats := {}
	for seat: Dictionary in snap.roster:
		public_seats[seat.player_id] = seat
	await _check_public_map_owners(screen, flow, public_seats, actor, chinese)
	var owners_seen := {}
	for index in 16:
		var region_id := "region.%03d" % index
		var dto: Dictionary = flow.call("region_popup", region_id)
		if dto.get("public_facilities", []).is_empty():
			continue
		screen.call("_show_region_popup", region_id)
		var body := (screen.get("_region_popup_body") as RichTextLabel).get_parsed_text()
		for facility: Dictionary in dto.public_facilities:
			var owner_id := str(facility.owner_public_id)
			var seat: Dictionary = public_seats.get(owner_id, {})
			_expect(not seat.is_empty(), "the built facility declares a known public roster identity")
			if seat.is_empty():
				continue
			var local_owner := owner_id == actor
			var alias := ("你" if chinese else "You") if local_owner else str(seat.display_name)
			var label := "P%d %s" % [int(seat.public_order_index) + 1, alias]
			_expect(body.contains(label), "rendered district agrees with the named public building owner: " + label)
			owners_seen[local_owner] = true
			var undisclosed := "所有者未公开" if chinese else "Owner undisclosed"
			for flag in ["owner_hidden", "anonymous"]:
				var masked := facility.duplicate()
				masked[flag] = true
				_expect(screen.call("_region_owner_text", masked) == undisclosed, "hidden or anonymous facility never borrows the matching seat: " + flag)
			var unknown := facility.duplicate()
			unknown.owner_public_id = "unknown"
			_expect(screen.call("_region_owner_text", unknown) == undisclosed, "unknown owner is never assigned a seat")
		if owners_seen.size() == 2:
			break
	_expect(owners_seen.size() == 2, "ordinary four-seat construction shows both local and opposing public facilities")
	(screen.get_node("%RegionPopupClose") as Button).pressed.emit()
	var product := "梦境香氛 I" if chinese else "Dream Fragrance I"
	var targets := [["production", "区域 08", "工厂"], ["demand", "区域 11", "市场"]] if chinese else [["production", "Region 08", "factory"], ["demand", "Region 11", "market"]]
	for target in targets:
		var id: String = inventory[0].instance_id
		screen.call("_on_commodity_inventory_activated", {"instance_id": id})
		var market: Dictionary = (flow.call("local_snapshot") as Dictionary).standard_trade_public.public_market_snapshot
		var now_cents: int = market.quotes_by_product["梦境香氛"].price_cents
		var expected_price := "$%d.%02d" % [now_cents / 100, now_cents % 100]
		var popup_text := screen.get("_region_popup_body") as RichTextLabel
		_expect(popup_text.get_parsed_text().contains(expected_price), "owned install panel reads the current same-product quote " + expected_price)
		var choices := screen.get("_region_popup_choices") as Control
		var row := choices.get_child(0 if target[0] == "production" else 1) as HBoxContainer
		_expect(row != null, "a real matching facility can be chosen for " + str(target[0]))
		if row == null:
			return
		(row.get_child(1) as Button).pressed.emit()
		var title := screen.get("_current_action_title") as Label
		var detail := screen.get("_current_action_details") as Label
		var confirm := screen.get("_current_action_confirm_button") as Button
		_expect(title.is_visible_in_tree() and title.text == product and detail.text.contains(target[1]) and detail.text.to_lower().contains(target[2]), "confirmation identifies the owned good and the actual " + str(target))
		_expect(not confirm.disabled, "the identified install remains confirmable")
		var original: Dictionary = (screen.get("_pending_confirm_binding") as Dictionary).duplicate(true)
		(screen.get("_current_action_cancel_button") as Button).pressed.emit()
		screen.call("_handle_region_selection", "region.000", "planet_map")
		var reports_only := choices.get_node_or_null("DistrictDeliveries") as MenuButton
		_expect(reports_only != null and choices.get_children() == [reports_only], "a region without an owned compatible facility only offers public delivery reports")
		screen.call("_select_region_install", original)
		_expect((screen.get("_pending_confirm_binding") as Dictionary).is_empty(), "a previous region cannot select an install in this inspector")
		screen.call("_handle_region_selection", str(original.target_region_id), "planet_map")
		var install_choices := choices.get_children()
		var reports := choices.get_node_or_null("DistrictDeliveries") as MenuButton
		install_choices.erase(reports)
		if reports == null or install_choices.size() != 1 or not install_choices[0].has_meta("region_goods_option"):
			_expect(false, "one authorized local goods choice beside public reports in " + str(target[1]))
			return
		var local := install_choices[0] as Button
		var caption_pattern := ("在工厂生产 %s" if chinese else "Produce %s here") if target[0] == "production" else ("为市场配置 %s" if chinese else "Set up demand for %s")
		_expect(local.is_visible_in_tree() and local.text == caption_pattern % product, "district directly identifies the eligible goods and purpose: " + local.text)
		await process_frame
		await process_frame
		var clip := choices.get_parent() as ScrollContainer
		var hit := local.get_global_rect().intersection(clip.get_global_rect())
		_expect(hit.size.y >= 28 and hit.size.x >= 100, "installation has a visible clickable area after layout: " + str(hit.size))
		local.grab_focus()
		screen.call("_sync_open_region_inspector", true)
		_expect(is_instance_valid(local) and local.has_focus(), "unchanged district choices retain keyboard focus after a refresh")
		local.pressed.emit()
		var before_confirm: Dictionary = flow.call("local_snapshot")
		_expect(screen.get("_pending_confirm_binding") == original and confirm.has_focus() and title.text == product, "district and inventory preview the identical target and focus confirmation")
		_expect(before_confirm.queued_actions.is_empty() and before_confirm.personal_dbg.facts.commodity_inventory == inventory, "selecting a district installation queues and spends nothing")
		confirm.pressed.emit()
		for frame in 8:
			await process_frame
		var after: Dictionary = flow.call("local_snapshot")
		var queue: Array = after.get("queued_actions", [])
		_expect(queue.size() == 1, "one confirmed installation in the owner's queue")
		if queue.size() != 1:
			return
		var dock := (screen.get("_queue_rail") as Control).get_child(0)
		var caption := dock.get_child(0) as Label
		_expect(caption.text.contains(product) and caption.text.contains(target[1]), "private queue shows product and destination: " + caption.text)
		var visible_caption := caption.get_global_rect().intersection((dock.get_parent().get_parent() as Control).get_global_rect())
		_expect(caption.is_visible_in_tree() and visible_caption.size.x >= 90 and visible_caption.size.y >= caption.get_line_height(), "product caption occupies readable dock space: " + str(visible_caption.size))
		var side = screen.get("_planet_first_layout").queued_actions_rail()
		var found := false
		for item: Dictionary in side.get("_entries"):
			if item.get("action_id") == queue[0].action_id and item.get("is_own") == true:
				found = item.get("label") == product and item.get("detail") == target[1]
		_expect(found, "side rail shows the same good and region for its owner")
		var withheld := {"anonymous": true, "actor_id": "another seat", "card_face_mode": "redacted", "card_instance_id": "invalid", "anonymous_action_id": "anonymous:34", "viewer_owned": false}
		for test_key: String in withheld:
			var hidden: Dictionary = queue[0].duplicate(true)
			hidden[test_key] = withheld[test_key]
			_expect(str(screen.call("_owned_standard_install_label", hidden)).is_empty(), "no product recovered for an unauthorized row: " + str(test_key))
		(dock.get_child(3) as Button).pressed.emit()
		for frame in 8:
			await process_frame
		var status := screen.get("_action_status") as Label
		var expected_feedback := "配置已撤回，商品仍在库存" if chinese else "Installation withdrawn. The goods are still in your inventory."
		_expect(status.tr(status.text) == expected_feedback, "withdrawal explains which inventory retained the goods in the selected language")
		var withdrawn: Dictionary = flow.call("local_snapshot")
		_expect(withdrawn.queued_actions.is_empty() and withdrawn.personal_dbg.facts.commodity_inventory == inventory, "withdrawal leaves the same asset available for a different destination")


func _check_public_map_owners(screen: Node, flow: Node, seats: Dictionary, actor: String, chinese: bool) -> void:
	var board := screen.get("_planet_board") as SpaceSyndicatePlanetBoard
	for fullscreen in [false, true]:
		if fullscreen:
			board.open_fullscreen_map()
		for frame in 4:
			await process_frame
		var view := board.fullscreen_map_view if fullscreen else board.get_embedded_map_view()
		var kinds_seen := {}
		for marker: Node in view.get("_sceneized_city_marker_nodes"):
			var state: Dictionary = marker.call("debug_snapshot")
			var dto: Dictionary = flow.call("region_popup", str(state.get("region_id", "")))
			for facility: Dictionary in dto.get("public_facilities", []):
				if facility.slot_id != state.get("slot_id") or facility.facility_id != state.get("facility_id"):
					continue
				var owner_id := str(facility.owner_public_id)
				var seat: Dictionary = seats.get(owner_id, {})
				if seat.is_empty():
					continue
				var local_owner := owner_id == actor
				var name_text := ("你" if chinese else "You") if local_owner else str(seat.display_name)
				var identity := "P%d %s" % [int(seat.public_order_index) + 1, name_text]
				_expect(state.owner_visual_mode == "public_owned" and state.owner_public_id == owner_id and str(state.tooltip_text).contains(identity), "rendered globe badge and hover identify " + identity + " in fullscreen=" + str(fullscreen))
				if kinds_seen.is_empty() and not fullscreen:
					var fixture := preload("res://scenes/ui/map/PlanetCityMarker.tscn").instantiate() as SpaceSyndicatePlanetCityMarker
					view.add_child(fixture)
					fixture.hide()
					var configuration := {"slot_id": state.slot_id, "facility_id": state.facility_id, "region_id": state.region_id, "facility_type": state.shape_kind, "marker_id": state.slot_id, "owner_public_id": owner_id}
					for flag in ["anonymous", "owner_hidden"]:
						var redacted := configuration.duplicate()
						redacted[flag] = true
						fixture.configure(redacted)
						fixture.refresh_public_owner_visuals()
						var hidden := fixture.debug_snapshot()
						_expect(hidden.owner_anonymous and str(hidden.owner_public_id).is_empty() and not str(hidden.tooltip_text).contains(identity), "fixture: an explicit redaction survives a roster update: " + flag)
					configuration.erase("owner_public_id")
					configuration.facility_id = "unmatched.fixture"
					fixture.configure(configuration)
					_expect(fixture.debug_snapshot().owner_anonymous, "fixture: a previous facility in the same slot cannot borrow its replacement's identity")
					fixture.queue_free()
				kinds_seen[local_owner] = true
		_expect(kinds_seen.size() == 2, "both local and opposing completed buildings reached the map in fullscreen=" + str(fullscreen))
	board.close_fullscreen_map()


func _inspect_repeated_deliveries(flow: Node) -> void:
	var owner := flow.get_node("V075RuntimeOwner")
	var kernel := flow.get_node("V076DeterministicKernel")
	var trade = owner.get("_v076_commodity_core").trade
	var actual_ids := {}
	for tick in 300:
		if not kernel.call("advance_ticks", 1).get("accepted", false):
			break
		actual_ids.clear()
		for row: Dictionary in trade.public_actual_flow_snapshot().rows:
			if row.flow_kind == "market_sale" and row.from_region_id == "region.007" and row.to_region_id == "region.010" and row.commodity_id == "梦境香氛" and row.delivered_units_band == "low":
				actual_ids[row.flow_event_id] = true
		if actual_ids.size() >= 3:
			break
	_expect(actual_ids.size() >= 3, "at least three distinct public settlements occurred on 08 to 11")
	if actual_ids.size() < 3:
		return
	var screen := table.get_node("%V075GameScreen")
	var board := screen.get_node("%PlanetBoard") as SpaceSyndicatePlanetBoard
	var small := board.get_embedded_map_view() as SpaceSyndicatePlanetMapView
	screen.call("_refresh_live_standard_trade_surface")
	small.district_selected.emit(10)
	await process_frame
	var button := screen.find_child("DistrictDeliveries", true, false) as MenuButton
	_expect(button != null and button.is_visible_in_tree(), "the delivery destination is inspectable")
	if button == null:
		return
	button.show_popup()
	await process_frame
	var popup := button.get_popup()
	var group: Variant = popup.get_item_metadata(0) if popup.item_count > 0 else null
	_expect(popup.item_count == 1 and group is Dictionary and group.event_ids.size() == actual_ids.size(), "repeated deliveries occupy a single selectable row")
	if not group is Dictionary:
		return
	for id in actual_ids:
		_expect(group.event_ids.has(id), "group includes independent public event " + id)
	var count_text := tr("%d 笔交付", &"goods_flow") % actual_ids.size()
	_expect(popup.get_item_text(0).contains(count_text) and popup.get_item_text(0).contains("08 → 11"), "the visible count describes deliveries and preserves direction")
	await _capture("goods-flow-repeated-district")
	popup.hide()
	popup.index_pressed.emit(0)
	var filter := board.get_node("%GoodsFlowMenu") as MenuButton
	_expect(filter.has_focus() and filter.text.contains("08 → 11"), "a grouped delivery remains a keyboard-accessible map choice")
	print("DISTRICT_MARKET_DELIVERIES|", JSON.stringify({"group_count": popup.item_count, "events": actual_ids.keys(), "label": popup.get_item_text(0)}))


func _inspect_market_deliveries(board: SpaceSyndicatePlanetBoard, sale: Dictionary, product_index: int) -> void:
	var screen := table.get_node("%V075GameScreen")
	var district := screen.get_node("%RegionPopup") as Control
	var small := board.get_embedded_map_view() as SpaceSyndicatePlanetMapView
	var filter := board.get_node("%GoodsFlowMenu") as MenuButton
	var other := board.get_node("%FullscreenGoodsFlowMenu") as MenuButton
	var owner := table.get_node("%V075RuntimeComposition/V075RuntimeOwner")
	var actor: String = owner.call("local_player_id")
	var before: Dictionary = owner.call("player_snapshot", actor)
	var initial_filter := 0 if filter.get_popup().is_item_checked(0) else product_index
	var name_text := filter.get_popup().get_item_text(product_index)
	var icon := filter.get_popup().get_item_icon(product_index)
	for index: int in [0, 7, 10]:
		small.district_selected.emit(index)
		await process_frame
		var button := district.find_child("DistrictDeliveries", true, false) as MenuButton
		_expect(district.is_visible_in_tree() and button != null and button.is_visible_in_tree(), "the inspected district offers market deliveries: %d" % index)
		if not is_instance_valid(button):
			return
		button.show_popup()
		await process_frame
		var entries := button.get_popup()
		_expect(entries.visible and entries.item_count == 1 and filter.get_popup().is_item_checked(initial_filter) and other.get_popup().is_item_checked(initial_filter), "inspecting the district preserves the player’s current map filter")
		if index == 0:
			var empty := "该区近期无公开的跨区市场交付。" if TranslationServer.get_locale().begins_with("zh") else "No recent public market deliveries across this region’s borders."
			_expect(entries.is_item_disabled(0) and entries.get_item_text(0) == empty, "another region has an explicit localized empty report")
		else:
			var shown: Variant = entries.get_item_metadata(0)
			_expect(shown is Dictionary and shown.event_ids == [sale.flow_event_id] and shown.delivered_units_band == sale.delivered_units_band
				and entries.get_item_text(0).contains("08 → 11") and entries.get_item_text(0).contains(name_text) and entries.get_item_icon(0) == icon,
				"both endpoints show the same authorized event, direction, amount band and product")
			if index == 10:
				await _capture("goods-flow-region-delivery")
		entries.hide()
		if index == 10:
			entries.index_pressed.emit(0)
			await process_frame
			_expect(not district.is_visible_in_tree() and filter.has_focus() and filter.get_popup().is_item_checked(product_index)
				and other.get_popup().is_item_checked(product_index), "following the real delivery selects the product on both maps and returns keyboard focus")
		else:
			(screen.get_node("%RegionPopupClose") as Button).pressed.emit()
	var after: Dictionary = owner.call("player_snapshot", actor)
	for field in ["phase", "queued_actions", "standard_goods_own_sales", "v076_own_track_purchase_quotes", "standard_trade_public"]:
		_expect(before.has(field) and after.get(field) == before[field], "district delivery navigation preserves " + field)


func _inspect_inventory_market(board: SpaceSyndicatePlanetBoard, product_index: int) -> void:
	var screen := table.get_node("%V075GameScreen")
	var flow := table.get_node("%V075RuntimeComposition")
	var before: Dictionary = flow.call("local_snapshot")
	var inventory := screen.get_node("%CommodityHandTabButton") as Button
	var hand := screen.get_node("%GeneralHandTabButton") as Button
	var price_menu := screen.find_child("InventoryMarketPrices", true, false) as MenuButton
	_expect(price_menu == null or not price_menu.is_visible_in_tree(), "market prices stay off the ordinary hand")
	inventory.pressed.emit()
	for frame in 3:
		await process_frame
	price_menu = screen.find_child("InventoryMarketPrices", true, false) as MenuButton
	_expect(price_menu != null and price_menu.is_visible_in_tree(), "the goods inventory opens a public price comparison")
	if price_menu == null:
		return
	price_menu.show_popup()
	var list := price_menu.get_popup()
	var market: Dictionary = before.standard_trade_public.public_market_snapshot
	var filter := board.get_node("%GoodsFlowMenu") as MenuButton
	var other := board.get_node("%FullscreenGoodsFlowMenu") as MenuButton
	var catalog := preload("res://resources/cards/runtime/card_runtime_catalog_v06.tres")
	var art := preload("res://resources/presentation/alpha01_card_illustration_catalog.tres")
	var selected := -1
	var actual := {}
	for i in range(1, list.item_count):
		actual[list.get_item_metadata(i)] = i
	_expect(list.visible and list.is_item_separator(0) and actual.size() == 12 and market.quotes_by_product.size() == 12, "twelve public prices can be compared without selecting a map filter")
	for row: Dictionary in market.quotes_by_product.values():
		var index: int = actual.get(row.commodity_id, -1)
		var title := tr(str(catalog.card_snapshot(row.commodity_id).player.name), &"deck_zones")
		var price := "$%d.%02d" % [int(row.price_cents) / 100, int(row.price_cents) % 100]
		_expect(index > 0 and list.get_item_text(index) == "%s   %s" % [title, price] and list.get_item_icon(index) == art.commodity_icon_for_id(row.commodity_id), "this product has its own current price, public name and art: " + str(row.commodity_id))
		if row.commodity_id == filter.get_popup().get_item_metadata(product_index):
			selected = index
	_expect(selected > 0 and filter.get_popup().is_item_checked(0), "reading prices alone leaves the flow layer off")
	await _capture("inventory-market-prices")
	list.hide()
	if selected > 0:
		list.index_pressed.emit(selected)
	for frame in 3:
		await process_frame
	_expect(filter.has_focus() and filter.get_popup().is_item_checked(product_index) and other.get_popup().is_item_checked(product_index), "choosing the traded good follows its public deliveries on both maps")
	var after: Dictionary = flow.call("local_snapshot")
	for field in ["phase", "queued_actions", "standard_goods_own_sales", "v076_own_track_purchase_quotes", "standard_trade_public"]:
		_expect(before.has(field) and before[field] == after.get(field), "reading prices and following a product preserves " + field)
	filter.get_popup().index_pressed.emit(0)
	hand.pressed.emit()
	_expect(not price_menu.is_visible_in_tree(), "returning to the hand removes the price list")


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
	await _inspect_inventory_market(board, selected)
	await _inspect_market_deliveries(board, public_row, selected)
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
	var flow := table.get_node("%V075RuntimeComposition")
	var owner := flow.get_node("V075RuntimeOwner")
	var actual: Dictionary = owner.call("player_snapshot", str(owner.call("local_player_id")))
	var quote: Dictionary = actual.v076_own_track_purchase_quotes
	var balance := "%d.%02d" % [quote.credits_remaining, quote.remainder_cents]
	var account := board.find_child("FullscreenAccountMenu", true, false) as MenuButton
	_expect(quote.remainder_cents > 0 and account != null and account.is_visible_in_tree() and account.text.contains(balance), "fullscreen shows the seller's real cash including delivery cents: " + balance)
	if account != null:
		account.show_popup()
		var wallet := account.get_popup()
		_expect(wallet.visible and wallet.item_count == 10, "the fullscreen wallet shows six industries and a separate settled sale")
		var ids := ["life", "energy", "industry", "technology", "commerce", "shipping"]
		var chinese := OS.get_cmdline_user_args().has("--goods-filter-zh")
		var names := ["生命", "能源", "工业", "科技", "商业", "航运"] if chinese else ["Life", "Energy", "Industry", "Technology", "Commerce", "Shipping"]
		for index in ids.size():
			var quantity: int = actual.six_color_assets.own_available_assets[ids[index]]
			_expect(wallet.item_count > index + 1 and wallet.get_item_text(index + 1) == "%s   %d" % [names[index], quantity] and wallet.get_item_icon(index + 1) != null, "the current player's named and illustrated amount agrees for " + str(ids[index]))
		var sale: Dictionary = actual.standard_goods_own_sales.back()
		var price: int = sale.unit_price_cents
		var gross: int = sale.gross_cents
		var amount := ("我的最近成交 · +$%d.%02d" if chinese else "Your latest sale · +$%d.%02d") % [gross / 100, gross % 100]
		var item := ("梦境香氛 · %d 件 × $%d.%02d" if chinese else "Dream Fragrance · %d × $%d.%02d") % [sale.units, price / 100, price % 100]
		var route := "区域 08 → 区域 11" if chinese else "Region 08 → Region 11"
		_expect(wallet.item_count == 10 and wallet.is_item_separator(7) and wallet.get_item_text(7) == amount and wallet.get_item_text(8) == item and wallet.get_item_text(9) == route, "the seller sees the actual income, settled price, units and published district names: " + str([amount, item, route]))
		var pill := table.get_node("%V075GameScreen").find_child("PlayerCashHudPill", true, false) as Control
		_expect(is_instance_valid(pill) and pill.tooltip_text.ends_with("\n%s\n%s\n%s" % [amount, item, route]), "the ordinary cash balance and fullscreen wallet show the same sale")
		await _capture("goods-flow-seller-balance")
		wallet.hide()
		var other: Dictionary = actual.duplicate()
		other.viewer_id = "someone_else"
		_expect((table.get_node("%V075GameScreen").call("_fullscreen_account", other) as Dictionary).is_empty(), "a different viewer's projection cannot fill the wallet")
		var screen := table.get_node("%V075GameScreen")
		var unrelated := actual.duplicate(true)
		unrelated.match_id = "other.match"
		_expect((screen.call("_latest_own_sale", unrelated) as Dictionary).is_empty(), "a sale from another match cannot appear in this wallet")
		var repriced := actual.duplicate(true)
		repriced.standard_trade_public.public_market_snapshot.quotes_by_product[sale.product_id].price_cents = price + 15
		_expect((screen.call("_latest_own_sale", repriced) as Dictionary).get("goods") == item, "subsequent quotes cannot rewrite a settled unit price")
		other = actual.duplicate()
		other.six_color_assets = (actual.six_color_assets as Dictionary).duplicate()
		other.six_color_assets.viewer_id = "someone_else"
		var partial: Dictionary = screen.call("_fullscreen_account", other)
		_expect(not partial.has("industries") and str(partial.get("cash", "")).contains(balance), "a stale asset source cannot disclose another player's quantities")
		other = actual.duplicate()
		other.v076_own_track_purchase_quotes = quote.duplicate()
		other.v076_own_track_purchase_quotes.viewer_id = "someone_else"
		var foreign_quote: Dictionary = screen.call("_fullscreen_account", other)
		_expect(not foreign_quote.has("cash") and not foreign_quote.has("latest_sale"), "a stale credit source cannot disclose another balance or sale")
		var after: Dictionary = owner.call("player_snapshot", str(owner.call("local_player_id")))
		_expect(after.v076_own_track_purchase_quotes == quote and after.queued_actions == actual.queued_actions and after.standard_goods_own_sales == actual.standard_goods_own_sales, "opening and closing the wallet cannot spend or settle a second time")
	_check_fullscreen_header(board, expanded_menu)
	await _capture("goods-flow-expanded")
	if OS.get_cmdline_user_args().has("--filter-indicator-1280"):
		var prior_size := root.size
		var prior_content_size := root.content_scale_size
		root.size = Vector2i(960, 640)
		root.content_scale_size = root.size
		for frame in 5:
			await process_frame
		_expect(root.get_visible_rect().size.x <= 961, "compact header is measured at the requested width")
		_check_fullscreen_header(board, expanded_menu)
		await _capture("goods-flow-compact-expanded")
		root.size = prior_size
		root.content_scale_size = prior_content_size
		for frame in 5:
			await process_frame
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
	# Let the closing camera and same-frame filter changes reach the renderer.
	for frame in 3:
		await process_frame
	_expect(small._sceneized_route_marker_nodes.is_empty() and small._sceneized_route_segment_nodes.is_empty(), "the returned table retires the old route before its camera is drawn")
	print("GOODS_MAP_PUBLIC_ROW|", JSON.stringify({"id":public_row.flow_event_id,"product":public_row.commodity_id,"from":public_row.from_region_id,"to":public_row.to_region_id,"band":public_row.delivered_units_band}))

func _check_fullscreen_header(board: SpaceSyndicatePlanetBoard, filter_button: MenuButton) -> void:
	var status := board.find_child("FullscreenTopStatusBar", true, false) as Control
	var hint := board.find_child("FullscreenMetaLabel", true, false) as Label
	var close := board.get_node("%FullscreenCloseButton") as Button
	var bounds := root.get_visible_rect()
	var menu_rect := filter_button.get_global_rect()
	var guide := (board.fullscreen_map_view as SpaceSyndicatePlanetMapView).scale_hint.get_global_rect()
	var feedback := board.find_child("FullscreenFeedbackBanner", true, false) as Control
	_expect(bounds.encloses(guide) and not guide.intersects(status.get_global_rect()) and not guide.intersects(feedback.get_global_rect()), "the selected card's target prompt stays clear of the clock and transient feedback at " + str(bounds.size))
	_expect(bounds.encloses(status.get_global_rect()) and bounds.encloses(menu_rect) and bounds.encloses(close.get_global_rect()), "all fullscreen header controls fit inside " + str(bounds.size))
	_expect(not status.get_global_rect().intersects(menu_rect) and not menu_rect.intersects(close.get_global_rect()), "the complete public goods heading has its own clickable space at " + str(bounds.size))
	_expect(status.size.x <= status.get_combined_minimum_size().x + 1 and not hint.get_global_rect().intersects(menu_rect), "only the rotation hint occupies spare width; the wallet and route stay distinct")
	_expect(menu_rect.size.x >= filter_button.get_combined_minimum_size().x and filter_button.text.contains("08 → 11"), "the real route caption remains readable at " + str(bounds.size))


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
