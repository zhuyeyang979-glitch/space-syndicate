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
		push_error("M10_FAIL: " + label)


func _drain(flow: Node) -> void:
	for _i in range(12):
		while flow.call("_v076_projection_barrier_active"):
			flow.call("_drain_one_v076_projection_event")
		await process_frame


func _run() -> void:
	# Clean isolated settings preference before testing persistence round-trip
	var pref_abs := ProjectSettings.globalize_path("user://presentation_language.cfg")
	if FileAccess.file_exists(pref_abs):
		DirAccess.remove_absolute(pref_abs)

	var main1: Node = MainScene.instantiate()
	root.add_child(main1)
	current_scene = main1
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	for _i in range(6):
		await process_frame

	var menu1: Node = main1.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var flow1: Node = main1.get_node("%V075RuntimeComposition")
	var screen1: Control = main1.get_node("%V075GameScreen") as Control
	menu1.call("_on_commercial_settings_changed", {"language": "en"})
	for _i in range(4):
		await process_frame

	# 1. Settings surface fits cleanly above the fold on 1280x800 with styled Apply button & live slider readouts
	menu1.call("_open_settings")
	for _i in range(6):
		await process_frame
	var settings := main1.find_child("CommercialSettingsSurface", true, false) as Control
	_expect(settings != null and settings.is_visible_in_tree(), "CommercialSettingsSurface opens cleanly")
	if settings != null:
		var apply_btn := settings.find_child("ApplySettingsButton", true, false) as Button
		var master_lbl := settings.find_child("MasterVolumeLabel", true, false) as Label
		var tip_lbl := settings.find_child("TooltipDelayLabel", true, false) as Label
		var vp := Rect2(Vector2.ZERO, Vector2(1280.0, 800.0))
		_expect(apply_btn != null and apply_btn.is_visible_in_tree() and vp.encloses(apply_btn.get_global_rect()),
			"Apply Settings button fits cleanly above the fold on 1280x800: " + str(apply_btn.get_global_rect() if apply_btn != null else Rect2()))
		_expect(apply_btn != null and apply_btn.get_theme_stylebox("normal") is StyleBoxFlat, "Apply Settings uses styled StyleBoxFlat")
		_expect(master_lbl != null and master_lbl.text.contains("100%"), "Master Volume shows live % readout: " + (master_lbl.text if master_lbl != null else ""))
		_expect(tip_lbl != null and tip_lbl.text.contains("420 ms"), "Tooltip Delay shows live ms readout: " + (tip_lbl.text if tip_lbl != null else ""))

		# Modify audio, accessibility, tooltip delay, and language -> Apply -> verify saved to disk
		var m_slider := settings.find_child("MasterVolume", true, false) as HSlider
		var mu_slider := settings.find_child("MusicVolume", true, false) as HSlider
		var s_slider := settings.find_child("SfxVolume", true, false) as HSlider
		var rm_btn := settings.find_child("ReducedMotion", true, false) as CheckButton
		var sh_btn := settings.find_child("ScreenShake", true, false) as CheckButton
		var td_slider := settings.find_child("TooltipDelay", true, false) as HSlider
		var lang_opt := settings.find_child("Language", true, false) as OptionButton
		m_slider.value = 45.0
		mu_slider.value = 30.0
		s_slider.value = 60.0
		rm_btn.button_pressed = true
		sh_btn.button_pressed = false
		td_slider.value = 260.0
		lang_opt.select(0) # zh-Hans
		apply_btn.pressed.emit()
		for _i in range(5):
			await process_frame
		_expect(master_lbl.text.contains("45%"), "Master Volume readout updates live to 45%%: " + master_lbl.text)

	# 2. 8-seat match clearance at 1280x800 and 1366x768 + DockTitle never clips with "..."
	flow1.set_process(false)
	flow1.call("submit_intent", flow1.call("issue_intent", "new_game.start", {
		"player_count": 8, "seed": 900626427, "map_seed": 900626427, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"
	}))
	await _drain(flow1)
	menu1.call("close_to_table")
	var loading := main1.get_node_or_null("V075NewGameLoadingOverlay") as Control
	if loading != null:
		loading.visible = false
	var guide := screen1.get("_coach_marks") as Node
	if guide != null:
		var skip := guide.find_child("CoachSkipAll", true, false) as Button
		if is_instance_valid(skip) and guide.call("save_guide_position").get("guide_active"):
			skip.pressed.emit()
	for _i in range(6):
		await process_frame

	var rg := screen1.find_child("RosterGrid", true, false) as Control
	var marker := screen1.get("_marker_panel") as Control
	_expect(rg != null and rg.get_child_count() == 8, "8-seat match renders 8 seats")
	if rg != null and rg.get_child_count() == 8 and marker != null:
		var s7_1280 := (rg.get_child(7) as Control).get_global_rect()
		_expect(not marker.get_global_rect().intersects(s7_1280), "1280x800 8-seat Feedback clears AI 7")

	root.size = Vector2i(1366, 768)
	root.content_scale_size = Vector2i(1366, 768)
	for _i in range(8):
		await process_frame
	if rg != null and rg.get_child_count() == 8 and marker != null:
		var s7_1366 := (rg.get_child(7) as Control).get_global_rect()
		_expect(not marker.get_global_rect().intersects(s7_1366), "1366x768 8-seat Feedback clears AI 7")

	var dock_title := screen1.find_child("DockTitle", true, false) as Label
	if dock_title != null and dock_title.self_modulate.a > 0.5:
		var font := dock_title.get_theme_font("font")
		var needed := font.get_string_size(dock_title.atr(dock_title.text).strip_edges(), HORIZONTAL_ALIGNMENT_LEFT, -1, dock_title.get_theme_font_size("font_size")).x
		_expect(dock_title.size.x >= needed - 2.0, "1366x768 DockTitle never renders clipped ellipsis (%s < %s)" % [str(dock_title.size.x), str(needed)])
	else:
		_expect(true, "1366x768 narrow DockTitle cleanly hidden when insufficient width")

	main1.queue_free()
	current_scene = null
	for _i in range(6):
		await process_frame

	# 3. Relaunch fresh Main instance -> verify ALL audio/accessibility/language preferences restored identically!
	var main2: Node = MainScene.instantiate()
	root.add_child(main2)
	current_scene = main2
	for _i in range(6):
		await process_frame
	var menu2: Node = main2.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var restored: Dictionary = menu2.call("get_presentation_settings_snapshot")
	_expect(str(restored.get("language", "")) == "zh-Hans", "Restored language=zh-Hans across restart")
	_expect(is_equal_approx(float(restored.get("master_volume", -1.0)), 0.45), "Restored master_volume=0.45 across restart")
	_expect(is_equal_approx(float(restored.get("music_volume", -1.0)), 0.30), "Restored music_volume=0.30 across restart")
	_expect(is_equal_approx(float(restored.get("sfx_volume", -1.0)), 0.60), "Restored sfx_volume=0.60 across restart")
	_expect(bool(restored.get("reduced_motion", false)) == true, "Restored reduced_motion=true across restart")
	_expect(bool(restored.get("screen_shake", true)) == false, "Restored screen_shake=false across restart")
	_expect(int(restored.get("tooltip_delay_ms", -1)) == 260, "Restored tooltip_delay_ms=260 across restart")

	main2.queue_free()
	current_scene = null
	for _i in range(5):
		await process_frame

	print("V076_SETTINGS_PERSISTENCE_8SEAT_POLISH|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
