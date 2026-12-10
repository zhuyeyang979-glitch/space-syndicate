extends SceneTree

const MAIN := preload("res://scenes/main.tscn")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _check_queue_bounds(screen: Control, stage: String) -> void:
	var rail := screen.find_child("QueuedActionsSideRail", true, false) as Control
	_expect(is_instance_valid(rail) and rail.is_visible_in_tree(), stage + ": action queue is visible")
	if not is_instance_valid(rail) or not rail.is_visible_in_tree():
		return
	var hand := screen.get_node("RootMargin/Shell/DockPanel") as Control
	var target := screen.get_node("RootMargin/Shell/TargetPanel") as Control
	var planet := screen.get_node("RootMargin/Shell/TableArea/PlanetBoard") as Control
	var supply := screen.get_node("RootMargin/Shell/TrackPanel") as Control
	var goods_tab := screen.get_node("%CommodityHandTabButton") as Button
	var preview := screen.get("_commodity_hand_preview_panel") as Control
	_expect(goods_tab.is_visible_in_tree() and not goods_tab.disabled, stage + ": empty goods inventory remains available through its tab")
	_expect(not preview.is_visible_in_tree(), stage + ": the empty duplicate inventory takes no space beside the starting hand")
	_expect(supply.get_global_rect().end.y > hand.get_global_rect().position.y and supply.get_global_rect().end.x <= hand.get_global_rect().position.x, stage + ": the supply retains its left column beside the empty-inventory hand")
	var toggle := rail.find_child("RailToggleButton", true, false) as Button
	for _mode in range(2):
		var rail_rect := rail.get_global_rect()
		var mode := "collapsed" if bool(rail.call("is_collapsed")) else "expanded"
		print("STANDARD_QUEUE_BOUNDS|", stage, "|", mode, "|rail=", rail_rect, "|planet=", planet.get_global_rect(), "|targets=", target.get_global_rect(), "|hand=", hand.get_global_rect(), "|rail_min=", rail.get_combined_minimum_size())
		_expect(not rail_rect.intersects(hand.get_global_rect()), stage + " " + mode + ": action queue leaves the hand and confirmation buttons clear")
		_expect(not target.is_visible_in_tree() or not rail_rect.intersects(target.get_global_rect()), stage + " " + mode + ": action queue leaves the keyboard target list clear")
		toggle.pressed.emit()
		for _frame in range(5):
			await process_frame


func _check_empty_goods_navigation(screen: Control, flow: Node) -> void:
	var tab := screen.get_node("%CommodityHandTabButton") as Button
	tab.grab_focus()
	await _tap_key(KEY_ENTER)
	var link := screen.find_child("BrowseSupplyGoods", true, false) as Button
	_expect(is_instance_valid(link) and link.is_visible_in_tree(), "Empty goods page exposes a visible route to the supply")
	if not is_instance_valid(link):
		return
	_expect(link.text == "Find goods in the supply", "The inventory's supply action is readable in English")
	_expect(link.size.y <= tab.size.y + 16.0, "The navigation action uses button height instead of imitating an inventory card")
	var preview := screen.get("_commodity_hand_preview_panel") as Control
	_expect(not preview.is_visible_in_tree(), "The expanded inventory does not duplicate its empty contents in a second lane")
	await _tap_key(KEY_TAB)
	_expect(link.has_focus(), "One Tab from the open inventory reaches its supply action")
	if not link.has_focus():
		return
	var before: Dictionary = flow.call("local_snapshot")
	var receipts: Array[String] = []
	flow.connect("receipt_ready", func(r: Dictionary) -> void: receipts.append(str(r.get("intent_kind", ""))))
	# Presentation-only negative case: only the invisible offers are removed from navigation.
	var hidden_offers: Array[Control] = []
	for child in (screen.get("_track_rail") as Control).get_children():
		if child is V074TrackCardButton and child.visible and child.payload().get("card_kind") == "commodity_card":
			hidden_offers.append(child)
			child.hide()
	await _tap_key(KEY_ENTER)
	_expect(link.has_focus() and receipts.is_empty(), "When no good is visible, browsing keeps focus without acquiring anything")
	for hidden_offer in hidden_offers:
		hidden_offer.show()
	await _tap_key(KEY_ENTER)
	var offer := root.gui_get_focus_owner() as V074TrackCardButton
	_expect(is_instance_valid(offer) and offer.payload().get("card_kind") == "commodity_card" and offer.payload().get("claimable") == true, "The first activation focuses a real public claimable good")
	var after: Dictionary = flow.call("local_snapshot")
	_expect(receipts.is_empty() and before.get("personal_dbg") == after.get("personal_dbg"), "Finding goods leaves cash, inventory and actions alone")
	if not is_instance_valid(offer):
		return
	var product := str(offer.payload().get("card_definition_id", ""))
	await _tap_key(KEY_ENTER)
	for _frame in range(12):
		await process_frame
	var acquired: Dictionary = flow.call("local_snapshot")
	var items: Array = acquired.get("personal_dbg", {}).get("facts", {}).get("commodity_inventory", [])
	_expect(not product.is_empty() and items.size() == 1 and items[0].get("card_definition_id") == product, "Confirming the focused offer adds that exact good to the empty inventory")
	_expect(not is_instance_valid(screen.find_child("BrowseSupplyGoods", true, false)), "The first owned good replaces the empty inventory action")
	if OS.get_cmdline_user_args().has("--opening-goods-424") and items.size() == 1:
		await _check_goods_to_starter(screen, flow, items[0], receipts)


func _check_goods_to_starter(screen: Control, flow: Node, goods: Dictionary, receipts: Array[String]) -> void:
	var card := (screen.get("_hand_rail") as Control).get_child(0) as Control
	var before: Dictionary = flow.call("local_snapshot")
	var count := receipts.size()
	var center := card.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = center
	move.global_position = center
	root.push_input(move, true)
	await process_frame
	var hover_before := card.get("_hover_inspector_panel") as Control
	_expect(is_instance_valid(hover_before) and hover_before.is_visible_in_tree(), "The owned good really showed a pointer preview before opening")
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = center
		click.global_position = center
		click.button_index = MOUSE_BUTTON_LEFT
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		click.pressed = down
		root.push_input(click, true)
		await process_frame
	var popup := screen.get("_region_popup") as Control
	_expect(popup.is_visible_in_tree(), "Clicking the owned good opens its installation choices")
	var face: Dictionary = card.call("presentation_data")
	var body := screen.get("_region_popup_body") as RichTextLabel
	var catalog := preload("res://resources/presentation/alpha01_card_illustration_catalog.tres")
	var icon: Texture2D = catalog.texture_for_key(StringName(face.illustration_key))
	_expect(body.get_parsed_text().contains("Titanium Shell Clam I · Industry") and face.name == "Titanium Shell Clam", "Installation names the exact owned product, rank and industry")
	_expect(icon != null and not icon.resource_path.is_empty() and body.text.contains("[img=24x24]%s[/img]" % icon.resource_path), "The installation uses the same illustrated icon as the owned card")
	var rows := screen.get("_region_popup_choices") as Control
	var browse := rows.get_child(0) as Button if rows.get_child_count() > 0 else null
	_expect(is_instance_valid(browse) and browse.is_visible_in_tree(), "A matching buildable starter factory is reachable from the production row")
	if not is_instance_valid(browse):
		return
	_expect(goods.get("primary_color") == "industry" and browse.text.contains("factory"), "The seeded good and offered facility have the expected industry and role")
	_expect(rows.get_child(1) is Label, "No market shortcut is offered without an industry market in hand")
	_expect(not is_instance_valid(hover_before) or not hover_before.is_visible_in_tree(), "Opening install choices clears the duplicate hover description")
	browse.grab_focus()
	await _tap_key(KEY_ENTER)
	var focused := root.gui_get_focus_owner() as V075InteractiveCardFace
	var payload := focused.payload() if is_instance_valid(focused) else {}
	_expect(not popup.is_visible_in_tree() and screen.get("_active_hand_category") == "general" and payload.get("definition_id") == "starter.facility.factory.industry.rank_1", "Following the shortcut focuses the player's actual Industry Factory")
	var footer := screen.get("_action_status") as Label
	_expect(footer.is_visible_in_tree() and footer.text == "Card found in your hand. Press Enter or click it to choose.", "Browsing gives a next step rather than showing a cancellation")
	var after: Dictionary = flow.call("local_snapshot")
	_expect(str(screen.get("_selected_card_id")).is_empty() and before.get("personal_dbg") == after.get("personal_dbg") and before.get("queued_actions") == after.get("queued_actions") and receipts.size() == count, "Browsing a prerequisite never selects, queues, charges or installs it")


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
	var viewport_size := Vector2i(1600, 960) if "--wide-table" in OS.get_cmdline_user_args() else Vector2i(1280, 800)
	root.size = viewport_size
	root.content_scale_size = viewport_size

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
	var seed := 900626424 if OS.get_cmdline_user_args().has("--opening-goods-424") else 900626427
	flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {
		"player_count": 4, "seed": seed, "map_seed": seed, "region_count": 16,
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

	await _check_queue_bounds(screen, "before_save")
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
	await _check_queue_bounds(main.get_node("%V075GameScreen") as Control, "after_restore")
	await _check_empty_goods_navigation(main.get_node("%V075GameScreen") as Control, flow)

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
