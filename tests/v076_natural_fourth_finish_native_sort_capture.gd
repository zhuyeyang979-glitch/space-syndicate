
extends "res://tests/v076_natural_fourth_finish_fifo_publication_capture.gd"

const SHELL := "RootMargin/Shell"
const DOCK := SHELL + "/DockPanel"
const DOCK_ROWS := DOCK + "/DockMargin/DockRows"
const DOCK_BODY := DOCK_ROWS + "/DockBody"
const TRACK := SHELL + "/TrackPanel"
const TRACK_ROWS := TRACK + "/TrackMargin/TrackRows"
const CONTAINER_PATHS := [
	"RootMargin", SHELL, SHELL + "/Header", SHELL + "/TableArea",
	TRACK, TRACK + "/TrackMargin", TRACK_ROWS, TRACK_ROWS + "/TrackScroll",
	TRACK_ROWS + "/TrackScroll/TrackRail", DOCK, DOCK + "/DockMargin", DOCK_ROWS,
	DOCK_ROWS + "/DockHeader", DOCK_ROWS + "/CommandRow", DOCK_BODY,
	DOCK_BODY + "/HandScroll", DOCK_BODY + "/HandScroll/HandRail",
	DOCK_BODY + "/QueuePanel", DOCK_BODY + "/QueuePanel/QueueRows",
	DOCK_BODY + "/QueuePanel/QueueRows/QueueScroll",
	DOCK_BODY + "/QueuePanel/QueueRows/QueueScroll/QueueRail",
]
const PAIR_LIMIT := 128
const PAIR_WIDTH := 4
const REPORT_LIMIT := 32 * 1024

var _sort_probe_enabled := OS.get_cmdline_user_args().has("--loop-finish-native-sort=true")
var _sort_targets: Array[Container] = []
var _sort_target_metadata: Array[Dictionary] = []
var _sort_begin_usec := PackedInt64Array()
var _sort_pairs := PackedInt64Array()
var _sort_trace_id := -1
var _sort_collect_trace_id := -1
var _sort_collect_frame := -1
var _sort_collect_after_usec := 0
var _sort_pair_count := 0
var _sort_omitted := 0
var _sort_unmatched := 0
var _sort_pre_gate_completions := 0
var _sort_receipt_frames: Dictionary = {}


func _chapter_start_selected() -> bool:
	var started := await super._chapter_start_selected()
	if not started or not _sort_probe_enabled or not _finish_scope or not _sort_targets.is_empty():
		return started
	for path: String in CONTAINER_PATHS:
		_sort_connect(_screen.get_node_or_null(path) as Container)
	for name: String in ["CurrentActionPanel", "CommodityHandPreviewPanel", "CommodityHandPreviewRail"]:
		_sort_connect(_screen.find_child(name, true, false) as Container)
	_sort_begin_usec.resize(_sort_targets.size())
	_sort_pairs.resize(PAIR_LIMIT * PAIR_WIDTH)
	return started


func _sort_connect(container: Container) -> void:
	if not is_instance_valid(container) or _sort_targets.has(container):
		return
	var slot := _sort_targets.size()
	_sort_targets.append(container)
	_sort_target_metadata.append({
		"slot": slot, "path": str(container.get_path()),
		"class": container.get_class(), "instance_id": container.get_instance_id(),
	})
	container.pre_sort_children.connect(_sort_begin.bind(slot))
	container.sort_children.connect(_sort_end.bind(slot))


func _sort_begin(slot: int) -> void:
	if _finish_sample.is_empty():
		return
	var now := Time.get_ticks_usec()
	var trace_id := int(_finish_sample["trace_start"])
	_sort_select_trace(trace_id)
	if _sort_begin_usec[slot] != 0 and trace_id == _sort_collect_trace_id:
		_sort_unmatched += 1
	_sort_begin_usec[slot] = now


func _sort_select_trace(trace_id: int) -> void:
	if trace_id == _sort_trace_id:
		return
	_sort_trace_id = trace_id
	_sort_pair_count = 0
	_sort_omitted = 0
	_sort_unmatched = 0
	_sort_pre_gate_completions = 0
	_sort_begin_usec.fill(0)



func _loop_on_receipt(receipt: Dictionary) -> void:
	super._loop_on_receipt(receipt)
	if not _sort_probe_enabled or _finish_sample.is_empty() or receipt.get("intent_kind") != FINISH_KIND \
			or receipt.get("schema") != "V075ApplicationReceiptV1" or receipt.get("accepted") != true:
		return
	var trace_id := int(_finish_sample["trace_start"])
	var trace := _fifo_trace_groups.get(trace_id, {}) as Dictionary
	var observer := trace.get("official_receipt_observer", {}) as Dictionary
	if observer.is_empty() or observer.get("intent_id") != receipt.get("intent_id") \
			or _finish_sample.get("intent_id") != receipt.get("intent_id"):
		return
	_sort_select_trace(trace_id)
	_sort_collect_trace_id = trace_id
	_sort_collect_frame = int(observer["process_frame"])
	_sort_collect_after_usec = int(_finish_sample["pointer_release_dispatch_usec"]) + int(observer["exit_elapsed_usec"])
	_sort_pair_count = 0
	_sort_omitted = 0
	_sort_unmatched = 0


func _sort_end(slot: int) -> void:
	if _finish_sample.is_empty() or int(_finish_sample["trace_start"]) != _sort_trace_id:
		return
	var now := Time.get_ticks_usec()
	var began := _sort_begin_usec[slot]
	_sort_begin_usec[slot] = 0
	var frame := Engine.get_process_frames()
	if _sort_trace_id != _sort_collect_trace_id:
		_sort_pre_gate_completions += int(began != 0)
		return
	if frame != _sort_collect_frame or now <= _sort_collect_after_usec or _fifo_pre_draw_process_frame == frame:
		return
	if began == 0:
		_sort_unmatched += 1
		return
	if _sort_pair_count >= PAIR_LIMIT:
		_sort_omitted += 1
		return
	var offset := _sort_pair_count * PAIR_WIDTH
	_sort_pairs[offset] = slot
	_sort_pairs[offset + 1] = began
	_sort_pairs[offset + 2] = now
	_sort_pairs[offset + 3] = frame
	_sort_pair_count += 1


func _profile_on_post_draw() -> void:
	if _sort_probe_enabled and not _finish_sample.is_empty():
		_capture_sort_receipt_frame()
	super._profile_on_post_draw()


func _capture_sort_receipt_frame() -> void:
	var trace_id := int(_finish_sample["trace_start"])
	if _sort_receipt_frames.has(trace_id):
		return
	var trace := _fifo_trace_groups.get(trace_id, {}) as Dictionary
	var receipt := trace.get("official_receipt_observer", {}) as Dictionary
	var frame := Engine.get_process_frames()
	if receipt.is_empty() or frame != int(receipt["process_frame"]) or frame != _fifo_pre_draw_process_frame:
		return
	var dispatch := int(_finish_sample["pointer_release_dispatch_usec"])
	var observer_exit := dispatch + int(receipt["exit_elapsed_usec"])
	if trace_id != _sort_collect_trace_id or frame != _sort_collect_frame \
			or observer_exit != _sort_collect_after_usec or observer_exit >= _fifo_pre_draw_usec:
		return
	var incomplete := 0
	for start in _sort_begin_usec:
		incomplete += int(start > 0 and start < _fifo_pre_draw_usec)
	_sort_receipt_frames[trace_id] = {
		"intent_id": receipt["intent_id"], "process_frame": frame,
		"observer_exit_usec": observer_exit, "pre_draw_usec": _fifo_pre_draw_usec,
		"pairs": _sort_pairs.slice(0, _sort_pair_count * PAIR_WIDTH),
		"pair_count": _sort_pair_count, "omitted": _sort_omitted, "unmatched": _sort_unmatched,
		"pre_gate_completions": _sort_pre_gate_completions, "incomplete": incomplete,
	}


func _finish_probe_end() -> void:
	for slot in _sort_targets.size():
		var container := _sort_targets[slot]
		if is_instance_valid(container):
			container.pre_sort_children.disconnect(_sort_begin.bind(slot))
			container.sort_children.disconnect(_sort_end.bind(slot))
	_sort_targets.clear()
	super._finish_probe_end()


func _summarize_sort_receipt_frame(record: Dictionary) -> Dictionary:
	var pairs := record["pairs"] as PackedInt64Array
	var frame := int(record["process_frame"])
	var began := int(record["observer_exit_usec"])
	var ends := int(record["pre_draw_usec"])
	var rows: Dictionary = {}
	var within_window := 0
	var cross_cutoff := 0
	for offset in range(0, pairs.size(), PAIR_WIDTH):
		var slot := pairs[offset]
		var start := pairs[offset + 1]
		var finish := pairs[offset + 2]
		if pairs[offset + 3] != frame or finish <= began or start >= ends:
			continue
		var visible_usec := mini(finish, ends) - maxi(start, began)
		var row := rows.get(slot, {"slot": slot, "pairs": 0, "inclusive_usec": 0, "max_pair_usec": 0}) as Dictionary
		row["pairs"] = int(row["pairs"]) + 1
		row["inclusive_usec"] = int(row["inclusive_usec"]) + visible_usec
		row["max_pair_usec"] = maxi(int(row["max_pair_usec"]), visible_usec)
		rows[slot] = row
		within_window += 1
		cross_cutoff += int(start < began)
	return {
		"intent_id": record["intent_id"], "process_frame": frame,
		"observer_exit_to_pre_draw_usec": ends - began,
		"window_pairs": within_window, "pairs_in_buffer": record["pair_count"],
		"omitted": record["omitted"], "unmatched": record["unmatched"],
		"incomplete": record["incomplete"], "pre_gate_completions": record["pre_gate_completions"],
		"cross_cutoff_pairs": cross_cutoff,
		"containers": rows.values(),
	}


func _finish() -> void:
	if _finished:
		return
	var frames: Array[Dictionary] = []
	var missing: Array[String] = []
	for sample: Dictionary in _finish_samples:
		if not _sort_probe_enabled:
			break
		var record := _sort_receipt_frames.get(int(sample["trace_start"]), {}) as Dictionary
		if record.is_empty() or record["intent_id"] != sample["intent_id"]:
			missing.append(str(sample["intent_id"]))
		else:
			frames.append(_summarize_sort_receipt_frame(record))
			if _chapter_status == "PASS" and (int(record["omitted"]) > 0 or int(record["unmatched"]) > 0 or int(record["incomplete"]) > 0):
				_fail("bounded native Container timing omitted a receipt-frame signal pair")
	if _chapter_status == "PASS" and _sort_probe_enabled and (
		_sort_target_metadata.size() < 18 or frames.is_empty() or not missing.is_empty()
	):
		_fail("native Container timing did not capture all exact Finish receipt frames")
	if not _capture_root.is_empty():
		var report := {
			"schema": "V076FourthMaintenanceFinishContainerSortProfileV1",
			"driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"sort_probe_enabled": _sort_probe_enabled, "targets": _sort_target_metadata,
			"frames": frames, "missing_intent_ids": missing, "pair_limit_per_click": PAIR_LIMIT,
			"limits": "Pair storage begins at the exact accepted observer exit. Inclusive native sort notification spans. Overlapping spans are not exclusive CPU. Timings cover the observed Container allowlist.",
		}
		var encoded := JSON.stringify(report) + "\n"
		var path := _capture_root.path_join("maintenance-finish-native-container-sort.json")
		if FileAccess.file_exists(path) or encoded.to_utf8_buffer().size() > REPORT_LIMIT:
			_fail("bounded native Container timing cannot be persisted")
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("native Container timing path is unavailable")
			else:
				output.store_string(encoded)
				output.close()
	await super._finish()
