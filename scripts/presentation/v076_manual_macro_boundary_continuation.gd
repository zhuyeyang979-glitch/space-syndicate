extends SceneTree
# Production uses only the static weak-owner factory. This MainLoop is also
# the explicit, isolated acceptance entry; no QA is instantiated by production.
const PATH := "res://scripts/presentation/v076_manual_macro_boundary_continuation.gd"
const OWNER := "res://scripts/v075_runtime/v075_runtime_owner.gd"
const FLOW := "res://scripts/v075_runtime/v075_application_flow.gd"
const PIECES := ["original_finish", "original_macro", "owner_prepare", "base_prepare",
	"base_actor", "base_finish", "owner_finish"]
const TYPES := {
	"kernel": "res://scripts/v076/simulation/v076_deterministic_kernel.gd",
	"combat": "res://scripts/v075/runtime/v075_combat_runtime_owner.gd",
	"private": "res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd",
	"production": "res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd",
}

static func create(owner: Object) -> Callable:
	var weak_owner: WeakRef = weakref(owner)
	var record: Dictionary = {}
	var metrics: Dictionary = {"source_witness": {}}
	for piece: String in PIECES:
		metrics[piece] = {"count": 0, "total_usec": 0, "max_usec": 0}
	return func(operation: String, candidate: Dictionary = {}) -> Dictionary:
		var live: Variant = weak_owner.get_ref()
		if not is_instance_valid(live) or not Thread.is_main_thread():
			return {"admitted": false, "accepted": false, "active": false, "status": "invalid"}
		if operation == "status":
			return _status(record)
		if operation == "metrics":
			return metrics.duplicate(true)
		if operation == "owned":
			return {"owned": is_same(candidate, record) and bool(record.get("executing", false))}
		if operation == "hold_flush":
			return {"held": not record.is_empty()}
		if operation == "intercept_macro":
			if record.is_empty():
				return {"suppress": false}
			if not bool(record.get("executing", false)) or not _guard(live, record, true):
				_fault(live, record, "manual_macro_scope_or_reentry")
			elif record["stage"] == "original_finish" and not bool(record["macro_requested"]):
				record["macro_requested"] = true
			elif record["stage"] == "original_macro" and bool(record["macro_requested"]) and not bool(record["macro_body_entered"]):
				record["macro_body_entered"] = true
				return {"suppress": false}
			else:
				_fault(live, record, "manual_macro_duplicate")
			return {"suppress": true}
		if operation == "intercept_begin":
			if record.is_empty():
				return {"suppress": false}
			if bool(record.get("executing", false)) and record["stage"] == "original_macro" \
					and bool(record["macro_body_entered"]) and not bool(record["begin_requested"]) \
					and _guard(live, record, true):
				record["begin_requested"] = true
			else:
				_fault(live, record, "manual_begin_duplicate_or_scope")
			return {"suppress": true}
		var port: Variant = candidate.get("port")
		if not _native_port(live, port):
			return {"admitted": false, "accepted": false, "reason_code": "manual_port_invalid"}
		if operation == "projection_capture":
			var sequence: int = int(candidate.get("sequence", 0))
			var captured: Variant = live._v076_projection_records.get(sequence)
			if record.is_empty() or not bool(record.get("executing", false)) or not live._v076_projection_scope \
					or not _manual_capture_actual(live, captured, sequence) or captured.get("generation") != live._v075_snapshot_generation \
					or (record["captures"] as Dictionary).has(sequence):
				if not record.is_empty():
					_fault(live, record, "manual_projection_capture_invalid")
				return {"accepted": false}
			record["captures"][sequence] = {"record": captured, "bytes": var_to_bytes(captured), "started": false}
			return {"accepted": true}
		if operation in ["projection_owned", "projection_prepare"]:
			var sequence: int = int(candidate.get("sequence", 0))
			var captured: Variant = live._v076_projection_records.get(sequence)
			var owned: bool = not record.is_empty() and (record.get("captures", {}) as Dictionary).has(sequence)
			if not owned:
				return {"owned": false, "accepted": false}
			var binding: Dictionary = record["captures"][sequence]
			var actual: bool = _manual_capture_actual(live, captured, sequence) and is_same(binding["record"], captured)
			if operation == "projection_owned":
				return {"owned": true, "accepted": actual}
			var head: Dictionary = {} if port._v076_projection_fifo.is_empty() else port._v076_projection_fifo[0]
			if not actual or bool(binding["started"]) or record["stage"] != "complete" or not bool(record["taken"]) \
					or bool(port._v076_projection_capture_active) or live._v076_projection_scope \
					or live._v076_projection_order.is_empty() or live._v076_projection_order[0] != sequence \
					or head.get("kind") != "captured_projection" or int(head.get("sequence", 0)) != sequence \
					or var_to_bytes(captured) != binding["bytes"] or not _guard(live, record, true):
				_fault(live, record, "manual_projection_head_witness_invalid")
				return {"owned": true, "accepted": false}
			binding["started"] = true # Native map completion is never replayed after entry.
			return {"owned": true, "accepted": true}
		if operation == "shutdown":
			record.clear()
			return {"accepted": true}
		if operation == "admit":
			if not record.is_empty():
				return {"admitted": false, "reason_code": "manual_scope_already_owned"}
			if OS.get_environment("V076_MANUAL_MACRO_CONTINUATION") != "1" \
					or not _intake_ready(live, port, candidate):
				return {"admitted": false, "legacy_fallback": true}
			var objects: Dictionary = _objects(live, port)
			if objects.is_empty():
				return {"admitted": false, "legacy_fallback": true}
			var native_policy: PackedByteArray = _policy(live)
			if native_policy.is_empty():
				return {"admitted": false, "legacy_fallback": true}
			var sources: Dictionary = {"statistics": metrics["source_witness"]}
			for obj: Variant in [live, port, objects["kernel"], objects["combat"], objects["private"], objects["production"]]:
				if not _sources(obj.get_script(), sources):
					return {"admitted": false, "legacy_fallback": true}
			if not _source_guard(sources):
				return {"admitted": false, "legacy_fallback": true}
			record.merge({
				"flow": weakref(port), "objects": objects, "sources": sources,
				"policy": native_policy, "match": str(live._match_id),
				"session": int(port._session_sequence), "players": live._player_ids.duplicate(),
				"local": str(live._local_player_id), "automate": bool(live._automate_local_human),
				"clock": int(live._clock_msec), "tick": int(live._v076_last_committed_tick),
				"remainder": int(objects["kernel"]._elapsed_remainder_us),
				"batch": int(live._batch_number), "expected_batch": int(live._batch_number),
				"expected_phase": str(live._phase), "stage": "original_finish",
				"actor": str(candidate["actor"]), "intent_id": str(candidate["intent_id"]),
				"actor_index": 0, "last_frame": -1, "entered_frame": -1,
				"executing": false, "macro_requested": false, "macro_body_entered": false,
				"begin_requested": false, "receipt": {}, "taken": false, "fault": "",
				"step_count": 0, "fault_count": 0, "captures": {},
			})
			var captured: Dictionary = live.begin_v076_projection_capture(
				port, "flow.%s.session.%s" % [str(port.get_instance_id()), str(port._session_sequence)])
			if not bool(captured.get("accepted", false)):
				record.clear()
				return {"admitted": false, "reason_code": "manual_capture_begin_failed"}
			return {"admitted": true, "status": "pending"}
		if record.is_empty() or record["flow"].get_ref() != port:
			return {"accepted": false, "reason_code": "manual_scope_missing"}
		if operation == "take_receipt":
			if record["stage"] != "complete" or not str(record["fault"]).is_empty() or bool(record["taken"]):
				return {"available": false}
			if not _guard(live, record, true):
				_fault(live, record, "manual_receipt_source_identity_clock_drift")
				return {"available": false}
			record["taken"] = true
			return {"available": true, "result": (record["receipt"] as Dictionary).duplicate(true)}
		if operation == "fifo_complete":
			if not _guard(live, record, true):
				_fault(live, record, "manual_release_source_identity_clock_drift")
				return {"accepted": false, "reason_code": str(record["fault"])}
			if record["stage"] != "complete" or not bool(record["taken"]) \
					or not str(record["fault"]).is_empty() or bool(port._v076_projection_capture_active) \
					or not port._v076_projection_fifo.is_empty() or live._v076_projection_pending():
				return {"accepted": false, "reason_code": "manual_fifo_fence_incomplete"}
			var pending_flush: bool = bool(live._projection_emit_pending)
			record.clear()
			if pending_flush:
				live.call_deferred("_flush_v076_coalesced_projection")
			return {"accepted": true}
		if operation != "resume":
			return {"accepted": false, "reason_code": "manual_operation_invalid"}
		if not str(record["fault"]).is_empty() or record["stage"] == "complete":
			return _status(record)
		var frame: int = Engine.get_process_frames()
		if bool(record["executing"]):
			if int(record["entered_frame"]) != frame:
				_fault(live, record, "manual_piece_did_not_return")
			return _status(record)
		if int(record["last_frame"]) == frame:
			return _status(record)
		if not _guard(live, record, true):
			_fault(live, record, "manual_source_identity_clock_drift")
			return _status(record)
		var stage: String = str(record["stage"])
		record["last_frame"] = frame
		record["entered_frame"] = frame
		record["executing"] = true
		if _qa_inject("before", stage):
			_fault(live, record, "manual_qa_before_" + stage)
			record["executing"] = false
			return _status(record)
		var started: int = Time.get_ticks_usec()
		var result: Dictionary = live._v076_manual_original_piece(record)
		record["executing"] = false
		var elapsed: int = Time.get_ticks_usec() - started
		var metric: Dictionary = metrics[stage]
		metric["count"] = int(metric["count"]) + 1
		metric["total_usec"] = int(metric["total_usec"]) + elapsed
		metric["max_usec"] = maxi(int(metric["max_usec"]), elapsed)
		record["step_count"] = int(record["step_count"]) + 1
		if _qa_inject("after", stage):
			_fault(live, record, "manual_qa_after_" + stage)
		if not str(record["fault"]).is_empty():
			return _status(record)
		if not bool(result.get("ok", false)) or not _guard(live, record, false):
			_fault(live, record, "manual_piece_failed_or_drift")
			return _status(record)
		if not _advance(live, record, stage, result):
			_fault(live, record, "manual_original_transition_invalid")
		return _status(record)

static func _manual_capture_actual(o: Variant, captured: Variant, sequence: int) -> bool:
	return captured is Dictionary and sequence > 0 and o._v076_projection_records.has(sequence) \
		and is_same(captured, o._v076_projection_records[sequence]) and o._v076_projection_order.has(sequence) \
		and captured.get("sequence") == sequence and captured.get("session_id") == o._v076_projection_session \
		and captured.get("viewer_id") == o._local_player_id and not bool(captured.get("reserved_capture", false)) \
		and captured.get("job") == null and not bool(captured.get("sync_fallback", false))

static func _status(r: Dictionary) -> Dictionary:
	return {"active": not r.is_empty(), "status": "idle" if r.is_empty() else (
		"failed" if not str(r.get("fault", "")).is_empty() else (
		"complete" if r.get("stage", "") == "complete" else "pending")),
		"stage": str(r.get("stage", "idle")), "actor_index": int(r.get("actor_index", 0)),
		"step_count": int(r.get("step_count", 0)), "fault_count": int(r.get("fault_count", 0)),
		"reason_code": str(r.get("fault", ""))}

static func _native_port(o: Variant, f: Variant) -> bool:
	return is_instance_valid(f) and o.get_parent() == f and o._v076_projection_port == f \
		and o.get_script() == load(OWNER) and f.get_script() == load(FLOW) \
		and f.get_script().get_script_constant_map().get(&"PlayerMapReadOwner") == o.get_script() \
		and f._runtime_owner == o

static func _objects(o: Variant, f: Variant) -> Dictionary:
	var found: Dictionary = {"kernel": o._v076_time_kernel, "combat": o._combat_owner,
		"private": f._v076_private_direct_action_owner, "production": f._v076_production_adapter}
	for key: String in TYPES:
		var obj: Variant = found[key]
		if not is_instance_valid(obj) or obj.get_script() != load(str(TYPES[key])):
			return {}
	var cached: Variant = o._player_map_adapters.get(str(o._local_player_id))
	if not cached is RefCounted or cached.get_script() != load("res://scripts/v074/player/v074_player_map_projection_adapter.gd"):
		return {}
	found["map_adapter"] = cached
	if found["kernel"] != f._v076_kernel or found["combat"] != f._combat_owner \
			or found["production"] != o._v076_monster_production_adapter:
		return {}
	return found

static func _quiet(o: Variant, f: Variant) -> bool:
	var k: Variant = o._v076_time_kernel
	return is_instance_valid(k) and not bool(k._advancing) and not bool(k._tick_consumer_active) \
		and not bool(k._tick_consumer_pending) and not bool(k._tick_consumer_pending_mode) \
		and str(k._world_consumer_failure).is_empty() and int(f._v076_ai_pending_tick) == 0 \
		and not bool(f._v076_private_tick_active) and not bool(f._v076_batch_runtime_active) \
		and not bool(o._v076_ai_pending_lane_active) and o._v076_ai_pending_state.is_empty() \
		and not bool((o._v076_batch_maintenance.call("status") as Dictionary).get("active", false)) \
		and o._v076_military_projection_continuation.is_empty() and not o.v076_private_skill_facility_plan_waiting() \
		and str(f._v076_ai_pending_fault).is_empty() and str(f._v076_projection_barrier_fault).is_empty()

static func _intake_ready(o: Variant, f: Variant, c: Dictionary) -> bool:
	if not bool(o._v076_world_time_enabled) or bool(o._projection_emit_coalesced) or not _quiet(o, f) \
			or f._v076_projection_barrier_active() or o._v076_projection_pending() \
			or not f._v076_ai_buffered_inputs.is_empty() or str(o._phase) != "maintenance" \
			or str(c.get("actor", "")) != str(o._local_player_id) \
			or str(c.get("intent_id", "")).is_empty() \
			or str(f._v076_manual_macro_intent.get("intent_kind", "")) != "maintenance.finish" \
			or str(f._v076_manual_macro_intent.get("intent_id", "")).strip_edges() != str(c["intent_id"]) \
			or int(o._v076_last_committed_tick) != int(o._v076_time_kernel._current_tick):
		return false
	for actor: String in o._player_ids:
		if bool(o._maintenance_done.get(actor, false)) == (actor == str(c["actor"])):
			return false
	return true

static func _policy(o: Variant) -> PackedByteArray:
	var old_helper: Variant = load("res://scripts/presentation/v076_batch_combat_maintenance_pending.gd")
	var native: PackedByteArray = old_helper._policy_packet(o)
	if native.is_empty():
		return PackedByteArray()
	return var_to_bytes([o._v076_chapter_start_contract, o._v076_commodity_policy, native])


static func _source_fail(found: Dictionary, reason: String) -> bool:
	found["error"] = reason
	return false

static func _source_constants(script: GDScript) -> Dictionary:
	var result: Dictionary = {}
	var raw: Dictionary = script.get_script_constant_map()
	for raw_key: Variant in raw:
		var value: Variant = raw[raw_key]
		if value is Script:
			if not value is GDScript:
				return {"ok": false}
			var name: String = str(raw_key)
			if result.has(name):
				return {"ok": false}
			result[name] = value
	return {"ok": true, "items": result}

static func _sources(script: Variant, found: Dictionary, parent: Variant = null,
		kind: String = "", key: String = "") -> bool:
	if not found.has("nodes"):
		found.merge({"nodes": {}, "files": {}, "roots": [], "error": ""})
	if not str(found["error"]).is_empty():
		return false
	if not script is GDScript:
		return _source_fail(found, "source_script_type")
	var nodes: Dictionary = found["nodes"]
	var files: Dictionary = found["files"]
	var id: int = script.get_instance_id()
	var path: String = script.resource_path
	if path.get_slice("::", 0) == "res://scripts/main.gd":
		return _source_fail(found, "source_forbidden_path")
	if parent == null:
		if not (found["roots"] as Array).has(id):
			(found["roots"] as Array).append(id)
	else:
		if not parent is GDScript:
			return _source_fail(found, "source_parent_type")
		if kind == "base":
			if not is_same(parent.get_base_script(), script):
				return _source_fail(found, "source_base_edge")
		elif kind == "const":
			var parent_id: int = parent.get_instance_id()
			var actual: Dictionary = {"ok": true, "items": nodes[parent_id]["constants"]} if nodes.has(parent_id) else _source_constants(parent)
			if not bool(actual.get("ok", false)) or not (actual["items"] as Dictionary).has(key) \
					or not is_same(actual["items"][key], script):
				return _source_fail(found, "source_constant_edge")
		else:
			return _source_fail(found, "source_edge_kind")
	if nodes.has(id):
		return is_same(nodes[id]["script"], script)
	var constants: Dictionary = _source_constants(script)
	if not bool(constants.get("ok", false)):
		return _source_fail(found, "source_constant_type")
	var base: Variant = script.get_base_script()
	if base != null and not base is GDScript:
		return _source_fail(found, "source_base_type")
	var file_path := ""
	if not path.is_empty() and not path.contains("::"):
		if not path.begins_with("res://") or not path.ends_with(".gd") \
				or path.simplify_path() != path or not FileAccess.file_exists(path):
			return _source_fail(found, "source_file_path:" + path)
		if not is_same(load(path), script):
			return _source_fail(found, "source_file_identity:" + path)
		var sample: Dictionary = _source_file_sample(path, found.get("statistics", {}))
		if sample.is_empty() or script.source_code != sample["text"]:
			return _source_fail(found, "source_file_memory_bytes:" + path)
		if files.has(path) and int(files[path]["id"]) != id:
			return _source_fail(found, "source_file_identity_collision")
		file_path = path
		files[path] = {"id": id, "sha": sample["sha"], "bytes": sample["bytes"]}
	if parent == null and file_path.is_empty():
		return _source_fail(found, "source_unanchored_root")
	nodes[id] = {"script": script, "source": script.source_code,
		"rawpath": path, "file": file_path, "base": base, "constants": constants["items"]}
	if base != null and not _sources(base, found, script, "base"):
		return false
	for name: String in nodes[id]["constants"]:
		if not _sources(nodes[id]["constants"][name], found, script, "const", name):
			return false
	return true

static func _source_anchor_guard(found: Dictionary) -> bool:
	var nodes: Dictionary = found["nodes"]
	var anchors: Dictionary = {}
	for path: String in found["files"]:
		anchors[int(found["files"][path]["id"])] = {path: true}
	var changed := true
	while changed:
		changed = false
		for id: int in nodes:
			if not anchors.has(id):
				continue
			var node: Dictionary = nodes[id]
			var inherited: Dictionary = {}
			if node["base"] != null:
				var base_id: int = node["base"].get_instance_id()
				if not nodes.has(base_id):
					return false
				inherited = nodes[base_id]["constants"]
			for name: String in node["constants"]:
				var child: GDScript = node["constants"][name]
				if inherited.has(name) and is_same(inherited[name], child):
					continue
				var child_id: int = child.get_instance_id()
				if not nodes.has(child_id):
					return false
				if not str(nodes[child_id]["file"]).is_empty():
					continue
				if not anchors.has(child_id):
					anchors[child_id] = {}
				for origin: String in anchors[id]:
					var raw: String = nodes[child_id]["rawpath"]
					if not raw.is_empty() and raw.get_slice("::", 0) != origin:
						continue
					if not anchors[child_id].has(origin):
						anchors[child_id][origin] = true
						changed = true
	for id: int in nodes:
		if not anchors.has(id) or (anchors[id] as Dictionary).is_empty():
			return false
	return true

static func _source_file_sample(path: String, statistics: Dictionary) -> Dictionary:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	statistics["file_read_calls"] = int(statistics.get("file_read_calls", 0)) + 1
	statistics["bytes_read"] = int(statistics.get("bytes_read", 0)) + bytes.size()
	var hasher := HashingContext.new()
	if bytes.is_empty() or hasher.start(HashingContext.HASH_SHA256) != OK or hasher.update(bytes) != OK:
		return {}
	return {"sha": hasher.finish().hex_encode(), "bytes": bytes.size(), "text": bytes.get_string_from_utf8()}

static func _source_guard(found: Dictionary) -> bool:
	var statistics: Dictionary = found.get("statistics", {})
	var started: int = Time.get_ticks_usec()
	var result: bool = _source_guard_body(found)
	var elapsed: int = Time.get_ticks_usec() - started
	statistics["guard_count"] = int(statistics.get("guard_count", 0)) + 1
	statistics["guard_total_usec"] = int(statistics.get("guard_total_usec", 0)) + elapsed
	statistics["guard_max_usec"] = maxi(int(statistics.get("guard_max_usec", 0)), elapsed)
	return result

static func _source_guard_body(found: Dictionary) -> bool:
	if not str(found.get("error", "")).is_empty() or not found.has("nodes") \
			or not found.has("files") or not found.has("roots") or (found["roots"] as Array).is_empty():
		return false
	var nodes: Dictionary = found["nodes"]
	for id: int in nodes:
		var node: Dictionary = nodes[id]
		var script: GDScript = node["script"]
		if not is_instance_valid(script) or script.get_instance_id() != id \
				or script.resource_path != node["rawpath"] or script.source_code != node["source"] \
				or not is_same(script.get_base_script(), node["base"]):
			return false
		if node["base"] != null and not nodes.has(node["base"].get_instance_id()):
			return false
		var current: Dictionary = _source_constants(script)
		if not bool(current.get("ok", false)):
			return false
		var actual: Dictionary = current["items"]
		var saved: Dictionary = node["constants"]
		if actual.size() != saved.size():
			return false
		for name: String in saved:
			if not actual.has(name) or not is_same(actual[name], saved[name]) \
					or not nodes.has(saved[name].get_instance_id()):
				return false
	for path: String in found["files"]:
		if not path.begins_with("res://") or not path.ends_with(".gd") or path.contains("::") \
				or path.simplify_path() != path or path == "res://scripts/main.gd" \
				or not FileAccess.file_exists(path):
			return false
		var file: Dictionary = found["files"][path]
		var id: int = int(file["id"])
		if not nodes.has(id) or str(nodes[id]["file"]) != path \
				or not is_same(load(path), nodes[id]["script"]):
			return false
		var sample: Dictionary = _source_file_sample(path, found.get("statistics", {}))
		if sample.is_empty() or sample["sha"] != file["sha"] or int(sample["bytes"]) != int(file["bytes"]) or sample["text"] != nodes[id]["source"]:
			return false
	for id: int in found["roots"]:
		if not nodes.has(id) or str(nodes[id]["file"]).is_empty():
			return false
	return _source_anchor_guard(found)

static func _guard(o: Variant, r: Dictionary, state: bool) -> bool:
	var f: Variant = r["flow"].get_ref()
	if not _native_port(o, f) or not _quiet(o, f) or str(o._match_id) != r["match"] \
			or int(f._session_sequence) != int(r["session"]) or o._player_ids != r["players"] \
			or str(o._local_player_id) != r["local"] or bool(o._automate_local_human) != bool(r["automate"]) \
			or int(o._clock_msec) != int(r["clock"]) or int(o._v076_last_committed_tick) != int(r["tick"]) \
			or int(o._v076_time_kernel._current_tick) != int(r["tick"]) \
			or int(o._v076_time_kernel._elapsed_remainder_us) != int(r["remainder"]) \
			or _policy(o) != r["policy"] or str(o._phase) == "failed":
		return false
	var objects: Dictionary = _objects(o, f)
	if objects.size() != (r["objects"] as Dictionary).size():
		return false
	for key: String in objects:
		if objects[key] != r["objects"][key]:
			return false
	if state and (int(o._batch_number) != int(r["expected_batch"]) or str(o._phase) != r["expected_phase"]):
		return false
	return _source_guard(r["sources"] as Dictionary)


static func _advance(o: Variant, r: Dictionary, stage: String, result: Dictionary) -> bool:
	if stage == "base_prepare":
		if int(o._batch_number) != int(r["batch"]) + 1 or str(o._phase) != "submission":
			return false
		r["expected_batch"] = int(o._batch_number)
		r["expected_phase"] = "submission"
	elif stage == "original_macro":
		if int(o._batch_number) != int(r["batch"]):
			return false
		if bool(r["begin_requested"]):
			if str(o._phase) != "maintenance":
				return false
		elif str(o._phase) not in ["terminal_draining", "settled"]:
			return false
		r["expected_phase"] = str(o._phase)
	elif int(o._batch_number) != int(r["expected_batch"]) or str(o._phase) != r["expected_phase"]:
		return false
	match stage:
		"original_finish":
			r["receipt"] = (result.get("receipt", {}) as Dictionary).duplicate(true)
			if not bool(r["receipt"].get("success", false)) or not bool(o._maintenance_done.get(str(r["actor"]), false)) or not bool(r["macro_requested"]):
				return false
			r["stage"] = "original_macro" if bool(r["macro_requested"]) else "complete"
		"original_macro":
			r["stage"] = "owner_prepare" if bool(r["begin_requested"]) else "complete"
		"owner_prepare": r["stage"] = "base_prepare"
		"base_prepare": r["stage"] = "base_actor"
		"base_actor":
			r["actor_index"] = int(r["actor_index"]) + 1
			if int(r["actor_index"]) == (r["players"] as Array).size():
				r["stage"] = "base_finish"
		"base_finish": r["stage"] = "owner_finish"
		"owner_finish": r["stage"] = "complete"
	return true

static func _fault(o: Variant, r: Dictionary, reason: String) -> void:
	if not str(r.get("fault", "")).is_empty():
		return
	r["fault"] = reason
	r["fault_count"] = 1
	var f: Variant = r["flow"].get_ref()
	if _native_port(o, f):
		f._fail_v076_manual_macro(reason)

static func _qa_inject(where: String, stage: String) -> bool:
	var loop: Variant = Engine.get_main_loop()
	return OS.get_environment("V076_MANUAL_MACRO_QA") == "1" \
		and is_instance_valid(loop) and loop.get_script() != null \
		and loop.get_script().resource_path == PATH \
		and OS.get_environment("V076_MANUAL_MACRO_QA_FAIL") == where + ":" + stage


# This QA entry is explicit and never instantiated by production.
var _qa_root := ""
var _qa_failures: Array[String] = []
var _qa_checks := 0
var _qa_commands: Array = []
var _qa_events: Array = []
var _qa_native_events: Array = []
var _qa_transport: Array = []
var _qa_steps: Array = []
var _qa_call_usec: Array = []
var _qa_owner: Node
var _qa_identity_proofs: Array = []
var _qa_capture: RefCounted
var _qa_recording := false
var _qa_snapshots := 0
var _qa_faults: Array = []
var _qa_write_total := 0
const QA_BUDGET := 268435456
const QA_CHANNELS := ["projection_changed", "receipt_ready", "owner_private_receipt_ready",
	"deck_lifecycle_presentation_receipt_ready", "track_presentation_receipt_ready",
	"public_resolution_ready", "final_settlement_presented", "runtime_fault_presented",
	"pacing_state_changed", "playtest_observation_ready", "combat_presentation_cue_ready"]

func _init() -> void:
	call_deferred("_qa_run")

func _qa_expect(ok: bool, label: String) -> void:
	_qa_checks += 1
	if not ok:
		_qa_failures.append(label)
		print("MANUAL_QA_CHECK_FAIL|" + label)

func _qa_write(name: String, bytes: PackedByteArray) -> bool:
	var path: String = _qa_root.path_join(name)
	if FileAccess.file_exists(path) or _qa_write_total + bytes.size() > QA_BUDGET:
		_qa_expect(false, "fresh bounded evidence " + name)
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_qa_expect(false, "open evidence " + name)
		return false
	file.store_buffer(bytes)
	file.flush()
	var valid: bool = file.get_error() == OK and file.get_length() == bytes.size()
	file.close()
	_qa_write_total += bytes.size()
	_qa_expect(valid, "complete evidence " + name)
	return valid

func _qa_intent(flow: Node, kind: String, params: Dictionary = {}) -> Dictionary:
	var intent: Dictionary = flow.call("issue_intent", kind, params) as Dictionary
	var result: Dictionary = flow.call("submit_intent", intent) as Dictionary
	_qa_commands.append({"intent": intent.duplicate(true), "result": result.duplicate(true)})
	return result

func _qa_pending(flow: Node, owner: Node) -> bool:
	return int(flow.get("_v076_ai_pending_tick")) > 0 \
		or bool((flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)) \
		or bool(owner.get("_projection_emit_pending")) or bool(owner.get("_v076_projection_flush_scheduled"))

func _qa_fault(flow: Node, kernel: Node) -> bool:
	return not str(flow.get("_v076_ai_pending_fault")).is_empty() \
		or not str(flow.get("_v076_projection_barrier_fault")).is_empty() \
		or not str(kernel.get("_world_consumer_failure")).is_empty()

func _qa_drain(flow: Node, owner: Node, kernel: Node) -> bool:
	for unused: int in range(1800):
		if _qa_fault(flow, kernel):
			return false
		if not _qa_pending(flow, owner):
			return true
		flow.call("_process", 0.0)
		await process_frame
	return false

func _qa_last_ready(owner: Node) -> bool:
	if str(owner.call("phase")) != "maintenance":
		return false
	var local: String = str(owner.call("local_player_id"))
	for actor: String in owner.call("player_ids") as Array:
		if bool((owner.get("_maintenance_done") as Dictionary).get(actor, false)) == (actor == local):
			return false
	return true

func _qa_event(dto: Dictionary, channel: String) -> void:
	if not _qa_recording:
		return
	var event: Dictionary = {"channel": channel, "dto": dto.duplicate(true)}
	_qa_events.append(var_to_bytes(event))
	if channel == "receipt_ready" and str(dto.get("schema", "")) == "V076BufferedApplicationInputV1":
		_qa_transport.append(var_to_bytes(event))
	else:
		_qa_native_events.append(var_to_bytes(event))
	if channel == "projection_changed":
		_qa_snapshots += 1
		var identity: Dictionary = dto.get("map_player_read_model_identity", {}) as Dictionary
		var adapter: Variant = (_qa_owner.get("_player_map_adapters") as Dictionary).get(str(dto.get("viewer_id", "")))
		var proof: bool = is_instance_valid(adapter) and adapter.get_script() == load("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
		proof = proof and identity == adapter.call("read_model_identity") and str(identity.get("adapter_instance_id", "")) == str(adapter.get_instance_id())
		_qa_identity_proofs.append({"actual_identity": identity.duplicate(true), "actual_instance": str(adapter.get_instance_id()) if is_instance_valid(adapter) else "", "valid": proof})
		_qa_expect(proof, "whole native projection producer identity")
	if channel == "runtime_fault_presented":
		_qa_faults.append(dto.duplicate(true))

func _qa_clock(owner: Node, kernel: Node) -> Array:
	return [owner.get("_clock_msec"), kernel.call("current_tick"),
		kernel.get("_elapsed_remainder_us"), owner.get("_v076_last_committed_tick")]

func _qa_flow_state(flow: Node) -> Dictionary:
	var state: Dictionary = {}
	for key: String in ["_session_sequence", "_intent_sequence", "_last_receipt",
		"_v076_ai_buffered_inputs", "_v076_ai_pending_tick",
		"_v076_ai_pending_nonce", "_v076_private_tick_active", "_v076_batch_runtime_active",
		"_v076_pending_elapsed_us", "_v076_decision_held_elapsed_us", "_v076_gated_pending_elapsed_us",
		"_v076_projection_barrier_elapsed_us", "_v076_projection_fifo", "_v076_projection_capture_active",
		"_playtest_pace_multiplier", "_effective_playtest_pace_multiplier", "_fast_forward_active",
		"_v076_projection_barrier_fault", "_v076_ai_pending_fault"]:
		var value: Variant = flow.get(key)
		state[key] = value.duplicate(true) if value is Array or value is Dictionary else value
	return state

func _qa_authority(owner: Node, kernel: Node, flow: Node) -> PackedByteArray:
	var ctx: Dictionary = {"owner": owner, "kernel": kernel}
	var values: Dictionary = bytes_to_var(_qa_known_authority(ctx))
	values["flow_complete_semantic_inventory"] = _qa_flow_state(flow)
	values["owner_world_clock_policy"] = [owner.get("_v076_last_committed_tick"),
		owner.get("_v076_world_time_enabled"), owner.get("_v076_chapter_start_contract"),
		owner.get("_v076_commodity_policy")]
	return var_to_bytes(values)

func _qa_run() -> void:
	if Engine.get_main_loop() != self or OS.get_environment("V076_MANUAL_MACRO_QA") != "1":
		push_error("Explicit isolated manual macro QA required")
		quit(2)
		return
	_qa_root = OS.get_environment("V076_MANUAL_MACRO_QA_ROOT").replace("\\", "/").simplify_path()
	var allowed: String = "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/manual-macro-three-file-20261015T095046194Z/"
	if not _qa_root.begins_with(allowed) or not DirAccess.dir_exists_absolute(_qa_root):
		push_error("Guarded fresh E evidence root required")
		quit(2)
		return
	if OS.get_environment("V076_MANUAL_MACRO_QA_MODE") == "source_witness":
		await _qa_witness_run()
		return
	var program: PackedScene = load("res://scenes/runtime/V075RuntimeComposition.tscn")
	var flow: Node = program.instantiate()
	root.add_child(flow)
	await process_frame
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	var owner: Node = flow.get_node("V075RuntimeOwner")
	var kernel: Node = flow.get_node("V076DeterministicKernel")
	_qa_owner = owner
	_qa_capture = (load("res://tests/fixtures/v076_screen_steps_native_authority_capture.gd") as GDScript).new()
	var count: int = 4
	if not OS.get_environment("V076_MANUAL_MACRO_QA_PLAYERS").is_empty():
		count = int(OS.get_environment("V076_MANUAL_MACRO_QA_PLAYERS"))
	var started: Dictionary = _qa_intent(flow, "new_game.start", {"player_count": count, "seed": 900626424,
		"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	_qa_expect(bool(started.get("accepted", false)), "official real new game")
	_qa_expect(bool(flow.get("_composition_ready")) and bool(flow.get("_v076_production_ready"))
		and bool(flow.get("_v076_monster_production_ready")) and owner.get("_v076_time_kernel") == kernel
		and owner.get("_v076_projection_port") == flow, "natural production identity and readiness")
	if not bool(started.get("accepted", false)) or not await _qa_drain(flow, owner, kernel):
		await _qa_finish(flow, owner, kernel, {"setup_failed": true})
		return
	if OS.get_environment("V076_MANUAL_MACRO_QA_MODE") == "map_producer_local":
		await _qa_map_producer_run(flow, owner, kernel)
		return
	var option: Dictionary = {}
	for choice: Dictionary in owner.call("legal_card_actions", owner.call("local_player_id")) as Array:
		if str(choice.get("card_origin_class", "")) == "starter_bootstrap" \
			and str(choice.get("action_domain", "facility")) == "facility" \
			and int(choice.get("asset_cost", -1)) == 0 and str(choice.get("occupancy", "")) == "empty":
			option = choice.duplicate(true)
			break
	_qa_expect(not option.is_empty(), "official legal permanent zero cost Starter")
	if option.is_empty():
		await _qa_finish(flow, owner, kernel, {"setup_failed": true})
		return
	_qa_expect(bool(_qa_intent(flow, "card.queue", {"card_instance_id": str(option["card_instance_id"]),
		"target_slot_id": str(option["target_slot_id"])}).get("accepted", false)), "original queue")
	await _qa_drain(flow, owner, kernel)
	_qa_expect(bool(_qa_intent(flow, "submission.lock").get("accepted", false)), "original local lock")
	await _qa_drain(flow, owner, kernel)
	_qa_expect(bool(_qa_intent(flow, "ui.pacing.set", {"multiplier": 1}).get("accepted", false)), "official 1x")
	await _qa_drain(flow, owner, kernel)
	var input_tape: Array = []
	var deadline: int = Time.get_ticks_msec() + 180000
	for unused: int in range(2200):
		if _qa_last_ready(owner) or _qa_fault(flow, kernel) or Time.get_ticks_msec() > deadline:
			break
		var input_us: int = 0 if _qa_pending(flow, owner) else int(kernel.call("next_tick_elapsed_input_us"))
		input_tape.append({"tick": kernel.call("current_tick"), "elapsed_us": input_us})
		flow.call("_process", float(input_us) / 1000000.0)
		await process_frame
	_qa_expect(_qa_last_ready(owner), "natural exact last maintenance")
	_qa_expect(bool(_qa_intent(flow, "ui.pacing.set", {"multiplier": 0}).get("accepted", false)), "official pause")
	var setup_drain: bool = await _qa_drain(flow, owner, kernel)
	_qa_expect(setup_drain, "setup FIFO and timers drained")
	_qa_write("input-tape.bin", var_to_bytes(input_tape))
	_qa_write("commands-setup.bin", var_to_bytes(_qa_commands))
	if not _qa_last_ready(owner) or not setup_drain or not _qa_failures.is_empty():
		await _qa_finish(flow, owner, kernel, {"setup_failed": true})
		return
	_qa_expect(not bool(owner.get("_projection_emit_coalesced")) and not bool(owner.get("_projection_emit_pending"))
		and not bool(owner.get("_v076_projection_flush_scheduled")), "clean original five publication boundary")
	_qa_write("authority-pre.bin", _qa_authority(owner, kernel, flow))
	for channel: String in QA_CHANNELS:
		_qa_expect(flow.has_signal(channel), "official channel " + channel)
		if flow.has_signal(channel):
			flow.connect(channel, _qa_event.bind(channel))
	_qa_recording = true
	var clock: Array = _qa_clock(owner, kernel)
	var before_batch: int = int(owner.get("_batch_number"))
	var intent: Dictionary = flow.call("issue_intent", "maintenance.finish", {}) as Dictionary
	_qa_write("finish-intent.bin", var_to_bytes(intent))
	var started_usec: int = Time.get_ticks_usec()
	var returned: Dictionary = flow.call("submit_intent", intent) as Dictionary
	_qa_call_usec.append(Time.get_ticks_usec() - started_usec)
	_qa_write("finish-return.bin", var_to_bytes(returned))
	var enabled: bool = OS.get_environment("V076_MANUAL_MACRO_CONTINUATION") == "1"
	_qa_expect(bool(flow.get("_v076_manual_macro_active")) == enabled, "actual opt-in branch")
	if enabled:
		_qa_expect(bool(returned.get("buffered", false)) and not returned.has("accepted")
			and not bool(returned.get("authority_committed", true)), "transport contains no authority accepted")
	else:
		_qa_expect(bool(returned.get("accepted", false)), "original synchronous finish accepted")
	var injection: String = OS.get_environment("V076_MANUAL_MACRO_QA_FAIL")
	var publication_fault := OS.get_environment("V076_MANUAL_MACRO_QA_MODE") == "publication_fault"
	var buffered_skill: Dictionary = {}
	if publication_fault:
		_qa_expect(enabled and injection.is_empty(), "publication fault mode runs without authority injection")
		buffered_skill = _qa_intent(flow, "combat.monster_private_skill.request",
			{"source_instance_id": "qa-buffered-private-source", "skill_definition_id": "qa-buffered-private-skill"})
		_qa_expect(buffered_skill.get("schema") == "V076BufferedApplicationInputV1"
			and buffered_skill.get("pending") == true and buffered_skill.get("authority_committed") == false
			and not buffered_skill.has("accepted"), "fresh skill is genuinely buffered by the active macro")
	var completion_frames := 0
	for unused: int in range(1800):
		if _qa_fault(flow, kernel) or not _qa_pending(flow, owner):
			break
		await process_frame
		var before_status: Dictionary = owner.call("manual_macro_boundary_snapshot") as Dictionary
		started_usec = Time.get_ticks_usec()
		flow.call("_process", 0.0)
		_qa_call_usec.append(Time.get_ticks_usec() - started_usec)
		var after_status: Dictionary = owner.call("manual_macro_boundary_snapshot") as Dictionary
		_qa_steps.append({"before": before_status, "after": after_status, "clock": _qa_clock(owner, kernel),
			"phase": owner.call("phase"), "batch": owner.get("_batch_number"),
			"deadline_msec": owner.get("_submission_deadline_msec"),
			"fifo": (flow.get("_v076_projection_fifo") as Array).size()})
		_qa_expect(_qa_clock(owner, kernel) == clock, "fixed exact rule clock remainder at every boundary")
		completion_frames += 1
		if publication_fault and not bool(flow.get("_v076_manual_macro_authority_pending")):
			break
	if publication_fault:
		var covered := await _qa_check_publication_fault(flow, owner, kernel, intent, buffered_skill, before_batch)
		print("V076_MANUAL_MACRO_PUBLICATION_FAULT|status=%s|covered=%s" % [
			"PASS" if _qa_failures.is_empty() else "FAIL", str(covered)])
	elif not injection.is_empty():
		_qa_expect(_qa_fault(flow, kernel), "injected fault observed")
		var failed_metrics: Dictionary = owner.call("manual_macro_boundary_metrics") as Dictionary
		var failed_status: Dictionary = owner.call("manual_macro_boundary_snapshot") as Dictionary
		var failed_authority: PackedByteArray = _qa_authority(owner, kernel, flow)
		var before_fault_count: int = _qa_faults.size()
		for unused: int in range(5):
			await process_frame
			flow.call("_process", 0.25)
		_qa_expect(failed_metrics == owner.call("manual_macro_boundary_metrics"), "failed operations never replay")
		_qa_expect(failed_status == owner.call("manual_macro_boundary_snapshot"), "failed cursor retained")
		_qa_expect(before_fault_count == 1 and _qa_faults.size() == 1, "fault emitted exactly once")
		_qa_expect(failed_authority == _qa_authority(owner, kernel, flow), "failed frames preserve committed authority")
		if OS.get_environment("V076_MANUAL_MACRO_QA_PRIVATE_FAULT") == "1":
			_qa_check_private_skill_fault(flow, owner, kernel, intent)
	else:
		_qa_expect(not _qa_fault(flow, kernel) and not _qa_pending(flow, owner), "original complete FIFO drained")
		_qa_expect(_qa_snapshots == count + 1, "all individual original stance and finish publications")
		_qa_expect(int(owner.get("_batch_number")) == before_batch + 1 and str(owner.call("phase")) == "submission",
			"exactly one next batch")
		_qa_expect(int(owner.get("_submission_deadline_msec")) == int(clock[0]) + 30000, "original exact deadline")
		var metrics: Dictionary = owner.call("manual_macro_boundary_metrics") as Dictionary
		for piece: String in PIECES:
			var expected: int = (count if piece == "base_actor" else 1) if enabled else 0
			_qa_expect(int(metrics[piece]["count"]) == expected, "original piece count " + piece)
		var official := 0
		for raw: PackedByteArray in _qa_native_events:
			var event: Dictionary = bytes_to_var(raw) as Dictionary
			var dto: Dictionary = event.get("dto", {}) as Dictionary
			if str(event["channel"]) == "receipt_ready" and str(dto.get("intent_id", "")) == str(intent["intent_id"]):
				official += 1
		_qa_expect(official == 1, "one original authority finish receipt")
	_qa_recording = false
	_qa_write("authority-post.bin", _qa_authority(owner, kernel, flow))
	_qa_write("complete-ordered-events.bin", var_to_bytes(_qa_events))
	_qa_write("native-ordered-events.bin", var_to_bytes(_qa_native_events))
	_qa_write("transport-events.bin", var_to_bytes(_qa_transport))
	_qa_write("stage-steps.bin", var_to_bytes(_qa_steps))
	_qa_write("native-producer-identity-proofs.bin", var_to_bytes(_qa_identity_proofs))
	await _qa_finish(flow, owner, kernel, {"completion_frames": completion_frames,
		"clock": clock, "snapshots": _qa_snapshots, "transport_count": _qa_transport.size(),
		"native_event_count": _qa_native_events.size(), "call_usec": _qa_call_usec,
		"metrics": owner.call("manual_macro_boundary_metrics"), "faults": _qa_faults})

func _qa_check_publication_fault(
	flow: Node, owner: Node, kernel: Node, finish_intent: Dictionary,
	buffered_skill: Dictionary, before_batch: int
) -> bool:
	var finish_id := str(finish_intent.get("intent_id", ""))
	var fifo: Array = flow.get("_v076_projection_fifo")
	var head: Dictionary = fifo.front() if not fifo.is_empty() else {}
	var finish_receipts: Array[Dictionary] = []
	var captured := false
	for entry: Dictionary in fifo:
		captured = captured or entry.get("kind") == "captured_projection"
		if entry.get("kind") == "receipt":
			var payload := entry.get("payload", {}) as Dictionary
			if payload.get("intent_id") == finish_id:
				finish_receipts.append(payload)
	var official: Dictionary = finish_receipts[0] if finish_receipts.size() == 1 else {}
	var owner_status: Dictionary = owner.call("manual_macro_boundary_snapshot")
	var post_ack: bool = not finish_id.is_empty() and bool(flow.get("_v076_manual_macro_active")) \
		and not bool(flow.get("_v076_manual_macro_authority_pending")) and flow.get("_v076_manual_macro_intent") == finish_intent \
		and not bool(flow.get("_v076_projection_capture_active")) and not _qa_fault(flow, kernel) \
		and owner_status.get("status") == "complete" and owner.call("phase") == "submission" \
		and int(owner.get("_batch_number")) == before_batch + 1
	_qa_expect(post_ack, "UNCOVERED: real maintenance authority completed with publication pending")
	var official_queued: bool = official.get("schema") == "V075ApplicationReceiptV1" \
		and official.get("intent_kind") == "maintenance.finish" and official.get("accepted") == true \
		and official.get("reason_code") == "maintenance_ended" and flow.get("_last_receipt") == official
	_qa_expect(official_queued, "one original accepted maintenance receipt is queued after ACK")
	var finish_emitted := false
	for raw: PackedByteArray in _qa_native_events:
		var event: Dictionary = bytes_to_var(raw)
		var dto: Dictionary = event.get("dto", {})
		finish_emitted = finish_emitted or (event.get("channel") == "receipt_ready" and dto.get("intent_id") == finish_id)
	_qa_expect(not finish_emitted, "original accepted receipt has not been emitted")
	var real_head: bool = captured and head.get("kind") in ["captured_projection", "snapshot", "pacing", "track"] \
		and int(head.get("bounded_ui_sequence", 0)) == 0
	_qa_expect(real_head, "UNCOVERED: real non-receipt presentation queue head")
	if not post_ack or not official_queued or not real_head or finish_emitted:
		return false

	var committed_owner := _qa_known_authority({"owner": owner, "kernel": kernel})
	var clock := _qa_clock(owner, kernel)
	var metrics: Dictionary = owner.call("manual_macro_boundary_metrics")
	var publication: Dictionary = flow.call("projection_publication_snapshot")
	var private_entries: int = owner.get("_private_skill_submission_entry_count")
	# This mutates only the admitted presentation kind after the real ACK.
	head["kind"] = "qa_invalid_manual_publication_kind"
	var frozen := fifo.duplicate(true)
	var offset := _qa_events.size()
	flow.call("_process", 0.0)
	var covered: bool = (flow.call("projection_publication_snapshot") as Dictionary).get("fault_reason") \
		== "projection_fifo_kind_invalid" and str(flow.get("_v076_manual_macro_fault")).is_empty() \
		and str(flow.get("_v076_ai_pending_fault")).is_empty() and bool(flow.get("_v076_manual_macro_active"))
	_qa_expect(covered and _qa_faults.size() == 1, "only publication fails while completed macro remains active")
	var reason := "projection_publication_failed_requires_review"
	var fault_events := _qa_events.slice(offset)
	var cancelled: Dictionary = bytes_to_var(fault_events[0]) if fault_events.size() == 2 else {}
	_qa_expect(cancelled.get("channel") == "receipt_ready" and cancelled.get("dto") == {
		"schema": "V076BufferedInputCancellationV1", "cancelled": true, "authority_committed": false,
		"intent_id": buffered_skill.get("intent_id"), "intent_kind": buffered_skill.get("intent_kind"),
		"reason_code": reason,
	}, "one buffered skill receives a scalar cancellation before the fault")
	var diagnostic: Dictionary = (flow.get("_last_receipt") as Dictionary).duplicate(true)
	_qa_expect(diagnostic == official, "the accepted maintenance diagnostic survives the publication failure")
	offset = _qa_events.size()
	var valid_replay: Dictionary = flow.call("submit_intent", finish_intent)
	_qa_expect(valid_replay.get("schema") == "V075ApplicationReceiptV1" and valid_replay.get("accepted") == false
		and valid_replay.get("intent_id") == finish_id and valid_replay.get("reason_code") == reason
		and _qa_events.size() == offset and flow.get("_last_receipt") == diagnostic,
		"exact original maintenance retry returns without replacing its accepted receipt")
	offset = _qa_events.size()
	var malformed := finish_intent.duplicate(true)
	malformed["intent_id"] = " " + finish_id + " "
	malformed["parameters"] = false
	var invalid_replay: Dictionary = flow.call("submit_intent", malformed)
	_qa_expect(invalid_replay.get("schema") == "V075ApplicationReceiptV1" and invalid_replay.get("accepted") == false
		and invalid_replay.get("intent_id") == finish_id and invalid_replay.get("reason_code") == "typed_intent_identity_invalid"
		and _qa_events.size() == offset and flow.get("_last_receipt") == diagnostic,
		"malformed maintenance retry with a padded ID also emits no terminal")

	offset = _qa_events.size()
	var ordinary := _qa_intent(flow, "queue.remove", {"action_id": "qa_missing_action"})
	var fresh_skill := _qa_intent(flow, "combat.monster_private_skill.request", {"skill_definition_id": "qa-fresh-skill"})
	var repeat_cancel := _qa_intent(flow, "ui.pending_input.cancel", {"intent_id": buffered_skill.get("intent_id")})
	var feedback := _qa_events.slice(offset)
	var expected_feedback := [
		var_to_bytes({"channel": "receipt_ready", "dto": ordinary}),
		var_to_bytes({"channel": "owner_private_receipt_ready", "dto": fresh_skill}),
	]
	_qa_expect(ordinary.get("schema") == "V075ApplicationReceiptV1" and ordinary.get("reason_code") == reason
		and fresh_skill.get("schema") == "V075OwnerPrivateApplicationReceiptV1" and fresh_skill.get("reason_code") == reason
		and feedback == expected_feedback and repeat_cancel.get("reason_code") == "buffered_input_not_found",
		"fresh ordinary and private requests immediately refuse, and cancelled input stays removed")
	var authority_after := _qa_authority(owner, kernel, flow)
	for unused: int in range(5):
		await process_frame
		flow.call("_process", 0.25)
	_qa_expect(fifo == frozen and _qa_known_authority({"owner": owner, "kernel": kernel}) == committed_owner
		and _qa_clock(owner, kernel) == clock and owner.call("manual_macro_boundary_snapshot") == owner_status
		and owner.call("manual_macro_boundary_metrics") == metrics and flow.get("_v076_manual_macro_intent") == finish_intent
		and owner.get("_private_skill_submission_entry_count") == private_entries and _qa_faults.size() == 1
		and (flow.call("projection_publication_snapshot") as Dictionary).get("delivered_event_count") == publication.get("delivered_event_count")
		and _qa_authority(owner, kernel, flow) == authority_after,
		"fault and retries leave committed authority, the clock, and the original frozen FIFO unchanged")
	_qa_write("manual-publication-fault.bin", var_to_bytes({"covered": covered, "original_receipt": official,
		"frozen_fifo": frozen, "buffered_skill": buffered_skill, "cancelled": cancelled,
		"valid_replay": valid_replay, "malformed_replay": invalid_replay,
		"ordinary": ordinary, "fresh_skill": fresh_skill, "repeat_cancel": repeat_cancel}))
	return covered


func _qa_check_private_skill_fault(
	flow: Node, owner: Node, kernel: Node, finish_intent: Dictionary
) -> void:
	var start_failures := _qa_failures.size()
	var reason := "manual_macro_failed_requires_review"
	var kind := "combat.monster_private_skill.request"
	var retained: Dictionary = (flow.get("_v076_manual_macro_intent") as Dictionary).duplicate(true)
	var covered: bool = flow.get("_v076_manual_macro_fault") == "manual_qa_before_original_finish" \
		and str(flow.get("_v076_ai_pending_fault")).is_empty() and retained == finish_intent
	_qa_expect(covered, "exact manual fault with original maintenance intent retained")
	var frozen_flow := _qa_flow_state(flow)
	frozen_flow.erase("_intent_sequence")
	frozen_flow.erase("_last_receipt")
	var frozen_owner: PackedByteArray = _qa_known_authority({"owner": owner, "kernel": kernel})
	var clock := _qa_clock(owner, kernel)
	var flow_entries: int = flow.get("_private_skill_submit_count")
	var owner_entries: int = owner.get("_private_skill_submission_entry_count")
	var parameters := {"source_instance_id": "qa-private-source", "skill_definition_id": "qa-private-skill"}
	var request: Dictionary = flow.call("issue_intent", kind, parameters)
	var event_offset := _qa_events.size()
	var returned: Dictionary = flow.call("submit_intent", request)
	var events := _qa_events.slice(event_offset)
	var event: Dictionary = bytes_to_var(events[0]) if events.size() == 1 else {}
	_qa_expect(events.size() == 1 and event.get("channel") == "owner_private_receipt_ready"
		and event.get("dto") == returned and returned.get("schema") == "V075OwnerPrivateApplicationReceiptV1"
		and returned.get("receipt_scope") == "owner_private" and returned.get("accepted") == false
		and returned.get("intent_id") == request.get("intent_id") and returned.get("intent_kind") == kind
		and returned.get("reason_code") == reason and returned.get("source_instance_id") == parameters["source_instance_id"]
		and returned.get("skill_definition_id") == parameters["skill_definition_id"],
		"fresh skill gets one immediate correlated owner-only fault receipt")
	var diagnostic: Dictionary = (flow.get("_last_receipt") as Dictionary).duplicate(true)
	_qa_expect(diagnostic == {"schema": "V075ApplicationReceiptRedactionV1", "accepted": false,
		"receipt_scope": "owner_private_redacted", "ruleset_id": "v0.7.5"},
		"manual fault leaves only redacted private diagnostics")
	var replay := request.duplicate(true)
	replay["intent_id"] = " " + str(finish_intent["intent_id"]) + " "
	event_offset = _qa_events.size()
	var replay_result: Dictionary = flow.call("submit_intent", replay)
	replay["intent_kind"] = " " + kind + " "
	replay["parameters"] = false
	var malformed_result: Dictionary = flow.call("submit_intent", replay)
	_qa_expect(replay_result.get("schema") == "V075ApplicationReceiptV1"
		and replay_result.get("accepted") == false and replay_result.get("reason_code") == reason
		and malformed_result.get("schema") == "V075ApplicationReceiptV1"
		and malformed_result.get("accepted") == false
		and malformed_result.get("reason_code") == "typed_intent_identity_invalid"
		and _qa_events.size() == event_offset and flow.get("_last_receipt") == diagnostic,
		"valid and malformed replays of the retained maintenance ID publish nothing")
	var malformed: Dictionary = flow.call("issue_intent", kind, {})
	malformed["parameters"] = false
	malformed["intent_kind"] = replay["intent_kind"]
	event_offset = _qa_events.size()
	var invalid: Dictionary = flow.call("submit_intent", malformed)
	events = _qa_events.slice(event_offset)
	event = bytes_to_var(events[0]) if events.size() == 1 else {}
	_qa_expect(event.get("channel") == "owner_private_receipt_ready" and event.get("dto") == invalid
		and invalid.get("schema") == "V075OwnerPrivateApplicationReceiptV1" and invalid.get("accepted") == false
		and invalid.get("intent_kind") == kind and invalid.get("intent_id") == malformed.get("intent_id")
		and invalid.get("reason_code") == "typed_intent_identity_invalid" and flow.get("_last_receipt") == diagnostic,
		"fresh malformed private intent receives immediate private validation feedback")
	var current_flow := _qa_flow_state(flow)
	current_flow.erase("_intent_sequence")
	current_flow.erase("_last_receipt")
	_qa_expect(current_flow == frozen_flow and flow.get("_v076_manual_macro_intent") == retained
		and _qa_known_authority({"owner": owner, "kernel": kernel}) == frozen_owner
		and _qa_clock(owner, kernel) == clock and flow.get("_private_skill_submit_count") == flow_entries
		and owner.get("_private_skill_submission_entry_count") == owner_entries,
		"private refusals preserve FIFO, frozen authority, clock, and retained maintenance")
	var feedback := preload("res://scripts/ui/v076/v076_player_action_feedback.gd")
	_qa_expect(feedback.text_for_reason(reason, false, kind) == "对局运行遇到问题，请重新打开试玩后重试。",
		"private manual fault feedback tells the player how to recover")
	var pacing := _qa_intent(flow, "ui.pacing.set", {"multiplier": 1})
	var cancel := _qa_intent(flow, "ui.pending_input.cancel", {"intent_id": request["intent_id"]})
	_qa_expect(pacing.get("schema") == "V075ApplicationReceiptV1" and pacing.get("reason_code") == reason
		and cancel.get("schema") == "V076BufferedInputCancellationV1" and cancel.get("cancelled") == false
		and cancel.get("reason_code") == "buffered_input_not_found",
		"manual fault still refuses pacing and routes cancellation")
	_qa_write("private-skill-fault.bin", var_to_bytes({"covered": covered, "request": request,
		"return": returned, "replay": replay_result, "malformed_replay": malformed_result,
		"malformed_fresh": invalid, "pacing": pacing, "cancel": cancel, "diagnostic": diagnostic}))
	print("V076_MANUAL_MACRO_PRIVATE_SKILL_FAULT|status=%s|covered=%s" % [
		"PASS" if _qa_failures.size() == start_failures else "FAIL", str(covered)])


func _qa_map_producer_run(flow: Node, owner: Node, kernel: Node) -> void:
	var viewer: String = str(owner.call("local_player_id"))
	var snapshot: Dictionary = owner.call("player_snapshot", viewer) as Dictionary
	var a: Dictionary = owner.call("_captured_player_map_inputs", snapshot, viewer) as Dictionary
	var b: Dictionary = a.duplicate(true)
	b["legal_actions"] = []
	var native: Variant = load("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
	var adapter: RefCounted = (owner.get("_player_map_adapters") as Dictionary).get(viewer) as RefCounted
	_qa_expect(adapter != null and adapter.get_script() == native, "actual original cached producer")
	_qa_expect(not (a.get("legal_actions", []) as Array).is_empty(), "real A differs from synthetic presentation B")
	var before: PackedByteArray = _qa_authority(owner, kernel, flow)
	var rows: Array = []
	var g: int = 0
	var first_projection: PackedByteArray = PackedByteArray()
	var first_identity: Dictionary = {}
	var prior: Dictionary = {}
	for index: int in range(5):
		var inputs: Dictionary = b if index == 2 else a
		var projection: Dictionary = adapter.call("adapt", viewer, inputs["map_receipt"],
			inputs["public_facilities"], inputs["legal_actions"]) as Dictionary
		var identity: Dictionary = adapter.call("read_model_identity") as Dictionary
		var model: Array = adapter.call("_read_model_values") as Array
		_qa_expect(bool(native.validation_report(projection).get("valid", false)), "full native projection validation %d" % index)
		_qa_expect(str(identity.get("adapter_instance_id", "")) == str(adapter.get_instance_id())
			and identity.get("viewer_id") == viewer
			and (owner.get("_player_map_adapters") as Dictionary).get(viewer) == adapter, "native registered identity %d" % index)
		if index == 0:
			g = int(identity.get("input_generation", -1))
			first_projection = var_to_bytes(projection)
			first_identity = identity.duplicate(true)
		var offsets: Array[int] = [0, 0, 1, 2, 2]
		_qa_expect(int(identity.get("input_generation", -1)) == g + offsets[index], "native memo and ABA generation %d" % index)
		_qa_expect(model.size() == 3 and var_to_bytes(model[0]) == var_to_bytes(projection), "complete native model %d" % index)
		if model.size() == 3:
			var expected: Dictionary = {"identity": identity, "region_count": int(projection.get("region_count", 0)),
				"entries": projection.get("target_rail_region_entries", []), "region_popups": model[1]}
			var gateway: Dictionary = owner.call("read_player_map_target_rail_model", identity, "") as Dictionary
			_qa_expect(var_to_bytes(gateway) == var_to_bytes(expected), "full actual Owner gateway %d" % index)
			rows.append({"identity": identity, "projection": projection, "model": model, "gateway": gateway})
		if index in [1, 4]:
			_qa_expect(var_to_bytes(identity) == var_to_bytes(prior), "unchanged full identity memo %d" % index)
		if index >= 2:
			_qa_expect((owner.call("read_player_map_target_rail_model", first_identity, "") as Dictionary).is_empty(),
				"stale original identity rejected including ABA %d" % index)
		if index >= 3:
			_qa_expect(var_to_bytes(projection) == first_projection, "full A projection restored without generation restore %d" % index)
		var forged: Dictionary = identity.duplicate(true)
		forged["input_generation"] = int(identity.get("input_generation", 0)) + 1
		_qa_expect((owner.call("read_player_map_target_rail_model", forged, "") as Dictionary).is_empty(), "forged generation rejected %d" % index)
		prior = identity.duplicate(true)
		_qa_expect(_qa_authority(owner, kernel, flow) == before, "no authority changes in native map contract %d" % index)
	_qa_write("MAP-PRODUCER-INPUTS.bin", var_to_bytes({"A": a, "B": b}))
	_qa_write("MAP-PRODUCER-FIVE-COMPLETE-MODELS.bin", var_to_bytes(rows))
	_qa_write("MAP-PRODUCER-AUTHORITY-BEFORE.bin", before)
	_qa_write("MAP-PRODUCER-AUTHORITY-AFTER.bin", _qa_authority(owner, kernel, flow))
	await _qa_finish(flow, owner, kernel, {"local_contract": "actual_native_cached_producer_memo_ABA",
		"synthetic_presentation_input_B": true, "authority_mutations": 0, "generations": rows.map(func(row): return row["identity"]["input_generation"])})

func _qa_finish(flow: Node, owner: Node, kernel: Node, extra: Dictionary) -> void:
	var report: Dictionary = {"evidence_class": "production_wiring_component",
		"checks": _qa_checks, "failures": _qa_failures, "enabled": OS.get_environment("V076_MANUAL_MACRO_CONTINUATION"),
		"injection": OS.get_environment("V076_MANUAL_MACRO_QA_FAIL"), "runtime_phase": owner.call("phase"),
		"kernel_tick": kernel.call("current_tick"), "flow_publication": flow.call("projection_publication_snapshot"),
		"manual_status": owner.call("manual_macro_boundary_snapshot"),
		"source_sha": {"owner": FileAccess.get_sha256(OWNER), "flow": FileAccess.get_sha256(FLOW),
			"helper": FileAccess.get_sha256(PATH)}, "extra": extra}
	_qa_write("RESULT.json", JSON.stringify(report, "\t").to_utf8_buffer())
	flow.queue_free()
	await process_frame
	await process_frame
	print("V076_MANUAL_MACRO_QA|status=%s|passed=%d|total=%d|failures=%s" %
		["PASS" if _qa_failures.is_empty() else "FAIL", _qa_checks - _qa_failures.size(), _qa_checks, JSON.stringify(_qa_failures)])
	quit(0 if _qa_failures.is_empty() else 1)

func _qa_known_authority(ctx: Dictionary) -> PackedByteArray:
	var owner: Node = ctx["owner"]
	var result: Dictionary = {"owner_complete": bytes_to_var(_qa_capture.call("complete_bytes", owner, ctx["kernel"]) as PackedByteArray), "acquisition": {}, "victory": {}}
	var acquisition: Dictionary = result["acquisition"] as Dictionary
	acquisition["track_full"] = (owner.get("_track_core") as RefCounted).call("core_authority_v1")
	acquisition["port_full_journal"] = (owner.get("_track_port") as RefCounted).call("capture_receipt_journal_v1")
	acquisition["routers"] = {}
	acquisition["participants"] = {}
	var routers: Dictionary = owner.get("_acquisition_routers") as Dictionary
	for role: String in ["cash", "personal_discard", "commodity_slot"]:
		var router: RefCounted = routers[role] as RefCounted
		(acquisition["routers"] as Dictionary)[role] = {"bindings": (router.get("_reservation_bindings") as Dictionary).duplicate(true), "sequence": router.get("_reservation_sequence")}
	for actor: String in owner.call("player_ids") as Array:
		(acquisition["participants"] as Dictionary)[actor] = {}
		for role: String in ["cash", "personal_discard", "commodity_slot"]:
			var participant: RefCounted = ((routers[role] as RefCounted).get("_participants_by_actor") as Dictionary)[actor] as RefCounted
			(acquisition["participants"][actor] as Dictionary)[role] = participant.call("capture_checkpoint_v1")
	var victory: Dictionary = result["victory"] as Dictionary
	for field: String in ["_victory_qualification_latched", "_victory_settlement_pending", "_victory_qualification_source_revision", "_victory_qualification_batch_number", "_terminal_drain_started_tick", "_terminal_drain_deadline_tick", "_terminal_drain_deadlock_count", "_accepted_action_loss_at_terminal_count", "_new_major_round_after_qualification_count", "_final_settlement_presentation_count", "_final_settlement_public_log_count", "_v076_world_time_enabled", "_v076_last_committed_tick"]:
		victory[field] = owner.get(field)
	var issuer: RefCounted = owner.get("_victory_authority") as RefCounted
	victory["issuer_identity"] = issuer.call("victory_authority_identity_v1")
	victory["issuer_source_revision"] = issuer.get("_current_source_revision")
	victory["issuer_complete_proof_journal"] = (issuer.get("_issued_proofs") as Dictionary).duplicate(true)
	return var_to_bytes(result)



func _qa_witness_run() -> void:
	_qa_expect(FileAccess.get_sha256(OWNER) == "f533ecd81da07d7f3c14fea0d3db8a536f88c34dd52e3b865b8f804737e1cad3", "local witness test keeps original Owner restored")
	_qa_expect(FileAccess.get_sha256(FLOW) == "7ccca9d96512429835cf235ab5b1eeff76bd1cda51db893d1960079be98077c8", "local witness test keeps original Flow restored")
	var found: Dictionary = {}
	var roots: Array = [load(OWNER), load(FLOW), get_script()]
	for path: String in TYPES.values():
		roots.append(load(path))
	var collected := true
	for script: Variant in roots:
		if not _sources(script, found):
			collected = false
			break
	_qa_expect(collected, "complete actual Script graph collection:" + str(found.get("error", "")))
	var stable: bool = collected and _source_guard(found)
	_qa_expect(stable, "actual complete graph validates without load of empty path")
	var rows: Array = []
	var embedded_ids: Array[int] = []
	var edges: Array = []
	if collected:
		for id: int in found["nodes"]:
			var n: Dictionary = found["nodes"][id]
			var constants: Dictionary = {}
			for key: String in n["constants"]:
				constants[key] = str(n["constants"][key].get_instance_id())
				edges.append({"parent": str(id), "parent_path": n["rawpath"], "kind": "const", "key": key, "child": constants[key]})
			if str(n["file"]).is_empty():
				embedded_ids.append(id)
			rows.append({"id": str(id), "path": n["rawpath"], "file_anchor": n["file"],
				"source_chars": str(n["source"]).length(), "source_sha": str(n["source"]).sha256_text(),
				"base_id": str(n["base"].get_instance_id()) if n["base"] != null else "", "constants": constants})
		var v073: GDScript = load("res://scripts/v073_runtime/v073_sample_runtime_owner.gd")
		var classes: Array[int] = []
		for name: String in ["TrustedTimeAuthority", "CashParticipant", "PersonalDiscardParticipant", "AcquisitionParticipantRouter", "VictoryAuthority"]:
			var child: Variant = v073.get_script_constant_map().get(StringName(name))
			var valid: bool = child is GDScript and found["nodes"].has(child.get_instance_id())
			_qa_expect(valid, "actual V073 constant anchor " + name)
			if valid:
				classes.append(child.get_instance_id())
		var unique: Dictionary = {}
		for id: int in classes:
			unique[id] = true
		_qa_expect(unique.size() == 5, "all five no-path V073 classes remain distinct")
		_qa_expect(embedded_ids.size() == 9, "all nine actual no-path Scripts are retained")
		for unused: int in range(4):
			await process_frame
			_qa_expect(_source_guard(found), "actual source graph remains stable across render")
		var file_path: String = str((found["files"] as Dictionary).keys()[0])
		var altered: Dictionary = found.duplicate(true)
		altered["files"][file_path]["sha"] = "00".repeat(32)
		_qa_expect(not _source_guard(altered), "changed file digest denied")
		altered = found.duplicate(true)
		altered["nodes"][embedded_ids[0]]["source"] = "changed embedded source"
		_qa_expect(not _source_guard(altered), "changed embedded compiled source denied")
		altered = found.duplicate(true)
		var v073_id: int = v073.get_instance_id()
		altered["nodes"][v073_id]["constants"]["CashParticipant"] = load(FLOW)
		_qa_expect(not _source_guard(altered), "changed parent constant Script identity denied")
		altered = found.duplicate(true)
		altered["files"].erase("res://scripts/v073_runtime/v073_sample_runtime_owner.gd")
		_qa_expect(not _source_guard(altered), "missing defining file anchor denied")
		altered = found.duplicate(true)
		altered["nodes"].erase(embedded_ids[0])
		_qa_expect(not _source_guard(altered), "missing nested Script node denied")
		altered = found.duplicate(true)
		altered["files"][""] = altered["files"][file_path]
		_qa_expect(not _source_guard(altered), "invalid file key denied without loading root")
		var anonymous: GDScript = GDScript.new()
		var unanchored: Dictionary = {}
		_qa_expect(not _sources(anonymous, unanchored), "unanchored Script root denied")
	var fixture_cases: Array[PackedByteArray] = [
		"alpha\n中文\n".to_utf8_buffer(), "alpha\r\n中文\r\n".to_utf8_buffer(),
		PackedByteArray([239, 187, 191]) + "alpha\n中文\n".to_utf8_buffer()]
	for index: int in range(fixture_cases.size()):
		var fixture_name: String = "source-decoding-%d.bin" % index
		_qa_expect(_qa_write(fixture_name, fixture_cases[index]), "bounded source decoding fixture")
		var fixture_path: String = _qa_root.path_join(fixture_name)
		var sample: Dictionary = _source_file_sample(fixture_path, {})
		_qa_expect(sample.get("text") == FileAccess.get_file_as_string(fixture_path), "native UTF8/BOM/CRLF decoding %d" % index)
		_qa_expect(sample.get("sha") == FileAccess.get_sha256(fixture_path)
			and int(sample.get("bytes", 0)) == fixture_cases[index].size(), "complete raw digest and length %d" % index)
	var report: Dictionary = {"evidence_class": "source_witness_local_negative_contract", "production_restored": true,
		"authority_operations": 0, "checks": _qa_checks, "failures": _qa_failures,
		"collection_error": found.get("error", ""), "file_count": (found.get("files", {}) as Dictionary).size(),
		"node_count": (found.get("nodes", {}) as Dictionary).size(), "embedded_count": embedded_ids.size(),
		"roots": (found.get("roots", []) as Array).map(func(id): return str(id)),
		"nodes": rows, "edges": edges, "files": found.get("files", {}),
		"source_sha": {"owner": FileAccess.get_sha256(OWNER), "flow": FileAccess.get_sha256(FLOW), "helper": FileAccess.get_sha256(PATH)}}
	_qa_write("SOURCE-WITNESS-RESULT.json", JSON.stringify(report, "\t").to_utf8_buffer())
	print("V076_SOURCE_WITNESS_QA|status=%s|passed=%d|total=%d|failures=%s" %
		["PASS" if _qa_failures.is_empty() else "FAIL", _qa_checks - _qa_failures.size(), _qa_checks, JSON.stringify(_qa_failures)])
	quit(0 if _qa_failures.is_empty() else 1)
