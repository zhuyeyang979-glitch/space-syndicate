extends "res://tests/v076_natural_fourth_finish_frame_phases_capture.gd"

const LATE_PROCESS_PRIORITY := 2147483647
const LATE_PROCESS_REPORT_LIMIT := 24 * 1024
const LATE_PROCESS_AUDIT_LIMIT := 12


class LateIdleProbe extends Node:
	var record_stamp: Callable
	var record_early_global: Callable
	var trace_id := -1
	var intent_id := ""

	func _process(_delta: float) -> void:
		if trace_id < 0:
			return
		var now := Time.get_ticks_usec()
		var frame := Engine.get_process_frames()
		var trace := trace_id
		var intent := intent_id
		trace_id = -1
		intent_id = ""
		record_stamp.call(trace, intent, "late_process", now, frame)
		call_deferred_thread_group("_stamp_group_queue", trace, intent)

	func _stamp_group_queue(trace: int, intent: String) -> void:
		var now := Time.get_ticks_usec()
		if record_stamp.is_valid():
			record_stamp.call(trace, intent, "group_deferred", now, Engine.get_process_frames())


	func enqueue_early_global(trace: int, requested_frame: int) -> void:
		call_deferred("_stamp_early_global", trace, requested_frame, Engine.get_process_frames(), Time.get_ticks_usec())

	func _stamp_early_global(trace: int, requested_frame: int, enqueue_frame: int, enqueue_usec: int) -> void:
		var stamp := Time.get_ticks_usec()
		if record_early_global.is_valid():
			record_early_global.call(trace, requested_frame, enqueue_frame, enqueue_usec, Engine.get_process_frames(), stamp)


var _late_process_enabled := OS.get_cmdline_user_args().has("--loop-finish-late-process=true")
var _early_global_enabled := OS.get_cmdline_user_args().has("--loop-finish-early-global=true")
var _early_global_receipts: Dictionary = {}
var _late_probe: LateIdleProbe
var _late_receipts: Dictionary = {}
var _late_audits: Array[Dictionary] = []


func _chapter_start_selected() -> bool:
	var started := await super._chapter_start_selected()
	if not started or not _late_process_enabled or not _finish_scope or not _late_audits.is_empty():
		return started
	if not _phase_probe_enabled:
		_fail("late process timing requires the existing frame phase probe")
		return false
	_late_probe = LateIdleProbe.new()
	_late_probe.name = "FinishLateIdleProbe"
	_late_probe.process_mode = Node.PROCESS_MODE_ALWAYS
	_late_probe.process_priority = LATE_PROCESS_PRIORITY
	_late_probe.record_stamp = _record_late_process_stamp
	_late_probe.record_early_global = _record_early_global_stamp
	root.add_child(_late_probe)
	_late_audits.append(_audit_late_process_order("setup"))
	if not bool(_late_audits.back()["valid"]):
		_fail("late process setup has an unsupported priority or process group")
		return false
	return true


func _fifo_trace_on_process_frame() -> void:
	super._fifo_trace_on_process_frame()
	if not _early_global_enabled or not is_instance_valid(_late_probe) or _finish_sample.is_empty():
		return
	var trace := int(_finish_sample["trace_start"])
	if not _phase_receipts.has(trace):
		# The group's pre-node flush comes after the SceneTree pre-node global flush.
		_late_probe.call_deferred_thread_group("enqueue_early_global", trace, Engine.get_process_frames())


func _record_early_global_stamp(trace: int, requested_frame: int, enqueue_frame: int, enqueue_usec: int, frame: int, usec: int) -> void:
	var phase := _phase_receipts.get(trace, {}) as Dictionary
	if phase.is_empty() or phase["process_frame"] != frame or _early_global_receipts.has(trace):
		return
	_early_global_receipts[trace] = {
		"requested_frame": requested_frame, "enqueue_frame": enqueue_frame, "enqueue_usec": enqueue_usec,
		"frame": frame, "usec": usec,
	}


func _audit_late_process_order(stage: String) -> Dictionary:
	var queue: Array[Node] = [root]
	var offenders: Array[Dictionary] = []
	var root_children: Array[Dictionary] = []
	var visited := 0
	var idle_enabled := 0
	var conflicts := 0
	while not queue.is_empty():
		var node := queue.pop_back() as Node
		queue.append_array(node.get_children(true))
		if node == _late_probe:
			continue
		visited += 1
		idle_enabled += int(node.is_processing() or node.is_processing_internal())
		if node.get_parent() == root and root_children.size() < LATE_PROCESS_AUDIT_LIMIT:
			root_children.append(_late_node_order(node))
		if node.process_thread_group != Node.PROCESS_THREAD_GROUP_INHERIT or node.process_priority >= LATE_PROCESS_PRIORITY:
			conflicts += 1
			if offenders.size() < LATE_PROCESS_AUDIT_LIMIT:
				offenders.append(_late_node_order(node))
	var probe_configured := is_instance_valid(_late_probe) and _late_probe.get_parent() == root \
		and _late_probe.process_mode == Node.PROCESS_MODE_ALWAYS and _late_probe.can_process() \
		and _late_probe.process_thread_group == Node.PROCESS_THREAD_GROUP_INHERIT \
		and _late_probe.process_priority == LATE_PROCESS_PRIORITY and _late_probe.is_processing() \
		and not _late_probe.is_processing_internal() and not _late_probe.is_physics_processing()
	return {
		"stage": stage, "valid": probe_configured and conflicts == 0,
		"probe": _late_node_order(_late_probe), "inspected_nodes": visited, "idle_enabled": idle_enabled,
		"conflicts": conflicts, "offenders": offenders, "root_children": root_children,
	}


func _late_node_order(node: Node) -> Dictionary:
	var script := node.get_script() as Script
	return {
		"path": str(node.get_path()), "script": script.resource_path if script != null else "",
		"priority": node.process_priority, "group": node.process_thread_group, "mode": node.process_mode,
		"idle": node.is_processing(), "internal_idle": node.is_processing_internal(), "can_process": node.can_process(),
	}


func _loop_on_receipt(receipt: Dictionary) -> void:
	super._loop_on_receipt(receipt)
	if not _late_process_enabled or not is_instance_valid(_late_probe) or _finish_sample.is_empty() \
			or receipt.get("intent_kind") != FINISH_KIND or receipt.get("schema") != "V075ApplicationReceiptV1" \
			or receipt.get("accepted") != true:
		return
	var trace_id := int(_finish_sample["trace_start"])
	var phase := _phase_receipts.get(trace_id, {}) as Dictionary
	var intent_id := str(receipt.get("intent_id", ""))
	if phase.is_empty() or phase.get("intent_id") != intent_id or _finish_sample.get("intent_id") != intent_id:
		return
	if _late_receipts.has(trace_id) or _late_probe.trace_id >= 0:
		_fail("late process probe received an overlapping Finish trace")
		return
	_late_receipts[trace_id] = {"intent_id": intent_id, "stamps": {}}
	_late_probe.trace_id = trace_id
	_late_probe.intent_id = intent_id


func _record_late_process_stamp(trace_id: int, intent_id: String, mark: String, usec: int, frame: int) -> void:
	var record := _late_receipts.get(trace_id, {}) as Dictionary
	if record.is_empty() or record.get("intent_id") != intent_id:
		return
	var stamps := record["stamps"] as Dictionary
	stamps[mark] = {"usec": usec, "frame": frame}


func _finish_probe_end() -> void:
	if is_instance_valid(_late_probe):
		_late_audits.append(_audit_late_process_order("teardown"))
		_late_probe.set_process(false)
		_late_probe.record_stamp = Callable()
		_late_probe.record_early_global = Callable()
		_late_probe.queue_free()
		_late_probe = null
	super._finish_probe_end()


func _late_record_report(sample: Dictionary) -> Dictionary:
	var trace_id := int(sample["trace_start"])
	var phase := _phase_receipts.get(trace_id, {}) as Dictionary
	var phase_report := _phase_record_report(phase)
	var late := _late_receipts.get(trace_id, {}) as Dictionary
	var stamps := late.get("stamps", {}) as Dictionary
	var late_process := stamps.get("late_process", {}) as Dictionary
	var group_deferred := stamps.get("group_deferred", {}) as Dictionary
	var first_deferred := (phase.get("stamps", {}) as Dictionary).get("first_deferred", {}) as Dictionary
	var observer_usec := int(phase.get("observer_exit_usec", 0))
	var late_usec := int(late_process.get("usec", 0))
	var group_usec := int(group_deferred.get("usec", 0))
	var first_usec := int(first_deferred.get("usec", 0))
	var frame := int(phase.get("process_frame", -1))
	var intent_id := str(sample["intent_id"])
	var complete: bool = bool(phase_report.get("complete", false)) and late.get("intent_id") == intent_id \
		and phase.get("intent_id") == intent_id and late_process.get("frame") == frame \
		and group_deferred.get("frame") == frame and observer_usec <= late_usec \
		and late_usec <= group_usec and group_usec <= first_usec
	var intervals := {
		"observer_to_late_process": late_usec - observer_usec,
		"late_process_to_group_deferred": group_usec - late_usec,
		"group_deferred_to_first_deferred": first_usec - group_usec,
	}
	var early := _early_global_receipts.get(trace_id, {}) as Dictionary
	if _early_global_enabled:
		var enqueue_usec := int(early.get("enqueue_usec", 0))
		var early_usec := int(early.get("usec", 0))
		complete = complete and early.get("requested_frame") == frame and early.get("enqueue_frame") == frame \
			and early.get("frame") == frame and enqueue_usec > 0 and enqueue_usec <= observer_usec \
			and group_usec <= early_usec and early_usec <= first_usec
		intervals["group_deferred_to_early_global"] = early_usec - group_usec
		intervals["early_global_to_first_deferred"] = first_usec - early_usec
	return {
		"intent_id": intent_id, "process_frame": frame, "complete": complete, "stamps": stamps,
		"observer_exit_usec": observer_usec, "first_deferred_usec": first_usec, "early_global": early,
		"intervals_usec": intervals if complete else {},
	}


func _finish() -> void:
	if _finished:
		return
	if is_instance_valid(_late_probe):
		_finish_probe_end()
	var frames: Array[Dictionary] = []
	var invalid: Array[String] = []
	if _early_global_enabled and not _late_process_enabled:
		_fail("early global timing requires the late process probe")
	if _late_process_enabled:
		for sample: Dictionary in _finish_samples:
			var row := _late_record_report(sample)
			frames.append(row)
			if not bool(row["complete"]):
				invalid.append(str(row["intent_id"]))
		var audits_valid := _late_audits.size() == 2
		for audit: Dictionary in _late_audits:
			audits_valid = audits_valid and bool(audit["valid"])
		if _chapter_status == "PASS" and (frames.is_empty() or not invalid.is_empty() or not audits_valid):
			_fail("late process timing lacks an exact ordered frame or supported live ordering")
	if not _capture_root.is_empty():
		var path := _capture_root.path_join("maintenance-finish-late-process.json")
		var report := {
			"schema": "V076FourthMaintenanceFinishLateProcessV1",
			"driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"late_process_enabled": _late_process_enabled, "frame_phase_enabled": _phase_probe_enabled,
			"early_global_enabled": _early_global_enabled,
			"audits": _late_audits, "frames": frames, "invalid_intent_ids": invalid,
			"limits": "Wall time between observed callbacks, including remaining receipt listeners and applicable engine or queue work.",
		}
		var encoded := JSON.stringify(report) + "\n"
		if FileAccess.file_exists(path) or encoded.to_utf8_buffer().size() > LATE_PROCESS_REPORT_LIMIT:
			_fail("bounded late process timing report cannot be persisted")
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("late process timing report path unavailable")
			else:
				output.store_string(encoded)
				output.close()
	await super._finish()
