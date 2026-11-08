extends SceneTree

# Stage this and the two candidate subclasses before changing production scripts.
# Actual packed scenes and their geometry are exercised; there are no dummy maps.
const MAP_SCENE := preload("res://scenes/ui/PlanetMapView.tscn")
const BOARD_SCENE := preload("res://scenes/ui/PlanetBoard.tscn")
const DISTRICT_SCENE := preload("res://scenes/ui/map/PlanetDistrictNode.tscn")
const CANDIDATE_MAP := preload("res://tests/fixtures/v076_map_batch_candidate_planet_map_view.gd")
const CANDIDATE_BOARD := preload("res://tests/fixtures/v076_map_batch_candidate_planet_board.gd")
const SUPPORT := preload("res://tests/v074_planet_test_support.gd")
const ADAPTER := preload("res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd")
const SNAPSHOT := preload("res://scripts/presentation/map_presentation_snapshot.gd")
const BASELINE_SOURCE_SHA256 := {
	"res://scripts/ui/planet_map_view.gd": "6D9B5B2EA9E7AF7256AD1F63A52D5833034C5F9923977EEC288C9B8B46E98914",
	"res://scripts/ui/planet_board.gd": "C18F193DCFB0E0AEBA91AD2DCF105BA6132981555E4E27C7B07C2757357C8C71",
	"res://scripts/ui/map/planet_district_node.gd": "DF907533864D385C0E69C1709924A3F3FA3EA69850EDC2215D8080926BC0C06C",
}
const GEOMETRY_RECT_ERROR_LIMIT_PX := 0.0001
const SNAPSHOT_FIELDS := ["revision", "viewer_index", "authorization_revision", "districts", "width_m", "height_m", "selected_district", "palette", "movement_trails", "action_callouts", "map_event_effects", "unit_markers", "city_markers", "route_markers", "selected_trade_product", "selected_map_layer_focus", "solar_presentation", "weather_forecast", "weather_overlay", "motion_mode", "presentation_seed", "geometry_fingerprint"]
const MAP_FIELDS := ["districts", "map_width_m", "map_height_m", "selected_district", "palette", "movement_trails", "action_callouts", "map_event_effects", "auto_monster_markers", "city_markers", "trade_route_markers", "trade_product", "visual_layer_focus", "preview_note", "_presentation_seed", "_geometry_fingerprint", "_public_solar_snapshot"]
const NOT_COVERED := ["natural gameplay or receipt FIFO", "raster or visual motion acceptance", "arbitrary setter override and signal reentry", "teardown inside a setter", "facility commit animation timelines", "per-frame camera tracking performance", "fullscreen pointer or focus interactions"]
var _checks := 0
var _failures: Array[String] = []
var _observations: Array = []
var _source_binding: Array = []
var _geometry_failures: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var source_unchanged := true
	for source_path in BASELINE_SOURCE_SHA256:
		var actual := FileAccess.get_sha256(str(source_path)).to_upper()
		var expected := str(BASELINE_SOURCE_SHA256[source_path])
		var unchanged := actual == expected
		_source_binding.append({"path": source_path, "actual": actual, "expected": expected, "unchanged": unchanged})
		_expect(unchanged, "paired baseline source binding: " + str(source_path))
		source_unchanged = source_unchanged and unchanged
	if not source_unchanged:
		_finish()
		return
	var comparator_row := {"path": ".", "position": Vector2.ZERO, "size": Vector2(128, 104)}
	var displaced_row := comparator_row.duplicate(true)
	displaced_row["position"] = Vector2(0, 23)
	_expect(not bool(_geometry_acceptance([comparator_row], [displaced_row])["accepted"]), "geometry comparator rejects a 23px displacement")
	var receipt := SUPPORT.build_receipt(16, "STANDARD")
	var payload: Dictionary = ADAPTER.new().build_map_view_payload(receipt, SUPPORT.public_projection(receipt))
	_expect(payload.get("snapshot") is MapPresentationSnapshot, "actual adapter supplies complete snapshot")
	if not payload.get("snapshot") is MapPresentationSnapshot:
		_finish()
		return
	var source: MapPresentationSnapshot = payload["snapshot"]
	source.solar_presentation = _solar(0)
	source.weather_overlay = _weather()
	source.weather_forecast = _forecast()
	source.motion_mode = "off"
	var source_before := _snapshot_bytes(source)
	var left_host := _host()
	var right_host := _host()
	_district_center_contract(left_host)
	var left := _new_map(left_host, false)
	var right := _new_map(right_host, true)
	await _settle(left, right)
	_expect(bool(left.call("apply_v074_map_view_payload", payload)) and bool(right.call("apply_v074_map_view_payload", payload)), "complete original/candidate authority payload accepted")
	_pair(left, right, "payload immediate state and live anchors")
	_geometry_pair(left, right, "payload immediate child geometry")
	await _settle(left, right)
	_geometry_pair(left, right, "initial actual scene geometry")
	_expect((right.get("_sceneized_district_polygon_nodes") as Array).size() == 16 and (right.get("_sceneized_city_marker_nodes") as Array).size() >= 3, "actual district polygons and facility scenes exist")
	_expect(_snapshot_bytes(source) == source_before, "complete source snapshot remains immutable")
	_expect(source.unit_markers.size() > 0 and source.city_markers.size() > 0, "real adapter fixture includes unit and city markers")
	if source.unit_markers.is_empty() or source.city_markers.is_empty():
		left_host.queue_free()
		right_host.queue_free()
		_finish()
		return
	var changed := _clone(source)
	(changed.districts[0] as Dictionary)["hp"] = 73
	(changed.districts[0] as Dictionary)["damage"] = 27
	(changed.districts[0] as Dictionary)["legal_target"] = false
	(changed.city_markers[0] as Dictionary)["damage_points"] = 3
	(changed.city_markers[0] as Dictionary)["damage_revision"] = 1
	(changed.unit_markers[0] as Dictionary)["position"] = (changed.districts[1] as Dictionary)["center"]
	changed.selected_district = 1
	changed.selected_map_layer_focus = "industry"
	changed.selected_trade_product = "life"
	changed.solar_presentation = _solar(250000)
	changed.weather_overlay = _weather(true)
	var changed_payload := {"snapshot": changed, "authoritative_surface": (payload["authoritative_surface"] as Dictionary).duplicate(true)}
	for view in [left, right]:
		view.call("apply_v074_map_view_payload", changed_payload)
		_expect(bool(view.call("set_weather_overlay_view_model", changed.weather_overlay)), "nonempty weather overlay schema accepted")
		view.call("set_weather_overlay_motion_mode", "off")
	_pair(left, right, "HP markers selection filter solar weather immediate state")
	_geometry_pair(left, right, "changed payload immediate child geometry")
	await _settle(left, right)
	_geometry_pair(left, right, "changed full scene geometry")
	_expect(int((right.get("districts") as Array)[0].get("hp", -1)) == 73 and not bool((right.get("districts") as Array)[0].get("legal_target", true)), "HP/legal-target assignments are synchronous")

	left_host.size = Vector2i(1200, 720)
	right_host.size = Vector2i(1200, 720)
	await _settle(left, right)
	right.call("begin_sceneized_projection_batch")
	right.call("begin_sceneized_projection_batch")
	for view in [left, right]:
		view.call("_pan_view", Vector2(62.0, -19.0))
		view.call("set_presentation_identity", 8123, "component.geometry.changed")
	_pair(left, right, "nested batch live anchors before solar flush")
	for view in [left, right]:
		view.call("set_solar_presentation_snapshot", _solar(500000))
		view.call("set_presentation_identity", 8124, "component.geometry.changed.final")
	_pair(left, right, "nested batch anchors after camera/resize")
	right.call("end_sceneized_projection_batch")
	_pair(left, right, "inner end scalar state and anchors")
	right.call("end_sceneized_projection_batch")
	_geometry_pair(left, right, "outer end flushes existing geometry synchronously")
	await _settle(left, right)
	_geometry_pair(left, right, "camera/resize settled geometry")

	# FOLLOWING changes camera during the solar callback. The candidate must
	# preserve the original instantaneous child geometry as well as live state.
	for view in [left, right]:
		view.call("request_solar_camera_return")
		_expect(str((view.call("solar_camera_debug_snapshot") as Dictionary).get("state", "")) == "FOLLOWING", "real solar controller enters FOLLOWING")
		view.call("apply_v074_map_view_payload", changed_payload)
	_pair(left, right, "FOLLOWING payload immediate camera and anchors")
	_geometry_pair(left, right, "FOLLOWING payload strict instantaneous children")

	var before_invalid := var_to_bytes(_contract(right))
	var invalid_results: Array = []
	for view in [left, right]:
		invalid_results.append([view.call("apply_v074_map_view_payload", {}), view.call("apply_v074_map_view_payload", {"snapshot": changed, "authoritative_surface": {"schema": "invalid"}})])
	_expect(_same(invalid_results[0], invalid_results[1]) and invalid_results[1] == [false, false], "invalid source rejects before batch")
	_expect(before_invalid == var_to_bytes(_contract(right)), "invalid source leaves existing map state intact")
	for view in [left, right]:
		_expect(not bool(view.call("set_solar_presentation_snapshot", {"sun_turn_ppm": 0, "private_owner": "forbidden"})), "invalid solar retains false result")
		_expect(not bool(view.call("set_weather_overlay_view_model", {"private_owner": "forbidden"})), "invalid weather retains false result")
	_pair(left, right, "invalid solar/weather fail-closed state parity")
	_expect(not (right.get_node("WeatherLayer") as Control).visible, "invalid weather clears/hides overlay synchronously")
	for view in [left, right]:
		view.call("apply_v074_map_view_payload", changed_payload)
	await _settle(left, right)
	_geometry_pair(left, right, "valid recovery after invalid input")

	var left_board_host := _host()
	var right_board_host := _host()
	var left_board := _new_board(left_board_host, false)
	var right_board := _new_board(right_board_host, true)
	await _settle(left_board, right_board)
	for board in [left_board, right_board]:
		board.call("bind_presentation_viewer", source.viewer_index, source.authorization_revision)
		for map_name in ["PlanetMapView", "FullscreenMapView"]:
			(board.find_child(map_name, true, false) as Control).call("set_v074_authoritative_surface", payload["authoritative_surface"])
		board.call("apply_map_presentation", source)
	_board_pair(left_board, right_board, "authorized board immediate parity")
	for map_name in ["PlanetMapView", "FullscreenMapView"]:
		_geometry_pair(left_board.find_child(map_name, true, false) as Control, right_board.find_child(map_name, true, false) as Control, "board immediate " + map_name)
	await _settle(left_board, right_board)
	_board_pair(left_board, right_board, "embedded/hidden-fullscreen settled parity", true)
	var full := right_board.find_child("FullscreenMapView", true, false) as Control
	_expect(not (right_board.find_child("PlanetFullscreenOverlay", true, false) as Control).visible and full.process_mode == Node.PROCESS_MODE_DISABLED, "hidden fullscreen remains hidden/disabled after current payload")
	var rejected := _clone(source)
	rejected.viewer_index += 1
	var board_before := var_to_bytes(_board_contract(right_board))
	_expect(left_board.call("apply_map_presentation", rejected) == right_board.call("apply_map_presentation", rejected), "viewer rejection preserves returned revision")
	_expect(board_before == var_to_bytes(_board_contract(right_board)), "viewer rejection preserves host maps/privacy state")
	rejected = _clone(source)
	rejected.authorization_revision += 1
	for board in [left_board, right_board]:
		board.call("apply_map_presentation", rejected)
	_expect(board_before == var_to_bytes(_board_contract(right_board)), "authorization mismatch preserves target state")
	for board in [left_board, right_board]:
		board.call("bind_presentation_viewer", rejected.viewer_index, rejected.authorization_revision)
		board.call("apply_map_presentation", rejected)
	_board_pair(left_board, right_board, "next explicit viewer binding accepts snapshot")
	_expect(_snapshot_bytes(source) == source_before, "board did not mutate original snapshot")

	for view in [left, right]:
		view.call("apply_v074_map_view_payload", changed_payload)
	await _settle(left, right)
	var timings: Array = []
	for view in [left, right]:
		var before_updates := int(view.get("_projection_update_count"))
		var began := Time.get_ticks_usec()
		for iteration in range(6):
			view.call("apply_v074_map_view_payload", changed_payload)
		timings.append({"calls": 6, "elapsed_usec": Time.get_ticks_usec() - began, "projection_updates": int(view.get("_projection_update_count")) - before_updates})
	_observations.append({"kind": "isolated_real_scene_warm_payload_pair", "reference": timings[0], "candidate": timings[1]})
	_pair(left, right, "warm payload complete state parity")
	_geometry_pair(left, right, "warm payload strict instantaneous children")
	_expect(int(timings[1]["projection_updates"]) <= int(timings[0]["projection_updates"]), "candidate adds no synchronous projection passes")
	for host in [left_host, right_host, left_board_host, right_board_host]:
		host.queue_free()
	await process_frame
	_finish()


func _host() -> SubViewport:
	var host := SubViewport.new()
	host.size = Vector2i(1000, 650)
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(host)
	return host


func _district_center_contract(host: SubViewport) -> void:
	var district := DISTRICT_SCENE.instantiate() as Control
	host.add_child(district)
	var center := Vector2(300, 250)
	district.call("configure", {"index": 0, "selected": true, "compact": true, "screen_position": center, "name": "Component district", "terrain": "land", "hp": 73, "products": ["life"]})
	_expect((district.position + district.size * 0.5).distance_to(center) <= GEOMETRY_RECT_ERROR_LIMIT_PX, "real selected District scene centers its actual container size")
	district.call("configure", {"index": 0, "selected": false, "compact": true, "screen_position": center, "name": "Component district", "terrain": "land", "hp": 73, "products": ["life"]})
	_expect((district.position + district.size * 0.5).distance_to(center) <= GEOMETRY_RECT_ERROR_LIMIT_PX, "real compact District scene centers its actual container size")
	district.queue_free()


func _new_map(host: SubViewport, candidate: bool) -> Control:
	var view := MAP_SCENE.instantiate() as Control
	if candidate:
		view.set_script(CANDIDATE_MAP)
	host.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.call("set_programmatic_focus_animation_enabled", false)
	view.call("set_presentation_motion_policy", true, false, false)
	_pause(view)
	return view


func _new_board(host: SubViewport, candidate: bool) -> Control:
	var board := BOARD_SCENE.instantiate() as Control
	if candidate:
		board.set_script(CANDIDATE_BOARD)
		for map_name in ["PlanetMapView", "FullscreenMapView"]:
			(board.find_child(map_name, true, false) as Control).set_script(CANDIDATE_MAP)
	host.add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for map_name in ["PlanetMapView", "FullscreenMapView"]:
		var view := board.find_child(map_name, true, false) as Control
		view.call("set_programmatic_focus_animation_enabled", false)
		view.call("set_presentation_motion_policy", true, false, false)
	_pause(board)
	return board


func _pause(node: Node) -> void:
	node.set_process(false)
	node.set_physics_process(false)
	if node.has_method("set_auto_advance_enabled"):
		node.call("set_auto_advance_enabled", false)
	for child in node.get_children():
		_pause(child)


func _settle(left: Node, right: Node) -> void:
	_pause(left)
	_pause(right)
	await process_frame
	await process_frame
	_pause(left)
	_pause(right)


func _clone(source: MapPresentationSnapshot) -> MapPresentationSnapshot:
	var result: MapPresentationSnapshot = SNAPSHOT.new()
	for field in SNAPSHOT_FIELDS:
		var value: Variant = source.get(field)
		result.set(field, value.duplicate(true) if value is Array or value is Dictionary else value)
	return result


func _snapshot_bytes(snapshot: MapPresentationSnapshot) -> PackedByteArray:
	var fields: Dictionary = {}
	for field in SNAPSHOT_FIELDS:
		fields[field] = snapshot.get(field)
	return var_to_bytes(fields)


func _contract(view: Control) -> Dictionary:
	var fields: Dictionary = {}
	for field in MAP_FIELDS:
		fields[field] = view.get(field)
	return {"fields": fields, "surface": view.call("v074_authoritative_surface_snapshot"), "camera": view.call("solar_presentation_camera_snapshot"), "solar_camera": view.call("solar_camera_debug_snapshot"), "weather": view.call("weather_overlay_debug_snapshot"), "mouse_filter": view.mouse_filter, "clip_contents": view.clip_contents}


func _anchors(view: Control) -> Array:
	var result: Array = []
	for district in view.get("districts") as Array:
		result.append(view.call("region_global_screen_anchor", str((district as Dictionary).get("region_id", ""))))
	return result


func _pair(left: Control, right: Control, label: String) -> void:
	_expect(_same(_contract(left), _contract(right)), label + ": complete public state")
	_expect(_same(_anchors(left), _anchors(right)), label + ": exact current anchors")


func _geometry(node: Node, base: Node = null) -> Array:
	if base == null:
		base = node
	var result: Array = []
	if node is Control:
		var control := node as Control
		var row := {"path": str(base.get_path_to(node)), "position": control.position, "size": control.size, "visible": control.visible, "rotation": control.rotation, "scale": control.scale, "mouse_filter": control.mouse_filter, "tooltip": control.tooltip_text}
		if control is Label:
			row["text"] = (control as Label).text
		if str(control.get_meta("sceneized_planet_map_kind", "")) == "district_polygon":
			row["points"] = control.get("_screen_points")
		result.append(row)
	for child in node.get_children():
		result.append_array(_geometry(child, base))
	return result


func _geometry_pair(left: Control, right: Control, label: String) -> void:
	var original_geometry := _geometry(left)
	var candidate_geometry := _geometry(right)
	var geometry_equal := _same(original_geometry, candidate_geometry)
	var acceptance := _geometry_acceptance(original_geometry, candidate_geometry)
	_expect(bool(acceptance["accepted"]), label + ": actual child geometry/labels")
	var original_semantic: Variant = left.call("get_sceneized_child_snapshot")
	var candidate_semantic: Variant = right.call("get_sceneized_child_snapshot")
	var semantic_equal := _same(original_semantic, candidate_semantic)
	_expect(semantic_equal, label + ": child semantic snapshots")
	_observations.append({"kind": "geometry_pair", "label": label, "byte_equal": geometry_equal, "accepted": acceptance["accepted"], "semantic_byte_equal": semantic_equal, "max_position_error_px": acceptance["max_position_error_px"], "max_size_error_px": acceptance["max_size_error_px"], "limit_px": GEOMETRY_RECT_ERROR_LIMIT_PX, "error_metric": "max(abs(dx), abs(dy)); finite direct geometry-row Vector2 position/size only"})
	if not geometry_equal or not semantic_equal:
		var detail := {"label": label, "geometry_equal": geometry_equal, "byte_equal": geometry_equal, "accepted": acceptance["accepted"], "semantic_equal": semantic_equal, "max_position_error_px": acceptance["max_position_error_px"], "max_size_error_px": acceptance["max_size_error_px"], "limit_px": GEOMETRY_RECT_ERROR_LIMIT_PX, "total_diffs": 0, "diff_limit": 80, "diffs": []}
		_diff_geometry_rows(original_geometry, candidate_geometry, detail)
		_collect_geometry_diff(original_semantic, candidate_semantic, "semantic", detail)
		detail["shown_diffs"] = (detail["diffs"] as Array).size()
		detail["truncated"] = int(detail["total_diffs"]) > int(detail["shown_diffs"])
		_geometry_failures.append(detail)


func _geometry_acceptance(original: Array, candidate: Array) -> Dictionary:
	var accepted := original.size() == candidate.size()
	var max_position_error := 0.0
	var max_size_error := 0.0
	for index in range(mini(original.size(), candidate.size())):
		var original_row := original[index] as Dictionary
		var candidate_row := candidate[index] as Dictionary
		if not _same(original_row.keys(), candidate_row.keys()):
			accepted = false
		for field in original_row:
			if not candidate_row.has(field):
				accepted = false
				continue
			var original_value: Variant = original_row[field]
			var candidate_value: Variant = candidate_row[field]
			if field in ["position", "size"]:
				if not original_value is Vector2 or not candidate_value is Vector2:
					accepted = false
					continue
				var delta := (original_value as Vector2) - (candidate_value as Vector2)
				var error_px := maxf(absf(delta.x), absf(delta.y))
				if field == "position":
					max_position_error = maxf(max_position_error, error_px)
				else:
					max_size_error = maxf(max_size_error, error_px)
				if not delta.is_finite() or not error_px <= GEOMETRY_RECT_ERROR_LIMIT_PX:
					accepted = false
			elif not _same(original_value, candidate_value):
				accepted = false
	return {"accepted": accepted, "max_position_error_px": max_position_error, "max_size_error_px": max_size_error}


func _diff_geometry_rows(original: Array, candidate: Array, detail: Dictionary) -> void:
	var candidate_by_path: Dictionary = {}
	var original_paths: Array = []
	var candidate_paths: Array = []
	for row in candidate:
		candidate_by_path[str(row["path"])] = row
		candidate_paths.append(row["path"])
	for row in original:
		var relative_path := str(row["path"])
		original_paths.append(relative_path)
		if candidate_by_path.has(relative_path):
			_collect_geometry_diff(row, candidate_by_path[relative_path], "geometry[" + relative_path + "]", detail)
			candidate_by_path.erase(relative_path)
		else:
			_add_geometry_diff("geometry[" + relative_path + "]", row, null, "missing_candidate_node", detail)
	for relative_path in candidate_by_path:
		_add_geometry_diff("geometry[" + str(relative_path) + "]", null, candidate_by_path[relative_path], "missing_original_node", detail)
	if not _same(original_paths, candidate_paths):
		_add_geometry_diff("geometry.$node_order", original_paths, candidate_paths, "node_order", detail)


func _collect_geometry_diff(original: Variant, candidate: Variant, field_path: String, detail: Dictionary) -> void:
	if _same(original, candidate):
		return
	if typeof(original) != typeof(candidate):
		_add_geometry_diff(field_path, original, candidate, "type", detail)
		return
	if original is Dictionary:
		var original_dict := original as Dictionary
		var candidate_dict := candidate as Dictionary
		if not _same(original_dict.keys(), candidate_dict.keys()):
			_add_geometry_diff(field_path + ".$key_order", original_dict.keys(), candidate_dict.keys(), "dictionary_keys_or_order", detail)
		for key in original_dict:
			var child_path := field_path + "." + str(key)
			if candidate_dict.has(key):
				_collect_geometry_diff(original_dict[key], candidate_dict[key], child_path, detail)
			else:
				_add_geometry_diff(child_path, original_dict[key], null, "missing_candidate_field", detail)
		for key in candidate_dict:
			if not original_dict.has(key):
				_add_geometry_diff(field_path + "." + str(key), null, candidate_dict[key], "missing_original_field", detail)
		return
	if typeof(original) in [TYPE_ARRAY, TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_COLOR_ARRAY]:
		if original.size() != candidate.size():
			_add_geometry_diff(field_path + ".size", original.size(), candidate.size(), "sequence_size", detail)
		for index in range(mini(original.size(), candidate.size())):
			_collect_geometry_diff(original[index], candidate[index], field_path + "[" + str(index) + "]", detail)
		for index in range(candidate.size(), original.size()):
			_add_geometry_diff(field_path + "[" + str(index) + "]", original[index], null, "missing_candidate_element", detail)
		for index in range(original.size(), candidate.size()):
			_add_geometry_diff(field_path + "[" + str(index) + "]", null, candidate[index], "missing_original_element", detail)
		return
	_add_geometry_diff(field_path, original, candidate, "value", detail)


func _add_geometry_diff(field_path: String, original: Variant, candidate: Variant, kind: String, detail: Dictionary) -> void:
	detail["total_diffs"] = int(detail["total_diffs"]) + 1
	if (detail["diffs"] as Array).size() < int(detail["diff_limit"]):
		(detail["diffs"] as Array).append({"field": field_path, "kind": kind, "original_type": typeof(original), "candidate_type": typeof(candidate), "original": _geometry_diff_value(original), "candidate": _geometry_diff_value(candidate)})


func _geometry_diff_value(value: Variant) -> Variant:
	if value is Vector2 or value is Vector2i:
		return {"x": value.x, "y": value.y}
	if value is Vector3 or value is Vector3i:
		return {"x": value.x, "y": value.y, "z": value.z}
	return value


func _board_contract(board: Control) -> Dictionary:
	var maps: Array = []
	for map_name in ["PlanetMapView", "FullscreenMapView"]:
		maps.append(_contract(board.find_child(map_name, true, false) as Control))
	var host := board.find_child("MapHost", true, false) as Control
	var full := board.find_child("FullscreenMapView", true, false) as Control
	return {"board": board.call("map_presentation_target_debug_snapshot"), "maps": maps, "host_clip": host.clip_contents, "host_mouse_filter": host.mouse_filter, "fullscreen_process_mode": full.process_mode}


func _board_pair(left: Control, right: Control, label: String, geometry: bool = false) -> void:
	_expect(_same(_board_contract(left), _board_contract(right)), label + ": viewer authorization/host state")
	for map_name in ["PlanetMapView", "FullscreenMapView"]:
		var old := left.find_child(map_name, true, false) as Control
		var fresh := right.find_child(map_name, true, false) as Control
		_expect(_same(_anchors(old), _anchors(fresh)), label + ": " + map_name + " live anchors")
		if geometry:
			_geometry_pair(old, fresh, label + ": " + map_name)


func _solar(turn: int) -> Dictionary:
	return {"world_effective_us": turn * 120, "rotation_period_us": 120000000, "sun_turn_ppm": turn}


func _weather(active: bool = false) -> Dictionary:
	var regions: Array = []
	if active:
		regions.append({"region_index": 0, "event_id": 1, "definition_id": "ion_storm", "display_name": "Component storm", "icon_key": "solar", "accent_hex": "#ffffff", "pattern_key": "rays", "phase": "active", "remaining_us": 1000000, "intensity": 1.0, "source_type": "natural", "stack_index": 0, "accessible_label": "Component storm"})
	return {"schema_version": "weather_map_overlay_view_model.v1", "clock_domain": "world_effective", "world_effective_us": 0, "source_revision": 0, "state": "active" if active else "clear", "regions": regions}


func _forecast() -> Dictionary:
	var definitions: Array = []
	for weather_id in ["ion_storm", "gravity_tide", "spore_season", "crystal_dust_storm", "deep_freeze", "solar_flare"]:
		definitions.append({"definition_id": weather_id, "display_name": "Weather", "icon_key": "solar", "accent_hex": "#ffffff", "pattern_key": "rays"})
	return {"schema_version": "weather_forecast_view_model.v1", "clock_domain": "world_effective", "world_effective_us": 0, "source_revision": 0, "state": "clear", "definitions": definitions, "events": [], "summary": {"headline": "", "detail": "", "accessible_text": ""}}


func _same(left: Variant, right: Variant) -> bool:
	return var_to_bytes(left) == var_to_bytes(right)


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)


func _finish() -> void:
	print("V076_SCENEIZED_MAP_BATCH_PAIRED_COMPONENT|" + JSON.stringify({"status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks, "failures": _failures, "source_binding": _source_binding, "geometry_failures": _geometry_failures, "observations": _observations, "evidence_kind": "ISOLATED_REAL_PACKED_SCENE_COMPONENT_PAIR", "natural_gameplay": false, "performance_acceptance": false, "visual_acceptance": false, "not_covered": NOT_COVERED}))
	quit(0 if _failures.is_empty() else 1)
