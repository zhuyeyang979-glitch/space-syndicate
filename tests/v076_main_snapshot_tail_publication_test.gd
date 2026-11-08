extends SceneTree

# Formal Main protocol component. Typed new-game/card/lock intents use the
# existing Flow. The later two-emission fixture reuses actual current authority
# without resource/hand/world injection; it is NOT natural combat/visual proof.
const MapSource := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const SnapshotTail := preload("res://scripts/presentation/v076_player_snapshot_tail.gd")
const FrozenContext := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")
const WorkerJob := preload("res://scripts/presentation/v076_map_projection_worker_job.gd")

var _application: Node
var _flow: Node
var _runtime: Node
var _kernel: Node
var _failures: Array[String] = []
var _checks := 0
var _deadline := 0
var _output_root := ""
var _captures: Array[Dictionary] = []
var _published: Array[Dictionary] = []
var _rows: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_deadline = Time.get_ticks_msec() + 55000
	_output_root = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _output_root.is_absolute_path() or not _output_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
		_expect(false, "explicit guarded E evidence root")
		_finish()
		return
	root.size = Vector2i(1600, 960)
	root.content_scale_size = root.size
	_application = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_application)
	current_scene = _application
	await process_frame
	await process_frame
	_flow = _application.get_node_or_null("V075RuntimeComposition")
	_runtime = _flow.get_node_or_null("V075RuntimeOwner") if _flow != null else null
	_kernel = _flow.get_node_or_null("V076DeterministicKernel") if _flow != null else null
	if _flow == null or _runtime == null or _kernel == null:
		_expect(false, "actual Main Owner/Flow/Kernel bindings")
		_finish()
		return
	# Stop ONLY this test's automatic wall clock. Manual _process calls below
	# enter the SAME production capture_requested/Kernel/ACK path.
	_flow.process_mode = Node.PROCESS_MODE_DISABLED
	_runtime.connect("map_projection_capture_ready", _on_capture)
	_flow.connect("projection_changed", _on_published)
	var started := _intent("new_game.start", {
		"player_count": 4, "seed": 900626424,
		"map_seed": 900626424, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})
	_expect(bool(started.get("accepted", false)), "formal typed new-game entry committed")
	if not bool(started.get("accepted", false)):
		_rows.append({"start_failure": started})
		_finish()
		return
	var viewer := str(_runtime.call("local_player_id"))
	var initial := _flow.call("local_snapshot") as Dictionary
	_expect(initial.get("viewer_id") == viewer and int(initial.get("region_count", -1)) == 16, "formal Main generated local authorized snapshot")
	_expect(not _pending(), "new-game publication remains synchronous")
	_expect(str(_runtime.get("_v076_commodity_policy")) == "legacy_facility_proxy", "standard mode stays outside chapter commodity policy")
	var options: Array = initial.get("legal_actions", []) as Array
	var queued := false
	for option_variant in options:
		var option := option_variant as Dictionary
		if str(option.get("action_domain", "facility")) != "facility":
			continue
		var receipt := _intent("card.queue", {
			"card_instance_id": str(option.get("card_instance_id", "")),
			"target_slot_id": str(option.get("target_slot_id", "")),
		})
		if bool(receipt.get("accepted", false)):
			queued = true
			break
	_expect(queued, "real legal Starter card queued without injected assets")
	var locked := _intent("submission.lock")
	_expect(bool(locked.get("accepted", false)), "real local submission locked")
	var pace_before := _flow.call("pacing_snapshot") as Dictionary
	var running := _intent("ui.pacing.set", {"multiplier": 1})
	_expect(bool(running.get("accepted", false)), "normal pacing intent explicitly resumes Main menu initial pause")
	var before := _flow.call("local_snapshot") as Dictionary
	var tick_before := int(_kernel.call("current_tick"))
	var capture_before := _captures.size()
	var input_usec := int(_kernel.call("next_tick_elapsed_input_us"))
	_flow.call("_process", float(input_usec) / 1_000_000.0)
	_rows.append({"stage": "first_exact_production_tick", "pace_before": pace_before, "actual_input_usec": input_usec, "actual_tick_before": tick_before, "actual_tick_after": int(_kernel.call("current_tick")), "actual_publication": _flow.call("projection_publication_snapshot"), "runtime_phase": _runtime.call("phase"), "production_ready": _flow.get("_v076_production_ready"), "monster_production_ready": _flow.get("_v076_monster_production_ready")})
	_expect(int(_kernel.call("current_tick")) == tick_before + 1, "one production tick committed with original synchronous ACK")
	_expect(not bool(_flow.get("_v076_projection_capture_requested")), "private production request reset after synchronous advance")
	_expect(_captures.size() > capture_before and _pending(), "actual AI/submission tick registered a complete event before return")
	if not _pending():
		_finish()
		return
	var authority_after_tick := _authority_bytes()
	_expect(var_to_bytes(_flow.call("local_snapshot")) == var_to_bytes(before), "pending browse exposes previous completely published event")
	var pending_tick := int(_kernel.call("current_tick"))
	var reject := _intent("track.acquire", {"source_instance_id": "unused"})
	_expect(not bool(reject.get("accepted", false)) and reject.get("reason_code") == "projection_publication_pending" and not str(reject.get("player_message", "")).is_empty(), "gameplay blocked with player language during publication")
	var restart := _intent("new_game.start", {"player_count": 4, "seed": 900626424})
	_expect(not bool(restart.get("accepted", false)) and restart.get("reason_code") == "projection_publication_pending", "reset/retry cannot replace outstanding event")
	_flow.call("_process", 0.10)
	_expect(int(_kernel.call("current_tick")) == pending_tick, "pending worker/drain admits no next Kernel tick")
	_expect(_authority_bytes() == authority_after_tick, "admission/presentation/rejected input changes no authoritative facts")
	var balances_before_pause := _elapsed_balance()
	var paused := _intent("ui.pacing.set", {"multiplier": 0})
	_expect(bool(paused.get("accepted", false)), "existing pause remains available during barrier")
	_flow.call("_process", 0.20)
	_expect(_elapsed_balance() == balances_before_pause, "paused barrier preserves pending/held elapsed without adding or dropping input")
	await _drain()
	_expect(not _pending(), "all exact events drain inside bounded component deadline")
	_expect(_authority_bytes() == authority_after_tick, "worker validation and complete observers preserve tick authority")
	_expect(_runtime.get("_v076_projection_order").is_empty() and (_runtime.get("_v076_projection_records") as Dictionary).is_empty(), "all completed jobs consumed and Owner registry cleared")
	var resumed := _intent("ui.pacing.set", {"multiplier": 1})
	_expect(bool(resumed.get("accepted", false)), "existing resume available after publication")
	# Existing synchronous component API must remain synchronous. It is not the
	# production render source and must NOT halt at a pending presentation tick.
	var sync_tick := int(_kernel.call("current_tick"))
	var advanced := _kernel.call("advance_ticks", 1) as Dictionary
	_expect(bool(advanced.get("accepted", false)) and int(_kernel.call("current_tick")) == sync_tick + 1, "legacy synchronous Kernel component call still ACKs")
	_expect(not _pending(), "legacy synchronous call does not opt into asynchronous production publication")
	# Legacy synchronous coalescing keeps its original timer. Await its natural
	# completion before the separate fixture; do not force-clear pending flags.
	while (bool(_runtime.get("_projection_emit_pending")) or bool(_runtime.get("_v076_projection_flush_scheduled"))) and Time.get_ticks_msec() < _deadline:
		await process_frame
	_expect(not bool(_runtime.get("_projection_emit_pending")) and not bool(_runtime.get("_v076_projection_flush_scheduled")), "legacy synchronous pending projection naturally flushed before fixture")
	# Explicit protocol fixture: two real Owner emissions over one unchanged
	# formal Main authority prove FIFO does not coalesce equal event DTOs.
	var fixture_before := _authority_bytes()
	var fixture_capture_start := _captures.size()
	var fixture_publish_start := _published.size()
	var begun := _runtime.call("begin_v076_projection_capture", _flow, "fixture.actual-main.%s" % str(_flow.get_instance_id())) as Dictionary
	_expect(bool(begun.get("accepted", false)), "issued actual Flow may open isolated component capture")
	if bool(begun.get("accepted", false)):
		_flow.set("_v076_projection_capture_active", true)
		_runtime.call("_emit_local_state")
		_runtime.call("_emit_local_state")
		var ended := _runtime.call("end_v076_projection_capture", _flow) as Dictionary
		_flow.set("_v076_projection_capture_active", false)
		_expect(bool(ended.get("accepted", false)) and _captures.size() == fixture_capture_start + 2, "two source emissions retained without coalescing")
		await _drain()
		_expect(_published.size() == fixture_publish_start + 2, "two equal-authority captures published individually in source order")
		_expect(_authority_bytes() == fixture_before, "two-emission protocol fixture changes no gameplay state")
	await _verify_two_job_out_of_order_readiness()
	# Destruction while a fresh worker is alive: actual Owner shutdown must join
	# before its last job/Thread reference is released. No normal poll blocks.
	var closing := _runtime.call("begin_v076_projection_capture", _flow, "shutdown.actual-main.%s" % str(_flow.get_instance_id())) as Dictionary
	if bool(closing.get("accepted", false)):
		_flow.set("_v076_projection_capture_active", true)
		_runtime.call("_emit_local_state")
		_runtime.call("end_v076_projection_capture", _flow)
		_flow.set("_v076_projection_capture_active", false)
		_flow.call("_process", 0.0)
		var live_records: Dictionary = _runtime.get("_v076_projection_records") as Dictionary
		_expect(not live_records.is_empty(), "teardown fixture retains issued job registration")
		_application.queue_free()
		await process_frame
		await process_frame
		_expect(not is_instance_valid(_application), "actual Main teardown completes after joining all jobs")
		_application = null
	_rows.append({"scope": "formal_Main_protocol_component", "natural_combat": false, "fluidity_proven": false, "resource_hand_world_injection_count": 0, "pixel_readback_count": 0, "protocol_two_emission_fixture": true, "captures": _captures.size(), "complete_projections": _published.size(), "deadline_remaining_msec": _deadline - Time.get_ticks_msec()})
	_finish()


func _verify_two_job_out_of_order_readiness() -> void:
	# Protocol fixture only: three emissions from unchanged actual Main facts.
	# Start successor calculation first to obtain genuine out-of-order worker
	# readiness, never fake its result or join/adopt it before the FIFO head.
	var authority_before: PackedByteArray = _authority_bytes()
	var capture_start := _captures.size()
	var publish_start := _published.size()
	var begun: Dictionary = _runtime.call(
		"begin_v076_projection_capture", _flow,
		"prefetch.actual-main.%s" % str(_flow.get_instance_id())
	) as Dictionary
	_expect(bool(begun.get("accepted", false)), "actual Flow opens separate three-event prefetch protocol fixture")
	if not bool(begun.get("accepted", false)):
		return
	_flow.set("_v076_projection_capture_active", true)
	for _index in range(3):
		_runtime.call("_emit_local_state")
	var ended: Dictionary = _runtime.call("end_v076_projection_capture", _flow) as Dictionary
	_flow.set("_v076_projection_capture_active", false)
	var order: Array = (_runtime.get("_v076_projection_order") as Array).duplicate()
	_expect(bool(ended.get("accepted", false)) and order.size() == 3 \
		and _captures.size() == capture_start + 3, "three unchanged-authority events registered without loss")
	if order.size() != 3:
		await _drain()
		return
	var records: Dictionary = _runtime.get("_v076_projection_records") as Dictionary
	var head: Dictionary = records[order[0]] as Dictionary
	var second: Dictionary = records[order[1]] as Dictionary
	var third: Dictionary = records[order[2]] as Dictionary
	var last_start_frame := int(_runtime.get("_v076_projection_job_start_frame"))
	while Engine.get_process_frames() == last_start_frame and Time.get_ticks_msec() < _deadline:
		await process_frame
	var second_started := bool(_runtime.call("_begin_v076_captured_projection_job", int(order[1]), second))
	var second_job: RefCounted = second.get("job") as RefCounted
	_expect(second_started and second_job != null and not bool(second.get("sync_fallback", false)), "registered successor starts its own strict independent worker")
	if second_job == null or bool(second.get("sync_fallback", false)):
		await _drain()
		return
	var same_frame_attempt := bool(_runtime.call("_begin_v076_captured_projection_job", int(order[0]), head))
	_expect(not same_frame_attempt and head.get("job") == null, "second Main admission in the same render is deferred")
	var wait_started := Time.get_ticks_msec()
	while not bool(second_job.call("is_completed")) and Time.get_ticks_msec() < _deadline:
		await process_frame
	_expect(bool(second_job.call("is_completed")) and head.get("job") == null, "successor genuinely completes before head calculation starts")
	var previous_visible: PackedByteArray = var_to_bytes(_flow.call("local_snapshot"))
	var previous_adapter := (_runtime.get("_player_map_adapters") as Dictionary).get(_runtime.call("local_player_id")) as RefCounted
	var forbidden: Dictionary = _runtime.call("poll_v076_captured_projection", _flow, int(order[1])) as Dictionary
	_expect(str(forbidden.get("status", "")) == "failed" \
		and str(forbidden.get("reason_code", "")) == "projection_lease_not_current", "ready successor cannot finish/adopt through non-head poll")
	_expect(not bool(second_job.get("_joined")) \
		and _published.size() == publish_start \
		and var_to_bytes(_flow.call("local_snapshot")) == previous_visible \
		and ((_runtime.get("_player_map_adapters") as Dictionary).get(_runtime.call("local_player_id")) as RefCounted) == previous_adapter, "out-of-order ready result remains private and does not replace foreground producer")
	while Engine.get_process_frames() == int(_runtime.get("_v076_projection_job_start_frame")) \
			and Time.get_ticks_msec() < _deadline:
		await process_frame
	var head_started := bool(_runtime.call("_begin_v076_captured_projection_job", int(order[0]), head))
	var head_job: RefCounted = head.get("job") as RefCounted
	_expect(head_started and head_job != null and head_job != second_job, "head starts a second exclusive producer on a later render")
	_runtime.call("prefetch_v076_captured_projection_job", _flow)
	var third_started := bool(_runtime.call("_begin_v076_captured_projection_job", int(order[2]), third))
	_expect(not third_started and third.get("job") == null \
		and int(_runtime.call("_v076_projection_job_count")) == 2, "two active-or-ready jobs cap includes unpublished completed successor")
	if head_job == null:
		await _drain()
		return
	while not bool(head_job.call("is_completed")) and Time.get_ticks_msec() < _deadline:
		await process_frame
	_expect(bool(head_job.call("is_completed")) and bool(second_job.call("is_completed")) \
		and not bool(head_job.get("_joined")) and not bool(second_job.get("_joined")), "both genuine workers ready without out-of-order joins")
	_expect((_runtime.get("_v076_projection_order") as Array) == order \
		and _published.size() == publish_start \
		and _authority_bytes() == authority_before, "worker completion order cannot change FIFO or authority")
	_rows.append({
		"stage": "three_capture_two_job_out_of_order_readiness_protocol_fixture",
		"source_sequences": order, "successor_ready_before_head_started": true,
		"two_job_resource_cap": 2, "one_admission_per_render": true,
		"ready_wait_wall_msec": Time.get_ticks_msec() - wait_started,
		"natural_combat": false, "results_injected": false,
	})
	await _drain()
	_expect(_published.size() == publish_start + 3 and not _pending(), "all three events eventually publish individually through original FIFO exact-byte checks")
	_expect((_runtime.get("_v076_projection_records") as Dictionary).is_empty() \
		and (_runtime.get("_v076_projection_order") as Array).is_empty(), "prefetched workers all consumed and registry released")
	_expect(_authority_bytes() == authority_before, "bounded prefetch and out-of-order readiness change no authority state")


func _intent(kind: String, parameters: Dictionary = {}) -> Dictionary:
	return _flow.call("submit_intent", _flow.call("issue_intent", kind, parameters)) as Dictionary


func _pending() -> bool:
	return bool((_flow.call("projection_publication_snapshot") as Dictionary).get("pending", false))


func _elapsed_balance() -> int:
	return int(_flow.get("_v076_pending_elapsed_us")) + int(_flow.get("_v076_decision_held_elapsed_us")) + int(_flow.get("_v076_projection_barrier_elapsed_us"))


func _drain() -> void:
	while _pending() and Time.get_ticks_msec() < _deadline:
		_flow.call("_process", 0.0)
		await process_frame


func _on_capture(sequence: int) -> void:
	# Test only read of the actual issued record, not a production trusted API.
	var records: Dictionary = _runtime.get("_v076_projection_records") as Dictionary
	var record: Dictionary = records.get(sequence, {}) as Dictionary
	var inputs: Dictionary = record.get("inputs", {}) as Dictionary
	var expected: Dictionary = MapSource.new().call(
		"adapt", record.get("viewer_id", ""), inputs.get("map_receipt", {}),
		inputs.get("public_facilities", []), inputs.get("legal_actions", [])
	) as Dictionary
	_expect(not expected.is_empty() and bool(MapSource.validation_report(expected).get("valid", false)), "captured actual inputs have an original strict synchronous reference")
	var actual_sync_began := Time.get_ticks_usec()
	var expected_snapshot := _runtime.call("_combat_timed_player_snapshot_body", record["viewer_id"], true) as Dictionary
	var actual_sync_usec := Time.get_ticks_usec() - actual_sync_began
	var candidate_began := Time.get_ticks_usec()
	var completed := SnapshotTail.complete(record["snapshot"], record["tail_inputs"])
	var candidate_usec := Time.get_ticks_usec() - candidate_began
	_expect(not expected_snapshot.is_empty() and not completed.is_empty(), "original sync and captured pure full tail both produce complete event")
	if not completed.is_empty():
		_expect(var_to_bytes(completed["snapshot"]) == var_to_bytes(expected_snapshot), "complete candidate full DTO byte order equals original synchronous actual event")
		var wrong_viewer := (record["tail_inputs"] as Dictionary).duplicate(true)
		wrong_viewer["viewer_id"] = "another.player"
		_expect(SnapshotTail.complete(record["snapshot"], wrong_viewer).is_empty(), "cross-player tail cannot project captured snapshot")
		var wrong_phase := (record["tail_inputs"] as Dictionary).duplicate(true)
		wrong_phase["phase"] = "future.phase"
		_expect(SnapshotTail.complete(record["snapshot"], wrong_phase).is_empty(), "future phase cannot authorize earlier event")
		var wrong_match := (record["tail_inputs"] as Dictionary).duplicate(true)
		wrong_match["match_id"] = "future.match"
		_expect(SnapshotTail.complete(record["snapshot"], wrong_match).is_empty(), "cross-match tail fails closed")
		var malformed := (record["tail_inputs"] as Dictionary).duplicate(true)
		(malformed["asset_state"] as Dictionary)["revision"] = "same revision corrupt type"
		_expect(SnapshotTail.complete(record["snapshot"], malformed).is_empty(), "full asset validation rejects same-event corrupted source")
		_expect(FrozenContext.is_frozen_data(record["tail_inputs"]), "complete event capsule recursively readonly")
	_rows.append({"stage": "actual_full_event_tail_parity", "sequence": sequence, "phase": expected_snapshot.get("phase"), "original_sync_full_snapshot_usec": actual_sync_usec, "candidate_full_tail_usec": candidate_usec, "captured_tail_bytes": var_to_bytes(record["tail_inputs"]).size(), "full_dto_bytes": var_to_bytes(expected_snapshot).size()})
	_captures.append({
		"sequence": sequence, "expected_map": expected,
		"expected_snapshot": expected_snapshot.duplicate(true),
		"published": false,
	})


func _on_published(snapshot: Dictionary) -> void:
	_published.append(snapshot.duplicate(true))
	for row in _captures:
		if bool(row.get("published", false)):
			continue
		var expected := (row.get("expected_snapshot", {}) as Dictionary).duplicate(true)
		expected.erase("map_player_projection")
		expected.erase("map_player_read_model_identity")
		var without_map := snapshot.duplicate(true)
		without_map.erase("map_player_projection")
		without_map.erase("map_player_read_model_identity")
		_expect(without_map == expected and var_to_bytes(without_map) == var_to_bytes(expected), "FIFO publishes exact full captured V075 facts rather than rereading latest authority")
		_expect(var_to_bytes(snapshot.get("map_player_projection", {})) == var_to_bytes(row.get("expected_map", {})), "worker/fallback Map equals original strict producer byte-for-byte")
		var identity: Dictionary = snapshot.get("map_player_read_model_identity", {}) as Dictionary
		var adapter := (_runtime.get("_player_map_adapters") as Dictionary).get(snapshot.get("viewer_id", "")) as RefCounted
		_expect(adapter != null and identity == (adapter.call("read_model_identity") as Dictionary) and str(identity.get("adapter_instance_id", "")) == str(adapter.get_instance_id()), "published Map identity belongs to actual registered joined adapter")
		row["published"] = true
		break


func _authority_bytes() -> PackedByteArray:
	var dbg := {}
	for actor in (_runtime.get("_dbg_by_player") as Dictionary).keys():
		dbg[actor] = ((_runtime.get("_dbg_by_player") as Dictionary)[actor] as RefCounted).call("core_authority_snapshot")
	var track := _runtime.get("_track_core") as RefCounted
	return var_to_bytes({
		"map": _runtime.get("_map_genesis_receipt"), "sun": _runtime.get("_current_sun_direction"),
		"asset": _runtime.get("_asset_state"), "facility": _runtime.get("_facility_state"),
		"solar": _runtime.get("_solar_state"), "region_sunlit": _runtime.get("_region_sunlit"),
		"batch": _runtime.get("_batch_number"), "queued": _runtime.get("_queued_by_player"),
		"locks": _runtime.get("_locked_by_player"), "track": track.get("_state"),
		"dbg": dbg, "tick": int(_kernel.call("current_tick")),
	})


func _expect(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(label)


func _finish() -> void:
	if is_instance_valid(_flow) and is_instance_valid(_runtime):
		_runtime.call("close_v076_projection_publication", _flow)
	if is_instance_valid(_application):
		_application.queue_free()
	var report := {
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"scope": "actual_Main_Owner_Flow_FIFO_component",
		"checks": _checks, "failures": _failures, "rows": _rows,
		"natural_combat": false, "animation_fluidity_proven": false,
		"pixel_readback_count": 0, "whole_match": false,
	}
	if not _output_root.is_empty() and DirAccess.make_dir_recursive_absolute(_output_root) in [OK, ERR_ALREADY_EXISTS]:
		var file := FileAccess.open(_output_root.path_join("owner-flow-snapshot-tail-barrier-report.json"), FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t"))
	print("V076_OWNER_FLOW_SNAPSHOT_TAIL_BARRIER|%s" % JSON.stringify(report))
	quit(0 if _failures.is_empty() else 1)
