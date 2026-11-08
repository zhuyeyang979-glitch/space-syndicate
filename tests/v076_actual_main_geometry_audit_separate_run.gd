extends SceneTree

# Real Main component comparison. The coordinator runs this same driver once
# with the instrumented reference and once with the candidate at the ORIGINAL
# production Screen path. No Screen clone or fake authority DTO is created.
const MAIN := preload("res://scenes/main.tscn")
const SCREEN_PATH := "res://scripts/ui/v075/v075_sample_game_screen.gd"
const SAMPLES_PER_VIEWPORT := 10
const MIN_SETTLE_FRAMES := 4
const MAX_EXTRA_SETTLE_FRAMES := 6
const SOURCE_PATHS := [
	"res://scenes/main.tscn",
	SCREEN_PATH,
	"res://scripts/ui/v074/v074_sample_game_screen.gd",
	"res://scripts/ui/v075/v075_public_action_arrangement.gd",
	"res://scripts/ui/v075/v075_combat_player_surface.gd",
	"res://scripts/ui/v075/v075_responsive_acceptance_audit.gd",
	"res://scripts/ui/planet_board.gd",
	"res://scripts/ui/planet_map_view.gd",
	"res://scripts/v075_runtime/v075_application_flow.gd",
	"res://scripts/v075_runtime/v075_runtime_owner.gd",
	"res://scripts/v076/simulation/v076_deterministic_kernel.gd",
]
const COUNTER_KEYS := [
	"geometry_audit_count",
	"geometry_audit_total_usec",
	"geometry_audit_dirty_count",
	"geometry_audit_query_on_demand_count",
]

var _application: Node
var _flow: Node
var _owner: Node
var _kernel: Node
var _screen: Control
var _snapshots: Array[Dictionary] = []
var _dto_hashes: Array[String] = []
var _dto_rows: Array[Dictionary] = []
var _checks := 0
var _failures: Array[String] = []
var _measurements: Array[Dictionary] = []
var _explicit_reads: Array[Dictionary] = []
var _source_before: Dictionary = {}
var _source_after: Dictionary = {}
var _started_usec := 0
var _subject := ""
var _expected_screen_sha := ""
var _report_path := ""
var _authority_before := ""
var _authority_after := ""
var _initial_guard_exact_script := false

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_started_usec = Time.get_ticks_usec()
	_subject = OS.get_environment("V076_GEOMETRY_SUBJECT")
	_expected_screen_sha = OS.get_environment("V076_GEOMETRY_EXPECTED_SCREEN_SHA256").to_upper()
	_report_path = OS.get_environment("V076_GEOMETRY_REPORT_PATH").replace("\\", "/")
	_expect(_subject in ["reference", "candidate"], "explicit reference/candidate run subject")
	_expect(_expected_screen_sha.length() == 64, "run requires exact Screen source binding")
	_expect(_report_path.begins_with("E:/SpaceSyndicateData/development/20261002/ui-diagnostic-scope/") and _report_path.ends_with(".json"), "fresh output stays in authorized E scope")
	_source_before = _source_bindings()
	_expect(str(_source_before.get(SCREEN_PATH, "")) == _expected_screen_sha, "current ORIGINAL production Screen has expected SHA256")
	if not _failures.is_empty():
		await _finish()
		return
	root.size = Vector2i(1600, 960)
	root.content_scale_size = root.size
	_application = MAIN.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(4)
	_flow = _application.get_node_or_null("V075RuntimeComposition")
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	_owner = _flow.get_node_or_null("V075RuntimeOwner") if _flow != null else null
	_kernel = _flow.get_node_or_null("V076DeterministicKernel") if _flow != null else null
	_expect(_flow != null and _screen != null and _owner != null and _kernel != null, "actual original Main composition/Screen/Owner/Kernel")
	if _flow == null or _screen == null or _owner == null or _kernel == null:
		await _finish()
		return
	_initial_guard_exact_script = _screen.get_script() == load(SCREEN_PATH)
	_expect(_initial_guard_exact_script, "exact-script guard uses real production Screen, no cloned script")
	# Pause only this test's automatic clock pump. Legal inputs and complete
	# Kernel ticks below still execute the same owners, rules and receipts.
	_flow.set_process(false)
	var receipt: Dictionary = _flow.call("submit_intent", _flow.call("issue_intent", "new_game.start", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD",
		"land_ocean_profile": "BALANCED",
	})) as Dictionary
	_expect(bool(receipt.get("accepted", false)), "official 8p16 seeded new_game.start accepted")
	if not bool(receipt.get("accepted", false)):
		await _finish()
		return
	_flow.set_process(false)
	var menu: Node = _application.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
	if menu != null and menu.has_method("close_to_table"):
		menu.call("close_to_table")
	await _frames(3)
	_capture("genesis")
	var lock_receipt: Dictionary = _flow.call("submit_intent", _flow.call("issue_intent", "submission.lock", {})) as Dictionary
	_expect(bool(lock_receipt.get("accepted", false)), "ordinary empty submission.lock accepted")
	if bool(lock_receipt.get("accepted", false)):
		for tick: int in range(2):
			var result: Dictionary = _kernel.call("advance_ticks", 1) as Dictionary
			_expect(bool(result.get("accepted", false)), "official complete Kernel tick " + str(tick))
			await _frames(2)
			_capture("post_lock." + str(tick))
	_expect(_snapshots.size() == 3, "three real ordered Flow DTOs")
	var nonempty := 0
	for dto: Dictionary in _snapshots:
		if not ((dto.get("v076_public_action_arrangement", {}) as Dictionary).get("entries", []) as Array).is_empty():
			nonempty += 1
	_expect(nonempty > 0, "actual public arrangement contains naturally produced entries")
	_authority_before = _digest(_owner.call("presentation_authority_guard_snapshot"))
	for viewport: Vector2i in [Vector2i(1600, 960), Vector2i(1280, 800)]:
		root.size = viewport
		root.content_scale_size = viewport
		await _frames(MIN_SETTLE_FRAMES)
		# Warm the same real DTO chain. No authority field or UI cache is rewritten.
		for dto: Dictionary in _snapshots:
			_screen.call("apply_snapshot", dto.duplicate(true))
		await _settle()
		for sample: int in range(SAMPLES_PER_VIEWPORT):
			await _measure(viewport, sample)
		# All recursive/expanded diagnostics stay OUTSIDE measurement windows.
		var before_read: Dictionary = _perf()
		var responsive: Dictionary = _screen.call("v075_responsive_geometry_audit") as Dictionary
		var after_responsive: Dictionary = _perf()
		var debug: Dictionary = _screen.call("combat_debug_snapshot") as Dictionary
		var after_debug: Dictionary = _perf()
		_expect(str(responsive.get("schema", "")) == "V075CombatLayoutGeometryV3", "explicit current responsive audit schema")
		_expect(str(debug.get("schema", "")) == "V075SampleGameScreenCombatDebugV1", "explicit current combat debug schema")
		_expect(int(after_responsive.get("geometry_audit_count", 0)) - int(before_read.get("geometry_audit_count", 0)) == 1, "responsive query performs one complete actual audit")
		_expect(int(after_debug.get("geometry_audit_query_on_demand_count", 0)) - int(after_responsive.get("geometry_audit_query_on_demand_count", 0)) == 1, "combat debug explicit query counter")
		if _subject == "candidate":
			_expect(int(after_debug.get("geometry_audit_count", 0)) - int(after_responsive.get("geometry_audit_count", 0)) == 1, "candidate combat debug materializes one current audit")
		_explicit_reads.append({
			"viewport": viewport,
			"responsive_geometry_sha256": _digest(responsive),
			"combat_debug_geometry_sha256": _digest(debug.get("combat_layout", {})),
			"after_responsive_delta": _counter_delta(before_read, after_responsive),
			"after_debug_delta": _counter_delta(after_responsive, after_debug),
		})
	_authority_after = _digest(_owner.call("presentation_authority_guard_snapshot"))
	_expect(_authority_after == _authority_before, "all repeated UI projections and explicit reads preserve complete authority guard")
	for ordinal: int in range(_snapshots.size()):
		_expect(_digest(_snapshots[ordinal]) == _dto_hashes[ordinal], "original captured DTO remains byte identical " + str(ordinal))
	_source_after = _source_bindings()
	_expect(_source_before == _source_after, "all source bindings unchanged within separate run")
	await _finish()

func _capture(stage: String) -> void:
	var dto: Dictionary = _flow.call("local_snapshot") as Dictionary
	_expect(not dto.is_empty() and str(dto.get("ruleset_id", "")) == "v0.7.5", "typed original Flow DTO " + stage)
	var detached: Dictionary = dto.duplicate(true)
	_snapshots.append(detached)
	_dto_hashes.append(_digest(detached))
	_dto_rows.append({
		"stage": stage, "sha256": _digest(detached),
		"match_id": str(detached.get("match_id", "")),
		"phase": str(detached.get("phase", "")),
		"batch_number": int(detached.get("batch_number", 0)),
		"entries": ((detached.get("v076_public_action_arrangement", {}) as Dictionary).get("entries", []) as Array).size(),
	})

func _measure(viewport: Vector2i, sample: int) -> void:
	var counters_before: Dictionary = _perf()
	var frame_begin := Engine.get_frames_drawn()
	var process_begin := Engine.get_process_frames()
	var wall_started := Time.get_ticks_usec()
	var apply_usec := 0
	for dto: Dictionary in _snapshots:
		var detached: Dictionary = dto.duplicate(true)
		var apply_started := Time.get_ticks_usec()
		_screen.call("apply_snapshot", detached)
		apply_usec += Time.get_ticks_usec() - apply_started
	var settle_frames: int = await _settle()
	var complete_wall_usec := Time.get_ticks_usec() - wall_started
	var counters_after: Dictionary = _perf()
	_measurements.append({
		"viewport": viewport, "sample": sample, "dto_count": _snapshots.size(),
		"sync_apply_total_usec": apply_usec,
		"complete_ui_wall_usec": complete_wall_usec,
		"settle_process_frames_awaited": settle_frames,
		"engine_process_frames_delta": Engine.get_process_frames() - process_begin,
		"engine_frames_drawn_delta": Engine.get_frames_drawn() - frame_begin,
		"geometry_counters_delta": _counter_delta(counters_before, counters_after),
	})
	_expect(not _layout_pending(), "real layout settle completed for sample %dx%d.%d" % [viewport.x, viewport.y, sample])

func _settle() -> int:
	var frames := 0
	for tick: int in range(MIN_SETTLE_FRAMES):
		await process_frame
		frames += 1
	for tick: int in range(MAX_EXTRA_SETTLE_FRAMES):
		if not _layout_pending():
			break
		await process_frame
		frames += 1
	return frames

func _layout_pending() -> bool:
	return bool(_screen.get("_combat_host_layout_settle_scheduled")) or bool(_screen.get("_combat_layout_remeasure_scheduled")) or bool(_screen.get("_hand_layout_refresh_pending"))

func _perf() -> Dictionary:
	return (_screen.call("combat_ui_performance_snapshot") as Dictionary).duplicate(true)

func _counter_delta(before: Dictionary, after: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key: String in COUNTER_KEYS:
		result[key] = int(after.get(key, 0)) - int(before.get(key, 0))
	return result

func _source_bindings() -> Dictionary:
	var result: Dictionary = {}
	for path: String in SOURCE_PATHS:
		result[path] = FileAccess.get_sha256(path).to_upper()
	return result

func _digest(value: Variant) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(var_to_bytes(value))
	return context.finish().hex_encode()

func _frames(count: int) -> void:
	for tick: int in range(count):
		await process_frame

func _expect(ok: bool, reason: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(reason)

func _finish() -> void:
	var elapsed := Time.get_ticks_usec() - _started_usec
	var report: Dictionary = {
		"schema": "V076ActualMainGeometryAuditSeparateRunV1",
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"subject": _subject, "expected_screen_sha256": _expected_screen_sha,
		"passed": _checks - _failures.size(), "total": _checks, "failures": _failures,
		"main_scene": "res://scenes/main.tscn",
		"exact_original_screen_script": _initial_guard_exact_script,
		"elapsed_total_usec": elapsed,
		"source_bindings_before": _source_before, "source_bindings_after": _source_after,
		"actual_dto_rows": _dto_rows, "measurements": _measurements,
		"explicit_reads_outside_measurement": _explicit_reads,
		"authority_guard_before_sha256": _authority_before,
		"authority_guard_after_sha256": _authority_after,
		"samples_per_viewport": SAMPLES_PER_VIEWPORT,
		"continuous_three_dto_groups": _measurements.size(),
		"pixel_readback_count": 0, "injected_gameplay_facts": 0,
		"screen_script_clone_count": 0, "direct_world_state_write_count": 0,
		"natural_gameplay": false, "fluidity_proven": false,
		"timing_scope": "One original production Main; legal genesis and complete ticks supply DTOs. Component UI replay wall includes synchronous projection, deferred audit, layout settle and fixed process-frame waits. Explicit diagnostics/source/authority hashes are outside samples. Separate-run comparison must retain all other source bindings and actual DTO hashes.",
	}
	if not _report_path.is_empty() and _report_path.begins_with("E:/SpaceSyndicateData/development/20261002/ui-diagnostic-scope/"):
		var output: FileAccess = FileAccess.open(_report_path, FileAccess.WRITE)
		if output != null:
			output.store_string(JSON.stringify(report, "\t"))
			output.close()
		else:
			push_error("E report open failed")
	print("V076_GEOMETRY_ACTUAL_MAIN_DONE|subject=%s|status=%s|passed=%d|total=%d|groups=%d|wall_msec=%.3f" % [
		_subject, report["status"], report["passed"], _checks,
		_measurements.size(), float(elapsed) / 1000.0,
	])
	if is_instance_valid(_application):
		current_scene = null
		_application.queue_free()
		await _frames(3)
	quit(0 if _failures.is_empty() else 1)