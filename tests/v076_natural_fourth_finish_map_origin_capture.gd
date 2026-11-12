extends "res://tests/v076_natural_fourth_finish_terrain_timing_capture.gd"

const MAP_ORIGIN_REPORT_LIMIT := 96 * 1024
const MAP_ORIGIN_RUNTIME_PATH := "V075RuntimeComposition/V075RuntimeOwner"

var _map_origin_enabled := OS.get_cmdline_user_args().has("--loop-finish-map-origin=true")
var _map_origin_windows: Dictionary = {}
var _map_origin_latest_receipts: Dictionary = {}


func _chapter_start_selected() -> bool:
	var started := await super._chapter_start_selected()
	if not started or not _finish_scope or not _map_origin_enabled:
		return started
	if not _terrain_timing_capture or not is_instance_valid(_application) or not is_instance_valid(_runtime):
		_fail("Finish map origin requires the exact terrain probe and actual Main runtime")
		return false
	if _application.get_node_or_null(MAP_ORIGIN_RUNTIME_PATH) != _runtime or _runtime.get_parent() != _flow:
		_fail("Finish map origin runtime path or Flow owner differs")
		return false
	return true


func _loop_on_receipt(receipt: Dictionary) -> void:
	super._loop_on_receipt(receipt)
	if not _map_origin_enabled or receipt.get("accepted") != true:
		return
	var kind := str(receipt.get("intent_kind", ""))
	if kind not in ["map.preview", "new_game.start"]:
		return
	var source := receipt.get("map_genesis_receipt", {}) as Dictionary
	if source.is_empty():
		source = receipt
	_map_origin_latest_receipts[kind] = {
		"intent_id": str(receipt.get("intent_id", "")),
		"observed_usec": Time.get_ticks_usec(), "frame": Engine.get_process_frames(),
		"runtime_instance_id": _runtime.get_instance_id() if is_instance_valid(_runtime) else 0,
		"identity": _map_origin_identity(source),
	}


func _record_early_global_stamp(trace: int, requested_frame: int, enqueue_frame: int, enqueue_usec: int, frame: int, usec: int) -> void:
	super._record_early_global_stamp(trace, requested_frame, enqueue_frame, enqueue_usec, frame, usec)
	if _map_origin_enabled and _topology_trace == trace and not _map_origin_windows.has(trace):
		_map_origin_windows[trace] = {"early": _map_origin_snapshot(_topology_start)}


func _capture_tree_event(node: Node, operation: int) -> void:
	var first := _map_origin_enabled and _topology_count == 0
	super._capture_tree_event(node, operation)
	if first and _topology_count == 1 and _map_origin_windows.has(_topology_trace):
		var row := _map_origin_windows[_topology_trace] as Dictionary
		row["first"] = _map_origin_snapshot(_topology_start + _topology_events[3])


func _record_phase_stamp(trace_id: int, intent_id: String, mark: String) -> void:
	var closing := _map_origin_enabled and trace_id == _topology_trace and mark == "first_deferred"
	super._record_phase_stamp(trace_id, intent_id, mark)
	if not closing or not _map_origin_windows.has(trace_id) or not _wide_records.has(trace_id):
		return
	var row := _map_origin_windows[trace_id] as Dictionary
	row["intent_id"] = intent_id
	row["trace_id"] = trace_id
	row["end"] = _map_origin_snapshot(int((_wide_records[trace_id] as Dictionary)["end_usec"]))


func _map_origin_identity(source: Dictionary) -> Dictionary:
	var region_count := int(source.get("region_count", -1))
	var region_ids: Variant = source.get("region_ids")
	if region_ids is Array and region_count < 0:
		region_count = (region_ids as Array).size()
	return {
		"map_fingerprint": str(source.get("map_fingerprint", "")),
		"map_id": str(source.get("map_id", "")),
		"map_seed": int(source.get("map_seed", -1)), "region_count": region_count,
		"batch_number": int(source.get("batch_number", -1)),
		"phase": str(source.get("phase", "")), "match_started": source.get("match_started", null),
	}


func _map_origin_snapshot(marker_usec: int) -> Dictionary:
	var began := Time.get_ticks_usec()
	if not is_instance_valid(_map_counter_view) or not is_instance_valid(_map_counter_backdrop) \
			or not is_instance_valid(_screen) or not is_instance_valid(_runtime) or not is_instance_valid(_flow):
		return {}
	if not _map_counter_view.is_inside_tree() or not _map_counter_backdrop.is_inside_tree() \
			or _runtime.get_parent() != _flow or _application.get_node_or_null(MAP_ORIGIN_RUNTIME_PATH) != _runtime:
		return {}
	var backdrop := _map_counter_backdrop.get("_payload") as Dictionary
	var surface := _map_counter_view.get("_v074_authoritative_surface") as Dictionary
	var districts := _map_counter_view.get("districts") as Array
	var sceneized := _map_counter_view.get("_sceneized_district_nodes") as Array
	var screen_flow := _screen.get("_flow") as Node
	var capture := {
		"marker_usec": marker_usec, "observed_usec": began, "frame": Engine.get_process_frames(),
		"main_instance_id": _application.get_instance_id(),
		"map_instance_id": _map_counter_view.get_instance_id(),
		"backdrop_instance_id": _map_counter_backdrop.get_instance_id(),
		"screen_instance_id": _screen.get_instance_id(),
		"flow_instance_id": _flow.get_instance_id(),
		"screen_flow_instance_id": screen_flow.get_instance_id() if is_instance_valid(screen_flow) else 0,
		"runtime_instance_id": _runtime.get_instance_id(),
		"runtime_preview_count": int(_runtime.get("_map_preview_count")),
		"runtime_genesis": _map_origin_identity(_runtime.get("_map_genesis_receipt") as Dictionary),
		"screen_parent": _map_origin_identity(_screen.get("_snapshot") as Dictionary),
		"screen_v075": _map_origin_identity(_screen.get("_v075_snapshot") as Dictionary),
		"screen_preview": _map_origin_identity(_screen.get("_preview_receipt") as Dictionary),
		"map_surface": _map_origin_identity(surface),
		"map_geometry_fingerprint": str(_map_counter_view.get("_geometry_fingerprint")),
		"map_district_count": districts.size(), "map_sceneized_district_count": sceneized.size(),
		"backdrop_payload_fingerprint": str(backdrop.get("geometry_fingerprint", "")),
		"backdrop_texture_fingerprint": str(_map_counter_backdrop.get("_terrain_mask_fingerprint")),
		"latest_accepted_receipts": _map_origin_latest_receipts.duplicate(),
	}
	capture["read_usec"] = Time.get_ticks_usec() - began
	return capture


func _map_origin_failure(row: Dictionary, counters: Dictionary, intent: String) -> String:
	if row.get("intent_id") != intent or counters.get("intent_id") != intent:
		return "missing exact map origin window"
	var early := row.get("early", {}) as Dictionary
	for phase: String in ["early", "first", "end"]:
		var sample := row.get(phase, {}) as Dictionary
		var marker := counters.get(phase, {}) as Dictionary
		if sample.is_empty() or marker.is_empty() or sample["marker_usec"] != marker["marker_usec"] \
				or sample["frame"] != marker["frame"] or sample["observed_usec"] < sample["marker_usec"]:
			return phase + " map origin marker differs"
		for key: String in ["main_instance_id", "map_instance_id", "backdrop_instance_id", "screen_instance_id", "flow_instance_id", "runtime_instance_id"]:
			if sample[key] != early[key] or sample[key] <= 0:
				return phase + " map origin instance differs: " + key
		if sample["map_instance_id"] != _map_counter_view_id or sample["backdrop_instance_id"] != _map_counter_backdrop_id:
			return phase + " did not use the exact embedded map and backdrop"
	return ""


func _map_origin_key_matches(sample: Dictionary, requested: String) -> Array[String]:
	var matches: Array[String] = []
	for label: String in ["runtime_genesis", "screen_parent", "screen_v075", "screen_preview", "map_surface"]:
		if (sample[label] as Dictionary)["map_fingerprint"] == requested:
			matches.append(label)
	return matches


func _finish() -> void:
	if _finished:
		return
	var rows: Array[Dictionary] = []
	var failures: Array[String] = []
	if _map_origin_enabled:
		for sample: Dictionary in _finish_samples:
			var trace := int(sample["trace_start"])
			var intent := str(sample["intent_id"])
			var row := _map_origin_windows.get(trace, {}) as Dictionary
			var counters := _map_counter_receipts.get(trace, {}) as Dictionary
			var failure := _map_origin_failure(row, counters, intent)
			if not failure.is_empty():
				failures.append(intent + " " + failure)
				continue
			var terrain := _terrain_timing_first_rows.get(trace, {}) as Dictionary
			var timing := terrain.get("timing", {}) as Dictionary
			var requested := str(timing.get("requested_fingerprint", ""))
			if requested.is_empty():
				failures.append(intent + " missing requested terrain identity")
				continue
			var matches: Dictionary = {}
			for phase: String in ["early", "first", "end"]:
				matches[phase] = _map_origin_key_matches(row[phase] as Dictionary, requested)
			row["previous_terrain_fingerprint"] = str(timing.get("previous_fingerprint", ""))
			row["requested_terrain_fingerprint"] = requested
			row["requested_key_matches"] = matches
			row["setter_attribution"] = "unresolved_by_boundary_snapshots"
			rows.append(row)
		if _chapter_status == "PASS" and (rows.is_empty() or rows.size() != _map_origin_windows.size() or not failures.is_empty()):
			_fail("Finish map origin missed an exact sampled window")
	if not _capture_root.is_empty():
		var path := _capture_root.path_join("maintenance-finish-map-origin.json")
		var data := {
			"schema": "V076FinishMapOriginBoundariesV1",
			"driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"origin_capture_enabled": _map_origin_enabled, "chapter_status": _chapter_status,
			"frames": rows, "failures": failures,
			"limits": "Identity matches do not establish setter call lineage. Receipt observations are limited to accepted preview and new-game signals seen by the inherited test observer.",
		}
		var encoded := JSON.stringify(data) + "\n"
		if FileAccess.file_exists(path) or encoded.to_utf8_buffer().size() > MAP_ORIGIN_REPORT_LIMIT:
			_fail("bounded Finish map origin report cannot be persisted")
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				_fail("Finish map origin report path unavailable")
			else:
				file.store_string(encoded)
				file.close()
	await super._finish()
