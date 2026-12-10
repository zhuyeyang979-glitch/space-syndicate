extends SceneTree

const CardScene := preload("res://scenes/ui/v075/V075InteractiveCardFace.tscn")
const IntentBuilder := preload("res://scripts/v075_runtime/v075_application_flow.gd")
const SurfaceScene := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const Detail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")
const CountingCardFace := preload("res://tests/support/v075_counting_card_face.gd")

var _failures: Array[String] = []
var _assertions := 0
var _finished_receipts: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# This is an isolated presentation behavior test, not natural gameplay proof.
	var card := _make_card()
	var payload := {"instance_id": "test.card.1", "authority_zone": "general_hand", "resolving": false}
	var data := {"name": "Anonymous", "type": "monster", "rank": "1", "cost": "2", "effect": "Hidden identity", "tooltip": "Anonymous tooltip", "disabled": false}
	card.call("configure", payload, data, true)
	card.call("configure", payload.duplicate(true), data.duplicate(true), true)
	root.add_child(card)
	await process_frame
	var face := card.get_node("CardFace") as Control
	_check(_data_count(face) == 1, "pre-ready inputs still apply once through the existing ready path")
	var initial_face_data := face.call("get_card_data") as Dictionary
	var interaction_before := int(face.get("interaction_apply_count"))
	card.call("configure", payload.duplicate(true), data.duplicate(true), true)
	_check(_data_count(face) == 1, "identical ready inputs reuse existing face data")
	_check(int(face.get("interaction_apply_count")) == interaction_before + 1, "identical inputs still refresh interaction state")
	_check(face.call("get_card_data") == initial_face_data, "reused face keeps its visible data")
	_check(card.tooltip_text == "Anonymous tooltip" and face.tooltip_text == card.tooltip_text, "tooltip synchronization remains intact")

	card.call("_on_mouse_entered")
	var hover_tween := card.get("_motion_tween") as Tween
	_check(hover_tween != null and hover_tween.is_valid(), "real hover path starts its existing Tween")
	card.call("configure", payload, data, true)
	_check(hover_tween != null and not hover_tween.is_valid(), "identical configure retains original hover-Tween interruption behavior")
	_check(bool((card.call("debug_snapshot") as Dictionary).get("hovered", false)), "hover flag remains set after reconfiguration")
	_check(_data_count(face) == 1, "hover refresh does not rebuild identical face data")

	var changed_payload := payload.duplicate(true)
	changed_payload["resolving"] = true
	card.call("configure", changed_payload, data, true)
	_check(_data_count(face) == 2, "payload-only change still applies the face contract")
	_check(bool((face.get_meta("card_interaction_state") as Dictionary).get("resolving", false)), "payload-only resolving change updates interaction")
	var revealed_data := data.duplicate(true)
	revealed_data["name"] = "Revealed monster"
	revealed_data["effect"] = "Public attack"
	revealed_data["tooltip"] = "Revealed tooltip"
	card.call("configure", changed_payload, revealed_data, true)
	_check(_data_count(face) == 3, "anonymous-to-revealed presentation change applies immediately")
	_check(str((face.call("get_card_data") as Dictionary).get("name", "")) == "Revealed monster", "real face contains the revealed identity")
	card.call("configure", changed_payload, revealed_data, false)
	_check(_data_count(face) == 4, "draggable-only input change still applies")
	_check(not bool((card.call("debug_snapshot") as Dictionary).get("draggable", true)), "draggable flag changes through the original assignment")

	card.connect("selection_presentation_finished", _on_selection_finished)
	card.call("set_selected", true)
	_check(bool(card.call("play_authorized_selection_presentation", "test.selection.receipt.1", true)), "real selection presentation accepts its receipt")
	card.call("configure", changed_payload, revealed_data, false)
	_check(_finished_receipts.is_empty(), "identical configure does not prematurely finish selection")
	_check(str(card.get("_active_selection_receipt_id")) == "test.selection.receipt.1", "active selection receipt survives identical configure")
	await create_timer(0.20).timeout
	_check(_finished_receipts.size() == 1, "selection finishes exactly once")
	if not _finished_receipts.is_empty():
		_check(str(_finished_receipts[0].get("terminal_status", "")) == "SETTLED", "selection uses its normal settled completion")
	card.call("configure", changed_payload, revealed_data, false)
	await process_frame
	_check(_finished_receipts.size() == 1, "later identical configure cannot duplicate receipt completion")
	_check(bool((card.call("debug_snapshot") as Dictionary).get("selected", false)), "selection state remains selected")
	_check(_data_count(face) == 4, "selection lifecycle refreshes keep identical face data")

	var empty_card := _make_card()
	root.add_child(empty_card)
	await process_frame
	var empty_face := empty_card.get_node("CardFace") as Control
	_check(_data_count(empty_face) == 0, "unconfigured empty ready card retains the existing ready behavior")
	empty_card.call("configure", {}, {}, false)
	_check(_data_count(empty_face) == 1, "first ready configure applies even empty inputs")
	empty_card.call("configure", {}, {}, false)
	_check(_data_count(empty_face) == 1, "subsequent empty identical inputs reuse face data")
	card.queue_free()
	empty_card.queue_free()
	await process_frame
	await _check_image_first_hover()
	await _check_blocked_hand_inspection()
	await _check_owned_goods_inspection()
	await _check_withdraw_return()
	print(JSON.stringify({"schema": "V075InteractiveCardFaceInputReuseTestV1", "status": "PASS" if _failures.is_empty() else "FAIL", "natural_gameplay": false, "assertions": _assertions, "failures": _failures}))
	quit(0 if _failures.is_empty() else 1)


func _check_image_first_hover() -> void:
	var card := CardScene.instantiate() as V075InteractiveCardFace
	card.position = Vector2(36, 400)
	root.add_child(card)
	var payload := {"instance_id": "hand.preview", "authority_zone": "general_hand", "projection_role": "private_hand_card"}
	var data := {"name": "Factory", "cost": "3 industry", "use_case": "Build industry", "target": "Region", "full_effect": "Full-only consequence", "secret_payload": "Private inventory", "presentation": "dock_mini", "tooltip": "Factory detail"}
	card.configure(payload, data, true)
	var face := card.get_node("CardFace") as SpaceSyndicateCardFace
	face.set_image_first_mode(true)
	face.mouse_entered.emit()
	var panel := card.get("_hover_inspector_panel") as Control
	_check(is_instance_valid(panel) and panel.is_visible_in_tree(), "image-first hover opens the card preview")
	_check(card.get_tooltip(Vector2.ZERO).is_empty() and face.get_tooltip(Vector2.ZERO).is_empty(), "the hit surface and its parent defer to the visible preview")
	var preview := Detail.hand_preview_text(data)
	_check(preview.contains("3 industry") and preview.contains("Build industry") and preview.contains("Region"), "Hand preview preserves the real cost, immediate purpose and target")
	_check(not preview.contains("Full-only") and not preview.contains("Private inventory") and Detail.authorized_text(data).contains("Full-only consequence"), "Long effects remain available in the full detail and private fields stay out")
	var labels := panel.find_children("*", "Label", true, false)
	var expected_hint := TranslationServer.translate("右键或 Shift+F10 查看卡牌详情", &"player_table")
	if TranslationServer.get_locale().begins_with("en"):
		_check(expected_hint == "Right-click or press Shift+F10 for card details", "English card help resolves in the player table translation catalog")
	_check(labels.size() == 2 and labels[0].text == preview and labels[1].text == expected_hint, "Rendered hand preview pairs its concise content with the full-detail shortcut")
	var blocked := Detail.hand_preview_text(data.merged({"disabled_reason": "Waiting for turn"}, true))
	_check(blocked.contains("Waiting for turn") and not blocked.contains("Build industry"), "A blocked card prioritizes its actual disabled reason")
	var back := data.merged({"type": TranslationServer.translate("牌背")}, true)
	_check(Detail.hand_preview_text(back) == Detail.authorized_text(back) and not Detail.hand_preview_text(back).contains("Factory"), "Localized face-down cards never disclose the injected card name or cost")
	face.mouse_exited.emit()
	_check(face.get_tooltip(Vector2.ZERO) == "Factory detail" and card.tooltip_text == "Factory detail", "authored tooltip stays available without the preview")
	card.queue_free()
	await process_frame


func _check_blocked_hand_inspection() -> void:
	root.size = Vector2i(1600, 960)
	var screen := SurfaceScene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	(screen.get("_start_overlay") as Control).hide()
	var rail := screen.get("_hand_rail") as Control
	var track := V074TrackCardButton.new()
	(screen.get("_track_rail") as Control).add_child(track)
	var card := CardScene.instantiate() as V075InteractiveCardFace
	var playable := CardScene.instantiate() as V075InteractiveCardFace
	rail.add_child(card)
	rail.add_child(playable)
	var payload := {"instance_id": "hand.blocked", "authority_zone": "general_hand", "projection_role": "private_hand_card"}
	var reason := "队列预算不足。可先撤回占用同色资产的行动，再打出这张手牌。"
	var data := {"name": "仓储设施", "presentation": "dock_mini", "type": "设施", "disabled": true, "disabled_reason": reason}
	var available := data.merged({"disabled": false, "disabled_reason": ""}, true)
	card.configure(payload, data, true)
	var hit_face := card.get_node("CardFace") as SpaceSyndicateCardFace
	hit_face.set_image_first_mode(true)
	playable.configure(payload.merged({"instance_id": "hand.playable"}, true), available, true)
	var activations: Array[String] = []
	card.activated.connect(func(item: Dictionary) -> void: activations.append(str(item.instance_id)))
	await process_frame
	await process_frame

	_check(card.focus_mode == Control.FOCUS_ALL, "the owned blocked hand card is available to keyboard inspection")
	track.grab_focus()
	await _tap_key(KEY_H)
	_check(playable.has_focus(), "H keeps the first playable card as its destination in a mixed hand")
	await _tap_key(KEY_TAB, true)
	_check(card.has_focus(), "reverse Tab reaches the adjacent blocked card")
	playable.hide()
	track.grab_focus()
	await _tap_key(KEY_H)
	_check(card.has_focus(), "H reaches the first inspectable card when none can be played")

	if card.has_focus():
		await _tap_key(KEY_ENTER)
		await _tap_key(KEY_SPACE)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	card.call("_gui_input", click)
	card.call("_on_face_gui_input", click)
	_check(activations.is_empty() and not card.debug_snapshot().drag_candidate, "blocked activation and left press do not play a card or arm dragging")
	var center := card.get_global_rect().get_center()
	var manual: Dictionary = screen.call("_hand_payload_at_position", center)
	_check(card.call("_get_drag_data", Vector2.ZERO) == null and manual.is_empty(), "both native and manual drag sources reject the blocked card")
	hit_face.mouse_entered.emit()
	_check(is_instance_valid(card.get("_hover_inspector_panel")), "the hovered blocked card has a transient preview before inspection")
	if card.has_focus():
		await _tap_key(KEY_F10, true)
	var panel := Detail.active_for(card)
	var body := panel.find_child("ReadableCardDetailBody", true, false) as Label if panel != null else null
	var scroll := panel.find_child("ReadableCardDetailScroll", true, false) as Control if panel != null else null
	_check(panel != null and panel.is_visible_in_tree() and panel.get("_source_instance_id") == card.get_instance_id() and body != null and body.text.contains(TranslationServer.translate(reason)) and scroll != null and scroll.has_focus(),
		"Shift+F10 opens the real detail for the blocked card with its current restriction")
	_check(not is_instance_valid(card.get("_hover_inspector_panel")) and hit_face.get_tooltip(Vector2.ZERO).is_empty(), "pinned details replace transient and native tooltips")
	if panel != null:
		await _tap_key(KEY_ESCAPE)
	_check(card.has_focus() and Detail.active_for(card) == null and activations.is_empty(), "Escape closes read-only detail and returns focus to the same blocked card")

	var popup := screen.get("_region_popup") as Control
	popup.show()
	_check(card.focus_mode == Control.FOCUS_NONE and not card.has_focus(), "table overlays exclude the blocked hand card from keyboard focus")
	popup.hide()
	card.configure(payload, available, true)
	card.grab_focus()
	await _tap_key(KEY_ENTER)
	manual = screen.call("_hand_payload_at_position", center)
	_check(activations == ["hand.blocked"] and manual == payload, "restoring playability restores one keyboard activation and the original drag payload")
	card.configure(payload.merged({"projection_role": "public_card"}, true), data, true)
	_check(card.focus_mode == Control.FOCUS_NONE and not card.has_focus(), "a non-private projection cannot acquire the hand inspection shortcut")
	screen.queue_free()
	await process_frame



func _check_owned_goods_inspection() -> void:
	for layout: String in ["compact", "tall"]:
		root.size = Vector2i(1280, 800) if layout == "compact" else Vector2i(1600, 960)
		root.content_scale_size = root.size
		var screen := SurfaceScene.instantiate() as Control
		root.add_child(screen)
		await process_frame
		(screen.get("_start_overlay") as Control).hide()
		var first := {"instance_id": "good.first", "family_id": "commodity.dream_fragrance", "level": 1,
			"commodity_id": "commodity.dream_fragrance.rank_1", "card_definition_id": "commodity.dream_fragrance.rank_1",
			"primary_color": "life", "authority_zone": "commodity_inventory", "projection_role": "commodity_hand"}
		var second := first.merged({"instance_id": "good.second"}, true)
		var view := {"match_id": "match.goods", "viewer_id": "player.local", "batch_number": 1, "phase": "submission",
			"standard_goods_placements": [], "personal_dbg": {"facts": {"commodity_inventory": [first, second]}}}
		screen.set("_viewer_player_id", "player.local")
		screen.set("_snapshot", view)
		screen.set("_v075_snapshot", view)
		screen.call("_set_hand_category", "commodity" if layout == "compact" else "general")
		screen.call("_refresh_hand")
		await process_frame
		await process_frame
		var rail := screen.get("_hand_rail" if layout == "compact" else "_commodity_hand_preview_rail") as Control
		var cards: Array[V075InteractiveCardFace] = []
		for child in rail.get_children():
			var face := child as V075InteractiveCardFace
			if face != null and face.is_visible_in_tree() and face.payload().get("authority_zone") == "commodity_hand":
				cards.append(face)
		_check(cards.size() == 2, "%s shows both distinct owned copies on the authored rail" % layout)
		if cards.size() != 2:
			screen.queue_free()
			await process_frame
			continue
		var a := cards[0]
		var b := cards[1]
		var emitted: Array[Dictionary] = []
		screen.connect("application_intent_requested", func(intent: Dictionary) -> void: emitted.append(intent))
		var before := _goods_selection_state(screen)
		a.grab_focus()
		await _tap_key(KEY_TAB)
		_check(b.has_focus() and a.focus_mode == Control.FOCUS_ALL, "%s Tab reaches the adjacent owned copy" % layout)
		await _tap_key(KEY_ENTER)
		await _tap_key(KEY_SPACE)
		_check(before == _goods_selection_state(screen) and emitted.is_empty(), "%s Enter and Space are not commodity activation" % layout)
		await _tap_key(KEY_F10, true)
		var panel := Detail.active_for(b)
		_check(is_instance_valid(panel) and int(panel.get("_source_instance_id")) == b.get_instance_id(),
			"%s Shift+F10 opens the focused copy, not its identical neighbor" % layout)
		if is_instance_valid(panel):
			screen.call("_refresh_hand")
			await process_frame
			_check(Detail.active_for(b) == panel and is_instance_valid(b) and b.payload().get("instance_id") == "good.second",
				"%s retained projection leaves the focused copy and detail intact" % layout)
			await _tap_key(KEY_ESCAPE)
		_check(b.has_focus() and Detail.active_for(b) == null and before == _goods_selection_state(screen) and emitted.is_empty(),
			"%s Escape restores the same copy without changing intent or selection" % layout)
		var right := InputEventMouseButton.new()
		right.button_index = MOUSE_BUTTON_RIGHT
		right.pressed = true
		a.call("_gui_input", right)
		var pointer_detail := Detail.active_for(a)
		_check(is_instance_valid(pointer_detail) and int(pointer_detail.get("_source_instance_id")) == a.get_instance_id(),
			"%s right click retains its original detail behavior" % layout)
		b.grab_focus()
		await _tap_key(KEY_F10, true)
		panel = Detail.active_for(b)
		_check(is_instance_valid(panel) and int(panel.get("_source_instance_id")) == b.get_instance_id(),
			"%s another copy's open detail does not swallow Shift+F10" % layout)
		var popup := screen.get("_region_popup") as Control
		popup.show()
		await process_frame
		_check(Detail.active_for(b) == null and b.focus_mode == Control.FOCUS_NONE and not b.has_focus(),
			"%s region modal closes retained commodity detail and blocks focus" % layout)
		popup.hide()
		await process_frame
		var left := InputEventMouseButton.new()
		left.button_index = MOUSE_BUTTON_LEFT
		left.pressed = true
		a.call("_gui_input", left)
		_check((screen.get("_selected_commodity_item") as Dictionary).get("instance_id") == "good.first" and emitted.is_empty(),
			"%s original mouse left activation still selects the exact copy without submitting" % layout)
		screen.queue_free()
		await process_frame


func _goods_selection_state(screen: Control) -> Array:
	return [screen.get("_selected_commodity_item").duplicate(true), screen.get("_pending_confirm_binding").duplicate(true),
		screen.get("_current_action_mode"), screen.get("_current_action_source_surface")]

func _check_withdraw_return() -> void:
	var screen := SurfaceScene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	(screen.get("_start_overlay") as Control).hide()
	var flow := IntentBuilder.new()
	screen.set("_flow", flow)
	var returned := {"instance_id": "hand.returned", "definition_id": "facility.market.life.rank_1",
		"card_type": "market", "primary_color": "life", "primary_asset_cost": 1}
	var other := returned.merged({"instance_id": "hand.other"}, true)
	var action := {"action_id": "queue.returned", "actor_id": "player.local", "authority_zone": "committed_escrow",
		"card_instance_id": returned.instance_id, "card_definition_id": returned.definition_id}
	var snapshot := {"match_id": "match.return", "batch_number": 1, "viewer_id": "player.local",
		"phase": "submission", "submission_locked": false, "queued_actions": [action],
		"personal_dbg": {"facts": {"hand": [other], "committed_escrow": [returned]}}}
	var empty_queue := snapshot.merged({"queued_actions": [],
		"personal_dbg": {"facts": {"hand": [other, returned], "committed_escrow": []}}}, true)
	var rail := screen.get("_queue_rail") as Control
	var stable := screen.get("_general_hand_tab_button") as Button
	for state: String in ["receipt_first", "projection_first", "pointer", "rejected", "late", "moved", "no_return", "buffered"]:
		_show_withdraw_projection(screen, snapshot)
		await process_frame
		var remove := rail.get_child(0).get_child(3) as Button
		var requests: Array[Dictionary] = []
		var receive := func(intent: Dictionary) -> void:
			requests.append(intent)
			var receipt := {"intent_kind": "queue.remove", "intent_id": intent.intent_id,
				"accepted": true, "reason_code": "queued_action_removed"}
			if state == "buffered":
				screen.call("apply_receipt", {"schema": "V076BufferedApplicationInputV1", "intent_kind": "queue.remove",
					"intent_id": intent.intent_id, "authority_committed": false, "buffered": true, "pending": true})
				return
			if state == "projection_first":
				_show_withdraw_projection(screen, empty_queue)
			if state == "rejected":
				receipt.accepted = false
			if state == "late":
				receipt.intent_id = "earlier.withdrawal"
			screen.call("apply_receipt", receipt)
			if state not in ["projection_first", "no_return"]:
				_show_withdraw_projection(screen, empty_queue)
			if state == "moved":
				stable.grab_focus()
		screen.connect("application_intent_requested", receive)
		remove.grab_focus()
		if state == "pointer":
			var point := remove.get_global_rect().get_center()
			var motion := InputEventMouseMotion.new()
			motion.position = point
			root.push_input(motion, true)
			for pressed: bool in [true, false]:
				var mouse := InputEventMouseButton.new()
				mouse.position = point
				mouse.button_index = MOUSE_BUTTON_LEFT
				mouse.pressed = pressed
				root.push_input(mouse, true)
				await process_frame
		else:
			await _tap_key(KEY_SPACE if state == "projection_first" else KEY_ENTER)
		await process_frame
		var same_remove_rebuilt := true
		if state == "buffered" and requests.size() == 1:
			var previous_id := remove.get_instance_id()
			_show_withdraw_projection(screen, snapshot)
			var rebuilt := rail.get_child(0).get_child(3) as Button
			same_remove_rebuilt = rebuilt.get_instance_id() != previous_id and rebuilt.has_focus(true) \
					and rebuilt.get_parent().get_meta(&"queue_action_id") == action.action_id
			await process_frame
			screen.call("apply_receipt", {"intent_kind": "queue.remove", "intent_id": requests[0].intent_id,
				"accepted": true, "reason_code": "queued_action_removed"})
			_show_withdraw_projection(screen, empty_queue)
		if state == "no_return":
			# An unrelated later projection cannot revive an already drained request.
			_show_withdraw_projection(screen, empty_queue)
		await process_frame
		var original := screen.call("_hand_card_control_by_id", returned.instance_id) as Control
		var exact_request: bool = requests.size() == 1 and requests[0].intent_kind == "queue.remove" and requests[0].parameters == {"action_id": action.action_id}
		var focus := root.gui_get_focus_owner()
		var expected: Control = original if state in ["receipt_first", "projection_first", "buffered"] else null
		if state == "moved":
			expected = stable
		_check(exact_request and original != null and focus == expected and same_remove_rebuilt, "withdraw return focus respects " + state)
		screen.disconnect("application_intent_requested", receive)
	screen.set("_flow", null)
	flow.free()
	screen.queue_free()
	await process_frame


func _show_withdraw_projection(screen: Control, view: Dictionary) -> void:
	# The fixture supplies the private projection; controls and intent generation are live.
	screen.set("_snapshot", view)
	screen.set("_v075_snapshot", view)
	screen.call("_refresh_hand")
	screen.call("_refresh_queue")


func _tap_key(code: Key, shift := false) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.window_id = root.get_window_id()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		event.shift_pressed = shift
		root.push_input(event, true)
		await process_frame


func _make_card() -> Control:
	var card := CardScene.instantiate() as Control
	(card.get_node("CardFace") as Control).set_script(CountingCardFace)
	return card


func _data_count(face: Control) -> int:
	return int(face.get("data_apply_count"))


func _check(condition: bool, message: String) -> void:
	_assertions += 1
	if not condition:
		_failures.append(message)


func _on_selection_finished(receipt_id: String, evidence: Dictionary) -> void:
	var row := evidence.duplicate(true)
	row["receipt_id"] = receipt_id
	_finished_receipts.append(row)
