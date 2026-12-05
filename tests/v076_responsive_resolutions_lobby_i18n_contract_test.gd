extends SceneTree

const MainScene := preload("res://scenes/main.tscn")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M9_FAIL: " + label)


func _has_cjk(s: String) -> bool:
	for i in range(s.length()):
		var cp := s.unicode_at(i)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			return true
	return false


func _drain(flow: Node) -> void:
	for _i in range(12):
		while flow.call("_v076_projection_barrier_active"):
			flow.call("_drain_one_v076_projection_event")
		await process_frame


func _collect_visible_cjk(root_node: Node) -> Array[String]:
	var found: Array[String] = []
	var queue: Array[Node] = [root_node]
	while not queue.is_empty():
		var n := queue.pop_front() as Node
		if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
			continue
		for child in n.get_children():
			queue.append(child)
		if not (n is Control):
			continue
		var ctrl := n as Control
		var txt := ""
		if ctrl is Label:
			txt = (ctrl as Label).atr((ctrl as Label).text)
		elif ctrl is Button:
			txt = (ctrl as Button).atr((ctrl as Button).text)
		elif ctrl is RichTextLabel:
			txt = (ctrl as RichTextLabel).get_parsed_text()
		txt = txt.strip_edges()
		if txt.is_empty() or txt == "简体中文" or (txt.contains("简体中文") and ctrl is OptionButton):
			continue
		if _has_cjk(txt):
			found.append("%s=%s" % [str(ctrl.name), txt.left(60)])
	return found


func _run() -> void:
	var table: Node = MainScene.instantiate()
	root.add_child(table)
	current_scene = table
	root.size = Vector2i(1366, 768)
	root.content_scale_size = Vector2i(1366, 768)
	for _i in range(6):
		await process_frame

	var menu: Node = table.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var flow: Node = table.get_node("%V075RuntimeComposition")
	var screen: Control = table.get_node("%V075GameScreen") as Control
	menu.call("_on_commercial_settings_changed", {"language": "en"})
	for _i in range(5):
		await process_frame

	# 1. Zero stale Chinese labels on initial English Lobby (including idle background table)
	var lobby_cjk := _collect_visible_cjk(table)
	_expect(lobby_cjk.is_empty(), "EN initial Lobby has zero stale Chinese labels: " + str(lobby_cjk))

	# 2. Setup modal buttons use styled StyleBoxFlat
	for btn_name: String in ["StartConfiguredButton", "StartOverlayClose", "RandomSeedButton", "CopySeedButton", "RegeneratePreviewButton"]:
		var btn := screen.find_child(btn_name, true, false) as Button
		_expect(is_instance_valid(btn) and btn.get_theme_stylebox("normal") is StyleBoxFlat, "Setup dialog button styled: " + btn_name)

	# 3. 1366x768 live 4-seat Table View fits all 4 player cards inside RosterPanel without clipping AI 3
	flow.set_process(false)
	flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {
		"player_count": 4, "seed": 900626427, "map_seed": 900626427, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"
	}))
	await _drain(flow)
	menu.call("close_to_table")
	var loading := table.get_node_or_null("V075NewGameLoadingOverlay") as Control
	if loading != null:
		loading.visible = false
	var guide := screen.get("_coach_marks") as Node
	if guide != null:
		var skip := guide.find_child("CoachSkipAll", true, false) as Button
		if is_instance_valid(skip) and guide.call("save_guide_position").get("guide_active"):
			skip.pressed.emit()
	for _i in range(6):
		await process_frame

	var roster_panel := screen.find_child("RosterPanel", true, false) as Control
	var roster_grid := screen.find_child("RosterGrid", true, false) as Control
	_expect(roster_panel != null and roster_grid != null and roster_grid.get_child_count() == 4, "1366x768 table renders 4 seats in RosterGrid")
	if roster_panel != null and roster_grid != null and roster_grid.get_child_count() == 4:
		var rp_rect := roster_panel.get_global_rect()
		var last_seat := roster_grid.get_child(3) as Control
		var seat_rect := last_seat.get_global_rect()
		_expect(last_seat.is_visible_in_tree() and seat_rect.end.y <= rp_rect.end.y + 1.0,
			"1366x768 4th player card (AI 3) fits cleanly inside RosterPanel (%s vs %s)" % [str(seat_rect), str(rp_rect)])
		_expect(last_seat.size_flags_horizontal == Control.SIZE_EXPAND_FILL, "Roster seat cards expand horizontally")
		var marker := screen.get("_marker_panel") as Control
		if is_instance_valid(marker) and marker.is_visible_in_tree():
			var m_rect := marker.get_global_rect()
			_expect(not m_rect.intersects(seat_rect), "1366x768 Feedback marker clears 4th player card (%s vs %s)" % [str(m_rect), str(seat_rect)])

	# 4. Planet View -> 1920x1080 -> Table View keeps RootMargin strictly inside 1920x1080 (0px overflow)
	var pv_btn := screen.find_child("PlanetFirstLayoutButton", true, false) as Button
	if pv_btn != null:
		pv_btn.pressed.emit()
		for _i in range(5):
			await process_frame
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = Vector2i(1920, 1080)
	for _i in range(6):
		await process_frame
	if pv_btn != null:
		pv_btn.pressed.emit()
		for _i in range(8):
			await process_frame
	var root_margin := screen.get_node_or_null("RootMargin") as Control
	_expect(root_margin != null, "RootMargin exists")
	if root_margin != null:
		var rm_rect := root_margin.get_global_rect()
		_expect(rm_rect.end.y <= 1080.5 and rm_rect.end.x <= 1920.5,
			"1920x1080 Table View RootMargin fits within viewport with zero overflow: " + str(rm_rect))

	table.queue_free()
	current_scene = null
	for _i in range(5):
		await process_frame

	print("V076_RESPONSIVE_RESOLUTIONS_LOBBY_I18N|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
