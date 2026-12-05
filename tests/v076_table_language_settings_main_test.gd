extends "res://tests/v076_standard_cross_region_trade_a2_test.gd"

const MAIN := preload("res://scenes/main.tscn")
var _shown := {}

func _run() -> void:
	var appdata := OS.get_environment("APPDATA").replace("\\", "/").to_lower()
	var isolated := ProjectSettings.globalize_path("user://").replace("\\", "/").to_lower()
	if not appdata.begins_with("e:/spacesyndicatedata/profiles/table-language-qa-") or not isolated.begins_with(appdata + "/") or DisplayServer.get_name() == "headless":
		printerr("Table language test needs a disposable table-language QA profile and a real renderer")
		quit(1)
		return
	var main := MAIN.instantiate()
	root.add_child(main)
	current_scene = main
	var menu := main.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var flow := main.get_node("%V075RuntimeComposition")
	var screen := main.get_node("%V075GameScreen") as Control
	var received_intents: Array[String] = []
	flow.connect("receipt_ready", func(receipt: Dictionary) -> void:
		received_intents.append(str(receipt.get("intent_kind", ""))))
	var kernel := flow.get_node("V076DeterministicKernel")
	var owner := flow.get_node("V075RuntimeOwner")
	flow.set_process(false)
	await process_frame
	var started: Dictionary = flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {
		"player_count":4, "seed":900626427, "map_seed":900626427, "region_count":16,
		"geography_complexity":"STANDARD", "land_ocean_profile":"BALANCED"}))
	_expect(started.get("accepted") == true, "standard table opens under real Main")
	if _failures.is_empty():
		_advance_to_next_submission(flow, flow.get_node("V075RuntimeOwner"), flow.get_node("V076DeterministicKernel"), 2)
		menu.close_to_table()
		var coach := screen.get("_coach_marks") as Node
		var skip := coach.find_child("CoachSkipAll", true, false) as Button
		if is_instance_valid(skip) and coach.call("save_guide_position").get("guide_active"):
			skip.pressed.emit()
		screen.get("_planet_first_layout").call("set_candidate_enabled", false)
		var increase := screen.get("_increase_option") as OptionButton
		var decrease := screen.get("_decrease_option") as OptionButton
		increase.select(3)
		decrease.select(5)
		var colors := [increase.get_selected_metadata(), decrease.get_selected_metadata()]
		for code: String in ["en", "zh-Hans", "en"]:
			var baseline := received_intents.size()
			var world_before := [kernel.call("state_fingerprint"), owner.call("phase"),
				owner.get("_batch_number"), owner.call("local_player_id")]
			if not await _switch(menu, screen, code):
				break
			_expect([increase.get_selected_metadata(), decrease.get_selected_metadata()] == colors, "settings preserves both selected color identities")
			var switch_receipts := received_intents.slice(baseline)
			_expect(not switch_receipts.is_empty() and switch_receipts.all(func(kind: String) -> bool: return kind == "ui.pacing.set"),
				"only ordinary menu pause and resume receipts: " + str(switch_receipts))
			_expect(world_before == [kernel.call("state_fingerprint"), owner.call("phase"),
				owner.get("_batch_number"), owner.call("local_player_id")], "language change leaves world and round unchanged")
			_check_visible(screen, code)
	print("TABLE_LANGUAGE_MAIN|", JSON.stringify({"checks":_checks,"observed":_shown,"failures":_failures}))
	main.queue_free()
	await process_frame
	quit(0 if _failures.is_empty() else 1)

func _switch(menu: Node, screen: Control, code: String) -> bool:
	menu.open_root_menu()
	await process_frame
	var shell := screen.find_child("MenuModalOverlay", true, false) as Control
	var lobby := shell.find_child("MainMenuPlanetLobbyPanel", true, false) as Control if is_instance_valid(shell) else null
	var button := lobby.call("get_action_button", "settings") as Button if is_instance_valid(lobby) else null
	_expect(is_instance_valid(button) and button.is_visible_in_tree(), "Settings entry is visible")
	if not is_instance_valid(button):
		return false
	button.pressed.emit()
	await process_frame
	var settings := shell.find_child("CommercialSettingsSurface", true, false) as Control
	_expect(is_instance_valid(settings) and settings.is_visible_in_tree(), "Settings surface opened")
	if not is_instance_valid(settings):
		return false
	var language := settings.get_node("%Language") as OptionButton
	var apply := settings.get_node("%ApplySettingsButton") as Button
	var target := -1
	for i in range(language.item_count):
		if language.get_item_metadata(i) == code:
			target = i
			break
	_expect(target >= 0, "Settings contains " + code)
	if target < 0:
		return false
	language.select(target)
	language.item_selected.emit(target)
	apply.pressed.emit()
	for _frame in range(3):
		await process_frame
	var stored: Dictionary = menu.get_presentation_settings_snapshot()
	var cfg := ConfigFile.new()
	_expect(stored.get("language") == code and TranslationServer.get_locale() == ("en" if code == "en" else "zh_Hans"), "Settings apply updates production locale")
	_expect(cfg.load("user://presentation_language.cfg") == OK and cfg.get_value("presentation", "language", "") == code, "Settings persists applied locale to isolated profile")
	menu.close_to_table()
	await process_frame
	return true

func _check_visible(screen: Control, code: String) -> void:
	var rule := screen.get("_ruleset_label") as Label
	var status := screen.get("_combat_status") as Label
	var increase := screen.get("_increase_option") as OptionButton
	var decrease := screen.get("_decrease_option") as OptionButton
	var confirm := screen.get("_apply_stance_button") as Button
	var planet := screen.get_node("%PlanetFirstLayoutButton") as Button
	var row := {"rule":rule.text, "combat":status.text, "raise":increase.text, "lower":decrease.text,
		"confirm":confirm.text, "planet":planet.text}
	_shown[code] = row
	var english := code == "en"
	_expect(rule.text == ("Standard game" if english else "标准局"), "raw standard label matches Settings language")
	_expect(status.text.begins_with("Visible " if english else "公开怪兽 "), "raw combat counter matches Settings language")
	_expect(increase.text.begins_with("Raise " if english else "上调 ") and decrease.text.begins_with("Lower " if english else "下调 ")
		and confirm.text == ("Confirm" if english else "确认"), "existing supply labels follow the production settings")
	_expect(planet.text == ("Planet View" if english else "星球视图"), "existing planet toggle follows production settings")
