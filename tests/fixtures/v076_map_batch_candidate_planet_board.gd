extends "res://scripts/ui/planet_board.gd"

func _apply_map_snapshot_to_target(target: SpaceSyndicatePlanetMapView, snapshot: MapPresentationSnapshot) -> void:
	target.call("begin_sceneized_projection_batch")
	target.set_presentation_identity(snapshot.presentation_seed, snapshot.geometry_fingerprint)
	target.set_map(
		snapshot.districts,
		snapshot.width_m,
		snapshot.height_m,
		snapshot.selected_district,
		snapshot.palette,
		snapshot.movement_trails,
		snapshot.action_callouts,
		snapshot.map_event_effects,
		snapshot.unit_markers,
		snapshot.city_markers,
		snapshot.route_markers,
		snapshot.selected_trade_product,
		snapshot.selected_map_layer_focus
	)
	target.set_solar_presentation_snapshot(snapshot.solar_presentation)
	target.set_weather_overlay_view_model(snapshot.weather_overlay)
	target.set_weather_overlay_motion_mode(snapshot.motion_mode)
	target.set_solar_camera_motion_mode(snapshot.motion_mode)
	target.call("end_sceneized_projection_batch")

