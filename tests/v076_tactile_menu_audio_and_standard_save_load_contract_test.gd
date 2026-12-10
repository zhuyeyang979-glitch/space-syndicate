extends SceneTree

const MAIN := preload("res://scenes/main.tscn")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _tap_key(code: Key, shift := false) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.shift_pressed = shift
		key.pressed = down
		root.push_input(key, true)
		await process_frame


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M24_TACTILE_AUDIO_SAVE_LOAD_FAIL: " + label)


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
	var audio_host := screen.get_node_or_null("CommercialAudioPresentationHost")
	var sfx_svc := audio_host.get_node_or_null("CommercialAudioPresentationService") if audio_host != null else null

	_expect(audio_host != null and sfx_svc != null, "CommercialAudioPresentationHost and SFX service present")

	var cur: Dictionary = (menu.call("get_presentation_settings_snapshot") as Dictionary).duplicate(true)
	cur["language"] = "en"
	menu.call("_on_commercial_settings_changed", cur)
	for _i in range(4):
		await process_frame

	# 1. Dynamically added Lobby buttons emit real hover & confirm SFX
	var plays_before := int((sfx_svc.call("debug_snapshot") as Dictionary).get("play_count", 0))
	var rej_before := int((sfx_svc.call("debug_snapshot") as Dictionary).get("rejection_count", 0))
	var lobby := menu.get("_root_lobby") as Control
	if lobby == null:
		lobby = main.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	var rules_btn: Button = null
	if lobby != null:
		for b in lobby.find_children("*", "Button", true, false):
			var btn := b as Button
			if btn.is_visible_in_tree() and btn.atr(btn.text).contains("Rules"):
				rules_btn = btn
				break
	_expect(rules_btn != null, "Root Lobby Rules button present")
	if rules_btn != null:
		rules_btn.mouse_entered.emit()
		rules_btn.pressed.emit()
		for _i in range(4):
			await process_frame
	var snap_after := sfx_svc.call("debug_snapshot") as Dictionary
	var plays_after := int(snap_after.get("play_count", 0))
	var rej_after := int(snap_after.get("rejection_count", 0))
	_expect(plays_after >= plays_before + 2, "Dynamic Lobby button hover + click play real SFX (before=%d after=%d)" % [plays_before, plays_after])
	_expect(rej_after == rej_before, "Dynamic Lobby SFX produced zero rejections (before=%d after=%d)" % [rej_before, rej_after])

	# 2. Volume=0 truly mutes Master/Music/SFX buses and restoring unmutes cleanly
	audio_host.call("apply_presentation_settings", {"master_volume": 0.0, "music_volume": 0.0, "sfx_volume": 0.0})
	_expect(AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "Master bus muted at 0.0")
	_expect(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "Music bus muted at 0.0")
	_expect(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "SFX bus muted at 0.0")
	audio_host.call("apply_presentation_settings", {"master_volume": 1.0, "music_volume": 0.75, "sfx_volume": 0.85})
	_expect(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "Master bus unmuted at 1.0")
	_expect(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "Music bus unmuted at 0.75")
	_expect(not AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "SFX bus unmuted at 0.85")

	# 3. End-to-end Standard Save -> Fresh Main Cold Reload -> Root Lobby Load Game -> Verified Restore
	flow.set_process(false)
	flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {
		"player_count": 4, "seed": 900626427, "map_seed": 900626427, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"
	}))
	for _i in range(10):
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

	menu.call("open_pause_menu")
	for _i in range(5):
		await process_frame
	var save_btn := main.find_child("SaveStandardGame", true, false) as Button
	_expect(save_btn != null and save_btn.is_visible_in_tree(), "Pause Menu SaveStandardGame button visible")
	var plays_before_save := int((sfx_svc.call("debug_snapshot") as Dictionary).get("play_count", 0))
	if save_btn != null:
		var resume_btn := (menu.call("_menu_overlay") as SpaceSyndicateMenuOverlay).continue_button
		_expect(resume_btn.has_focus(), "Continue is initially focused")
		await _tap_key(KEY_TAB)
		_expect(save_btn.has_focus(), "Tab reaches Save Game from Continue")
		await _tap_key(KEY_TAB, true)
		_expect(resume_btn.has_focus(), "Shift+Tab returns from Save Game to Continue")
		await _tap_key(KEY_TAB)
		if save_btn.has_focus():
			await _tap_key(KEY_ENTER)
		for _i in range(6):
			await process_frame
		_expect(save_btn.text == "Game saved", "SaveStandardGame text updates to 'Game saved': '%s'" % save_btn.text)
		var sb := save_btn.get_theme_stylebox("normal") as StyleBoxFlat
		_expect(sb != null and sb.border_color.is_equal_approx(Color("#22c55e")), "SaveStandardGame receives emerald confirmation border after save")
	var plays_after_save := int((sfx_svc.call("debug_snapshot") as Dictionary).get("play_count", 0))
	_expect(plays_after_save > plays_before_save, "Dynamic SaveStandardGame click plays confirm SFX")
	_expect(bool(flow.call("standard_slot_exists")), "Standard save slot written to user://standard_run/current.save")

	# Cold reload Main and load the saved match from Root Lobby
	main.queue_free()
	for _i in range(6):
		await process_frame

	main = MAIN.instantiate()
	root.add_child(main)
	for _i in range(8):
		await process_frame
	menu = main.get_node("%CommercialMenuLifecycleApplicationFlowController")
	flow = main.get_node("%V075RuntimeComposition")
	cur = (menu.call("get_presentation_settings_snapshot") as Dictionary).duplicate(true)
	cur["language"] = "en"
	menu.call("_on_commercial_settings_changed", cur)
	for _i in range(4):
		await process_frame
	var load_btn := menu.get("_load_run_button") as Button
	_expect(load_btn != null and load_btn.visible and not load_btn.disabled, "Root Lobby Load Game button visible and enabled after save")
	var restore_result: Array = []
	flow.connect("standard_restore_finished", func(outcome: Dictionary) -> void:
		restore_result.append(outcome)
	)
	var saved_lobby := menu.get("_root_lobby") as SpaceSyndicateMenuRootLobby
	var hero := saved_lobby.find_child("MainMenuCommandCard", true, false) as Control
	var new_game := saved_lobby.get_action_button("new_run")
	_expect(is_instance_valid(load_btn) and load_btn.atr(load_btn.text) == "Resume Saved Game", "The primary saved action has a specific English label")
	_expect(is_instance_valid(hero) and is_instance_valid(load_btn) and hero.is_ancestor_of(load_btn) and load_btn.has_focus(), "A cold launch with a standard save focuses its primary resume action")
	_expect(is_instance_valid(new_game) and new_game.is_visible_in_tree() and not new_game.disabled, "New Game stays available beside the saved game")
	if is_instance_valid(load_btn) and load_btn.has_focus():
		await _tap_key(KEY_ENTER)
	for _w in range(60):
		await process_frame
		if not restore_result.is_empty():
			break
	for _i in range(6):
		await process_frame
	_expect(not restore_result.is_empty() and bool((restore_result[0] as Dictionary).get("accepted", false)), "Standard cold restore succeeds: %s" % str(restore_result))
	_expect(not bool(menu.call("is_menu_visible")), "Restored match closes menu back to live table")
	_expect(str(flow.call("runtime_phase")) == "submission", "Restored match resumes in submission phase: '%s'" % str(flow.call("runtime_phase")))

	main.queue_free()
	for _i in range(4):
		await process_frame

	print("V076_TACTILE_AUDIO_SAVE_LOAD|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
