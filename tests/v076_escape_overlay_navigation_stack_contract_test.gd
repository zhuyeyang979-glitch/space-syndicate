extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const ReadableCardDetail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M11_ESC_FAIL: " + label)


func _drain(flow: Node) -> void:
	for _i in range(12):
		while flow.call("_v076_projection_barrier_active"):
			flow.call("_drain_one_v076_projection_event")
		await process_frame


func _tap_key(code: Key, shift := false) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.window_id = root.get_window_id()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = pressed
		ev.shift_pressed = shift
		ev.echo = false
		root.push_input(ev, true)
		for _i in range(4):
			await process_frame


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
	for _i in range(4):
		await process_frame

	# 1. Idle Root Lobby -> Esc -> Quit Confirmation -> Esc -> cancels Quit Confirmation
	await _tap_key(KEY_ESCAPE)
	_expect(bool(menu.call("is_quit_confirmation_visible")), "Esc on idle Lobby opens Quit Confirmation")
	await _tap_key(KEY_ESCAPE)
	_expect(not bool(menu.call("is_quit_confirmation_visible")) and str(menu.get("_last_shell_kind")) == "root", "Second Esc cancels Quit Confirmation cleanly")

	# 2. Settings -> Esc -> returns cleanly to Lobby
	menu.call("_open_settings")
	for _i in range(4):
		await process_frame
	_expect(str(menu.get("_last_shell_kind")) == "settings", "Settings opened")
	await _tap_key(KEY_ESCAPE)
	_expect(str(menu.get("_last_shell_kind")) == "root" and bool(menu.call("is_menu_visible")), "Esc from Settings returns to Lobby")

	# 3. Rules -> Esc -> returns cleanly to Lobby
	menu.call("_open_static_rules")
	for _i in range(4):
		await process_frame
	_expect(str(menu.get("_last_shell_kind")) == "rules", "Rules opened")
	await _tap_key(KEY_ESCAPE)
	_expect(str(menu.get("_last_shell_kind")) == "root" and bool(menu.call("is_menu_visible")), "Esc from Rules returns to Lobby")

	# 4. Credits -> Esc -> returns cleanly to Lobby
	menu.call("_open_credits")
	for _i in range(4):
		await process_frame
	_expect(str(menu.get("_last_shell_kind")) == "credits", "Credits opened")
	await _tap_key(KEY_ESCAPE)
	_expect(str(menu.get("_last_shell_kind")) == "root" and bool(menu.call("is_menu_visible")), "Esc from Credits returns to Lobby")

	# 5. Card Library (Compendium) -> Esc -> returns cleanly to Lobby
	menu.call("_open_static_compendium")
	for _i in range(5):
		await process_frame
	_expect(str(menu.get("_last_shell_kind")) == "compendium", "Card Library opened")
	await _tap_key(KEY_ESCAPE)
	_expect(str(menu.get("_last_shell_kind")) == "root" and bool(menu.call("is_menu_visible")), "Esc from Card Library returns to Lobby")

	# 6. New Game Setup (StartOverlay) -> Esc -> closes setup and returns cleanly to Lobby
	menu.call("_on_root_setup_requested")
	for _i in range(5):
		await process_frame
	var start_ov := screen.find_child("StartOverlay", true, false) as Control
	_expect(start_ov != null and start_ov.is_visible_in_tree(), "New Game Setup opened")
	await _tap_key(KEY_ESCAPE)
	_expect((start_ov == null or not start_ov.is_visible_in_tree()) and bool(menu.call("is_menu_visible")), "Esc from New Game Setup closes setup back to Lobby")

	# Start live 4-seat game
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

	# 7. Region Popup -> Esc -> closes Region Popup WITHOUT opening Pause Menu
	screen.call("_set_public_region_copy", {
		"region_id": "region.010", "display_name": "区域 11", "terrain_class": "ocean", "sunlit": false,
		"solar_efficiency_multiplier_bps": 10000, "neighbor_region_ids": ["region.007"],
		"occupied_facility_count": 1, "potential_facility_slot_count": 3, "public_facilities": [], "dto_fingerprint": "fp.esc.11"
	})
	var rpop := screen.find_child("RegionPopup", true, false) as Control
	if rpop != null:
		rpop.visible = true
	for _i in range(4):
		await process_frame
	_expect(rpop != null and rpop.is_visible_in_tree(), "Region Popup opened")
	await _tap_key(KEY_ESCAPE)
	_expect((rpop == null or not rpop.is_visible_in_tree()) and not bool(menu.call("is_menu_visible")), "Esc closes Region Popup first without opening Pause Menu")

	# 8. Fullscreen Map -> Esc -> closes Fullscreen Map WITHOUT opening Pause Menu
	var fs_btn := screen.find_child("FullscreenButton", true, false) as Button
	if fs_btn != null:
		fs_btn.pressed.emit()
		for _i in range(5):
			await process_frame
	var fs_ov := screen.find_child("PlanetFullscreenOverlay", true, false) as Control
	_expect(fs_ov != null and fs_ov.is_visible_in_tree(), "Fullscreen Map opened")
	await _tap_key(KEY_ESCAPE)
	_expect((fs_ov == null or not fs_ov.is_visible_in_tree()) and not bool(menu.call("is_menu_visible")), "Esc closes Fullscreen Map first without opening Pause Menu")

	# 9. ReadableCardDetail (Shift+F10 on starter card) -> Esc -> closes Detail WITHOUT opening Pause Menu
	var hand_rail := screen.find_child("HandRail", true, false) as Control
	var first_card := hand_rail.get_child(0) as Control if hand_rail != null and hand_rail.get_child_count() > 0 else null
	if first_card != null:
		first_card.call("open_readable_detail")
		for _i in range(4):
			await process_frame
		var detail := ReadableCardDetail.active_for(first_card)
		_expect(is_instance_valid(detail) and detail.is_visible_in_tree(), "ReadableCardDetail opens on live table")
		await _tap_key(KEY_ESCAPE)
		_expect(ReadableCardDetail.active_for(first_card) == null and not bool(menu.call("is_menu_visible")), "Esc closes ReadableCardDetail first without opening Pause Menu")

	# 10. Clean Live Table -> Esc -> opens Pause Menu -> Esc -> resumes Table!
	await _tap_key(KEY_ESCAPE)
	_expect(bool(menu.call("is_menu_visible")) and str(menu.get("_last_shell_kind")) == "pause", "Esc on clean live Table opens Pause Menu")
	await _tap_key(KEY_ESCAPE)
	_expect(not bool(menu.call("is_menu_visible")) and str(menu.get("_last_shell_kind")) == "table", "Second Esc from Pause Menu resumes Table")

	table.queue_free()
	current_scene = null
	for _i in range(5):
		await process_frame

	print("V076_ESCAPE_OVERLAY_NAVIGATION_STACK|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
