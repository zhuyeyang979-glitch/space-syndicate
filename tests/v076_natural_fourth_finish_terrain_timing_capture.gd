extends "res://tests/v076_natural_fourth_finish_map_counter_capture.gd"

const TERRAIN_TIMING_OUTCOME := "rebuilt"
const TERRAIN_TIMING_OUTPUT_LIMIT := 48 * 1024
const TERRAIN_TIMING_NUMBER_FIELDS := [
	"began_usec", "finished_usec", "sample_count", "normalized_sample_count",
	"normalize_usec", "rasterize_usec", "upload_usec",
]

var _terrain_timing_capture := OS.get_cmdline_user_args().has("--loop-finish-terrain-timing=true")
var _terrain_timing_first_rows: Dictionary = {}


func _chapter_start_selected() -> bool:
	var started := await super._chapter_start_selected()
	if not started or not _finish_scope or not _terrain_timing_capture:
		return started
	if not _map_counter_enabled or not is_instance_valid(_map_counter_backdrop):
		_fail("Finish terrain timing requires the exact embedded-map counter probe")
		return false
	if _map_counter_backdrop.get("_terrain_mask_timing_enabled") != true:
		_fail("Finish terrain timing requires the backdrop CPU timing profile")
		return false
	return true


func _capture_tree_event(node: Node, operation: int) -> void:
	var first := _terrain_timing_capture and _topology_count == 0
	super._capture_tree_event(node, operation)
	if not first or _topology_count != 1 or _terrain_timing_first_rows.has(_topology_trace):
		return
	var began := Time.get_ticks_usec()
	if not is_instance_valid(_map_counter_backdrop) or not _map_counter_backdrop.is_inside_tree():
		return
	var timing_rows := _map_counter_backdrop.get("_terrain_mask_timing_rows") as Array
	if timing_rows.is_empty() or not (timing_rows.back() is Dictionary):
		return
	# The existing texture build returns before the first tree event. Copy only
	# its latest completed timing row while this exact backdrop is still live.
	var timing := (timing_rows.back() as Dictionary).duplicate()
	_terrain_timing_first_rows[_topology_trace] = {
		"backdrop_instance_id": _map_counter_backdrop.get_instance_id(),
		"marker_usec": _topology_start + _topology_events[3],
		"observed_usec": began, "read_usec": Time.get_ticks_usec() - began,
		"timing": timing,
	}


func _terrain_timing_failure(observation: Dictionary, counters: Dictionary, intent: String) -> String:
	if observation.is_empty() or counters.get("intent_id") != intent:
		return "missing first-event terrain witness"
	if observation["backdrop_instance_id"] != _map_counter_backdrop_id:
		return "terrain witness backdrop changed"
	var early := counters.get("early", {}) as Dictionary
	var first := counters.get("first", {}) as Dictionary
	var end := counters.get("end", {}) as Dictionary
	if early.is_empty() or first.is_empty() or end.is_empty():
		return "incomplete map counter markers"
	var event := counters.get("first_event", {}) as Dictionary
	if event.get("operation") != -1 or event.get("parent_layer") != "DistrictLayer" or event.get("sceneized_kind") != "district_polygon":
		return "first topology event is not the district polygon removal"
	if observation["marker_usec"] != first["marker_usec"] or int(observation["observed_usec"]) < int(first["marker_usec"]):
		return "terrain witness differs from first-event marker"
	var early_values := early["values"] as PackedInt64Array
	var first_values := first["values"] as PackedInt64Array
	var end_values := end["values"] as PackedInt64Array
	var count_index := early_values.size() - 1
	if count_index < 0 or first_values.size() != early_values.size() or end_values.size() != early_values.size():
		return "terrain rebuild counters unavailable"
	if first_values[count_index] - early_values[count_index] != 1 or end_values[count_index] != first_values[count_index]:
		return "expected one completed terrain rebuild before the first event"
	var timing := observation["timing"] as Dictionary
	for key: String in TERRAIN_TIMING_NUMBER_FIELDS:
		if not (timing.get(key) is int) or int(timing[key]) < 0:
			return "invalid terrain timing field " + key
	var started := int(timing["began_usec"])
	var finished := int(timing["finished_usec"])
	var normalize_usec := int(timing["normalize_usec"])
	var rasterize_usec := int(timing["rasterize_usec"])
	var upload_usec := int(timing["upload_usec"])
	if started < int(early["marker_usec"]) or finished > int(first["marker_usec"]) or finished <= started:
		return "terrain rebuild falls outside the early-to-first window"
	if normalize_usec + rasterize_usec + upload_usec > finished - started:
		return "terrain timing stages exceed their enclosing span"
	if timing["normalized_sample_count"] <= 0 or timing["normalized_sample_count"] > timing["sample_count"]:
		return "invalid terrain sample counts"
	var previous := str(timing.get("previous_fingerprint", ""))
	var requested := str(timing.get("requested_fingerprint", ""))
	var terrain_input_digest := str(timing.get("terrain_input_digest", ""))
	var terrain_mask_digest := str(timing.get("terrain_mask_digest", ""))
	var had_texture: Variant = timing.get("had_texture")
	if timing.get("outcome") != TERRAIN_TIMING_OUTCOME or not (had_texture is bool):
		return "terrain cache miss outcome differs"
	if requested.is_empty() or (previous == requested and had_texture):
		return "terrain fingerprints and texture state do not explain a cache miss"
	if terrain_input_digest.length() != 64 or not terrain_input_digest.is_valid_hex_number(false):
		return "terrain input digest unavailable"
	if terrain_mask_digest.length() != 64 or not terrain_mask_digest.is_valid_hex_number(false):
		return "terrain mask digest invalid"
	return ""


func _finish() -> void:
	if _finished:
		return
	var rows: Array[Dictionary] = []
	var failures: Array[String] = []
	if _terrain_timing_capture:
		for sample: Dictionary in _finish_samples:
			var trace := int(sample["trace_start"])
			var intent := str(sample["intent_id"])
			var counters := _map_counter_receipts.get(trace, {}) as Dictionary
			var observation := _terrain_timing_first_rows.get(trace, {}) as Dictionary
			var failure := _terrain_timing_failure(observation, counters, intent)
			if not failure.is_empty():
				failures.append(intent + " " + failure)
				continue
			observation["trace_id"] = trace
			observation["intent_id"] = intent
			observation["early_usec"] = int((counters["early"] as Dictionary)["marker_usec"])
			observation["first_deferred_usec"] = int((counters["end"] as Dictionary)["marker_usec"])
			rows.append(observation)
		if _chapter_status == "PASS" and (rows.is_empty() or rows.size() != _terrain_timing_first_rows.size() or not failures.is_empty()):
			_fail("Finish terrain timing missed an exact embedded-map rebuild window")
	if not _capture_root.is_empty():
		var path := _capture_root.path_join("maintenance-finish-terrain-timing.json")
		var data := {
			"schema": "V076FinishTerrainMaskTimingV1",
			"driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"terrain_capture_enabled": _terrain_timing_capture, "chapter_status": _chapter_status,
			"backdrop_instance_id": _map_counter_backdrop_id, "frames": rows, "failures": failures,
			"limits": "Stage durations measure synchronous CPU-side calls. Upload timing does not measure GPU completion. Digests are calculated after the recorded stage boundary.",
		}
		var encoded := JSON.stringify(data) + "\n"
		if FileAccess.file_exists(path) or encoded.to_utf8_buffer().size() > TERRAIN_TIMING_OUTPUT_LIMIT:
			_fail("bounded Finish terrain timing report cannot be persisted")
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				_fail("Finish terrain timing report path unavailable")
			else:
				file.store_string(encoded)
				file.close()
	await super._finish()
