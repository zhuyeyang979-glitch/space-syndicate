extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const CardUIScene := preload("res://scenes/CardUI.tscn")
const CandidateCommodityText := preload("res://scripts/ui/v076/v076_candidate_commodity_player_text.gd")
const WeatherMapOverlay := preload("res://scripts/ui/weather/weather_map_overlay.gd")
const ReadableCardDetail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M33_CONTRACT_FAIL: " + label)


func _has_cjk(s: String) -> bool:
	for i in range(s.length()):
		var cp := s.unicode_at(i)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			return true
	return false


func _wait(n: int = 3) -> void:
	for _i in range(n):
		await process_frame


func _run() -> void:
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	TranslationServer.set_locale("en")

	var main := MAIN.instantiate()
	root.add_child(main)
	await _wait(6)
	var screen := main.get_node("%V075GameScreen") as Control

	# 1. Flying deck transition card proxy in EN (no raw CJK, no dev jargon, no fallback chip leaks)
	var deck := screen.get("_deck_lifecycle_presentation") as Node
	_expect(deck != null, "Live V075GameScreen exposes _deck_lifecycle_presentation")
	if deck != null:
		var proxy := deck.call("_build_card_proxy", {
			"card_definition_id": "facility.factory.commerce.rank_1",
			"primary_color": "commerce",
			"level": 1,
			"card_kind": "normal_card",
		}) as Control
		root.add_child(proxy)
		await _wait(2)
		var proxy_leaks: Array[String] = []
		for node in proxy.find_children("*", "Control", true, false):
			var c := node as Control
			if not c.is_visible_in_tree():
				continue
			var txt := ""
			if c is Label:
				txt = c.atr((c as Label).text)
			if not txt.is_empty() and _has_cjk(txt):
				proxy_leaks.append(c.name + "=" + txt)
			if not c.tooltip_text.is_empty() and _has_cjk(c.atr(c.tooltip_text)):
				proxy_leaks.append(c.name + ".tt=" + c.atr(c.tooltip_text))
		_expect(proxy_leaks.is_empty() and not _has_cjk(proxy.tooltip_text), "EN flying deck transition proxy has 0 CJK & 0 dev jargon leaks: " + str(proxy_leaks))
		proxy.queue_free()

	# 2. CardUI fallback keyword chips in EN vs ZH (no collision with Pin, no raw color keys)
	var card_ui := CardUIScene.instantiate() as Control
	root.add_child(card_ui)
	card_ui.call("set_card_data", {
		"name": "商业市场",
		"route": "commerce",
		"target": "区域",
		"persistent": true,
		"effect": "建造市场",
	})
	await _wait(2)
	var entries_en: Array = card_ui.call("_card_keyword_entries")
	var joined_en := JSON.stringify(entries_en)
	_expect(not _has_cjk(joined_en), "CardUI fallback keyword chips have 0 CJK in EN: " + joined_en)
	_expect(joined_en.contains("Persistent") and not joined_en.contains("\"Pin\""), "CardUI persistent chip translates to Persistent (not Pin): " + joined_en)
	_expect(joined_en.contains("No gate") and joined_en.contains("Commerce"), "CardUI fallback chips localize gate & industry color in EN: " + joined_en)
	TranslationServer.set_locale("zh_Hans")
	var entries_zh: Array = card_ui.call("_card_keyword_entries")
	var joined_zh := JSON.stringify(entries_zh)
	_expect(joined_zh.contains("固定") and joined_zh.contains("免门槛") and joined_zh.contains("用途：商业"), "CardUI fallback chips stay clean ZH in zh_Hans: " + joined_zh)
	card_ui.queue_free()

	# 3. Normal Hand Card Synthesis labels & Track Commodity Public Name in EN & ZH
	TranslationServer.set_locale("en")
	var starter_card := {
		"primary_color": "life",
		"definition_id": "facility.factory.life.rank_1",
		"card_type": "facility.factory",
		"level": 1,
		"origin_class": V075CardDefinitionRegistry.ORIGIN_STARTER,
	}
	var std_card := starter_card.duplicate()
	std_card["origin_class"] = "standard"
	var merge_starter_en := str(screen.call("_normal_merge_card_label", starter_card))
	var merge_std_en := str(screen.call("_normal_merge_card_label", std_card))
	var track_comm_en := str(screen.call("_track_item_public_name", {"card_kind": "commodity_card", "primary_color": "life"}))
	_expect(merge_starter_en == "Life Factory · L1 · Starter", "EN normal merge starter card label: " + merge_starter_en)
	_expect(merge_std_en == "Life Factory · L1 · Standard", "EN normal merge standard card label: " + merge_std_en)
	_expect(not _has_cjk(track_comm_en) and track_comm_en.contains("Life"), "EN track commodity public name localized: " + track_comm_en)
	TranslationServer.set_locale("zh_Hans")
	var merge_starter_zh := str(screen.call("_normal_merge_card_label", starter_card))
	var track_comm_zh := str(screen.call("_track_item_public_name", {"card_kind": "commodity_card", "primary_color": "life"}))
	_expect(merge_starter_zh == "生命工厂 · L1 · 初始牌", "ZH normal merge card label preserved byte-exact: " + merge_starter_zh)
	_expect(track_comm_zh == "生命商品", "ZH track commodity public name preserved byte-exact: " + track_comm_zh)

	# 4. Candidate Commodity Player Text in EN & ZH (both confirmed rates & unconfirmed fallback)
	TranslationServer.set_locale("en")
	var cand_ok_en := CandidateCommodityText.for_authorized_card({
		"commodity_id": "commodity.dream_fragrance.rank_1",
		"card_kind": "commodity_card",
		"primary_color": "commerce",
		"level": 1,
	}, true)
	var cand_unconf_en := CandidateCommodityText.for_authorized_card({
		"commodity_id": "commodity.dream_fragrance.rank_1",
		"card_kind": "commodity_card",
		"primary_color": "invalid_color",
		"level": 1,
	}, true)
	_expect(bool(cand_ok_en.get("rates_confirmed", false)) and not _has_cjk(str(cand_ok_en.get("short_effect", ""))) and not _has_cjk(str(cand_ok_en.get("full_effect", ""))), "EN confirmed candidate commodity text has 0 CJK: " + str(cand_ok_en.get("short_effect", "")))
	_expect(not _has_cjk(str(cand_unconf_en.get("short_effect", ""))) and not _has_cjk(str(cand_unconf_en.get("full_effect", ""))), "EN unconfirmed candidate commodity text has 0 CJK: " + str(cand_unconf_en.get("short_effect", "")))
	TranslationServer.set_locale("zh_Hans")
	var cand_ok_zh := CandidateCommodityText.for_authorized_card({
		"commodity_id": "commodity.dream_fragrance.rank_1",
		"card_kind": "commodity_card",
		"primary_color": "commerce",
		"level": 1,
	}, true)
	_expect(str(cand_ok_zh.get("short_effect", "")).begins_with("候选：产 "), "ZH confirmed candidate commodity text preserved: " + str(cand_ok_zh.get("short_effect", "")))

	# 5. WeatherMapOverlay localization + live EN <-> ZH switch
	TranslationServer.set_locale("en")
	var wx := WeatherMapOverlay.new()
	root.add_child(wx)
	wx.size = Vector2(500, 320)
	wx.set_region_layout({0: Vector2(0.5, 0.5)})
	var wx_applied := wx.set_overlay_view_model({
		"schema_version": "weather_map_overlay_view_model.v1",
		"clock_domain": "world_effective",
		"world_effective_us": 10_000_000,
		"source_revision": 1,
		"state": "forecast",
		"regions": [{
			"region_index": 0,
			"event_id": 1,
			"definition_id": "solar_flare",
			"display_name": "太阳耀斑",
			"icon_key": "solar",
			"accent_hex": "#f59e0b",
			"pattern_key": "rays",
			"phase": "forecast",
			"remaining_us": 28_000_000,
			"intensity": 1.0,
			"source_type": "natural",
			"stack_index": 0,
			"accessible_label": "Region 01, Solar Flare, Forecast, 28s left",
		}],
	})
	await _wait(2)
	_expect(wx_applied, "Schema-valid WeatherMapOverlay view model accepted")
	var wx_phase_en := str(wx.call("_phase_label", "forecast"))
	var wx_fading_en := str(wx.call("_phase_label", "fading"))
	var wx_dur_en := str(wx.call("_duration_label", 28_000_000))
	_expect(wx_phase_en == "Forecast" and wx_fading_en == "Fading" and wx_dur_en == "28s", "EN WeatherMapOverlay labels localized: %s / %s / %s" % [wx_phase_en, wx_fading_en, wx_dur_en])
	_expect(not _has_cjk(wx.tooltip_text) and wx.tooltip_text.contains("Forecast") and wx.tooltip_text.contains("28s"), "EN WeatherMapOverlay tooltip localized: " + wx.tooltip_text)
	TranslationServer.set_locale("zh_Hans")
	await _wait(2)
	_expect(wx.tooltip_text.contains("预报") and wx.tooltip_text.contains("28秒"), "ZH WeatherMapOverlay tooltip live-updated on locale switch: " + wx.tooltip_text)
	wx.queue_free()

	# 6. V076ReadableCardDetail commodity context translation + live EN <-> ZH refresh
	TranslationServer.set_locale("en")
	var hand_scroll := screen.find_child("HandScroll", true, false) as Control
	var detail := ReadableCardDetail.open_for(hand_scroll, {
		"name": "梦境香氛",
		"cost": "免费",
		"type": "商品牌",
		"rank": "I",
		"route": "商业",
		"use_case": "工厂生产或市场销售",
		"effect": "在同色工厂生产或同色市场形成需求。",
	}, false, true)
	await _wait(2)
	_expect(detail != null, "ReadableCardDetail opened on HandScroll")
	if detail != null:
		var body := detail.find_child("ReadableCardDetailBody", true, false) as Label
		var title := detail.find_child("ReadableCardDetailTitle", true, false) as Label
		_expect(not _has_cjk(body.text) and body.text.contains("Dream Fragrance") and body.text.contains("Goods Card"), "EN ReadableCardDetail translates commodity name & fields with 0 CJK: " + body.text.replace("\n", " | "))
		_expect(not _has_cjk(title.text), "EN ReadableCardDetail title translated: " + title.text)
		TranslationServer.set_locale("zh_Hans")
		await _wait(2)
		_expect(body.text.contains("梦境香氛") and body.text.contains("商品牌") and title.text.contains("卡牌详情"), "ZH ReadableCardDetail live-updates on EN->ZH switch: " + body.text.replace("\n", " | "))
		TranslationServer.set_locale("en")
		await _wait(2)
		_expect(not _has_cjk(body.text) and body.text.contains("Dream Fragrance"), "EN ReadableCardDetail live-updates back on ZH->EN switch: " + body.text.replace("\n", " | "))
		ReadableCardDetail.close_for(hand_scroll)

	print("M33_FLYING_MERGE_COMMODITY_WEATHER_DETAIL_RESULT|", JSON.stringify({"checks": _checks, "failures": _failures}))
	main.queue_free()
	await _wait(2)
	quit(0 if _failures.is_empty() else 1)
