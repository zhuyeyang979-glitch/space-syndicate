extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const CardUIScene := preload("res://scenes/CardUI.tscn")
const PlayerActionFeedback := preload("res://scripts/ui/v076/v076_player_action_feedback.gd")
const ReadableDetail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M7_FAIL: " + label)


func _has_cjk(s: String) -> bool:
	for i in range(s.length()):
		var cp := s.unicode_at(i)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			return true
	return false


func _drain(flow: Node) -> void:
	for _i in range(10):
		while flow.call("_v076_projection_barrier_active"):
			flow.call("_drain_one_v076_projection_event")
		await process_frame


func _test_bilingual_feedback_table() -> void:
	TranslationServer.set_locale("en")
	var sample_reasons: Array[Array] = [
		["track_item_not_claimable", false, "track.acquire"],
		["fixed_purchase_credit_unavailable", false, "track.acquire"],
		["participant_prepare_rejected.commodity_slot.commodity_inventory_full", false, "track.acquire"],
		["available_unreserved_assets_insufficient", false, "card.queue"],
		["submission_locked_with_full_asset_reservation", true, "submission.lock"],
		["normal_card_purchased_to_discard", true, "track.acquire"],
		["commodity_claimed", true, "track.acquire"],
		["queued_action_removed", true, "queue.remove"],
		["v076_production_military_card_already_dispatched", false, "combat.military_mission.select"],
		["future_unknown_code", false, "track.acquire"],
	]
	for entry in sample_reasons:
		var reason := str(entry[0])
		var accepted := bool(entry[1])
		var kind := str(entry[2])
		var canonical := PlayerActionFeedback.text_for_reason(reason, accepted, kind)
		var translated := TranslationServer.translate(canonical)
		_expect(not translated.is_empty() and not _has_cjk(translated), "EN feedback translates cleanly: " + reason)
		_expect(translated != canonical, "EN feedback differs from Chinese source: " + reason)
	var combat_fmt := TranslationServer.translate("公开怪兽 %d · 所有者技能源 %d", &"combat_status") % [0, 0]
	_expect(not _has_cjk(combat_fmt) and combat_fmt.length() <= 22, "EN compact combat status fits without ellipsis: " + combat_fmt)

	TranslationServer.set_locale("zh-Hans")
	var zh_claim := TranslationServer.translate(PlayerActionFeedback.text_for_reason("track_item_not_claimable", false, "track.acquire"))
	_expect(zh_claim == "这张卡暂时不能领取，请选择其他卡牌。", "ZH feedback preserves exact Chinese text")


func _test_narrow_starter_card_keeps_footer() -> void:
	TranslationServer.set_locale("en")
	var host := Control.new()
	host.size = Vector2(300, 300)
	root.add_child(host)
	var card := CardUIScene.instantiate() as Control
	card.custom_minimum_size = Vector2(112, 134)
	card.size = Vector2(112, 134)
	host.add_child(card)
	card.call("set_card_data", {
		"name": "商业工厂",
		"type": "起始设施牌",
		"cost": "免费",
		"rank": "I",
		"effect": "建造或修复",
		"starter_face_effect": "装同色商品可生产",
		"presentation": "dock_mini",
		"accent": Color("#c084fc"),
		"chips": ["可出牌"],
	})
	for _i in range(4):
		await process_frame
	var name_lbl := card.find_child("NameLabel", true, false) as Label
	var type_lbl := card.find_child("TypeLabel", true, false) as Label
	_expect(is_instance_valid(name_lbl) and name_lbl.is_visible_in_tree(), "narrow Commerce Factory title is visible")
	_expect(is_instance_valid(type_lbl) and type_lbl.is_visible_in_tree(), "narrow Commerce Factory keeps Starter footer visible")
	_expect(name_lbl.get_theme_font_size("font_size") >= 11, "narrow starter title keeps >=11px readable floor")
	host.queue_free()
	await process_frame


func _test_live_screen_modal_dock_and_detail() -> void:
	var table: Node = MainScene.instantiate()
	root.add_child(table)
	current_scene = table
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	for _i in range(6):
		await process_frame
	var menu: Node = table.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var flow: Node = table.get_node("%V075RuntimeComposition")
	var screen: Control = table.get_node("%V075GameScreen") as Control
	menu.call("_on_commercial_settings_changed", {"language": "en"})
	for _i in range(3):
		await process_frame

	flow.set_process(false)
	flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {
		"player_count": 4, "seed": 900626427, "map_seed": 900626427, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"
	}))
	await _drain(flow)
	menu.call("close_to_table")
	var loading := table.get_node_or_null("V075NewGameLoadingOverlay") as Control
	if loading != null:
		loading.visible = false
	for _i in range(4):
		await process_frame

	for panel_path: String in ["OverlayLayer/RegionPopup/Center/Panel", "OverlayLayer/SettlementOverlay/Center/Panel"]:
		var panel := screen.get_node_or_null(panel_path) as PanelContainer
		_expect(is_instance_valid(panel), "modal panel exists: " + panel_path)
		if is_instance_valid(panel):
			var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
			_expect(sb != null and sb.content_margin_left >= 20.0 and sb.content_margin_top >= 16.0, "modal panel has comfortable inner padding: " + panel_path)
	var body := screen.find_child("RegionPopupBody", true, false) as RichTextLabel
	_expect(is_instance_valid(body) and body.custom_minimum_size.y <= 1.0, "RegionPopupBody removes dead vertical min-height gap")
	for btn_name: String in ["RegionPopupClose", "SettlementClose"]:
		var btn := screen.find_child(btn_name, true, false) as Button
		_expect(is_instance_valid(btn) and btn.get_theme_stylebox("normal") is StyleBoxFlat, "modal close button uses styled StyleBoxFlat: " + btn_name)

	var details := screen.find_child("CurrentActionDetails", true, false) as Label
	_expect(is_instance_valid(details) and details.get_theme_font_size("font_size") == 11, "CurrentActionDetails uses compact 11px font for unclipped 3-line readability")

	var dock_title := screen.find_child("DockTitle", true, false) as Label
	_expect(is_instance_valid(dock_title), "DockTitle exists")
	if is_instance_valid(dock_title) and dock_title.size.x < 56.0:
		_expect(is_equal_approx(dock_title.self_modulate.a, 0.0), "squeezed DockTitle hides 1-char stub cleanly")

	var hand_rail := screen.find_child("HandRail", true, false) as Control
	var first_hand := hand_rail.get_child(0) as Control if hand_rail != null and hand_rail.get_child_count() > 0 else null
	_expect(first_hand != null, "hand rail has starter cards")
	if first_hand != null:
		first_hand.call("open_readable_detail")
		for _i in range(3):
			await process_frame
		var detail_panel := ReadableDetail.active_for(first_hand)
		_expect(is_instance_valid(detail_panel) and detail_panel.is_visible_in_tree(), "ReadableCardDetail opens on live table")
		if is_instance_valid(detail_panel):
			var detail_body := detail_panel.find_child("ReadableCardDetailBody", true, false) as Label
			_expect(is_instance_valid(detail_body) and detail_body.get_theme_font_size("font_size") == 13, "ReadableCardDetail body uses 13px compact readable size")
			_expect(not _has_cjk(detail_body.text), "ReadableCardDetail body has zero untranslated CJK in EN")
			ReadableDetail.close_for(first_hand)

	var action_status := screen.find_child("ActionStatus", true, false) as Label
	_expect(is_instance_valid(action_status), "ActionStatus exists")
	if is_instance_valid(action_status):
		action_status.text = PlayerActionFeedback.text_for_reason("track_item_not_claimable", false, "track.acquire")
		var rendered := action_status.atr(action_status.text)
		_expect(not _has_cjk(rendered) and rendered.contains("cannot be claimed"), "ActionStatus auto-translates PlayerActionFeedback in EN: " + rendered)

	table.queue_free()
	current_scene = null
	for _i in range(4):
		await process_frame


func _run() -> void:
	_test_bilingual_feedback_table()
	await _test_narrow_starter_card_keeps_footer()
	await _test_live_screen_modal_dock_and_detail()
	print("V076_LIVE_POPUPS_FEEDBACK_POLISH_CONTRACT|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
