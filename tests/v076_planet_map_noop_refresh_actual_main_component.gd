extends "res://tests/v076_actual_main_first_submission_stage_component.gd"

# Actual Main supplies the complete published public map. Separate display
# controls compare the frozen old presentation with the new presentation.
# No live authority injection, pixel readback or gameplay FPS acceptance.
const MapScene := preload("res://scenes/ui/PlanetMapView.tscn")
const MapReference := preload("res://tests/fixtures/v076_planet_map_refresh_reference_9743.gd")
var _paired_maps_done := false

func _finish() -> void:
	if not _paired_maps_done and is_instance_valid(_owner) and _failures.is_empty():
		_paired_maps_done = true
		await _pair_map_refresh()
	await super._finish()

func _pair_map_refresh() -> void:
	var authority_before := _authority_bytes()
	var payload: Dictionary = _flow.call("planet_map_view_payload", "", "") as Dictionary
	_expect(not payload.is_empty(), "actual Main public planet payload available")
	if payload.is_empty():
		return
	var surfaces: Array[Control] = []
	for index in range(2):
		var view := MapScene.instantiate() as Control
		if index == 0:
			view.set_script(MapReference)
		view.name = "MapRefreshPair%d" % index
		root.add_child(view)
		view.position = Vector2.ZERO
		view.size = Vector2(1000, 650)
		view.set("programmatic_focus_animation_enabled", false)
		surfaces.append(view)
	for unused in range(3):
		await process_frame
	for view: Control in surfaces:
		_expect(bool(view.call("apply_v074_map_view_payload", payload)), "complete actual public map accepted by both presentation controls")
	for unused in range(3):
		await process_frame
	var old := surfaces[0]
	var fresh := surfaces[1]
	_expect(var_to_bytes(old.call("render_model_debug_payload")) == var_to_bytes(fresh.call("render_model_debug_payload")), "cold complete actual render model typed bytes equal")
	_expect(var_to_bytes(old.call("v074_authoritative_surface_snapshot")) == var_to_bytes(fresh.call("v074_authoritative_surface_snapshot")), "complete actual surface typed bytes equal")
	var original_nodes: Array[int] = []
	var candidate_nodes: Array[int] = []
	for node: Control in old.get("_sceneized_district_nodes") as Array:
		original_nodes.append(node.get_instance_id())
	for node: Control in fresh.get("_sceneized_district_nodes") as Array:
		candidate_nodes.append(node.get_instance_id())
	var rows: Array[Dictionary] = []
	for sample in range(8):
		var timers: Array[int] = []
		for view: Control in surfaces:
			var started := Time.get_ticks_usec()
			_expect(bool(view.call("apply_v074_map_view_payload", payload)), "repeated complete actual payload accepted")
			# Measure the actual queued deferred work separately from the public
			# setter. Force its existing body once only when really requested.
			var queued: bool = view.get("_sceneized_sync_queued")
			if queued:
				view.call("_sync_sceneized_map_children")
			elif bool(view.get("_sceneized_dynamic_sync_queued")):
				view.call("_sync_sceneized_dynamic_children")
			timers.append(Time.get_ticks_usec() - started)
		rows.append({"sample": sample, "original_setter_and_requested_deferred_usec": timers[0], "candidate_setter_and_requested_deferred_usec": timers[1]})
		_expect(var_to_bytes(old.call("render_model_debug_payload")) == var_to_bytes(fresh.call("render_model_debug_payload")), "each repeated actual complete render model equal")
	# Scheduled old deferred callbacks must be drained before checking the
	# identity difference. This is only paired UI work, never live Rule state.
	for unused in range(3):
		await process_frame
	var new_original_nodes: Array[int] = []
	var new_candidate_nodes: Array[int] = []
	for node: Control in old.get("_sceneized_district_nodes") as Array:
		new_original_nodes.append(node.get_instance_id())
	for node: Control in fresh.get("_sceneized_district_nodes") as Array:
		new_candidate_nodes.append(node.get_instance_id())
	_expect(original_nodes != new_original_nodes, "original identical payload reproduces deferred district recreation")
	_expect(candidate_nodes == new_candidate_nodes, "candidate unchanged complete surface retains district controls")
	var original_surface: Dictionary = payload.get("authoritative_surface", {}) as Dictionary
	var variants: Array[Dictionary] = []
	var solar := original_surface.duplicate(true)
	solar["sun_direction"] = Vector3.UP
	variants.append({"label": "continuous sun", "surface": solar, "rebuild": false})
	var unknown := solar.duplicate(true)
	unknown["unknown_extension"] = {"typed": 1}
	variants.append({"label": "unknown field", "surface": unknown, "rebuild": true})
	var typed_unknown := unknown.duplicate(true)
	typed_unknown["unknown_extension"] = {"typed": 1.0}
	variants.append({"label": "same-value changed native type", "surface": typed_unknown, "rebuild": true})
	var boundary := typed_unknown.duplicate(true)
	var region: String = str((boundary["region_ids"] as Array)[0])
	var lods: Dictionary = (boundary["region_boundary_lods_spherical"] as Dictionary)[region] as Dictionary
	var points: Array = lods["near"] as Array
	points[0] = (points[0] as Vector3).rotated(Vector3.UP, 0.0001)
	variants.append({"label": "same-fingerprint nested boundary mutation", "surface": boundary, "rebuild": true})
	for variant: Dictionary in variants:
		var next: Dictionary = variant["surface"]
		_expect(bool(old.call("set_v074_authoritative_surface", next)), "original accepts paired public surface " + str(variant["label"]))
		_expect(bool(fresh.call("set_v074_authoritative_surface", next)), "candidate preserves paired public surface acceptance " + str(variant["label"]))
		_expect(bool(fresh.get("_sceneized_sync_queued")) == bool(variant["rebuild"]), "complete typed surface rebuild decision " + str(variant["label"]))
		old.call("_update_sceneized_projection_nodes")
		fresh.call("_update_sceneized_projection_nodes")
		for unused in range(3):
			await process_frame
		_expect(var_to_bytes(old.call("v074_authoritative_surface_snapshot")) == var_to_bytes(fresh.call("v074_authoritative_surface_snapshot")), "complete surface snapshot exact " + str(variant["label"]))
		_expect(var_to_bytes(old.call("render_model_debug_payload")) == var_to_bytes(fresh.call("render_model_debug_payload")), "complete render model exact " + str(variant["label"]))
	for view: Control in surfaces:
		view.size = Vector2(1280, 800)
	for unused in range(3):
		await process_frame
	_expect(var_to_bytes(old.call("render_model_debug_payload")) == var_to_bytes(fresh.call("render_model_debug_payload")), "complete model remains equal after resize")
	_report["map_refresh_pair"] = {"rows": rows, "pixel_readback_count": 0, "natural_frame_acceptance": false, "original_source": "9743d0b2408be9a07538915ee7b404d494ed8dbe67b6111ccd304758c92a2265", "candidate_source": FileAccess.get_sha256("res://scripts/ui/planet_map_view.gd")}
	for view: Control in surfaces:
		view.queue_free()
	for unused in range(3):
		await process_frame
	_expect(_authority_bytes() == authority_before, "paired UI controls and mutations leave actual Main full authority/Kernel/RNG unchanged")