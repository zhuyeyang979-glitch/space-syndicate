extends "res://tests/v076_standard_cross_region_trade_a2_test.gd"

const MainScene := preload("res://scenes/main.tscn")
const GoodsDetail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")
const DREAM := "commodity.dream_fragrance.rank_1"

func _run() -> void:
	var data_root := OS.get_environment("APPDATA").replace("\\", "/").to_lower()
	var profile := ProjectSettings.globalize_path("user://").replace("\\", "/").to_lower()
	var locale := OS.get_environment("SS_GOODS_INSPECT_LOCALE")
	if DisplayServer.get_name() == "headless" or locale not in ["en", "zh_Hans"] or not data_root.begins_with("e:/spacesyndicatedata/profiles/owned-goods-inspect-qa-") or not profile.begins_with(data_root + "/"):
		printerr("Requires an isolated owned goods QA profile with language and real renderer")
		quit(1)
		return
	var table := MainScene.instantiate()
	root.add_child(table)
	current_scene = table
	var flow := table.get_node("%V075RuntimeComposition")
	var owner := flow.get_node("V075RuntimeOwner")
	var kernel := flow.get_node("V076DeterministicKernel")
	var screen := table.get_node("%V075GameScreen")
	var menu := table.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var audit := {"locale": locale}
	flow.set_process(false)
	await process_frame
	TranslationServer.set_locale(locale)
	var started: Dictionary = flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {
		"player_count":4, "seed":900626427, "map_seed":900626427, "region_count":16,
		"geography_complexity":"STANDARD", "land_ocean_profile":"BALANCED"}))
	_expect(started.get("accepted") == true, "normal Main accepts a standard match")
	if _failures.is_empty():
		var actor := str(owner.call("local_player_id"))
		var bought := _claim_track_def(flow, owner.call("player_snapshot", actor), DREAM)
		_expect(bought.get("accepted") == true, "standard supply acquires real Dream Fragrance")
		if bought.get("accepted") == true:
			_advance_to_next_submission(flow, owner, kernel, 2)
			var own: Dictionary = owner.call("player_snapshot", actor)
			var goods: Array = own.get("personal_dbg", {}).get("facts", {}).get("commodity_inventory", [])
			var wanted := ""
			for row: Dictionary in goods:
				if row.get("card_definition_id") == DREAM:
					wanted = str(row.get("instance_id", ""))
					break
			_expect(not wanted.is_empty(), "real authoritative inventory contains the claimed card")
			if not wanted.is_empty():
				menu.close_to_table()
				# Focused testing goes through the rendered Table, with the normal
				# tutorial skipped explicitly as a fixture setup step only.
				screen.get("_planet_first_layout").call("set_candidate_enabled", false)
				var guide := screen.get("_coach_marks") as Node
				var skip := guide.find_child("CoachSkipAll", true, false) as Button
				# Initiate the authored Skip All handler for this fixture setup,
				# without altering whether the screen's input fence is active.
				if is_instance_valid(skip) and guide.call("save_guide_position").get("guide_active"):
					skip.pressed.emit()
				for frame in range(6):
					await process_frame
				await _inspect(screen, flow, wanted, locale, audit)
	print("OWNED_GOODS_MAIN|", JSON.stringify({"audit":audit,"checks":_checks,"failures":_failures}))
	table.queue_free()
	await process_frame
	quit(0 if _failures.is_empty() else 1)

func _inspect(screen: Control, flow: Node, wanted: String, locale: String, audit: Dictionary) -> void:
	var tab := screen.get("_commodity_hand_tab_button") as Button
	_expect(is_instance_valid(tab) and tab.is_visible_in_tree() and not tab.disabled, "normal Goods tab is present")
	if not _failures.is_empty():
		return
	tab.grab_focus()
	await _key(KEY_ENTER)
	var rail := screen.get("_hand_rail") as Control
	var card: V075InteractiveCardFace
	for child in rail.get_children():
		var face := child as V075InteractiveCardFace
		if face != null and face.payload().get("instance_id") == wanted:
			card = face
			break
	var coach := screen.get("_coach_marks") as Node
	audit["card_focus_gate"] = {"category":str(screen.get("_active_hand_category")), "coach":screen.get("_coach_pacing_gate_active"),
		"guide":coach.call("save_guide_position"), "publication":screen.get("_v076_publication_controls_pending"),
		"visible":is_instance_valid(card) and card.is_visible_in_tree(), "focus_mode":card.focus_mode if is_instance_valid(card) else -1,
		"rail_count":rail.get_child_count(), "resolution":str(root.size)}
	_expect(is_instance_valid(card) and card.is_visible_in_tree() and card.focus_mode == Control.FOCUS_ALL,
		"exact owned cargo is a focusable rendered card")
	if not _failures.is_empty():
		return
	var receipts: Array[Dictionary] = []
	flow.connect("receipt_ready", func(receipt: Dictionary) -> void: receipts.append(receipt))
	var identity := card.get_instance_id()
	var before: Array = [screen.get("_selected_commodity_item").duplicate(true), screen.get("_pending_confirm_binding").duplicate(true),
		screen.get("_current_action_mode"), screen.get("_current_action_source_surface")]
	card.grab_focus()
	await _key(KEY_ENTER)
	await _key(KEY_SPACE)
	await _key(KEY_F10, true)
	var panel := GoodsDetail.active_for(card)
	_expect(is_instance_valid(panel) and panel.is_visible_in_tree() and int(panel.get("_source_instance_id")) == identity,
		"Shift+F10 opens the exact original copy")
	if is_instance_valid(panel):
		var body := panel.find_child("ReadableCardDetailBody", true, false) as Label
		audit["title"] = str(card.presentation_data().get("name", ""))
		_expect(audit.title == ("Dream Fragrance" if locale == "en" else "梦境香氛") and is_instance_valid(body) and body.text.contains(audit.title), "real catalog identity is rendered in expected locale")
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		_expect(frame != null and not frame.is_empty() and frame.save_png("user://owned-goods-keyboard.png") == OK, "rendered authorized detail captured")
		await _key(KEY_ESCAPE)
	_expect(card.has_focus() and card.get_instance_id() == identity and GoodsDetail.active_for(card) == null, "Escape returned focus to same owned card")
	var after: Array = [screen.get("_selected_commodity_item"), screen.get("_pending_confirm_binding"),
		screen.get("_current_action_mode"), screen.get("_current_action_source_surface")]
	_expect(before == after and receipts.is_empty(), "reading did not activate, target, queue, buy or submit")

func _key(code: Key, shift := false) -> void:
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.window_id = root.get_window_id()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = pressed
		key.shift_pressed = shift
		root.push_input(key, true)
		await process_frame
