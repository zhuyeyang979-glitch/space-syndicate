extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Asset := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const PublicBatch := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")

var _main: Node
var _flow: Node
var _owner: Node
var _kernel: Node
var _checks: int = 0
var _failures: Array[String] = []
var _report: Dictionary = {}
var _saved_worker_env: String = ""
var _faults: Array[Dictionary] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_saved_worker_env = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "1")
	root.size = Vector2i(1600, 960)
	root.content_scale_size = root.size
	_main = MainScene.instantiate()
	root.add_child(_main)
	current_scene = _main
	await process_frame
	_flow = _main.get_node_or_null("V075RuntimeComposition")
	_expect(_flow != null, "actual Main Flow exists")
	if _flow == null:
		await _finish()
		return
	# Only the component's wall-clock driving is disabled. The one call below
	# uses existing pacing, production capture, Kernel commit, consume and ACK.
	_flow.process_mode = Node.PROCESS_MODE_DISABLED
	_flow.connect("runtime_fault_presented", func(value: Dictionary) -> void: _faults.append(value.duplicate(true)))
	var genesis_started: int = Time.get_ticks_usec()
	var started: Dictionary = _intent("new_game.start", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})
	_report["genesis_usec"] = Time.get_ticks_usec() - genesis_started
	_expect(bool(started.get("accepted", false)), "typed ordinary eight-player sixteen-region new game accepted")
	if not bool(started.get("accepted", false)):
		_report["start_failure"] = started
		await _finish()
		return
	_owner = _flow.get_node_or_null("V075RuntimeOwner")
	_kernel = _flow.get_node_or_null("V076DeterministicKernel")
	_expect(_owner != null and _kernel != null, "actual Owner and Kernel exist")
	if _owner == null or _kernel == null:
		await _finish()
		return
	_expect(_owner.has_method("v076_consume_stage_performance_snapshot"), "exact consume-stage measurement API installed")
	if not _owner.has_method("v076_consume_stage_performance_snapshot"):
		await _finish()
		return
	var players: Array = _owner.call("player_ids") as Array
	var local: String = str(_owner.call("local_player_id"))
	_expect(players.size() == 8 and players.has(local), "actual roster has one local human and seven AI seats")
	_expect(str(_owner.get("_v076_commodity_policy")) == "legacy_facility_proxy", "ordinary new game takes actual legacy AI branch")
	_expect(not bool(_owner.get("_ai_submission_started")), "first submission has not been processed before measured tick")
	_expect(int(_kernel.call("current_tick")) == 0 and int(_owner.get("_clock_msec")) == 0, "measured genesis precedes first committed tick")
	var native_objects: Dictionary = {}
	var dbg_by_player: Dictionary = _owner.get("_dbg_by_player") as Dictionary
	for actor: Variant in players:
		var native: Object = dbg_by_player.get(actor) as Object
		_expect(native != null and native.get_script() != null, "actual native DBG object bound for seat " + str(players.find(actor)))
		if native != null and native.get_script() != null:
			native_objects[str(actor)] = {
				"instance_id": native.get_instance_id(),
				"source": native.get_script().resource_path,
				"source_sha256": FileAccess.get_sha256(native.get_script().resource_path),
			}
	_report["actual_native_objects"] = native_objects
	_report["source_binding"] = _source_binding()
	# Match the existing 180 component through the current officially legal Starter queue/lock.
	var initial: Dictionary = _flow.call("local_snapshot") as Dictionary
	var queued_local: bool = false
	for option: Variant in initial.get("legal_actions", []) as Array:
		if not option is Dictionary or str((option as Dictionary).get("action_domain", "facility")) != "facility":
			continue
		var receipt: Dictionary = _intent("card.queue", {"card_instance_id": str((option as Dictionary).get("card_instance_id", "")), "target_slot_id": str((option as Dictionary).get("target_slot_id", ""))})
		if bool(receipt.get("accepted", false)):
			queued_local = true
			break
	_expect(queued_local, "current official Starter queue accepted through typed intent")
	_expect(bool(_intent("submission.lock").get("accepted", false)), "current official local submission lock accepted")
	var before_stages: Dictionary = _owner.call("v076_consume_stage_performance_snapshot") as Dictionary
	var before_projection: Dictionary = _owner.call("combat_projection_performance_snapshot") as Dictionary
	var before_flow: Dictionary = _flow.call("combat_frame_performance_snapshot") as Dictionary
	var resumed: Dictionary = _intent("ui.pacing.set", {"multiplier": 1})
	_expect(bool(resumed.get("accepted", false)), "existing pacing intent accepts one-times interval")
	var tick_before: int = int(_kernel.call("current_tick"))
	var input_usec: int = int(_kernel.call("next_tick_elapsed_input_us"))
	var consume_started: int = Time.get_ticks_usec()
	_flow.call("_process", float(input_usec) / 1_000_000.0)
	var measured_usec: int = Time.get_ticks_usec() - consume_started
	var after_stages: Dictionary = _owner.call("v076_consume_stage_performance_snapshot") as Dictionary
	var after_projection: Dictionary = _owner.call("combat_projection_performance_snapshot") as Dictionary
	var after_flow: Dictionary = _flow.call("combat_frame_performance_snapshot") as Dictionary
	var actor_before_count: int = (before_stages.get("ai_actor_traces", []) as Array).size()
	var actor_after_rows: Array = after_stages.get("ai_actor_traces", []) as Array
	var measured_seats: Dictionary = {}
	for index: int in range(actor_before_count, actor_after_rows.size()):
		var row: Dictionary = actor_after_rows[index] as Dictionary
		_expect(int(row.get("tick", -1)) == tick_before + 1 and str(row.get("phase_before", "")) == "submission", "per-seat trace belongs to exact first submission tick")
		_expect(not bool(row.get("actor_is_local", true)) and bool(row.get("accepted", false)), "per-seat trace records accepted original AI authority")
		measured_seats[int(row.get("actor_seat", -1))] = true
		var stages: Dictionary = row.get("stage_elapsed_usec", {}) as Dictionary
		_expect(stages.size() == 10, "all ten original AI segments retained in numeric trace")
		for value: Variant in stages.values():
			_expect(typeof(value) == TYPE_INT and int(value) >= 0, "trace contains numeric nonnegative elapsed only")
	_expect(measured_seats.size() == 7, "one exact attributed trace for every actual AI seat")
	_expect((after_stages.get("slow_tick_traces", []) as Array).size() > (before_stages.get("slow_tick_traces", []) as Array).size(), "first submission records exact slow tick identity")
	_report["measured_tick"] = {
		"input_usec": input_usec, "flow_process_usec": measured_usec,
		"tick_before": tick_before, "tick_after": int(_kernel.call("current_tick")),
		"owner_clock_msec": int(_owner.get("_clock_msec")),
		"phase": str(_owner.call("phase")), "batch_number": int(_owner.get("_batch_number")),
		"stages_before": before_stages, "stages_after": after_stages,
		"projection_before": before_projection, "projection_after": after_projection,
		"flow_before": before_flow, "flow_after": after_flow,
		"publication": _flow.call("projection_publication_snapshot"),
	}
	_expect(int(_kernel.call("current_tick")) == tick_before + 1, "one existing production Flow interval commits exactly one tick with ACK")
	_expect(int(_owner.get("_clock_msec")) == (tick_before + 1) * 50, "Owner clock agrees with committed Kernel tick")
	_expect(bool(_owner.get("_ai_submission_started")), "original first submission AI loop completed")
	var locked: Dictionary = _owner.get("_locked_by_player") as Dictionary
	var queues: Dictionary = _owner.get("_queued_by_player") as Dictionary
	var witnesses: Dictionary = _owner.get("_v075_ai_observation_witness_by_actor") as Dictionary
	var seat_results: Array[Dictionary] = []
	for actor: Variant in players:
		if str(actor) == local:
			continue
		var queue: Array = queues.get(actor, []) as Array
		_expect(bool(locked.get(actor, false)), "original AI authority locked seat " + str(players.find(actor)))
		_expect(queue.size() <= int((_owner.get_script().get_script_constant_map() as Dictionary).get("V075_AUTO_ACTION_LIMIT", -1)), "original bounded action limit holds for AI seat " + str(players.find(actor)))
		_expect(not (witnesses.get(actor, {}) as Dictionary).is_empty(), "original AI observation witness retained for seat " + str(players.find(actor)))
		seat_results.append({"seat": players.find(actor), "locked": bool(locked.get(actor, false)), "queued_count": queue.size(), "has_observation_witness": witnesses.has(actor)})
	_report["actual_seat_results"] = seat_results
	_expect(bool(locked.get(local, false)), "original local typed submission lock retained")
	_expect(_faults.is_empty(), "actual Main raises no runtime fault")
	# Freeze wall input at this exact tick; only already-issued display records drain.
	var paused: Dictionary = _intent("ui.pacing.set", {"multiplier": 0})
	_expect(bool(paused.get("accepted", false)), "existing Pause works after first submission")
	var authority_after_tick: PackedByteArray = _authority_bytes()
	var drain_started: int = Time.get_ticks_usec()
	var drain_deadline: int = Time.get_ticks_msec() + 30000
	while bool((_flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)) and Time.get_ticks_msec() < drain_deadline:
		_flow.call("_process", 0.0)
		await process_frame
	_report["paused_drain_usec"] = Time.get_ticks_usec() - drain_started
	_report["publication_after_drain"] = _flow.call("projection_publication_snapshot")
	_expect(not bool((_flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)), "paused existing FIFO drains complete display records")
	_expect(_authority_bytes() == authority_after_tick, "display drain does not mutate complete native authority or Kernel tick")
	_expect(bool(Asset.validation_report(_owner.get("_asset_state")).get("valid", false)), "actual post-AI complete Asset authority validates")
	_expect(bool(PublicBatch.validation_report(_owner.get("_facility_state")).get("valid", false)), "actual post-AI complete Public/Facility authority validates")
	await _finish()

func _intent(action: String, payload: Dictionary = {}) -> Dictionary:
	return _flow.call("submit_intent", _flow.call("issue_intent", action, payload)) as Dictionary

func _source_binding() -> Dictionary:
	var result: Dictionary = {}
	for path: String in [
		"res://scripts/v075_runtime/v075_runtime_owner.gd",
		"res://scripts/v073_runtime/v073_sample_runtime_owner.gd",
		"res://scripts/v074_runtime/v074_runtime_owner.gd",
		"res://scripts/v075_runtime/v075_application_flow.gd",
	]:
		result[path] = FileAccess.get_sha256(path)
	return result

func _authority_bytes() -> PackedByteArray:
	var dbg: Dictionary = {}
	for actor: Variant in (_owner.get("_dbg_by_player") as Dictionary).keys():
		dbg[actor] = ((_owner.get("_dbg_by_player") as Dictionary)[actor] as RefCounted).call("core_authority_snapshot")
	var track: RefCounted = _owner.get("_track_core") as RefCounted
	return var_to_bytes({
		"map": _owner.get("_map_genesis_receipt"), "sun": _owner.get("_current_sun_direction"),
		"asset": _owner.get("_asset_state"), "facility": _owner.get("_facility_state"),
		"solar": _owner.get("_solar_state"), "region_sunlit": _owner.get("_region_sunlit"),
		"batch": _owner.get("_batch_number"), "queued": _owner.get("_queued_by_player"),
		"locks": _owner.get("_locked_by_player"), "track": track.get("_state"),
		"dbg": dbg, "tick": int(_kernel.call("current_tick")), "clock": _owner.get("_clock_msec"),
	})

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _finish() -> void:
	_report["schema"] = "V076ActualMainFirstSubmissionStageComponentV1"
	_report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	_report["checks"] = _checks
	_report["failures"] = _failures
	_report["evidence_class"] = "ACTUAL_MAIN_ONE_ORIGINAL_SUBMISSION_TICK_COMPONENT"
	_report["performance_acceptance"] = false
	_report["natural_frame_acceptance"] = false
	_report["fixture_authority_writes"] = 0
	_report["direct_gameplay_commands"] = 0
	var output_path: String = OS.get_environment("V076_CONSUME_STAGE_OUTPUT")
	if output_path.is_empty():
		output_path = "E:/SpaceSyndicateData/development/20261001/pure-asset-facility-context/giant-consume-178/first-submission-component-report.json"
	if output_path.is_absolute_path() and output_path.to_lower().begins_with("e:/spacesyndicatedata/"):
		var file: FileAccess = FileAccess.open(output_path, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(_report, "\t"))
			file.close()
		else:
			_expect(false, "explicit E component output opens")
	else:
		_expect(false, "component output remains under authorized E storage")
	_report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	_report["checks"] = _checks
	_report["failures"] = _failures
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", _saved_worker_env)
	if is_instance_valid(_main):
		current_scene = null
		_main.queue_free()
	for unused: int in range(4):
		await process_frame
	print("V076_ACTUAL_MAIN_FIRST_SUBMISSION_STAGE|%s" % JSON.stringify(_report))
	quit(0 if _failures.is_empty() else 1)
