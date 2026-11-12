extends "res://tests/v076_natural_fourth_finish_process_order_capture.gd"

const TARGET_LIMIT := 4096
const PAIR_LIMIT := 1024
const PAIR_WIDTH := 3
const REPORT_LIMIT := 256 * 1024

var _wide_enabled := OS.get_cmdline_user_args().has("--loop-finish-wide-sort=true")
var _wide_installed := false
var _wide_targets: Dictionary = {}
var _wide_audits: Array[Dictionary] = []
var _wide_open: Dictionary = {}
var _wide_pairs := PackedInt64Array()
var _wide_records: Dictionary = {}
var _wide_trace := -1
var _wide_start_usec := 0
var _wide_frame := -1
var _wide_pair_count := 0
var _wide_unmatched := 0
var _wide_omitted := 0
var _wide_tree_hooks := 0
var _wide_tree_hook_usec := 0
var _wide_peak_targets := 0
var _wide_bind_failures := 0


func _chapter_start_selected() -> bool:
	var started := await super._chapter_start_selected()
	if not started or not _wide_enabled or not _finish_scope or not _wide_audits.is_empty():
		return started
	if not _early_global_enabled or not _late_process_enabled or not _phase_probe_enabled:
		_fail("wide Container timing requires all exact Finish queue markers")
		return false
	_wide_pairs.resize(PAIR_LIMIT * PAIR_WIDTH)
	node_added.connect(_wide_node_added)
	node_removed.connect(_wide_node_removed)
	_wide_installed = true
	_wide_audits.append(_wide_audit("setup", true))
	return true


func _wide_audit(stage: String, bind_existing: bool) -> Dictionary:
	var stack: Array[Node] = [root]
	var containers := 0
	var missing := 0
	while not stack.is_empty():
		var node := stack.pop_back() as Node
		stack.append_array(node.get_children(true))
		if node is Container:
			containers += 1
			if bind_existing:
				_wide_bind(node as Container)
			missing += int(not _wide_targets.has(node.get_instance_id()))
	return {"stage": stage, "live_containers": containers, "bound_containers": _wide_targets.size(), "missing": missing}


func _wide_bind(container: Container) -> void:
	var id := container.get_instance_id()
	if _wide_targets.has(id):
		return
	if _wide_targets.size() >= TARGET_LIMIT:
		_wide_bind_failures += 1
		return
	var begin := _wide_begin.bind(id)
	var end := _wide_end.bind(id)
	if container.pre_sort_children.connect(begin) != OK:
		_wide_bind_failures += 1
		return
	if container.sort_children.connect(end) != OK:
		container.pre_sort_children.disconnect(begin)
		_wide_bind_failures += 1
		return
	_wide_targets[id] = weakref(container)
	_wide_peak_targets = maxi(_wide_peak_targets, _wide_targets.size())


func _wide_unbind(container: Container, id: int) -> void:
	container.pre_sort_children.disconnect(_wide_begin.bind(id))
	container.sort_children.disconnect(_wide_end.bind(id))
	_wide_targets.erase(id)


func _wide_node_added(node: Node) -> void:
	if not node is Container:
		return
	var began := Time.get_ticks_usec() if _wide_trace >= 0 else 0
	_wide_bind(node as Container)
	_wide_measure_tree_hook(began)


func _wide_node_removed(node: Node) -> void:
	if not node is Container:
		return
	var id := node.get_instance_id()
	if not _wide_targets.has(id):
		return
	var began := Time.get_ticks_usec() if _wide_trace >= 0 else 0
	if _wide_open.erase(id):
		_wide_unmatched += 1
	_wide_unbind(node as Container, id)
	_wide_measure_tree_hook(began)


func _wide_measure_tree_hook(began: int) -> void:
	if began > 0:
		_wide_tree_hooks += 1
		_wide_tree_hook_usec += Time.get_ticks_usec() - began


func _wide_begin(id: int) -> void:
	if _wide_trace < 0:
		return
	var now := Time.get_ticks_usec()
	if _wide_open.has(id):
		_wide_unmatched += 1
	_wide_open[id] = now


func _wide_end(id: int) -> void:
	if _wide_trace < 0:
		return
	var now := Time.get_ticks_usec()
	var began := int(_wide_open.get(id, 0))
	_wide_open.erase(id)
	if began == 0:
		_wide_unmatched += 1
		return
	if _wide_pair_count >= PAIR_LIMIT:
		_wide_omitted += 1
		return
	var offset := _wide_pair_count * PAIR_WIDTH
	_wide_pairs[offset] = id
	_wide_pairs[offset + 1] = began
	_wide_pairs[offset + 2] = now
	_wide_pair_count += 1


func _record_early_global_stamp(trace: int, requested_frame: int, enqueue_frame: int, enqueue_usec: int, frame: int, usec: int) -> void:
	super._record_early_global_stamp(trace, requested_frame, enqueue_frame, enqueue_usec, frame, usec)
	if not _wide_installed or not _early_global_receipts.has(trace) or _wide_records.has(trace):
		return
	if _wide_trace >= 0:
		_fail("overlapping wide Container sort windows")
		return
	var mark := _early_global_receipts[trace] as Dictionary
	_wide_trace = trace
	_wide_start_usec = int(mark["usec"])
	_wide_frame = int(mark["frame"])
	_wide_pair_count = 0
	_wide_unmatched = 0
	_wide_omitted = 0
	_wide_tree_hooks = 0
	_wide_tree_hook_usec = 0


func _record_phase_stamp(trace_id: int, intent_id: String, mark: String) -> void:
	super._record_phase_stamp(trace_id, intent_id, mark)
	if trace_id != _wide_trace or mark != "first_deferred":
		return
	_wide_trace = -1
	var phase := _phase_receipts[trace_id] as Dictionary
	var stamp := (phase["stamps"] as Dictionary)["first_deferred"] as Dictionary
	_wide_records[trace_id] = {
		"intent_id": intent_id, "frame": _wide_frame, "end_frame": int(stamp["frame"]),
		"start_usec": _wide_start_usec, "end_usec": int(stamp["usec"]),
		"pair_count": _wide_pair_count, "pairs": _wide_pairs.slice(0, _wide_pair_count * PAIR_WIDTH),
		"unmatched": _wide_unmatched + _wide_open.size(), "omitted": _wide_omitted,
		"tree_hooks": _wide_tree_hooks, "tree_hook_usec": _wide_tree_hook_usec,
	}
	_wide_open.clear()


func _finish_probe_end() -> void:
	if _wide_installed:
		_wide_audits.append(_wide_audit("teardown", false))
		node_added.disconnect(_wide_node_added)
		node_removed.disconnect(_wide_node_removed)
		for id: int in _wide_targets.keys():
			var container := (_wide_targets[id] as WeakRef).get_ref() as Container
			if is_instance_valid(container):
				_wide_unbind(container, id)
		_wide_targets.clear()
		_wide_installed = false
	super._finish_probe_end()


func _wide_summary(record: Dictionary) -> Dictionary:
	var pairs := record["pairs"] as PackedInt64Array
	var window_start := int(record["start_usec"])
	var window_end := int(record["end_usec"])
	var spans: Array[Vector2i] = []
	var summed := 0
	var longest := 0
	var invalid := 0
	for offset in range(0, pairs.size(), PAIR_WIDTH):
		var began := pairs[offset + 1] - window_start
		var ended := pairs[offset + 2] - window_start
		if began < 0 or ended < began or ended > window_end - window_start:
			invalid += 1
			continue
		spans.append(Vector2i(began, ended))
		summed += ended - began
		longest = maxi(longest, ended - began)
	spans.sort_custom(func(left: Vector2i, right: Vector2i) -> bool: return left.x < right.x)
	var union := 0
	var covered_until := 0
	for span: Vector2i in spans:
		union += maxi(0, span.y - maxi(covered_until, span.x))
		covered_until = maxi(covered_until, span.y)
	return {
		"intent_id": record["intent_id"], "frame": record["frame"], "end_frame": record["end_frame"],
		"window_usec": window_end - window_start, "pairs": record["pair_count"], "pairs_id_start_end": pairs,
		"summed_usec": summed, "union_usec": union, "longest_usec": longest,
		"invalid": invalid, "unmatched": record["unmatched"], "omitted": record["omitted"],
		"tree_hooks": record["tree_hooks"], "tree_hook_usec": record["tree_hook_usec"],
	}


func _finish() -> void:
	if _finished:
		return
	if _wide_installed:
		_finish_probe_end()
	var frames: Array[Dictionary] = []
	var failures: Array[String] = []
	if _wide_enabled:
		if _wide_bind_failures > 0 or _wide_audits.size() != 2:
			failures.append("incomplete Container coverage")
		for audit: Dictionary in _wide_audits:
			if int(audit["missing"]) > 0 or audit["live_containers"] != audit["bound_containers"]:
				failures.append("Container coverage differs at " + str(audit["stage"]))
		for sample: Dictionary in _finish_samples:
			var id := str(sample["intent_id"])
			var record := _wide_records.get(int(sample["trace_start"]), {}) as Dictionary
			if record.is_empty() or record.get("intent_id") != id:
				failures.append(id + " missing exact sort window")
				continue
			var row := _wide_summary(record)
			frames.append(row)
			if row["frame"] != row["end_frame"] or row["window_usec"] <= 0 \
					or row["invalid"] > 0 or row["unmatched"] > 0 or row["omitted"] > 0:
				failures.append(id + " incomplete sort pairs")
		if _chapter_status == "PASS" and (frames.is_empty() or not failures.is_empty()):
			_fail("wide native Container timing failed exact window or coverage checks")
	if not _capture_root.is_empty():
		var path := _capture_root.path_join("maintenance-finish-wide-container-sort.json")
		var data := {
			"schema": "V076FourthMaintenanceFinishWideContainerSortV1",
			"driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"wide_enabled": _wide_enabled, "audits": _wide_audits, "peak_targets": _wide_peak_targets,
			"binding_failures": _wide_bind_failures, "frames": frames, "failures": failures,
			"limits": "Wall union of live Container pre_sort_children to sort_children signals. Excludes work outside those signal brackets.",
		}
		var encoded := JSON.stringify(data) + "\n"
		if FileAccess.file_exists(path) or encoded.to_utf8_buffer().size() > REPORT_LIMIT:
			_fail("bounded wide Container timing cannot be persisted")
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				_fail("wide Container timing path unavailable")
			else:
				file.store_string(encoded)
				file.close()
	await super._finish()
