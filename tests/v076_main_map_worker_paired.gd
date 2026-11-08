extends "res://tests/v076_main_map_producer_local_seal_parity.gd"

# Root stages helper and this formal Main component; worker never touches Main.
const WorkerJob := preload("res://scripts/presentation/v076_map_projection_worker_job.gd")
var _worker_jobs: Array = []

func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 60000
	_no_frame_readback = true
	_capture_root = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
		_fail("explicit guarded E evidence root required")
		_capture_root = ""
		await _worker_finish()
		return
	if DisplayServer.get_name() == "headless":
		_fail("normal Main pointer entry needs the Hidden headed renderer")
		await _worker_finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("cannot create E evidence directory")
		await _worker_finish()
		return
	root.size = TEST_VIEWPORT
	root.content_scale_size = TEST_VIEWPORT
	_application = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	_flow = _application.get_node_or_null("V075RuntimeComposition") as Node
	_runtime = _flow.get_node_or_null("V075RuntimeOwner") as Node if _flow != null else null
	_surface = _screen.find_child("CombatSurface", true, false) as Control if _screen != null else null
	if _screen == null or _flow == null or _runtime == null or _surface == null:
		_fail("formal Main bindings missing")
		await _worker_finish()
		return
	_runtime.connect("resolution_presented", _cold_on_resolution)
	if not await _start_from_normal_menu() or not await _wait_match_started(20000):
		_fail("normal legal setup/start input did not produce Main match")
		await _worker_finish()
		return
	var skip := _visible_button("CoachSkipAll")
	if skip != null:
		_read_expect(await _click_button(skip, "snapshot_readset_skip_coach"), "existing coach skip is a real button input")
	await _frames(8)
	# A real legal lock click, followed by ordinary Kernel/AI processing only.
	# Sampling follows at least one observed public resolution, not an injected
	# phase/tick and not the initial 80-legal-action submission state.
	var lock := _visible_button("LockSubmitButton")
	if lock == null:
		lock = _visible_button("LockButton")
	if lock == null or lock.disabled or not await _click_button(lock, "map_cold_normal_local_submission_lock"):
		_fail("normal local submission lock button unavailable or unclicked")
		await _worker_finish()
		return
	var observed_resolution := false
	while Time.get_ticks_msec() < _deadline_msec:
		var observed_phase := str(_runtime.get("_phase"))
		if observed_phase == "failed":
			_fail("real Kernel entered failed while awaiting first resolution")
			break
		if _cold_resolution_count > 0 and observed_phase in ["resolving", "maintenance"]:
			observed_resolution = true
			break
		await process_frame
	_read_expect(observed_resolution, "real Kernel/AI reached at least one public resolution after legal local lock")
	if not observed_resolution:
		await _worker_finish()
		return
	_read_live_tick = int(_flow.get_node("V076DeterministicKernel").call("current_tick"))
	# Stop this owned test's frame source during synchronous component sampling.
	# No rule-state field or authority DTO is replaced. Reads stay event-current.
	_flow.process_mode = Node.PROCESS_MODE_DISABLED
	var viewer := str(_runtime.call("local_player_id"))
	var authority_before := _read_authority_bytes()
	var snapshot := _runtime.call("player_snapshot", viewer) as Dictionary
	_read_expect(not snapshot.is_empty() and int(snapshot.get("region_count", -1)) == 16 and (_runtime.call("player_ids") as Array).size() == 8, "real Main generated eight-player/sixteen-region snapshot")
	var receipt := _runtime.call("_player_map_receipt", true) as Dictionary
	var facilities := _runtime.call("_public_facility_slots") as Array
	var legal := _runtime.call("_player_map_legal_actions", snapshot, viewer) as Array
	_read_expect(var_to_bytes(legal) == var_to_bytes(snapshot.get("legal_actions", [])), "V074 uses same-call authorized legal actions without a second query")
	_read_expect(legal.is_empty() and str(snapshot.get("phase", "")) in ["resolving", "maintenance"], "real resolution/maintenance source has zero legal targets before sampling")
	var actual_adapter := _runtime.call("_player_map_adapter", viewer) as RefCounted
	var compound_selected: bool = actual_adapter.has_method("adapt_with_read_model_identity")
	var session := "component.session.%s.%s" % [str(_runtime.get("_match_id")), str(_runtime.get_instance_id())]
	var expected: Dictionary = MapSource.new().call("adapt", viewer, receipt, facilities, legal) as Dictionary
	_read_expect(not expected.is_empty(), "actual source synchronous E382 Map produces a valid current projection")
	_read_measure("synchronous_map_complete_main_thread", func() -> Variant:
		return MapSource.new().call("adapt", viewer, receipt, facilities, legal), 3)
	for sample in range(3):
		await _worker_actual_sample(session, 10 + sample, 100 + sample, viewer, receipt, facilities, legal, expected)
	await _worker_rejection_cases(session, viewer, receipt, facilities, legal, expected)
	_read_rows.append({"section": "actual_input_shape", "source": "actual_Main_first_resolution_after_normal_menu_and_lock", "region_count": int(snapshot.get("region_count", -1)), "facility_rows": facilities.size(), "legal_rows": legal.size(), "phase": str(snapshot.get("phase", "")), "tick": _read_live_tick, "resolution_receipts": _cold_resolution_count, "owner_flow_thread_integration": false, "natural_combat": false, "animation_fluidity_proven": false})
	_read_expect(Time.get_ticks_msec() <= _deadline_msec, "component remained inside original sixty-second wall deadline")
	_read_expect(_read_authority_bytes() == authority_before, "read-only component operations preserve actual Core, DBG, map, asset, fee, RNG and Kernel authority bytes")
	_read_rows.append({"source": "actual_Main_normal_menu_entry", "committed_tick": _read_live_tick, "phase": str(snapshot.get("phase", "")), "facility_rows": facilities.size(), "legal_rows": legal.size(), "observed_public_resolution_count": _cold_resolution_count, "sampling_phase": str(snapshot.get("phase", "")), "production_compound_identity_selected": compound_selected, "component_only": true, "natural_combat": false, "fluidity_proven": false})
	await _worker_finish()



func _worker_wait(job: RefCounted) -> Array:
	var intervals: Array = []
	var previous := Time.get_ticks_usec()
	while not bool(job.call("is_completed")) and Time.get_ticks_msec() < _deadline_msec:
		await process_frame
		var now := Time.get_ticks_usec()
		intervals.append(now - previous)
		previous = now
	return intervals


func _worker_max(values: Array) -> int:
	var maximum := 0
	for value in values:
		maximum = maxi(maximum, int(value))
	return maximum


func _worker_actual_sample(session: String, sequence: int, generation: int, viewer: String, receipt: Dictionary, facilities: Array, legal: Array, expected: Dictionary) -> void:
	var job: RefCounted = WorkerJob.new()
	_worker_jobs.append(job)
	var input_before := var_to_bytes([receipt, facilities, legal])
	var began := Time.get_ticks_usec()
	var pending: Dictionary = job.call("begin", session, sequence, generation, viewer, receipt, facilities, legal) as Dictionary
	var main_begin_usec := Time.get_ticks_usec() - began
	_read_expect(str(pending.get("status", "")) == "pending", "actual eligible input starts one dedicated Map worker")
	if str(pending.get("status", "")) != "pending":
		return
	var witness: PackedByteArray = job.call("admitted_input_witness") as PackedByteArray
	var outward := witness.duplicate()
	outward[0] = int(outward[0]) ^ 1
	_read_expect((job.call("admitted_input_witness") as PackedByteArray) == witness, "outward input witness edit cannot modify job admission")
	var intervals: Array = await _worker_wait(job)
	_read_expect(bool(job.call("is_completed")), "pure Map worker completes inside bounded wait")
	if not bool(job.call("is_completed")):
		return
	var finish_began := Time.get_ticks_usec()
	var outcome: Dictionary = job.call("finish", session, sequence, generation, viewer) as Dictionary
	var main_finish_usec := Time.get_ticks_usec() - finish_began
	_read_expect(str(outcome.get("status", "")) == "ready", "joined actual producer attests current token/input/context")
	if str(outcome.get("status", "")) != "ready":
		_read_rows.append({"worker_failure": outcome})
		return
	_read_expect(ColdWire.is_closed_data(outcome), "outcome is pure closed data with no adapter/Object handle")
	_read_expect(var_to_bytes(outcome.get("projection", {})) == var_to_bytes(expected), "worker projection exact values, order, privacy, targets and seals match synchronous E382")
	var outward_projection: Dictionary = outcome.get("projection", {}) as Dictionary
	outward_projection["viewer_id"] = "viewer.outward_edit"
	var ready_adapter: RefCounted = job.get("_finished_adapter") as RefCounted
	var retained_outcome: Dictionary = job.get("_finished_outcome") as Dictionary
	_read_expect(ready_adapter != null and var_to_bytes(ready_adapter.call("projection")) == var_to_bytes(expected) and var_to_bytes(retained_outcome.get("projection", {})) == var_to_bytes(expected), "outward result edit cannot alter joined producer packet or retained outcome")
	# Keep later DTO identity assertions on their original independent value.
	outcome["projection"] = expected.duplicate(true)
	var adopt_began := Time.get_ticks_usec()
	var adapter: RefCounted = job.call("take_finished_adapter") as RefCounted
	var main_adopt_usec := Time.get_ticks_usec() - adopt_began
	_read_expect(adapter != null and adapter.get_script() == MapSource, "one-shot private lease is the actual fixed Map producer")
	if adapter != null:
		var identity: Dictionary = adapter.call("read_model_identity") as Dictionary
		_read_expect(identity == (outcome.get("read_model_identity", {}) as Dictionary), "published identity belongs to joined producer instance and generation")
		_read_expect(var_to_bytes(adapter.call("projection")) == var_to_bytes(expected), "foreground read after join uses complete validated packet")
		_read_expect(not (adapter.call("read_target_rail_model", identity, "") as Dictionary).is_empty(), "actual joined capability supports normal target rail consumption")
	_read_expect(job.call("take_finished_adapter") == null, "adapter lease cannot be taken twice")
	_read_expect(input_before == var_to_bytes([receipt, facilities, legal]), "worker input capture does not mutate captured actual source data")
	_read_rows.append({"section": "threaded_actual_map_sample", "event_sequence": sequence, "main_begin_usec": main_begin_usec, "original_strict_input_gate_usec": int(outcome.get("admission_usec", -1)), "worker_complete_usec": int(outcome.get("worker_usec", -1)), "worker_extra_full_report_usec": int(outcome.get("worker_full_validation_usec", -1)), "main_finish_join_proof_usec": main_finish_usec, "main_adopt_usec": main_adopt_usec, "elapsed_wall_usec": Time.get_ticks_usec() - began, "yielded_main_frames": intervals.size(), "yield_frame_max_usec": _worker_max(intervals), "yield_frame_intervals_usec": intervals, "component_only": true, "production_barrier_tested": false, "fluidity_proven": false})


func _worker_rejection_cases(session: String, viewer: String, receipt: Dictionary, facilities: Array, legal: Array, expected: Dictionary) -> void:
	var unknown_receipt := receipt.duplicate(true)
	unknown_receipt["_unused_extra"] = RefCounted.new()
	var unknown: RefCounted = WorkerJob.new()
	_worker_jobs.append(unknown)
	var response: Dictionary = unknown.call("begin", session, 20, 200, viewer, unknown_receipt, facilities, legal) as Dictionary
	_read_expect(str(response.get("status", "")) == "sync_fallback" and bool(response.get("fallback_required", false)), "unknown Object input retains original synchronous path instead of entering worker")
	_read_expect(not bool(unknown.call("is_completed")) and unknown.call("take_finished_adapter") == null, "ineligible input supplies no worker or trusted adapter")
	var legacy: RefCounted = MapSource.new()
	_read_expect(var_to_bytes(legacy.call("adapt", viewer, unknown_receipt, facilities, legal)) == var_to_bytes(expected), "original accepted-unused-Object behavior remains available unchanged")
	for field in range(4):
		var job: RefCounted = WorkerJob.new()
		_worker_jobs.append(job)
		var pending: Dictionary = job.call("begin", session, 30 + field, 300 + field, viewer, receipt, facilities, legal) as Dictionary
		_read_expect(str(pending.get("status", "")) == "pending", "stale-token component receives actual eligible bytes")
		if str(pending.get("status", "")) != "pending":
			continue
		await _worker_wait(job)
		var args: Array = [session, 30 + field, 300 + field, viewer]
		if field == 0:
			args[0] = session + ".new_session"
		elif field == 1:
			args[1] = 900
		elif field == 2:
			args[2] = 901
		else:
			args[3] = "viewer.wrong"
		var rejected: Dictionary = job.callv("finish", args) as Dictionary
		_read_expect(str(rejected.get("status", "")) == "discard" and job.call("take_finished_adapter") == null, "stale four-tuple field %d cannot publish or supply lease" % field)
	var tainted: RefCounted = WorkerJob.new()
	_worker_jobs.append(tainted)
	response = tainted.call("begin", session, 40, 400, viewer, receipt, facilities, legal) as Dictionary
	_read_expect(str(response.get("status", "")) == "pending", "taint component receives actual eligible bytes")
	if str(response.get("status", "")) == "pending":
		await _worker_wait(tainted)
		var packet: PackedByteArray = tainted.get("_input_packet") as PackedByteArray
		packet[0] = int(packet[0]) ^ 1
		tainted.set("_input_packet", packet)
		_read_expect((tainted.get("_input_packet") as PackedByteArray) != (tainted.get("_input_witness") as PackedByteArray), "taint premise changes actual field and leaves independent witness intact")
		var rejected: Dictionary = tainted.call("finish", session, 40, 400, viewer) as Dictionary
		_read_expect(str(rejected.get("status", "")) == "sync_fallback" and tainted.call("take_finished_adapter") == null, "actual input packet poisoning cannot publish or issue capability")
	var context_taint: RefCounted = WorkerJob.new()
	_worker_jobs.append(context_taint)
	response = context_taint.call("begin", session, 42, 402, viewer, receipt, facilities, legal) as Dictionary
	_read_expect(str(response.get("status", "")) == "pending", "context taint component receives actual eligible bytes")
	if str(response.get("status", "")) == "pending":
		await _worker_wait(context_taint)
		var packet: PackedByteArray = context_taint.get("_context_packet") as PackedByteArray
		packet[0] = int(packet[0]) ^ 1
		context_taint.set("_context_packet", packet)
		_read_expect((context_taint.get("_context_packet") as PackedByteArray) != (context_taint.get("_context_witness") as PackedByteArray), "context taint premise changes actual packet without aliasing witness")
		var rejected: Dictionary = context_taint.call("finish", session, 42, 402, viewer) as Dictionary
		_read_expect(str(rejected.get("status", "")) == "sync_fallback" and context_taint.call("take_finished_adapter") == null, "context packet poisoning cannot publish or supply adapter lease")
	var output_taint: RefCounted = WorkerJob.new()
	_worker_jobs.append(output_taint)
	response = output_taint.call("begin", session, 41, 401, viewer, receipt, facilities, legal) as Dictionary
	_read_expect(str(response.get("status", "")) == "pending", "output taint component receives actual eligible bytes")
	if str(response.get("status", "")) == "pending":
		await _worker_wait(output_taint)
		var ready: Dictionary = output_taint.call("finish", session, 41, 401, viewer) as Dictionary
		_read_expect(str(ready.get("status", "")) == "ready", "output poisoning begins after actual valid worker join")
		var producer: RefCounted = output_taint.get("_finished_adapter") as RefCounted
		if producer != null:
			var packet: PackedByteArray = producer.get("_read_model_packet") as PackedByteArray
			packet[0] = int(packet[0]) ^ 1
			producer.set("_read_model_packet", packet)
			_read_expect(not bool(producer.call("_read_model_packet_intact")), "output taint premise mismatches independent producer witness")
			_read_expect(output_taint.call("take_finished_adapter") == null, "poisoned output packet cannot supply foreground capability")
	var shutdown_job: RefCounted = WorkerJob.new()
	_worker_jobs.append(shutdown_job)
	response = shutdown_job.call("begin", session, 43, 403, viewer, receipt, facilities, legal) as Dictionary
	_read_expect(str(response.get("status", "")) == "pending", "shutdown component creates a real started pure worker")
	_read_expect(bool(shutdown_job.call("close_for_shutdown")), "Main teardown joins the started worker even if it has not completed")
	_read_expect(not bool(shutdown_job.call("is_completed")) and shutdown_job.call("take_finished_adapter") == null, "closed worker has no started thread or transferable capability")
	_read_expect(str((shutdown_job.call("finish", session, 43, 403, viewer) as Dictionary).get("reason_code", "")) == "job_already_joined", "closed worker cannot rejoin or publish")
	_read_expect(bool(shutdown_job.call("close_for_shutdown")), "shutdown close is idempotent")


func _worker_finish() -> void:
	# Only this owned process's final teardown can wait for an alive pure job.
	# All normal frame publication joins remain nonblocking; no lease is issued
	# during cleanup and every Thread is joined before its resources are freed.
	for job_variant in _worker_jobs:
		var job := job_variant as RefCounted
		_read_expect(bool(job.call("close_for_shutdown")), "owned Main teardown joins/closes each retained job before destruction")
	_finish()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	var report := {"status": "PASS" if _failures.is_empty() else "FAIL", "scope": "actual_Main_normal_lock_first_resolution_Map_worker_component", "owner_flow_thread_integration": false, "full_match": false, "natural_combat": false, "animation_fluidity_proven": false, "fixture_world_injection_count": 0, "pixel_readback_count": 0, "checks": _read_checks, "failures": _failures, "elapsed_msec": Time.get_ticks_msec() - _started_msec, "input_trace": _input_trace, "bounded_ui_diagnostic": _driver_ui_diagnostic(), "rows": _read_rows}
	if not _capture_root.is_empty():
		var handle := FileAccess.open(_capture_root.path_join("main-map-worker-paired-report.json"), FileAccess.WRITE)
		if handle != null:
			handle.store_string(JSON.stringify(report, "\t"))
		else:
			_failures.append("cannot save E-only worker component evidence")
	print("V076_MAIN_MAP_WORKER_PAIRED|status=%s|checks=%d|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", _read_checks, JSON.stringify(_failures)])
	print("V076_MAIN_MAP_WORKER_PAIRED_TIMINGS|%s" % JSON.stringify(_read_rows))
	quit(0 if _failures.is_empty() else 1)