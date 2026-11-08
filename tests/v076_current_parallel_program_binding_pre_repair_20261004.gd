extends SceneTree
const ScreenScene := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
var _checks: Array[Dictionary] = []
func _init() -> void:
    call_deferred("_run")
func _run() -> void:
    var screen: Control = ScreenScene.instantiate()
    root.add_child(screen)
    await process_frame
    await process_frame
    var arrangement: Control = screen.get("_central_public_action_arrangement") as Control
    var outer: Callable = arrangement.call("_create_verified_parallel_public_program_guard") as Callable
    var script: Script = screen.get_script() as Script
    var factory: Callable = script.call("_create_parallel_public_region_scope_program", weakref(screen)) as Callable
    var own_digest: String = str(script.get_script_constant_map().get("_V076_PARALLEL_REGION_OWN_SOURCE_DIGEST", ""))
    var own_normalized: String = script.source_code.replace(own_digest, "0".repeat(64)).sha256_text()
    var sources: Dictionary = {}
    for path in ["res://scripts/ui/v075/v075_sample_game_screen.gd", "res://scripts/ui/planet_map_view.gd", "res://scripts/map_view.gd", "res://scripts/ui/map/planet_city_marker.gd"]:
        var item: Script = load(path) as Script
        sources[path] = {"source_sha256": item.source_code.sha256_text(), "source_bytes": item.source_code.to_utf8_buffer().size(), "disk_sha256": FileAccess.get_sha256(path)}
    var no_owner: bool = screen.get("_v075_flow") == null
    var pass_case: bool = not outer.is_valid() and factory.is_valid() and not bool(factory.call()) and own_digest != own_normalized and no_owner
    var report: Dictionary = {"schema": "V076CurrentProgramBindingPreRepairComponentV1",
        "status": "PASS" if pass_case else "FAIL", "expected_rejection_reproduced": pass_case,
        "outer_callable_valid": outer.is_valid(), "native_factory_callable_valid": factory.is_valid(),
        "native_factory_accepts_current_source": bool(factory.call()) if factory.is_valid() else false,
        "actual_own_digest": own_digest, "actual_own_normalized_sha256": own_normalized,
        "fresh_process_sources": sources, "no_runtime_owner_or_flow": no_owner,
        "runtime_commands": 0, "natural_gameplay": false, "FPS_acceptance": false,
        "current_gate_function_repair_proven": false}
    var dest: String = OS.get_environment("V076_COMPONENT_REPORT_ROOT").path_join("guard-pre-repair.json")
    var file := FileAccess.open(dest, FileAccess.WRITE)
    if file == null or FileAccess.file_exists(dest) and file.get_length() > 0:
        quit(1)
        return
    var text: String = JSON.stringify(report)
    file.store_string(text)
    file.close()
    pass_case = pass_case and FileAccess.get_file_as_string(dest) == text
    screen.queue_free()
    await process_frame
    print("STANDARD_GUARD_PREREPAIR|status=%s|expected_reject=true" % ["PASS" if pass_case else "FAIL"])
    quit(0 if pass_case else 1)
