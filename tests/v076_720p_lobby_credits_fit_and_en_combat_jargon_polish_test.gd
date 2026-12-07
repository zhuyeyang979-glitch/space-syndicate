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
		push_error("M34_CONTRACT_FAIL: " + label)


func _wait(n: int = 4) -> void:
	for _i in range(n):
		await process_frame


func _set_lang(menu: Node, lang: String) -> void:
	var cur: Dictionary = (menu.call("get_presentation_settings_snapshot") as Dictionary).duplicate(true)
	cur["language"] = lang
	cur["reduced_motion"] = true
	menu.call("_on_commercial_settings_changed", cur)
	await _wait(5)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)

	var main := MAIN.instantiate()
	root.add_child(main)
	await _wait(8)

	var menu := main.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var scroll := main.find_child("MenuContentScroll", true, false) as ScrollContainer
	_expect(scroll != null, "MenuContentScroll present")

	# 1. Window title live EN <-> ZH sync
	await _set_lang(menu, "en")
	_expect(root.title == "Space Syndicate", "EN window title is Space Syndicate: " + root.title)
	await _set_lang(menu, "zh-Hans")
	_expect(root.title == "太空辛迪加", "ZH window title is 太空辛迪加: " + root.title)
	await _set_lang(menu, "en")

	# 2. Main Menu Lobby fits cleanly in 1280x720 with ZERO vertical scroll overflow
	menu.open_root_menu()
	await _wait(6)
	var vbar := scroll.get_v_scroll_bar()
	var lobby_overflow := vbar.max_value - vbar.page
	_expect(not vbar.visible or lobby_overflow <= 1.0, "1280x720 Main Menu Lobby has 0 vertical scrollbar overflow (vis=%s max=%.1f page=%.1f)" % [str(vbar.visible), vbar.max_value, vbar.page])
	var vp := root.get_visible_rect()
	for label_text in ["Your First Game", "New Game", "Card Library", "Rules", "Settings", "Credits", "Quit Game"]:
		var found := false
		for n in main.find_children("*", "Button", true, false):
			var b := n as Button
			if b.is_visible_in_tree() and b.atr(b.text).strip_edges() == label_text:
				found = vp.encloses(b.get_global_rect())
				break
		_expect(found, "1280x720 Lobby button fully visible inside viewport: " + label_text)

	# 3. Credits Modal at 1280x720 has ZERO outer scrollbar (no double vertical scrollbars!)
	menu.call("_open_credits")
	await _wait(6)
	var credits_overflow := vbar.max_value - vbar.page
	_expect(not vbar.visible or credits_overflow <= 1.0, "1280x720 Credits Modal has 0 outer scrollbar overflow (vis=%s max=%.1f page=%.1f)" % [str(vbar.visible), vbar.max_value, vbar.page])
	var credits_tabs := main.find_child("CreditsTabs", true, false) as TabContainer
	_expect(credits_tabs != null and vp.encloses(credits_tabs.get_global_rect()), "1280x720 CreditsTabs fully enclosed in viewport")

	# 3b. Settings Modal at 1280x720 fits Apply button & status 100% above the fold with ZERO scrollbar overflow
	menu.call("_open_settings")
	await _wait(6)
	var settings_overflow := vbar.max_value - vbar.page
	_expect(not vbar.visible or settings_overflow <= 1.0, "1280x720 Settings Modal has 0 scrollbar overflow (vis=%s max=%.1f page=%.1f)" % [str(vbar.visible), vbar.max_value, vbar.page])
	var apply_btn := main.find_child("ApplySettingsButton", true, false) as Button
	var settings_status := main.find_child("SettingsStatus", true, false) as Label
	_expect(apply_btn != null and apply_btn.is_visible_in_tree() and vp.encloses(apply_btn.get_global_rect()), "1280x720 Settings Apply button fully enclosed inside viewport")
	_expect(settings_status != null and settings_status.is_visible_in_tree() and vp.encloses(settings_status.get_global_rect()), "1280x720 Settings status label fully enclosed inside viewport")

	# 4. EN combat & commodity jargon polish (no "damage budget" or "authoritative" leaks)
	var assault_en := TranslationServer.translate("区域总伤害预算已分配", &"public_action_feed")
	var trample_en := TranslationServer.translate("践踏伤害预算 %d", &"public_action_feed") % 4
	var comm_en := TranslationServer.translate("商品配置等待权威结算，尚未确认生效")
	var tip_en := TranslationServer.translate("选择一个含敌方设施的地区，按固定总伤害预算攻击")
	_expect(assault_en == "Region assault damage dealt" and not assault_en.to_lower().contains("budget"), "EN region assault callout free of budget jargon: " + assault_en)
	_expect(trample_en == "Trample damage pool: 4" and not trample_en.to_lower().contains("budget"), "EN trample callout free of budget jargon: " + trample_en)
	_expect(comm_en == "Commodity setup pending batch resolution" and not comm_en.to_lower().contains("authoritative"), "EN commodity pending text free of authoritative jargon: " + comm_en)
	_expect(not tip_en.to_lower().contains("budget"), "EN military region assault tooltip free of budget jargon: " + tip_en)

	print("M34_720P_LOBBY_CREDITS_AND_JARGON_RESULT|", JSON.stringify({"checks": _checks, "failures": _failures}))
	main.queue_free()
	await _wait(2)
	quit(0 if _failures.is_empty() else 1)
