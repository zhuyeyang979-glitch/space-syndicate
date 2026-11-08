extends SceneTree
const ScreenScene := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
func _init() -> void:
    call_deferred("_run")
func _run() -> void:
    var screen: Control = ScreenScene.instantiate()
    root.add_child(screen)
    await process_frame
    await process_frame
    var own: Script = screen.get_script() as Script
    var declared: String = own.get_script_constant_map().get("_V076_PARALLEL_REGION_OWN_SOURCE_DIGEST", "")
    var view: Control = screen.call("_combat_map_view") as Control
    var markers: Variant = view.get("_sceneized_city_marker_nodes") if is_instance_valid(view) else null
    var data: Dictionary = {
      "qualification": (screen.get("_parallel_public_region_scope_program") as Callable).call(),
      "own_path": own.resource_path, "own_is_native": own == load("res://scripts/ui/v075/v075_sample_game_screen.gd"),
      "own_base": own.get_base_script().resource_path,
      "own_hash": own.source_code.sha256_text(),
      "own_file_hash": FileAccess.get_sha256(own.resource_path),
      "declared": declared,
      "zero_norm": own.source_code.replace(declared,"0000000000000000000000000000000000000000000000000000000000000000").sha256_text(),
      "map_valid": is_instance_valid(view),
      "map_path": view.get_script().resource_path if is_instance_valid(view) else "",
      "map_hash": view.get_script().source_code.sha256_text() if is_instance_valid(view) else "",
      "map_base": view.get_script().get_base_script().resource_path if is_instance_valid(view) else "",
      "map_base_hash": view.get_script().get_base_script().source_code.sha256_text() if is_instance_valid(view) else "",
      "markers_type": typeof(markers), "markers_count": markers.size() if markers is Array else -1,
      "marker_scripts": []}
    if markers is Array:
      for m: Variant in markers:
        if m is Control:
          (data["marker_scripts"] as Array).append({"path": m.get_script().resource_path,"hash": m.get_script().source_code.sha256_text()})
    print("SOURCE_GUARD_DIAG|" + JSON.stringify(data))
    screen.queue_free()
    await process_frame
    quit(0)