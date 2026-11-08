extends "res://scripts/ui/planet_map_view.gd"

var _fixture_projection_update_count := 0

func _update_sceneized_projection_nodes_immediate() -> void:
	_fixture_projection_update_count += 1
	super._update_sceneized_projection_nodes_immediate()