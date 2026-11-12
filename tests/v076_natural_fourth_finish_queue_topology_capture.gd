extends "res://tests/v076_natural_fourth_finish_wide_container_sort_capture.gd"

const TOPOLOGY_DOCK_ROWS := "RootMargin/Shell/DockPanel/DockMargin/DockRows"
const TOPOLOGY_BOARD := "RootMargin/Shell/TableArea/PlanetBoard"
const TOPOLOGY_STAGE := TOPOLOGY_BOARD + "/PlanetRows/PlanetStageViewport"
const TOPOLOGY_ANCHORS := {
	"hand": TOPOLOGY_DOCK_ROWS + "/DockBody/HandScroll/HandRail",
	"queue": TOPOLOGY_DOCK_ROWS + "/DockBody/QueuePanel/QueueRows/QueueScroll/QueueRail",
	"dock": TOPOLOGY_DOCK_ROWS,
	"assets": TOPOLOGY_DOCK_ROWS + "/DockHeader/AssetRail",
	"track": "RootMargin/Shell/TrackPanel/TrackMargin/TrackRows/TrackScroll/TrackRail",
	"board": TOPOLOGY_BOARD,
	"arrangement": TOPOLOGY_STAGE + "/CentralPublicActionArrangement",
	"embedded_map": TOPOLOGY_STAGE + "/MapHost/PlanetMapView",
	"fullscreen_map": TOPOLOGY_BOARD + "/PlanetFullscreenLayer/PlanetFullscreenOverlay/MapMargin/MapPanel/FullscreenMapView",
	"roster": "RootMargin/Shell/TableArea/RosterPanel/RosterMargin/RosterRows/RosterGrid",
}
const TOPOLOGY_EVENT_LIMIT := 2048
const TOPOLOGY_EVENT_WIDTH := 5
const TOPOLOGY_OUTPUT_LIMIT := 768 * 1024

var _topology_enabled := OS.get_cmdline_user_args().has("--loop-finish-topology=true")
var _topology_anchor_ids: Dictionary = {}
var _topology_events := PackedInt64Array()
var _topology_records: Dictionary = {}
var _topology_trace := -1
var _topology_start := 0
var _topology_count := 0
var _topology_omitted := 0
var _topology_capture_usec := 0
var _shadow_trace := -1
var _shadow_frame := -1
var _shadow_begins: Dictionary = {}
var _shadow_pairs := 0
var _shadow_unmatched := 0


func _chapter_start_selected() -> bool:
	var started := await super._chapter_start_selected()
	if not started or not _topology_enabled or not _finish_scope or not _topology_anchor_ids.is_empty():
		return started
	if not _wide_enabled or not _early_global_enabled:
		_fail("Finish topology capture requires both exact global and Container probes")
		return false
	_topology_events.resize(TOPOLOGY_EVENT_LIMIT * TOPOLOGY_EVENT_WIDTH)
	_topology_anchor_ids[_screen.get_instance_id()] = "screen"
	for key: String in TOPOLOGY_ANCHORS:
		var node := _screen.get_node_or_null(TOPOLOGY_ANCHORS[key])
		if is_instance_valid(node):
			_topology_anchor_ids[node.get_instance_id()] = key
	for key: String in ["hand", "queue", "track", "board", "arrangement", "embedded_map", "fullscreen_map"]:
		if not _topology_anchor_ids.values().has(key):
			_fail("Finish topology anchor unavailable: " + key)
			return false
	return true


func _wide_node_added(node: Node) -> void:
	super._wide_node_added(node)
	if _topology_trace >= 0:
		_capture_tree_event(node, 1)


func _wide_node_removed(node: Node) -> void:
	super._wide_node_removed(node)
	if _topology_trace >= 0:
		_capture_tree_event(node, -1)


func _capture_tree_event(node: Node, operation: int) -> void:
	if _topology_count >= TOPOLOGY_EVENT_LIMIT:
		_topology_omitted += 1
		return
	var began := Time.get_ticks_usec()
	var parent := node.get_parent()
	var offset := _topology_count * TOPOLOGY_EVENT_WIDTH
	_topology_events[offset] = operation
	_topology_events[offset + 1] = node.get_instance_id()
	_topology_events[offset + 2] = parent.get_instance_id() if is_instance_valid(parent) else 0
	_topology_events[offset + 3] = began - _topology_start
	_topology_events[offset + 4] = int(node is Container)
	_topology_count += 1
	_topology_capture_usec += Time.get_ticks_usec() - began


func _record_early_global_stamp(trace: int, requested_frame: int, enqueue_frame: int, enqueue_usec: int, frame: int, usec: int) -> void:
	super._record_early_global_stamp(trace, requested_frame, enqueue_frame, enqueue_usec, frame, usec)
	if not _topology_enabled or _wide_trace != trace or _topology_records.has(trace):
		return
	_topology_trace = trace
	_topology_start = _wide_start_usec
	_topology_count = 0
	_topology_omitted = 0
	_topology_capture_usec = 0


func _record_phase_stamp(trace_id: int, intent_id: String, mark: String) -> void:
	super._record_phase_stamp(trace_id, intent_id, mark)
	if trace_id != _topology_trace or mark != "first_deferred":
		return
	_topology_trace = -1
	var exact := _wide_records[trace_id] as Dictionary
	var events := _topology_events.slice(0, _topology_count * TOPOLOGY_EVENT_WIDTH)
	var parents: Dictionary = {}
	var container_events := 0
	for offset in range(0, events.size(), TOPOLOGY_EVENT_WIDTH):
		var parent_id := events[offset + 2]
		if not parents.has(parent_id):
			parents[parent_id] = _topology_parent_identity(parent_id)
		container_events += events[offset + 4]
	_topology_records[trace_id] = {
		"intent_id": intent_id, "frame": exact["frame"], "end_frame": exact["end_frame"],
		"window_usec": int(exact["end_usec"]) - _topology_start,
		"count": _topology_count, "omitted": _topology_omitted, "capture_usec": _topology_capture_usec,
		"container_events": container_events, "container_hooks": exact["tree_hooks"],
		"events": events, "parent_identities": parents,
	}
	_shadow_trace = trace_id
	_shadow_frame = int(exact["end_frame"])
	_shadow_pairs = 0
	_shadow_unmatched = 0
	_shadow_begins.clear()


func _topology_parent_identity(parent_id: int) -> Dictionary:
	if parent_id <= 0:
		return {"anchor": "outside_screen", "live": false}
	var parent := instance_from_id(parent_id) as Node
	if not is_instance_valid(parent):
		return {"anchor": str(_topology_anchor_ids.get(parent_id, "unavailable")), "live": false}
	var origin := parent
	while is_instance_valid(parent) and not _topology_anchor_ids.has(parent.get_instance_id()):
		parent = parent.get_parent()
	return {
		"anchor": str(_topology_anchor_ids[parent.get_instance_id()]) if is_instance_valid(parent) else "outside_screen",
		"live": true, "class": origin.get_class(), "scene": origin.scene_file_path,
	}


func _wide_begin(id: int) -> void:
	super._wide_begin(id)
	if _shadow_trace < 0:
		return
	if _shadow_begins.has(id):
		_shadow_unmatched += 1
	_shadow_begins[id] = true


func _wide_end(id: int) -> void:
	super._wide_end(id)
	if _shadow_trace >= 0:
		if _shadow_begins.erase(id):
			_shadow_pairs += 1
		else:
			_shadow_unmatched += 1


func _fifo_trace_on_pre_draw() -> void:
	super._fifo_trace_on_pre_draw()
	if _shadow_trace < 0:
		return
	var row := _topology_records[_shadow_trace] as Dictionary
	row["shadow_frame"] = Engine.get_process_frames()
	row["shadow_expected_frame"] = _shadow_frame
	row["shadow_sort_pairs"] = _shadow_pairs
	row["shadow_unmatched"] = _shadow_unmatched + _shadow_begins.size()
	_shadow_trace = -1
	_shadow_begins.clear()


func _finish() -> void:
	if _finished:
		return
	var failures: Array[String] = []
	var rows: Array[Dictionary] = []
	if _topology_enabled:
		for sample: Dictionary in _finish_samples:
			var id := str(sample["intent_id"])
			var row := _topology_records.get(int(sample["trace_start"]), {}) as Dictionary
			if row.is_empty() or row.get("intent_id") != id:
				failures.append(id + " missing exact topology window")
				continue
			rows.append(row)
			if row["frame"] != row["end_frame"] or row["window_usec"] <= 0 or row["omitted"] > 0 \
					or row["container_events"] != row["container_hooks"] or row.get("shadow_frame") != row["end_frame"]:
				failures.append(id + " topology, Container count or shadow frame differs")
		if _chapter_status == "PASS" and (rows.is_empty() or not failures.is_empty()):
			_fail("Finish topology capture missed an exact live SceneTree window")
	if not _capture_root.is_empty():
		var path := _capture_root.path_join("maintenance-finish-queue-topology.json")
		var data := {
			"schema": "V076FinishGlobalQueueTopologyV1",
			"driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"topology_enabled": _topology_enabled, "anchors": _topology_anchor_ids,
			"frames": rows, "failures": failures,
			"event_fields": ["operation", "instance_id", "parent_id", "elapsed_usec", "container"],
			"limits": "Topology events identify tree changes. Construction and readiness CPU can occur outside those hooks.",
		}
		var encoded := JSON.stringify(data) + "\n"
		if FileAccess.file_exists(path) or encoded.to_utf8_buffer().size() > TOPOLOGY_OUTPUT_LIMIT:
			_fail("bounded Finish queue topology cannot be persisted")
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				_fail("Finish queue topology path unavailable")
			else:
				file.store_string(encoded)
				file.close()
	await super._finish()
