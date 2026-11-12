extends "res://tests/v076_natural_second_chapter_commodity_chain_capture.gd"

const TRANSITION_PROOF_LIMIT := 16 * 1024
const TRANSITION_RECEIPT_LIMIT := 18

var _transition_wait_count := 0
var _transition_wait_active := false
var _transition_seen_maintenance := false
var _transition_next_sample_ms := 0
var _transition_rows: Array[Dictionary] = []
var _transition_receipts: Array[Dictionary] = []
var _transition_omitted_receipts := 0


func _loop_wait_for_submission() -> bool:
	_transition_wait_count += 1
	_transition_wait_active = true
	_transition_seen_maintenance = false
	_transition_next_sample_ms = 0
	_transition_record("wait_entered")
	process_frame.connect(_transition_watch_maintenance)
	var reached := await super._loop_wait_for_submission()
	process_frame.disconnect(_transition_watch_maintenance)
	_transition_wait_active = false
	_transition_record("wait_completed" if reached else "wait_failed")
	return reached


func _transition_watch_maintenance() -> void:
	var now := Time.get_ticks_msec()
	if not _transition_wait_active or _transition_seen_maintenance or now < _transition_next_sample_ms:
		return
	_transition_next_sample_ms = now + 125
	if is_instance_valid(_runtime) and _runtime.get("_phase") == "maintenance":
		_transition_seen_maintenance = true
		_transition_record("owner_maintenance_observed")


func _loop_on_receipt(receipt: Dictionary) -> void:
	var kind := str(receipt.get("intent_kind", ""))
	if kind in ["track.acquire", "maintenance.finish"]:
		if _transition_receipts.size() >= TRANSITION_RECEIPT_LIMIT:
			_transition_omitted_receipts += 1
		else:
			_transition_receipts.append({
				"elapsed_ms": Time.get_ticks_msec() - _started_msec,
				"kind": kind,
				"intent_id": str(receipt.get("intent_id", "")),
				"schema": str(receipt.get("schema", "")),
				"accepted": receipt.get("accepted"),
				"cancelled": bool(receipt.get("cancelled", false)),
				"authority_committed": receipt.get("authority_committed"),
				"reason": str(receipt.get("reason_code", "")).left(160),
			})
	super._loop_on_receipt(receipt)


func _transition_projection_identity(view: Dictionary) -> Dictionary:
	return {
		"phase": str(view.get("phase", "")),
		"batch": int(view.get("batch_number", -1)),
		"match": str(view.get("match_id", "")),
	}


func _transition_record(stage: String) -> void:
	var row := {
		"stage": stage,
		"wait": _transition_wait_count,
		"elapsed_ms": Time.get_ticks_msec() - _started_msec,
		"process_frame": Engine.get_process_frames(),
		"input_count": _input_trace.size(),
	}
	if is_instance_valid(_runtime):
		row["owner"] = {
			"phase": str(_runtime.get("_phase")),
			"batch": int(_runtime.get("_batch_number")),
			"clock_msec": int(_runtime.get("_clock_msec")),
			"committed_tick": int(_runtime.get("_v076_last_committed_tick")),
		}
	if is_instance_valid(_flow):
		row["flow_view"] = _transition_projection_identity(_flow.get("_v076_last_published_snapshot") as Dictionary)
		row["flow_processing"] = _flow.is_processing()
		row["flow_pace"] = int(_flow.get("_effective_playtest_pace_multiplier"))
		var fifo := _flow.get("_v076_projection_fifo") as Array
		var head: Dictionary = {} if fifo.is_empty() else fifo.front() as Dictionary
		row["fifo"] = {
			"queued": fifo.size(),
			"delivered": int(_flow.get("_v076_projection_delivered_count")),
			"capture": bool(_flow.get("_v076_projection_capture_active")),
			"fault": str(_flow.get("_v076_projection_barrier_fault")).left(160),
			"head_kind": str(head.get("kind", "")),
			"head_sequence": int(head.get("sequence", 0)),
			"head_ui_token": int(head.get("bounded_ui_sequence", 0)),
			"flow_ui_token": int(_flow.get("_v076_bounded_ui_sequence")),
			"pending_tick": int(_flow.get("_v076_ai_pending_tick")),
			"pending_fault": str(_flow.get("_v076_ai_pending_fault")).left(160),
		}
		var kernel := _flow.get("_v076_kernel") as Node
		if is_instance_valid(kernel):
			row["kernel"] = {
				"tick": int(kernel.call("current_tick")),
				"consumer_pending": bool(kernel.get("_tick_consumer_pending")),
				"failure": str(kernel.get("_world_consumer_failure")).left(160),
			}
	if is_instance_valid(_screen):
		row["screen_view"] = _transition_projection_identity(_screen.get("_v075_snapshot") as Dictionary)
		row["screen_compatibility_phase"] = str((_screen.get("_snapshot") as Dictionary).get("phase", ""))
		row["screen_pace"] = int((_screen.get("_pacing_state") as Dictionary).get("effective_multiplier", -1))
		var steps := _screen.call("screen_projection_steps_snapshot") as Dictionary
		row["screen_gate"] = {
			"steps_pending": bool(steps.get("pending", false)),
			"input_hold": bool(steps.get("input_hold", false)),
			"cursor": int(steps.get("section_cursor", -1)),
			"completed": int(steps.get("completed_event_count", 0)),
			"ui_token": int(_screen.get("_v076_bounded_projection_sequence")),
			"deferred_apply": not (_screen.get("_v076_deferred_full_snapshot") as Dictionary).is_empty(),
			"fault": str(_screen.get("_v076_bounded_projection_fault")).left(160),
		}
		var button := _screen.get("_finish_button") as Button
		if is_instance_valid(button) and button.is_inside_tree():
			row["finish_button"] = {
				"visible": button.is_visible_in_tree(),
				"disabled": button.disabled,
				"rect": str(button.get_global_rect()),
				"tooltip": button.tooltip_text.left(128),
			}
	if _transition_rows.size() >= 9:
		_transition_rows.remove_at(1)
	_transition_rows.append(row)


func _finish() -> void:
	if _finished:
		return
	_transition_record("final")
	var finish_gestures: Array[Dictionary] = []
	for input: Dictionary in _input_trace:
		var purpose := str(input.get("purpose", ""))
		if purpose in ["normal_maintenance_finish", "normal_maintenance_finish_retry", "human_track_purchase_commodity"]:
			finish_gestures.append({
				"purpose": purpose,
				"elapsed_ms": int(input.get("wall_msec", -1)),
				"down": int(input.get("mouse_down", 0)),
				"up": int(input.get("mouse_up", 0)),
				"pressed": int(input.get("pressed", 0)),
				"ok": bool(input.get("ok", false)),
			})
			if finish_gestures.size() > 10:
				finish_gestures.pop_front()
	var report := {
		"schema": "V076SecondChapterSubmissionTransitionProofV1",
		"screen_steps_env": OS.get_environment("V076_SCREEN_PROJECTION_STEPS"),
		"driver_sha256": FileAccess.get_sha256(get_script().resource_path),
		"wait_count": _transition_wait_count,
		"rows": _transition_rows,
		"receipts": _transition_receipts,
		"omitted_receipts": _transition_omitted_receipts,
		"recent_gestures": finish_gestures,
	}
	var encoded := JSON.stringify(report) + "\n"
	if not _capture_root.is_empty():
		var path := _capture_root.path_join("submission-transition-proof.json")
		if FileAccess.file_exists(path) or encoded.to_utf8_buffer().size() > TRANSITION_PROOF_LIMIT:
			_fail("bounded C2 submission transition proof cannot be persisted")
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				_fail("C2 submission transition proof path is unavailable")
			else:
				file.store_string(encoded)
				file.close()
	await super._finish()
