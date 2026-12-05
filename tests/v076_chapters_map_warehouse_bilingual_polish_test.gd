extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const CardUIScene := preload("res://scenes/CardUI.tscn")
const RouteMarkerScene := preload("res://scenes/ui/map/PlanetRouteMarker.tscn")
const MonsterTokenScene := preload("res://scenes/ui/map/PlanetMonsterToken.tscn")
const WarehouseOverlayScene := preload("res://scenes/ui/v076/V076WarehousePracticeReadOnlyOverlay.tscn")
const QuestionnaireScene := preload("res://scenes/ui/v073/V073PlaytestQuestionnaire.tscn")
const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M8_FAIL: " + label)


func _has_cjk(s: String) -> bool:
	for i in range(s.length()):
		var cp := s.unicode_at(i)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			return true
	return false


func _test_map_markers_bilingual() -> void:
	var host := Control.new()
	host.size = Vector2(400, 400)
	root.add_child(host)

	TranslationServer.set_locale("en")
	var rm := RouteMarkerScene.instantiate() as Control
	host.add_child(rm)
	rm.call("configure", {
		"product": "梦境香氛",
		"compact": false,
		"route_count": 2,
		"point_count": 5,
		"congested": true,
		"flow_kind": "ambient_consumption",
		"screen_position": Vector2(120, 120),
	})
	var rm_status := rm.find_child("RouteMarkerStatusLabel", true, false) as Label
	var rm_len := rm.find_child("RouteMarkerLengthLabel", true, false) as Label
	_expect(rm_status != null and not _has_cjk(rm_status.text) and rm_status.text == "Congested", "EN route marker status translates: " + str(rm_status.text if rm_status else ""))
	_expect(rm_len != null and not _has_cjk(rm_len.text) and rm_len.text.contains("5"), "EN route marker length translates: " + str(rm_len.text if rm_len else ""))
	_expect(not _has_cjk(rm.tooltip_text) and rm.tooltip_text.contains("Congested"), "EN route marker tooltip has 0 CJK: " + rm.tooltip_text)

	var mt := MonsterTokenScene.instantiate() as Control
	host.add_child(mt)
	mt.call("configure", {
		"compact": true,
		"count": 2,
		"name": "未知怪兽",
		"detail_label": "场上单位",
		"names": ["未知怪兽", "未知怪兽"],
		"screen_position": Vector2(200, 200),
	})
	var mt_glyph := mt.find_child("MonsterTokenGlyphLabel", true, false) as Label
	_expect(mt_glyph != null and not _has_cjk(mt_glyph.text) and mt_glyph.text == "M×2", "EN stacked monster glyph translates cleanly: " + str(mt_glyph.text if mt_glyph else ""))
	_expect(not _has_cjk(mt.tooltip_text) and mt.tooltip_text.contains("2 monsters"), "EN monster token tooltip has 0 CJK: " + mt.tooltip_text)

	TranslationServer.set_locale("zh-Hans")
	rm.call("configure", {
		"product": "梦境香氛",
		"compact": false,
		"route_count": 2,
		"point_count": 5,
		"congested": true,
		"flow_kind": "ambient_consumption",
		"screen_position": Vector2(120, 120),
	})
	_expect(rm_status.text == "当前拥堵" and rm_len.text == "路径节点 5", "ZH route marker preserves exact Chinese copy")
	mt.call("configure", {"compact": true, "count": 2, "names": ["未知怪兽"], "screen_position": Vector2(200, 200)})
	_expect(mt_glyph.text == "兽×2", "ZH monster token preserves exact Chinese glyph")

	host.queue_free()
	await process_frame


func _test_warehouse_overlay_bilingual() -> void:
	TranslationServer.set_locale("en")
	var host := Control.new()
	host.size = Vector2(400, 400)
	root.add_child(host)
	var ov := WarehouseOverlayScene.instantiate() as Control
	host.add_child(ov)
	await process_frame
	ov.call("_render", {
		"observed_production_rate_known": false,
		"nominal_production_units_per_second": 2,
		"own_nominal_demand_units_per_second": 1,
		"held_product_cards": 1,
		"locked_product_cards": 0,
		"factory_stock_units": 3.5,
		"warehouse_stock_units": 1.25,
		"warehouse_total_stock_units": 1.25,
		"warehouse_capacity_units": 20.0,
		"ingress_units_per_minute": 10.0,
		"egress_units_per_minute": 10.0,
		"warehouse_sold_units": 0.5,
		"sale_gdp_units": 5.0,
		"warehouse_count": 1,
	})
	var nums := ov.find_child("PracticeNumbers", true, false) as Label
	var hint := ov.find_child("PracticeHint", true, false) as Label
	var toggle := ov.find_child("PracticeDetailsToggle", true, false) as Button
	_expect(nums != null and not _has_cjk(nums.text) and nums.text.contains("Measuring"), "EN warehouse numbers translate cleanly without CJK")
	_expect(hint != null and not _has_cjk(hint.atr(hint.text)), "EN warehouse hint translates cleanly without CJK")
	_expect(toggle != null and not _has_cjk(toggle.atr(toggle.text)), "EN warehouse toggle translates cleanly")
	host.queue_free()
	await process_frame


func _test_narrow_commerce_market_keeps_effect_and_footer() -> void:
	TranslationServer.set_locale("en")
	var host := Control.new()
	host.size = Vector2(300, 300)
	root.add_child(host)
	var card := CardUIScene.instantiate() as Control
	card.custom_minimum_size = Vector2(112, 134)
	card.size = Vector2(112, 134)
	host.add_child(card)
	card.call("set_card_data", {
		"name": "商业市场",
		"type": "起始设施牌",
		"cost": "免费",
		"rank": "I",
		"effect": "建造或修复",
		"starter_face_effect": "建造或修复",
		"presentation": "dock_mini",
		"accent": Color("#c084fc"),
		"chips": ["可出牌"],
	})
	for _i in range(4):
		await process_frame
	var name_lbl := card.find_child("NameLabel", true, false) as Label
	var eff_lbl := card.find_child("EffectLabel", true, false) as Label
	var type_lbl := card.find_child("TypeLabel", true, false) as Label
	_expect(is_instance_valid(name_lbl) and name_lbl.is_visible_in_tree(), "narrow Commerce Market title visible")
	_expect(is_instance_valid(eff_lbl) and eff_lbl.is_visible_in_tree(), "narrow Commerce Market keeps Build or repair visible")
	_expect(is_instance_valid(type_lbl) and type_lbl.is_visible_in_tree(), "narrow Commerce Market keeps Starter footer visible")
	host.queue_free()
	await process_frame


func _test_questionnaire_spacing() -> void:
	TranslationServer.set_locale("en")
	var q := QuestionnaireScene.instantiate()
	root.add_child(q)
	await process_frame
	var labels := q.get("_value_labels") as Dictionary
	_expect(labels.size() == 14, "questionnaire builds all 14 scale questions")
	for k in labels:
		var lbl := labels[k] as Label
		_expect(lbl.custom_minimum_size.x >= 100.0, "questionnaire value column widened >=100px for EN Unanswered: " + str(k))
		break
	q.queue_free()
	await process_frame


func _test_live_chapter_abort_and_warehouse_header_en() -> void:
	var table: Node = MainScene.instantiate()
	root.add_child(table)
	current_scene = table
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	for _i in range(6):
		await process_frame
	var menu: Node = table.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var screen: Control = table.get_node("%V075GameScreen") as Control
	var flow: Node = table.get_node("%V075RuntimeComposition")
	menu.call("_on_commercial_settings_changed", {"language": "en"})
	for _i in range(3):
		await process_frame

	# 1. Locked chapter status in Chapter Selection Panel translates cleanly
	var locked_en := TranslationServer.translate("该章节尚未解锁。")
	_expect(not _has_cjk(locked_en) and locked_en.to_lower().contains("locked"), "EN locked chapter status translates cleanly: " + locked_en)

	# 2. Launch Chapter 2 Warehouse Practice and verify header + abort dialog
	var coord: Node = null
	for child in table.get_children():
		if child.has_method("open_chapters"):
			coord = child
			break
	_expect(coord != null, "V076ChapterCoordinator found")
	if coord != null:
		var contract := Catalog.start_contract("chapter.02.normal_paid_facility", "warehouse_pressure_v1")
		coord.set("_contract", contract)
		coord.set("_active_id", "chapter.02.normal_paid_facility")
		coord.set("_active_variant_id", "warehouse_pressure_v1")
		coord.set("_status", "starting")
		coord.call("_ensure_warehouse_practice_readonly_overlay")
		menu.call("close_to_embedded_new_game")
		var params := (contract["game_parameters"] as Dictionary).duplicate(true)
		params["chapter_start_contract"] = contract.duplicate(true)
		screen.call("_emit_intent", "new_game.start", params)
		for _i in range(25):
			while flow.call("_v076_projection_barrier_active"):
				flow.call("_drain_one_v076_projection_event")
			await process_frame
		var toggle := table.find_child("ChapterGoalToggleButton", true, false) as Button
		_expect(toggle != null and not _has_cjk(toggle.atr(toggle.text)), "EN Warehouse Practice top goal button has 0 CJK: " + str(toggle.atr(toggle.text) if toggle else ""))

		# Trigger Abort Dialog and verify "Continue Practice" button copy + styled buttons
		coord.call("_ask_exit")
		for _i in range(4):
			await process_frame
		var rbtns := coord.get("_result_buttons") as Dictionary
		var cont_btn := rbtns.get("continue") as Button
		_expect(cont_btn != null and cont_btn.atr(cont_btn.text) == "Continue Practice", "Exit confirmation button matches Continue Practice copy: " + str(cont_btn.atr(cont_btn.text) if cont_btn else ""))
		_expect(cont_btn != null and cont_btn.get_theme_stylebox("normal") is StyleBoxFlat, "Chapter result buttons use styled StyleBoxFlat")
		var abort_btn := coord.get("_abort") as Button
		_expect(abort_btn != null and abort_btn.get_theme_stylebox("normal") is StyleBoxFlat, "End Practice button uses styled StyleBoxFlat")

	table.queue_free()
	current_scene = null
	for _i in range(5):
		await process_frame


func _run() -> void:
	await _test_map_markers_bilingual()
	await _test_warehouse_overlay_bilingual()
	await _test_narrow_commerce_market_keeps_effect_and_footer()
	await _test_questionnaire_spacing()
	await _test_live_chapter_abort_and_warehouse_header_en()
	print("V076_CHAPTERS_MAP_WAREHOUSE_BILINGUAL_POLISH|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
