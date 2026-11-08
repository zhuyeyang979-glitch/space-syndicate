extends SceneTree

# Formal Main component, explicit original typed intents and Kernel input.
# No world/card/asset injection, pointer simulation, pixel sampling, full match,
# natural-combat or animation/fluidity acceptance is claimed by this profile.
const ScreenScene := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const COUNTERS := ["track_immediate_authoritative_refill_count", "track_supply_rng_draw_delta_on_acquisition"]

class FallbackFlow extends Node:
	var mode: String = "malformed"
	var full_calls: int = 0
	func presentation_acceptance_observer_snapshot() -> Dictionary:
		if mode == "already_full":
			return debug_snapshot()
		return {"schema": "V075PresentationAcceptanceObserverV1", "ruleset_id": "v0.7.5", "runtime": {"schema": "V075PresentationAcceptanceRuntimeV1", "ruleset_id": "v0.7.5", "track_immediate_authoritative_refill_count": "7", "track_supply_rng_draw_delta_on_acquisition": 9}}
	func debug_snapshot() -> Dictionary:
		full_calls += 1
		return {"schema": "V075RuntimeCompositionDebugV1", "ruleset_id": "v0.7.5", "runtime": {"track_immediate_authoritative_refill_count": 7, "track_supply_rng_draw_delta_on_acquisition": 9}}

class LegacyFlow extends Node:
	var full_calls: int = 0
	func debug_snapshot() -> Dictionary:
		full_calls += 1
		return {"runtime": {"track_immediate_authoritative_refill_count": 7, "track_supply_rng_draw_delta_on_acquisition": 9}}

var _application: Node
var _flow: Node
var _runtime: Node
var _kernel: Node
var _screen: Control
var _deadline: int = 0
var _started_usec: int = 0
var _checks: int = 0
var _failures: Array[String] = []
var _rows: Array[Dictionary] = []
var _witnesses: Array[Dictionary] = []
var _published: int = 0
var _output_root: String = ""

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_started_usec = Time.get_ticks_usec()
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
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	if _flow == null or _runtime == null or _kernel == null or _screen == null:
		_expect(false, "actual Main composition bindings")
		_finish()
		return
	# Disable only this fixture's automatic wall clock; manual _process still
	# enters the exact production capture/FIFO/full-publication/ACK pipeline.
	_flow.process_mode = Node.PROCESS_MODE_DISABLED
	_screen.connect("track_handoff_animation_finished", _on_handoff)
	_flow.connect("projection_changed", _on_projection)
	var started: Dictionary = _intent("new_game.start", {"player_count": 8, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	_expect(bool(started.get("accepted", false)), "formal typed 8p16 genesis")
	if not bool(started.get("accepted", false)):
		_rows.append({"start_failure": started})
		_finish()
		return
	var menu: Node = _application.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
	if menu != null and menu.has_method("close_to_table"):
		menu.call("close_to_table")
	await process_frame
	var snapshot: Dictionary = _flow.call("local_snapshot") as Dictionary
	_expect(int(snapshot.get("region_count", -1)) == 16 and (_runtime.call("player_ids") as Array).size() == 8, "actual generated 8p16 snapshot")
	var authority_before: PackedByteArray = _authority_bytes()
	# Pair old complete debug with the new Screen callback source while actual
	# authority is fixed. Full reference diagnostics are outside tick timing.
	for sample: int in range(3):
		var reference_start: int = Time.get_ticks_usec()
		var reference: Dictionary = (_flow.call("debug_snapshot") as Dictionary).get("runtime", {}) as Dictionary
		var reference_usec: int = Time.get_ticks_usec() - reference_start
		var candidate_start: int = Time.get_ticks_usec()
		var candidate: Dictionary = _screen.call("_track_runtime_debug_snapshot") as Dictionary
		var candidate_usec: int = Time.get_ticks_usec() - candidate_start
		_expect(_counter_values(reference) == _counter_values(candidate), "fresh actual Track counters exactly match original full source")
		_rows.append({"section": "same_actual_Main_authority_handoff_source_pair", "sample": sample, "reference_full_usec": reference_usec, "candidate_usec": candidate_usec, "counters": _counter_values(candidate)})
	_expect(_authority_bytes() == authority_before, "read-only paired observer source preserves authority")
	# One current officially authorized Starter option changes actual queue state.
	var queued: bool = false
	for option_variant: Variant in snapshot.get("legal_actions", []) as Array:
		if not option_variant is Dictionary:
			continue
		var option: Dictionary = option_variant as Dictionary
		if str(option.get("action_domain", "facility")) != "facility":
			continue
		var receipt: Dictionary = _intent("card.queue", {"card_instance_id": str(option.get("card_instance_id", "")), "target_slot_id": str(option.get("target_slot_id", ""))})
		if bool(receipt.get("accepted", false)):
			queued = true
			break
	_expect(queued, "current official legal Starter queue accepted without injected assets")
	_expect(bool(_intent("submission.lock").get("accepted", false)), "original local submission lock accepted")
	_expect(bool(_intent("ui.pacing.set", {"multiplier": 1}).get("accepted", false)), "original pacing resume accepted")
	var before_flow: Dictionary = _flow.call("combat_frame_performance_snapshot") as Dictionary
	var before_screen: Dictionary = (_screen.call("v076_projection_section_performance_snapshot") as Dictionary).get("sections", {}) as Dictionary
	var publication_before: int = _published
	var committed_ticks: int = 0
	var observed_phases: Array[String] = []
	for index: int in range(64):
		if Time.get_ticks_msec() >= _deadline:
			break
		var phase: String = str(_runtime.call("phase"))
		if not observed_phases.has(phase):
			observed_phases.append(phase)
		var tick_before: int = int(_kernel.call("current_tick"))
		var input_usec: int = int(_kernel.call("next_tick_elapsed_input_us"))
		_flow.call("_process", float(input_usec) / 1_000_000.0)
		var tick_delta: int = int(_kernel.call("current_tick")) - tick_before
		# Existing presentation/decision gates may hold an input. The fixture
		# does not bypass those gates or force an ACK merely to reach a phase.
		_expect(tick_delta >= 0 and tick_delta <= 1, "manual original clock input preserves single-tick ACK boundary")
		committed_ticks += tick_delta
		await _drain()
		if not _witnesses.is_empty():
			break
		if str(_runtime.call("phase")) == "submission" and int(_runtime.get("_batch_number")) > 1:
			await create_timer(0.40).timeout
			break
	await create_timer(0.40).timeout
	await _drain()
	var after_flow: Dictionary = _flow.call("combat_frame_performance_snapshot") as Dictionary
	var after_screen: Dictionary = (_screen.call("v076_projection_section_performance_snapshot") as Dictionary).get("sections", {}) as Dictionary
	_expect(int((after_flow.get("composition_debug_snapshot_during_projection", {}) as Dictionary).get("count", 0)) == int((before_flow.get("composition_debug_snapshot_during_projection", {}) as Dictionary).get("count", 0)), "production projection observer makes zero complete composition diagnostic reads")
	_expect(not _pending(), "every admitted event completes publication before next tick")
	_expect(committed_ticks > 0 and _published > publication_before, "actual original clock produces committed ticks and complete publications")
	_rows.append({"section": "actual_original_Main_tick_and_track_phase_component", "observed_phases": observed_phases, "committed_ticks": committed_ticks, "publication_count": _published - publication_before, "handoff_completion_count": _witnesses.size(), "handoff_path_exercised": not _witnesses.is_empty(), "screen_before": before_screen, "screen_after": after_screen, "flow_before": before_flow, "flow_after": after_flow, "witnesses": _witnesses})
	_verify_fallbacks()
	_application.queue_free()
	await process_frame
	await process_frame
	_finish()

func _verify_fallbacks() -> void:
	# Isolated contract negatives, explicitly separate from actual Main timings.
	var screen: Control = ScreenScene.instantiate() as Control
	for mode: String in ["malformed", "already_full"]:
		var fixture := FallbackFlow.new()
		fixture.mode = mode
		screen.set("_flow", fixture)
		var result: Dictionary = screen.call("_track_runtime_debug_snapshot") as Dictionary
		_expect(fixture.full_calls == 1 and _counter_values(result) == {COUNTERS[0]: 7, COUNTERS[1]: 9}, mode + " preserves exactly one complete fallback getter")
		fixture.free()
	var legacy := LegacyFlow.new()
	screen.set("_flow", legacy)
	var result: Dictionary = screen.call("_track_runtime_debug_snapshot") as Dictionary
	_expect(legacy.full_calls == 1 and _counter_values(result) == {COUNTERS[0]: 7, COUNTERS[1]: 9}, "unsupported Flow keeps original complete getter")
	legacy.free()
	screen.set("_flow", null)
	_expect((screen.call("_track_runtime_debug_snapshot") as Dictionary).is_empty(), "unbound source retains empty result")
	screen.free()

func _counter_values(source: Dictionary) -> Dictionary:
	return {COUNTERS[0]: source.get(COUNTERS[0]), COUNTERS[1]: source.get(COUNTERS[1])}

func _intent(kind: String, parameters: Dictionary = {}) -> Dictionary:
	return _flow.call("submit_intent", _flow.call("issue_intent", kind, parameters)) as Dictionary

func _pending() -> bool:
	return bool((_flow.call("projection_publication_snapshot") as Dictionary).get("pending", false))

func _drain() -> void:
	while _pending() and Time.get_ticks_msec() < _deadline:
		_flow.call("_process", 0.0)
		await process_frame
	# Preserve original synchronous publication timers after direct typed intents.
	while (bool(_runtime.get("_projection_emit_pending")) or bool(_runtime.get("_v076_projection_flush_scheduled"))) and Time.get_ticks_msec() < _deadline:
		await process_frame

func _on_handoff(witness: Dictionary) -> void:
	_witnesses.append(witness.duplicate(true))
	var live: Dictionary = _screen.call("_track_runtime_debug_snapshot") as Dictionary
	_expect(_counter_values(witness) == _counter_values(live), "completion witness has exact current native Track counters")

func _on_projection(_snapshot: Dictionary) -> void:
	_published += 1

func _authority_bytes() -> PackedByteArray:
	var dbg: Dictionary = {}
	var by_player: Dictionary = _runtime.get("_dbg_by_player") as Dictionary
	for actor: Variant in by_player.keys():
		dbg[actor] = (by_player.get(actor) as RefCounted).call("core_authority_snapshot")
	var track: RefCounted = _runtime.get("_track_core") as RefCounted
	return var_to_bytes({"map": _runtime.get("_map_genesis_receipt"), "asset": _runtime.get("_asset_state"), "facility": _runtime.get("_facility_state"), "solar": _runtime.get("_solar_state"), "batch": _runtime.get("_batch_number"), "queued": _runtime.get("_queued_by_player"), "locks": _runtime.get("_locked_by_player"), "track": track.get("_state"), "dbg": dbg, "tick": int(_kernel.call("current_tick"))})

func _expect(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(label)

func _finish() -> void:
	var report: Dictionary = {"schema": "V076MainTrackHandoffObserverProfileV1", "status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks, "failures": _failures, "rows": _rows, "elapsed_msec": (Time.get_ticks_usec() - _started_usec) / 1000.0, "scope": "actual_Main_original_typed_intent_tick_component_and_fresh_same_authority_scalar_source_pairs", "natural_combat": false, "full_match": false, "fluidity_proven": false, "pixel_readback_count": 0, "fixture_world_injection_count": 0}
	if not _output_root.is_empty():
		var handle := FileAccess.open(_output_root.path_join("main-track-handoff-observer-report.json"), FileAccess.WRITE)
		if handle == null:
			_failures.append("E-only report could not be written")
		else:
			handle.store_string(JSON.stringify(report, "\t"))
	print("V076_MAIN_TRACK_HANDOFF_OBSERVER|status=%s|checks=%d|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)
