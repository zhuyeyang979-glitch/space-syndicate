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
		push_error("M12_FAIL: " + label)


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


func _check_late_queue_placement(screen: Control, callout: Control) -> void:
	_expect(is_instance_valid(callout) and callout.is_visible_in_tree(), "First-game guide is visible for the late queue placement check")
	if not is_instance_valid(callout) or not callout.is_visible_in_tree():
		return
	var coach := screen.get_node("V073PlaytestCoachMarks")
	var anchors: Dictionary = coach.get("_anchors")
	var previous: Variant = anchors.get("queue_rail")
	# Reproduce the layout order from a cold resume without changing match state.
	var late_rail := Control.new()
	late_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(late_rail)
	late_rail.size = callout.size
	late_rail.position = callout.global_position
	anchors["queue_rail"] = late_rail
	for _frame in range(5):
		await process_frame
	_expect(not callout.get_global_rect().intersects(late_rail.get_global_rect()), "Late queue appearance clears the guide from its controls")
	var track := anchors.get("track") as Control
	_expect(is_instance_valid(track) and track.is_visible_in_tree() and not callout.get_global_rect().intersects(track.get_global_rect()), "Guide leaves the visible supply track available while clearing the action queue")
	var settled := int(coach.call("debug_snapshot").position_recompute_count)
	for _frame in range(8):
		await process_frame
	_expect(int(coach.call("debug_snapshot").position_recompute_count) == settled, "Stationary queue does not continually reposition the guide")
	anchors["queue_rail"] = previous
	late_rail.queue_free()


func _run() -> void:
	var table: Node = MainScene.instantiate()
	root.add_child(table)
	current_scene = table
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	for _i in range(6):
		await process_frame

	var menu: Node = table.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var flow: Node = table.get_node("%V075RuntimeComposition")
	var screen: Control = table.get_node("%V075GameScreen") as Control
	menu.call("_on_commercial_settings_changed", {"language": "en"})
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
	for _i in range(6):
		await process_frame

	# 1. Coach Marks card and buttons use styled StyleBoxFlat
	var coach_callout := screen.find_child("CoachCallout", true, false) as PanelContainer
	_expect(coach_callout != null and coach_callout.get_theme_stylebox("panel") is StyleBoxFlat, "CoachCallout styled with StyleBoxFlat")
	await _check_late_queue_placement(screen, coach_callout)
	for cname: String in ["CoachSkipAll", "CoachClose", "CoachNext"]:
		var cb := screen.find_child(cname, true, false) as Button
		_expect(cb != null and cb.get_theme_stylebox("normal") is StyleBoxFlat, "Coach button styled: " + cname)
	var skip_btn := screen.find_child("CoachSkipAll", true, false) as Button
	if skip_btn != null:
		skip_btn.pressed.emit()
		for _i in range(4):
			await process_frame

	# 2. Expanded Feedback Marker Bar translates cleanly in EN with zero CJK and fits viewport
	var reopen := screen.find_child("MarkerReopen", true, false) as Button
	if reopen != null:
		reopen.pressed.emit()
		for _i in range(5):
			await process_frame
	for bname: String in ["ConfusedButton", "FrustratedButton", "FunButton"]:
		var mb := screen.find_child(bname, true, false) as Button
		var disp := mb.atr(mb.text) if mb != null else ""
		_expect(mb != null and mb.is_visible_in_tree() and not disp.is_empty() and not _has_cjk(disp), "Feedback bar button localized in EN: %s='%s'" % [bname, disp])
	var note := screen.find_child("MarkerNote", true, false) as LineEdit
	var ph := note.atr(note.placeholder_text) if note != null else ""
	_expect(note != null and not _has_cjk(ph) and note.get_theme_stylebox("normal") is StyleBoxFlat, "Feedback note placeholder localized & styled: " + ph)
	var marker_panel := screen.get("_marker_panel") as Control
	var vp := Rect2(Vector2.ZERO, Vector2(1280.0, 800.0))
	_expect(marker_panel != null and vp.encloses(marker_panel.get_global_rect()), "Expanded Feedback bar stays strictly inside 1280x800 viewport: " + str(marker_panel.get_global_rect() if marker_panel != null else Rect2()))

	# 3. Post-Match Questionnaire framed card and buttons styled
	var q_panel := screen.find_child("QuestionnaireRoot", true, false).get_node_or_null("Margin/Panel") as PanelContainer
	_expect(q_panel != null and q_panel.get_theme_stylebox("panel") is StyleBoxFlat, "Questionnaire modal panel styled")
	for qbtn_name: String in ["QuestionnaireSkip", "QuestionnaireSubmit"]:
		var qb := screen.find_child(qbtn_name, true, false) as Button
		_expect(qb != null and qb.get_theme_stylebox("normal") is StyleBoxFlat, "Questionnaire button styled: " + qbtn_name)

	# 4. Virtualized Target Rail panel, toggle, and search styled
	var rail := screen.find_child("V074VirtualizedTargetRail", true, false) as PanelContainer
	_expect(rail != null and rail.get_theme_stylebox("panel") is StyleBoxFlat, "VirtualizedTargetRail styled")
	var search := rail.find_child("SearchInput", true, false) as LineEdit if rail != null else null
	_expect(search != null and search.get_theme_stylebox("normal") is StyleBoxFlat, "VirtualizedTargetRail search input styled")

	table.queue_free()
	current_scene = null
	for _i in range(5):
		await process_frame

	print("V076_COACH_FEEDBACK_QUESTIONNAIRE_RAIL_POLISH|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
