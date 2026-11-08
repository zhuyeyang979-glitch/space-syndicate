extends SceneTree

# Observe production stage clock without changing production Tween/timer semantics.
# Raw nominal 920ms and previous-v1 880ms wall gates stay reported separately.
const ArrangementScene := preload("res://scenes/ui/v075/V075PublicActionArrangement.tscn")
const StageFixture := preload("res://tests/fixtures/v076_parallel_lifecycle_stage_clock_fixture_v2.gd")
const REPORT_ENV := "V076_PARALLEL_LIFECYCLE_TIMING_REPORT_PATH"
const MARKER := "V076_PARALLEL_LIFECYCLE_TIMING_DIAGNOSTIC_V2"
const MAX_RUNTIME_MSEC := 4000
const SOURCE_BINDINGS := {
	"res://scripts/ui/v075/v075_public_action_arrangement.gd": "E72B98D9D6C9DF9DC0A02A94EC1554FD7068333C936061E8F7634F3A53C15E75",
	"res://scripts/presentation/v076_parallel_public_resolution_lanes.gd": "9EA4E29A1163A29DA6CFD4030A5E884F44615B8305AA1190F2A56F327619DB80",
	"res://scenes/ui/v076/V076ParallelPublicResolutionLanes.tscn": "E28A5E130A79EA7CC93F70D247E0A44389EFB5F2BB0D6D7ACD8E359943D171BA",
	"res://scenes/ui/v075/V075PublicActionArrangement.tscn": "CF3CDA326EE2533BA248E9C51F03B83877035FE26B8CC318856DCD25AC2A3FBA",
	"res://tests/fixtures/v076_parallel_lifecycle_stage_clock_fixture_v2.gd": "91B9ACC1B022FFF84926261F5D3540A8B7AA3595D1CE772E65A2882FCCAAAD3A",
}
class FrameWitness:
	extends Node
	var rows: Array[Dictionary] = []
	var overflow: bool = false
	func _process(delta: float) -> void:
		if rows.size() < 2048:
			rows.append({"frame": Engine.get_process_frames(), "wall_usec": Time.get_ticks_usec(), "delta_sec": delta})
		else:
			overflow = true

var _checks: Array[Dictionary] = []
var _failures: Array[String] = []
var _started_msec: int = 0
var _deadline_msec: int = 0
var _report_path: String = ""
var _observed: Dictionary = {"started": {}, "focus_ready": {}, "finished": {}}
var _timing: Dictionary = {}
var _stage_rows: Array[Dictionary] = []
var _frame_rows: Array[Dictionary] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + MAX_RUNTIME_MSEC
	_report_path = OS.get_environment(REPORT_ENV).replace("\\", "/")
	_expect(_report_path.begins_with("E:/") and _report_path.ends_with(".json"), "explicit E JSON report")
	_expect(OS.get_environment("V076_PARALLEL_PUBLIC_LANES_EXPERIMENT") != "1", "explicit public enable only")
	for path_variant in SOURCE_BINDINGS:
		var path: String = str(path_variant)
		_expect(FileAccess.get_sha256(path).to_upper() == SOURCE_BINDINGS[path], "exact frozen source " + path)
	if not _failures.is_empty():
		_finish()
		return
	root.content_scale_size = Vector2i(1600, 960)
	root.size = Vector2i(1600, 960)
	var frames: FrameWitness = FrameWitness.new()
	root.add_child(frames)
	var arrangement: Control = ArrangementScene.instantiate() as Control
	_expect(arrangement != null, "actual authored Arrangement instance")
	if arrangement == null:
		frames.queue_free()
		await process_frame
		_finish()
		return
	# Instrumentation inheritance only, before _ready; original host body is super-called.
	arrangement.set_script(StageFixture)
	root.add_child(arrangement)
	arrangement.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	arrangement.call("configure_parallel_public_resource_guard", Callable(self, "_resources_clear"))
	var enable_result: Dictionary = arrangement.call("set_parallel_public_lanes_enabled", true) as Dictionary
	_expect(bool(enable_result.get("accepted", false)), "actual production module enabled")
	arrangement.connect("resolution_presentation_started", Callable(self, "_on_started").bind(arrangement))
	arrangement.connect("resolution_focus_ready", Callable(self, "_on_focus_ready").bind(arrangement))
	arrangement.connect("resolution_presentation_finished", Callable(self, "_on_finished").bind(arrangement))
	arrangement.call("test_begin_clock_trace")
	var receipt: Dictionary = {
		"accepted": true, "receipt_id": "lifecycle.timing.v2", "combat_receipt_id": "lifecycle.timing.v2",
		"anonymous_action_id": "anonymous.lifecycle.timing.v2", "action_domain": "facility",
		"facility_type": "factory", "industry_id": "life", "facility_action_mode": "BUILD",
		"target_region_id": "", "target_slot_id": "lifecycle.timing.slot",
		"outcome_id": "facility_action_resolved", "reason_code": "facility_action_resolved",
		"card_definition_id": "facility.factory.life.rank_1",
	}
	var receipt_bytes: PackedByteArray = var_to_bytes(receipt)
	var admission: Dictionary = arrangement.call("consume_public_resolution_receipt", receipt) as Dictionary
	_expect(bool(admission.get("accepted", false)) and bool(admission.get("queued", false)), "one real receipt admitted")
	while Time.get_ticks_msec() < _deadline_msec and (_observed["finished"] as Dictionary).is_empty():
		await process_frame
	_expect(not (_observed["finished"] as Dictionary).is_empty(), "real production finish signal observed")
	var observed_stages: Array = arrangement.call("test_clock_edges") as Array
	_stage_rows.assign(observed_stages)
	_frame_rows = frames.rows.duplicate(true)
	_expect(not frames.overflow, "bounded process-clock witness covers full sequence")
	_expect(var_to_bytes(receipt) == receipt_bytes, "typed input receipt unchanged")
	if not (_observed["finished"] as Dictionary).is_empty():
		_build_timing()
		var finished: Dictionary = _observed["finished"] as Dictionary
		var evidence: Dictionary = finished["evidence"] as Dictionary
		_expect(bool(arrangement.call("acknowledge_parallel_public_resolution", "lifecycle.timing.v2", int(evidence["parallel_session"]), int(evidence["parallel_lease"]))), "valid public ACK only after real production finish")
	arrangement.call("reset_for_new_game", "timing_fixture_cleanup")
	arrangement.queue_free()
	frames.queue_free()
	await process_frame
	await process_frame
	_expect(Time.get_ticks_msec() - _started_msec <= MAX_RUNTIME_MSEC, "bounded four second diagnostic")
	_finish()

func _resources_clear() -> bool:
	return true

func _clock(arrangement: Control) -> Dictionary:
	return {"wall_usec": Time.get_ticks_usec(), "frame": Engine.get_process_frames(), "process_delta_sec": arrangement.get_process_delta_time()}

func _on_started(receipt: Dictionary, evidence: Dictionary, arrangement: Control) -> void:
	_expect(str(receipt.get("presentation_receipt_id", "")) == "lifecycle.timing.v2", "exact started ID")
	var edge: Dictionary = _clock(arrangement)
	edge["evidence"] = evidence.duplicate(true)
	_observed["started"] = edge

func _on_focus_ready(receipt: Dictionary, rect: Rect2, arrangement: Control) -> void:
	_expect(str(receipt.get("presentation_receipt_id", "")) == "lifecycle.timing.v2" and rect.has_area(), "actual focus Tween finished")
	_observed["focus_ready"] = _clock(arrangement)

func _on_finished(id: String, evidence: Dictionary, arrangement: Control) -> void:
	if str(evidence.get("terminal_status", "")).begins_with("CANCELLED_"):
		return
	_expect(id == "lifecycle.timing.v2" and int(evidence.get("terminal_stage_count", -1)) == 1, "one real terminal finish")
	var edge: Dictionary = _clock(arrangement)
	edge["evidence"] = evidence.duplicate(true)
	_observed["finished"] = edge

func _stage(name: String) -> Dictionary:
	for row in _stage_rows:
		if row["id"] == "lifecycle.timing.v2" and row["stage"] == name and int(row["completed"]) == 0:
			return row
	return {}

func _frame(frame: int) -> Dictionary:
	for row in _frame_rows:
		if int(row["frame"]) == frame:
			return row
	return {}

func _segment(name: String, start: Dictionary, end: Dictionary, nominal: float, include_creation_frame: bool) -> Dictionary:
	if start.is_empty() or end.is_empty():
		_expect(false, "clock edge exists " + name)
		return {}
	var first: int = int(start["frame"]) if include_creation_frame else int(start["frame"]) + 1
	var last: int = int(end["frame"])
	var deltas: Array[float] = []
	var engine_sum: float = 0.0
	for frame in range(first, last + 1):
		var row: Dictionary = _frame(frame)
		_expect(not row.is_empty(), "actual frame clock coverage " + name + " " + str(frame))
		if not row.is_empty():
			var delta: float = float(row["delta_sec"])
			deltas.append(delta)
			engine_sum += delta
	var last_delta: float = deltas[-1] if not deltas.is_empty() else 0.0
	var prior_sum: float = engine_sum - last_delta
	# Check the original duration's first frame crossing, not a lowered wall-clock gate.
	var first_crossing: bool = not deltas.is_empty() and engine_sum + 0.000001 >= nominal and prior_sum < nominal + 0.000001
	_expect(first_crossing, "original duration first engine-delta crossing " + name)
	var wall_sec: float = (int(end["wall_usec"]) - int(start["wall_usec"])) / 1000000.0
	var start_frame: Dictionary = _frame(int(start["frame"]))
	var end_frame: Dictionary = _frame(int(end["frame"]))
	var frame_wall_sec: float = 0.0
	var frame_clock_delta_sum: float = engine_sum
	var creation_delta: float = 0.0
	if include_creation_frame and not deltas.is_empty():
		creation_delta = deltas[0]
		frame_clock_delta_sum -= creation_delta
	if not start_frame.is_empty() and not end_frame.is_empty():
		frame_wall_sec = (int(end_frame["wall_usec"]) - int(start_frame["wall_usec"])) / 1000000.0
	return {"name": name, "nominal_ms": nominal * 1000.0, "wall_ms": wall_sec * 1000.0,
		"first_frame": first, "last_frame": last, "frame_count": deltas.size(), "credited_process_deltas_ms": _milliseconds(deltas),
		"credited_delta_sum_ms": engine_sum * 1000.0, "prior_to_last_delta_sum_ms": prior_sum * 1000.0,
		"first_crossing_pass": first_crossing, "creation_frame_credit_ms": creation_delta * 1000.0,
		"original_engine_quantization_interval_ms": [nominal * 1000.0, (nominal + last_delta) * 1000.0],
		"probe_frame_wall_ms": frame_wall_sec * 1000.0,
		"independent_engine_delta_minus_probe_wall_ms": (frame_clock_delta_sum - frame_wall_sec) * 1000.0,
		"callback_phase_offset_difference_ms": (wall_sec - frame_wall_sec) * 1000.0,
		"engine_credit_minus_wall_ms": (engine_sum - wall_sec) * 1000.0}

func _milliseconds(values: Array[float]) -> Array[float]:
	var result: Array[float] = []
	for value in values:
		result.append(value * 1000.0)
	return result

func _build_timing() -> void:
	var stages: Array[String] = []
	for row in _stage_rows:
		if row["id"] == "lifecycle.timing.v2" and int(row["completed"]) == 0:
			stages.append(str(row["stage"]))
	_expect(stages == ["FOCUSED", "RESOLVING", "EFFECT_PRESENTED", "RESOLVED"], "original stage order exactly once")
	var segments: Array[Dictionary] = [
		_segment("focus_Tween", _observed["started"] as Dictionary, _observed["focus_ready"] as Dictionary, 0.240, true),
		_segment("resolving_Timer", _stage("RESOLVING"), _stage("EFFECT_PRESENTED"), 0.210, false),
		_segment("effect_Timer", _stage("EFFECT_PRESENTED"), _stage("RESOLVED"), 0.210, false),
		_segment("settled_Timer", _stage("RESOLVED"), _observed["finished"] as Dictionary, 0.260, false),
	]
	var wall_usec: int = int((_observed["finished"] as Dictionary)["wall_usec"]) - int((_observed["started"] as Dictionary)["wall_usec"])
	var credited_total_ms: float = 0.0
	for row in segments:
		credited_total_ms += float(row.get("credited_delta_sum_ms", 0.0))
	_timing = {"segments": segments, "real_total_wall_ms": wall_usec / 1000.0,
		"original_nominal_total_ms": 920.0, "credited_process_delta_total_ms": credited_total_ms,
		"strict_nominal_920_wall_status": "PASS" if wall_usec >= 920000 else "FAIL",
		"unchanged_v1_880_wall_status": "PASS" if wall_usec >= 880000 else "FAIL",
		"v1_304_failure_retained": {"status": "FAIL", "failed_id": "finished_reset.old", "real_elapsed_usec": 877720, "threshold_usec": 880000},
		"claim": "Engine frame accounting is diagnostic; neither raw wall gate is lowered or erased and no natural timing gate changes."}

func _expect(condition: bool, label: String) -> void:
	_checks.append({"passed": condition, "label": label})
	if not condition:
		_failures.append(label)

func _finish() -> void:
	var wall_status: String = str(_timing.get("strict_nominal_920_wall_status", "NOT_OBSERVED"))
	var status: String = "SOURCE_OR_ACCOUNTING_FAIL" if not _failures.is_empty() else "TIMING_FAIL" if wall_status != "PASS" else "PASS_DIAGNOSTIC_ONLY"
	var report: Dictionary = {"schema": "V076ParallelLifecycleTimingDiagnosticV2", "status": status,
		"source_and_frame_accounting_status": "PASS" if _failures.is_empty() else "FAIL",
		"timing": _timing, "checks": _checks, "failures": _failures,
		"elapsed_msec": Time.get_ticks_msec() - _started_msec, "observed": _observed,
		"actual_stage_clock_edges": _stage_rows, "actual_process_frame_clock_rows": _frame_rows,
		"source_bindings": SOURCE_BINDINGS, "engine_version": Engine.get_version_info(),
		"actual_engine_clock_settings": {"time_scale": Engine.time_scale, "max_fps": Engine.max_fps, "physics_ticks_per_second": Engine.physics_ticks_per_second},
		"scope": {"derived_host_observation_super_called": true, "production_module_unchanged": true,
			"production_timer_and_Tween_nominals_unchanged": true, "manual_finish": false, "clock_advance": false,
			"Main": false, "authority": false, "natural": false, "production_green": false}}
	if _report_path.begins_with("E:/") and _report_path.ends_with(".json"):
		DirAccess.make_dir_recursive_absolute(_report_path.get_base_dir())
		var file: FileAccess = FileAccess.open(_report_path, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t"))
			file.close()
		else:
			_failures.append("report write failed")
			status = "SOURCE_OR_ACCOUNTING_FAIL"
	print("%s|status=%s|checks=%d|failures=%d|wall920=%s|elapsed_msec=%d" % [MARKER, status, _checks.size(), _failures.size(), wall_status, Time.get_ticks_msec() - _started_msec])
	for failure in _failures:
		printerr("FAIL: " + failure)
	quit(0 if status == "PASS_DIAGNOSTIC_ONLY" else 1)
