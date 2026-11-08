extends "res://tests/v076_natural_pending_ack_capture.gd"

## Short production Main/UI probe. No world/card/resource injection, no finish ACK.
## Reads Map scalars and one bounded lifecycle export; never a FPS or visual PASS.
const PROBE_LIMIT_MSEC: int = 85000
const PROBE_FIXED_SOURCES: Dictionary = {
    "scripts/ui/planet_map_view.gd": "E5B25E38541A2E5EE736B9D29F5F5DA6BE883FC271B5AE608C450FFBD68666EF",
    "scripts/ui/map/planet_city_marker.gd": "30215F9B4A368D173FA353D204C8F98FD534309D13BDEC088997E72E79A3CEB6",
    "scripts/ui/v075/v075_sample_game_screen.gd": "B4716D6374FCB2216A6ABB0896C132A6DFC3DBF028053DCB778C3F7C46A9D0A5",
    "scripts/v075_runtime/v075_application_flow.gd": "BC17648D802758F9AA89E1BC1803C68A419633ACC9EFC099DFAC8576300E346A",
    "scripts/v075_runtime/v075_runtime_owner.gd": "A46C8780B979E2645CF0C017C31D53FF16A05B764A3A28CFA2A14598D082BC16",
}
var _probe_samples: Array[Dictionary] = []
var _probe_second_batch_msec: int = -1
var _probe_last_batch: int = -1

func _run() -> void:
    _started_msec = Time.get_ticks_msec()
    _deadline_msec = _started_msec + PROBE_LIMIT_MSEC
    _no_frame_readback = true
    _capture_root = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
    if not _capture_root.to_lower().begins_with("e:/") or not _capture_root.is_absolute_path():
        _fail("short Main probe requires absolute E evidence")
        await _finish()
        return
    if OS.get_environment("V076_FACILITY_LIFECYCLE_TRACE") != "1" or OS.get_environment("V076_PARALLEL_PUBLIC_LANES_EXPERIMENT") == "1":
        _fail("short Main probe requires bounded trace ON and parallel candidate OFF")
        await _finish()
        return
    for relative: String in PROBE_FIXED_SOURCES:
        if FileAccess.get_sha256("res://" + relative).to_upper() != str(PROBE_FIXED_SOURCES[relative]):
            _fail("probe source mismatch: " + relative)
    if not _failures.is_empty():
        await _finish()
        return
    DirAccess.make_dir_recursive_absolute(_capture_root)
    root.size = TEST_VIEWPORT
    root.content_scale_size = TEST_VIEWPORT
    var packed: PackedScene = load(MAIN_SCENE) as PackedScene
    _application = packed.instantiate()
    root.add_child(_application)
    current_scene = _application
    await _frames(12)
    _screen = _application.get_node_or_null("V075GameScreen") as Control
    _flow = _application.get_node_or_null("V075RuntimeComposition") as Node
    if not is_instance_valid(_screen) or not is_instance_valid(_flow):
        _fail("official Main composition missing")
        await _finish()
        return
    _runtime = _flow.get_node_or_null("V075RuntimeOwner") as Node
    _surface = _screen.find_child("CombatSurface", true, false) as Control
    _flow.connect("receipt_ready", _on_application_receipt)
    if not await _start_from_normal_menu() or not await _wait_match_started(20000):
        _fail("official new game UI did not start")
        await _finish()
        return
    while Time.get_ticks_msec() < _deadline_msec and _failures.is_empty():
        await process_frame
        var batch: int = int((_screen.get("_snapshot") as Dictionary).get("batch_number", 0))
        if batch != _probe_last_batch:
            _probe_last_batch = batch
            _probe_samples.append(_probe_map_context())
        if batch >= 2:
            if _probe_second_batch_msec < 0:
                _probe_second_batch_msec = Time.get_ticks_msec()
            var map_view: Object = _screen.call("_combat_map_view") as Object
            var trace: Dictionary = map_view.call("facility_lifecycle_trace_snapshot", 4096) as Dictionary
            var finished: int = 0
            for row: Dictionary in trace.get("receipt_live_states", []):
                if row.get("map_state") == "finished":
                    finished += 1
            if finished > 0 or Time.get_ticks_msec() - _probe_second_batch_msec >= 12000:
                break
        elif Time.get_ticks_msec() >= _next_drive_msec:
            _next_drive_msec = Time.get_ticks_msec() + 600
            await _drive_normal_actions()
    await _finish()

func _probe_map_context() -> Dictionary:
    var map_view: Object = _screen.call("_combat_map_view") as Object
    var snapshot: Dictionary = _screen.get("_snapshot") as Dictionary
    var map_projection: Dictionary = snapshot.get("map_player_projection", {}) as Dictionary
    return {
        "wall_msec": Time.get_ticks_msec() - _started_msec,
        "batch": int(snapshot.get("batch_number", -1)),
        "phase": str(snapshot.get("phase", "")),
        "map_class": str(map_view.get_class()),
        "map_in_tree": (map_view as Node).is_inside_tree(),
        "district_layer_valid": is_instance_valid(map_view.get("district_layer")),
        "district_count": (map_view.get("districts") as Array).size(),
        "city_marker_input_count": (map_view.get("city_markers") as Array).size(),
        "city_marker_node_count": (map_view.get("_sceneized_city_marker_nodes") as Array).size(),
        "snapshot_public_facilities_count": (snapshot.get("public_facilities", []) as Array).size(),
        "snapshot_public_facility_slots_count": (snapshot.get("public_facility_slots", []) as Array).size(),
        "map_projection_field_names": map_projection.keys(),
        "sceneized_batch_depth": int(map_view.get("_sceneized_projection_batch_depth")),
        "sceneized_sync_queued": bool(map_view.get("_sceneized_sync_queued")),
        "sceneized_dynamic_sync_queued": bool(map_view.get("_sceneized_dynamic_sync_queued")),
    }

func _finish() -> void:
    if _finished:
        return
    _finished = true
    var final_context: Dictionary = _probe_map_context() if is_instance_valid(_screen) else {}
    var map_view: Object = _screen.call("_combat_map_view") as Object if is_instance_valid(_screen) else null
    var trace: Dictionary = map_view.call("facility_lifecycle_trace_snapshot", 4096) as Dictionary if is_instance_valid(map_view) else {}
    var finished_count: int = 0
    for row: Dictionary in trace.get("receipt_live_states", []):
        if row.get("map_state") == "finished":
            finished_count += 1
    var gate: bool = _failures.is_empty() and int(final_context.get("batch", -1)) >= 2 and int(final_context.get("city_marker_node_count", 0)) > 0 and finished_count > 0
    if OS.get_environment("V076_FACILITY_MAIN_EXPECT_MARKERS") == "1" and not gate:
        _fail("production facility markers and original-ID real Tween completion required")
    var report: Dictionary = {
        "schema": "V076OfficialMainFacilityInputProbeV1", "official_main": MAIN_SCENE,
        "normal_ui_configuration": _normal_configuration, "fixed_source_bindings": PROBE_FIXED_SOURCES,
        "presenter_sha256": FileAccess.get_sha256("res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd"),
        "elapsed_msec": Time.get_ticks_msec() - _started_msec, "input_trace": _input_trace,
        "samples": _probe_samples, "final": final_context, "facility_lifecycle_trace": trace,
        "real_map_finished_count": finished_count, "facility_marker_gate_pass": gate, "failures": _failures,
        "world_state_writes": 0, "manual_completion_writes": 0, "pixel_readback_count": 0,
        "visual_acceptance": false, "exclusive_performance_comparison": false,
    }
    if not _capture_root.is_empty():
        _write_json_evidence(_capture_root + "/official-main-facility-input-probe.json", report)
    print("V076_FACILITY_MAIN_INPUT_PROBE|status=COMPLETE|marker_gate=%s|failures=%d|elapsed_msec=%d" % [str(gate), _failures.size(), int(report["elapsed_msec"])])
    if is_instance_valid(_application):
        _application.queue_free()
        await process_frame
        await process_frame
    quit(0 if _failures.is_empty() else 1)