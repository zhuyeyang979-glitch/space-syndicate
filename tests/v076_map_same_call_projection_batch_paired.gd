extends SceneTree

# Component diagnosis only: ONE official Main supplies genesis/ordinary-lock
# DTOs. Two UI consumers replay those DTOs; no additional Owner, card or cash.
# Timings encompass the entire Screen.apply_snapshot call. No pixels are read.
const MAIN := preload("res://scenes/main.tscn")
const SCREEN_SCENE := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const SCREEN_REFERENCE := preload("res://tests/fixtures/v076_map_chain_v075_reference.gd")
const SCREEN_CANDIDATE := preload("res://tests/fixtures/v076_map_chain_v075_candidate.gd")
const ARRANGEMENT := "RootMargin/Shell/TableArea/PlanetBoard/PlanetRows/PlanetStageViewport/CentralPublicActionArrangement"
const MAP_REFERENCE := preload("res://tests/fixtures/v076_map_chain_reference.gd")
const MAP_CANDIDATE := preload("res://tests/fixtures/v076_map_chain_candidate.gd")
const MAP_DERIVED := preload("res://tests/fixtures/v076_map_chain_derived.gd")
const SOLAR_DERIVED := preload("res://tests/fixtures/v076_map_chain_solar_derived.gd")
const OFFICIAL_SOLAR := preload("res://scripts/ui/map/planet_solar_camera_controller.gd")
const SAMPLES := 7

var _checks := 0
var _failures: Array[String] = []
var _timings: Array = []
var _dto_rows: Array = []
var _application: Node
var _flow: Node
var _owner: Node
var _kernel: Node
var _snapshots: Array[Dictionary] = []
var _screens: Array[Control] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1600, 960)
	root.content_scale_size = root.size
	_application = MAIN.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(4)
	_flow = _application.get_node_or_null("V075RuntimeComposition")
	_owner = _flow.get_node_or_null("V075RuntimeOwner") if _flow != null else null
	_kernel = _flow.get_node_or_null("V076DeterministicKernel") if _flow != null else null
	_expect(_flow != null and _owner != null and _kernel != null, "actual formal Main authority")
	if _owner == null or _kernel == null:
		await _finish()
		return
	_flow.set_process(false)
	var receipt: Dictionary = _flow.call("submit_intent", _flow.call("issue_intent", "new_game.start", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})) as Dictionary
	_expect(bool(receipt.get("accepted", false)), "official seeded start accepted")
	if not bool(receipt.get("accepted", false)):
		await _finish()
		return
	_flow.set_process(false)
	var menu: Node = _application.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
	if menu != null and menu.has_method("close_to_table"):
		menu.call("close_to_table")
	await _frames(3)
	_capture("genesis")
	var lock: Dictionary = _flow.call("submit_intent", _flow.call("issue_intent", "submission.lock", {})) as Dictionary
	_expect(bool(lock.get("accepted", false)), "ordinary empty lock accepted")
	if bool(lock.get("accepted", false)):
		for tick: int in range(2):
			var result: Dictionary = _kernel.call("advance_ticks", 1) as Dictionary
			_expect(bool(result.get("accepted", false)), "official complete tick " + str(tick))
			await _frames(2)
			_capture("post_lock." + str(tick))
	var nonempty := 0
	for dto: Dictionary in _snapshots:
		if not ((dto.get("v076_public_action_arrangement", {}) as Dictionary).get("entries", []) as Array).is_empty():
			nonempty += 1
	_expect(nonempty > 0, "actual nonempty public arrangement exists")
	var authority: PackedByteArray = var_to_bytes(_owner.call("presentation_authority_guard_snapshot"))
	for viewport: Vector2i in [Vector2i(1600, 960), Vector2i(1280, 800)]:
		root.size = viewport
		root.content_scale_size = viewport
		await _make_pair(viewport)
		for ordinal: int in range(_snapshots.size()):
			await _benchmark(_snapshots[ordinal], "%dx%d.official.%d" % [viewport.x, viewport.y, ordinal])
		await _map_boundaries(_snapshots.back())
		await _destroy_pair()
		await _make_pair(viewport, true)
		_refresh_pair(_snapshots.back())
		_expect(int(_map(1).get("_v076_same_chain_solar_flush_deferral_count")) == 0, "derived map keeps the original chain")
		await _destroy_pair()
	_expect(var_to_bytes(_owner.call("presentation_authority_guard_snapshot")) == authority, "entire authoritative guard remains byte equal")
	await _finish()

func _capture(stage: String) -> void:
	var dto: Dictionary = _flow.call("local_snapshot") as Dictionary
	_expect(not dto.is_empty() and str(dto.get("ruleset_id", "")) == "v0.7.5", "actual ruleset_id typed DTO " + stage)
	_snapshots.append(dto.duplicate(true))
	_dto_rows.append({"stage": stage, "keys": dto.keys(), "entries": ((dto.get("v076_public_action_arrangement", {}) as Dictionary).get("entries", []) as Array).size()})

func _make_pair(viewport: Vector2i, derived_map := false) -> void:
	for index: int in range(2):
		var screen: Control = SCREEN_SCENE.instantiate() as Control
		screen.set_script(SCREEN_REFERENCE if index == 0 else SCREEN_CANDIDATE)
		var map: Control = screen.find_child("PlanetMapView", true, false) as Control
		var fullscreen: Control = screen.find_child("FullscreenMapView", true, false) as Control
		_expect(map != null and fullscreen != null, "actual embedded/fullscreen maps in UI clone")
		if map == null or fullscreen == null:
			screen.free()
			continue
		map.set_script(MAP_REFERENCE if index == 0 else (MAP_DERIVED if derived_map else MAP_CANDIDATE))
		fullscreen.set_script(MAP_REFERENCE if index == 0 else MAP_CANDIDATE)
		screen.name = "MapChainReference" if index == 0 else "MapChainCandidate"
		root.add_child(screen)
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		screen.set("_flow", _flow)
		_screens.append(screen)
	await _frames(4)
	for index: int in range(_screens.size()):
		for map: Control in [_map(index), _map(index, true)]:
			map.set_process(false)
			var solar: Node = map.get("solar_camera_controller") as Node
			if solar != null:
				solar.call("set_auto_advance_enabled", false)
	_expect(_screens.size() == 2, "two UI consumers and only one authority")

func _benchmark(dto: Dictionary, stage: String) -> void:
	if _screens.size() != 2:
		return
	for screen: Control in _screens:
		screen.set("_last_planet_payload_signature", "")
		screen.call("apply_snapshot", dto.duplicate(true))
	await _frames(3)
	var source: PackedByteArray = var_to_bytes(dto)
	var before: Array = [_profile(0), _profile(1)]
	var render_before: Array = [_map(0).get("_fixture_projection_update_count"), _map(1).get("_fixture_projection_update_count")]
	var deferrals_before := int(_map(1).get("_v076_same_chain_solar_flush_deferral_count"))
	var samples: Array = [[], []]
	for sample: int in range(SAMPLES):
		for index: int in ([0, 1] if sample % 2 == 0 else [1, 0]):
			var detached: Dictionary = dto.duplicate(true)
			# Exercise a real map refresh per observation; only invalidate this
			# UI cache. Actual DTO/payload/world facts are never changed.
			_screens[index].set("_last_planet_payload_signature", "")
			var started: int = Time.get_ticks_usec()
			_screens[index].call("apply_snapshot", detached)
			(samples[index] as Array).append(Time.get_ticks_usec() - started)
		_expect(_semantic_state(0) == _semantic_state(1), stage + " complete widget content/scalars " + str(sample))
		_expect(_texts(_screens[0]) == _texts(_screens[1]), stage + " complete Label/Button/RichText player text " + str(sample))
		_expect(_map_state(0) == _map_state(1), stage + " embedded geometry/solar/weather/legality " + str(sample))
		_expect(_map_state(0, true) == _map_state(1, true), stage + " fullscreen map complete result " + str(sample))
		_expect(int(_map(1).get("_sceneized_projection_batch_depth")) == 0, stage + " outer begin/end balanced " + str(sample))
		await _frames(1)
	_expect(var_to_bytes(dto) == source, stage + " caller DTO remains byte equal")
	_timings.append({"stage": stage, "samples": SAMPLES,
		"reference_full_apply_usec": samples[0], "candidate_full_apply_usec": samples[1],
		"reference_mean_usec": _mean(samples[0]), "candidate_mean_usec": _mean(samples[1]),
		"relative_mean_improvement": 1.0 - _mean(samples[1]) / maxf(1.0, _mean(samples[0])),
		"reference_sections": _profile_delta(before[0], _profile(0)), "candidate_sections": _profile_delta(before[1], _profile(1)),
		"reference_embedded_reconcile_calls": int(_map(0).get("_fixture_projection_update_count")) - int(render_before[0]),
		"candidate_embedded_reconcile_calls": int(_map(1).get("_fixture_projection_update_count")) - int(render_before[1]),
		"candidate_same_chain_deferred_solar_flushes": int(_map(1).get("_v076_same_chain_solar_flush_deferral_count")) - deferrals_before,
	})

func _map(index: int, fullscreen := false) -> Control:
	var board: Node = _screens[index].get("_planet_board") as Node
	return board.get("_fullscreen_map_target") as Control if fullscreen else board.call("get_embedded_map_view") as Control

func _map_state(index: int, fullscreen := false) -> Dictionary:
	var map: Control = _map(index, fullscreen)
	var result: Dictionary = {}
	for field: String in ["districts", "palette", "movement_trails", "action_callouts", "map_event_effects", "auto_monster_markers", "city_markers", "trade_route_markers", "trade_product", "visual_layer_focus", "selected_district", "map_width_m", "map_height_m", "_public_solar_snapshot", "_v074_authoritative_surface"]:
		result[field] = var_to_bytes(map.get(field))
	result["camera"] = map.call("solar_presentation_camera_snapshot")
	result["solar"] = map.call("solar_camera_debug_snapshot")
	result["weather"] = map.call("weather_overlay_debug_snapshot")
	var geometry: Array = []
	for polygon: Node in map.get("_sceneized_district_polygon_nodes") as Array:
		geometry.append([polygon.get("_screen_points"), polygon.get("visible"), polygon.get("_selected"), polygon.get("_legal_target"), polygon.get("_sunlit")])
	result["polygon_geometry_and_legality"] = var_to_bytes(geometry)
	var labels: Array = []
	for node: Control in map.get("_sceneized_district_nodes") as Array:
		labels.append([node.position, node.size, node.modulate, node.visible, node.tooltip_text, _texts(node)])
	result["district_geometry_and_hover_text"] = var_to_bytes(labels)
	var probes: Array = []
	for region: Dictionary in map.get("districts") as Array:
		var anchor: Dictionary = map.call("region_global_screen_anchor", str(region.get("region_id", ""))) as Dictionary
		if bool(anchor.get("visible", false)):
			var local: Vector2 = anchor.get("local_position", Vector2(-100, -100)) as Vector2
			probes.append([str(region.get("region_id", "")), local, map.call("get_district_at_control_position", local)])
	result["live_hit_and_hover_anchor_results"] = var_to_bytes(probes)
	return result

func _refresh_pair(dto: Dictionary) -> void:
	for screen: Control in _screens:
		screen.set("_last_planet_payload_signature", "")
		screen.call("apply_snapshot", dto.duplicate(true))
	_expect(_map_state(0) == _map_state(1), "fresh complete embedded result")
	_expect(_map_state(0, true) == _map_state(1, true), "fresh complete fullscreen result")
	_expect(_texts(_screens[0]) == _texts(_screens[1]), "fresh full player text remains equal")

func _map_boundaries(dto: Dictionary) -> void:
	if _screens.size() != 2:
		return
	for index: int in range(2):
		var map: Control = _map(index)
		map.call("begin_sceneized_projection_batch")
		_expect(not bool(map.call("apply_v074_map_view_payload", {})), "malformed payload retains original rejection")
		map.call("end_sceneized_projection_batch")
		_expect(int(map.get("_sceneized_projection_batch_depth")) == 0, "rejected payload leaves nested begin/end balanced")
	var regions: Array = (_map(0).get("_v074_authoritative_surface") as Dictionary).get("region_ids", []) as Array
	_expect(not regions.is_empty(), "actual public regions for legitimate UI selection")
	if not regions.is_empty():
		for screen: Control in _screens:
			screen.set("_selected_region_id", str(regions[0]))
		_refresh_pair(dto)
	for index: int in range(2):
		var solar: Node = _map(index).get("solar_camera_controller") as Node
		solar.call("request_return_to_sun")
	_refresh_pair(dto)
	var deferrals := int(_map(1).get("_v076_same_chain_solar_flush_deferral_count"))
	_expect(deferrals > 0, "known same-call official callback actually deferred projection flushes")
	# An existing caller-owned batch must not extend this optimization beyond
	# Screen.apply_snapshot; depth3 retains the old callback flushes.
	for index: int in range(2):
		_map(index).call("begin_sceneized_projection_batch")
	_refresh_pair(dto)
	for index: int in range(2):
		_expect(int(_map(index).get("_sceneized_projection_batch_depth")) == 1, "preexisting batch depth preserved")
		_map(index).call("end_sceneized_projection_batch")
	_expect(int(_map(1).get("_v076_same_chain_solar_flush_deferral_count")) == deferrals, "preexisting nested chain falls back to original geometry-before-callback")
	var own_script: Script = _map(1).get_script() as Script
	var own_source: String = own_script.source_code
	own_script.source_code = own_source + "\n# isolated own-map source guard probe\n"
	_refresh_pair(dto)
	own_script.source_code = own_source
	_expect(int(_map(1).get("_v076_same_chain_solar_flush_deferral_count")) == deferrals, "changed actual own Map source cannot inherit script identity")
	_refresh_pair(dto)
	_expect(int(_map(1).get("_v076_same_chain_solar_flush_deferral_count")) > deferrals, "restored own Map source recomputes eligibility")
	deferrals = int(_map(1).get("_v076_same_chain_solar_flush_deferral_count"))
	# Source resource change is synchronous and restored before any await or
	# Kernel input. The actual compiled callback and game data are unchanged.
	var official_script: Script = OFFICIAL_SOLAR as Script
	var source: String = official_script.source_code
	official_script.source_code = source + "\n# isolated source-guard probe\n"
	_refresh_pair(dto)
	official_script.source_code = source
	_expect(int(_map(1).get("_v076_same_chain_solar_flush_deferral_count")) == deferrals, "changed actual callback source cannot inherit prior eligibility")
	_refresh_pair(dto)
	_expect(int(_map(1).get("_v076_same_chain_solar_flush_deferral_count")) > deferrals, "restored callback source recomputes fresh eligibility")
	deferrals = int(_map(1).get("_v076_same_chain_solar_flush_deferral_count"))
	for index: int in range(2):
		var map: Control = _map(index)
		var solar: Node = map.get("solar_camera_controller") as Node
		solar.set_script(SOLAR_DERIVED)
		solar.set("return_button", solar.get_node_or_null("ReturnToSunButton"))
		solar.call("bind_map_view", map)
		solar.call("set_auto_advance_enabled", false)
		solar.call("apply_public_solar_snapshot", map.get("_public_solar_snapshot"))
		solar.set("captured_geometry", [])
	_refresh_pair(dto)
	var a: Node = _map(0).get("solar_camera_controller") as Node
	var b: Node = _map(1).get("solar_camera_controller") as Node
	_expect(a.get("captured_geometry") == b.get("captured_geometry"), "derived callback sees old immediate geometry at every invocation")
	_expect(int(_map(1).get("_v076_same_chain_solar_flush_deferral_count")) == deferrals, "derived callback uses original flush")
	# Restore real callback without firing game inputs.
	for index: int in range(2):
		var map: Control = _map(index)
		var solar: Node = map.get("solar_camera_controller") as Node
		solar.set_script(OFFICIAL_SOLAR)
		solar.set("return_button", solar.get_node_or_null("ReturnToSunButton"))
		solar.call("bind_map_view", map)
		solar.call("set_auto_advance_enabled", false)
		solar.call("apply_public_solar_snapshot", map.get("_public_solar_snapshot"))
	_refresh_pair(dto)

func _widget(index: int) -> Control:
	return _screens[index].get_node(ARRANGEMENT) as Control

func _semantic_state(index: int) -> Dictionary:
	var widget: Control = _widget(index)
	var result: Dictionary = {"state": var_to_bytes(widget.get("_track_state")), "entries": var_to_bytes(widget.get("_last_entries"))}
	for field: String in ["_last_public_entry_count", "_last_public_phase", "_selected_entry_id", "_selected_resolution_id", "_popout_expanded", "_popout_pinned", "_popout_user_toggled", "_target_selection_collapse_active", "_drag_drop_active", "_resolution_stage", "_resolution_batch_id", "_resolution_revision", "_presentation_session_generation", "_submission_window_active", "_resolution_window_active", "_last_user_toggle_reason"]:
		result[field] = widget.get(field)
	return result

func _texts(node: Node) -> Array:
	var result: Array = []
	_collect_texts(node, "", result)
	return result

func _collect_texts(node: Node, indexed_path: String, result: Array) -> void:
	if node is Label:
		result.append([indexed_path, (node as Label).text, (node as Label).visible])
	elif node is RichTextLabel:
		result.append([indexed_path, (node as RichTextLabel).text, (node as RichTextLabel).visible])
	elif node is Button:
		result.append([indexed_path, (node as Button).text, (node as Button).disabled, (node as Button).visible])
	for index: int in range(node.get_child_count()):
		_collect_texts(node.get_child(index), indexed_path + "/" + str(index), result)

func _profile(index: int) -> Dictionary:
	return ((_screens[index].call("v076_projection_section_performance_snapshot") as Dictionary).get("sections", {}) as Dictionary).duplicate(true)

func _profile_delta(before: Dictionary, after: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key: String in ["v075_apply_snapshot_total", "v075_parent_apply", "planet", "planet_payload", "planet_embedded_apply", "planet_board_fanout", "planet_combined_flush"]:
		var current: Dictionary = after.get(key, {}) as Dictionary
		var old: Dictionary = before.get(key, {}) as Dictionary
		var count := int(current.get("count", 0)) - int(old.get("count", 0))
		var total := int(current.get("total_usec", 0)) - int(old.get("total_usec", 0))
		result[key] = {"count": count, "total_usec": total, "mean_usec": float(total) / maxf(1.0, float(count))}
	return result

func _mean(values: Array) -> float:
	var total := 0.0
	for value: Variant in values:
		total += float(value)
	return total / maxf(1.0, float(values.size()))

func _destroy_pair() -> void:
	for screen: Control in _screens:
		if is_instance_valid(screen):
			screen.queue_free()
	_screens.clear()
	await _frames(3)

func _frames(count: int) -> void:
	for tick: int in range(count):
		await process_frame

func _expect(ok: bool, reason: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(reason)

func _finish() -> void:
	await _destroy_pair()
	if is_instance_valid(_application):
		current_scene = null
		_application.queue_free()
		await _frames(5)
	var report: Dictionary = {"schema": "V076SameCallMapProjectionBatchPairedV1B", "status": "PASS" if _failures.is_empty() else "FAIL", "passed": _checks - _failures.size(), "total": _checks, "failures": _failures, "timings": _timings, "actual_dto_rows": _dto_rows, "natural_gameplay": false, "fluidity_proven": false, "pixel_readback_count": 0, "injected_gameplay_facts": 0, "not_covered": ["foreground dynamic visual QA", "natural army draw frames", "worker threads", "hotreload compiled functions", "all external UI callback variants"]}
	var output: String = OS.get_environment("V076_MAP_CHAIN_REPORT_PATH")
	if not output.is_empty():
		var file: FileAccess = FileAccess.open(output, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t"))
			file.close()
	print("V076_MAP_CHAIN_PAIRED_ROWS|" + JSON.stringify(report))
	print("V076_MAP_CHAIN_PAIRED_DONE|status=%s|passed=%d|total=%d" % [report["status"], report["passed"], _checks])
	quit(0 if _failures.is_empty() else 1)