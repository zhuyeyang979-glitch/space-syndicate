extends "res://scripts/ui/planet_map_view.gd"

var _test_sceneized_projection_batch_depth := 0
var _test_sceneized_projection_update_pending := false

# Scope only one synchronous payload/setter chain; state setters stay immediate.
func begin_sceneized_projection_batch() -> void:
	_test_sceneized_projection_batch_depth += 1


func end_sceneized_projection_batch() -> void:
	if _test_sceneized_projection_batch_depth <= 0:
		return
	_test_sceneized_projection_batch_depth -= 1
	if _test_sceneized_projection_batch_depth > 0:
		return
	_flush_sceneized_projection_batch_pending()


func _flush_sceneized_projection_batch_pending() -> void:
	if not _test_sceneized_projection_update_pending:
		return
	# Clear before calling: a reentrant request cannot be lost behind this flush.
	_test_sceneized_projection_update_pending = false
	_update_sceneized_projection_nodes_immediate()


func apply_v074_map_view_payload(payload: Dictionary) -> bool:
	var snapshot_variant: Variant = payload.get("snapshot", null)
	var surface_variant: Variant = payload.get("authoritative_surface", {})
	if not (snapshot_variant is Object) or not (surface_variant is Dictionary):
		return false
	if not set_v074_authoritative_surface(surface_variant as Dictionary):
		return false
	var snapshot := snapshot_variant as Object
	var snapshot_districts: Variant = snapshot.get("districts")
	var snapshot_palette: Variant = snapshot.get("palette")
	if not (snapshot_districts is Array) or not (snapshot_palette is Array):
		return false
	begin_sceneized_projection_batch()
	set_map(
		snapshot_districts as Array,
		float(snapshot.get("width_m")),
		float(snapshot.get("height_m")),
		int(snapshot.get("selected_district")),
		snapshot_palette as Array,
		snapshot.get("movement_trails") as Array,
		snapshot.get("action_callouts") as Array,
		snapshot.get("map_event_effects") as Array,
		snapshot.get("unit_markers") as Array,
		snapshot.get("city_markers") as Array,
		snapshot.get("route_markers") as Array,
		str(snapshot.get("selected_trade_product")),
		str(snapshot.get("selected_map_layer_focus"))
	)
	set_presentation_identity(
		int(snapshot.get("presentation_seed")),
		str(snapshot.get("geometry_fingerprint"))
	)
	var solar_variant: Variant = snapshot.get("solar_presentation")
	if solar_variant is Dictionary:
		set_solar_presentation_snapshot(solar_variant as Dictionary)
	set_preview_note("V0.7.4 authoritative planet")
	end_sceneized_projection_batch()
	return true

func region_global_screen_anchor(region_id: String) -> Dictionary:
	"""Return one live presentation anchor without exposing map authority."""
	if region_id.is_empty():
		return {}
	for index in range(districts.size()):
		var district := districts[index] as Dictionary
		if str(district.get("region_id", district.get("id", ""))) != region_id:
			continue
		if _test_sceneized_projection_batch_depth > 0:
			_sync_projection_metrics_for_query()
		var projection := _sceneized_world_projection(
			district.get("center", Vector2.ZERO)
		)
		var local_position := projection.get("position", Vector2.ZERO) as Vector2
		return {
			"region_id": region_id,
			"region_index": index,
			"visible": bool(projection.get("visible", true)),
			"local_position": local_position,
			"global_position": get_global_transform_with_canvas() * local_position,
		}
	return {}

func _update_sceneized_projection_nodes() -> void:
	if not is_inside_tree() or districts.is_empty():
		return
	if _test_sceneized_projection_batch_depth > 0:
		_test_sceneized_projection_update_pending = true
		return
	_update_sceneized_projection_nodes_immediate()


func _update_sceneized_projection_nodes_immediate() -> void:
	super._update_sceneized_projection_nodes()


func set_solar_presentation_snapshot(snapshot: Dictionary) -> bool:
	_public_solar_snapshot = snapshot.duplicate(true)
	_update_sceneized_projection_nodes()
	if solar_camera_controller == null or not solar_camera_controller.has_method("apply_public_solar_snapshot"):
		return false
	# Keep the original geometry-before-solar-callback order within the batch.
	_flush_sceneized_projection_batch_pending()
	return bool(solar_camera_controller.call("apply_public_solar_snapshot", snapshot))
