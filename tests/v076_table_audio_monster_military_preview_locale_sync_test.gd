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
		push_error("M30_AUDIO_MONSTER_PREVIEW_FAIL: " + label)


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


func _sfx_count(audio_host: Node) -> int:
	var dbg := audio_host.call("debug_snapshot") as Dictionary
	return int((dbg.get("sfx", {}) as Dictionary).get("play_count", 0))


func _run() -> void:
	root.size = Vector2i(1366, 768)
	root.content_scale_size = Vector2i(1366, 768)
	var main := MAIN.instantiate()
	root.add_child(main)
	for _i in range(8):
		await process_frame
	var menu := main.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var flow := main.get_node("%V075RuntimeComposition")
	var screen := main.get_node("%V075GameScreen") as Control
	var audio_host := screen.find_child("CommercialAudioPresentationHost", true, false) as Node

	await _set_lang(menu, "en")

	# 1. Map Preview RegionPopup localized in EN and switches live EN -> ZH -> EN
	var reg_popup := screen.get("_region_popup") as Control
	var reg_body := screen.get("_region_popup_body") as RichTextLabel
	screen.call("_render_preview_region_popup", "region.01")
	for _i in range(5):
		await process_frame
	var preview_en := reg_body.get_parsed_text()
	_expect(not _has_cjk(preview_en) and preview_en.contains("Facility Slots") and preview_en.contains("Map Preview"), "Map preview RegionPopup renders in EN: '%s'" % preview_en.replace("\n", " "))
	await _set_lang(menu, "zh-Hans")
	var preview_zh := reg_body.get_parsed_text()
	_expect(preview_zh.contains("设施槽") and preview_zh.contains("地图预览") and not preview_zh.contains("Map Preview"), "Map preview RegionPopup switches live to ZH: '%s'" % preview_zh.replace("\n", " "))
	await _set_lang(menu, "en")
	var preview_en2 := reg_body.get_parsed_text()
	_expect(not _has_cjk(preview_en2) and preview_en2.contains("Map Preview"), "Map preview RegionPopup switches live back to EN: '%s'" % preview_en2.replace("\n", " "))
	reg_popup.visible = false

	# 2. Start match and verify tactile table button SFX coverage
	flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {
		"player_count": 4, "seed": 900626427, "map_seed": 900626427, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	}))
	for _i in range(18):
		await process_frame
	menu.call("close_to_table")
	await create_timer(0.5).timeout
	for _i in range(8):
		await process_frame
	await _dismiss_coach(screen)
	flow.set_process(false)

	_expect(audio_host != null, "CommercialAudioPresentationHost found on V075GameScreen")
	if audio_host != null:
		var bound_n := int(audio_host.get("_bound_menu_button_count"))
		_expect(bound_n > 60, "Audio host bound both menu/overlays AND table shell buttons (bound=%d)" % bound_n)
		var before_tab := _sfx_count(audio_host)
		var goods_tab := screen.get("_commodity_hand_tab_button") as Button
		_expect(goods_tab != null, "Goods tab button exists")
		if goods_tab != null:
			goods_tab.mouse_entered.emit()
			goods_tab.pressed.emit()
			for _i in range(4):
				await process_frame
		var after_tab := _sfx_count(audio_host)
		_expect(after_tab >= before_tab + 2, "Table Goods tab hover+click triggers tactile SFX (delta=%d)" % (after_tab - before_tab))
		var close_btn := reg_popup.find_child("RegionPopupClose", true, false) as Button
		var before_close := _sfx_count(audio_host)
		if close_btn != null:
			close_btn.pressed.emit()
			for _i in range(3):
				await process_frame
		var after_close := _sfx_count(audio_host)
		_expect(after_close > before_close, "RegionPopupClose click triggers tactile cancel SFX (delta=%d)" % (after_close - before_close))

	# 3. Monster Pre-Bind Mode Popup EN -> ZH -> EN live switch
	var monster_payload := {
		"instance_id": "m30.monster.probe",
		"definition_id": "monster.energy.rank_1",
		"primary_color": "energy",
	}
	screen.call("_render_monster_card_mode_popup", monster_payload, false)
	for _i in range(5):
		await process_frame
	var m_title := screen.get("_region_popup_title") as Label
	var m_choices := screen.get("_region_popup_choices") as Control
	_expect(m_title.text == "Choose a Monster Action" and not _has_cjk(reg_body.get_parsed_text()), "Monster Mode Popup renders cleanly in EN: '%s'" % m_title.text)
	await _set_lang(menu, "zh-Hans")
	var m_body_zh := reg_body.get_parsed_text()
	var first_choice_zh := (m_choices.get_child(0) as Label).text if m_choices.get_child_count() > 0 and m_choices.get_child(0) is Label else ""
	_expect(m_title.text == "怪兽牌 · 预绑定模式" and m_body_zh.contains("可用模式") and not m_body_zh.contains("Actions available"), "Monster Mode Popup body switches live to ZH: '%s'" % m_body_zh.replace("\n", " "))
	_expect(first_choice_zh.contains("当前不可用") and not first_choice_zh.contains("Unavailable"), "Monster Mode Popup choice rows switch live to ZH: '%s'" % first_choice_zh)
	await _set_lang(menu, "en")
	var m_body_en2 := reg_body.get_parsed_text()
	var first_choice_en2 := (m_choices.get_child(0) as Label).text if m_choices.get_child_count() > 0 and m_choices.get_child(0) is Label else ""
	_expect(m_title.text == "Choose a Monster Action" and not _has_cjk(m_body_en2) and first_choice_en2.contains("Unavailable"), "Monster Mode Popup switches live back to EN cleanly: '%s'" % first_choice_en2)

	# 4. Verify closing popup clears monster payload state
	screen.call("_on_region_popup_closed_for_action")
	_expect(str(screen.get("_monster_mode_popup_card_id")).is_empty(), "Closing RegionPopup clears _monster_mode_popup_card_id")

	main.queue_free()
	for _i in range(4):
		await process_frame

	print("V076_TABLE_AUDIO_MONSTER_PREVIEW_LOCALE|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
