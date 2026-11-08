extends Node

## UI lifetime witness: no Main, native Store or Kernel is created.
## RecordingFlow is a test double, never authority. The separate off-tree helper
## uses real Flow/Owner classes only with explicitly synthetic component state.
const ScreenScene := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const MenuScene := preload("res://scenes/runtime/MenuLifecycleApplicationFlowController.tscn")
const OverlayScene := preload("res://scenes/ui/MenuOverlay.tscn")
const FlowCases := preload("res://scripts/tools/v076/v076_restore_intent_flow_component_cases.gd")
const ARTIFACT_ROOT := "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/intent-sequence-component-repair-20261017-001/component-artifacts"
const SOURCE_PATHS := [
	"res://scripts/tools/v076/v076_screen_menu_deferred_intent_component_bench.gd",
	"res://scripts/tools/v076/v076_restore_intent_flow_component_cases.gd",
	"res://scenes/bench/V076ScreenMenuDeferredIntentComponentBench.tscn",
	"res://tests/v076_screen_menu_deferred_intent_component_test.gd",
	"res://scripts/ui/v075/v075_sample_game_screen.gd",
	"res://scripts/ui/v074/v074_sample_game_screen.gd",
	"res://scripts/ui/v073/v073_sample_game_screen.gd",
	"res://scripts/ui/v073/v073_playtest_coach_marks.gd",
	"res://scripts/runtime/menu_lifecycle_application_flow_controller.gd",
	"res://scenes/ui/v075/V075SampleGameScreen.tscn",
	"res://scenes/runtime/MenuLifecycleApplicationFlowController.tscn"
]
@export var auto_run := true
signal completed(summary: Dictionary)

class RecordingFlow:
	extends Node
	signal pacing_state_changed(state: Dictionary)
	signal receipt_ready(receipt: Dictionary)
	var sequence := 9
	var phase := "idle"
	var multiplier := 1
	var stage := "startup"
	var issued: Array[Dictionary] = []
	var submitted: Array[Dictionary] = []
	var screen_emitted: Array[Dictionary] = []

	func issue_intent(kind: String, parameters: Dictionary = {}) -> Dictionary:
		var before := sequence
		sequence += 1
		var intent := {"schema": "V075ApplicationIntentV1",
			"intent_id": "fixture.intent.%06d" % sequence, "intent_kind": kind,
			"ruleset_id": "v0.7.5", "parameters": parameters.duplicate(true)}
		issued.append({"order": issued.size() + 1, "sequence_before": before,
			"sequence_after": sequence, "fixture_stage": stage,
			"frame": Engine.get_process_frames(), "wall_usec": Time.get_ticks_usec(),
			"intent": intent.duplicate(true), "callstack": get_stack()})
		return intent

	func submit_intent(intent: Dictionary) -> Dictionary:
		submitted.append({"order": submitted.size() + 1, "fixture_stage": stage,
			"frame": Engine.get_process_frames(), "wall_usec": Time.get_ticks_usec(),
			"intent": intent.duplicate(true), "callstack": get_stack()})
		var kind := str(intent.get("intent_kind", ""))
		var parameters: Dictionary = intent.get("parameters", {}) as Dictionary
		var accepted: bool = kind == "ui.pacing.set" and typeof(parameters.get("multiplier")) == TYPE_INT \
			and parameters["multiplier"] in [0, 1, 2, 4]
		if accepted:
			multiplier = parameters["multiplier"]
			pacing_state_changed.emit(pacing_snapshot())
		var receipt := {"schema": "V075ApplicationReceiptV1",
			"intent_id": intent.get("intent_id", ""), "intent_kind": kind,
			"ruleset_id": "v0.7.5", "accepted": accepted, "fixture_only": true,
			"reason_code": "fixture_pace_recorded" if accepted else "fixture_no_authority",
			"pacing": pacing_snapshot()}
		receipt_ready.emit(receipt.duplicate(true))
		return receipt

	func runtime_phase() -> String:
		return phase

	func local_snapshot() -> Dictionary:
		return {"ruleset_id": "v0.7.5", "phase": phase, "match_started": phase != "idle",
			"batch_number": 1 if phase != "idle" else 0, "submission_seconds_remaining": 30.0,
			"roster": [], "legal_actions": [], "queued_actions": [], "region_solar": [],
			"public_history": [], "special_actions": [], "unified_track": {},
			"personal_dbg": {}, "six_color_assets": {}, "map_player_projection": {},
			"combat_player_projection": {}, "fixture_only": true}

	func pacing_snapshot() -> Dictionary:
		return {"multiplier": multiplier, "effective_multiplier": multiplier,
			"fast_forward_active": false, "fast_forward_available": false,
			"human_decision_required": false, "fixture_only": true}

	func planet_map_view_payload(_card: String, _region: String) -> Dictionary:
		return {} # Deliberately unsupported: this suite does not qualify the map.

	func debug_snapshot() -> Dictionary:
		return {"schema": "RecordingFlowFixtureOnly", "runtime": {},
			"composition_ready": false, "fixture_only": true}

	func on_screen_intent(intent: Dictionary) -> void:
		screen_emitted.append({"frame": Engine.get_process_frames(),
			"wall_usec": Time.get_ticks_usec(), "intent": intent.duplicate(true),
			"callstack": get_stack()})
		submit_intent(intent)

var _running := false
var _finished := false
var _write_failed := false
var _run_root := ""
var _checks: Array[Dictionary] = []
var _failures: Array[String] = []
var _cases: Array[Dictionary] = []
var last_report: Dictionary = {}

func _ready() -> void:
	if auto_run:
		call_deferred("_run")

func _run() -> Dictionary:
	return await run_bench()

func run_bench() -> Dictionary:
	if _running or _finished:
		return {"status": "FAIL", "failures": ["component_driver_may_run_only_once"]}
	_running = true
	var previous_mute := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	if _prepare_artifacts():
		for component: String in ["screen", "menu", "combined"]:
			for transition: bool in [false, true]:
				if _write_failed:
					break
				var row: Dictionary = await _run_ui_case(component, transition)
				_cases.append(row)
		if not _write_failed:
			_cases.append(await _run_explicit_preview_case())
		for initial_multiplier: int in [0, 1, 2, 4]:
			if not _write_failed:
				_cases.append(await _run_manual_menu_case(initial_multiplier))
		if not _write_failed:
			_cases.append(await _run_coach_inactive_zero_case())
		if not _write_failed:
			_cases.append(await _run_coach_active_zero_case())
		if not _write_failed:
			_cases.append(await _run_coach_pause_restore_case())
		if not _write_failed:
			var flow_cases: RefCounted = FlowCases.new()
			var flow_result: Dictionary = await flow_cases.call("run_cases", self)
			_check(flow_result.get("schema") == "V076RestoreIntentFlowComponentCasesV1",
				"real_flow_helper_schema")
			_check(flow_result.get("scope") == "SYNTHETIC_UNPUBLISHED_REAL_FLOW_COMPONENTS_NOT_COLD_RESTORE",
				"real_flow_helper_scope")
			_check(flow_result.get("failures") is Array and (flow_result["failures"] as Array).is_empty(),
				"real_flow_helper_has_no_failed_checks")
			var expected_cases: Array[String] = [
				"C0_REAL_CANDIDATE_FLOW_SYNTHETIC_PAUSED_NO_UI",
				"C5_REAL_CANDIDATE_FLOW_ISSUE_THEN_GUARD_CHARACTERIZATION",
				"C6_REAL_CANDIDATE_FLOW_REAL_OWNER_CREDIT_ONCE"]
			var helper_cases: Array = flow_result.get("cases", []) as Array
			_check(helper_cases.size() == expected_cases.size(), "real_flow_helper_three_cases")
			for index in range(helper_cases.size()):
				var item: Dictionary = helper_cases[index] as Dictionary
				_check(index < expected_cases.size() and item.get("case") == expected_cases[index]
					and typeof(item.get("passed")) == TYPE_BOOL and item["passed"] == true,
					"real_flow_helper_case_%d" % index)
			if flow_result.get("checks") is Array:
				_check(not (flow_result["checks"] as Array).is_empty(), "real_flow_helper_checks_nonempty")
				for item: Variant in flow_result["checks"]:
					if item is Dictionary and typeof((item as Dictionary).get("passed")) == TYPE_BOOL:
						_check((item as Dictionary)["passed"], "flow." + str((item as Dictionary).get("check", "")))
					else:
						_check(false, "real_flow_helper_check_row_invalid")
			else:
				_check(false, "real_flow_helper_checks_missing")
			_write_value("real-flow-component-cases.bin", flow_result)
			last_report["real_flow_components"] = flow_result
	AudioServer.set_bus_mute(0, previous_mute)
	last_report.merge({"schema": "V076ScreenMenuDeferredIntentComponentV1",
		"scope": "UI_LIFETIME_AND_SYNTHETIC_FLOW_COMPONENTS_ONLY",
		"status": "PASS" if _failures.is_empty() and not _write_failed else "FAIL",
		"checks": _checks.size(), "check_rows": _checks.duplicate(true), "failures": _failures.duplicate(),
		"case_count": _cases.size(), "case_count_scope": "UI_CASES_ONLY_REAL_FLOW_CASES_SEPARATE",
		"cases": _cases.duplicate(true), "artifact_root": _run_root,
		"source_files": _source_files(), "Main_instantiated": false,
		"real_Save_or_Load_performed": false, "real_cold_restore_claimed": false,
		"original_Reader_failure_replaced": false, "Kernel_lease_modified": false,
		"FakeFlow_is_authority": false, "production_acceptance_claimed": false,
		"normal_UI_script_replaced": false, "audio_bus_mute_restored": true,
		"regression_controls": {"original_startup_UI_cases_retained": 6,
			"added_explicit_preview_cases": 1, "added_manual_menu_pace_cases": 4,
			"added_actual_Coach_cases": 3, "manual_same_target_intents_may_allocate_sequence": true,
			"Coach_implementation_modified": false, "private_UI_active_state_assigned": false,
			"Coach_preferences_scope": "GUARDED_ISOLATED_TEST_PROFILE_ONLY",
			"frame_fence_visual_or_physical_click_acceptance_claimed": false,
			"native_Reader_actual_issuer_identity_proven": false}}, true)
	if not _write_failed:
		_write_json("report.json", last_report)
	if _write_failed:
		last_report["status"] = "FAIL"
		last_report["artifact_write_failed"] = true
	_finished = true
	_running = false
	print("SCREEN_MENU_DEFERRED_COMPONENT|status=%s|cases=%d" % [last_report["status"], _cases.size()])
	print(JSON.stringify({"schema": last_report["schema"], "status": last_report["status"],
		"case_count": _cases.size(), "failures": _failures, "artifact_root": _run_root}))
	completed.emit(last_report.duplicate(true))
	return last_report.duplicate(true)

func _run_ui_case(component: String, transition: bool) -> Dictionary:
	var label := component + ("_table_before_startup_drain" if transition else "_idle_startup_control")
	var fixture := Control.new()
	fixture.name = "ComponentFixture_" + label
	fixture.size = Vector2(1600, 960)
	var flow := RecordingFlow.new()
	flow.name = "V075RuntimeComposition"
	flow.set_meta("v075_isolated_preview_flow", true)
	fixture.add_child(flow)
	var screen: Control
	if component != "menu":
		screen = ScreenScene.instantiate() as Control
		screen.name = "V075GameScreen"
		fixture.add_child(screen)
	var overlay: Control
	var menu: Node
	if component != "screen":
		if is_instance_valid(screen):
			overlay = screen.get_node("OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay") as Control
		else:
			overlay = OverlayScene.instantiate() as Control
			overlay.name = "MenuModalOverlay"
			fixture.add_child(overlay)
		menu = MenuScene.instantiate()
		menu.name = "MenuLifecycle"
		menu.set("open_root_on_ready", true)
		menu.set("v075_application_flow_path", NodePath("../V075RuntimeComposition"))
		menu.set("menu_overlay_path", NodePath("../V075GameScreen/OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay")
			if is_instance_valid(screen) else NodePath("../MenuModalOverlay"))
		menu.set("game_screen_path", NodePath("../V075GameScreen") if is_instance_valid(screen) else NodePath())
		fixture.add_child(menu)
	# Adding the actual surfaces queues their real startup callbacks. No frame
	# is awaited until after the explicit transition/checkpoint below.
	add_child(fixture)
	if is_instance_valid(screen):
		screen.connect("application_intent_requested", Callable(flow, "on_screen_intent"))
		flow.connect("receipt_ready", Callable(screen, "apply_receipt"))
		screen.call("bind_application_flow", flow,
			{"ruleset_id": "v0.7.5", "viewer_player_id": "player.local", "save_notice": "UI component fixture"},
			{"combat": {"private_skill_intent_kind": "combat.skill.request", "military_intent_kind": "combat.mission.select"}})
	_check(flow.sequence == 9 and flow.issued.is_empty(), label + ".initial_sequence_nine")
	var before: Dictionary = _observation(flow, screen, menu, overlay)
	var close_returned: Variant = null
	if transition:
		flow.stage = "explicit_table_transition"
		flow.phase = "submission"
		if is_instance_valid(screen):
			screen.call("apply_snapshot", flow.local_snapshot())
			var close := screen.get_node_or_null(NodePath("%StartOverlayClose")) as BaseButton
			if _check(is_instance_valid(close), label + ".original_setup_close_exists"):
				close.pressed.emit()
		if is_instance_valid(menu):
			# This is the real base Menu public API, not the identity-guarded
			# native restore close. Its own pacing request is recorded as setup.
			close_returned = menu.call("close_to_table")
			_check(close_returned == true, label + ".public_menu_close_succeeded")
	var checkpoint := flow.issued.size()
	var at_checkpoint: Dictionary = _observation(flow, screen, menu, overlay)
	flow.stage = "normal_frames_after_checkpoint"
	var frames: Array[Dictionary] = []
	for index in range(5):
		await get_tree().process_frame
		frames.append(_observation(flow, screen, menu, overlay))
	var post: Array[Dictionary] = []
	for index in range(checkpoint, flow.issued.size()):
		post.append(flow.issued[index].duplicate(true))
	var kinds: Array[String] = []
	for issue: Dictionary in flow.issued:
		_check(issue.get("callstack") is Array and not (issue["callstack"] as Array).is_empty(),
			label + ".actual_issue_callstack_%d" % int(issue["order"]))
	for issue: Dictionary in post:
		kinds.append(str((issue["intent"] as Dictionary).get("intent_kind", "")))
	var hard_pass := post.is_empty() if transition else _idle_control_matches(component, kinds)
	_check(hard_pass, label + (".no_unsolicited_intent_after_table_transition" if transition else ".startup_positive_control"))
	var audio_stopped := _stop_audio(fixture)
	var row := {"case": label, "passed": hard_pass, "component": component,
		"table_transition": transition, "initial_sequence": 9,
		"checkpoint_sequence": at_checkpoint["flow_sequence"], "final_sequence": flow.sequence,
		"explicit_setup_issue_count": checkpoint, "post_checkpoint_issue_count": post.size(),
		"post_checkpoint_kinds": kinds, "public_close_returned": close_returned,
		"native_candidate_identity_guard_called": false, "private_UI_fields_modified": false,
		"before": before, "at_checkpoint": at_checkpoint, "normal_frames": frames,
		"issued": flow.issued.duplicate(true), "submitted": flow.submitted.duplicate(true),
		"screen_emitted": flow.screen_emitted.duplicate(true),
		"audio_players_stopped_before_cleanup": audio_stopped,
		"scope": "ACTUAL_UI_WITH_RECORD_ONLY_FAKE_FLOW_NOT_NATIVE_RESTORE"}
	_write_value(label + ".bin", row)
	fixture.queue_free()
	await get_tree().process_frame
	_check(not is_instance_valid(fixture), label + ".fixture_destroyed")
	return row

func _idle_control_matches(component: String, kinds: Array[String]) -> bool:
	if component == "screen":
		return kinds == ["map.preview"]
	if component == "menu":
		return kinds == ["ui.pacing.set"]
	return kinds.size() == 2 and kinds.count("map.preview") == 1 and kinds.count("ui.pacing.set") == 1

func _observation(flow: RecordingFlow, screen: Control, menu: Node, overlay: Control) -> Dictionary:
	var coach: Dictionary = {}
	var start_visible := false
	if is_instance_valid(screen):
		var marks: Variant = screen.get("_coach_marks")
		if marks is Node and (marks as Node).has_method("debug_snapshot"):
			coach = (marks as Node).call("debug_snapshot") as Dictionary
		var start := screen.get_node_or_null(NodePath("%StartOverlay")) as Control
		start_visible = is_instance_valid(start) and start.visible
	return {"frame": Engine.get_process_frames(), "wall_usec": Time.get_ticks_usec(),
		"flow_sequence": flow.sequence, "flow_phase": flow.phase, "flow_multiplier": flow.multiplier,
		"flow_fixture_snapshot": flow.local_snapshot(), "issued_count": flow.issued.size(),
		"submitted_count": flow.submitted.size(), "screen_emitted_count": flow.screen_emitted.size(),
		"screen_script": (screen.get_script() as Script).resource_path if is_instance_valid(screen) else "",
		"menu_script": (menu.get_script() as Script).resource_path if is_instance_valid(menu) else "",
		"start_overlay_visible": start_visible,
		"menu_overlay_visible": overlay.visible if is_instance_valid(overlay) else false,
		"menu_debug": menu.call("debug_snapshot") if is_instance_valid(menu) and menu.has_method("debug_snapshot") else {},
		"coach_debug": coach, "acceptance_is_diagnostic_only": true}

func _stop_audio(node: Node) -> int:
	var count := 0
	if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
		if bool(node.get("playing")):
			count += 1
		node.call("stop")
	for child: Node in node.get_children():
		count += _stop_audio(child)
	return count

func _check(passed: bool, label: String) -> bool:
	_checks.append({"check": label, "passed": passed})
	if not passed:
		_failures.append(label)
	return passed

func _source_files() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for path: String in SOURCE_PATHS:
		rows.append({"path": path, "sha256": FileAccess.get_sha256(path)})
	return rows

func _prepare_artifacts() -> bool:
	_run_root = ARTIFACT_ROOT.path_join("run-%d-%d-%d" % [OS.get_process_id(),
		Time.get_ticks_msec(), int(Time.get_unix_time_from_system())])
	if not _safe_e(_run_root) or DirAccess.dir_exists_absolute(_run_root) \
		or DirAccess.make_dir_recursive_absolute(_run_root) != OK:
		_write_failed = true
		return _check(false, "unique_E_artifact_directory_required")
	return true

func _safe_e(path: String) -> bool:
	if not path.begins_with(ARTIFACT_ROOT + "/") or path.contains("..") or path.contains("\\"):
		return false
	var cursor := "E:/"
	for part: String in path.substr(3).split("/", false):
		var directory := DirAccess.open(cursor)
		if directory == null or directory.is_link(part):
			return false
		if not directory.dir_exists(part) and not directory.file_exists(part):
			return true
		cursor = cursor.path_join(part)
	return true

func _write_value(name: String, value: Variant) -> bool:
	return _write_bytes(name, var_to_bytes(value))

func _write_json(name: String, value: Dictionary) -> bool:
	return _write_bytes(name, JSON.stringify(value, "\t").to_utf8_buffer())

func _write_bytes(name: String, bytes: PackedByteArray) -> bool:
	if _write_failed:
		return false
	var path := _run_root.path_join(name)
	if not _safe_e(path) or FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
		_write_failed = true
		return _check(false, "artifact_refuses_unsafe_path_or_overwrite_" + name)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_write_failed = true
		return _check(false, "artifact_open_failed_" + name)
	file.store_buffer(bytes)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or FileAccess.get_file_as_bytes(path) != bytes:
		_write_failed = true
		return _check(false, "artifact_complete_byte_readback_failed_" + name)
	return true


# Regression controls below use actual UI methods/signals with the same record-only
# Flow. No Main identity, Save payload, UI private-state assignment or authority
# mutation is involved. Existing Coach reconcile callbacks are queued explicitly
# only to stress callback coalescing; Coach activity comes from Guide/Close.
func _new_screen_regression_fixture(label: String, initial_multiplier: int) -> Dictionary:
	var fixture := Control.new()
	fixture.name = "RegressionFixture_" + label
	fixture.size = Vector2(1600, 960)
	var flow := RecordingFlow.new()
	flow.name = "V075RuntimeComposition"
	flow.multiplier = initial_multiplier
	flow.stage = "regression_startup_setup"
	flow.set_meta("v075_isolated_preview_flow", true)
	fixture.add_child(flow)
	var screen := ScreenScene.instantiate() as Control
	screen.name = "V075GameScreen"
	fixture.add_child(screen)
	add_child(fixture)
	screen.connect("application_intent_requested", Callable(flow, "on_screen_intent"))
	flow.connect("receipt_ready", Callable(screen, "apply_receipt"))
	screen.call("bind_application_flow", flow,
		{"ruleset_id": "v0.7.5", "viewer_player_id": "player.local", "save_notice": "UI component fixture"},
		{"combat": {"private_skill_intent_kind": "combat.skill.request", "military_intent_kind": "combat.mission.select"}})
	return {"fixture": fixture, "flow": flow, "screen": screen,
		"menu": null, "overlay": screen.get_node("OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay")}

func _sample_ui_frames(parts: Dictionary, count: int = 5) -> Array[Dictionary]:
	var flow: RecordingFlow = parts["flow"] as RecordingFlow
	var screen: Control = parts.get("screen") as Control
	var menu: Node = parts.get("menu") as Node
	var overlay: Control = parts.get("overlay") as Control
	var frames: Array[Dictionary] = []
	for index in range(count):
		await get_tree().process_frame
		frames.append(_observation(flow, screen, menu, overlay))
	return frames

func _screen_table_setup(parts: Dictionary, label: String) -> Array[Dictionary]:
	var frames: Array[Dictionary] = await _sample_ui_frames(parts)
	var flow: RecordingFlow = parts["flow"] as RecordingFlow
	var screen: Control = parts["screen"] as Control
	flow.stage = "explicit_table_setup_after_startup"
	flow.phase = "submission" # Synthetic Flow fixture input, never a production write.
	screen.call("apply_snapshot", flow.local_snapshot())
	var close := screen.get_node_or_null(NodePath("%StartOverlayClose")) as BaseButton
	if _check(is_instance_valid(close), label + ".real_setup_close_exists"):
		close.pressed.emit()
	frames.append_array(await _sample_ui_frames(parts))
	return frames

func _issued_since(flow: RecordingFlow, checkpoint: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for index in range(checkpoint, flow.issued.size()):
		rows.append(flow.issued[index].duplicate(true))
	return rows

func _exact_pace_rows(rows: Array[Dictionary], expected: Array[int]) -> bool:
	if rows.size() != expected.size():
		return false
	for index in range(rows.size()):
		var intent: Dictionary = rows[index].get("intent", {}) as Dictionary
		var parameters: Dictionary = intent.get("parameters", {}) as Dictionary
		if intent.get("intent_kind") != "ui.pacing.set" \
			or typeof(parameters.get("multiplier")) != TYPE_INT \
			or parameters["multiplier"] != expected[index]:
			return false
	return true

func _finish_ui_regression(label: String, parts: Dictionary, details: Dictionary,
		failures_before: int) -> Dictionary:
	var fixture: Control = parts["fixture"] as Control
	var flow: RecordingFlow = parts["flow"] as RecordingFlow
	var screen: Control = parts.get("screen") as Control
	var menu: Node = parts.get("menu") as Node
	var overlay: Control = parts.get("overlay") as Control
	var row := {"case": label, "scope": "ACTUAL_UI_RECORD_ONLY_FLOW_REGRESSION_NOT_NATIVE_RESTORE",
		"final_observation": _observation(flow, screen, menu, overlay),
		"issued": flow.issued.duplicate(true), "submitted": flow.submitted.duplicate(true),
		"screen_emitted": flow.screen_emitted.duplicate(true),
		"private_UI_fields_modified": false, "physical_mouse_input_used": false,
		"Main_instantiated": false, "native_Save_or_Load_performed": false,
		"audio_players_stopped_before_cleanup": _stop_audio(fixture)}
	row.merge(details, true)
	fixture.queue_free()
	await get_tree().process_frame
	_check(not is_instance_valid(fixture), label + ".fixture_destroyed")
	row["passed"] = _failures.size() == failures_before
	_write_value(label + ".bin", row)
	return row

func _run_explicit_preview_case() -> Dictionary:
	var label := "C4_explicit_preview_after_table_transition"
	var failures_before := _failures.size()
	var parts := _new_screen_regression_fixture(label, 1)
	var flow: RecordingFlow = parts["flow"] as RecordingFlow
	var screen: Control = parts["screen"] as Control
	var setup_frames: Array[Dictionary] = await _screen_table_setup(parts, label)
	var checkpoint := flow.issued.size()
	var screen_checkpoint := flow.screen_emitted.size()
	var submitted_checkpoint := flow.submitted.size()
	var before := _observation(flow, screen, null, parts["overlay"] as Control)
	flow.stage = "explicit_regenerate_button_after_table"
	var preview := screen.get_node_or_null(NodePath("%RegeneratePreviewButton")) as BaseButton
	if _check(is_instance_valid(preview), label + ".actual_regenerate_button_exists"):
		preview.pressed.emit()
	var frames: Array[Dictionary] = await _sample_ui_frames(parts)
	var post: Array[Dictionary] = _issued_since(flow, checkpoint)
	_check(post.size() == 1 and (post[0]["intent"] as Dictionary).get("intent_kind") == "map.preview",
		label + ".explicit_request_issues_once")
	_check(flow.screen_emitted.size() == screen_checkpoint + 1
		and flow.submitted.size() == submitted_checkpoint + 1,
		label + ".real_screen_signal_delivered_once")
	_check(flow.phase == "submission", label + ".table_phase_retained")
	return await _finish_ui_regression(label, parts,
		{"setup_normal_frames": setup_frames, "before_explicit_button": before,
		"checkpoint_issue_count": checkpoint, "normal_frames": frames,
		"post_checkpoint_issued": post, "actual_button_signal": "RegeneratePreviewButton.pressed",
		"map_authority_success_claimed": false}, failures_before)

func _run_manual_menu_case(initial_multiplier: int) -> Dictionary:
	var label := "C4_manual_menu_pace_%d" % initial_multiplier
	var failures_before := _failures.size()
	var fixture := Control.new()
	fixture.name = "RegressionFixture_" + label
	fixture.size = Vector2(1600, 960)
	var flow := RecordingFlow.new()
	flow.name = "V075RuntimeComposition"
	flow.phase = "submission"
	flow.multiplier = initial_multiplier
	flow.stage = "manual_menu_setup"
	flow.set_meta("v075_isolated_preview_flow", true)
	fixture.add_child(flow)
	var overlay := OverlayScene.instantiate() as Control
	overlay.name = "MenuModalOverlay"
	fixture.add_child(overlay)
	var menu := MenuScene.instantiate()
	menu.name = "MenuLifecycle"
	menu.set("open_root_on_ready", false)
	menu.set("v075_application_flow_path", NodePath("../V075RuntimeComposition"))
	menu.set("menu_overlay_path", NodePath("../MenuModalOverlay"))
	menu.set("game_screen_path", NodePath())
	fixture.add_child(menu)
	add_child(fixture)
	var parts := {"fixture": fixture, "flow": flow, "screen": null, "menu": menu, "overlay": overlay}
	var setup_frames: Array[Dictionary] = await _sample_ui_frames(parts)
	_check(flow.sequence == 9 and flow.issued.is_empty(), label + ".no_auto_open_setup_intent")
	var checkpoint := flow.issued.size()
	flow.stage = "manual_open_pause_menu"
	var opened: Variant = menu.call("open_pause_menu")
	var open_frames: Array[Dictionary] = await _sample_ui_frames(parts)
	_check(opened == true and menu.call("is_menu_visible") == true, label + ".actual_menu_opened")
	_check(_exact_pace_rows(_issued_since(flow, checkpoint), [0]) and flow.multiplier == 0,
		label + ".manual_open_requests_zero_once_even_if_already_zero")
	flow.stage = "manual_close_to_table"
	var closed: Variant = menu.call("close_to_table")
	var close_frames: Array[Dictionary] = await _sample_ui_frames(parts)
	_check(closed == true and menu.call("is_menu_visible") == false, label + ".actual_menu_closed")
	_check(_exact_pace_rows(_issued_since(flow, checkpoint), [0, initial_multiplier])
		and flow.multiplier == initial_multiplier, label + ".manual_close_restores_saved_pace_once")
	var before_repeat := _observation(flow, null, menu, overlay)
	flow.stage = "repeated_public_close_current_behavior"
	var closed_again: Variant = menu.call("close_to_table")
	var repeat_frames: Array[Dictionary] = await _sample_ui_frames(parts)
	_check(closed_again == true, label + ".repeated_public_close_returns_true")
	# Existing manual close is intentionally not a deduplicating API. This is a
	# characterization, not a requirement to suppress a valid player request.
	_check(_exact_pace_rows(_issued_since(flow, checkpoint), [0, initial_multiplier, initial_multiplier])
		and flow.multiplier == initial_multiplier,
		label + ".repeated_close_characterization_preserves_another_manual_request")
	return await _finish_ui_regression(label, parts,
		{"initial_multiplier": initial_multiplier, "setup_normal_frames": setup_frames,
		"manual_open_returned": opened, "manual_close_returned": closed,
		"manual_repeat_close_returned": closed_again, "open_frames": open_frames,
		"close_frames": close_frames, "before_repeat_close": before_repeat,
		"repeat_close_frames": repeat_frames, "checkpoint_issue_count": checkpoint,
		"post_checkpoint_issued": _issued_since(flow, checkpoint),
		"repeat_close_scope": "CURRENT_MANUAL_BEHAVIOR_CHARACTERIZATION_NOT_AUTOMATIC_DEDUP"},
		failures_before)

func _coach_node(screen: Control) -> Node:
	# Read-only discovery of the actual scene child; no private UI state is set.
	var value: Variant = screen.get("_coach_marks")
	return value as Node if value is Node else null

func _coach_debug(screen: Control) -> Dictionary:
	var coach := _coach_node(screen)
	return coach.call("debug_snapshot") as Dictionary if is_instance_valid(coach) else {}

func _queue_existing_coach_reconcile(screen: Control, count: int = 3) -> void:
	# Named production callback stress, not simulated Guide/Close activity.
	for index in range(count):
		screen.call_deferred("_reconcile_coach_pacing_gate")

func _emit_actual_guide(screen: Control, count: int, label: String) -> void:
	var guide := screen.get_node_or_null(NodePath("%GuideButton")) as BaseButton
	if not _check(is_instance_valid(guide), label + ".actual_guide_button_exists"):
		return
	for index in range(count):
		guide.pressed.emit()

func _emit_actual_coach_close(screen: Control, label: String) -> void:
	var coach := _coach_node(screen)
	var close: BaseButton
	if is_instance_valid(coach):
		close = coach.get_node_or_null(NodePath("%CoachClose")) as BaseButton
	if _check(is_instance_valid(close), label + ".actual_coach_close_button_exists"):
		close.pressed.emit()

func _run_coach_inactive_zero_case() -> Dictionary:
	var label := "C3_coach_inactive_already_zero_deferred_controls"
	var failures_before := _failures.size()
	var parts := _new_screen_regression_fixture(label, 0)
	var flow: RecordingFlow = parts["flow"] as RecordingFlow
	var screen: Control = parts["screen"] as Control
	var setup_frames: Array[Dictionary] = await _screen_table_setup(parts, label)
	var initial_coach := _coach_debug(screen)
	_check(initial_coach.get("active") == false and flow.multiplier == 0,
		label + ".actual_initial_inactive_zero")
	var checkpoint := flow.issued.size()
	flow.stage = "inactive_zero_close_and_multiple_existing_callbacks"
	_emit_actual_coach_close(screen, label)
	_queue_existing_coach_reconcile(screen)
	var frames: Array[Dictionary] = await _sample_ui_frames(parts)
	_check(_issued_since(flow, checkpoint).is_empty() and flow.multiplier == 0,
		label + ".inactive_callbacks_do_not_issue")
	_check(_coach_debug(screen).get("active") == false, label + ".actual_coach_remains_inactive")
	return await _finish_ui_regression(label, parts,
		{"setup_normal_frames": setup_frames, "initial_coach_debug": initial_coach,
		"normal_frames": frames, "checkpoint_issue_count": checkpoint,
		"post_checkpoint_issued": _issued_since(flow, checkpoint),
		"actual_UI_signal": "CoachClose.pressed_while_inactive",
		"existing_reconcile_callbacks_explicitly_queued": 3,
		"UI_preferences_may_write_only_within_guarded_isolated_profile": true}, failures_before)

func _run_coach_active_zero_case() -> Dictionary:
	var label := "C3_coach_active_already_zero_deferred_controls"
	var failures_before := _failures.size()
	var parts := _new_screen_regression_fixture(label, 0)
	var flow: RecordingFlow = parts["flow"] as RecordingFlow
	var screen: Control = parts["screen"] as Control
	var setup_frames: Array[Dictionary] = await _screen_table_setup(parts, label)
	var initial_coach := _coach_debug(screen)
	_check(initial_coach.get("active") == false and flow.multiplier == 0,
		label + ".actual_initial_inactive_zero")
	var checkpoint := flow.issued.size()
	flow.stage = "actual_repeated_guide_at_zero"
	_emit_actual_guide(screen, 3, label)
	_queue_existing_coach_reconcile(screen)
	var frames: Array[Dictionary] = await _sample_ui_frames(parts)
	_check(_coach_debug(screen).get("active") == true and flow.multiplier == 0,
		label + ".actual_guide_activated_coach_at_zero")
	_check(_issued_since(flow, checkpoint).is_empty(), label + ".already_zero_multiple_callbacks_issue_nothing")
	return await _finish_ui_regression(label, parts,
		{"setup_normal_frames": setup_frames, "initial_coach_debug": initial_coach,
		"normal_frames": frames, "checkpoint_issue_count": checkpoint,
		"post_checkpoint_issued": _issued_since(flow, checkpoint),
		"actual_guide_button_signals": 3, "existing_reconcile_callbacks_explicitly_queued": 3,
		"cleanup_is_fixture_destruction_not_Coach_close": true,
		"restore_from_original_zero_policy_tested": false,
		"UI_preferences_may_write_only_within_guarded_isolated_profile": true}, failures_before)

func _run_coach_pause_restore_case() -> Dictionary:
	var label := "C3_coach_pause_once_restore_original_once"
	var failures_before := _failures.size()
	var original_multiplier := 4
	var parts := _new_screen_regression_fixture(label, original_multiplier)
	var flow: RecordingFlow = parts["flow"] as RecordingFlow
	var screen: Control = parts["screen"] as Control
	var setup_frames: Array[Dictionary] = await _screen_table_setup(parts, label)
	var initial_coach := _coach_debug(screen)
	_check(initial_coach.get("active") == false and flow.multiplier == original_multiplier,
		label + ".actual_initial_inactive_running")
	var checkpoint := flow.issued.size()
	flow.stage = "actual_guide_needs_pause"
	_emit_actual_guide(screen, 1, label + ".open")
	_queue_existing_coach_reconcile(screen)
	var pause_frames: Array[Dictionary] = await _sample_ui_frames(parts)
	_check(_coach_debug(screen).get("active") == true and flow.multiplier == 0,
		label + ".actual_active_and_paused")
	_check(_exact_pace_rows(_issued_since(flow, checkpoint), [0]), label + ".needed_pause_issued_once")
	flow.stage = "active_zero_repeated_guide_and_callbacks"
	_emit_actual_guide(screen, 2, label + ".repeat")
	_queue_existing_coach_reconcile(screen)
	var active_frames: Array[Dictionary] = await _sample_ui_frames(parts)
	_check(_exact_pace_rows(_issued_since(flow, checkpoint), [0]) and flow.multiplier == 0,
		label + ".active_already_zero_no_duplicate_pause")
	flow.stage = "actual_coach_close_original_restore"
	_emit_actual_coach_close(screen, label + ".close")
	# Let the actual production close/fence callbacks run. No callback is forced
	# through its presentation-frame fence and no private saved pace is assigned.
	var close_frames: Array[Dictionary] = await _sample_ui_frames(parts)
	_check(_coach_debug(screen).get("active") == false and flow.multiplier == original_multiplier,
		label + ".actual_close_restored_original_multiplier")
	_check(_exact_pace_rows(_issued_since(flow, checkpoint), [0, original_multiplier]),
		label + ".original_restore_issued_once")
	flow.stage = "inactive_restored_followup_callbacks"
	_queue_existing_coach_reconcile(screen)
	var settled_frames: Array[Dictionary] = await _sample_ui_frames(parts)
	_check(_exact_pace_rows(_issued_since(flow, checkpoint), [0, original_multiplier])
		and flow.multiplier == original_multiplier, label + ".later_callbacks_do_not_restore_again")
	return await _finish_ui_regression(label, parts,
		{"original_multiplier": original_multiplier, "setup_normal_frames": setup_frames,
		"initial_coach_debug": initial_coach, "pause_frames": pause_frames,
		"active_already_zero_frames": active_frames, "close_frames": close_frames,
		"settled_frames": settled_frames, "checkpoint_issue_count": checkpoint,
		"post_checkpoint_issued": _issued_since(flow, checkpoint),
		"actual_guide_button_signals": 3, "actual_coach_close_button_signals": 1,
		"existing_reconcile_callbacks_explicitly_queued": 9,
		"production_close_fence_not_bypassed": true,
		"UI_preferences_may_write_only_within_guarded_isolated_profile": true}, failures_before)
