extends SceneTree

## PRESENTATION_FIXTURE; component diagnosis, never a gameplay/drain PASS.
## Uses the actual production Map and marker scenes. No manual completion,
## rejection, cue clear, instant mode, authority DTO, or private ledger writes.
## Adapted setup: tests/planet_map_live_refresh_identity_test.gd:_apply_map,
## _map_payload and tests/v076_facility_visual_model_test.gd marker identity.

const MAP_SCENE: PackedScene = preload("res://scenes/ui/PlanetMapView.tscn")
const DIRECTOR_SCRIPT: Script = preload("res://scripts/presentation/v076_presentation_animation_director.gd")
const SOURCE_BINDINGS: Dictionary = {
	"res://scripts/ui/planet_map_view.gd": "e5b25e38541a2e5ee736b9d29f5f5da6be883fc271b5ae608c450ffbd68666ef",
	"res://scripts/ui/map/planet_city_marker.gd": "30215f9b4a368d173fa353d204c8f98fd534309d13bdec088997e72e79a3ceb6",
	"res://scripts/presentation/v076_presentation_animation_director.gd": "12a70d31e5c65704393bc211c3aae2594caaac900c441102b1fd0d205637183d",
	"res://scenes/ui/PlanetMapView.tscn": "ba9c576444a90a083700b3e0022e8b6b83d7e943b3cc16e70b7662d72e578b07",
	"res://scenes/ui/map/PlanetCityMarker.tscn": "56299a356b3539a02b3594f374beb8e6b09376a3bfde70cfacfe96811e1a316d",
}
const CASE_NAMES: Array[String] = [
	"normal", "same_slot_refresh", "replace_slot", "delete_after_start",
	"never_match", "same_slot_wrong_region", "delete_with_two_queued", "trace_off_control",
]
const OBSERVATION_SECONDS: float = 4.0
const WALL_LIMIT_SECONDS: float = 18.0

var _cases: Array[Dictionary] = []
var _by_receipt: Dictionary = {}
var _failures: Array[String] = []
var _start_msec: int = 0
var _finished: bool = false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_start_msec = Time.get_ticks_msec()
	create_timer(WALL_LIMIT_SECONDS).timeout.connect(_on_wall_limit)
	root.size = Vector2i(1200, 760)
	if not _verify_sources():
		await _finish("SOURCE_MISMATCH")
		return
	for case_name: String in CASE_NAMES:
		var viewport: SubViewport = SubViewport.new()
		viewport.size = Vector2i(720, 720)
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		var map_view: Control = MAP_SCENE.instantiate() as Control
		viewport.add_child(map_view)
		map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		map_view.set("programmatic_focus_animation_enabled", false)
		map_view.call("set_presentation_motion_policy", false, true, false)
		var initial_trace: Dictionary = map_view.call("facility_lifecycle_trace_snapshot", 4096) as Dictionary
		if bool(initial_trace.get("enabled", false)) != (OS.get_environment("V076_FACILITY_LIFECYCLE_TRACE") == "1"):
			_failures.append("initial_trace_default_or_explicit_env_mismatch:" + case_name)
		map_view.call("set_facility_lifecycle_trace_enabled", case_name != "trace_off_control")
		var director: Node = DIRECTOR_SCRIPT.new() as Node
		if not bool(director.call("load_cue_catalog")):
			_failures.append("director_catalog_missing:" + case_name)
		var receipt_id: String = "fixture.facility.lifecycle." + case_name
		var marker: Dictionary = _marker(case_name)
		var row: Dictionary = {
			"case": case_name, "receipt_id": receipt_id,
			"viewport": viewport, "map": map_view, "director": director,
			"marker": marker, "map_finished_signal_count": 0,
			"marker_finished_signal_count": 0, "director_finish_count": 0,
			"marker_instance_before": 0, "marker_instance_after": 0,
			"accepted": false, "mutation_applied": false,
			"receipt_ids": [receipt_id], "marker_finished_receipt_ids": [],
			"map_finished_receipt_ids": [], "director_finished_receipt_ids": [],
		}
		if case_name == "delete_with_two_queued":
			(row["receipt_ids"] as Array).append(receipt_id + ".queued.2")
		_cases.append(row)
		for queued_receipt_value: Variant in row["receipt_ids"] as Array:
			_by_receipt[str(queued_receipt_value)] = row
		map_view.connect("facility_presentation_finished", Callable(self, "_on_map_finished"))
	await process_frame
	for row: Dictionary in _cases:
		_apply_map(row["map"] as Control, [row["marker"]])
	await process_frame
	await process_frame
	for row: Dictionary in _cases:
		var map_view: Control = row["map"] as Control
		var marker: Dictionary = row["marker"] as Dictionary
		var receipt_id: String = str(row["receipt_id"])
		var case_name: String = str(row["case"])
		var node: Control = _marker_node(map_view, str(marker["slot_id"]))
		if node != null:
			row["marker_instance_before"] = node.get_instance_id()
			node.connect("facility_presentation_finished", Callable(self, "_on_marker_finished"))
		var requested_slot: String = str(marker["slot_id"])
		if case_name == "never_match":
			requested_slot += ".absent"
		var requested_region: String = str(marker["region_id"])
		if case_name == "same_slot_wrong_region":
			requested_region += ".wrong"
		var request: Dictionary = map_view.call(
			"request_facility_commit_presentation", str(marker["facility_id"]),
			requested_slot, "factory", "BUILD_NEW", receipt_id, requested_region
		) as Dictionary
		row["request_result"] = request.duplicate(true)
		row["accepted"] = bool(request.get("accepted", false))
		if not bool(row["accepted"]):
			_failures.append("initial_request_rejected:" + case_name)
			continue
		var envelope: Dictionary = {
			"schema": "V076PublicFacilityAnimationEnvelopeV1", "accepted": true,
			"receipt_id": receipt_id, "source_public_receipt_id": receipt_id,
			"cue_id": "FACILITY_BUILD", "receipt_kind": "facility_commit_receipt",
			"action_domain": "facility", "outcome_id": "facility_action_resolved",
			"facility_action_mode": "BUILD_NEW", "facility_type": "factory",
			"target_region_id": requested_region, "target_slot_id": requested_slot,
		}
		var queued: Dictionary = (row["director"] as Node).call(
			"enqueue_receipt", envelope, {"current_player_authorized": true}
		) as Dictionary
		row["director_enqueue_accepted"] = not queued.is_empty()
		if queued.is_empty():
			_failures.append("director_enqueue_rejected:" + case_name)
		if case_name == "delete_with_two_queued":
			_enqueue_second_receipt(row, map_view, marker, requested_slot, requested_region)
	# A single deferred Map dispatch must run before changing marker lifecycle.
	await process_frame
	await process_frame
	for row: Dictionary in _cases:
		row["after_dispatch"] = _snapshot(row)
		var case_name: String = str(row["case"])
		var dispatch_row: Dictionary = row["after_dispatch"] as Dictionary
		if case_name in ["normal", "same_slot_refresh", "replace_slot", "delete_after_start", "delete_with_two_queued"]:
			if str(dispatch_row["map_state"]) != "ACTIVE":
				_failures.append("active_window_not_observed:" + case_name)
		if case_name == "delete_with_two_queued" and (
			int(dispatch_row["marker_pending_count"]) != 1
			or str(dispatch_row["marker_active_receipt_id"]) != str(row["receipt_id"])
		):
			_failures.append("two_receipt_active_one_queue_one_not_observed")
	await create_timer(0.06).timeout
	for row: Dictionary in _cases:
		var case_name: String = str(row["case"])
		var map_view: Control = row["map"] as Control
		var marker: Dictionary = (row["marker"] as Dictionary).duplicate(true)
		if case_name == "same_slot_refresh":
			marker["level"] = 2
			marker["damage_revision"] = 2
			_apply_map(map_view, [marker])
			row["mutation_applied"] = true
		elif case_name == "replace_slot":
			marker["slot_id"] = str(marker["slot_id"]) + ".replacement"
			marker["facility_id"] = str(marker["facility_id"]) + ".replacement"
			_apply_map(map_view, [marker])
			row["mutation_applied"] = true
		elif case_name in ["delete_after_start", "delete_with_two_queued"]:
			_apply_map(map_view, [])
			row["mutation_applied"] = true
	await process_frame
	await process_frame
	for row: Dictionary in _cases:
		var node: Control = _marker_node(row["map"] as Control, str((row["marker"] as Dictionary)["slot_id"]))
		row["marker_instance_after"] = node.get_instance_id() if node != null else 0
		row["after_mutation"] = _snapshot(row)
	await create_timer(OBSERVATION_SECONDS).timeout
	for row: Dictionary in _cases:
		row["final"] = _snapshot(row)
		_verify_trace(row)
		var case_name: String = str(row["case"])
		var final_row: Dictionary = row["final"] as Dictionary
		if case_name == "normal" and (
			int(row["map_finished_signal_count"]) != 1
			or int(row["director_finish_count"]) != 1
			or str(final_row["map_state"]) != "FINISHED"
		):
			_failures.append("normal_control_failed")
		if case_name == "never_match" and (
			str(final_row["map_state"]) != "PENDING"
			or int(row["map_finished_signal_count"]) != 0
		):
			_failures.append("unmatched_control_not_pending")
		if case_name == "same_slot_wrong_region" and (
			str(final_row["map_state"]) != "REJECTED"
			or int(row["map_finished_signal_count"]) != 0
		):
			_failures.append("parity_control_not_rejected")
		if case_name == "delete_with_two_queued" and (
			int(row["marker_finished_signal_count"]) != 2
			or int(row["map_finished_signal_count"]) != 2
			or int(row["director_finish_count"]) != 2
			or (row["marker_finished_receipt_ids"] as Array) != (row["receipt_ids"] as Array)
			or (row["map_finished_receipt_ids"] as Array) != (row["receipt_ids"] as Array)
			or (row["director_finished_receipt_ids"] as Array) != (row["receipt_ids"] as Array)
			or not bool(final_row["all_receipts_drained"])
		):
			_failures.append("two_receipt_real_completion_order_failed")
	await _finish("DIAGNOSTIC_COMPLETE")


func _enqueue_second_receipt(
	row: Dictionary, map_view: Control, marker: Dictionary,
	requested_slot: String, requested_region: String
) -> void:
	var receipt_id: String = str((row["receipt_ids"] as Array)[1])
	var request: Dictionary = map_view.call(
		"request_facility_commit_presentation", str(marker["facility_id"]),
		requested_slot, "factory", "BUILD_NEW", receipt_id, requested_region
	) as Dictionary
	row["second_request_result"] = request.duplicate(true)
	if not bool(request.get("accepted", false)):
		_failures.append("second_real_map_request_rejected")
		return
	var envelope: Dictionary = {
		"schema": "V076PublicFacilityAnimationEnvelopeV1", "accepted": true,
		"receipt_id": receipt_id, "source_public_receipt_id": receipt_id,
		"cue_id": "FACILITY_BUILD", "receipt_kind": "facility_commit_receipt",
		"action_domain": "facility", "outcome_id": "facility_action_resolved",
		"facility_action_mode": "BUILD_NEW", "facility_type": "factory",
		"target_region_id": requested_region, "target_slot_id": requested_slot,
	}
	var queued: Dictionary = (row["director"] as Node).call(
		"enqueue_receipt", envelope, {"current_player_authorized": true}
	) as Dictionary
	if queued.is_empty():
		_failures.append("second_director_enqueue_rejected")


func _verify_sources() -> bool:
	for path_value: Variant in SOURCE_BINDINGS.keys():
		var path: String = str(path_value)
		var actual: String = FileAccess.get_sha256(path)
		if actual != str(SOURCE_BINDINGS[path]):
			_failures.append("source_mismatch:" + path + ":" + actual)
	return _failures.is_empty()


func _marker(case_name: String) -> Dictionary:
	return {
		"district": 0, "position": Vector2(360, 470), "level": 1, "tag": "F",
		"products": ["fixture.public.product"], "active": true,
		"facility_id": "fixture.facility." + case_name,
		"slot_id": "fixture.slot." + case_name, "region_id": "fixture.region.0",
		"facility_type": "factory", "damage_points": 0, "damage_revision": 1,
	}


func _apply_map(map_view: Control, cities: Array) -> void:
	var districts: Array = [{
		"name": "Fixture land", "terrain": "land", "center": Vector2(360, 470),
		"polygon": [Vector2(140, 220), Vector2(650, 210), Vector2(640, 730), Vector2(150, 740)],
		"neighbors": [], "products": [], "demands": [], "hp": 100, "damage": 0,
	}]
	map_view.call("set_map", districts, 1400.0, 950.0, 0,
		[Color("#0ea5e9")], [], [], [], [], cities, [], "", "all")


func _marker_node(map_view: Control, slot_id: String) -> Control:
	var nodes: Dictionary = map_view.get("_sceneized_city_marker_nodes_by_id") as Dictionary
	return nodes.get(slot_id, null) as Control


func _snapshot(row: Dictionary) -> Dictionary:
	var map_view: Control = row["map"] as Control
	var receipt_id: String = str(row["receipt_id"])
	var pending: Dictionary = map_view.get("_pending_facility_commit_animations") as Dictionary
	var active: Dictionary = map_view.get("_facility_presentation_active") as Dictionary
	var finished: Dictionary = map_view.get("_facility_presentation_finished") as Dictionary
	var rejected: Dictionary = map_view.get("_facility_presentation_rejected") as Dictionary
	var state: String = "UNKNOWN"
	if pending.has(receipt_id):
		state = "PENDING"
	elif active.has(receipt_id):
		state = "ACTIVE"
	elif finished.has(receipt_id):
		state = "FINISHED"
	elif rejected.has(receipt_id):
		state = "REJECTED"
	var director_snapshot: Dictionary = (row["director"] as Node).call("animation_debug_snapshot") as Dictionary
	var receipt_states: Dictionary = {}
	var all_finished: bool = true
	for queued_receipt_value: Variant in row["receipt_ids"] as Array:
		var queued_receipt_id: String = str(queued_receipt_value)
		var queued_state: String = "UNKNOWN"
		if pending.has(queued_receipt_id):
			queued_state = "PENDING"
		elif active.has(queued_receipt_id):
			queued_state = "ACTIVE"
		elif finished.has(queued_receipt_id):
			queued_state = "FINISHED"
		elif rejected.has(queued_receipt_id):
			queued_state = "REJECTED"
		receipt_states[queued_receipt_id] = queued_state
		all_finished = all_finished and queued_state == "FINISHED"
	var marker_node: Control = _marker_node(map_view, str((row["marker"] as Dictionary)["slot_id"]))
	var marker_debug: Dictionary = {}
	if marker_node != null:
		marker_debug = marker_node.call("debug_snapshot") as Dictionary
	return {
		"receipt_id": receipt_id, "map_state": state,
		"receipt_states": receipt_states,
		"all_receipts_drained": all_finished and int(director_snapshot.get("queued_cue_count", -1)) == 0,
		"marker_active_receipt_id": str(marker_debug.get("facility_presentation_active_receipt_id", "")),
		"marker_pending_count": int(marker_debug.get("facility_presentation_pending_count", -1)),
		"presentation_status": "COMPLETE" if state == "FINISHED" else ("REJECTED" if state == "REJECTED" else "INCOMPLETE"),
		"component_drained": state == "FINISHED" and int(director_snapshot.get("queued_cue_count", -1)) == 0,
		"pending_row": pending.get(receipt_id, {}), "active_row": active.get(receipt_id, {}),
		"finished_row": finished.get(receipt_id, {}), "rejected_row": rejected.get(receipt_id, {}),
		"director": director_snapshot, "msec_since_start": Time.get_ticks_msec() - _start_msec,
		"facility_lifecycle_trace": map_view.call("facility_lifecycle_trace_snapshot", 4096) as Dictionary,
	}


func _on_marker_finished(receipt_id: String, _evidence: Dictionary) -> void:
	if _by_receipt.has(receipt_id):
		var row: Dictionary = _by_receipt[receipt_id] as Dictionary
		row["marker_finished_signal_count"] = int(row["marker_finished_signal_count"]) + 1
		(row["marker_finished_receipt_ids"] as Array).append(receipt_id)


func _on_map_finished(receipt_id: String, evidence: Dictionary) -> void:
	if not _by_receipt.has(receipt_id):
		_failures.append("unexpected_map_completion:" + receipt_id)
		return
	var row: Dictionary = _by_receipt[receipt_id] as Dictionary
	row["map_finished_signal_count"] = int(row["map_finished_signal_count"]) + 1
	(row["map_finished_receipt_ids"] as Array).append(receipt_id)
	row["actual_completion_evidence"] = evidence.duplicate(true)
	# Exactly the production completion relationship: actual surface signal,
	# unchanged original ID, then Director.finish_receipt. Never called otherwise.
	if bool((row["director"] as Node).call("finish_receipt", receipt_id)):
		row["director_finish_count"] = int(row["director_finish_count"]) + 1
		(row["director_finished_receipt_ids"] as Array).append(receipt_id)
	else:
		_failures.append("actual_completion_director_id_missing:" + receipt_id)


func _verify_trace(row: Dictionary) -> void:
	var case_name: String = str(row["case"])
	var final: Dictionary = row["final"] as Dictionary
	var trace: Dictionary = final.get("facility_lifecycle_trace", {}) as Dictionary
	var edges: Array = trace.get("rows", []) as Array
	if case_name == "trace_off_control":
		if bool(trace.get("enabled", true)) or not edges.is_empty() or int(trace.get("retained_edge_count", -1)) != 0:
			_failures.append("trace_off_recorded_events")
		if str(final.get("map_state", "")) != "FINISHED" or int(row["map_finished_signal_count"]) != 1 or int(row["director_finish_count"]) != 1:
			_failures.append("trace_off_original_real_completion_changed")
		return
	if not bool(trace.get("enabled", false)) or edges.is_empty():
		_failures.append("trace_on_empty:" + case_name)
		return
	if edges.size() > 4096 or int(trace.get("dropped_edge_count", -1)) != 0 or int(trace.get("evicted_receipt_count", -1)) != 0 or int(trace.get("dropped_marker_count", -1)) != 0 or int(trace.get("export_omitted_edge_count", -1)) != 0:
		_failures.append("trace_capacity_or_capture_loss:" + case_name)
	if not _trace_is_pure(trace):
		_failures.append("trace_contains_object_or_resource:" + case_name)
	var by_receipt: Dictionary = {}
	for edge_variant: Variant in edges:
		var edge: Dictionary = edge_variant as Dictionary
		var id: String = str(edge.get("receipt_id", ""))
		if not (row["receipt_ids"] as Array).has(id):
			_failures.append("trace_unexpected_original_id:" + case_name)
		if not by_receipt.has(id):
			by_receipt[id] = []
		(by_receipt[id] as Array).append(str(edge.get("edge_name", "")))
		if (edge.get("queue_receipt_ids", []) as Array).size() > 16:
			_failures.append("trace_queue_prefix_exceeded:" + case_name)
	for id_variant: Variant in row["receipt_ids"] as Array:
		var id: String = str(id_variant)
		var names: Array = by_receipt.get(id, []) as Array
		if not names.has("map_queued_accepted"):
			_failures.append("trace_missing_map_acceptance:" + id)
		if case_name == "never_match":
			if names.has("map_matched") or names.has("marker_start") or names.has("marker_finish") or names.has("map_real_finished"):
				_failures.append("trace_nevermatch_fabricated_later_stage")
		elif case_name == "same_slot_wrong_region":
			if not names.has("map_late_rejected") or names.has("marker_start") or names.has("marker_finish") or names.has("map_real_finished"):
				_failures.append("trace_rejected_fabricated_real_completion")
		else:
			var sequence: Array[String] = ["map_queued_accepted", "map_matched", "marker_enqueue", "marker_start", "marker_finish", "map_real_finished"]
			var previous: int = -1
			for name: String in sequence:
				var position: int = names.find(name)
				if position <= previous:
					_failures.append("trace_missing_or_reordered_actual_edge:" + id + ":" + name)
				previous = position
			if not names.has("map_dispatched_accepted"):
				_failures.append("trace_missing_map_dispatch:" + id)
			if case_name in ["replace_slot", "delete_after_start", "delete_with_two_queued"]:
				if not names.has("retire_requested") or not names.has("retire_fade_started") or not names.has("marker_node_exit"):
					_failures.append("trace_missing_retirement_boundary:" + id)
				if names.find("retire_fade_started") < names.find("marker_finish"):
					_failures.append("trace_retirement_before_real_finish:" + id)
	# Getter export is a detached diagnostic DTO; mutating it cannot alter capture.
	var before_name: String = str((edges[0] as Dictionary).get("edge_name", ""))
	(edges[0] as Dictionary)["edge_name"] = "fixture.detached_export_mutation"
	var again: Dictionary = (row["map"] as Control).call("facility_lifecycle_trace_snapshot", 4096) as Dictionary
	var again_edges: Array = again.get("rows", []) as Array
	if again_edges.is_empty() or str((again_edges[0] as Dictionary).get("edge_name", "")) != before_name:
		_failures.append("trace_export_aliases_live_storage:" + case_name)
	(edges[0] as Dictionary)["edge_name"] = before_name


func _trace_is_pure(value: Variant) -> bool:
	if value is Dictionary:
		for key: Variant in value:
			if not (key is String or key is int) or not _trace_is_pure(value[key]):
				return false
		return true
	if value is Array:
		for element: Variant in value:
			if not _trace_is_pure(element):
				return false
		return true
	return value == null or value is String or value is int or value is float or value is bool


func _on_wall_limit() -> void:
	if not _finished:
		_failures.append("component_wall_limit_reached")
		await _finish("WATCHDOG_FAIL")


func _finish(status: String) -> void:
	if _finished:
		return
	_finished = true
	var results: Array[Dictionary] = []
	for row: Dictionary in _cases:
		var result: Dictionary = row.duplicate()
		result.erase("map")
		result.erase("director")
		result.erase("viewport")
		results.append(result)
	print("V076_FACILITY_MAP_LIFECYCLE_COMPONENT|" + JSON.stringify({
		"status": status, "component_controls_valid": _failures.is_empty(),
		"drain_pass_claimed": false, "elapsed_msec": Time.get_ticks_msec() - _start_msec,
		"failures": _failures, "cases": results,
	}))
	print("V076_FACILITY_LIFECYCLE_TRACE_COMPONENT|status=" + ("PASS" if _failures.is_empty() else "FAIL") + "|")
	for row: Dictionary in _cases:
		(row["director"] as Node).queue_free()
		(row["viewport"] as Node).queue_free()
	await process_frame
	await process_frame
	quit(0 if _failures.is_empty() else 1)
