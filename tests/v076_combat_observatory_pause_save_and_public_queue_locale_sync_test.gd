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
		push_error("M28_OBSERVATORY_QUEUE_PAUSE_UPKEEP_FAIL: " + label)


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

	await _set_lang(menu, "en")
	flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {
		"player_count": 4, "seed": 900626427, "map_seed": 900626427, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"
	}))
	for _i in range(16):
		await process_frame
	menu.call("close_to_table")
	for _i in range(6):
		await process_frame
	await _dismiss_coach(screen)

	# 1. Verify ObservatoryTitle translates cleanly in EN (no raw 战斗观测窗)
	var obs_title := screen.find_child("ObservatoryTitle", true, false) as Label
	_expect(obs_title != null and not _has_cjk(obs_title.atr(obs_title.text)), "ObservatoryTitle translates cleanly in EN: '%s'" % (obs_title.atr(obs_title.text) if obs_title else ""))

	# 2. Pause Menu SaveStandardGame switches live EN -> ZH -> EN
	flow.set_process(false)
	menu.call("open_pause_menu")
	for _i in range(5):
		await process_frame
	var save_btn := main.find_child("SaveStandardGame", true, false) as Button
	_expect(save_btn != null and save_btn.text == "Save Game", "SaveStandardGame starts as 'Save Game' in EN: '%s'" % (save_btn.text if save_btn else ""))
	await _set_lang(menu, "zh-Hans")
	_expect(save_btn != null and save_btn.text == "保存本局", "SaveStandardGame switches live to '保存本局' in ZH: '%s'" % (save_btn.text if save_btn else ""))
	await _set_lang(menu, "en")
	_expect(save_btn != null and save_btn.text == "Save Game", "SaveStandardGame switches live back to 'Save Game' in EN: '%s'" % (save_btn.text if save_btn else ""))
	menu.call("close_to_table")
	for _i in range(5):
		await process_frame

	# 3. Lock in -> advance to Maintenance -> verify stale lock status is replaced by upkeep guidance (EN & ZH)
	flow.set_process(true)
	flow.call("submit_intent", flow.call("issue_intent", "submission.lock", {}))
	for _w in range(90):
		if str(flow.call("runtime_phase")) == "maintenance":
			break
		await create_timer(0.1).timeout
		await process_frame
	flow.set_process(false)
	var status_lbl := screen.get("_action_status") as Label
	var status_en := status_lbl.atr(status_lbl.text) if status_lbl != null else ""
	_expect(status_lbl != null and not status_en.contains("Waiting for resolution") and status_en.contains("Upkeep"), "Maintenance status replaces stale lock text in EN: '%s'" % status_en)
	await _set_lang(menu, "zh-Hans")
	var status_zh := status_lbl.atr(status_lbl.text) if status_lbl != null else ""
	_expect(status_zh.contains("维护阶段"), "Maintenance status switches live to ZH: '%s'" % status_zh)

	# 4. Expand Public Queue, switch ZH -> EN, verify 0 CJK tooltips remain on Public Queue cards!
	var arr := screen.find_child("CentralPublicActionArrangement", true, false) as Control
	if arr != null:
		var handle := arr.find_child("PublicArrangementDrawerHandle", true, false) as Button
		if handle != null and handle.is_visible_in_tree():
			handle.pressed.emit()
			for _i in range(6):
				await process_frame
		var toggle := arr.find_child("PopoutToggle", true, false) as Button
		if toggle != null and toggle.is_visible_in_tree() and toggle.atr(toggle.text) != "收起":
			toggle.pressed.emit()
			for _i in range(6):
				await process_frame
	await _set_lang(menu, "en")
	for _i in range(6):
		await process_frame
	var tt_leaks: Array[String] = []
	if arr != null:
		for n in arr.find_children("*", "Control", true, false):
			var c := n as Control
			if is_instance_valid(c) and c.is_visible_in_tree() and not c.tooltip_text.is_empty():
				var tt := c.atr(c.tooltip_text)
				if _has_cjk(tt):
					tt_leaks.append("%s='%s'" % [c.name, tt.left(60)])
	_expect(tt_leaks.is_empty(), "Public Queue cards have 0 CJK tooltips after ZH->EN live switch: %s" % str(tt_leaks))

	# 5. Verify ObservatoryStatus switches live EN -> ZH -> EN when terminal lock active
	var combat_surface := screen.get("_combat_surface") as Control
	if combat_surface != null:
		combat_surface.set("_combat_observatory_terminal_phase", "settled")
		combat_surface.call("_refresh_combat_observatory_header")
		var obs_status := combat_surface.find_child("ObservatoryStatus", true, false) as Label
		_expect(obs_status != null and not _has_cjk(obs_status.text), "ObservatoryStatus in EN: '%s'" % (obs_status.text if obs_status else ""))
		await _set_lang(menu, "zh-Hans")
		_expect(obs_status != null and _has_cjk(obs_status.text) and not obs_status.text.contains("Match ended"), "ObservatoryStatus switches live to ZH: '%s'" % (obs_status.text if obs_status else ""))
		await _set_lang(menu, "en")
		_expect(obs_status != null and not _has_cjk(obs_status.text), "ObservatoryStatus switches live back to EN: '%s'" % (obs_status.text if obs_status else ""))

	# 6. Verify visible _transition_layer resolution focus face switches ZH -> EN with 0 CJK tooltips
	if arr != null:
		await _set_lang(menu, "zh-Hans")
		var focus_entry := {
			"card_face_mode": "back",
			"state": "RESOLVED",
			"seat_label": "AI玩家 2",
			"accent": "#7fb6ff",
		}
		var focus_face := arr.call("_build_resolution_focus_face", focus_entry) as Control
		for _i in range(4):
			await process_frame
		await _set_lang(menu, "en")
		for _i in range(6):
			await process_frame
		var focus_leaks: Array[String] = []
		if is_instance_valid(focus_face):
			var nodes: Array = [focus_face]
			nodes.append_array(focus_face.find_children("*", "Control", true, false))
			for n in nodes:
				var c := n as Control
				if is_instance_valid(c) and c.is_visible_in_tree() and not c.tooltip_text.is_empty():
					var tt := c.atr(c.tooltip_text)
					if _has_cjk(tt):
						focus_leaks.append("%s='%s'" % [c.name, tt.left(60)])
			focus_face.queue_free()
		_expect(focus_leaks.is_empty(), "Resolution focus face in _transition_layer has 0 CJK tooltips after ZH->EN live switch: %s" % str(focus_leaks))

	main.queue_free()
	for _i in range(4):
		await process_frame

	print("V076_OBSERVATORY_PAUSE_QUEUE_UPKEEP_LOCALE|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
