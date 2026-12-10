extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
var _checks := 0
var _failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var main := MAIN.instantiate()
	root.add_child(main)
	await _frames(10)
	var screen := main.get_node("V075GameScreen") as Control
	var flow := main.get_node("V075RuntimeComposition")
	var lifecycle := main.get_node("CommercialMenuLifecycleApplicationFlowController")
	var overlay := screen.get_node("OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay") as Control
	var rail := screen.find_child("V074VirtualizedTargetRail", true, false) as Control
	var search := rail.find_child("SearchInput", true, false) as LineEdit
	var lobby := overlay.find_child("MainMenuPlanetLobbyPanel", true, false)
	var new_run := lobby.call("get_action_button", "new_run") as Button if lobby != null else null
	_check(overlay.is_visible_in_tree() and not rail.visible and new_run != null, "formal startup menu and hidden target rail are present")
	if new_run == null:
		_finish()
		return
	new_run.grab_focus()
	_check(new_run.has_focus(), "root-menu button owns focus before Ctrl+F")
	await _ctrl_f()
	await _frames(2)
	_check(overlay.is_visible_in_tree() and not rail.visible, "Ctrl+F cannot reveal the target rail under the root menu")
	_check(new_run.has_focus(), "Ctrl+F leaves root-menu focus with its existing owner")

	# Component arrangement uses the formal Flow, not a natural-match claim.
	rail.call("set_collapsed", true)
	var intent := flow.call("issue_intent", "new_game.start", {
		"player_count": 3, "seed": 900626427, "map_seed": 900626427,
		"region_count": 8, "geography_complexity": "SIMPLE", "land_ocean_profile": "BALANCED",
	}) as Dictionary
	var receipt := flow.call("submit_intent", intent) as Dictionary
	_check(bool(receipt.get("accepted", false)), "formal Flow accepts the three-seat component fixture")
	if not bool(receipt.get("accepted", false)):
		_finish()
		return
	await _frames(12)
	_check(bool(lifecycle.call("close_to_table")), "component fixture exposes the running table")
	await _frames(3)
	var header := screen.find_child("CommercialMenuButton", true, false) as Button
	header.grab_focus()
	await _ctrl_f()
	await _frames(3)
	_check(rail.is_visible_in_tree() and not bool(rail.call("is_collapsed")), "Ctrl+F still opens the target rail on the unobstructed table")
	_check(search.has_focus(), "table Ctrl+F focuses the target search field")
	await _h()
	_check(search.has_focus() and search.text == "h", "plain H types in a focused search field")
	search.clear()
	var view := (screen.get("_planet_board") as SpaceSyndicatePlanetBoard).get_embedded_map_view() as SpaceSyndicatePlanetMapView
	var before_view := view.get_projection_debug_snapshot()
	var before: Dictionary = flow.call("local_snapshot")
	for query in ["04", "4", "Region 4", "区域04"]:
		rail.call("set_search_text", query)
		var entries: Array = rail.get("_filtered_entries")
		_check(entries.size() == 1 and entries[0].region_id == "region.003", "visible number selects only district 04 for " + query)
	_check(view.get_projection_debug_snapshot().focus_target_district == before_view.focus_target_district, "typing a number alone leaves the camera in place")
	search.text_submitted.emit(search.text)
	await _frames(2)
	var after_view := view.get_projection_debug_snapshot()
	var after: Dictionary = flow.call("local_snapshot")
	var inspected_close := screen.get_node("%RegionPopupClose") as Button
	_check(screen.get("_region_display_id") == "region.003" and view.selected_district == 3 and after_view.focus_target_district == 3, "opening the search result selects and focuses the same public globe district")
	_check(is_equal_approx(float(after_view.target_view_zoom), float(before_view.target_view_zoom)) and inspected_close.has_focus(), "inspection keeps the current zoom and popup keyboard focus")
	_check(before.queued_actions == after.queued_actions and before.personal_dbg.facts.hand == after.personal_dbg.facts.hand, "inspecting a result spends no card and queues no action")
	inspected_close.pressed.emit()
	await _frames(2)
	rail.call("set_search_text", "")

	rail.call("set_collapsed", true)
	await _frames(2)
	_check(not rail.visible, "the existing collapse action hides the rail")
	await _check_track_to_hand(screen)
	# Presentation-only arrangement: the Ctrl+F event itself remains real input.
	var region := screen.get_node("OverlayLayer/RegionPopup") as Control
	var region_close := region.find_child("RegionPopupClose", true, false) as Button
	region.visible = true
	region_close.grab_focus()
	_check(not rail.visible and region_close.has_focus(), "region case starts with hidden rail and region focus")
	await _ctrl_f()
	await _frames(2)
	_check(region.is_visible_in_tree() and not rail.visible, "Ctrl+F cannot reveal the rail under a region popup")
	_check(region_close.has_focus(), "region-popup focus stays with its visible control")
	region.visible = false
	rail.call("set_collapsed", true)
	await _frames(2)
	_check(not rail.visible, "loading case starts with the rail reset")
	var obscured_track := screen.find_child("TrackCard_01", true, false) as Control
	obscured_track.grab_focus()
	var loading := main.get_node("V075NewGameLoadingOverlay") as Control
	_check(bool(loading.call("begin_presentation_fixture", "target-shortcut-loading-probe")), "the explicit loading presentation fixture opens")
	await _frames(2)
	var focus_during_loading := root.gui_get_focus_owner()
	await _h()
	_check(root.gui_get_focus_owner() == focus_during_loading, "H preserves focus while the loading surface covers the table")
	await _ctrl_f()
	await _frames(2)
	_check(loading.is_visible_in_tree() and not rail.visible, "Ctrl+F cannot reveal the rail under the loading surface")
	_check(root.gui_get_focus_owner() == focus_during_loading, "loading keeps its existing keyboard focus owner")
	_check(bool(loading.call("end_presentation_fixture")), "the loading presentation fixture closes")
	await _frames(2)
	rail.call("set_collapsed", true)
	await _frames(2)
	_check(not rail.visible, "pause case starts with the rail reset")
	_check(bool(lifecycle.call("open_pause_menu")), "component fixture opens the real pause surface")
	await _frames(3)
	var continue_button := overlay.get("continue_button") as Button
	if continue_button != null:
		continue_button.grab_focus()
	_check(continue_button != null and continue_button.has_focus(), "pause control owns focus before Ctrl+F")
	await _ctrl_f()
	await _frames(2)
	_check(overlay.is_visible_in_tree() and not rail.visible, "Ctrl+F cannot reveal the rail under the pause menu")
	_check(continue_button != null and continue_button.has_focus(), "pause-menu focus remains with its visible control")

	lifecycle.call("close_to_table")
	rail.call("set_collapsed", true)
	await _frames(2)
	header.grab_focus()
	await _ctrl_f()
	await _frames(2)
	_check(rail.is_visible_in_tree() and search.has_focus(), "Ctrl+F works again after the pause surface closes")
	rail.call("set_collapsed", true)
	await _frames(2)
	_check(not rail.visible, "settlement case starts with the rail reset")
	# Explicit presentation fixture; no production settlement or winner injection.
	screen.call("present_final_settlement_fixture", {"settlement_id": "target-shortcut-modal-probe", "standings": []}, "target-shortcut-modal-probe")
	await _frames(3)
	var settlement := screen.get_node("OverlayLayer/SettlementOverlay") as Control
	var close := settlement.find_child("SettlementClose", true, false) as Button
	_check(settlement.is_visible_in_tree() and close != null, "the explicit settlement modal fixture is visible")
	if close != null:
		close.grab_focus()
	_check(close != null and close.has_focus(), "settlement close owns focus before Ctrl+F")
	await _ctrl_f()
	await _frames(2)
	_check(settlement.is_visible_in_tree() and not rail.visible, "Ctrl+F cannot reveal the rail under final settlement")
	_check(close != null and close.has_focus(), "settlement focus stays with its visible close control")
	screen.call("finish_final_settlement_fixture", "target-shortcut-modal-probe")
	settlement.visible = false
	rail.call("set_collapsed", true)
	await _frames(2)
	_check(not rail.visible, "questionnaire case starts with the rail reset")
	var questionnaire := screen.get_node("V073PlaytestQuestionnaire")
	_check(bool(questionnaire.call("present_after_final_settlement", "target-shortcut-questionnaire-probe")), "the explicit questionnaire fixture opens")
	await _frames(2)
	var questionnaire_focus := root.gui_get_focus_owner()
	_check(questionnaire_focus != null, "questionnaire has a focus owner before Ctrl+F")
	await _ctrl_f()
	await _frames(2)
	_check(bool(questionnaire.call("is_presented")) and not rail.visible, "Ctrl+F cannot reveal the rail under the questionnaire")
	_check(questionnaire_focus != null and root.gui_get_focus_owner() == questionnaire_focus, "questionnaire keeps its existing focus owner")
	_finish()

func _check_track_to_hand(screen: Control) -> void:
	var rail := screen.find_child("TrackRail", true, false) as Control
	var track := rail.get_node_or_null("TrackCard_01") as Control if rail != null else null
	var hand := screen.find_child("HandRail", true, false) as Control
	var first: V075InteractiveCardFace
	if hand != null:
		for child in hand.get_children():
			if child is V075InteractiveCardFace and child.is_visible_in_tree() and child.focus_mode == Control.FOCUS_ALL:
				first = child
				break
	_check(track != null and first != null, "table exposes a track card and a keyboard-accessible ordinary hand")
	if track == null or first == null:
		return
	var selected: String = screen.get("_selected_card_id")
	var activations: int = screen.get("_hand_card_activation_count")
	track.grab_focus()
	for modifier in [KEY_MASK_SHIFT, KEY_MASK_CTRL, KEY_MASK_ALT, KEY_MASK_META]:
		await _h(modifier)
		_check(track.has_focus(), "modified H leaves focus on the track (%s)" % modifier)
	await _h()
	var ring := first.get_node_or_null("CardFace/HandKeyboardFocusOutline") as Control
	_check(first.has_focus() and ring != null and ring.is_visible_in_tree(), "plain H focuses and outlines the first ordinary hand card")
	_check(screen.get("_selected_card_id") == selected and screen.get("_hand_card_activation_count") == activations, "track to hand navigation preserves card selection and activations")
	screen.call("_set_hand_category", "commodity")
	await _frames(2)
	track.grab_focus()
	await _h()
	_check(screen.get("_active_hand_category") == "commodity" and track.has_focus(), "H leaves commodity inventory and track focus intact")
	screen.call("_set_hand_category", "general")
	await _frames(2)


func _h(modifiers := 0) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.window_id = root.get_window_id()
		event.keycode = KEY_H
		event.physical_keycode = KEY_H
		event.unicode = 104 if pressed else 0
		event.shift_pressed = (modifiers & KEY_MASK_SHIFT) != 0
		event.ctrl_pressed = (modifiers & KEY_MASK_CTRL) != 0
		event.alt_pressed = (modifiers & KEY_MASK_ALT) != 0
		event.meta_pressed = (modifiers & KEY_MASK_META) != 0
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
	await process_frame

func _ctrl_f() -> void:
	var down := InputEventKey.new()
	down.keycode = KEY_F
	down.physical_keycode = KEY_F
	down.ctrl_pressed = true
	down.pressed = true
	Input.parse_input_event(down)
	await process_frame
	var up := InputEventKey.new()
	up.keycode = KEY_F
	up.physical_keycode = KEY_F
	up.ctrl_pressed = true
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame

func _frames(count: int) -> void:
	for _index in range(count):
		await process_frame

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _finish() -> void:
	print("SPACE_TARGET_SHORTCUT_FOCUS_PROBE|" + JSON.stringify({"status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks, "window": [root.size.x, root.size.y], "failures": _failures, "fixture_class": "PRESENTATION_FIXTURE", "natural_gameplay": false, "human_green": false}))
	quit(0 if _failures.is_empty() else 1)
