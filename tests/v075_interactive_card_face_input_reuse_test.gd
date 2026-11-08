extends SceneTree

const CardScene := preload("res://scenes/ui/v075/V075InteractiveCardFace.tscn")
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
	print(JSON.stringify({"schema": "V075InteractiveCardFaceInputReuseTestV1", "status": "PASS" if _failures.is_empty() else "FAIL", "natural_gameplay": false, "assertions": _assertions, "failures": _failures}))
	quit(0 if _failures.is_empty() else 1)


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
