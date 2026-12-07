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
		push_error("M31_720P_COMBAT_POPOUT_QUESTIONNAIRE_FAIL: " + label)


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


func _run() -> void:
	# 1. Verify 1280x720 minimum-spec desktop keeps Lock In / Merge / Finish Maintenance 100% inside viewport!
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	var main := MAIN.instantiate()
	root.add_child(main)
	for _i in range(10):
		await process_frame
	var menu := main.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var flow := main.get_node("%V075RuntimeComposition")
	var screen := main.get_node("%V075GameScreen") as Control

	await _set_lang(menu, "en")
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

	for btn_var: String in ["_merge_button", "_finish_maintenance_button", "_lock_button"]:
		var btn := screen.get(btn_var) as Control
		if btn == null and btn_var == "_finish_maintenance_button":
			btn = screen.find_child("MaintenanceButton", true, false) as Control
		if btn == null and btn_var == "_lock_button":
			btn = screen.find_child("LockButton", true, false) as Control
		if btn != null:
			var rect := btn.get_global_rect()
			_expect(rect.position.y >= 0.0 and rect.end.y <= 720.0, "1280x720 bottom bar button %s fits inside 720px height: %s" % [btn_var, str(rect)])
	var action_status := screen.get("_action_status") as Control
	_expect(action_status != null and action_status.get_global_rect().end.y <= 720.0, "1280x720 bottom action status sits inside 720px height: %s" % str(action_status.get_global_rect() if action_status else Rect2()))

	# 2. Verify Popped-Out Combat Observatory Window has 0 CJK in EN and 0 English leaks after EN -> ZH -> EN live switch!
	var combat_surface := screen.get("_combat_surface") as Control
	_expect(combat_surface != null, "Combat surface exists")
	if combat_surface != null:
		var cue := {
			"presentation_receipt_id": "m31.combat.obs.001",
			"audience_scope": "PUBLIC",
			"presentation_only": true,
			"cue_kind": "monster_damaged",
			"region_id": "region.008",
			"damage_amount": 4,
			"preferred_industry_color": "energy",
		}
		var res := combat_surface.call("show_presentation_cue", cue) as Dictionary
		_expect(bool(res.get("applied", false)), "Combat observatory cue applied")
		for _i in range(6):
			await process_frame
		var pop_ok := bool(combat_surface.call("pop_out_combat_observatory_window", "m31.combat.obs.001"))
		_expect(pop_ok, "Combat observatory window popped out cleanly")
		for _i in range(6):
			await process_frame
		var rec := (combat_surface.get("_combat_observatory_windows") as Dictionary).get("m31.combat.obs.001", {}) as Dictionary
		var pop_win := rec.get("popup_window") as Window
		_expect(is_instance_valid(pop_win), "Popped out Window valid")
		if is_instance_valid(pop_win):
			var en_leaks: Array[String] = []
			for n in pop_win.find_children("*", "Label", true, false):
				var l := n as Label
				if l.is_visible_in_tree() and _has_cjk(l.atr(l.text)):
					en_leaks.append("%s='%s'" % [l.name, l.atr(l.text)])
			_expect(en_leaks.is_empty(), "Popped-out Combat Observatory has 0 CJK leaks in EN: %s" % str(en_leaks))
			await _set_lang(menu, "zh-Hans")
			var pub_target := pop_win.find_child("PublicTarget", true, false) as Label
			var tgt_name := pop_win.find_child("TargetName", true, false) as Label
			var tgt_state := pop_win.find_child("TargetState", true, false) as Label
			var src_state := pop_win.find_child("SourceState", true, false) as Label
			_expect(pub_target != null and _has_cjk(pub_target.text) and not pub_target.text.contains("Public target"), "CombatPopOut PublicTarget switches live to ZH: '%s'" % (pub_target.text if pub_target else ""))
			_expect(tgt_name != null and _has_cjk(tgt_name.text) and not tgt_name.text.contains("Target facility"), "CombatPopOut TargetName switches live to ZH: '%s'" % (tgt_name.text if tgt_name else ""))
			_expect(tgt_state != null and _has_cjk(tgt_state.text) and not tgt_state.text.contains("Awaiting"), "CombatPopOut TargetState switches live to ZH: '%s'" % (tgt_state.text if tgt_state else ""))
			_expect(src_state != null and _has_cjk(src_state.text), "CombatPopOut SourceState is ZH: '%s'" % (src_state.text if src_state else ""))
			await _set_lang(menu, "en")
			var en_leaks2: Array[String] = []
			for n in pop_win.find_children("*", "Label", true, false):
				var l := n as Label
				if l.is_visible_in_tree() and _has_cjk(l.atr(l.text)):
					en_leaks2.append("%s='%s'" % [l.name, l.atr(l.text)])
			_expect(en_leaks2.is_empty(), "Popped-out Combat Observatory has 0 CJK leaks after ZH->EN live switch: %s" % str(en_leaks2))

	# 3. Verify Questionnaire has zero 'Fizzle' developer jargon in ZH and proper EN copy
	var q := screen.get("_questionnaire") as Node
	_expect(q != null, "Questionnaire node exists")
	if q != null:
		q.call("present_after_final_settlement", "m31.q.probe")
		for _i in range(4):
			await process_frame
		var found_en_fair := false
		for n in q.find_children("*", "Label", true, false):
			var rendered := (n as Label).atr((n as Label).text)
			if rendered.contains("card had no effect"):
				found_en_fair = true
		_expect(found_en_fair, "Questionnaire renders EN 'card had no effect' statement")
		await _set_lang(menu, "zh-Hans")
		var found_fizzle_jargon := false
		var found_clean_zh := false
		for n in q.find_children("*", "Label", true, false):
			var rendered := (n as Label).atr((n as Label).text)
			if rendered.contains("Fizzle"):
				found_fizzle_jargon = true
			if rendered.contains("卡牌未生效时是否感觉公平"):
				found_clean_zh = true
		_expect(not found_fizzle_jargon and found_clean_zh, "Questionnaire replaces 'Fizzle' developer jargon with player-facing ZH")

	main.queue_free()
	for _i in range(4):
		await process_frame

	print("V076_720P_COMBAT_POPOUT_QUESTIONNAIRE|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
