extends "res://tests/v076_natural_local_army_planet_bounded_readability_capture_v5r4.gd"

## Observe normal publication readiness before real hand gestures. No extra
## action attempt, data/tick mutation, signal shortcut or timeout is introduced.
const P6_PARENTS := {
	"tests/v076_natural_local_army_planet_bounded_readability_capture_v5.gd": "A39A46BF0AC1083E13BA6A6CE02EE7E4932A730FF2ED077A7168AD68B6C8C0FF",
	"tests/v076_natural_local_army_planet_bounded_readability_capture_v5r4.gd": "EAD7FC16693387C87DE91E8E36E032E321D4D395AD4B5BB649CF776572969F1B",
}
const P6_TARGET_PURPOSES := ["normal_facility_target", "normal_facility_fixed_confirm"]
var _p6_batch_deadlines: Dictionary = {}
var _p6_rows: Array[Dictionary] = []
var _p6_evidence: Dictionary = {"schema": "V076NaturalHandPublicationReadyV1",
	"scope": "ordinary paused hand-action boundaries only; not the animation timing sampler",
	"wait_budget_extended": false, "shared_original_batch_phase_budget_msec": 90000,
	"global_budget_msec": 600000, "extra_gesture_attempts": 0, "input_release_or_tick_forcing": false,
	"authority_writes": 0, "ready_wait_calls": 0, "total_waited_frames": 0,
	"diagnostic_row_bound": 32, "diagnostic_rows_scope": "last bounded readiness boundaries; original pointer arrays retained unchanged",
	"older_diagnostic_rows_omitted": 0}


func _run() -> void:
	for path: String in P6_PARENTS:
		if FileAccess.get_sha256("res://" + path).to_upper() != str(P6_PARENTS[path]):
			_fail("natural readiness leaf requires preserved pinned UI test source: " + path)
	if not _failures.is_empty():
		await _finish()
		return
	_p6_evidence["rows"] = _p6_rows
	_x_recovery["ordinary_hand_publication_readiness"] = _p6_evidence
	await super._run()


func _chapter_bind_main() -> bool:
	var bound := super._chapter_bind_main()
	for path: String in P6_PARENTS:
		_x_sources[path] = str(P6_PARENTS[path])
	return bound


func _loop_try_play(batch: int) -> bool:
	if not await _p6_ready("before_original_try_play", batch):
		return false
	return await super._loop_try_play(batch)


func _drag_hand_card(card: Control) -> void:
	var batch := _loop_batch()
	if not await _p6_ready("before_original_drag", batch):
		return
	await super._drag_hand_card(card)
	await _p6_ready("after_original_drag_before_target_or_binding_read", batch)


func _loop_click(control: Control, purpose: String, require_pressed: bool = true, card_id: String = "", target: Dictionary = {}, purchase_source: Dictionary = {}, purchase_receipt_start: int = -1) -> bool:
	if purpose not in P6_TARGET_PURPOSES:
		return await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)
	var batch := _loop_batch()
	if not await _p6_ready("before_" + purpose, batch, card_id, target):
		return false
	var ok := await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)
	# An accepted confirm is handled by the unchanged original receipt wait.
	# Target selection itself may publish another presentation; finish it before
	# the original parent reads the current binding or decides to cancel it.
	if purpose == "normal_facility_target":
		if not await _p6_ready("after_" + purpose, batch, card_id, target):
			return false
	return ok


func _p6_ready(stage: String, batch: int, card_id := "", target: Dictionary = {}) -> bool:
	if _x_sampling:
		_fail("ordinary hand readiness must never add polling during army animation timing")
		return false
	var key := str(batch)
	if not _p6_batch_deadlines.has(key):
		_p6_batch_deadlines[key] = mini(_deadline_msec, Time.get_ticks_msec() + _loop_phase_budget_ms)
	var deadline := int(_p6_batch_deadlines[key])
	var state := _ip_state(stage, "submission", deadline)
	_p6_evidence["ready_wait_calls"] = int(_p6_evidence["ready_wait_calls"]) + 1
	_p6_note(stage + "_entry", batch, state, card_id, target)
	while Time.get_ticks_msec() < deadline and not bool(state.get("ready", false)):
		if not bool(state.get("binding_ready", false)) or not bool(state.get("fault_free", false)) \
			or not bool(state.get("phase_preserved", false)) or _loop_batch() != batch:
			break
		await process_frame
		_p6_evidence["total_waited_frames"] = int(_p6_evidence["total_waited_frames"]) + 1
		state = _ip_state(stage, "submission", deadline)
	var ok := Time.get_ticks_msec() < deadline and bool(state.get("ready", false)) and _loop_batch() == batch
	_p6_note(stage + ("_ready" if ok else "_failed"), batch, state, card_id, target)
	if not ok:
		_fail("normal hand presentation readiness failed under unchanged shared batch/phase deadline: " + stage)
	return ok


func _p6_note(stage: String, batch: int, state: Dictionary, card_id: String, target: Dictionary) -> void:
	var steps := state.get("screen_projection_steps", {}) as Dictionary
	var binding := _screen.get("_pending_confirm_binding") as Dictionary
	var publication := state.get("flow_projection_publication", {}) as Dictionary
	var row := {"stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec, "batch": batch,
		"same_batch_now": _loop_batch() == batch, "remaining_shared_msec": state.get("remaining_wall_msec"),
		"ready": state.get("ready"), "owner_phase": state.get("owner_phase"), "flow_phase": state.get("flow_phase"),
		"screen_phase": state.get("screen_phase"), "screen_pending": steps.get("pending"), "input_hold": steps.get("input_hold"),
		"section_cursor": steps.get("section_cursor"), "planet_substep_cursor": steps.get("planet_substep_cursor"),
		"parent_section_count": steps.get("parent_section_count"), "flow_publication_pending": publication.get("pending"),
		"native_pending_tick": state.get("native_pending_tick"), "native_buffered_input_count": state.get("native_buffered_input_count"),
		"expected_card_id": card_id, "selected_card_id": str(_screen.get("_selected_card_id")),
		"pending_card_id": str(binding.get("card_instance_id", "")), "pending_region_id": str(binding.get("target_region_id", "")),
		"pending_slot_id": str(binding.get("target_slot_id", "")), "pending_facility_mode": str(binding.get("facility_action_mode", "")),
		"binding_matches_expected_target": _loop_same_target(target, binding) if not target.is_empty() else null,
		"actual_current_card_and_binding_lease": _loop_card_lease(card_id, target, true) if not card_id.is_empty() and not target.is_empty() else null}
	_p6_rows.append(row)
	if _p6_rows.size() > 32:
		_p6_rows.pop_front()
		_p6_evidence["older_diagnostic_rows_omitted"] = int(_p6_evidence["older_diagnostic_rows_omitted"]) + 1
	print("V076_NATURAL_HAND_PUBLICATION_READY|" + JSON.stringify(row))
