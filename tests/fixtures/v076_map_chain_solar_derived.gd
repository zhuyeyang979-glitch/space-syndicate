extends "res://scripts/ui/map/planet_solar_camera_controller.gd"

var captured_geometry: Array = []

func apply_public_solar_snapshot(snapshot: Dictionary) -> bool:
	var rows: Array = []
	if _map_view != null:
		for node: Node in _map_view.get("_sceneized_district_polygon_nodes") as Array:
			rows.append([node.get("_screen_points"), node.get("visible")])
	captured_geometry.append(var_to_bytes(rows))
	return super.apply_public_solar_snapshot(snapshot)