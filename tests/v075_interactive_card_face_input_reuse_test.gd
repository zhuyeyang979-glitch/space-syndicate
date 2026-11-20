extends SceneTree

const CardScene := preload("res://scenes/ui/v075/V075InteractiveCardFace.tscn")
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
	await _check_blocked_hand_inspection()
	print(JSON.stringify({"schema": "V075InteractiveCardFaceInputReuseTestV1", "status": "PASS" if _failures.is_empty() else "FAIL", "natural_gameplay": false, "assertions": _assertions, "failures": _failures}))
	quit(0 if _failures.is_empty() else 1)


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
	var data := {"name": "仓储设施", "type": "设施", "disabled": true, "disabled_reason": reason}
	var available := data.merged({"disabled": false, "disabled_reason": ""}, true)
	card.configure(payload, data, true)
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
	if card.has_focus():
		await _tap_key(KEY_F10, true)
	var panel := Detail.active_for(card)
	var body := panel.find_child("ReadableCardDetailBody", true, false) as Label if panel != null else null
	var scroll := panel.find_child("ReadableCardDetailScroll", true, false) as Control if panel != null else null
	_check(panel != null and panel.is_visible_in_tree() and panel.get("_source_instance_id") == card.get_instance_id() and body != null and body.text.contains(reason) and scroll != null and scroll.has_focus(),
		"Shift+F10 opens the real detail for the blocked card with its current restriction")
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
