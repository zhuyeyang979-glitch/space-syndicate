extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const CARD_ART_VIEW := preload("res://scripts/card_art_view.gd")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M23_PAUSE_COACH_RELEASE_ASSET_FAIL: " + label)


func _run() -> void:
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)

	# 1. Verify release non-commercial asset guard & zero night_patrol reference in v073_sample_game_screen.gd
	_expect(bool(CARD_ART_VIEW.is_release_noncommercial_guard_active(true)), "CardArtView release non-commercial guard activates in release builds")
	_expect(not bool(CARD_ART_VIEW.is_release_noncommercial_guard_active(false)), "CardArtView release guard stays off in dev mode")
	var v073_src := FileAccess.get_file_as_string("res://scripts/ui/v073/v073_sample_game_screen.gd")
	_expect(not v073_src.contains("night_patrol"), "v073_sample_game_screen.gd contains zero non-commercial night_patrol references")

	# 2. Boot main.tscn in EN, start match, verify CoachCallout solid opaque bg + shadow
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
	var callout := coach.find_child("CoachCallout", true, false) as PanelContainer if coach != null else null
	_expect(callout != null, "CoachCallout exists in V073PlaytestCoachMarks")
	if callout != null:
		var sb := callout.get_theme_stylebox("panel") as StyleBoxFlat
		_expect(sb != null and sb.bg_color.a >= 0.999, "CoachCallout uses 100%% opaque backdrop to prevent sRGB bleed-through (alpha=%.3f)" % (sb.bg_color.a if sb else -1.0))
		_expect(sb != null and sb.shadow_size >= 12, "CoachCallout has drop shadow for visual separation (shadow=%d)" % (sb.shadow_size if sb else -1))

	if coach != null:
		var skip := coach.find_child("CoachSkipAll", true, false) as Button
		if is_instance_valid(skip) and skip.is_visible_in_tree():
			skip.pressed.emit()
	for _i in range(3):
		await process_frame

	# 3. Open Pause Menu and verify compact centered dialog bounds, info strips, and styled SaveStandardGame
	var opened := bool(menu.call("open_pause_menu"))
	_expect(opened, "open_pause_menu succeeds on active standard match")
	for _i in range(5):
		await process_frame

	var surface := main.find_child("MenuSurfacePanel", true, false) as Control
	_expect(surface != null and surface.is_visible_in_tree(), "MenuSurfacePanel visible for Pause Menu")
	if surface != null:
		var r := surface.get_global_rect()
		_expect(r.size.x <= 760.0 and r.size.y <= 460.0, "Pause Menu renders as a compact centered dialog (size=%s)" % str(r.size))
		_expect(r.position.x >= 200.0 and r.position.y >= 100.0, "Pause Menu is cleanly centered on 1280x800 viewport (pos=%s)" % str(r.position))

	var summary := main.find_child("PauseMenuSummaryBoard", true, false) as Control
	_expect(summary != null and summary.is_visible_in_tree(), "PauseMenuSummaryBoard visible")
	if summary != null:
		var c_card := summary.get_node_or_null("ContinueCard") as PanelContainer
		var c_sb := c_card.get_theme_stylebox("panel") as StyleBoxFlat if c_card != null else null
		_expect(c_sb != null and c_sb.border_width_left == 3, "Pause ContinueCard styled as left-accented info strip")
		var save_btn := summary.find_child("SaveStandardGame", true, false) as Button
		_expect(save_btn != null and save_btn.is_visible_in_tree() and save_btn.custom_minimum_size.y >= 40.0, "SaveStandardGame button visible and styled in Pause Menu")

	main.queue_free()
	for _i in range(4):
		await process_frame

	print("V076_PAUSE_COACH_RELEASE_ASSET|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
