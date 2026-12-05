extends "res://tests/v076_standard_goods_flow_visible_replay.gd"
## Rendered cold reader for a slot and reference fingerprint created by the ordinary four-seat A2 writer.
const Archive := preload("res://scripts/v076/save/v076_standard_run_archive.gd")
const GOODS_ID := "commodity.dream_fragrance.rank_1"
const CONTROL_DIGEST := "user://standard_run/qa-uninterrupted.sha256"

func _run() -> void:
	var profile := ProjectSettings.globalize_path("user://").replace("\\", "/").to_lower()
	var roaming := OS.get_environment("APPDATA").replace("\\", "/").to_lower().trim_suffix("/")
	var lang := OS.get_environment("SS_STANDARD_COLD_CASE")
	if not roaming.begins_with("e:/spacesyndicatedata/profiles/integrated-cold-qa-") or not roaming.ends_with("/appdata-roaming") or not profile.begins_with(roaming + "/"):
		printerr("A disposable integrated-cold-qa profile is required.")
		quit(1)
		return
	_expect(lang in ["en", "zh-Hans"] and DisplayServer.get_name() != "headless", "explicit locale and a real renderer")
	var record := Archive.load_run()
	_expect(record.accepted and FileAccess.get_file_as_string(CONTROL_DIGEST).length() == 64, "writer supplied a valid slot and uninterrupted reference")
	if _failures.is_empty():
		_expect(record.record.genesis.parameters.player_count == 4 and record.record.genesis.parameters.seed == 900626427, "known natural four-seat shipment")
	if _failures.is_empty():
		var initial := FileAccess.get_sha256(Archive.SLOT)
		table = MAIN.instantiate()
		root.add_child(table)
		current_scene = table
		await _load_and_follow(lang, record.record)
		_expect(initial == FileAccess.get_sha256(Archive.SLOT), "load and map interaction preserve the complete archive")
		table.queue_free()
		await process_frame
	print("INTEGRATED_COLD_GOODS|", JSON.stringify({"locale":lang,"checks":_checks,"failures":_failures}))
	quit(0 if _failures.is_empty() else 1)

func _load_and_follow(lang: String, record: Dictionary) -> void:
	var flow := table.get_node("%V075RuntimeComposition")
	# Control the deterministic ticks for the same A2 comparison as the reference.
	flow.set_process(false)
	var menu := table.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var load_button: Button
	for frame in 90:
		await process_frame
		load_button = menu.get("_load_run_button") as Button
		if is_instance_valid(load_button) and load_button.is_visible_in_tree() and not load_button.disabled:
			break
	_expect(is_instance_valid(load_button) and load_button.is_visible_in_tree() and not load_button.disabled, "Continue is available in the ordinary lobby")
	_expect(TranslationServer.get_locale() == ("en" if lang == "en" else "zh_Hans"), "menu loaded the requested language")
	if lang == "zh-Hans":
		var config := ConfigFile.new()
		_expect(config.load("user://presentation_language.cfg") == OK and config.get_value("presentation", "language", "") == lang, "Simplified Chinese was loaded from the persisted player setting")
	if not _failures.is_empty():
		return
	var outcome := {}
	flow.connect("standard_restore_finished", func(result: Dictionary) -> void: outcome.merge(result))
	load_button.grab_focus()
	_expect(root.gui_get_focus_owner() == load_button, "keyboard focus is on Continue")
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.pressed = down
		root.push_input(key, true)
	var deadline := Time.get_ticks_msec() + 120000
	while outcome.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	_expect(outcome.get("accepted") == true and outcome.get("reason_code") == "standard_run_restored", "focused Continue restored the archived table")
	if not _failures.is_empty():
		return
	var owner := flow.get_node("V075RuntimeOwner")
	var kernel := flow.get_node("V076DeterministicKernel")
	var trade = owner.get("_v076_commodity_core").trade
	var before: Dictionary = trade.capture_checkpoint()
	var trade_digest := JSON.stringify(before, "", true, true).sha256_text()
	_expect(trade_digest == record.witness.trade and kernel.call("current_tick") == record.tick, "archive reconstructed the exact in-transit trade state at the save tick")
	var matches: Array = []
	for shipment: Dictionary in before.in_transit_shipments:
		if shipment.commodity_id == GOODS_ID and shipment.from_region_id == "region.007" and shipment.to_region_id == "region.010" and shipment.dispatch_world_tick < before.next_quote_revision_tick and shipment.arrival_world_tick >= before.next_quote_revision_tick:
			matches.append(shipment)
	_expect(matches.size() == 1, "exactly one recovered 08 to 11 shipment crosses repricing")
	var board := table.get_node("%V075GameScreen").get("_planet_board") as SpaceSyndicatePlanetBoard
	var filter := board.get_node("%GoodsFlowMenu") as MenuButton
	var selected := await _select_presale_goods_with_keys(filter)
	if selected < 2:
		return
	var expanded := board.get_node("%FullscreenGoodsFlowMenu") as MenuButton
	var icon := filter.get_popup().get_item_icon(selected)
	_expect(icon != null and filter.icon == icon and expanded.icon == icon
		and expanded.get_popup().is_item_checked(selected), "pre-arrival filter and exact catalog icon agree on both maps")
	_expect(trade.public_actual_flow_snapshot().rows.is_empty() and board.get_embedded_map_view().get("trade_route_markers").is_empty() and board.fullscreen_map_view.get("trade_route_markers").is_empty(), "in transit: no public sale and no premature line on either map")
	if not _failures.is_empty():
		return
	await _capture("integrated-in-transit")
	var row := _follow_to_sale(flow, matches[0], before)
	if _failures.is_empty():
		# The table polls public trade roughly once a second. Do not reselect here:
		# the inherited inspector would otherwise mask a filter reset on publication.
		var reached_map := false
		var publish_deadline := Time.get_ticks_msec() + 5000
		while not reached_map and Time.get_ticks_msec() < publish_deadline:
			await process_frame
			reached_map = _has_filtered_public_sale(board.get_embedded_map_view() as SpaceSyndicatePlanetMapView, row) \
				and _has_filtered_public_sale(board.fullscreen_map_view as SpaceSyndicatePlanetMapView, row)
		_expect(reached_map, "both maps publish the exact sale under the unchanged pre-arrival filter")
		_expect(filter.get_popup().is_item_checked(selected) and expanded.get_popup().is_item_checked(selected)
			and filter.icon == icon and expanded.icon == icon, "sale publication leaves the keyboard-selected filter and icon intact")
		if not reached_map or not _failures.is_empty():
			return
		await _inspect_live_sale(row)
		if "--verify-drawer-route" in OS.get_cmdline_user_args():
			await _check_compact_drawer(board, row)
		var choices := filter.get_popup()
		var localized := false
		for index in range(2, choices.item_count):
			if choices.get_item_metadata(index) == GOODS_ID:
				localized = choices.get_item_text(index) == ("Dream Fragrance" if lang == "en" else "梦境香氛")
		_expect(localized, "the real trade product is named in the persisted table language")

func _follow_to_sale(flow: Node, shipment: Dictionary, before: Dictionary) -> Dictionary:
	var owner := flow.get_node("V075RuntimeOwner")
	var kernel := flow.get_node("V076DeterministicKernel")
	var actor: String = owner.call("local_player_id")
	var core = owner.get("_v076_commodity_core")
	var wallet = owner.get("_cash_by_player")[actor]
	var cash: Dictionary = wallet.capture_checkpoint_v1()
	for step in 40:
		if kernel.call("advance_ticks", 1).get("accepted") != true:
			break
		var after: Dictionary = core.trade.capture_checkpoint()
		if after.next_sale_sequence == before.next_sale_sequence:
			continue
		for sale: Dictionary in after.owner_sales_by_actor.get(actor, []):
			if sale.shipment_id != shipment.shipment_id:
				continue
			var end: Dictionary = wallet.capture_checkpoint_v1()
			var total: int = 100 * (end.credits - cash.credits) + end.remainder_cents - cash.remainder_cents
			var gdp: int = after.region_commodity_gdp_cents.get("region.010",0) - before.region_commodity_gdp_cents.get("region.010",0)
			_expect(total == 439 and gdp == total and sale.gross_cents == total and sale.units == 1 and sale.unit_price_cents == 439, "arrival settles one unit at 439 cents to both wallet and destination GDP")
			_expect(sale.dispatch_world_tick == shipment.dispatch_world_tick and sale.dispatch_world_tick < before.next_quote_revision_tick and sale.settled_world_tick >= before.next_quote_revision_tick and sale.price_revision == after.price_revision and sale.price_revision > before.price_revision, "same shipment settles against the revised quote")
			var control := {"tick":kernel.current_tick(), "credits":end.credits, "remainder":end.remainder_cents, "region_gdp":after.region_commodity_gdp_cents, "ids":end.applied_sale_receipts, "quote_rng":after.quote_rng, "sale":sale}
			var reference_matches := JSON.stringify(control, "", true, true).sha256_text() == FileAccess.get_file_as_string(CONTROL_DIGEST)
			_expect(reference_matches, "original merchant receipt, shipment ID, RNG, wallet and GDP exactly match uninterrupted writer")
			var public: Dictionary = core.trade.public_actual_flow_snapshot()
			var rows: Array = public.rows
			_expect(rows.size() == 1 and public.public_revision == before.public_flow_revision + 1, "one new public sale row")
			if rows.size() != 1:
				return {}
			var row: Dictionary = rows[0]
			_expect(row.flow_kind == "market_sale" and row.commodity_id == sale.product_id and row.from_region_id == sale.from_region_id and row.to_region_id == sale.to_region_id and row.route_id == sale.route_id and is_equal_approx(row.last_active_world_effective, sale.settled_world_tick * 0.05) and row.delivered_units_band == "low", "public report matches the shipment's sale, route and settlement tick")
			_expect(row.flow_event_id != shipment.shipment_id and not row.has("shipment_id") and not row.has("seller_id") and not row.has("units") and not row.has("gross_cents"), "public event identity and volume preserve privacy")
			var duplicate := _reconstruct_settled_receipt(str(owner.get("_v076_commodity_session")), actor, sale)
			var result: Dictionary = owner.call("apply_standard_sale_receipt_batch", [duplicate])
			_expect(result.get("accepted") == true and result.get("applied_count") == 0 and result.get("replayed_count") == 1 and wallet.capture_checkpoint_v1() == end and core.trade.capture_checkpoint() == after, "replaying the same receipt adds no credit, GDP or route")
			print("INTEGRATED_COLD_SALE|", JSON.stringify({"route":row.route_id, "public_event":row.flow_event_id, "shipment_matches_reference":reference_matches, "band":row.delivered_units_band, "cents":total, "gdp_delta_cents":gdp, "dispatch":sale.dispatch_world_tick,"revision_at":before.next_quote_revision_tick,"arrival":sale.settled_world_tick}))
			return row
	_expect(false, "recovered shipment reached its buyer")
	return {}


func _check_compact_drawer(board: SpaceSyndicatePlanetBoard, sale: Dictionary) -> void:
	var screen := table.get_node("%V075GameScreen")
	# The old overlap occurs on the regular table view, not the planet-first layout.
	var layout: Node = screen.get("_planet_first_layout")
	layout.call("set_candidate_enabled", false)
	for frame in 6:
		await process_frame
	var drawer := screen.get("_central_public_action_arrangement") as Control
	var source := board.get_embedded_map_view() as SpaceSyndicatePlanetMapView
	source.focus_district(7)
	for frame in 42:
		await process_frame
	var menu := board.get_node("%GoodsFlowMenu") as MenuButton
	for i in range(2, menu.get_popup().item_count):
		if menu.get_popup().get_item_metadata(i) == GOODS_ID:
			menu.get_popup().index_pressed.emit(i)
	var handle := drawer.find_child("PublicArrangementDrawerHandle", true, false) as Button
	if handle.is_visible_in_tree():
		handle.pressed.emit()
	var pin := drawer.find_child("PopoutPin", true, false) as Button
	if not pin.button_pressed:
		pin.set_pressed_no_signal(true)
		pin.pressed.emit()
	for frame in 5:
		await process_frame
	var rect: Rect2 = drawer.call("drawer_global_rect")
	_expect(root.size == Vector2i(1280, 800) and rect.has_area(), "the drawer is expanded in the actual 1280 by 800 table")
	var ends: Array[Vector2] = []
	for id: String in [sale.from_region_id, sale.to_region_id]:
		var world: Variant = source.call("_region_center_for_public_id", id)
		if world == null:
			_expect(false, "region center missing: " + id)
			return
		var projection: Dictionary = source.call("_sceneized_world_projection", world)
		_expect(projection.visible, "route endpoint is on the visible globe: " + id)
		ends.append(source.get_global_transform_with_canvas() * (projection.position as Vector2))
	var middle := ends[0].lerp(ends[1], 0.5)
	_expect(not rect.has_point(ends[0]) and not rect.has_point(ends[1]) and not rect.has_point(middle), "the real route can be seen with the drawer pinned open")
	print("DRAWER_REAL_ROUTE|", JSON.stringify({"drawer":str(rect),"from":str(ends[0]),"to":str(ends[1]),"middle":str(middle),"viewport":str(root.get_visible_rect()),"window":str(root.size),"shown":drawer.is_visible_in_tree(),"planet_first":bool(layout.call("candidate_enabled"))}))
	await _capture("goods-flow-drawer-expanded")
	if not _failures.is_empty():
		return
	var picked: Array[int] = []
	var attempted: Array[String] = []
	var from_map := source.get_global_transform_with_canvas()
	source.district_selected.connect(func(index: int) -> void: picked.append(index))
	# The center has a facility badge. Try ordinary polygon space around it,
	# while verifying it still belongs to region 11 and is outside the drawer.
	for offset: Vector2 in [Vector2(0, 15), Vector2(14, 12), Vector2(-14, 12), Vector2(13, -13), Vector2(-13, -13), Vector2.ZERO]:
		var point := ends[1] + offset
		if rect.has_point(point) or int(source.call("_district_for_click_position", from_map.affine_inverse() * point)) != 10:
			continue
		var move := InputEventMouseMotion.new()
		move.position = point
		move.global_position = point
		root.push_input(move, true)
		await process_frame
		var hovered := root.gui_get_hovered_control()
		attempted.append("%s:%s" % [str(point), str(hovered.name) if hovered != null else "none"])
		for down: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			click.position = point
			click.global_position = point
			root.push_input(click, true)
			await process_frame
		if picked.has(10):
			break
	print("DRAWER_ROUTE_INPUT|", JSON.stringify({"attempted":attempted,"picked":picked,"expanded":(drawer.call("drawer_global_rect") as Rect2).has_area()}))
	# Selecting a region may hand focus back to the map and collapse the drawer.
	_expect(picked.has(10), "viewport click reaches region 11 from the expanded drawer state")


func _select_presale_goods_with_keys(filter: MenuButton) -> int:
	var popup := filter.get_popup()
	var selected := -1
	for index in range(2, popup.item_count):
		if popup.get_item_metadata(index) == GOODS_ID:
			selected = index
			break
	var previous := filter.find_prev_valid_focus()
	_expect(filter.is_visible_in_tree() and filter.focus_mode == Control.FOCUS_ALL
		and is_instance_valid(previous) and previous != filter and popup.is_item_checked(0) and selected >= 2,
		"keyboard filter starts hidden with the real catalog item and a Tab predecessor")
	if not _failures.is_empty():
		return -1
	previous.grab_focus()
	await _goods_filter_key(root, KEY_TAB)
	_expect(root.gui_get_focus_owner() == filter, "Tab reaches the standard table goods filter")
	if not _failures.is_empty():
		return -1
	await _goods_filter_key(root, KEY_ENTER)
	for frame in 12:
		if popup.visible:
			break
		await process_frame
	_expect(popup.visible and popup.get_focused_item() == 0, "Enter opens the native popup at the current off option")
	if not _failures.is_empty():
		return -1
	# Use the actual embedder's popup input dispatcher, as in the battle popup QA.
	var focus_trace: Array[int] = [popup.get_focused_item()]
	await _goods_filter_key(popup, KEY_HOME)
	focus_trace.append(popup.get_focused_item())
	for step in range(popup.item_count + 2):
		if popup.get_focused_item() == selected:
			break
		await _goods_filter_key(popup, KEY_DOWN)
		focus_trace.append(popup.get_focused_item())
	print("PRESALE_POPUP_KEY_ROUTE|", JSON.stringify({
		"route": "Input.parse_input_event_popup_window_id", "window": popup.get_window_id(),
		"embedded": popup.is_embedded(), "visible": popup.visible, "selected": selected, "focus": focus_trace,
	}))
	_expect(popup.visible and popup.get_focused_item() == selected, "arrow keys reach Dream Fragrance by catalog identity")
	if not _failures.is_empty():
		return -1
	var activations: Array[int] = []
	var observe := func(index: int) -> void: activations.append(index)
	popup.index_pressed.connect(observe)
	await _goods_filter_key(popup, KEY_ENTER)
	popup.index_pressed.disconnect(observe)
	for frame in 12:
		if not popup.visible:
			break
		await process_frame
	_expect(not popup.visible and popup.is_item_checked(selected) and activations == [selected], "Enter selects the item once through the native popup")
	return selected if _failures.is_empty() else -1


func _goods_filter_key(target: Window, code: Key) -> void:
	var target_id := target.get_window_id()
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.window_id = target_id
		key.keycode = code
		key.physical_keycode = code
		key.pressed = pressed
		if target is PopupMenu:
			Input.parse_input_event(key)
		else:
			target.push_input(key, true)
		await process_frame


func _has_filtered_public_sale(view: SpaceSyndicatePlanetMapView, row: Dictionary) -> bool:
	for marker: Dictionary in view.trade_route_markers:
		if marker.flow_event_id == row.flow_event_id and marker.product == row.commodity_id \
				and marker.from_region_id == row.from_region_id and marker.to_region_id == row.to_region_id \
				and marker.delivered_units_band == row.delivered_units_band:
			return true
	return false
