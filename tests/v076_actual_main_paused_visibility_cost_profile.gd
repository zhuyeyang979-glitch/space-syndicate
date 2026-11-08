extends "res://tests/v076_actual_main_paused_node_process_profile.gd"

const _TEST_SAMPLE_COUNT := 60
const _TEST_BASELINE_SOURCES := {
	"res://tests/v076_actual_main_first_submission_stage_component.gd": "4E5F2DE117DF65BECFECF71659BD33B87F97585EF7C2352DA69430DD8691ED29",
	"res://tests/v076_actual_main_paused_node_process_profile.gd": "73BDD697C71070D22789A6AB726B41AD63693989A4AD8B14C47595BC10CD291F",
	"res://scenes/main.tscn": "E11C35A360997145D54830558BC7280E638B244767C4F4092DA002D493AF9FD3",
	"res://addons/funplay_mcp/runtime/funplay_mcp_runtime_bridge.gd": "F3BBC4ACC290BFFBD596695B4962FABDA85D3DA764BE91E50EB9F4FBA2352990",
}
var _test_source_binding: Array[Dictionary] = []
var _test_cohorts: Array[Dictionary] = []
var _test_authority_before: PackedByteArray
var _test_rng_before: PackedByteArray
var _test_tick_before := -1


func _run() -> void:
	_saved_worker_env = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	var unchanged := true
	for path in _TEST_BASELINE_SOURCES:
		var actual := FileAccess.get_sha256(str(path)).to_upper()
		var expected := str(_TEST_BASELINE_SOURCES[path])
		_test_source_binding.append({"path": path, "actual": actual, "expected": expected, "unchanged": actual == expected})
		_expect(actual == expected, "visibility diagnostic baseline source: " + str(path))
		unchanged = unchanged and actual == expected
	if not unchanged:
		await _finish()
		return
	await super._run()


func _finish() -> void:
	if is_instance_valid(_main) and is_instance_valid(_owner) and is_instance_valid(_kernel):
		_test_authority_before = _authority_bytes()
		_test_rng_before = _test_native_rng_bytes()
		_test_tick_before = int(_kernel.call("current_tick"))
		_expect(_test_tick_before == 1 and int((_flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) == 0, "diagnostic starts at the existing paused first committed tick")
		var screen := _main.get_node_or_null("V075GameScreen") as Control
		var board := screen.get_node_or_null("RootMargin/Shell/TableArea/PlanetBoard") as Control if screen != null else null
		var map_view := board.get_node_or_null("PlanetRows/PlanetStageViewport/MapHost/PlanetMapView") as Control if board != null else null
		var globe := map_view.get_node_or_null("BackdropLayer/PlanetGlobeBackdrop/GlobeSurface") as Control if map_view != null else null
		var bridge := root.get_node_or_null("FunplayMcpRuntimeBridge")
		_expect(screen != null and board != null and map_view != null and globe != null, "exact actual Main PlanetBoard and GlobeSurface bindings exist")
		_expect(bridge != null and str(bridge.get_script().resource_path) == "res://addons/funplay_mcp/runtime/funplay_mcp_runtime_bridge.gd", "actual root Funplay bridge binding exists")
		var cards: Array[Node] = []
		if screen != null:
			for field in ["_hand_rail", "_track_rail", "_target_rail", "_combat_stack_host", "_central_public_action_arrangement"]:
				var member := screen.get(field) as Control
				_expect(member != null and member.is_inside_tree(), "actual display owner binding exists: " + field)
				if member != null and member.is_inside_tree() and not cards.has(member):
					cards.append(member)
		var root_processing := _test_processing_scripts(root)
		var groups: Array[Dictionary] = []
		if globe != null:
			groups.append({"name": "globe_surface_only", "kind": "visibility", "nodes": [globe]})
		if board != null:
			groups.append({"name": "entire_planet_board", "kind": "visibility", "nodes": [board]})
		if cards.size() == 5:
			groups.append({"name": "hand_shared_track_target_rail_battle_stack_central_arrangement", "kind": "visibility", "nodes": cards})
		if bridge != null:
			groups.append({"name": "root_funplay_bridge_process", "kind": "processing", "nodes": [bridge]})
		for group in groups:
			await _test_settle()
			_test_check_authority("before baseline " + str(group["name"]))
			var before: Array = _test_target_states(group["nodes"] as Array)
			_test_cohorts.append(await _test_measure("baseline_before_" + str(group["name"]), before))
			_test_check_authority("after baseline " + str(group["name"]))
			for node in group["nodes"] as Array:
				if group["kind"] == "visibility":
					(node as Control).visible = false
				else:
					(node as Node).set_process(false)
			await _test_settle()
			var hidden: Array = _test_target_states(group["nodes"] as Array)
			var result: Dictionary = await _test_measure(str(group["name"]), hidden)
			result["diagnostic_intervention"] = group["kind"]
			result["targets_before"] = before
			result["targets_during"] = hidden
			_test_check_authority("after intervention " + str(group["name"]))
			if group["kind"] == "processing" and bridge.has_method("_write_state"):
				var original_write_usec: Array[int] = []
				for unused in range(3):
					var started := Time.get_ticks_usec()
					bridge.call("_write_state", "running")
					original_write_usec.append(Time.get_ticks_usec() - started)
				result["isolated_direct_original_write_state_usec"] = original_write_usec
				result["write_state_frequency_source_seconds"] = 0.5
				result["direct_write_scope"] = "Three isolated original _write_state calls outside passive sampling while bridge processing is disabled; ordinary state-file refresh, no command poll; not actual scheduled-call timing."
				_test_check_authority("after isolated original bridge state writes")
			for index in range((group["nodes"] as Array).size()):
				var node := (group["nodes"] as Array)[index] as Node
				if group["kind"] == "visibility":
					(node as Control).visible = bool(before[index]["local_visible"])
				else:
					node.set_process(bool(before[index]["is_processing"]))
			await _test_settle()
			result["targets_restored"] = _test_target_states(group["nodes"] as Array)
			for index in range((group["nodes"] as Array).size()):
				var restored: Dictionary = (result["targets_restored"] as Array)[index]
				var original: Dictionary = before[index]
				_expect(restored["local_visible"] == original["local_visible"] and restored["is_processing"] == original["is_processing"] and restored["process_mode"] == original["process_mode"], "diagnostic restores exact visibility/process state: " + str(original["path"]))
			_test_check_authority("after restore " + str(group["name"]))
			_test_cohorts.append(result)
		await _test_settle()
		_test_cohorts.append(await _test_measure("final_restored_baseline", []))
		_test_check_authority("after final restored baseline")
		_report["paused_visibility_cost_profile"] = {
			"evidence_class": "ACTUAL_MAIN_PAUSED_DIAGNOSTIC_VISIBILITY_AND_BRIDGE_COMPONENT",
			"sample_count_per_cohort": _TEST_SAMPLE_COUNT, "cohorts": _test_cohorts,
			"source_binding": _test_source_binding, "fixture_source_sha256": FileAccess.get_sha256(get_script().resource_path),
			"root_currently_processing_scripts": root_processing,
			"authority_sha256_before": _test_hash(_test_authority_before), "authority_sha256_after": _test_hash(_authority_bytes()),
			"native_dbg_rng_sha256_before": _test_hash(_test_rng_before), "native_dbg_rng_sha256_after": _test_hash(_test_native_rng_bytes()),
			"tick_before": _test_tick_before, "tick_after": int(_kernel.call("current_tick")),
			"zero_pixel_readbacks": true, "no_os_input": true, "performance_acceptance": false, "production_visual_acceptance": false,
			"visibility_suppression_conditional": "Hiding Controls can change Container layout and other canvas rectangles; differences describe this diagnostic intervention, not isolated GPU cost or an authorized production removal.",
			"monitor_scope": "Performance render counters read at process_frame describe the most recent reported draw and may lag this sample; no post-draw await, no asserted sample-to-draw alignment. Engine process/drawn/physics deltas are separate from retained sample counts.",
			"not_covered": ["natural active attack animation", "production visual or privacy acceptance after hiding", "pure GPU timing", "independent disjoint costs or additive group deltas", "physical display refresh"],
		}
	else:
		_report["paused_visibility_cost_profile"] = {"source_binding": _test_source_binding, "not_run": true, "performance_acceptance": false, "production_visual_acceptance": false}
	print("V076_ACTUAL_MAIN_PAUSED_VISIBILITY_COST_PROFILE|status=%s" % ("PASS" if _failures.is_empty() else "FAIL"))
	await super._finish()


func _test_measure(label: String, targets: Array) -> Dictionary:
	var samples: Array[Dictionary] = []
	var intervals: Array[int] = []
	var before := _test_engine_counters()
	var began := Time.get_ticks_usec()
	var previous := began
	for unused in range(_TEST_SAMPLE_COUNT):
		await process_frame
		var now := Time.get_ticks_usec()
		intervals.append(now - previous)
		previous = now
		samples.append({"wall_elapsed_usec": now - began, "interval_usec": intervals.back(), "engine_counters": _test_engine_counters(), "draw_calls_last_monitor": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "objects_last_monitor": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), "primitives_last_monitor": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)})
	var ended := Time.get_ticks_usec()
	var after := _test_engine_counters()
	var elapsed := maxi(1, ended - began)
	var process_delta := int(after["process_frames"]) - int(before["process_frames"])
	var drawn_delta := int(after["frames_drawn"]) - int(before["frames_drawn"])
	intervals.sort()
	return {"label": label, "targets": targets, "main_viewport_size": root.size, "main_content_scale_size": root.content_scale_size, "retained_samples_count": samples.size(), "engine_counters_begin": before, "engine_counters_end": after, "engine_process_delta": process_delta, "engine_drawn_delta": drawn_delta, "engine_physics_delta": int(after["physics_frames"]) - int(before["physics_frames"]), "wall_usec": elapsed, "engine_process_fps": float(process_delta) * 1000000.0 / elapsed, "engine_drawn_fps": float(drawn_delta) * 1000000.0 / elapsed, "process_interval_p95_usec": intervals[clampi(ceili(intervals.size() * 0.95) - 1, 0, intervals.size() - 1)], "process_interval_max_usec": intervals.back(), "render_monitor_summary": _test_monitor_summary(samples), "samples": samples}


func _test_engine_counters() -> Dictionary:
	return {"process_frames": Engine.get_process_frames(), "frames_drawn": Engine.get_frames_drawn(), "physics_frames": Engine.get_physics_frames()}


func _test_monitor_summary(samples: Array[Dictionary]) -> Dictionary:
	var result := {}
	for field in ["draw_calls_last_monitor", "objects_last_monitor", "primitives_last_monitor"]:
		var values: Array[float] = []
		var total := 0.0
		for sample in samples:
			var value := float(sample[field])
			values.append(value)
			total += value
		values.sort()
		result[field] = {"mean": total / values.size(), "p95": values[clampi(ceili(values.size() * 0.95) - 1, 0, values.size() - 1)], "min": values.front(), "max": values.back()}
	return result


func _test_target_states(nodes: Array) -> Array:
	var states: Array = []
	for node in nodes:
		var control := node as Control
		states.append({"path": str(node.get_path()), "class": node.get_class(), "source": node.get_script().resource_path if node.get_script() != null else "", "local_visible": control.visible if control != null else null, "tree_visible": control.is_visible_in_tree() if control != null else null, "global_rect": {"position": control.get_global_rect().position, "size": control.get_global_rect().size} if control != null else null, "viewport_rect": {"position": control.get_viewport_rect().position, "size": control.get_viewport_rect().size} if control != null else null, "is_processing": node.is_processing(), "can_process": node.can_process(), "process_mode": node.process_mode})
	return states


func _test_processing_scripts(start: Node) -> Array:
	var result: Array = []
	var pending: Array[Node] = [start]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		for child in node.get_children():
			pending.append(child)
		if node.get_script() != null and node.is_processing() and node.can_process():
			result.append({"path": str(node.get_path()), "source": node.get_script().resource_path})
	return result


func _test_native_rng_bytes() -> PackedByteArray:
	var cursors := {}
	for actor in (_owner.get("_dbg_by_player") as Dictionary):
		var native := (_owner.get("_dbg_by_player") as Dictionary)[actor] as Object
		var state := native.get("_state") as Dictionary
		cursors[actor] = {"starter_rng": state.get("starter_rng"), "reshuffle_rng": state.get("reshuffle_rng")}
	return var_to_bytes(cursors)


func _test_check_authority(label: String) -> void:
	_expect(_authority_bytes() == _test_authority_before and _test_native_rng_bytes() == _test_rng_before and int(_kernel.call("current_tick")) == _test_tick_before, label + ": complete authority/native RNG/tick unchanged")


func _test_hash(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()


func _test_settle() -> void:
	await process_frame
	await process_frame
