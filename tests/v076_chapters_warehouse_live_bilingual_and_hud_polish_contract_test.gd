extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M25_CHAPTERS_WAREHOUSE_FAIL: " + label)


func _has_cjk(s: String) -> bool:
	for i in range(s.length()):
		var cp := s.unicode_at(i)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			return true
	return false


func _set_lang(menu: Node, lang: String) -> void:
	var cur: Dictionary = (menu.call("get_presentation_settings_snapshot") as Dictionary).duplicate(true)
	cur["language"] = lang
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


func _scan_en_cjk(root_node: Node) -> Array[String]:
	var leaks: Array[String] = []
	for node in root_node.find_children("*", "Control", true, false):
		var c := node as Control
		if not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		var txt := ""
		if c is Label:
			txt = (c as Label).atr((c as Label).text)
		elif c is Button:
			txt = (c as Button).atr((c as Button).text)
		elif c is RichTextLabel:
			txt = (c as RichTextLabel).get_parsed_text()
		if _has_cjk(txt):
			leaks.append("LBL:%s='%s'" % [c.name, txt.replace("\n", " | ").left(80)])
		var tt := c.atr(c.tooltip_text) if not c.tooltip_text.is_empty() else ""
		if _has_cjk(tt):
			leaks.append("TT:%s='%s'" % [c.name, tt.replace("\n", " | ").left(80)])
	return leaks


func _run() -> void:
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)

	# 1. Natural Chapter 1 start in EN -> 0 CJK in dock buttons/tooltips & crisp cyan HUD border
	var main := MAIN.instantiate()
	root.add_child(main)
	for _i in range(8):
		await process_frame
	var menu := main.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var flow := main.get_node("%V075RuntimeComposition")
	var screen := main.get_node("%V075GameScreen") as Control
	var coord := main.find_child("V076ChapterCoordinator", true, false)
	await _set_lang(menu, "en")
	coord.call("open_chapters")
	for _i in range(5):
		await process_frame
	var ch_panel := coord.call("selection_panel") as Control
	var ch1_btn := ch_panel.call("get_chapter_start_button", Catalog.FIRST_CHAPTER_ID) as Button
	_expect(ch1_btn != null and not ch1_btn.disabled, "Chapter 1 start button unlocked and ready")
	if ch1_btn != null:
		ch1_btn.pressed.emit()
		for _i in range(28):
			await process_frame
	flow.set_process(false)
	await _dismiss_coach(screen)

	var toggle := main.find_child("ChapterGoalToggleButton", true, false) as Button
	var detail := main.find_child("ChapterGoalDetailPanel", true, false) as PanelContainer
	_expect(toggle != null and toggle.is_visible_in_tree(), "Chapter 1 toggle chip visible")
	if toggle != null:
		var chip_sb := toggle.get_theme_stylebox("normal") as StyleBoxFlat
		_expect(chip_sb != null and chip_sb.border_width_left >= 1, "ChapterGoalToggleButton has crisp border")
		toggle.pressed.emit()
		for _i in range(5):
			await process_frame
	if detail != null:
		var det_sb := detail.get_theme_stylebox("panel") as StyleBoxFlat
		_expect(det_sb != null and det_sb.border_width_left >= 1 and det_sb.bg_color.a >= 0.99, "ChapterGoalDetailPanel has solid opaque bg and border")
		_expect(Rect2(Vector2.ZERO, Vector2(1280, 800)).encloses(detail.get_global_rect()), "ChapterGoalDetailPanel fits within 1280x800 viewport")

	var en_leaks := _scan_en_cjk(main)
	_expect(en_leaks.is_empty(), "Natural EN Chapter 1 launch has 0 CJK leaks: %s" % str(en_leaks))

	# 2. Live EN -> ZH switch mid-Chapter 1 updates ALL dynamic surfaces (Goal chip, Detail, Phase, Hand, Supply, Toast)
	await _set_lang(menu, "zh-Hans")
	if toggle != null:
		_expect(_has_cjk(toggle.text) and not toggle.text.contains("Chapter 1"), "Chapter 1 toggle updates to ZH live: '%s'" % toggle.text.replace("\n", " | "))
	var phase_lbl := screen.find_child("PhaseLabel", true, false) as Label
	_expect(phase_lbl != null and _has_cjk(phase_lbl.atr(phase_lbl.text)), "PhaseLabel updates to ZH live: '%s'" % (phase_lbl.atr(phase_lbl.text) if phase_lbl else ""))
	var dock_title := screen.get_node_or_null("RootMargin/Shell/DockPanel/DockMargin/DockRows/DockHeader/DockTitle") as Label
	_expect(dock_title != null and _has_cjk(dock_title.text), "DockTitle updates to ZH live: '%s'" % (dock_title.text if dock_title else ""))
	var hand_tab := screen.find_child("GeneralHandTabButton", true, false) as Button
	_expect(hand_tab != null and _has_cjk(hand_tab.text), "GeneralHandTabButton updates to ZH live: '%s'" % (hand_tab.text if hand_tab else ""))
	var goods_tab := screen.find_child("CommodityHandTabButton", true, false) as Button
	_expect(goods_tab != null and _has_cjk(goods_tab.text), "CommodityHandTabButton updates to ZH live: '%s'" % (goods_tab.text if goods_tab else ""))
	var pref_btn := screen.find_child("SupplySettingsToggle", true, false) as Button
	_expect(pref_btn != null and _has_cjk(pref_btn.text), "SupplySettingsToggle updates to ZH live: '%s'" % (pref_btn.text if pref_btn else ""))
	var track_meta := screen.find_child("TrackMeta", true, false) as Label
	if track_meta == null:
		track_meta = screen.get("_track_meta") as Label
	_expect(track_meta != null and not track_meta.text.contains("Supply 10/10"), "TrackMeta updates to ZH live: '%s'" % (track_meta.text if track_meta else ""))

	# Switch back ZH -> EN
	await _set_lang(menu, "en")
	var en_leaks_after := _scan_en_cjk(main)
	_expect(en_leaks_after.is_empty(), "Chapter 1 after ZH->EN live switch has 0 CJK leaks: %s" % str(en_leaks_after))

	main.queue_free()
	for _i in range(6):
		await process_frame

	# 3. Chapter 2 Warehouse Pressure Practice live EN -> ZH -> EN switch
	main = MAIN.instantiate()
	root.add_child(main)
	for _i in range(8):
		await process_frame
	menu = main.get_node("%CommercialMenuLifecycleApplicationFlowController")
	flow = main.get_node("%V075RuntimeComposition")
	screen = main.get_node("%V075GameScreen") as Control
	coord = main.find_child("V076ChapterCoordinator", true, false)
	await _set_lang(menu, "en")
	var contract := Catalog.start_contract(Catalog.SECOND_CHAPTER_ID, "warehouse_pressure_v1")
	coord.call("_reset_objective_session")
	coord.set("_contract", contract)
	coord.set("_active_id", Catalog.SECOND_CHAPTER_ID)
	coord.set("_active_variant_id", "warehouse_pressure_v1")
	coord.set("_status", "starting")
	coord.call("_ensure_warehouse_practice_readonly_overlay")
	menu.call("close_to_embedded_new_game")
	var params := (contract["game_parameters"] as Dictionary).duplicate(true)
	params["chapter_start_contract"] = contract.duplicate(true)
	screen.call("_emit_intent", "new_game.start", params)
	for _i in range(28):
		await process_frame
	flow.set_process(false)
	await _dismiss_coach(screen)
	toggle = main.find_child("ChapterGoalToggleButton", true, false) as Button
	if toggle != null:
		toggle.pressed.emit()
		for _i in range(5):
			await process_frame
	var wh_overlay: Control = null
	for n in main.find_children("*", "VBoxContainer", true, false):
		if n.has_method("readonly_practice_snapshot"):
			wh_overlay = n as Control
			break
	_expect(wh_overlay != null and wh_overlay.is_visible_in_tree(), "WarehousePracticeReadOnlyOverlay visible")
	if wh_overlay != null and wh_overlay.has_method("_refresh_once"):
		wh_overlay.call("_refresh_once")
		for _i in range(4):
			await process_frame
	await _set_lang(menu, "zh-Hans")
	var nums := wh_overlay.find_child("PracticeNumbers", true, false) as Label if wh_overlay != null else null
	_expect(nums != null and _has_cjk(nums.text), "PracticeNumbers updates to ZH live: '%s'" % (nums.text.left(60) if nums else ""))
	await _set_lang(menu, "en")
	var wh_en_leaks := _scan_en_cjk(main)
	_expect(wh_en_leaks.is_empty(), "Warehouse Practice after ZH->EN live switch has 0 CJK leaks: %s" % str(wh_en_leaks))

	main.queue_free()
	for _i in range(4):
		await process_frame

	print("V076_CHAPTERS_WAREHOUSE_BILINGUAL_HUD|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
