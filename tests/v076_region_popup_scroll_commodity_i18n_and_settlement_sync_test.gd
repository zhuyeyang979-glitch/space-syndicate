extends SceneTree

const MAIN := preload("res://scenes/main.tscn")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M29_POPUP_SCROLL_COMMODITY_SETTLEMENT_FAIL: " + label)


func _has_cjk(s: String) -> bool:
	for i in range(s.length()):
		var cp := s.unicode_at(i)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			return true
	return false


func _set_lang(menu: Node, lang: String) -> void:
	var cur: Dictionary = (menu.call("get_presentation_settings_snapshot") as Dictionary).duplicate(true)
	cur["language"] = lang
	cur["reduced_motion"] = true
	menu.call("_on_commercial_settings_changed", cur)
	for _i in range(6):
		await process_frame


func _dismiss_coach(screen: Control) -> void:
	var coach := screen.get("_coach_marks") as Node
	if coach != null:
		var skip := coach.find_child("CoachSkipAll", true, false) as Button
		if is_instance_valid(skip) and skip.is_visible_in_tree():
			skip.pressed.emit()
			for _i in range(4):
				await process_frame


func _visible_cjk_in(container: Control) -> Array[String]:
	var leaks: Array[String] = []
	if not is_instance_valid(container):
		return leaks
	for n in container.find_children("*", "Control", true, false):
		var c := n as Control
		if not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		var txt := ""
		if c is Label:
			txt = c.atr((c as Label).text)
		elif c is Button:
			txt = c.atr((c as Button).text)
		elif c is RichTextLabel:
			txt = c.atr((c as RichTextLabel).get_parsed_text())
		if not txt.is_empty() and _has_cjk(txt):
			leaks.append("%s='%s'" % [c.name, txt.replace("\n", " ").left(80)])
	return leaks


func _run() -> void:
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	var main := MAIN.instantiate()
	root.add_child(main)
	for _i in range(8):
		await process_frame
	var menu := main.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var flow := main.get_node("%V075RuntimeComposition")
	var screen := main.get_node("%V075GameScreen") as Control

	await _set_lang(menu, "en")
	flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {
		"player_count": 4,
		"seed": 900626427,
		"map_seed": 900626427,
		"region_count": 24,
		"geography_complexity": "STANDARD",
		"land_ocean_profile": "BALANCED",
		"standard_economic_mode": "commodity_chain_candidate_v1",
	}))
	for _i in range(18):
		await process_frame
	menu.call("close_to_table")
	await create_timer(0.6).timeout
	for _i in range(8):
		await process_frame
	await _dismiss_coach(screen)
	flow.set_process(false)

	# 1. Verify 24-region drag target popup fits strictly inside 1280x800 via bounded ScrollContainer
	var reg_popup := screen.get("_region_popup") as Control
	var hand_rail := screen.get_node_or_null("%HandRail") as Control
	var first_payload: Dictionary = {}
	if hand_rail != null:
		for ch in hand_rail.get_children():
			if ch is V075InteractiveCardFace and ch.is_visible_in_tree():
				first_payload = ch.call("payload") as Dictionary
				break
	_expect(not first_payload.is_empty(), "Found first hand facility card")
	if not first_payload.is_empty():
		screen.call("_on_central_card_drop_requested", first_payload)
		for _i in range(6):
			await process_frame
		var panel := reg_popup.get_node("Center/Panel") as Control
		var close_btn := reg_popup.find_child("RegionPopupClose", true, false) as Control
		var scroll := reg_popup.find_child("RegionPopupChoicesScroll", true, false) as ScrollContainer
		var panel_rect := panel.get_global_rect()
		var close_rect := close_btn.get_global_rect()
		_expect(scroll != null and scroll.is_visible_in_tree(), "RegionPopupChoicesScroll wraps target choices")
		_expect(panel_rect.position.y >= 0.0 and panel_rect.end.y <= 800.0, "24-region RegionPopup stays inside 800px viewport: %s" % str(panel_rect))
		_expect(close_rect.end.y <= 800.0, "RegionPopupClose button stays reachable inside 800px viewport: %s" % str(close_rect))
		# Switch EN -> ZH while card selected & drag popup open: verify action_status switches live!
		await _set_lang(menu, "zh-Hans")
		var action_status := screen.get("_action_status") as Label
		_expect(action_status != null and _has_cjk(action_status.text) and not action_status.text.contains("selected"), "Selected card action_status switches live to ZH: '%s'" % (action_status.text if action_status else ""))
		await _set_lang(menu, "en")
		_expect(action_status != null and not _has_cjk(action_status.text), "Selected card action_status switches live back to EN: '%s'" % (action_status.text if action_status else ""))
		reg_popup.visible = false
		for _i in range(4):
			await process_frame

	# 2. Acquire real Commodity card & verify Commodity Action Popup EN localization + live EN -> ZH -> EN sync + Deck Lifecycle recent event live sync
	var snap := screen.get("_v075_snapshot") as Dictionary
	var own_items: Array = ((snap.get("unified_track", {}) as Dictionary).get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array
	var comm_item: Dictionary = {}
	for it_v in own_items:
		if it_v is Dictionary and str((it_v as Dictionary).get("card_kind", "")) == "commodity_card":
			comm_item = (it_v as Dictionary).duplicate(true)
			break
	_expect(not comm_item.is_empty(), "Found claimable commodity card on unified track")
	if not comm_item.is_empty():
		flow.set_process(true)
		screen.call("_on_track_card_activated", comm_item)
		for _i in range(6):
			await process_frame
		var confirm_btn := screen.get("_current_action_confirm") as Button
		if confirm_btn != null and not confirm_btn.disabled:
			confirm_btn.pressed.emit()
		await create_timer(0.4).timeout
		for _i in range(12):
			await process_frame
		flow.set_process(false)
	var snap2 := screen.get("_v075_snapshot") as Dictionary
	var inv: Array = ((snap2.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary).get("commodity_inventory", []) as Array
	_expect(not inv.is_empty(), "Acquired commodity entered commodity_inventory")
	if not inv.is_empty() and inv[0] is Dictionary:
		screen.set("_selected_commodity_item", (inv[0] as Dictionary).duplicate(true))
		screen.set("_current_action_mode", "commodity_info")
		screen.call("_render_commodity_action_popup")
		for _i in range(6):
			await process_frame
		var en_leaks := _visible_cjk_in(reg_popup)
		_expect(en_leaks.is_empty(), "Commodity Action Popup has 0 CJK leaks in EN: %s" % str(en_leaks))
		var body_en := (screen.get("_region_popup_body") as RichTextLabel).get_parsed_text()
		_expect(body_en.contains("Commodity") and body_en.contains("Warehouse"), "Commodity Action Popup body translated to EN: '%s'" % body_en.left(120))
		await _set_lang(menu, "zh-Hans")
		var title_zh := (screen.get("_region_popup_title") as Label).text
		var body_zh := (screen.get("_region_popup_body") as RichTextLabel).get_parsed_text()
		_expect(title_zh == "安装商品", "Commodity Action Popup title switches live to ZH: '%s'" % title_zh)
		_expect(body_zh.contains("仓库") and not body_zh.contains("Warehouse"), "Commodity Action Popup body switches live to ZH")
		var merge_heading_en_leak := false
		for n in (screen.get("_region_popup_choices") as Control).get_children():
			if n is Label and (n as Label).text == "Merge goods":
				merge_heading_en_leak = true
		_expect(not merge_heading_en_leak, "Commodity Merge heading updates live to ZH (no 'Merge goods' leak)")
		var deck_pres := screen.get("_deck_lifecycle_presentation") as Control
		var recent_lbl := deck_pres.find_child("RecentDeckEvent", true, false) as Label if deck_pres else null
		if recent_lbl == null and deck_pres != null:
			recent_lbl = deck_pres.get("_recent_event") as Label
		_expect(recent_lbl != null and not recent_lbl.text.contains("Claimed") and not recent_lbl.text.contains("Inventory"), "Deck lifecycle recent event switches live to ZH: '%s'" % (recent_lbl.text if recent_lbl else ""))
		await _set_lang(menu, "en")
		var en_leaks_after := _visible_cjk_in(reg_popup)
		_expect(en_leaks_after.is_empty(), "Commodity Action Popup has 0 CJK leaks after ZH->EN live switch: %s" % str(en_leaks_after))
		_expect(recent_lbl != null and not _has_cjk(recent_lbl.text), "Deck lifecycle recent event switches live back to EN: '%s'" % (recent_lbl.text if recent_lbl else ""))
		reg_popup.visible = false
		for _i in range(4):
			await process_frame

	# 3. Verify Commodity Merge Popup heading switches live EN -> ZH -> EN
	var goods_tab := screen.get("_commodity_hand_tab_button") as Button
	if goods_tab != null:
		goods_tab.pressed.emit()
		for _i in range(4):
			await process_frame
	screen.call("_request_merge")
	for _i in range(6):
		await process_frame
	_expect(_visible_cjk_in(reg_popup).is_empty(), "Commodity Merge Popup has 0 CJK in EN")
	await _set_lang(menu, "zh-Hans")
	var merge_title_zh := ""
	var choices := screen.get("_region_popup_choices") as Control
	if choices != null and choices.get_child_count() > 0 and choices.get_child(0) is Label:
		merge_title_zh = (choices.get_child(0) as Label).text
	_expect(merge_title_zh == "商品合成", "Commodity Merge Popup sub-heading switches live to '商品合成': '%s'" % merge_title_zh)
	await _set_lang(menu, "en")
	_expect(_visible_cjk_in(reg_popup).is_empty(), "Commodity Merge Popup has 0 CJK after ZH->EN live switch")
	reg_popup.visible = false

	# 4. Verify OwnCommodityResult in FinalSettlementOverlay switches live EN -> ZH -> EN
	var viewer_id := str((screen.get("_v075_snapshot") as Dictionary).get("viewer_id", ""))
	var mock_settlement := {
		"settlement_id": "m29.test.settlement",
		"winner_player_id": "ai.2",
		"winner_display_name": "AI 2",
		"standings": [
			{"rank": 1, "player_id": "ai.2", "display_name": "AI 2", "public_order_index": 2, "facility_count": 12, "asset_total": 10},
			{"rank": 2, "player_id": viewer_id, "display_name": "指挥官", "public_order_index": 0, "facility_count": 4, "asset_total": 8, "controlled_region_count": 2},
		],
	}
	screen.call("present_final_settlement", mock_settlement)
	screen.call("_show_local_commodity_result", mock_settlement)
	for _i in range(4):
		await process_frame
	var own_comm := (screen.get("_settlement_standings") as Control).get_node_or_null("OwnCommodityResult") as Label
	_expect(own_comm != null and not _has_cjk(own_comm.text) and own_comm.text.contains("GDP"), "OwnCommodityResult starts in EN: '%s'" % (own_comm.text if own_comm else ""))
	await _set_lang(menu, "zh-Hans")
	_expect(own_comm != null and _has_cjk(own_comm.text) and own_comm.text.contains("本席累计商品 GDP"), "OwnCommodityResult switches live to ZH: '%s'" % (own_comm.text if own_comm else ""))
	await _set_lang(menu, "en")
	_expect(own_comm != null and not _has_cjk(own_comm.text) and own_comm.text.contains("GDP"), "OwnCommodityResult switches live back to EN: '%s'" % (own_comm.text if own_comm else ""))

	main.queue_free()
	for _i in range(4):
		await process_frame

	print("V076_POPUP_SCROLL_COMMODITY_SETTLEMENT|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
