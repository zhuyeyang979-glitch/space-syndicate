extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const CodexTextLocalizer := preload("res://scripts/ui/codex/codex_text_localizer.gd")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M36_CONTRACT_FAIL: " + label)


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
	var flow := main.get_node("%V075RuntimeComposition")
	var screen := main.get_node("%V075GameScreen") as Control

	await _set_lang(menu, "en")

	# 1. Codex military stat localization uses player-facing Region Assault Damage (not Budget)
	var mil_en := CodexTextLocalizer.localize_text("区域伤害预算 4；对怪兽伤害 2。")
	_expect(mil_en == "Region Assault Damage 4; Monster Damage 2.", "Codex military stats free of budget jargon: " + mil_en)

	# 2. Launch 8-seat 24-region Standard match at 1280x720
	var res: Dictionary = flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {
		"player_count": 8,
		"seed": 900626427,
		"map_seed": 900626427,
		"region_count": 24,
		"geography_complexity": "STANDARD",
		"land_ocean_profile": "BALANCED",
	}))
	_expect(bool(res.get("accepted", false)), "8-seat 24-region standard match started")
	for _i in range(18):
		await process_frame
	menu.call("close_to_table")
	await create_timer(0.5).timeout
	await _wait(6)
	var coach := screen.get("_coach_marks") as Node
	if coach != null:
		var skip := coach.find_child("CoachSkipAll", true, false) as Button
		if is_instance_valid(skip) and skip.is_visible_in_tree():
			skip.pressed.emit()
			await _wait(4)
	flow.set_process(false)
	await _wait(4)

	# 3. 8-seat RosterScroll cleanly bounds all 8 seats ABOVE the Feedback button with ZERO overlap
	var roster_scroll := screen.find_child("RosterScroll", true, false) as ScrollContainer
	var roster_grid := screen.find_child("RosterGrid", true, false) as GridContainer
	var marker_reopen := screen.find_child("MarkerReopen", true, false) as Button
	_expect(roster_scroll != null and roster_grid != null and roster_grid.get_parent() == roster_scroll, "RosterGrid wrapped inside RosterScroll")
	_expect(roster_grid != null and roster_grid.get_child_count() == 8 and roster_grid.columns == 2, "8-seat roster renders 8 seats in 2 columns")
	if roster_scroll != null and marker_reopen != null and marker_reopen.is_visible_in_tree():
		var rs_rect := roster_scroll.get_global_rect()
		var mr_rect := marker_reopen.get_global_rect()
		_expect(not rs_rect.intersects(mr_rect), "1280x720 8-seat RosterScroll clears Feedback button without overlap (rs=%s mr=%s)" % [str(rs_rect), str(mr_rect)])

	# 4. Collapsed PublicArrangementDrawerHandle clears the top-left Planet header card at 1280x720
	var arr := screen.get("_central_public_action_arrangement") as Node
	if arr != null:
		if arr.has_method("_set_popout_expanded"):
			arr.call("_set_popout_expanded", false, false)
		if arr.has_method("_refresh_popout_geometry"):
			arr.call("_refresh_popout_geometry")
		await _wait(4)
	var handle: Control = arr.get("_popout_handle") as Control if arr != null else null
	var planet_board := screen.get("_planet_board") as Control
	var planet_header_panel: Control = null
	if planet_board != null:
		for n in planet_board.find_children("*", "Label", true, false):
			var l := n as Label
			if l.is_visible_in_tree() and l.atr(l.text).contains("Select a region"):
				planet_header_panel = l.get_parent().get_parent() as Control
				break
	_expect(handle != null and handle.is_visible_in_tree(), "Collapsed PublicArrangementDrawerHandle visible")
	_expect(planet_header_panel != null and planet_header_panel.is_visible_in_tree(), "Planet header card visible")
	if handle != null and planet_header_panel != null:
		var h_rect := handle.get_global_rect()
		var p_rect := planet_header_panel.get_global_rect()
		_expect(not h_rect.intersects(p_rect), "1280x720 Public queue handle clears Planet header card (handle=%s header=%s)" % [str(h_rect), str(p_rect)])

	print("M36_8SEAT_720P_ROSTER_QUEUE_HANDLE_CODEX_RESULT|", JSON.stringify({"checks": _checks, "failures": _failures}))
	main.queue_free()
	await _wait(2)
	quit(0 if _failures.is_empty() else 1)
