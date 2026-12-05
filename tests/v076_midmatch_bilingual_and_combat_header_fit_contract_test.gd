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
		push_error("M22_MIDMATCH_BILINGUAL_COMBAT_FIT_FAIL: " + label)


func _has_cjk(s: String) -> bool:
	for i in range(s.length()):
		var cp := s.unicode_at(i)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			return true
	return false


func _collect_en_cjk_tooltips(root_node: Node) -> Array[String]:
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
					hits.append("%s='%s'" % [c.name, tt.strip_edges().left(65).replace("\n", " ")])
		for ch in n.get_children():
			stack.append(ch)
	return hits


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

	# 1. Switch EN -> ZH on Lobby and confirm New Game Setup & Action Panel refresh back to ZH
	var cur: Dictionary = (menu.call("get_presentation_settings_snapshot") as Dictionary).duplicate(true)
	cur["language"] = "en"
	menu.call("_on_commercial_settings_changed", cur)
	for _i in range(4):
		await process_frame
	cur["language"] = "zh-Hans"
	menu.call("_on_commercial_settings_changed", cur)
	for _i in range(4):
		await process_frame

	var pnotice := screen.get_node_or_null("%PersistenceNotice") as Label
	var comp_opt := screen.get_node_or_null("%GeographyComplexityOption") as OptionButton
	var prof_opt := screen.get_node_or_null("%LandOceanProfileOption") as OptionButton
	var confirm_btn := screen.get_node_or_null("%CurrentActionConfirmButton") as Button
	var act_details := screen.get_node_or_null("%CurrentActionDetails") as Label
	_expect(pnotice != null and _has_cjk(pnotice.atr(pnotice.text)), "ZH PersistenceNotice refreshes back to ZH after EN->ZH switch: '%s'" % (pnotice.text if pnotice else ""))
	_expect(comp_opt != null and _has_cjk(comp_opt.get_item_text(comp_opt.selected)), "ZH GeographyComplexityOption refreshes back to ZH: '%s'" % (comp_opt.get_item_text(comp_opt.selected) if comp_opt else ""))
	_expect(prof_opt != null and _has_cjk(prof_opt.get_item_text(prof_opt.selected)), "ZH LandOceanProfileOption refreshes back to ZH: '%s'" % (prof_opt.get_item_text(prof_opt.selected) if prof_opt else ""))
	_expect(confirm_btn != null and _has_cjk(confirm_btn.atr(confirm_btn.text)), "ZH CurrentActionConfirmButton refreshes back to ZH: '%s'" % (confirm_btn.text if confirm_btn else ""))
	_expect(act_details != null and _has_cjk(act_details.atr(act_details.text)), "ZH CurrentActionDetails refreshes back to ZH: '%s'" % (act_details.text if act_details else ""))

	# 2. Verify ZH Card Library thumbnail tooltip & BottomCountdownBar tooltip translate into ZH
	menu.call("_on_root_lobby_action_requested", &"compendium")
	for _i in range(6):
		await process_frame
	var chip_rail := main.find_child("CardCodexThumbnailChipRail", true, false) as Control
	_expect(chip_rail != null and _has_cjk(chip_rail.atr(chip_rail.tooltip_text)), "ZH CardCodexThumbnailChipRail tooltip translates to ZH: '%s'" % (chip_rail.atr(chip_rail.tooltip_text) if chip_rail else ""))
	var countdown_panel := screen.find_child("BottomCountdownPanel", true, false) as Control
	_expect(countdown_panel != null and _has_cjk(countdown_panel.atr(countdown_panel.tooltip_text)), "ZH BottomCountdownPanel tooltip translates to ZH: '%s'" % (countdown_panel.atr(countdown_panel.tooltip_text) if countdown_panel else ""))

	# 3. Switch to EN, start 4-seat game, select region & lock Batch 1, verify zero CJK tooltips & zero CombatStatus ellipsis
	cur["language"] = "en"
	menu.call("_on_commercial_settings_changed", cur)
	for _i in range(4):
		await process_frame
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

	# Select district 6 so PlanetSelectionRing_06 is created
	var board := screen.get("_planet_board") as Control
	if is_instance_valid(board):
		board.emit_signal("district_selected", 6)
		for _i in range(4):
			await process_frame
	var ring := screen.find_child("PlanetSelectionRing_06", true, false) as Control
	_expect(ring != null and not _has_cjk(ring.tooltip_text) and ring.tooltip_text.contains("Region 07"), "EN PlanetSelectionRing_06 tooltip localized: '%s'" % (ring.tooltip_text if ring else ""))

	# Close region popup, lock Batch 1 & advance into Maintenance to spawn AI face-down public action cards & combat projection status
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	root.push_input(esc)
	for _i in range(3):
		await process_frame
	var lock_btn := screen.find_child("LockButton", true, false) as Button
	if is_instance_valid(lock_btn) and not lock_btn.disabled:
		lock_btn.pressed.emit()
		for _i in range(5):
			await process_frame
	for _step in range(18):
		if flow.has_method("step_simulation"):
			flow.call("step_simulation", 0.5)
		elif flow.has_method("_process"):
			flow.call("_process", 0.5)
		for _f in range(2):
			await process_frame
		var fin := screen.find_child("FinishMaintenanceButton", true, false) as Button
		if is_instance_valid(fin) and not fin.disabled:
			break

	var en_mid_tt := _collect_en_cjk_tooltips(main)
	_expect(en_mid_tt.is_empty(), "EN mid-match table has zero CJK tooltips (including PlanetSelectionRing & AI face-down TypeLabel): " + str(en_mid_tt.slice(0, 8)))

	# Verify CombatStatus text fits without ellipsis in 1280x800 in BOTH EN and ZH
	var combat_status := screen.get("_combat_status") as Label
	_expect(combat_status != null and combat_status.is_visible_in_tree(), "CombatStatus visible in mid-match right sidebar")
	if combat_status != null:
		var en_font := combat_status.get_theme_font("font")
		var en_fsize := combat_status.get_theme_font_size("font_size")
		var en_text_w := en_font.get_string_size(combat_status.text, HORIZONTAL_ALIGNMENT_LEFT, -1, en_fsize).x
		_expect(en_text_w <= combat_status.size.x + 1.0, "EN mid-match CombatStatus '%s' fits without ellipsis (text_w=%.1f <= label_w=%.1f)" % [combat_status.text, en_text_w, combat_status.size.x])

	cur["language"] = "zh-Hans"
	menu.call("_on_commercial_settings_changed", cur)
	for _i in range(5):
		await process_frame
	if combat_status != null:
		var zh_font := combat_status.get_theme_font("font")
		var zh_fsize := combat_status.get_theme_font_size("font_size")
		var zh_text_w := zh_font.get_string_size(combat_status.text, HORIZONTAL_ALIGNMENT_LEFT, -1, zh_fsize).x
		_expect(zh_text_w <= combat_status.size.x + 1.0, "ZH mid-match CombatStatus '%s' fits without ellipsis (text_w=%.1f <= label_w=%.1f)" % [combat_status.text, zh_text_w, combat_status.size.x])

	main.queue_free()
	for _i in range(4):
		await process_frame

	print("V076_MIDMATCH_BILINGUAL_COMBAT_FIT|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
