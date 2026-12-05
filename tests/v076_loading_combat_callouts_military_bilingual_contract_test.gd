extends SceneTree

const LOADING_SCENE := preload("res://scenes/ui/v075/V075NewGameLoadingOverlay.tscn")
const MILITARY_SCENE := preload("res://scenes/ui/v075/V075MilitaryMissionPanel.tscn")
const SCREEN_SCENE := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M16_LOADING_MILITARY_CALLOUT_FAIL: " + label)


func _has_cjk(s: String) -> bool:
	for i in range(s.length()):
		var cp := s.unicode_at(i)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			return true
	return false


func _run() -> void:
	var overlay := LOADING_SCENE.instantiate() as Control
	root.add_child(overlay)
	var military := MILITARY_SCENE.instantiate() as Control
	root.add_child(military)
	var screen := SCREEN_SCENE.instantiate() as Control
	root.add_child(screen)
	for _i in range(4):
		await process_frame

	# 1. Loading overlay stages in EN
	TranslationServer.set_locale("en")
	var title_lbl := overlay.find_child("LoadingTitle", true, false) as Label
	var stage_lbl := overlay.find_child("LoadingStage", true, false) as Label
	var detail_lbl := overlay.find_child("LoadingDetail", true, false) as Label
	overlay.call("begin_loading", "intent.en.01")
	_expect(title_lbl.text == "Preparing New Match" and not _has_cjk(title_lbl.text), "EN loading title='%s'" % title_lbl.text)
	_expect(stage_lbl.text.begins_with("Stage 1/3") and not _has_cjk(stage_lbl.text), "EN loading stage 1='%s'" % stage_lbl.text)
	_expect(not detail_lbl.text.is_empty() and not _has_cjk(detail_lbl.text), "EN loading detail 1='%s'" % detail_lbl.text)

	overlay.call("mark_authority_initialization_started")
	_expect(stage_lbl.text.begins_with("Stage 2/3") and not _has_cjk(stage_lbl.text), "EN loading stage 2='%s'" % stage_lbl.text)
	_expect(not detail_lbl.text.is_empty() and not _has_cjk(detail_lbl.text), "EN loading detail 2='%s'" % detail_lbl.text)

	overlay.call("mark_projection_received")
	_expect(stage_lbl.text.begins_with("Stage 3/3") and not _has_cjk(stage_lbl.text), "EN loading stage 3='%s'" % stage_lbl.text)
	overlay.call("mark_receipt_accepted")
	_expect(not detail_lbl.text.is_empty() and not _has_cjk(detail_lbl.text), "EN loading receipt detail='%s'" % detail_lbl.text)
	overlay.call("mark_first_playable")
	_expect(not _has_cjk(stage_lbl.text) and not _has_cjk(detail_lbl.text), "EN loading final stage='%s' detail='%s'" % [stage_lbl.text, detail_lbl.text])

	# 2. Loading overlay stages in ZH
	TranslationServer.set_locale("zh_Hans")
	overlay.call("begin_loading", "intent.zh.01")
	_expect(title_lbl.text == "正在准备新对局", "ZH loading title='%s'" % title_lbl.text)
	_expect(stage_lbl.text.begins_with("阶段 1/3"), "ZH loading stage 1='%s'" % stage_lbl.text)
	overlay.call("mark_first_playable")

	# 3. Military Mission Panel labels in EN & ZH
	TranslationServer.set_locale("en")
	var reg_label := str(military.call("_option_menu_label", {"task_kind": "assault_region", "target_region_id": "region.007"}))
	var mon_label := str(military.call("_option_menu_label", {"task_kind": "assault_monster", "target_monster_source_instance_id": "monster.01"}))
	_expect(reg_label == "Region Target · region.007", "EN military region label='%s'" % reg_label)
	_expect(mon_label == "Monster Target · monster.01", "EN military monster label='%s'" % mon_label)
	TranslationServer.set_locale("zh_Hans")
	var zh_reg_label := str(military.call("_option_menu_label", {"task_kind": "assault_region", "target_region_id": "region.007"}))
	_expect(zh_reg_label == "地区目标 · region.007", "ZH military region label='%s'" % zh_reg_label)

	# 4. Combat map cue summaries in EN (all 9 previously untranslated branches)
	TranslationServer.set_locale("en")
	var map_cues: Array = [
		["monster_refreshed", {"refresh_percent": 40}],
		["monster_upgraded", {"new_rank": 3}],
		["monster_replaced", {}],
		["monster_private_skill_resolved", {}],
		["monster_damaged", {"damage_amount": 5}],
		["monster_downed", {}],
		["monster_destroyed", {}],
		["facility_combat_damaged", {"region_id": "region.007", "facility_type": "Market "}],
		["armor_absorbed", {}],
	]
	for entry in map_cues:
		var summary := str(screen.call("_combat_map_cue_summary", str(entry[0]), entry[1] as Dictionary))
		_expect(not summary.is_empty() and not _has_cjk(summary), "EN map cue %s='%s'" % [str(entry[0]), summary])

	# 5. Prev batch ribbon & monster subtitle & monster mode popup translation sanity
	var prev_cue := TranslationServer.translate("‹ 上批 · %s") % "Region 08"
	_expect(not _has_cjk(prev_cue) and prev_cue.contains("Prev"), "EN prev batch cue='%s'" % prev_cue)
	var mon_sub := TranslationServer.translate("HP %d/%d · 护甲 %d · 偏好%s") % [14, 18, 3, "Energy"]
	_expect(not _has_cjk(mon_sub) and mon_sub.contains("Armor"), "EN monster subtitle='%s'" % mon_sub)

	screen.queue_free()
	military.queue_free()
	overlay.queue_free()
	for _i in range(3):
		await process_frame

	print("V076_LOADING_COMBAT_CALLOUTS_MILITARY_BILINGUAL|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
