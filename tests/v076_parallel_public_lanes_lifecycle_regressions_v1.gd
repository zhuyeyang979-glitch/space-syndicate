extends SceneTree

# Isolated lifecycle fixture: real authored Arrangement + production module/Tween.
# No Screen/Director authority ACK claim, Main, Flow, Kernel, time advance or fake finish.
const ArrangementScene := preload("res://scenes/ui/v075/V075PublicActionArrangement.tscn")
const REPORT_ENV := "V076_PARALLEL_PUBLIC_LANES_LIFECYCLE_REPORT_PATH"
const MARKER := "V076_PARALLEL_PUBLIC_LANES_LIFECYCLE_REGRESSIONS_V1"
const MAX_RUNTIME_MSEC := 10000
const SOURCE_BINDINGS := {
	"res://scripts/ui/v075/v075_public_action_arrangement.gd": "E72B98D9D6C9DF9DC0A02A94EC1554FD7068333C936061E8F7634F3A53C15E75",
	"res://scripts/ui/v075/v075_sample_game_screen.gd": "B4716D6374FCB2216A6ABB0896C132A6DFC3DBF028053DCB778C3F7C46A9D0A5",
	"res://scripts/presentation/v076_parallel_public_resolution_lanes.gd": "9EA4E29A1163A29DA6CFD4030A5E884F44615B8305AA1190F2A56F327619DB80",
	"res://scenes/ui/v076/V076ParallelPublicResolutionLanes.tscn": "E28A5E130A79EA7CC93F70D247E0A44389EFB5F2BB0D6D7ACD8E359943D171BA",
	"res://scenes/ui/v075/V075PublicActionArrangement.tscn": "CF3CDA326EE2533BA248E9C51F03B83877035FE26B8CC318856DCD25AC2A3FBA",
}
var _checks: Array[Dictionary] = []
var _failures: Array[String] = []
var _cases: Array[Dictionary] = []
var _started_msec: int = 0
var _deadline_msec: int = 0
var _report_path: String = ""

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + MAX_RUNTIME_MSEC
	_report_path = OS.get_environment(REPORT_ENV).replace("\\", "/")
	_expect(_report_path.begins_with("E:/") and _report_path.ends_with(".json"),
		"explicit E JSON report destination")
	_expect(OS.get_environment("V076_PARALLEL_PUBLIC_LANES_EXPERIMENT") != "1",
		"test uses explicit public enable API after ready")
	for path_variant in SOURCE_BINDINGS:
		var path: String = str(path_variant)
		_expect(FileAccess.get_sha256(path).to_upper() == SOURCE_BINDINGS[path],
			"exact frozen source " + path)
	if not _failures.is_empty():
		_finish()
		return
	root.content_scale_size = Vector2i(1600, 960)
	root.size = Vector2i(1600, 960)
	await _run_case("started_reset")
	if Time.get_ticks_msec() < _deadline_msec:
		await _run_case("finished_reset")
	if Time.get_ticks_msec() < _deadline_msec:
		await _run_case("rejected_ack")
	_expect(_cases.size() == 3, "three lifecycle cohorts completed")
	_expect(Time.get_ticks_msec() - _started_msec <= MAX_RUNTIME_MSEC,
		"whole lifecycle driver bounded to ten seconds")
	_finish()

func _resources_clear() -> bool:
	# Fixture-only no Map/Combat/facility participants. Does not change production guard.
	return true

func _run_case(mode: String) -> void:
	var arrangement: Control = ArrangementScene.instantiate() as Control
	_expect(arrangement != null, mode + " actual Arrangement instantiates")
	if arrangement == null:
		return
	root.add_child(arrangement)
	arrangement.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	arrangement.call("configure_parallel_public_resource_guard", Callable(self, "_resources_clear"))
	var enabled: Dictionary = arrangement.call("set_parallel_public_lanes_enabled", true) as Dictionary
	_expect(bool(enabled.get("accepted", false)) and bool(enabled.get("enabled", false)),
		mode + " public enable accepted")
	var ctx: Dictionary = {
		"mode": mode, "start_ids": [], "finish_ids": [], "start_edges": [], "finish_edges": [],
		"focus_ready_ids": [], "start_by_id": {}, "ack_results": [], "reset_triggered": false,
		"old_id": mode + ".old", "pending_id": mode + ".pending", "new_id": mode + ".new",
		"initial_snapshot": _snapshot(arrangement),
	}
	arrangement.connect("resolution_presentation_started", Callable(self, "_on_started").bind(arrangement, ctx))
	arrangement.connect("resolution_focus_ready", Callable(self, "_on_focus_ready").bind(ctx))
	arrangement.connect("resolution_presentation_finished", Callable(self, "_on_finished").bind(arrangement, ctx))
	ctx["old_admission"] = _admit(arrangement, str(ctx["old_id"]))
	# Same slot keeps this pending behind old in reset cohorts; ACK cohort uses two real concurrent jobs.
	ctx["pending_admission"] = _admit(arrangement, str(ctx["pending_id"]), mode != "rejected_ack")
	_expect(bool((ctx["old_admission"] as Dictionary).get("queued", false))
		and bool((ctx["pending_admission"] as Dictionary).get("queued", false)), mode + " both original receipts queued")
	var settled: bool = false
	while Time.get_ticks_msec() < _deadline_msec:
		var state: Dictionary = _snapshot(arrangement)
		if mode == "rejected_ack":
			if int(state.get("completed_waiting_count", -1)) == 2 and (ctx["finish_ids"] as Array).size() >= 1:
				settled = true
				break
		elif (ctx["finish_ids"] as Array).has(ctx["new_id"]) and int(state.get("active_count", -1)) == 0:
			settled = true
			break
		await process_frame
	_expect(settled, mode + " real production Tween/timers reached expected boundary")
	if settled:
		if mode == "rejected_ack":
			await _verify_rejected_ack(arrangement, ctx)
		else:
			_verify_reset_case(arrangement, ctx)
	ctx["before_cleanup_snapshot"] = _snapshot(arrangement)
	ctx["before_cleanup_finish_ids"] = (ctx["finish_ids"] as Array).duplicate()
	# Only public reset cleans up. Never emit completion or advance production timers.
	arrangement.call("reset_for_new_game", "fixture_cleanup")
	ctx["after_cleanup_snapshot"] = _snapshot(arrangement)
	if mode == "rejected_ack":
		_expect(ctx["finish_ids"] == [ctx["old_id"], ctx["pending_id"]], mode + " reset only cancels un-emitted completed follower once")
		var cleanup_edge: Dictionary = ((ctx["finish_edges"] as Array)[-1] as Dictionary).get("evidence", {}) as Dictionary
		_expect(str(cleanup_edge.get("terminal_status", "")) == "CANCELLED_FIXTURE_CLEANUP", mode + " pending cleanup has actual reset cancellation evidence")
		_expect((ctx["ack_results"] as Array).is_empty(), mode + " never sends or accepts a valid ACK")
	_expect(int((ctx["after_cleanup_snapshot"] as Dictionary).get("active_count", -1)) == 0
		and int((ctx["after_cleanup_snapshot"] as Dictionary).get("waiting_count", -1)) == 0,
		mode + " public reset cleanup empty")
	_cases.append(ctx)
	arrangement.queue_free()
	await process_frame
	await process_frame

func _admit(arrangement: Control, id: String, same_slot: bool = false) -> Dictionary:
	return arrangement.call("consume_public_resolution_receipt", {
		"accepted": true, "receipt_id": id, "combat_receipt_id": id,
		"anonymous_action_id": "anonymous." + id, "action_domain": "facility",
		"facility_type": "factory", "industry_id": "life", "facility_action_mode": "BUILD",
		"target_region_id": "", "target_slot_id": "lifecycle.shared" if same_slot or id.ends_with(".old") else "lifecycle." + id,
		"outcome_id": "facility_action_resolved", "reason_code": "facility_action_resolved",
		"card_definition_id": "facility.factory.life.rank_1", "public_effect_label": "Lifecycle fixture",
	}) as Dictionary

func _on_started(receipt: Dictionary, evidence: Dictionary, arrangement: Control, ctx: Dictionary) -> void:
	var id: String = str(receipt.get("presentation_receipt_id", ""))
	(ctx["start_ids"] as Array).append(id)
	var edge: Dictionary = {"id": id, "at_usec": Time.get_ticks_usec(), "evidence": evidence.duplicate(true)}
	(ctx["start_edges"] as Array).append(edge)
	(ctx["start_by_id"] as Dictionary)[id] = edge
	_check_evidence(evidence, str(ctx["mode"]) + " start " + id)
	if str(ctx["mode"]) == "started_reset" and id == ctx["old_id"] and not bool(ctx["reset_triggered"]):
		ctx["reset_triggered"] = true
		# This executes synchronously inside the production _start signal emit.
		arrangement.call("reset_for_new_game", "sync_started_reset")
		ctx["snapshot_after_reset"] = _snapshot(arrangement)
		ctx["new_admission"] = _admit(arrangement, str(ctx["new_id"]))
		ctx["snapshot_after_new_admission"] = _snapshot(arrangement)

func _on_focus_ready(receipt: Dictionary, rect: Rect2, ctx: Dictionary) -> void:
	var id: String = str(receipt.get("presentation_receipt_id", ""))
	(ctx["focus_ready_ids"] as Array).append(id)
	_expect(rect.has_area() and rect.position.is_finite() and rect.size.is_finite(),
		str(ctx["mode"]) + " real focus ready rect " + id)

func _on_finished(id: String, evidence: Dictionary, arrangement: Control, ctx: Dictionary) -> void:
	(ctx["finish_ids"] as Array).append(id)
	(ctx["finish_edges"] as Array).append({
		"id": id, "at_usec": Time.get_ticks_usec(), "evidence": evidence.duplicate(true),
	})
	_check_evidence(evidence, str(ctx["mode"]) + " finish " + id)
	if str(evidence.get("terminal_status", "")).begins_with("CANCELLED_"):
		return
	_check_real_elapsed(id, ctx)
	var session: int = int(evidence.get("parallel_session", -1))
	var lease: int = int(evidence.get("parallel_lease", -1))
	if str(ctx["mode"]) == "finished_reset" and id == ctx["old_id"] and not bool(ctx["reset_triggered"]):
		ctx["reset_triggered"] = true
		# This executes before the production _flush_frontier continuation returns.
		arrangement.call("reset_for_new_game", "sync_finished_reset")
		ctx["snapshot_after_reset"] = _snapshot(arrangement)
		ctx["stale_finish_ack_result"] = bool(arrangement.call("acknowledge_parallel_public_resolution", id, session, lease))
		ctx["new_admission"] = _admit(arrangement, str(ctx["new_id"]))
		ctx["snapshot_after_new_admission"] = _snapshot(arrangement)
	elif str(ctx["mode"]) == "rejected_ack":
		var results: Array[Dictionary] = []
		results.append({"kind": "wrong_id", "accepted": bool(arrangement.call("acknowledge_parallel_public_resolution", id + ".wrong", session, lease))})
		results.append({"kind": "wrong_session", "accepted": bool(arrangement.call("acknowledge_parallel_public_resolution", id, session + 1, lease))})
		results.append({"kind": "wrong_lease", "accepted": bool(arrangement.call("acknowledge_parallel_public_resolution", id, session, lease + 1000))})
		var next_start: Dictionary = (ctx["start_by_id"] as Dictionary).get(ctx["pending_id"], {}) as Dictionary
		var next_evidence: Dictionary = next_start.get("evidence", {}) as Dictionary
		results.append({"kind": "non_frontier", "accepted": bool(arrangement.call("acknowledge_parallel_public_resolution", str(ctx["pending_id"]), int(next_evidence.get("parallel_session", -1)), int(next_evidence.get("parallel_lease", -1))))})
		ctx["rejected_ack_results"] = results
		for result in results:
			_expect(not bool(result["accepted"]), "rejected_ack rejects " + str(result["kind"]))
	else:
		# This fixture validates the public handshake only AFTER a real completion signal.
		# It does not claim a Screen/Director authority receipt or emit any finish signal.
		var ack: bool = bool(arrangement.call("acknowledge_parallel_public_resolution", id, session, lease))
		(ctx["ack_results"] as Array).append({"id": id, "accepted": ack, "session": session, "lease": lease})
		_expect(ack, str(ctx["mode"]) + " exact real completion ACK " + id)

func _verify_reset_case(arrangement: Control, ctx: Dictionary) -> void:
	var mode: String = str(ctx["mode"])
	var state: Dictionary = _snapshot(arrangement)
	_expect(bool(ctx["reset_triggered"]), mode + " reset callback actually ran")
	_expect(bool((ctx.get("new_admission", {}) as Dictionary).get("queued", false)), mode + " new head admitted inside signal observer")
	_expect(ctx["start_ids"] == [ctx["old_id"], ctx["new_id"]], mode + " old pump cannot pop/drop new-session head")
	_expect(ctx["finish_ids"] == [ctx["old_id"], ctx["new_id"]], mode + " exactly one finish per started old/new receipt")
	_expect(not (ctx["start_ids"] as Array).has(ctx["pending_id"]) and not (ctx["finish_ids"] as Array).has(ctx["pending_id"]), mode + " old pending work gets no fabricated start/finish")
	_expect(int(state.get("prestart_failure_count", -1)) == 0 and int(state.get("waiting_count", -1)) == 0, mode + " new session has no lost/failed head")
	_expect(state.get("start_ids", []) == [ctx["new_id"]] and state.get("ack_ids", []) == [ctx["new_id"]], mode + " fresh session only records exact replacement")
	var old_finish: Dictionary = ((ctx["finish_edges"] as Array)[0] as Dictionary).get("evidence", {}) as Dictionary
	if mode == "started_reset":
		_expect(str(old_finish.get("terminal_status", "")) == "CANCELLED_SYNC_STARTED_RESET", mode + " started old receipt cancelled exactly once")
		_expect(not (ctx["focus_ready_ids"] as Array).has(ctx["old_id"]), mode + " killed old Tween never resumes focus_ready")
	else:
		_expect(not old_finish.has("terminal_status") and int(old_finish.get("terminal_stage_count", -1)) == 1, mode + " already real-finished receipt receives no duplicate cancellation")
		_expect(not bool(ctx.get("stale_finish_ack_result", true)), mode + " old-session ACK rejected after reset")
	_expect((ctx["focus_ready_ids"] as Array).has(ctx["new_id"]), mode + " replacement completed real focus Tween")
	var initial: Dictionary = ctx["initial_snapshot"] as Dictionary
	var reset_state: Dictionary = ctx.get("snapshot_after_reset", {}) as Dictionary
	_expect(int(reset_state.get("session", -1)) == int(initial.get("session", -1)) + 1, mode + " exactly one session invalidation")
	var old_start: Dictionary = (ctx["start_by_id"] as Dictionary)[ctx["old_id"]] as Dictionary
	var new_start: Dictionary = (ctx["start_by_id"] as Dictionary)[ctx["new_id"]] as Dictionary
	var old_evidence: Dictionary = old_start["evidence"] as Dictionary
	var new_evidence: Dictionary = new_start["evidence"] as Dictionary
	_expect(int(new_evidence["parallel_session"]) > int(old_evidence["parallel_session"])
		and int(new_evidence["parallel_lease"]) > int(old_evidence["parallel_lease"]), mode + " session reset does not reuse receipt lease")

func _verify_rejected_ack(arrangement: Control, ctx: Dictionary) -> void:
	var before: Dictionary = _snapshot(arrangement)
	ctx["rejected_ack_boundary_snapshot"] = before
	var old_start: Dictionary = (ctx["start_by_id"] as Dictionary)[ctx["old_id"]] as Dictionary
	var old_evidence: Dictionary = old_start["evidence"] as Dictionary
	var next_start: Dictionary = (ctx["start_by_id"] as Dictionary)[ctx["pending_id"]] as Dictionary
	var next_evidence: Dictionary = next_start["evidence"] as Dictionary
	var completed_results: Array[Dictionary] = [
		{"kind": "done_wrong_id", "accepted": bool(arrangement.call("acknowledge_parallel_public_resolution", str(ctx["old_id"]) + ".wrong", int(old_evidence["parallel_session"]), int(old_evidence["parallel_lease"])))},
		{"kind": "done_wrong_session", "accepted": bool(arrangement.call("acknowledge_parallel_public_resolution", str(ctx["old_id"]), int(old_evidence["parallel_session"]) + 1, int(old_evidence["parallel_lease"])))},
		{"kind": "done_wrong_lease", "accepted": bool(arrangement.call("acknowledge_parallel_public_resolution", str(ctx["old_id"]), int(old_evidence["parallel_session"]), int(old_evidence["parallel_lease"]) + 1000))},
		{"kind": "done_non_frontier", "accepted": bool(arrangement.call("acknowledge_parallel_public_resolution", str(ctx["pending_id"]), int(next_evidence["parallel_session"]), int(next_evidence["parallel_lease"])))},
	]
	ctx["completed_rejected_ack_results"] = completed_results
	for result in completed_results:
		_expect(not bool(result["accepted"]), "rejected_ack both done rejects " + str(result["kind"]))
	var after_rejections: Dictionary = _snapshot(arrangement)
	_expect(after_rejections == before and var_to_bytes(after_rejections) == var_to_bytes(before), "rejected_ack all completed invalid handshakes leave exact state unchanged")
	_expect(ctx["start_ids"] == [ctx["old_id"], ctx["pending_id"]], "rejected_ack both jobs really started FIFO")
	_expect(ctx["finish_ids"] == [ctx["old_id"]], "rejected_ack later done receipt cannot emit past unacknowledged frontier")
	_expect(before.get("ack_ids", []) == [] and int(before.get("active_count", -1)) == 2
		and int(before.get("completed_waiting_count", -1)) == 2 and int(before.get("terminal_count", -1)) == 2
		and str(before.get("front_receipt_id", "")) == ctx["old_id"] and bool(before.get("window_active", false)),
		"rejected_ack retains both completed records and original frontier/window")
	# Real process frames only; production Tween/timers use the original clock.
	var hold_deadline: int = mini(_deadline_msec, Time.get_ticks_msec() + 160)
	while Time.get_ticks_msec() < hold_deadline:
		await process_frame
	var after: Dictionary = _snapshot(arrangement)
	ctx["rejected_ack_hold_snapshot"] = after
	_expect(after == before and var_to_bytes(after) == var_to_bytes(before), "rejected_ack remains held without implicit retire/finish")
	_expect(ctx["finish_ids"] == [ctx["old_id"]], "rejected_ack no repeated frontier finish during hold")
	_expect((ctx["focus_ready_ids"] as Array).size() == 2
		and (ctx["focus_ready_ids"] as Array).has(ctx["old_id"])
		and (ctx["focus_ready_ids"] as Array).has(ctx["pending_id"]), "rejected_ack both production focus Tweens completed")

func _snapshot(arrangement: Control) -> Dictionary:
	return (arrangement.call("parallel_public_lanes_snapshot") as Dictionary).duplicate(true)

func _check_real_elapsed(id: String, ctx: Dictionary) -> void:
	var start: Dictionary = (ctx["start_by_id"] as Dictionary).get(id, {}) as Dictionary
	var elapsed_usec: int = Time.get_ticks_usec() - int(start.get("at_usec", Time.get_ticks_usec()))
	(ctx["finish_edges"] as Array)[-1]["real_elapsed_usec"] = elapsed_usec
	# Lower bound tolerates one callback sampling/frame boundary; no production timing changed.
	_expect(not start.is_empty() and elapsed_usec >= 880000, str(ctx["mode"]) + " real 920ms sequence not prematurely finished " + id)

func _check_evidence(evidence: Dictionary, label: String) -> void:
	_expect(bool(evidence.get("presentation_only", false)) and int(evidence.get("gameplay_mutation_count", -1)) == 0
		and int(evidence.get("rng_draw_delta", -1)) == 0 and int(evidence.get("authority_sequence_delta", -1)) == 0,
		label + " original presentation-only evidence")

func _expect(condition: bool, label: String) -> void:
	_checks.append({"passed": condition, "label": label})
	if not condition:
		_failures.append(label)

func _finish() -> void:
	var elapsed: int = Time.get_ticks_msec() - _started_msec
	var status: String = "PASS" if _failures.is_empty() else "FAIL"
	var report: Dictionary = {
		"schema": "V076ParallelPublicLanesLifecycleRegressionsV1", "status": status,
		"checks": _checks, "failures": _failures, "cases": _cases, "elapsed_msec": elapsed,
		"source_bindings": SOURCE_BINDINGS,
		"scope": {"actual_Arrangement_and_production_module": true, "real_Tween_and_original_timers": true,
			"public_reset_and_ACK_APIs_only": true, "manual_finish_emits": false, "clock_advance": false,
			"Screen_Director_authority_ACK_integration": false, "Map_resource_guard": "fixture_always_clear",
			"Main": false, "Flow": false, "Owner": false, "Kernel": false, "authority": false,
			"natural_performance": false, "production_green": false},
	}
	if _report_path.begins_with("E:/") and _report_path.ends_with(".json"):
		DirAccess.make_dir_recursive_absolute(_report_path.get_base_dir())
		var file: FileAccess = FileAccess.open(_report_path, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t"))
			file.close()
		else:
			_failures.append("report write failed")
			status = "FAIL"
	print("%s|status=%s|checks=%d|failures=%d|elapsed_msec=%d" % [MARKER, status, _checks.size(), _failures.size(), elapsed])
	for failure in _failures:
		printerr("FAIL: " + failure)
	quit(0 if _failures.is_empty() else 1)
