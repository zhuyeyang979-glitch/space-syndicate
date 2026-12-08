extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const ATTACK_STAGE := preload("res://scenes/ui/v076/V076CombatAttackStage.tscn")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M21_TOOLTIPS_COMBAT_STAGE_FAIL: " + label)


func _has_cjk(s: String) -> bool:
	for i in range(s.length()):
		var cp := s.unicode_at(i)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			return true
	return false


func _collect_visible_cjk_tooltips(root_node: Node) -> Array[String]:
	var hits: Array[String] = []
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Control:
			var c := n as Control
			if not c.is_visible_in_tree():
				continue
			if not c.tooltip_text.is_empty():
				var tt := c.atr(c.tooltip_text)
				if _has_cjk(tt) and not tt.contains("简体中文"):
					hits.append("%s='%s'" % [c.name, tt.strip_edges().left(70).replace("\n", " ")])
		for ch in n.get_children():
			stack.append(ch)
	return hits


func _run() -> void:
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)

	# 1. Verify V076CombatAttackStage pixel-art NEAREST filtering & EN localization
	TranslationServer.set_locale("en")
	var stage := ATTACK_STAGE.instantiate() as Control
	stage.custom_minimum_size = Vector2(560, 240)
	root.add_child(stage)
	for _i in range(3):
		await process_frame
	stage.call("configure_public_monsters", [
		{"source_instance_id": "m_src", "monster_family_id": "blue_edge_knight", "preferred_industry_color": "technology", "rank": 2, "hp": 8, "max_hp": 10, "armor": 2, "status": "active", "region_id": "region.04"},
		{"source_instance_id": "m_tgt", "monster_family_id": "sand_armor_rover", "preferred_industry_color": "industry", "rank": 1, "hp": 7, "max_hp": 8, "armor": 1, "status": "active", "region_id": "region.04"},
	])
	stage.call("play", "monster_basic_attack", {
		"presentation_receipt_id": "m21_test_stage",
		"source_instance_id": "m_src",
		"target_monster_source_instance_id": "m_tgt",
		"public_effect_id": "combat.effect.single_monster_damage",
		"damage_amount": 3,
		"hp_before": 7,
		"hp_after": 4,
		"max_hp": 8,
		"target_kind": "monster",
		"region_id": "region.04",
	}, 1000, true)
	for _i in range(4):
		await process_frame
	var src_img := stage.get_node("%SourceImage") as TextureRect
	var tgt_img := stage.get_node("%TargetImage") as TextureRect
	_expect(src_img != null and src_img.texture != null, "Combat stage source monster texture loaded")
	if src_img != null and src_img.texture != null:
		var max_dim := maxi(src_img.texture.get_width(), src_img.texture.get_height())
		var expected_src_filter := CanvasItem.TEXTURE_FILTER_NEAREST if max_dim <= 64 else CanvasItem.TEXTURE_FILTER_PARENT_NODE
		_expect(src_img.texture_filter == expected_src_filter, "Source monster texture filter matches pixel-art threshold in CombatAttackStage (max_dim=%d, filter=%d)" % [max_dim, src_img.texture_filter])
	if tgt_img != null and tgt_img.texture != null:
		var tgt_max := maxi(tgt_img.texture.get_width(), tgt_img.texture.get_height())
		var expected_filter := CanvasItem.TEXTURE_FILTER_NEAREST if tgt_max <= 64 else CanvasItem.TEXTURE_FILTER_PARENT_NODE
		_expect(tgt_img.texture_filter == expected_filter, "Target monster texture filter matches pixel-art threshold (max_dim=%d, filter=%d)" % [tgt_max, tgt_img.texture_filter])

	# Also check damage_before / damage_after EN translation on impact-only facility damage
	stage.call("play", "facility_combat_damaged", {
		"presentation_receipt_id": "m21_test_dmg",
		"damage_before": 1,
		"damage_after": 3,
		"damage_amount": 2,
		"facility_type": "factory",
		"region_id": "region.03",
	}, 1000, true)
	stage.call("finish_now", "test_done")
	for _i in range(2):
		await process_frame
	var tgt_state := stage.get_node("%TargetState") as Label
	var src_name := stage.get_node("%SourceName") as Label
	_expect(tgt_state != null and not _has_cjk(tgt_state.atr(tgt_state.text)) and tgt_state.atr(tgt_state.text).contains("Damage"), "Combat stage damage_after localized in EN: '%s'" % (tgt_state.atr(tgt_state.text) if tgt_state else ""))
	_expect(src_name != null and not _has_cjk(src_name.atr(src_name.text)), "Combat stage incoming attack source localized in EN: '%s'" % (src_name.atr(src_name.text) if src_name else ""))
	stage.queue_free()
	for _i in range(3):
		await process_frame

	# 2. Verify zero CJK tooltips across live EN screens in main.tscn
	var main := MAIN.instantiate()
	root.add_child(main)
	for _i in range(8):
		await process_frame
	var menu := main.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var flow := main.get_node("%V075RuntimeComposition")
	var screen := main.get_node("%V075GameScreen") as Control

	var cur: Dictionary = (menu.call("get_presentation_settings_snapshot") as Dictionary).duplicate(true)
	cur["language"] = "en"
	menu.call("_on_commercial_settings_changed", cur)
	for _i in range(5):
		await process_frame

	# 2a. Card Library Detail tooltips
	menu.call("_on_root_lobby_action_requested", &"compendium")
	for _i in range(6):
		await process_frame
	var thumbs := main.find_children("*", "SpaceSyndicateCardCodexThumbnailCard", true, false)
	if not thumbs.is_empty():
		(thumbs[0] as Node).call("simulate_detail_for_test")
	for _i in range(5):
		await process_frame
	var codex_tt := _collect_visible_cjk_tooltips(main)
	_expect(codex_tt.is_empty(), "EN Card Library Detail has zero CJK tooltips: " + str(codex_tt.slice(0, 6)))

	# 2b. Live 4-seat Table tooltips (AssetPips, PlanetDistrictNodes, Combat header, ActionDetails)
	flow.set_process(false)
	flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {
		"player_count": 4, "seed": 900626427, "map_seed": 900626427, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"
	}))
	for _i in range(8):
		await process_frame
	menu.call("close_to_table")
	for _i in range(4):
		await process_frame
	var coach := screen.get("_coach_marks") as Node
	if coach != null:
		var skip := coach.find_child("CoachSkipAll", true, false) as Button
		if is_instance_valid(skip) and skip.is_visible_in_tree():
			skip.pressed.emit()
	for _i in range(4):
		await process_frame

	var table_tt := _collect_visible_cjk_tooltips(main)
	_expect(table_tt.is_empty(), "EN Live Table has zero CJK tooltips: " + str(table_tt.slice(0, 8)))

	# Check AssetPips_life tooltip dynamically switches ZH <-> EN
	var pip_life := screen.find_child("AssetPips_life", true, false) as Control
	_expect(pip_life != null and pip_life.tooltip_text.contains("Assets:"), "EN AssetPips_life tooltip localized: '%s'" % (pip_life.tooltip_text if pip_life else ""))
	var dist0 := screen.find_child("PlanetDistrictNode_00", true, false) as Control
	_expect(dist0 != null and not _has_cjk(dist0.tooltip_text) and dist0.tooltip_text.contains("Region"), "EN PlanetDistrictNode_00 tooltip localized: '%s'" % (dist0.tooltip_text if dist0 else ""))

	# 2c. Fullscreen Planet View tooltips (ReadableResourceValue etc.)
	var planet_btn := screen.find_child("PlanetFirstLayoutButton", true, false) as Button
	if is_instance_valid(planet_btn):
		planet_btn.pressed.emit()
	for _i in range(5):
		await process_frame
	var planet_tt := _collect_visible_cjk_tooltips(main)
	_expect(planet_tt.is_empty(), "EN Fullscreen Planet View has zero CJK tooltips: " + str(planet_tt.slice(0, 8)))

	# 2d. Switch to ZH and confirm live dynamic tooltip refresh on AssetPips & DistrictNode
	cur["language"] = "zh-Hans"
	menu.call("_on_commercial_settings_changed", cur)
	for _i in range(5):
		await process_frame
	var pip_life_zh := screen.find_child("AssetPips_life", true, false) as Control
	var dist0_zh := screen.find_child("PlanetDistrictNode_00", true, false) as Control
	_expect(is_instance_valid(pip_life_zh) and pip_life_zh.tooltip_text.contains("资产：当前"), "ZH AssetPips_life tooltip live-refreshes to ZH: '%s'" % (pip_life_zh.tooltip_text if is_instance_valid(pip_life_zh) else ""))
	_expect(is_instance_valid(dist0_zh) and dist0_zh.tooltip_text.contains("区域"), "ZH PlanetDistrictNode_00 tooltip live-refreshes to ZH: '%s'" % (dist0_zh.tooltip_text if is_instance_valid(dist0_zh) else ""))

	# Switch back to EN and confirm live refresh back to EN
	cur["language"] = "en"
	menu.call("_on_commercial_settings_changed", cur)
	for _i in range(5):
		await process_frame
	var pip_life_en := screen.find_child("AssetPips_life", true, false) as Control
	var dist0_en := screen.find_child("PlanetDistrictNode_00", true, false) as Control
	_expect(is_instance_valid(pip_life_en) and pip_life_en.tooltip_text.contains("Assets:"), "EN AssetPips_life tooltip live-refreshes back to EN: '%s'" % (pip_life_en.tooltip_text if is_instance_valid(pip_life_en) else ""))
	_expect(is_instance_valid(dist0_en) and not _has_cjk(dist0_en.tooltip_text) and dist0_en.tooltip_text.contains("Region"), "EN PlanetDistrictNode_00 tooltip live-refreshes back to EN: '%s'" % (dist0_en.tooltip_text if is_instance_valid(dist0_en) else ""))

	main.queue_free()
	for _i in range(4):
		await process_frame

	print("V076_LIVE_TOOLTIPS_COMBAT_STAGE|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
