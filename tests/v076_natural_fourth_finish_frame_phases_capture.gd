extends "res://tests/v076_natural_fourth_finish_fifo_publication_capture.gd"

const PHASE_REPORT_LIMIT := 16 * 1024

var _phase_probe_enabled := OS.get_cmdline_user_args().has("--loop-finish-frame-phases=true")
var _phase_receipts: Dictionary = {}


func _loop_on_receipt(receipt: Dictionary) -> void:
	super._loop_on_receipt(receipt)
	if not _phase_probe_enabled or _finish_sample.is_empty() or receipt.get("intent_kind") != FINISH_KIND \
			or receipt.get("schema") != "V075ApplicationReceiptV1" or receipt.get("accepted") != true:
		return
	var intent_id := str(receipt.get("intent_id", ""))
	var trace_id := int(_finish_sample["trace_start"])
	var trace := _fifo_trace_groups.get(trace_id, {}) as Dictionary
	var observer := trace.get("official_receipt_observer", {}) as Dictionary
	if intent_id.is_empty() or observer.get("intent_id") != intent_id or _finish_sample.get("intent_id") != intent_id:
		return
	if _phase_receipts.has(trace_id):
		_fail("duplicate accepted Finish observer for frame phase probe")
		return
	var dispatch := int(_finish_sample["pointer_release_dispatch_usec"])
	_phase_receipts[trace_id] = {
		"intent_id": intent_id, "process_frame": int(observer["process_frame"]),
		"observer_exit_usec": dispatch + int(observer["exit_elapsed_usec"]),
		"stamps": {},
	}
	call_deferred("_record_phase_stamp", trace_id, intent_id, "first_deferred")
	var timer := create_timer(0.0, true, false, true)
	timer.timeout.connect(_on_phase_idle_timer.bind(trace_id, intent_id), CONNECT_ONE_SHOT)


func _on_phase_idle_timer(trace_id: int, intent_id: String) -> void:
	_record_phase_stamp(trace_id, intent_id, "idle_timer")
	call_deferred("_record_phase_stamp", trace_id, intent_id, "timer_deferred")


func _record_phase_stamp(trace_id: int, intent_id: String, mark: String) -> void:
	var stamp := Time.get_ticks_usec()
	var record := _phase_receipts.get(trace_id, {}) as Dictionary
	if record.is_empty() or record.get("intent_id") != intent_id:
		return
	var stamps := record["stamps"] as Dictionary
	stamps[mark] = {"usec": stamp, "frame": Engine.get_process_frames()}


func _profile_on_post_draw() -> void:
	if _phase_probe_enabled and not _finish_sample.is_empty():
		var stamp := Time.get_ticks_usec()
		var trace_id := int(_finish_sample["trace_start"])
		var record := _phase_receipts.get(trace_id, {}) as Dictionary
		var frame := Engine.get_process_frames()
		if not record.is_empty() and record["process_frame"] == frame and _fifo_pre_draw_process_frame == frame and not record.has("pre_draw_usec"):
			record["pre_draw_usec"] = _fifo_pre_draw_usec
			record["post_draw_usec"] = stamp
	super._profile_on_post_draw()


func _phase_record_report(record: Dictionary) -> Dictionary:
	if record.is_empty():
		return {}
	var stamps := record["stamps"] as Dictionary
	var observer_exit := int(record["observer_exit_usec"])
	var before_draw := int(record.get("pre_draw_usec", 0))
	var after_draw := int(record.get("post_draw_usec", 0))
	var frame := int(record["process_frame"])
	var first := stamps.get("first_deferred", {}) as Dictionary
	var timer := stamps.get("idle_timer", {}) as Dictionary
	var after_timer := stamps.get("timer_deferred", {}) as Dictionary
	var first_usec := int(first.get("usec", 0))
	var timer_usec := int(timer.get("usec", 0))
	var after_timer_usec := int(after_timer.get("usec", 0))
	var same_frame: bool = first.get("frame") == frame and timer.get("frame") == frame and after_timer.get("frame") == frame
	var ordered := observer_exit > 0 and observer_exit <= first_usec and first_usec <= timer_usec \
		and timer_usec <= after_timer_usec and after_timer_usec <= before_draw and before_draw <= after_draw
	var complete: bool = same_frame and ordered
	return {
		"intent_id": record["intent_id"], "process_frame": frame, "complete": complete, "stamps": stamps,
		"observer_exit_usec": observer_exit, "pre_draw_usec": before_draw, "post_draw_usec": after_draw,
		"intervals_usec": {
			"observer_to_first_deferred": first_usec - observer_exit,
			"first_deferred_to_idle_timer": timer_usec - first_usec,
			"idle_timer_to_timer_deferred": after_timer_usec - timer_usec,
			"timer_deferred_to_pre_draw": before_draw - after_timer_usec,
			"pre_draw_to_post_draw": after_draw - before_draw,
		} if complete else {},
	}


func _finish() -> void:
	if _finished:
		return
	var frames: Array[Dictionary] = []
	var invalid: Array[String] = []
	if _phase_probe_enabled:
		for sample: Dictionary in _finish_samples:
			var id := str(sample["intent_id"])
			var record := _phase_receipts.get(int(sample["trace_start"]), {}) as Dictionary
			var report := _phase_record_report(record)
			if report.get("intent_id") != id or not bool(report.get("complete", false)):
				invalid.append(id)
			if not report.is_empty():
				frames.append(report)
		if _chapter_status == "PASS" and (frames.is_empty() or not invalid.is_empty()):
			_fail("Finish frame phase checkpoints did not match every exact receipt frame")
	if not _capture_root.is_empty():
		var output_path := _capture_root.path_join("maintenance-finish-frame-phases.json")
		var report := {
			"schema": "V076FourthMaintenanceFinishFramePhasesV1",
			"driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"frame_phase_probe_enabled": _phase_probe_enabled,
			"frames": frames, "invalid_intent_ids": invalid,
			"limits": "Wall intervals between observed queue positions and draw signals. Multiple engine or game operations can occur in each interval.",
		}
		var encoded := JSON.stringify(report) + "\n"
		if FileAccess.file_exists(output_path) or encoded.to_utf8_buffer().size() > PHASE_REPORT_LIMIT:
			_fail("bounded Finish frame phase report cannot be persisted")
		else:
			var output := FileAccess.open(output_path, FileAccess.WRITE)
			if output == null:
				_fail("Finish frame phase report path is unavailable")
			else:
				output.store_string(encoded)
				output.close()
	await super._finish()
