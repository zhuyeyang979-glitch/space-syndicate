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


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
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
	print(JSON.stringify({
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"checks": _checks,
		"failures": _failures,
		"test_kind": "military_target_binding_component_lifetime",
		"native_viewport_input": true,
		"natural_gameplay": false,
		"visual_acceptance": false,
		"performance_acceptance": false,
		"cases": cases,
	}))
	quit(0 if _failures.is_empty() else 1)

func _case(packed: PackedScene, name: String) -> Dictionary:
	_screen = packed.instantiate() as Control
	root.add_child(_screen)
	await process_frame
	await process_frame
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
	var payload := {"instance_id": CARD_ID, "definition_id": DEFINITION_ID, "card_type": "submarine_fleet",
		"primary_color": "energy", "primary_asset_cost": 1}
	# Provide only display state normally delivered to this Screen. Reuse its
	# production render, identity validator and all input handlers verbatim.
	_screen.set("_viewer_player_id", VIEWER)
	_screen.set("_v075_snapshot", {"phase": "submission", "viewer_id": VIEWER,
		"personal_dbg": {"facts": {"hand": [payload]}}})
	_screen.set("_combat_projection", {"viewer_player_id": VIEWER, "military_task_options": [option]})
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
	else:
		var signals := witness.get("button_signals", {}) as Dictionary
		_expect(int(signals.get("pressed", 0)) == 0 and _target_edge_state(popup) == before
			and confirm.disabled and bound_events.is_empty(),
			name + " keeps original picker open and target unbound")
	return result


func _region_choice(popup: Control) -> Button:
	for child in popup.find_children("*", "Button", true, false):
		var button := child as Button
		if button.text == "选择地区":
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
