extends "res://tests/v076_natural_fourth_finish_queue_topology_capture.gd"

const MAP_COUNTER_SECTIONS := [
	"planet_sceneized_full_sync", "planet_sceneized_dynamic_sync",
	"planet_projection_nodes_immediate", "planet_draw_cpu", "planet_process_total",
]
const MAP_SCREEN_COUNTER_SECTIONS := [
	"v075_combat_map_sync_total", "v075_combat_map_sync_prepare",
	"v075_combat_map_sync_signature", "v075_combat_map_sync_set_map",
]
const MAP_COUNTER_REPORT_LIMIT := 64 * 1024

var _map_counter_enabled := OS.get_cmdline_user_args().has("--loop-finish-map-counters=true")
var _map_counter_view: Node
var _map_counter_backdrop: Node
var _map_counter_view_id := 0
var _map_counter_backdrop_id := 0
var _map_counter_receipts: Dictionary = {}


func _chapter_start_selected() -> bool:
	var started := await super._chapter_start_selected()
	if not started or not _finish_scope:
		return started
	if not _topology_enabled:
		_fail("Finish map counter comparison requires topology in both arms")
		return false
	if not _map_counter_enabled:
		return true
	_map_counter_view = _screen.get_node_or_null(TOPOLOGY_ANCHORS["embedded_map"])
	if is_instance_valid(_map_counter_view):
		_map_counter_backdrop = _map_counter_view.get_node_or_null("BackdropLayer/PlanetGlobeBackdrop")
	if not is_instance_valid(_map_counter_backdrop) or _map_counter_view.get("_v076_motion_cpu_profile_enabled") != true:
		_fail("Finish map counter sources or map CPU profile are unavailable")
		return false
	_map_counter_view_id = _map_counter_view.get_instance_id()
	_map_counter_backdrop_id = _map_counter_backdrop.get_instance_id()
	return true


func _record_early_global_stamp(trace: int, requested_frame: int, enqueue_frame: int, enqueue_usec: int, frame: int, usec: int) -> void:
	super._record_early_global_stamp(trace, requested_frame, enqueue_frame, enqueue_usec, frame, usec)
	if _map_counter_enabled and _topology_trace == trace and not _map_counter_receipts.has(trace):
		_map_counter_receipts[trace] = {"early": _map_counter_snapshot(_topology_start)}


func _capture_tree_event(node: Node, operation: int) -> void:
	var first := _map_counter_enabled and _topology_count == 0
	super._capture_tree_event(node, operation)
	if not first or _topology_count != 1 or not _map_counter_receipts.has(_topology_trace):
		return
	var row := _map_counter_receipts[_topology_trace] as Dictionary
	row["first"] = _map_counter_snapshot(_topology_start + _topology_events[3])
	var parent := node.get_parent()
	row["first_event"] = {
		"operation": operation,
		"node_id": node.get_instance_id(),
		"parent_id": parent.get_instance_id() if is_instance_valid(parent) else 0,
		"parent_layer": str(parent.name) if is_instance_valid(parent) else "",
		"sceneized_kind": str(node.get_meta("sceneized_planet_map_kind", "")),
	}


func _record_phase_stamp(trace_id: int, intent_id: String, mark: String) -> void:
	var closing := _map_counter_enabled and trace_id == _topology_trace and mark == "first_deferred"
	super._record_phase_stamp(trace_id, intent_id, mark)
	if not closing or not _map_counter_receipts.has(trace_id) or not _topology_records.has(trace_id):
		return
	var row := _map_counter_receipts[trace_id] as Dictionary
	row["intent_id"] = intent_id
	row["end"] = _map_counter_snapshot(int((_wide_records[trace_id] as Dictionary)["end_usec"]))


func _map_counter_snapshot(marker_usec: int) -> Dictionary:
	var began := Time.get_ticks_usec()
	if not is_instance_valid(_map_counter_view) or not is_instance_valid(_map_counter_backdrop):
		return {}
	if not _map_counter_view.is_inside_tree() or not _map_counter_backdrop.is_inside_tree():
		return {}
	if _map_counter_view.get_instance_id() != _map_counter_view_id or _map_counter_backdrop.get_instance_id() != _map_counter_backdrop_id:
		return {}
	var map_rows := _map_counter_view.get("_v076_motion_cpu_profile") as Dictionary
	var screen_rows := _screen.get("_v076_projection_section_timings") as Dictionary
	var terrain_rebuilds: Variant = _map_counter_backdrop.get("_terrain_mask_rebuild_count")
	var values := PackedInt64Array()
	if map_rows.is_empty() or screen_rows.is_empty() or not (terrain_rebuilds is int):
		return {}
	for section: String in MAP_COUNTER_SECTIONS:
		if not _map_counter_append_pair(values, map_rows, section, false):
			return {}
	for section: String in MAP_SCREEN_COUNTER_SECTIONS:
		if not _map_counter_append_pair(values, screen_rows, section, true):
			return {}
	values.append(int(terrain_rebuilds))
	return {
		"marker_usec": marker_usec, "observed_usec": began, "read_usec": Time.get_ticks_usec() - began,
		"frame": Engine.get_process_frames(), "values": values,
	}


func _map_counter_append_pair(values: PackedInt64Array, rows: Dictionary, section: String, allow_unrecorded: bool) -> bool:
	if allow_unrecorded and not rows.has(section):
		values.append(0)
		values.append(0)
		return true
	var row := rows.get(section, {}) as Dictionary
	var count: Variant = row.get("count")
	var total: Variant = row.get("total_usec")
	if not (count is int) or not (total is int) or count < 0 or total < 0:
		return false
	values.append(int(count))
	values.append(int(total))
	return true


func _map_counter_failure(row: Dictionary, topology: Dictionary, intent_id: String) -> String:
	if row.get("intent_id") != intent_id or topology.is_empty() or int(topology.get("count", 0)) < 1:
		return "missing same-receipt topology window"
	var event := row.get("first_event", {}) as Dictionary
	var events := topology["events"] as PackedInt64Array
	if event.get("operation") != events[0] or event.get("node_id") != events[1] or event.get("parent_id") != events[2]:
		return "first event identity differs"
	var wide := _wide_records.get(int(row["trace_id"]), {}) as Dictionary
	if wide.is_empty():
		return "missing exact window markers"
	var start := int(wide["start_usec"])
	var stamps := [start, start + events[3], int(wide["end_usec"])]
	var width := (MAP_COUNTER_SECTIONS.size() + MAP_SCREEN_COUNTER_SECTIONS.size()) * 2 + 1
	var previous := PackedInt64Array()
	var index := 0
	for phase: String in ["early", "first", "end"]:
		var sample := row.get(phase, {}) as Dictionary
		if sample.is_empty() or sample.get("frame") != topology["frame"] or sample.get("marker_usec") != stamps[index]:
			return phase + " missing or outside the topology frame"
		var values := sample["values"] as PackedInt64Array
		if values.size() != width or int(sample["observed_usec"]) < stamps[index]:
			return phase + " has invalid counter data"
		for offset in range(previous.size()):
			if values[offset] < previous[offset]:
				return phase + " counter went backwards"
		previous = values
		index += 1
	return ""


func _finish() -> void:
	if _finished:
		return
	var rows: Array[Dictionary] = []
	var failures: Array[String] = []
	if _map_counter_enabled:
		for sample: Dictionary in _finish_samples:
			var trace := int(sample["trace_start"])
			var intent := str(sample["intent_id"])
			var row := _map_counter_receipts.get(trace, {}) as Dictionary
			row["trace_id"] = trace
			var failure := _map_counter_failure(row, _topology_records.get(trace, {}) as Dictionary, intent)
			if not failure.is_empty():
				failures.append(intent + " " + failure)
				continue
			rows.append(row)
		if _chapter_status == "PASS" and (rows.is_empty() or not failures.is_empty() or rows.size() != _map_counter_receipts.size()):
			_fail("Finish map counter capture missed a complete exact window")
	if not _capture_root.is_empty():
		var path := _capture_root.path_join("maintenance-finish-map-counters.json")
		var data := {
			"schema": "V076FinishMapCounterBoundariesV1",
			"driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"counter_capture_enabled": _map_counter_enabled, "chapter_status": _chapter_status,
			"map_instance_id": _map_counter_view_id, "backdrop_instance_id": _map_counter_backdrop_id,
			"map_counter_order": MAP_COUNTER_SECTIONS, "screen_counter_order": MAP_SCREEN_COUNTER_SECTIONS,
			"counter_value_order": ["count", "total_usec"], "last_value": "terrain_mask_rebuild_count",
			"frames": rows, "failures": failures,
			"limits": "Counters record completed calls, can nest and do not measure GPU or descendant draw timing. A call can span the first event.",
		}
		var encoded := JSON.stringify(data) + "\n"
		if FileAccess.file_exists(path) or encoded.to_utf8_buffer().size() > MAP_COUNTER_REPORT_LIMIT:
			_fail("bounded Finish map counter report cannot be persisted")
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				_fail("Finish map counter report path unavailable")
			else:
				file.store_string(encoded)
				file.close()
	await super._finish()

