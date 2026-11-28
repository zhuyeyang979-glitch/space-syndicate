extends SceneTree

# Real authored Screen/chooser and native viewport input. One local presentation
# projection is supplied by the fixture; there is no bound Flow or authority.
const SCREEN_SCENE := "res://scenes/ui/v075/V075SampleGameScreen.tscn"
const VIEWER := "player.local"
const CARD_ID := "card.fixture.military.01"
const DEFINITION_ID := "military.submarine_fleet.energy.rank_1"
var _checks := 0
var _failures: Array[String] = []
var _screen: Control
var _english := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_english = OS.get_environment("V076_DECK_ZONE_LOCALE") == "en"
	TranslationServer.set_locale("en" if _english else "zh_Hans")
	root.size = Vector2i(1600, 960)
	root.content_scale_size = Vector2i(1600, 960)
	var packed := load(SCREEN_SCENE) as PackedScene
	_expect(packed != null, "actual authored Screen PackedScene loads")
	var cases: Array[Dictionary] = []
	if packed != null:
		for name: String in [
			"outside_down_inside_up",
			"inside_down_outside_up",
			"ordinary_same_button",
			"enter",
			"keypad_enter",
			"space",
			"pressed_then_rebuilt",
		]:
			cases.append(await _case(packed, name))
	var report := {
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"checks": _checks,
		"failures": _failures,
		"test_kind": "military_target_binding_component_lifetime",
		"native_viewport_input": true,
		"natural_gameplay": false,
		"visual_acceptance": false,
		"performance_acceptance": false,
		"cases": cases,
		"locale": TranslationServer.get_locale(),
	}
	print(JSON.stringify(report))
	print("MILITARY_CHOOSER_INPUT|status=%s" % report.status)
	quit(0 if _failures.is_empty() else 1)

func _case(packed: PackedScene, name: String) -> Dictionary:
	_screen = packed.instantiate() as Control
	root.add_child(_screen)
	await process_frame
	await process_frame
	TranslationServer.set_locale("en" if _english else "zh_Hans")
	var result := await _measure(name)
	_screen.queue_free()
	await process_frame
	await process_frame
	return result


func _measure(name: String) -> Dictionary:
	var result := {"name": name}
	var start := _screen.get_node_or_null("OverlayLayer/StartOverlay") as Control
	var popup := _screen.get_node_or_null("OverlayLayer/RegionPopup") as Control
	var body := _screen.find_child("RegionPopupBody", true, false) as RichTextLabel
	var confirm := _screen.find_child("CurrentActionConfirmButton", true, false) as Button
	var ready := start != null and popup != null and body != null and confirm != null
	_expect(ready, name + " native authored popup, body and fixed Confirm are present")
	if not ready:
		return result
	start.hide()
	var option := _military_option()
	var options: Array[Dictionary] = [option]
	if name == "ordinary_same_button":
		var first := _region_preview_option("01", "region.000", ["facility.private.a", "facility.private.b", "facility.private.c"])
		option = _region_preview_option("02", "region.002", ["facility.private.d"])
		options = [first, option]
	var payload := {"instance_id": CARD_ID, "definition_id": DEFINITION_ID, "card_type": "submarine_fleet",
		"primary_color": "energy", "primary_asset_cost": option.primary_asset_cost}
	# Provide only display state normally delivered to this Screen. Reuse its
	# production render, identity validator and all input handlers verbatim.
	_screen.set("_viewer_player_id", VIEWER)
	_screen.set("_v075_snapshot", {"phase": "submission", "viewer_id": VIEWER,
		"personal_dbg": {"facts": {"hand": [payload]}}})
	_screen.set("_combat_projection", {"viewer_player_id": VIEWER, "military_task_options": options})
	_screen.set("_snapshot", {"viewer_id": VIEWER, "map_player_projection": {"region_popup_by_id": {
		"region.000": {"region_id": "region.000", "display_name": "Region 01"},
		"region.002": {"region_id": "region.002", "display_name": "区域 09"},
		"region.003": {"region_id": "region.003", "display_name": "Nacre Bay"},
		"region.004": {"region_id": "region.004", "display_name": "slot.private"},
		"region.005": {"region_id": "region.006", "display_name": "Wrong shore"},
	}}})
	_screen.set("_selected_card_id", CARD_ID)
	_screen.set("_selected_card_definition_id", DEFINITION_ID)
	_screen.set("_selected_card_color", "energy")
	_screen.set("_current_action_mode", "military")
	var canonical := _screen.call("_current_military_option", option) as Dictionary
	_expect(canonical == option, name + " actual production identity validator recognizes the exact projected target")
	if canonical != option:
		return result
	_screen.call("_render_military_card_action_popup", payload)
	_screen.call("_update_current_action_panel")
	for _frame in range(5):
		await process_frame
	var choice := _region_choice(popup)
	var picker_ready := choice != null and choice.is_visible_in_tree() and not choice.disabled \
		and body.is_visible_in_tree() and popup.is_visible_in_tree() and confirm.disabled
	_expect(picker_ready, name + " original rendered Choose is visible and fixed Confirm starts disabled")
	if not picker_ready:
		return result
	if name == "ordinary_same_button":
		var menu := choice.get_parent().get_child(0) as OptionButton
		var title := _screen.get("_region_popup_title") as Label
		_expect(title.text == ("Choose a military target" if _english else "军队直接行动 · 选择目标"), "military picker heading matches the active language")
		_expect(choice.text == ("Select region" if _english else "选择地区") and confirm.text == ("Send order" if _english else "确认行动"), "target and dispatch buttons match the active language")
		_expect(body.get_parsed_text().contains("Attacks once on arrival" if _english else "仅执行一次攻击") and body.get_parsed_text().contains("Energy" if _english else "能源"), "briefing and asset color match the active language")
		_check_region_preview_choices(menu, options)
		menu.select(1)
	var before := _target_edge_state(popup)
	var intents: Array[Dictionary] = []
	var bound_events: Array[Dictionary] = []
	_screen.connect("application_intent_requested", func(intent: Dictionary) -> void: intents.append(intent.duplicate(true)))
	_screen.connect("playtest_presentation_event", func(event: String, data: Dictionary) -> void:
		if event == "target_bound":
			bound_events.append(data.duplicate(true))
	)
	var choice_point := choice.get_global_rect().get_center()
	var body_point := body.get_global_rect().get_center()
	var witness: Dictionary = {}
	match name:
		"outside_down_inside_up":
			witness = await _probe_target_mouse_edge(body_point, choice_point, choice, popup, false)
		"inside_down_outside_up":
			witness = await _probe_target_mouse_edge(choice_point, body_point, choice, popup, true)
		"ordinary_same_button":
			witness = await _probe_target_mouse_edge(choice_point, choice_point, choice, popup, true, true)
		"enter":
			witness = await _probe_target_key(choice, KEY_ENTER)
		"keypad_enter":
			witness = await _probe_target_key(choice, KEY_KP_ENTER)
		"space":
			witness = await _probe_target_key(choice, KEY_SPACE)
		"pressed_then_rebuilt":
			witness = await _probe_popup_rebuild(choice, popup, payload)
	result["before"] = before
	result["gesture"] = witness
	result["bound_events"] = bound_events
	result["intents"] = intents
	result["fixed_confirm_disabled"] = confirm.disabled
	_expect(bool(witness.get("path_proven", false)), name + " actual native input path observed")
	_expect(intents.is_empty(), name + " never dispatches gameplay without fixed Confirm")
	if name in ["ordinary_same_button", "enter", "keypad_enter", "space"]:
		var after := _target_edge_state(popup)
		var signals := witness.get("button_signals", {}) as Dictionary
		_expect(int(signals.get("pressed", 0)) == 1 and after["binding"] == option and not bool(after["popup_visible"]) and not confirm.disabled and bound_events.size() == 1,
			name + " binds exactly one target and enables fixed Confirm")
		if name == "ordinary_same_button":
			var details := _screen.get("_current_action_details") as Label
			var region := "Region 09" if _english else "区域 09"
			var expected := ("%s · Sites 1 · Max damage 5" if _english else "目标：%s｜敌方设施1座｜总伤害预算5") % region
			_expect(details.is_visible_in_tree() and details.text.get_slice("\n", 0) == expected and details.text.contains("Energy cost 2" if _english else "资产 2") and not details.text.contains("facility.private"),
				"fixed Confirm shows the selected region's count and total budget before dispatch")
			var status := _screen.get("_action_status") as Label
			for sample: Array in [
				["military_withdrawal_completed", "Unit withdrawn.", "军队已完成撤退。"],
				["maintenance_already_finished", "Upkeep complete. Waiting for the next phase.", "维护已完成，等待下一阶段。"],
			]:
				_screen.call("_show_toast", sample[0], true)
				_expect(status.tr(status.text) == str(sample[1] if _english else sample[2]), "status label localizes " + str(sample[0]))
	else:
		var signals := witness.get("button_signals", {}) as Dictionary
		_expect(int(signals.get("pressed", 0)) == 0 and _target_edge_state(popup) == before
			and confirm.disabled and bound_events.is_empty(),
			name + " keeps original picker open and target unbound")
	return result


func _region_preview_option(suffix: String, region: String, ids: Array) -> Dictionary:
	var option := _military_option()
	var envelope := {"contract_id": "v075.military.target_envelope.v1", "task_kind": "assault_region",
		"target_region_id": region, "locked_enemy_facility_ids": ids, "region_damage_budget": 5,
		"public_information_fingerprint": "c".repeat(64)}
	option.merge({"option_id": "option.fixture.military." + suffix, "target_region_id": region,
		"target_slot_id": "slot." + suffix, "primary_asset_cost": 2, "military_target_envelope": envelope,
		"target_binding": envelope.duplicate(true)}, true)
	return option


func _check_region_preview_choices(menu: OptionButton, options: Array[Dictionary]) -> void:
	var region := "Region 01" if _english else "区域 01"
	var plain := ("Region · %s · Cost 2" if _english else "地区 · %s · 成本 2") % region
	var second_region := "Region 09" if _english else "区域 09"
	var first_text := ("%s · Cost 2 · Sites 3 · Max damage 5" if _english else "%s｜成本2｜敌方设施3座｜总伤害预算5") % region
	var second_text := ("%s · Cost 2 · Sites 1 · Max damage 5" if _english else "%s｜成本2｜敌方设施1座｜总伤害预算5") % second_region
	_expect(menu.item_count == 2 and menu.get_item_text(0) == first_text and menu.get_item_text(1) == second_text,
		"each region menu option shows its own enemy facility count and shared damage budget")
	_expect(menu.get_item_metadata(0) == options[0] and menu.get_item_metadata(1) == options[1],
		"rendered region summaries retain both original opaque target bindings")
	var font := menu.get_theme_font("font")
	var font_size := menu.get_theme_font_size("font_size")
	var arrow := menu.get_theme_icon("arrow")
	var text_width := menu.size.x - menu.get_theme_stylebox("normal").get_minimum_size().x - arrow.get_width() - menu.get_theme_constant("h_separation")
	var fits := true
	for index in range(menu.item_count):
		if font.get_string_size(menu.get_item_text(index), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > text_width:
			fits = false
	_expect(fits, "the region summaries fit beside the arrow in the authored chooser")
	var unknown := "Public region" if _english else "公开区域"
	for entry: Array in [["region.003", "Nacre Bay"], ["region.004", unknown],
			["region.005", unknown], ["region.unpublished", unknown]]:
		var candidate := {"task_kind": "assault_region", "target_region_id": entry[0]}
		_expect(_screen.call("_military_target_name", candidate) == entry[1],
			"military public place-name matches the map or stays unnamed for " + str(entry[0]))
	var public_monster := {"task_kind": "assault_monster", "military_target_envelope": {"public_target_region_id": "region.000"}}
	var monster_text := ("Public monster · " if _english else "公开怪兽 · ") + region
	_expect(_screen.call("_military_target_name", public_monster) == monster_text,
		"public monster target uses its own published region label")
	var envelope: Dictionary = options[0].military_target_envelope
	for change: Dictionary in [{"region_damage_budget": null}, {"region_damage_budget": "5"},
			{"locked_enemy_facility_ids": []}, {"locked_enemy_facility_ids": ["facility.private.a", ""]},
			{"locked_enemy_facility_ids": ["facility.private.a", "facility.private.a"]},
			{"target_region_id": "region.different"}, {"public_information_fingerprint": ""}]:
		var option := options[0].merged({"military_target_envelope": envelope.merged(change, true)}, true)
		_expect(_screen.call("_military_option_target_label", option) == plain,
			"a partial or mismatched public region envelope never invents damage or a count: " + str(change.keys()[0]))
	var absent := options[0].merged({"military_target_envelope": null}, true)
	var anonymous := options[0].merged({"owner_player_id": ""}, true)
	_expect(_screen.call("_military_option_target_label", absent) == plain and _screen.call("_military_option_target_label", anonymous) == plain,
		"missing or anonymous region data does not reveal a damage preview")
	var monster := options[0].merged({"task_kind": "assault_monster", "military_target_envelope": {}}, true)
	_expect(_screen.call("_military_option_target_label", monster) == ("Monster · Public monster · Cost 2" if _english else "怪兽 · 公开怪兽 · 成本 2"),
		"single-target monster choices preserve their original public label")


func _region_choice(popup: Control) -> Button:
	for child in popup.find_children("*", "Button", true, false):
		var button := child as Button
		if not (button is OptionButton) and button.get_parent().get_meta("military_target_task", "") == "assault_region":
			return button
	return null


func _probe_target_key(choice: Button, key: Key) -> Dictionary:
	var observed := [0]
	choice.pressed.connect(func() -> void: observed[0] += 1)
	choice.grab_focus()
	await process_frame
	var focused := root.gui_get_focus_owner() == choice
	if focused:
		_target_key(key, true)
		await process_frame
		_target_key(key, false)
		await process_frame
	return {"key": key, "path_proven": focused and int(observed[0]) == 1,
		"button_signals": {"pressed": observed[0]}}


func _probe_popup_rebuild(choice: Button, popup: Control, payload: Dictionary) -> Dictionary:
	var point := choice.get_global_rect().get_center()
	var choice_id := choice.get_instance_id()
	var native_down := [0]
	choice.button_down.connect(func() -> void: native_down[0] += 1)
	_target_move(point, Vector2.ZERO, false)
	await process_frame
	var started := _target_choice_hit(root.gui_get_hovered_control(), choice)
	if not started:
		return {"path_proven": false}
	_target_button(point, true)
	await process_frame
	# Rebuild by the original renderer while the old native button is held.
	_screen.call("_render_military_card_action_popup", payload)
	await process_frame
	await process_frame
	var replacement := _region_choice(popup)
	var fresh: bool = replacement != null and replacement.is_visible_in_tree() and replacement.get_instance_id() != choice_id
	var new_id := 0
	var pressed := [0]
	var release_over_new := false
	if fresh:
		new_id = replacement.get_instance_id()
		replacement.pressed.connect(func() -> void: pressed[0] += 1)
		var new_point := replacement.get_global_rect().get_center()
		_target_move(new_point, new_point - point, true)
		await process_frame
		release_over_new = is_instance_valid(replacement) and replacement.get_global_rect().has_point(new_point)
		point = new_point
	_target_button(point, false)
	await process_frame
	await process_frame
	return {"path_proven": int(native_down[0]) == 1 and fresh and release_over_new,
		"old_button_id": choice_id, "replacement_id": new_id, "button_signals": {"pressed": pressed[0]}}


func _target_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = pressed
	root.push_input(event, true)


func _military_option() -> Dictionary:
	return {"option_id": "option.fixture.military.01", "owner_player_id": VIEWER,
		"card_instance_id": CARD_ID, "card_definition_id": DEFINITION_ID,
		"action_domain": "military", "task_kind": "assault_region",
		"target_region_id": "region.fixture.01", "target_slot_id": "slot.fixture.01",
		"candidate_fingerprint": "a".repeat(64), "enabled": true, "primary_asset_cost": 1,
		"card_action_binding": {"owner_player_id": VIEWER, "card_instance_id": CARD_ID,
			"card_definition_id": DEFINITION_ID, "authoritative_zone": "hand",
			"zone_revision": 1, "binding_fingerprint": "b".repeat(64)},
		"target_binding": {"target_region_id": "region.fixture.01"}}


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


func _probe_target_mouse_edge(down_at: Vector2, up_at: Vector2, choice: Button, popup: Control, down_on_choice: bool, up_on_choice := false) -> Dictionary:
	var counts := {"gui_down": 0, "gui_up": 0, "pressed": 0}
	var watch_gui := func(event: InputEvent) -> void:
		var mouse := event as InputEventMouseButton
		if mouse != null and mouse.button_index == MOUSE_BUTTON_LEFT:
			var key := "gui_down" if mouse.pressed else "gui_up"
			counts[key] = int(counts[key]) + 1
	var watch_press := func() -> void: counts["pressed"] = int(counts["pressed"]) + 1
	choice.gui_input.connect(watch_gui)
	choice.pressed.connect(watch_press)
	_target_move(down_at, Vector2.ZERO, false)
	await process_frame
	var initial_hit := root.gui_get_hovered_control()
	var down_path := str(initial_hit.get_path()) if initial_hit != null else ""
	var start_good := _target_choice_hit(initial_hit, choice) if down_on_choice else _target_neutral_hit(initial_hit, popup)
	var ending_good := false
	var release_path := ""
	if start_good:
		_target_button(down_at, true)
		await process_frame
		_target_move(up_at, up_at - down_at, true)
		await process_frame
		var last_hit := root.gui_get_hovered_control()
		release_path = str(last_hit.get_path()) if last_hit != null else ""
		# A held native button may retain GUI capture while mouse crosses the rect.
		var center_live: bool = is_instance_valid(choice) and choice.is_visible_in_tree()
		ending_good = center_live and (choice.get_global_rect().has_point(up_at) == (up_on_choice or not down_on_choice))
		_target_button(up_at, false)
		for _frame in range(3):
			await process_frame
	if is_instance_valid(choice):
		choice.gui_input.disconnect(watch_gui)
		choice.pressed.disconnect(watch_press)
	return {"down": [down_at.x, down_at.y], "up": [up_at.x, up_at.y], "down_hit": down_path,
		"held_hover_before_release": release_path, "button_signals": counts,
		"path_proven": start_good and ending_good and int(counts["gui_down"]) == (1 if down_on_choice else 0),
		"after": _target_edge_state(popup)}


func _target_edge_state(popup: Control) -> Dictionary:
	var pacing := _screen.get("_pacing_state") as Dictionary
	return {"popup_visible": popup != null and popup.is_visible_in_tree(),
		"selected_card_id": str(_screen.get("_selected_card_id")), "mode": str(_screen.get("_current_action_mode")),
		"binding": (_screen.get("_pending_confirm_binding") as Dictionary).duplicate(true),
		"phase": "authored_screen_only", "pace": int(pacing.get("effective_multiplier", -1))}


func _target_choice_hit(hovered: Control, choice: Control) -> bool:
	return hovered != null and (hovered == choice or choice.is_ancestor_of(hovered))


func _target_neutral_hit(hovered: Control, popup: Control) -> bool:
	if hovered == null or not popup.is_ancestor_of(hovered):
		return false
	var cursor: Node = hovered
	while cursor != popup:
		if cursor is BaseButton:
			return false
		cursor = cursor.get_parent()
	return true


func _target_move(point: Vector2, delta: Vector2, held: bool) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.relative = delta
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	root.push_input(event, true)


func _target_button(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	root.push_input(event, true)
