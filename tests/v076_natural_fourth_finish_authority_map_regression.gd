extends "res://tests/v076_natural_fourth_finish_queue_topology_capture.gd"

const AUTHORITY_MAP_RUNTIME_PATH := "V075RuntimeComposition/V075RuntimeOwner"
const AUTHORITY_MAP_REGION_COUNT := 12
const AUTHORITY_MAP_PREVIEW_REGION_COUNT := 16
const AUTHORITY_MAP_REPORT_LIMIT := 96 * 1024

var _authority_map_view: Node
var _authority_map_backdrop: Node
var _authority_map_instance_id := 0
var _authority_backdrop_instance_id := 0
var _authority_runtime_instance_id := 0
var _authority_map_windows: Dictionary = {}


func _chapter_start_selected() -> bool:
	var started := await super._chapter_start_selected()
	if not started or not _finish_scope or _authority_map_instance_id != 0:
		return started
	if not _topology_enabled or not is_instance_valid(_application) or not is_instance_valid(_runtime):
		_fail("Finish map authority requires the topology probe and actual Main runtime")
		return false
	if _application.get_node_or_null(AUTHORITY_MAP_RUNTIME_PATH) != _runtime or _runtime.get_parent() != _flow:
		_fail("Finish map authority runtime does not match the actual composition")
		return false
	_authority_map_view = _screen.get_node_or_null(TOPOLOGY_ANCHORS["embedded_map"])
	if is_instance_valid(_authority_map_view):
		_authority_map_backdrop = _authority_map_view.get_node_or_null("BackdropLayer/PlanetGlobeBackdrop")
	if not is_instance_valid(_authority_map_backdrop):
		_fail("Finish map authority could not bind the embedded map backdrop")
		return false
	_authority_map_instance_id = _authority_map_view.get_instance_id()
	_authority_backdrop_instance_id = _authority_map_backdrop.get_instance_id()
	_authority_runtime_instance_id = _runtime.get_instance_id()
	return true


func _record_early_global_stamp(trace: int, requested_frame: int, enqueue_frame: int, enqueue_usec: int, frame: int, usec: int) -> void:
	super._record_early_global_stamp(trace, requested_frame, enqueue_frame, enqueue_usec, frame, usec)
	if _topology_trace == trace and not _authority_map_windows.has(trace):
		_authority_map_windows[trace] = {"early": _authority_map_snapshot(_topology_start)}


func _record_phase_stamp(trace_id: int, intent_id: String, mark: String) -> void:
	var closing := trace_id == _topology_trace and mark == "first_deferred"
	super._record_phase_stamp(trace_id, intent_id, mark)
	if not closing or not _authority_map_windows.has(trace_id) or not _wide_records.has(trace_id):
		return
	var row := _authority_map_windows[trace_id] as Dictionary
	row["intent_id"] = intent_id
	row["first_deferred"] = _authority_map_snapshot(int((_wide_records[trace_id] as Dictionary)["end_usec"]))


func _authority_map_snapshot(marker_usec: int) -> Dictionary:
	var began := Time.get_ticks_usec()
	if not is_instance_valid(_authority_map_view) or not is_instance_valid(_authority_map_backdrop) \
			or not is_instance_valid(_runtime) or not is_instance_valid(_application):
		return {}
	if not _authority_map_view.is_inside_tree() or not _authority_map_backdrop.is_inside_tree() \
			or _application.get_node_or_null(AUTHORITY_MAP_RUNTIME_PATH) != _runtime or _runtime.get_parent() != _flow:
		return {}
	var owner := _runtime.get("_map_genesis_receipt") as Dictionary
	var surface := _authority_map_view.get("_v074_authoritative_surface") as Dictionary
	var preview := _screen.get("_preview_receipt") as Dictionary
	var districts := _authority_map_view.get("districts") as Array
	var sceneized := _authority_map_view.get("_sceneized_district_nodes") as Array
	var backdrop := _authority_map_backdrop.get("_payload") as Dictionary
	var owner_ids: Array[String] = []
	owner_ids.assign(owner.get("region_ids", []) as Array)
	var surface_ids: Array[String] = []
	surface_ids.assign(surface.get("region_ids", []) as Array)
	var view_ids: Array[String] = []
	for district_variant: Variant in districts:
		var district := district_variant as Dictionary
		view_ids.append(str(district.get("region_id", "")))
	var live_sceneized := 0
	for district_variant: Variant in sceneized:
		if is_instance_valid(district_variant) and district_variant is Node and (district_variant as Node).is_inside_tree():
			live_sceneized += 1
	return {
		"marker_usec": marker_usec, "observed_usec": began, "frame": Engine.get_process_frames(),
		"map_instance_id": _authority_map_view.get_instance_id(),
		"backdrop_instance_id": _authority_map_backdrop.get_instance_id(),
		"runtime_instance_id": _runtime.get_instance_id(),
		"runtime_fingerprint": str(owner.get("map_fingerprint", "")),
		"runtime_region_count": int(owner.get("region_count", 0)),
		"runtime_region_ids": owner_ids,
		"view_fingerprint": str(_authority_map_view.get("_geometry_fingerprint")),
		"surface_fingerprint": str(surface.get("map_fingerprint", "")),
		"surface_region_ids": surface_ids,
		"view_district_ids": view_ids, "view_district_count": districts.size(),
		"sceneized_district_count": sceneized.size(), "live_sceneized_district_count": live_sceneized,
		"preview_fingerprint": str(preview.get("map_fingerprint", "")),
		"preview_region_count": int(preview.get("region_count", 0)),
		"runtime_preview_count": int(_runtime.get("_map_preview_count")),
		"backdrop_payload_fingerprint": str(backdrop.get("geometry_fingerprint", "")),
		"terrain_texture_fingerprint": str(_authority_map_backdrop.get("_terrain_mask_fingerprint")),
		"terrain_mask_ready": _authority_map_backdrop.get("_terrain_mask_ready") == true,
		"terrain_mask_rebuild_count": int(_authority_map_backdrop.get("_terrain_mask_rebuild_count")),
	}


func _authority_map_snapshot_failure(snapshot: Dictionary, expected_frame: int, expected_usec: int) -> String:
	if snapshot.is_empty() or snapshot["frame"] != expected_frame or snapshot["marker_usec"] != expected_usec \
			or snapshot["observed_usec"] < expected_usec:
		return "missing exact boundary observation"
	if snapshot["map_instance_id"] != _authority_map_instance_id \
			or snapshot["backdrop_instance_id"] != _authority_backdrop_instance_id \
			or snapshot["runtime_instance_id"] != _authority_runtime_instance_id:
		return "embedded map, backdrop or runtime instance changed"
	var owner_key := str(snapshot["runtime_fingerprint"])
	var preview_key := str(snapshot["preview_fingerprint"])
	var owner_ids := snapshot["runtime_region_ids"] as Array
	if owner_key.length() != 64 or not owner_key.is_valid_hex_number(false) \
			or snapshot["runtime_region_count"] != AUTHORITY_MAP_REGION_COUNT or owner_ids.size() != AUTHORITY_MAP_REGION_COUNT:
		return "actual runtime does not own the expected 12-region map"
	if preview_key.length() != 64 or not preview_key.is_valid_hex_number(false) \
			or preview_key == owner_key or snapshot["preview_region_count"] != AUTHORITY_MAP_PREVIEW_REGION_COUNT:
		return "the distinct cached 16-region preview is unavailable"
	if snapshot["view_fingerprint"] != owner_key or snapshot["surface_fingerprint"] != owner_key \
			or snapshot["surface_region_ids"] != owner_ids or snapshot["view_district_ids"] != owner_ids:
		return "live map payload differs from the actual runtime map"
	if snapshot["view_district_count"] != AUTHORITY_MAP_REGION_COUNT \
			or snapshot["sceneized_district_count"] != AUTHORITY_MAP_REGION_COUNT \
			or snapshot["live_sceneized_district_count"] != AUTHORITY_MAP_REGION_COUNT:
		return "embedded view does not contain 12 live sceneized districts"
	if snapshot["backdrop_payload_fingerprint"] != owner_key or snapshot["terrain_texture_fingerprint"] != owner_key \
			or not bool(snapshot["terrain_mask_ready"]) or int(snapshot["terrain_mask_rebuild_count"]) < 1:
		return "terrain backdrop does not retain the ready authoritative mask"
	return ""


func _authority_map_window_failure(row: Dictionary, exact: Dictionary, intent: String) -> String:
	if row.get("intent_id") != intent or exact.get("intent_id") != intent:
		return "missing exact accepted Finish receipt window"
	if exact["frame"] != exact["end_frame"] or int(exact["end_usec"]) <= int(exact["start_usec"]):
		return "Finish marker window is invalid"
	var early := row.get("early", {}) as Dictionary
	var first_deferred := row.get("first_deferred", {}) as Dictionary
	var early_failure := _authority_map_snapshot_failure(early, int(exact["frame"]), int(exact["start_usec"]))
	if not early_failure.is_empty():
		return "early: " + early_failure
	var end_failure := _authority_map_snapshot_failure(first_deferred, int(exact["end_frame"]), int(exact["end_usec"]))
	if not end_failure.is_empty():
		return "first_deferred: " + end_failure
	if early["runtime_fingerprint"] != first_deferred["runtime_fingerprint"] \
			or early["runtime_region_ids"] != first_deferred["runtime_region_ids"] \
			or early["preview_fingerprint"] != first_deferred["preview_fingerprint"]:
		return "runtime or cached preview identity changed across Finish"
	if early["terrain_mask_rebuild_count"] != first_deferred["terrain_mask_rebuild_count"]:
		return "terrain mask rebuilt during the exact stable-map window"
	return ""


func _finish() -> void:
	if _finished:
		return
	var rows: Array[Dictionary] = []
	var failures: Array[String] = []
	var valid := 0
	for sample: Dictionary in _finish_samples:
		var trace := int(sample["trace_start"])
		var intent := str(sample["intent_id"])
		var exact := _wide_records.get(trace, {}) as Dictionary
		var topology := _topology_records.get(trace, {}) as Dictionary
		var row := _authority_map_windows.get(trace, {}) as Dictionary
		var failure := _authority_map_window_failure(row, exact, intent)
		row["trace_id"] = trace
		row["intent_id"] = intent
		row["tree_event_count"] = int(topology.get("count", -1))
		row["window_usec"] = int(topology.get("window_usec", -1))
		row["valid"] = failure.is_empty()
		if failure.is_empty():
			valid += 1
		else:
			row["failure"] = failure
			failures.append(intent + " " + failure)
		rows.append(row)
	if _chapter_status == "PASS" and (valid == 0 or valid != rows.size() or rows.size() != _authority_map_windows.size()):
		_fail("Finish map authority regression did not cover every accepted receipt")
	if not _capture_root.is_empty():
		var path := _capture_root.path_join("maintenance-finish-authority-map-regression.json")
		var data := {
			"schema": "V076FinishAuthorityMapRegressionV1",
			"driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"chapter_status": _chapter_status, "observed_receipt_count": rows.size(),
			"valid_receipt_count": valid, "frames": rows, "failures": failures,
			"limits": "Two exact same-frame boundaries verify the actual owner, embedded map and backdrop identities. This test does not sample the intervals between Finish receipts.",
		}
		var encoded := JSON.stringify(data) + "\n"
		if FileAccess.file_exists(path) or encoded.to_utf8_buffer().size() > AUTHORITY_MAP_REPORT_LIMIT:
			_fail("bounded Finish authority map regression report cannot be persisted")
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				_fail("Finish authority map regression report path unavailable")
			else:
				file.store_string(encoded)
				file.close()
	await super._finish()
