extends "res://tests/v076_natural_second_submission_transition_capture.gd"

var _expect_finish_disabled := OS.get_cmdline_user_args().has("--expect-finish-disabled=true")
var _paused_finish: Dictionary = {}


func _loop_set_speed(name: String, multiplier: int) -> bool:
	if name == "Speed1xButton" and multiplier == 1 and _paused_finish.is_empty():
		var view := _screen.get("_v075_snapshot") as Dictionary
		var pace := _screen.get("_pacing_state") as Dictionary
		var publication := _flow.call("projection_publication_snapshot") as Dictionary
		if view.get("phase") == "maintenance" and view.get("maintenance_done") == true \
				and pace.get("effective_multiplier") == 0 and _flow.get("_effective_playtest_pace_multiplier") == 0 \
				and not bool(publication.get("pending", false)):
			await _probe_same_batch_finish(view)
	return await super._loop_set_speed(name, multiplier)


func _probe_same_batch_finish(view: Dictionary) -> void:
	var button := _screen.get("_finish_button") as Button
	var earlier := _finish_receipts_since(0)
	var start := _loop_receipts.size()
	var intent_start := int(_flow.get("_intent_sequence"))
	_paused_finish = {
		"match": view.get("match_id"), "batch": view.get("batch_number"), "phase": view.get("phase"),
		"local_maintenance_done": view.get("maintenance_done"), "pace": 0, "publication_pending": false,
		"first_finish_receipts": earlier, "button_visible": is_instance_valid(button) and button.is_visible_in_tree(),
	}
	if not _chapter_expect(_paused_finish["button_visible"] and earlier.size() == 1 \
			and earlier[0]["accepted"] == true and earlier[0]["reason"] == "maintenance_ended",
			"paused repeat test starts after exactly one normal accepted Finish"):
		return
	var was_disabled := button.disabled
	_paused_finish["button_disabled"] = was_disabled
	var pressed := [0]
	var observe_press := func() -> void: pressed[0] += 1
	button.pressed.connect(observe_press)
	var dispatched := false
	if was_disabled:
		var pointer := _loop_pointer_context(button)
		var point := (pointer.get("event_rect", Rect2()) as Rect2).get_center()
		if root.get_visible_rect().has_point(point):
			_push_mouse_motion(point, Vector2.ZERO)
			await _frames(2)
			_push_mouse_button(point, true)
			await _frames(2)
			_push_mouse_button(point, false)
			dispatched = true
	else:
		dispatched = await _loop_click(button, "paused_same_batch_finish_repeat")
	await _frames(12)
	button.pressed.disconnect(observe_press)
	var extra := _finish_receipts_since(start)
	var after := _screen.get("_v075_snapshot") as Dictionary
	var intent_delta := int(_flow.get("_intent_sequence")) - intent_start
	_paused_finish["pointer_dispatched"] = dispatched
	_paused_finish["pressed"] = pressed[0]
	_paused_finish["intent_delta"] = intent_delta
	_paused_finish["extra_finish_receipts"] = extra
	_paused_finish["same_maintenance_after"] = after.get("match_id") == view.get("match_id") \
		and after.get("batch_number") == view.get("batch_number") and after.get("phase") == "maintenance" \
		and after.get("maintenance_done") == true
	_chapter_expect(dispatched and _paused_finish["same_maintenance_after"] and was_disabled == _expect_finish_disabled,
		"same-batch Finish affordance matches the measured product arm")
	if _expect_finish_disabled:
		_chapter_expect(int(pressed[0]) == 0 and intent_delta == 0 and extra.is_empty(),
			"pointer input on completed Finish issues no new intent or receipt")
	else:
		_chapter_expect(int(pressed[0]) == 1 and intent_delta == 1 and extra.size() == 1 \
				and extra[0]["accepted"] == true and extra[0]["reason"] == "maintenance_already_finished",
			"original completed Finish issues one redundant accepted request")


func _finish_receipts_since(start: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for index in range(start, _loop_receipts.size()):
		var receipt := _loop_receipts[index]
		if receipt.get("intent_kind") == "maintenance.finish":
			found.append({"intent_id": receipt.get("intent_id"), "accepted": receipt.get("accepted"), "reason": receipt.get("reason_code")})
	return found


func _loop_wait_receipt(start: int, kind: String, id: String = "") -> bool:
	var accepted := await super._loop_wait_receipt(start, kind, id)
	if accepted and kind == "maintenance.finish" and not _paused_finish.is_empty() and not _paused_finish.has("next_submission"):
		var view := _screen.get("_v075_snapshot") as Dictionary
		var advanced: bool = view.get("match_id") == _paused_finish["match"] \
			and int(view.get("batch_number", 0)) == int(_paused_finish["batch"]) + 1 \
			and view.get("phase") == "submission" and view.get("maintenance_done") == false
		_paused_finish["next_submission"] = {"advanced": advanced, "batch": view.get("batch_number"), "local_maintenance_done": view.get("maintenance_done")}
		_chapter_expect(advanced, "ordinary 1x resumes into next submission and resets local maintenance")
	return accepted


func _loop_click(
	control: Control,
	purpose: String,
	require_pressed: bool = true,
	card_id: String = "",
	target: Dictionary = {},
	purchase_source: Dictionary = {},
	purchase_receipt_start: int = -1
) -> bool:
	if is_instance_valid(control) and control.name == "FinishMaintenanceButton" \
			and _paused_finish.has("next_submission") and not _paused_finish.has("next_maintenance"):
		var view := _screen.get("_v075_snapshot") as Dictionary
		var eligible: bool = view.get("match_id") == _paused_finish["match"] \
			and int(view.get("batch_number", 0)) > int(_paused_finish["batch"]) \
			and view.get("phase") == "maintenance" and view.get("maintenance_done") == false \
			and control.is_visible_in_tree() and not (control as Button).disabled
		_paused_finish["next_maintenance"] = {"eligible": eligible, "batch": view.get("batch_number")}
		_chapter_expect(eligible, "normal Finish becomes eligible again in the next maintenance")
	return await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)


func _finish() -> void:
	if _finished:
		return
	if _chapter_status == "PASS" and (not _paused_finish.has("next_maintenance") or not _paused_finish.get("pointer_dispatched", false)):
		_fail("the paused Finish repeat and next eligible maintenance were not both observed")
	if not _capture_root.is_empty():
		_write_json_evidence(_capture_root.path_join("paused-finish-button-proof.json"), {
			"driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"expect_finish_disabled": _expect_finish_disabled, "witness": _paused_finish,
		})
	await super._finish()
