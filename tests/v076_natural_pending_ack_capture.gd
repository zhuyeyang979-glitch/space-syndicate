extends "res://tests/v076_natural_combat_debt_recovery_capture.gd"

const TerminalPresentationObserver := preload("res://tests/v076_terminal_presentation_observer.gd")
const TerminalGuiRouteObserver := preload("res://tests/v076_terminal_gui_route_readonly_observer.gd")
const HumanChainObserver := preload("res://tests/v076_human_chain_observation_helper.gd")
var _human_observer: RefCounted = HumanChainObserver.new()
var _human_observer_ready := false
const HUMAN_NATURAL_WALL_TIMEOUT_MS := 360000
const HUMAN_NATURAL_STRATEGY_V5 := "legal_monster_first_existing_starter_pair_commodity_then_spare_free_starter_for_dbg_capacity"
var _first_match_human_gate: Dictionary = {}
var _first_match_human_gate_frozen := false
var _first_match_stage_snapshot: Dictionary = {}
var _first_match_consumer_debug: Dictionary = {}
var _terminal_recovery_receipts: Array[Dictionary] = []
# Diagnostic-only inherited natural inputs and debt/window checks.
# No perframe production debug/profile merge or image readback in the sample.
var _test_thin_sampling_active := false
# Test-only input scheduling isolation; OFF follows the inherited input path.
var _test_input_defer_enabled: bool = OS.get_environment("V076_NATURAL_DEFER_TEST_INPUT_DURING_EPISODE") == "1"
var _test_input_defer_wait_count: int = 0
var _test_input_defer_wait_frames: int = 0
var _test_input_defer_wait_total_usec: int = 0
var _test_input_defer_wait_max_usec: int = 0
# Test helper-only absolute deadline; zero retains every inherited budget.
var _test_starter_ack_deadline_msec: int = 0
var _test_resolved_army_first: bool = OS.get_environment("V076_CAPTURE_RESOLVED_ARMY_FIRST") == "1"
var _test_resolved_army_selected: bool = false
var _test_deferred_view_failures: Array[String] = []
var _test_window_lifecycle_samples: Array[Dictionary] = []

const THIN_PROFILE_MODE := "THIN_ENGINE_COUNTERS_NO_PER_FRAME_DIAGNOSTICS"
# Opt-in diagnostic only. The original awaits, inputs and gameplay stay intact.
const DRAWN_PRIMITIVE_PROFILE_MODE := "DRAWN_FRAME_PRIMITIVE_DELTA_DIAGNOSTIC_NO_FPS_ACCEPTANCE"
const DRAWN_PRIMITIVE_LONG_USEC := 100000
const DRAWN_PRIMITIVE_ROW_LIMIT := 256
const DRAWN_PRIMITIVE_FLOW_SECTIONS := ["tick_callback", "projection_observers", "kernel_advance", "projection_fifo_prefetch", "projection_fifo_poll", "projection_snapshot_copy", "projection_fifo_tail"]
const DRAWN_PRIMITIVE_SCREEN_SECTIONS := ["v075_apply_snapshot_total", "v075_central_session", "v075_parent_apply"]
const DRAWN_PRIMITIVE_POLL_COUNTERS := ["projection_fifo_poll_ready_worker", "projection_fifo_poll_ready_fallback", "projection_fifo_poll_pending", "projection_fifo_poll_invalid"]
const DRAWN_PRIMITIVE_OWNER_SECTIONS := ["local_state_emit", "player_snapshot", "ai_acquire_super_authority", "ai_legacy_queue_total", "local_state_emit_excluding_player_snapshot"]
const DRAWN_PRIMITIVE_KERNEL_SECTIONS := ["authority_rng_stage", "commands_and_actions", "tick_state_fingerprint"]
var _drawn_primitive_enabled: bool = OS.get_environment("V076_DRAWN_FRAME_PRIMITIVE_DIAGNOSTIC") == "1"
# Midrun evidence is opt-in and never sampled inside an attack capture.
const MIDRUN_CHECKPOINT_LIMIT := 32
const MIDRUN_FACILITY_TRACE_ROW_LIMIT := 4096
var _midrun_checkpoint_enabled: bool = OS.get_environment("V076_NATURAL_MIDRUN_CHECKPOINTS") == "1"
var _midrun_facility_trace_requested: bool = OS.get_environment("V076_FACILITY_LIFECYCLE_TRACE") == "1"
var _midrun_checkpoint_attempt_count: int = 0
var _midrun_checkpoint_write_count: int = 0
var _midrun_checkpoint_write_failure_count: int = 0
var _midrun_checkpoint_suppressed_change_count: int = 0
var _midrun_checkpoint_last_phase: String = ""
var _midrun_checkpoint_last_batch: int = -1
var _midrun_checkpoint_unobserved_capture_interval: bool = false

const THIN_SOURCE_BINDINGS := {
  "scripts/v076/simulation/v076_authority_success_validator.gd": "72C27279DCCA4CFCD0CD86695AF02CAEA5D5A54E0AFA7064F89ED31558541A72",
  "scripts/ui/v076/v076_readable_card_detail.gd": "FB76CF5F0700C62AA83FAB084D73F3A2A864FF03BC5C8967F8E655663F327B0F",
  "scripts/v075/monster/v075_monster_source_core.gd": "D3F9F9D47AA9DEF1436F44AA88CE1BC644DE0583E2F9DA230B16D454C1038850",
  "scripts/v076/direct_action/v076_v075_production_adapter_v1.gd": "500479247800239E79662309736A198456212C547E01F6778FC12D4DCF263668",
  "tests/v076_terminal_gui_route_readonly_observer.gd": "10F2B41754B8525CFCE992C30A039EA4AF96DE4BA2B6713529C332C238D57006",
  "scripts/presentation/v076_batch_combat_maintenance_pending.gd": "A4927E4EAAD0512DB015B0174E2EE282167A2AE0A4FF228F37A030381CE6117B",
  "scripts/v076/chapter/v076_military_chapter_objective.gd": "222C6675E3F72B7E887081AFA86CA3DB5FAC4BDAA310AAFD398C9E319E3F7C68",
  "scripts/v076/chapter/v076_chapter_objective_adapter.gd": "D1C4B8E87CEA5137E0AEA1DF0307CC700102B90C160340E0166BB03A0370B058",
  "scripts/v076/chapter/v076_military_chapter_witness.gd": "185B0912B82A71F49A6BA5D1883DAB0F870A8FA8747F15FF8B297A81ECA107A6",
  "scripts/v076/direct_action/v076_military_withdrawal_identity.gd": "C9236C66578DD1B8DC821D1ACBDA8CAD81E29C22DB11480AA807E63B1B2CFFFB",
  "scripts/ui/bottom_countdown_bar.gd": "2939BAFD762E9C1DC343AB66DB2155F7D35220681F468E958B6249D083CC1ED8",
  "scripts/ui/v075/v075_combat_player_surface.gd": "0E75163DBBDA40FA61ADC3ED97FE0E8B727F9276FE90FBA946ECAC62291AC2A6",
  "scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd": "9DD8782661F449553D6EBD7BF556767C0F95CFC6649B8504574967DA6CC33804",
  "scripts/presentation/v076_facility_damage_plan.gd": "26CD08FAD019F723830E0AD3B304F52920BE9F26ED6A2E3309EC82BAABA8E816",
  "scripts/presentation/v076_facility_damage_plan_worker_job.gd": "F421C94D2B0D5A29AF3EEAEFCD1D5AB32A9C231AFBA9C1AE1D74B338F2565881",
  "scripts/v075/runtime/v075_public_action_batch_core.gd": "BB75F1EEC3D5F5F0AF6F22E916F6EE92D0EBB2489CC7085163A2428730A5E994",
  "scripts/v074/facility/v074_facility_runtime_core.gd": "30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F",
  "scripts/v075/combat/v075_facility_combat_damage_bridge.gd": "053299B83B352CB12DF92DCB197E55247F80DB769540D6D06AF73D0E3E69878A",
  "scripts/v074/warehouse/v074_warehouse_runtime_policy.gd": "8270BDA05E0D518959E14D824910FD9A2665732EF13CCFF61CC829BB4601D285",
  "scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd": "E0034BAEA043D9458B2EE876977510D470D1ACA5819422E88F5803BE6B89FF96",
  "scripts/presentation/v076_player_snapshot_tail.gd": "2D4EA044CA14BC1D3DE0907F309753856ABCCC38ACBEF5D3EA65EA8EDC18B288",
  "scripts/presentation/v076_public_dbg_monster_arrangement.gd": "61ABD97CE3303B05D42E829EC549A3684BF073EBBD66DB4A173A4ACC40B9DCF4",
  "scripts/ui/planet_map_view.gd": "534360DA333751EC0BA69F0DBADF7018E10FC0981C4383EE9C2352616F34AC80",
  "scripts/ui/map/planet_city_marker.gd": "30215F9B4A368D173FA353D204C8F98FD534309D13BDEC088997E72E79A3CEB6",
  "tests/v076_terminal_presentation_observer.gd": "7D8C7D4E88AC15F014BD09ED1637090B7C20A7AE8F94A6FEA4C1C49EC201772F",
  "scripts/presentation/v076_parallel_public_resolution_lanes.gd": "CD08F4C6F2ECA6F9D0BC8627C105EBFEB8673108FD2765C18311096E273AF04A",
  "tests/v076_human_chain_observation_helper.gd": "6D75291D2A8386950EB837EC5AA2C5C87875C61551B2736BA351D7789D65688A",
  "scripts/v07_adapters/v07_canonical_data_codec.gd": "F193745779D7FEDCCBB18BB880545EFF48985C7CCA8A360D686CD51CE58CBDD9",
  "scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd": "B0AFB6891956C818F3BDDD1491195E5C5CCEB16F722DBC6528B4B7364AA1BFBD",
  "scripts/v07_semantic/v07_asset_batch_core.gd": "E3F3C34D025E9111A398EF74CDF45C825781CD5E542557B4FB0155ED04B06EAD",
  "scripts/v07_semantic/v07_track_acquisition_authority_port.gd": "BCD344BBC47235E461838F57C66B14CC8258DF7F7FC3E8621A799E201E94FE86",
  "scripts/ui/v075/v075_public_action_arrangement.gd": "E7C9BE8F8DE0078E077CC0F04C023E7EE0BEA3AF727ECBB270DF5592020DF9D4",
  "scripts/v073_runtime/v073_sample_runtime_owner.gd": "73FB4E32CE74663CF89B44731D5EE2E10295FB5C9476D22FF931283E0CBCE7AB",
  "scripts/v076/diagnostics/v076_ai_observation_witness_hashes.gd": "69FBBF71B8930B1A12C9E2D8EAA19E35CC6B40EDCA02968E92A6B417CA77E827",
  "tests/v076_natural_combat_debt_recovery_capture.gd": "3B7FA87E7D20C036DE7DA3124182196D9A642AB9FAD14C096E3F885BCBE868BD",
  "tests/v076_natural_combat_publication_ledger_profile.gd": "8901CA8D4DE641D934D1DBBB486D56F92B6BE1054BB4B1412B577620FFA36EE8",
  "tests/v076_natural_combat_projection_sections_profile.gd": "306569D9A8B8C7896D7345DE9D5E2812B62F6E5D22081944BB136B70A4E770D6",
  "scripts/v075_runtime/v075_application_flow.gd": "1DC5AB79A4B6D923C03C0D7F6101CA406D8F3086F6AAB4CE23C4CA78C790F8E1",
  "scripts/v075_runtime/v075_runtime_owner.gd": "4C7B0C612F0681FBB7ABFB2CA79C278B0B17682C12A2897B01EC4C531EDFFC08",
  "scripts/ui/v075/v075_sample_game_screen.gd": "BBC7E7673E29D471AC0B6624D6660B8504EBDF589FE947DC33FF4781680FAD3D",
  "scripts/v076/simulation/v076_deterministic_kernel.gd": "4EDF2B638198DCFB642E85F33CE0E5358BCD9A2A30B05DDBC77CACFF4A92E639",
  "scripts/v07_semantic/v07_unified_card_track_core.gd": "1537FFD8EF9514FF28A50D32CE80976A5A73A55EF370289041DB7DCAC0A75D7D",
  "scripts/v07_semantic/v07_dbg_deck_core.gd": "E347311BCDD6DF32B9686666B396A7526B9376161EE404519A8C8D5FEC9F7785",
  "scripts/presentation/v076_native_rollback_pre_read_stager.gd": "F0AF8FD6648DFAC764D8D90A0ED86D0F96430354C1D0CAFE2FD44B183D2CD19E",
  "scripts/v075/cards/v075_card_definition_registry.gd": "0A06F99A7ED010595865ED7D1C339FE15516586891E60C2C912729A745D92932",
  "scenes/main.tscn": "E11C35A360997145D54830558BC7280E638B244767C4F4092DA002D493AF9FD3",
  "scripts/v075/ai/v075_combat_ai_adapter.gd": "5864188BE9236D5EFDE8D123260E972DD1C6B23DDAFB467D077F32F07ED12EF5",
  "scripts/v074/warehouse/v074_warehouse_card_catalog.gd": "E1D39C7793AA2C61CD3E8DD3FE984159458C831D75AEAB38A2A001FA5B5E509C",
  "scripts/v075/runtime/v075_combat_runtime_owner.gd": "B150DD4F3BBADC2395B114E78B52C24D2BAE2147A8F14CB74B8D11E2DC5B56A0",
  "scripts/v074/track/v074_shared_sushi_track_core.gd": "9F96D2D6CCDEE44508709F5117E1988220F31EE5281AB6A5414F6591BE046CFB",
  "scripts/presentation/v076_native_actor_acquisition_checkpoint.gd": "D28C43D4DBBF629ADD3562A8CFD9FAD2416879AC1F45C23CF32A8A7E7A48FED3",
  "scripts/ui/v075/v075_new_game_loading_overlay.gd": "00B4816EB8A82447BDAA9E8DBEBCD9B075412C43C97259926CF547CD29762E44",
  "scripts/v076/chapter/v076_chapter_coordinator.gd": "12EE89BFA00CF13658EF10FE0998E25ADC6969E568F38D055A957266B7DEB0BC",
  "scripts/ui/v076/v076_chapter_selection_panel.gd": "94DF3BC9980986675C274CCB5ECE515A71D526253C5ABFE85737E31D113767E3",
  "scripts/ui/v076/v076_warehouse_practice_readonly_overlay.gd": "3E09C38C3D079CF9B8DB75E9CD9905FB8CDCE81E6BF572E00FFA1FB061753216",
  "scenes/ui/v076/V076WarehousePracticeReadOnlyOverlay.tscn": "865FE1E8D82B59772C522696C869E38172C7079422DD346AACB8356BCFAD0286",
  "scripts/ui/menu_overlay.gd": "645F0571E2108199A0587B0093E0338BE4955F901FCC2DDBD667AE26E01CFF25",
  "scripts/ui/menu_root_lobby.gd": "279C922FC6FBBE99EBAB39DE61DCEBC7017FE9409B472AAE66068C3F009F3B95",
  "scenes/ui/MenuOverlay.tscn": "71E0E1ADFDD23977BDF65746F2D0A71B142B87754C62B8EA25898930338052BB",
  "scripts/ui/v076/v076_monster_target_commitment.gd": "CA0EC8FD1AA0E83E6496075B6219083A77902C9A2236C912D18078D29E192B85",
  "scripts/ui/v076/v076_monster_confirm_edge_observer.gd": "4216BE2D84457E4D9A48538369EB77CA1D86591D52F31D1CA71C686B9A098CEB",
}


func _run() -> void:
	if OS.get_environment("V076_COMBAT_NO_FRAME_READBACK") != "1":
		_fail("thin natural sampler requires V076_COMBAT_NO_FRAME_READBACK=1")
		await _finish()
		return
	for relative_variant in THIN_SOURCE_BINDINGS.keys():
		var relative_path := str(relative_variant)
		if FileAccess.get_sha256("res://" + relative_path).to_upper() != str(THIN_SOURCE_BINDINGS[relative_path]):
			_fail("THIN_SOURCE_CHANGED: " + relative_path)
			await _finish()
			return
	await _run_human_natural()


func _observe_publication_ledger(force_sample: bool = false) -> void:
	if _first_match_human_gate_frozen:
		return # The second match cannot enter the original-match ledger.
	if _test_thin_sampling_active:
		return
	super._observe_publication_ledger(force_sample)


func _test_thin_authority_guard(edge: String) -> Dictionary:
	var guard: Dictionary = _flow.call("presentation_authority_guard_snapshot") as Dictionary
	if not bool(guard.get("valid", false)):
		var pending: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
		var kernel: Node = _flow.get("_v076_kernel") as Node
		var clock: Dictionary = kernel.call("world_phase_snapshot") as Dictionary if is_instance_valid(kernel) else {}
		var expected_isolation: bool = bool(pending.get("consumer_pending", false)) and str(pending.get("fault_reason", "pending_missing")) == "" and bool(clock.get("valid", false)) and int(pending.get("current_tick", -1)) == int(clock.get("current_tick", -2)) and (guard.get("missing_components", []) as Array) == ["V076DeterministicKernel"]
		guard["expected_pending_authority_export_isolation"] = expected_isolation
		guard["full_authority_export_valid_claimed"] = false
		guard["actual_pending_tick_observation"] = pending.duplicate(true)
		if not expected_isolation:
			_fail("thin natural sampler actual authority guard invalid outside expected pending export isolation at " + edge)
	return guard


func _on_public_combat_cue(cue: Dictionary) -> void:
	if not _test_resolved_army_first:
		super._on_public_combat_cue(cue)
		return
	if _finished:
		return
	var kind := str(cue.get("event_kind", ""))
	if _test_resolved_army_selected and not kind.begins_with("military_"):
		super._on_public_combat_cue(cue)
		return
	var actual := cue.duplicate(true)
	actual["observed_wall_msec"] = Time.get_ticks_msec() - _started_msec
	actual["observed_runtime_match_id"] = str(_runtime.get("_match_id"))
	_public_cues.append(actual)
	if not _accept_new_captures or not _failures.is_empty() or _capture_running or _capture_requested_count >= MAX_EPISODES or _test_resolved_army_selected:
		return
	var payload: Dictionary = cue.get("public_payload", {}) as Dictionary
	if kind != "military_region_assault" or str(payload.get("outcome", "")) != "resolved" or str(cue.get("presentation_receipt_id", "")) == "" or str(cue.get("source_receipt_id", "")) == "" or str(cue.get("source_receipt_fingerprint", "")) == "":
		return
	_test_resolved_army_selected = true
	_capture_running = true
	_capture_requested_count += 1
	call_deferred("_capture_episode", actual, _capture_requested_count)


func _capture_episode(cue: Dictionary, ordinal: int) -> void:
	var receipt_id := str(cue.get("presentation_receipt_id", ""))
	var kind := str(cue.get("event_kind", ""))
	var army_visible_capture: bool = _test_resolved_army_first and kind == "military_region_assault"
	var army_visible_deadline_msec: int = Time.get_ticks_msec() + EPISODE_TIMEOUT_MS
	var army_visible_start: Dictionary = {}
	if army_visible_capture:
		while Time.get_ticks_msec() < army_visible_deadline_msec:
			if int(_finish_counts.get(receipt_id, 0)) != 0:
				break
			var observation: Dictionary = _window_observation(receipt_id, 0)
			var stage_evidence: Dictionary = observation.get("stage", {}) as Dictionary
			if str(observation.get("actual_receipt_id", "")) == receipt_id and bool(observation.get("visible", false)) and bool(observation.get("animation_pending", false)) and str(stage_evidence.get("event_kind", "")) == kind and not bool(stage_evidence.get("finished", true)):
				army_visible_start = observation
				break
			await process_frame
			await RenderingServer.frame_post_draw
		if army_visible_start.is_empty():
			_fail("resolved army receipt never reached its actual fully visible unfinished AttackStage before the original episode deadline")
			_capture_running = false
			return
	var directory := "%s/episode-%02d-%s" % [_capture_root, ordinal, kind]
	var directory_error := DirAccess.make_dir_recursive_absolute(directory)
	if directory_error not in [OK, ERR_ALREADY_EXISTS]:
		_fail("cannot create attack frame directory")
		_capture_running = false
		return
	var frames: Array[Dictionary] = []
	var captured_images: Array[Image] = []
	var ui_timing_before := _screen.call("combat_ui_performance_snapshot") as Dictionary if _screen.has_method("combat_ui_performance_snapshot") else {}
	var flow_timing_before := _flow.call("combat_frame_performance_snapshot") as Dictionary if _flow.has_method("combat_frame_performance_snapshot") else {}
	var projection_timing_before := _runtime.call("combat_projection_performance_snapshot") as Dictionary if _runtime.has_method("combat_projection_performance_snapshot") else {}
	var success_validation_before := load("res://scripts/v076/simulation/v076_authority_success_validator.gd").call("snapshot") as Dictionary
	var screen_section_timing_before := _profile_screen_section_counters()
	var pending_tick_before: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
	var widget_before: Dictionary = _repeat_widget_counters()
	var bounded_ui_before := _test_bounded_ui_scalars()
	var _test_thin_guard_before := _test_thin_authority_guard("before")
	var sampled_windows: Array[Dictionary] = [_window_observation(receipt_id, 0)]
	if army_visible_capture:
		var initial_window: Dictionary = sampled_windows[0]
		var initial_stage: Dictionary = initial_window.get("stage", {}) as Dictionary
		if str(initial_window.get("actual_receipt_id", "")) != receipt_id or not bool(initial_window.get("visible", false)) or not bool(initial_window.get("animation_pending", false)) or str(initial_stage.get("event_kind", "")) != kind or bool(initial_stage.get("finished", true)):
			_fail("resolved army actual AttackStage ceased being visible or pending before capture baseline")
			_capture_running = false
			return
	_test_thin_sampling_active = true
	var start_msec := Time.get_ticks_msec()
	var engine_frame_counters_begin := _capture_engine_frame_counters()
	var deadline: int = army_visible_deadline_msec if army_visible_capture else start_msec + EPISODE_TIMEOUT_MS
	var _test_thin_sampler_total_usec := 0
	var _test_thin_sampler_max_usec := 0
	var frame_timings: Array[Dictionary] = []
	var previous_draw_msec := start_msec
	var skipped_render_count := 0
	var drawn_primitive_previous: PackedInt64Array = PackedInt64Array()
	var drawn_primitive_previous_usec: int = 0
	var drawn_primitive_previous_process: int = int(engine_frame_counters_begin["process_frames"])
	var drawn_primitive_previous_drawn: int = int(engine_frame_counters_begin["frames_drawn"])
	var drawn_primitive_rows: Array[Dictionary] = []
	var drawn_primitive_sample_count: int = 0
	var drawn_primitive_long_count: int = 0
	var drawn_primitive_invalid_count: int = 0
	var drawn_primitive_total_usec: int = 0
	var drawn_primitive_max_usec: int = 0
	var drawn_primitive_max_interval_usec: int = 0
	var drawn_primitive_setup_supported: bool = false
	if _drawn_primitive_enabled:
		drawn_primitive_setup_supported = RenderingServer.has_method("get_frame_setup_time_cpu")
		drawn_primitive_previous_usec = Time.get_ticks_usec()
		drawn_primitive_previous = _test_drawn_primitive_totals()
	while Time.get_ticks_msec() < deadline:
		await process_frame
		await RenderingServer.frame_post_draw
		if _drawn_primitive_enabled:
			# Fixed scalar reads only, even when image retention skips this draw.
			var drawn_probe_started_usec: int = Time.get_ticks_usec()
			var drawn_interval_usec: int = drawn_probe_started_usec - drawn_primitive_previous_usec
			var drawn_current_process: int = Engine.get_process_frames()
			var drawn_current_drawn: int = Engine.get_frames_drawn()
			var drawn_current: PackedInt64Array = _test_drawn_primitive_totals()
			drawn_primitive_sample_count += 1
			if drawn_interval_usec >= DRAWN_PRIMITIVE_LONG_USEC:
				drawn_primitive_long_count += 1
				var drawn_delta: Dictionary = _test_drawn_primitive_delta(drawn_primitive_previous, drawn_current)
				if not bool(drawn_delta["counter_delta_valid"]):
					drawn_primitive_invalid_count += 1
				var drawn_row: Dictionary = {
					"interval_index": drawn_primitive_sample_count,
					"elapsed_usec": drawn_probe_started_usec - start_msec * 1000,
					"wall_interval_usec": drawn_interval_usec,
					"previous_process_frame": drawn_primitive_previous_process,
					"process_frame": drawn_current_process,
					"process_frame_delta": drawn_current_process - drawn_primitive_previous_process,
					"previous_frames_drawn": drawn_primitive_previous_drawn,
					"frames_drawn": drawn_current_drawn,
					"frames_drawn_delta": drawn_current_drawn - drawn_primitive_previous_drawn,
					"single_process_and_draw_interval": drawn_primitive_sample_count > 1 and drawn_current_process - drawn_primitive_previous_process == 1 and drawn_current_drawn - drawn_primitive_previous_drawn == 1,
					"counter_delta_valid": drawn_delta["counter_delta_valid"],
					"flow_delta": drawn_delta["flow_delta"],
					"screen_delta": drawn_delta["screen_delta"],
					"poll_outcome_count_delta": drawn_delta["poll_outcome_count_delta"],
					"owner_delta": drawn_delta["owner_delta"],
					"kernel_delta": drawn_delta["kernel_delta"],
					"worker_enabled_after_draw": bool(_flow.get("_v076_map_worker_candidate_enabled")),
					"projection_capture_active_after_draw": bool(_flow.get("_v076_projection_capture_active")),
					"pending_tick_after_draw": int(_flow.get("_v076_ai_pending_tick")),
					"private_waiting_for_plan_after_draw": bool(_flow.get("_v076_private_waiting_for_plan")),
					"render_setup_cpu_msec": float(RenderingServer.call("get_frame_setup_time_cpu")) if drawn_primitive_setup_supported else -1.0,
				}
				if drawn_primitive_rows.size() < DRAWN_PRIMITIVE_ROW_LIMIT:
					drawn_primitive_rows.append(drawn_row)
				elif drawn_interval_usec > drawn_primitive_max_interval_usec:
					# Preserve the largest interval even after the fixed row limit.
					drawn_primitive_rows[DRAWN_PRIMITIVE_ROW_LIMIT - 1] = drawn_row
				drawn_primitive_max_interval_usec = maxi(drawn_primitive_max_interval_usec, drawn_interval_usec)
			# No raw Dictionary reference, snapshot or actor data is retained.
			drawn_primitive_previous = drawn_current
			drawn_primitive_previous_usec = drawn_probe_started_usec
			drawn_primitive_previous_process = drawn_current_process
			drawn_primitive_previous_drawn = drawn_current_drawn
			var drawn_probe_usec: int = Time.get_ticks_usec() - drawn_probe_started_usec
			drawn_primitive_total_usec += drawn_probe_usec
			drawn_primitive_max_usec = maxi(drawn_primitive_max_usec, drawn_probe_usec)
		# Keep compression and disk IO out of the actual attack timeline. Bound
		# retained images; slow receipts still get samples and a real completion.
		if captured_images.size() >= 80:
			skipped_render_count += 1
			if skipped_render_count % 6 != 0:
				continue
		if captured_images.size() >= 120 and int(_finish_counts.get(receipt_id, 0)) != 1:
			continue
		var _test_thin_sample_started_usec := Time.get_ticks_usec()
		var now_msec := Time.get_ticks_msec()
		var engine_frame_counters := _capture_engine_frame_counters()
		frame_timings.append({"engine_frame_counters": engine_frame_counters, "elapsed_msec": now_msec - start_msec, "frame_interval_msec": now_msec - previous_draw_msec})
		previous_draw_msec = now_msec
		var image: Image
		if not _no_frame_readback:
			image = root.get_texture().get_image()
			if image == null or image.is_empty():
				_fail("headed frame is empty for actual receipt %s" % receipt_id)
				break
		var path := "%s/frame-%06d.png" % [directory, frames.size()]
		var elapsed := Time.get_ticks_msec() - start_msec
		frames.append({"path": "" if _no_frame_readback else path, "elapsed_msec": elapsed, "width": root.size.x, "height": root.size.y, "pixels_captured": not _no_frame_readback})
		if image != null:
			captured_images.append(image)
		var _test_thin_sample_usec := Time.get_ticks_usec() - _test_thin_sample_started_usec
		_test_thin_sampler_total_usec += _test_thin_sample_usec
		_test_thin_sampler_max_usec = maxi(_test_thin_sampler_max_usec, _test_thin_sample_usec)
		if elapsed >= CAPTURE_DURATION_MS and frames.size() >= 2 and int(_finish_counts.get(receipt_id, 0)) == 1:
			break
	var duration := Time.get_ticks_msec() - start_msec
	var engine_frame_counters_end := _capture_engine_frame_counters()
	var engine_frame_counters_delta := {"frames_drawn": int(engine_frame_counters_end["frames_drawn"]) - int(engine_frame_counters_begin["frames_drawn"]), "process_frames": int(engine_frame_counters_end["process_frames"]) - int(engine_frame_counters_begin["process_frames"]), "physics_frames": int(engine_frame_counters_end["physics_frames"]) - int(engine_frame_counters_begin["physics_frames"])}
	_test_thin_sampling_active = false
	var pending_tick_after: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
	var widget_after: Dictionary = _repeat_widget_counters()
	var _test_thin_guard_after := _test_thin_authority_guard("after")
	sampled_windows.append(_window_observation(receipt_id, duration))
	var finish_count := int(_finish_counts.get(receipt_id, 0))
	for frame_index in range(captured_images.size()):
		if captured_images[frame_index].save_png(str(frames[frame_index]["path"])) != OK:
			_fail("cannot save natural headed frame %s" % str(frames[frame_index]["path"]))
	captured_images.clear()
	var visible_sample_count := 0
	for sample in sampled_windows:
		if bool(sample.get("visible", false)):
			visible_sample_count += 1
	if frames.size() < 2:
		_fail("natural attack produced fewer than two rendered frames")
	if visible_sample_count == 0:
		_fail("actual attack window was not visible during its captured episode")
	if finish_count != 1:
		_fail("actual attack must finish exactly once; %s count=%d" % [receipt_id, finish_count])
	var flow_timing_after := _flow.call("combat_frame_performance_snapshot") as Dictionary
	var projection_timing_after := _runtime.call("combat_projection_performance_snapshot") as Dictionary
	var screen_section_timing_after := _profile_screen_section_counters()
	var ui_timing_after := _screen.call("combat_ui_performance_snapshot") as Dictionary
	var flow_delta := _profile_counter_delta(flow_timing_before, flow_timing_after)
	var owner_delta := _profile_counter_delta(projection_timing_before, projection_timing_after)
	var screen_delta := _profile_counter_delta(screen_section_timing_before, screen_section_timing_after)
	var episode := {
		"pending_tick_before_outside_timer": pending_tick_before,
		"pending_tick_after_outside_timer": pending_tick_after,
		"widget_repeat_before_outside_timer": widget_before,
		"widget_repeat_after_outside_timer": widget_after,
		"resolved_army_stage_visible_before_baseline": army_visible_capture and not army_visible_start.is_empty(),
		"resolved_army_initial_window": army_visible_start,
		"kernel_complete_success_validation": {"flag": OS.get_environment("V076_KERNEL_COMPLETE_SUCCESS_VALIDATION"), "before": success_validation_before, "after": load("res://scripts/v076/simulation/v076_authority_success_validator.gd").call("snapshot")},
		"native_prepare_local_reads_flag": OS.get_environment("V076_NATIVE_PREPARE_LOCAL_READS"),
		"native_prepare_local_full_hash_flag": OS.get_environment("V076_NATIVE_PREPARE_LOCAL_FULL_HASH"),
		"bounded_public_rail_render": {"flag": OS.get_environment("V076_BOUNDED_PUBLIC_RAIL_RENDER"), "before_outside_timer": bounded_ui_before, "after_outside_timer": _test_bounded_ui_scalars()},
		"detail_close_prefilter": (load("res://scripts/ui/v076/v076_readable_card_detail.gd").call("close_prefilter_snapshot") as Dictionary),
		"kernel_command_hash_chain_flag": OS.get_environment("V076_KERNEL_COMMAND_HASH_CHAIN_REUSE"),
		"kernel_command_hash_chain_actual_hits": int((_flow.get("_v076_kernel") as Node).get("_v076_command_hash_chain_reuse_count")),
		"monster_single_card_batch_flag": OS.get_environment("V076_MONSTER_SINGLE_CARD_PREBIND_BATCH"),
		"monster_single_card_batch_actual_calls": int((_runtime.get("_combat_owner") as Node).get("_v076_single_card_batch_preview_count")),
		"ordinal": ordinal,
		"sampling_profile": DRAWN_PRIMITIVE_PROFILE_MODE if _drawn_primitive_enabled else THIN_PROFILE_MODE,
		"no_perframe_world_debug_or_profile_merges": true,
		"perframe_ledger_observer_suspended_during_sample": true,
		"sampler_total_usec": _test_thin_sampler_total_usec,
		"sampler_max_usec": _test_thin_sampler_max_usec,
		"authority_guard_before_outside_timing": _test_thin_guard_before,
		"authority_guard_after_outside_timing": _test_thin_guard_after,
		"visibility_samples_only_outside_timing": true,
		"natural_gameplay": true,
		"event_kind": kind,
		"actual_public_cue": cue,
		"receipt_id": receipt_id,
		"directory": directory,
		"duration_msec": duration,
		"engine_frame_counters_begin": engine_frame_counters_begin,
		"engine_frame_counters_end": engine_frame_counters_end,
		"engine_frame_counters_delta": engine_frame_counters_delta,
		"engine_frame_counter_scope": "Absolute Engine counters after the identical process_frame + post_draw await. Begin/end exclude all endpoint authority/timing/visibility reads. Frame_count remains retained sample count; Engine delta is the actual frame count.",
		"completion_wait_timeout_msec": EPISODE_TIMEOUT_MS,
		"png_encoding_after_capture": true,
		"capture_mode": "NO_FRAME_READBACK" if _no_frame_readback else "ACTUAL_VIEWPORT_IMAGE_READBACK",
		"pixel_capture_count": 0 if _no_frame_readback else frames.size(),
		"frame_timings": frame_timings,
		"ui_timing_before": ui_timing_before,
		"flow_timing_before": flow_timing_before,
		"flow_timing_after": flow_timing_after,
		"projection_timing_before": projection_timing_before,
		"projection_timing_after": projection_timing_after,
		"ui_timing_after": ui_timing_after,
		"screen_section_timing_before": screen_section_timing_before,
		"screen_section_timing_after": screen_section_timing_after,
		"screen_section_timing_delta": screen_delta,
		"flow_timing_delta": flow_delta,
		"projection_timing_delta": owner_delta,
		"timing_scope_notes": {
			"screen_sections": "Eight disjoint V074 inherited apply_snapshot sections. apply_snapshot_total is inclusive. V075 final audit and outer wrapper are outside that inherited total.",
			"flow_projection_observers": "Synchronous production projection_changed.emit; includes UI and any other connected consumers.",
			"composition_debug_during_projection": "Only existing debug getters actually called inside projection observer scope. Global periodic audit debug calls are recorded separately.",
			"owner_emit_remainder": "Existing local_state_emit_excluding_player_snapshot is inclusive of observers, invalidation and parent overhead; it is not pure Owner CPU.",
			"counter_max": "Delta reports lifetime max_after, not a fabricated maximum within this episode. Before/after tables and frame rows remain inspectable.",
			"no_double_count": "Runtime consume contains emit; emit contains Player snapshot and Flow observer; observer contains inherited Screen and debug calls. Do not add nested groups or subtract global periodic audit time as if all of it were inside observer.",
		},
		"frame_count": frames.size(),
		"mean_capture_fps": float(frames.size()) * 1000.0 / maxf(1.0, float(duration)),
		"frames": frames,
		"visible_window_sample_count": visible_sample_count,
		"window_samples": sampled_windows,
		"animation_finish_count": finish_count,
		"animation_finish_evidence": _finish_evidence.get(receipt_id, {}),
	}
	if _drawn_primitive_enabled:
		episode["drawn_frame_primitive_diagnostic"] = {
			"schema": "V076DrawnFramePrimitiveDeltaDiagnosticV2",
			"enabled": true, "fps_acceptance": false,
			"flow_publication_phase_timers_enabled": bool(_flow.get("_v076_boundary_leaf_profile_enabled")),
			"threshold_usec": DRAWN_PRIMITIVE_LONG_USEC,
			"row_limit": DRAWN_PRIMITIVE_ROW_LIMIT,
			"sample_count": drawn_primitive_sample_count,
			"long_interval_count": drawn_primitive_long_count,
			"retained_long_interval_count": drawn_primitive_rows.size(),
			"omitted_long_interval_count": drawn_primitive_long_count - drawn_primitive_rows.size(),
			"invalid_retained_or_observed_long_interval_count": drawn_primitive_invalid_count,
			"max_long_interval_usec": drawn_primitive_max_interval_usec,
			"probe_total_usec": drawn_primitive_total_usec,
			"probe_max_usec": drawn_primitive_max_usec,
			"render_setup_cpu_supported": drawn_primitive_setup_supported,
			"viewport_render_measurement_enabled_by_driver": false,
			"raw_private_identity_or_authority_snapshots_recorded": false,
			"scope": "Fixed eighteen count/time pairs plus four poll outcome counts between successive post_draw boundaries. First interval begins at the episode baseline and is partial. Multiple-frame gaps are intervals, not one attributed process frame. Counter resets/missing fields mark invalid; negative differences remain inspectable.",
			"nesting": "kernel_advance includes matching tick_callback work; pending resume callbacks can occur outside kernel_advance. projection_observers can be inside a callback or a later FIFO-drain frame. Screen total includes central_session and parent_apply. The four optional FIFO/publication phase counters are disjoint scopes around a captured publication and use SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE; observer is separate. Four zero-time poll outcome counters classify ready-worker, ready-synchronous-fallback, pending and invalid. Worker-enabled alone does not establish the outcome. Do not add kernel/callback/observer/Screen nested groups or label their subtraction as unexplained CPU.",
			"render_scope": "RenderingServer CPU setup milliseconds shared across viewports; no viewport measurement, GPU, script-process or whole-frame claim. Zero does not establish absence of GPU or presentation delay.",
			"flag_scope": "Flags are primitives observed after draw; they do not reconstruct transient state within the preceding interval.",
			"owner_scope": "local_state_emit includes player_snapshot and synchronous observers. Its excluding_player_snapshot row still includes observers/transport. ai_acquire_super_authority includes original authorization/commit and local publication. ai_legacy_queue_total on the pending cursor records completed-actor cumulative CPU across multiple earlier steps; its delta is a completion metric, not CPU executed in this frame. Never add these nested or cumulative groups to wall time.",
			"sampling_overhead_scope": "Probe overhead measures fixed reads and retained-row construction only. It is included in the next wall interval. Original sampler timings remain separate; enabled mode is diagnostic and cannot serve as matched FPS acceptance.",
			"long_intervals": drawn_primitive_rows,
		}
	_episodes.append(episode)
	_write_json_evidence("%s/episode.json" % directory, episode)
	# Retain recorded real receipts for the subsequent view lifecycle checks.
	var current_records := _surface.get("_combat_observatory_windows") as Dictionary
	var current_record := current_records.get(receipt_id, {}) as Dictionary
	_test_window_lifecycle_probe("post_episode_before_selection")
	for key: String in ["panel", "attack_stage"]:
		var watched: Node = current_record.get(key) as Node
		if is_instance_valid(watched):
			var callback := Callable(self, "_test_window_node_exiting").bind(receipt_id, key, watched.get_instance_id())
			if not watched.tree_exiting.is_connected(callback):
				watched.tree_exiting.connect(callback, CONNECT_ONE_SHOT)
	var retained_panel: Variant = current_record.get("panel")
	var retained_stage: Variant = current_record.get("attack_stage")
	var select_button := current_record.get("select_button") as Button
	var selected_by_pointer: bool = false
	if is_instance_valid(select_button):
		selected_by_pointer = await _click_button(select_button, "natural_attack_select_recorded_window")
	current_record = (_surface.get("_combat_observatory_windows") as Dictionary).get(receipt_id, {}) as Dictionary
	var selected_exact: bool = selected_by_pointer and str(_surface.get("_active_combat_observatory_receipt_id")) == receipt_id and is_same(retained_panel, current_record.get("panel")) and is_same(retained_stage, current_record.get("attack_stage"))
	var pin := current_record.get("pin_button") as Button
	var pinned_by_pointer: bool = is_instance_valid(pin) and pin.button_pressed and bool(current_record.get("pinned", false))
	if selected_exact and is_instance_valid(pin) and not pin.button_pressed:
		pinned_by_pointer = await _click_button(pin, "natural_attack_pin_recorded_window")
	current_record = (_surface.get("_combat_observatory_windows") as Dictionary).get(receipt_id, {}) as Dictionary
	if not selected_exact or not pinned_by_pointer or not bool(current_record.get("pinned", false)) or not is_instance_valid(pin) or not pin.button_pressed or not is_same(retained_panel, current_record.get("panel")) or not is_same(retained_stage, current_record.get("attack_stage")):
		var reason: String = "recorded natural window selection/pin must receive actual pointer and retain exact panel/stage: %s" % receipt_id
		if OS.get_environment("V076_NATURAL_DEFER_VIEW_FAILURE_TO_FINISH") == "1":
			# Diagnostic-only: continue real inputs/attack measurements. The same
			# failure is emitted at finish and the overall run remains FAIL.
			_test_deferred_view_failures.append(reason)
		else:
			_fail(reason)
	_capture_running = false
	print("V076_NATURAL_COMBAT_CAPTURE_EPISODE|ordinal=%d|kind=%s|receipt=%s|frames=%d|finish_count=%d" % [ordinal, kind, receipt_id, frames.size(), finish_count])



# Read eighteen fixed count/time pairs and four outcome counts; retain no raw map.
func _test_drawn_primitive_totals() -> PackedInt64Array:
	var result: PackedInt64Array = PackedInt64Array()
	var flow_variant: Variant = _flow.get("_combat_frame_performance")
	var screen_variant: Variant = _screen.get("_v076_projection_section_timings")
	for raw_variant: Variant in [flow_variant, screen_variant]:
		var section_names: Array = DRAWN_PRIMITIVE_FLOW_SECTIONS if result.is_empty() else DRAWN_PRIMITIVE_SCREEN_SECTIONS
		for section_variant: Variant in section_names:
			if not (raw_variant is Dictionary):
				result.append(-1)
				result.append(-1)
				continue
			var raw: Dictionary = raw_variant as Dictionary
			var row_variant: Variant = raw.get(str(section_variant), null)
			# Screen creates each section on its first call; absence means zero.
			if row_variant == null and result.size() >= 14:
				result.append(0)
				result.append(0)
				continue
			if not (row_variant is Dictionary):
				result.append(-1)
				result.append(-1)
				continue
			var row: Dictionary = row_variant as Dictionary
			var count_variant: Variant = row.get("count", null)
			var total_variant: Variant = row.get("total_usec", null)
			result.append(int(count_variant) if typeof(count_variant) == TYPE_INT else -1)
			result.append(int(total_variant) if typeof(total_variant) == TYPE_INT else -1)
	for counter_variant: Variant in DRAWN_PRIMITIVE_POLL_COUNTERS:
		var outcome_count: int = -1
		if flow_variant is Dictionary:
			var outcome_variant: Variant = (flow_variant as Dictionary).get(str(counter_variant), null)
			if outcome_variant is Dictionary:
				var count_variant: Variant = (outcome_variant as Dictionary).get("count", null)
				if typeof(count_variant) == TYPE_INT:
					outcome_count = int(count_variant)
		result.append(outcome_count)
	var owner_performance_variant: Variant = _runtime.get("_combat_projection_performance")
	for owner_section_variant: Variant in DRAWN_PRIMITIVE_OWNER_SECTIONS:
		var owner_count: int = -1
		var owner_time: int = -1
		if owner_performance_variant is Dictionary:
			var owner_row_variant: Variant = (owner_performance_variant as Dictionary).get(str(owner_section_variant), null)
			if owner_row_variant is Dictionary:
				var owner_row: Dictionary = owner_row_variant as Dictionary
				var owner_count_variant: Variant = owner_row.get("count", null)
				var owner_time_variant: Variant = owner_row.get("total_usec", null)
				if typeof(owner_count_variant) == TYPE_INT and typeof(owner_time_variant) == TYPE_INT:
					owner_count = int(owner_count_variant)
					owner_time = int(owner_time_variant)
		result.append(owner_count)
		result.append(owner_time)
	var kernel: Node = _flow.get("_v076_kernel") as Node
	var kernel_performance: Variant = kernel.get("_v076_tick_primitive_performance") if is_instance_valid(kernel) else null
	for section in DRAWN_PRIMITIVE_KERNEL_SECTIONS:
		var count := -1
		var elapsed := -1
		if kernel_performance is Dictionary:
			var row: Variant = kernel_performance.get(section)
			if row is Dictionary and typeof(row.get("count")) == TYPE_INT and typeof(row.get("total_usec")) == TYPE_INT:
				count = row.count
				elapsed = row.total_usec
		result.append(count)
		result.append(elapsed)
	return result

func _test_drawn_primitive_delta(previous: PackedInt64Array, current: PackedInt64Array) -> Dictionary:
	var result: Dictionary = {"counter_delta_valid": previous.size() == 40 and current.size() == 40, "flow_delta": {}, "screen_delta": {}, "poll_outcome_count_delta": {}, "owner_delta": {}}
	if not bool(result["counter_delta_valid"]):
		return result
	var offset: int = 0
	for group: String in ["flow_delta", "screen_delta"]:
		var section_names: Array = DRAWN_PRIMITIVE_FLOW_SECTIONS if offset == 0 else DRAWN_PRIMITIVE_SCREEN_SECTIONS
		var group_delta: Dictionary = {}
		for section_variant: Variant in section_names:
			var count_delta: int = current[offset] - previous[offset]
			var time_delta: int = current[offset + 1] - previous[offset + 1]
			if previous[offset] < 0 or previous[offset + 1] < 0 or current[offset] < 0 or current[offset + 1] < 0 or count_delta < 0 or time_delta < 0:
				result["counter_delta_valid"] = false
			group_delta[str(section_variant)] = {"count": count_delta, "total_usec": time_delta}
			offset += 2
		result[group] = group_delta
	var outcome_delta: Dictionary = {}
	for counter_variant: Variant in DRAWN_PRIMITIVE_POLL_COUNTERS:
		var outcome_count_delta: int = current[offset] - previous[offset]
		if previous[offset] < 0 or current[offset] < 0 or outcome_count_delta < 0:
			result["counter_delta_valid"] = false
		outcome_delta[str(counter_variant)] = outcome_count_delta
		offset += 1
	result["poll_outcome_count_delta"] = outcome_delta
	var owner_delta: Dictionary = {}
	for owner_section_variant: Variant in DRAWN_PRIMITIVE_OWNER_SECTIONS:
		var owner_count_delta: int = current[offset] - previous[offset]
		var owner_time_delta: int = current[offset + 1] - previous[offset + 1]
		if previous[offset] < 0 or previous[offset + 1] < 0 or current[offset] < 0 or current[offset + 1] < 0 or owner_count_delta < 0 or owner_time_delta < 0:
			result["counter_delta_valid"] = false
		owner_delta[str(owner_section_variant)] = {"count": owner_count_delta, "total_usec": owner_time_delta}
		offset += 2
	result["owner_delta"] = owner_delta
	var kernel_delta: Dictionary = {}
	for section in DRAWN_PRIMITIVE_KERNEL_SECTIONS:
		var count_delta := current[offset] - previous[offset]
		var time_delta := current[offset + 1] - previous[offset + 1]
		if previous[offset] < 0 or previous[offset + 1] < 0 or current[offset] < 0 or current[offset + 1] < 0 or count_delta < 0 or time_delta < 0:
			result["counter_delta_valid"] = false
		kernel_delta[section] = {"count": count_delta, "total_usec": time_delta}
		offset += 2
	result["kernel_delta"] = kernel_delta
	return result


func _finish() -> void:
	for failure: String in _test_deferred_view_failures:
		super._fail(failure)
	if not _finished and not _first_match_human_gate_frozen and _human_observer_ready:
		await _freeze_first_match_human_gate("human_chain_final_official_ack_and_fifo")
	if not _finished and _first_match_human_gate_frozen:
		_write_json_evidence("%s/human-chain.json" % _capture_root, _first_match_human_gate)
		if _first_match_human_gate.get("status") != "PASS":
			_fail("HUMAN_CHAIN_REQUIRED: " + JSON.stringify(_first_match_human_gate.get("failures", [])))
	if not _finished and not _capture_root.is_empty() and _capture_root.to_lower().begins_with("e:/"):
		_write_json_evidence("%s/thin-sampler-profile.json" % _capture_root, {
			"schema": "V076NaturalThinEngineSamplerV1",
			"profile_mode": DRAWN_PRIMITIVE_PROFILE_MODE if _drawn_primitive_enabled else THIN_PROFILE_MODE,
			"source_bindings": THIN_SOURCE_BINDINGS,
			"no_frame_readback_required": true,
			"perframe_profile_merge_calls": 0,
			"perframe_authority_debug_calls": 0,
			"perframe_ledger_suspended_during_episode": true,
			"same_natural_inputs_and_double_await": false,
			"same_episode_double_await_preserved": true,
			"test_input_defer_enabled": _test_input_defer_enabled,
			"test_input_defer_wait_count": _test_input_defer_wait_count,
			"test_input_defer_wait_frames": _test_input_defer_wait_frames,
			"test_input_defer_wait_total_usec": _test_input_defer_wait_total_usec,
			"test_input_defer_wait_max_usec": _test_input_defer_wait_max_usec,
			"test_input_wait_uses_original_deadlines": true,
			"test_input_timing_changed_not_same_FPS": _test_input_defer_enabled,
			"strategy_version": "HUMAN_NATURAL_V5_SPARE_STARTER_DBG_CAPACITY",
			"scenario_local_strategy": HUMAN_NATURAL_STRATEGY_V5,
			"wall_timeout_msec": HUMAN_NATURAL_WALL_TIMEOUT_MS,
			"wall_timeout_scope": "original human normal-action loop; inherited episode/ACK/recovery completion bounds remain explicit",
			"matched_same_input_fps_comparison": false,
			"original_human_gate_frozen_before_scene_replacement": _first_match_human_gate_frozen,
			"visibility_first_last_only_outside_timer": true,
			"facility_lifecycle_trace_mode": "bounded_opt_in_read_only_not_performance_comparison",
			"facility_lifecycle_trace_enabled": OS.get_environment("V076_FACILITY_LIFECYCLE_TRACE") == "1",
			"parallel_load": "functional_diagnostic_run_with_own_hidden_editor_resident; other_projects_may_run; not_exclusive_performance",
			"visual_acceptance": false,
			"latest_source_full_five_gate_matrix_rerun": false,
		})
	await super._finish()

func _midrun_checkpoint_if_phase_or_batch_changed() -> void:
	if not _midrun_checkpoint_enabled or not _midrun_facility_trace_requested or _first_match_human_gate_frozen:
		return
	if _capture_running or _test_thin_sampling_active:
		_midrun_checkpoint_unobserved_capture_interval = true
		return # No getter, JSON work or disk IO in an attack capture window.
	if not is_instance_valid(_runtime) or not is_instance_valid(_screen) or not is_instance_valid(_flow):
		return
	var phase: String = str(_runtime.get("_phase"))
	var batch: int = int(_runtime.get("_batch_number"))
	if phase == _midrun_checkpoint_last_phase and batch == _midrun_checkpoint_last_batch:
		return
	_midrun_checkpoint_last_phase = phase
	_midrun_checkpoint_last_batch = batch
	if _midrun_checkpoint_attempt_count >= MIDRUN_CHECKPOINT_LIMIT:
		_midrun_checkpoint_suppressed_change_count += 1
		if _midrun_checkpoint_suppressed_change_count == 1:
			print("V076_NATURAL_MIDRUN_CHECKPOINT_LIMIT|limit=%d|phase=%s|batch=%d|later_states=NOT_OBSERVED" % [MIDRUN_CHECKPOINT_LIMIT, phase, batch])
		return
	_midrun_checkpoint_attempt_count += 1 # Reserve at most 32 unique writes, including failures.
	var ordinal: int = _midrun_checkpoint_attempt_count
	var map_trace: Dictionary = {}
	var observer_reason: String = ""
	if _screen.has_method("_combat_map_view"):
		var map_view: Object = _screen.call("_combat_map_view") as Object
		if is_instance_valid(map_view) and map_view.has_method("facility_lifecycle_trace_snapshot"):
			var trace_value: Variant = map_view.call("facility_lifecycle_trace_snapshot", MIDRUN_FACILITY_TRACE_ROW_LIMIT)
			if trace_value is Dictionary:
				map_trace = trace_value as Dictionary
			else:
				observer_reason = "MAP_TRACE_RETURN_NOT_DICTIONARY"
		else:
			observer_reason = "LIVE_MAP_TRACE_API_NOT_AVAILABLE"
	else:
		observer_reason = "SCREEN_COMBAT_MAP_VIEW_API_NOT_AVAILABLE"
	if observer_reason.is_empty() and not bool(map_trace.get("enabled", false)):
		observer_reason = "MAP_TRACE_ENV_REQUESTED_BUT_DISABLED"
	var pending: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
	var publication: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary
	var checkpoint: Dictionary = {
		"schema": "V076NaturalPhaseBatchMidrunCheckpointV1",
		"diagnostic_only": true,
		"baseline_driver_sha256": "0B27A3B9550D47EDFD00EFBE2EE7D01FC3BFC681B303B6B542A0EB6439A711FC",
		"checkpoint_ordinal": ordinal, "checkpoint_limit": MIDRUN_CHECKPOINT_LIMIT,
		"wall_msec": Time.get_ticks_msec() - _started_msec,
		"process_frame": Engine.get_process_frames(),
		"runtime_phase": phase, "runtime_batch": batch,
		"runtime_match_id": str(_runtime.get("_match_id")),
		"observed_transition_scope": "MAIN_LOOP_PHASE_BATCH_ONLY; intermediate await phases NOT_OBSERVED",
		"capture_interval_since_previous_checkpoint": "NOT_OBSERVED" if _midrun_checkpoint_unobserved_capture_interval else "NO_CAPTURE_INTERVAL_SKIPPED",
		"recorded_episode_count": _episodes.size(),
		"original_input_trace_count": _input_trace.size(),
		"original_application_receipt_count": _receipt_trace.size(),
		"original_failures_preserved": _failures.duplicate(),
		"official_pending_observation": pending,
		"publication_observation": publication,
		"facility_lifecycle_trace": map_trace,
		"facility_trace_max_rows_requested": MIDRUN_FACILITY_TRACE_ROW_LIMIT,
		"facility_observer_reason": observer_reason,
		"prior_checkpoint_write_count": _midrun_checkpoint_write_count,
		"prior_checkpoint_write_failure_count": _midrun_checkpoint_write_failure_count,
		"suppressed_transition_count": _midrun_checkpoint_suppressed_change_count,
		"raw_receipt_ids_preserved": true,
		"authority_or_playback_writes": false,
		"ack_or_queue_consumption": false,
		"baseline_rules_inputs_and_30_second_gates_unchanged": true,
		"exclusive_performance_comparison": false,
	}
	_midrun_checkpoint_unobserved_capture_interval = false
	var written: bool = _midrun_write_atomic_checkpoint(ordinal, checkpoint)
	if written:
		_midrun_checkpoint_write_count += 1
	else:
		_midrun_checkpoint_write_failure_count += 1
	print("V076_NATURAL_MIDRUN_CHECKPOINT|status=%s|ordinal=%d|phase=%s|batch=%d|observer_reason=%s" % ["WRITTEN" if written else "DIAGNOSTIC_WRITE_FAIL", ordinal, phase, batch, observer_reason])


func _midrun_write_atomic_checkpoint(ordinal: int, checkpoint: Dictionary) -> bool:
	if _capture_root.is_empty() or not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/"):
		return false
	var directory: String = "%s/midrun-checkpoints" % _capture_root
	var directory_error: Error = DirAccess.make_dir_recursive_absolute(directory)
	if directory_error not in [OK, ERR_ALREADY_EXISTS]:
		return false
	var path: String = "%s/checkpoint-%02d.json" % [directory, ordinal]
	var temporary: String = path + ".tmp"
	if FileAccess.file_exists(path) or FileAccess.file_exists(temporary):
		return false # Preserve any previous attempt; never overwrite or delete its evidence.
	var output: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if output == null:
		return false
	output.store_string(JSON.stringify(_json_safe(checkpoint), "\t") + "\n")
	output.flush()
	var write_error: Error = output.get_error()
	output.close()
	if write_error != OK:
		return false # An incomplete .tmp is retained separately, never called a complete checkpoint.
	return DirAccess.rename_absolute(temporary, path) == OK


func _repeat_widget_counters() -> Dictionary:
	var widget: Node = _screen.get("_central_public_action_arrangement") as Node
	if is_instance_valid(widget) and widget.has_method("repeat_projection_performance_snapshot"):
		return widget.call("repeat_projection_performance_snapshot") as Dictionary
	return {}
# Original legal selection, fees, target and confirm actions are inherited.
# A transport DTO has no accepted result. Wait for the real official UI feedback
# instead of the old synchronous harness cancelling it after two render frames.
func _try_buy_visible_track_card(batch: int, allow_supply_purchase: bool) -> bool:
	var deadline := Time.get_ticks_msec() + 90000
	while is_instance_valid(_flow) and (_test_input_capture_must_defer("natural_legal_purchase_getter") or int(_flow.get("_v076_ai_pending_tick")) > 0 or bool(_flow.call("_v076_projection_barrier_active"))):
		if Time.get_ticks_msec() >= deadline:
			_fail("natural legal purchase waits for pending Tick and publication timeout")
			return false
		await process_frame
	return await super._try_buy_visible_track_card(batch, allow_supply_purchase)

func _await_official_input_completion(purpose: String) -> bool:
	var deadline := Time.get_ticks_msec() + 90000
	if _test_starter_ack_deadline_msec > 0:
		deadline = mini(deadline, _test_starter_ack_deadline_msec)
	while is_instance_valid(_screen) and is_instance_valid(_flow):
		if _test_input_capture_must_defer(purpose):
			if Time.get_ticks_msec() >= deadline:
				_fail("natural official input ACK/publication timeout: " + purpose)
				return false
			await process_frame
			continue
		var contexts: Dictionary = _screen.get("_v076_buffered_action_context_by_intent") as Dictionary
		var pending: bool = not contexts.is_empty() or int(_flow.get("_v076_ai_pending_tick")) > 0 or bool(_flow.call("_v076_projection_barrier_active"))
		if not pending:
			if _human_observer_ready:
				_human_observer.record_post_ack_boundary(purpose)
			return true
		if Time.get_ticks_msec() >= deadline:
			_fail("natural official input ACK/publication timeout: " + purpose)
			return false
		await process_frame
	return false

func _click_card_control(card: Control, purpose: String) -> void:
	if _test_input_defer_enabled:
		await _test_capture_gated_card_click(card, purpose)
	else:
		await super._click_card_control(card, purpose)
	await _await_official_input_completion(purpose)

func _click_button(button: Button, purpose: String) -> bool:
	var clicked: bool = false
	if _test_input_defer_enabled or _test_starter_ack_deadline_msec > 0:
		clicked = await _test_capture_gated_button_click(button, purpose)
	else:
		clicked = await super._click_button(button, purpose)
	return clicked and await _await_official_input_completion(purpose)

func _test_input_capture_must_defer(purpose: String) -> bool:
	if not _test_input_defer_enabled or not _capture_running:
		return false
	# The existing pin action is issued by _capture_episode only after timer end.
	# Holding that view-only action on _capture_running would self-deadlock.
	if purpose in ["natural_attack_select_recorded_window", "natural_attack_pin_recorded_window"] and not _test_thin_sampling_active:
		return false
	return true

func _test_wait_capture_input_idle(purpose: String) -> bool:
	if _test_starter_ack_deadline_msec > 0 and Time.get_ticks_msec() >= _test_starter_ack_deadline_msec:
		_fail("starter confirm exceeded its original shared deadline: " + purpose)
		return false
	if not _test_input_capture_must_defer(purpose):
		return true
	var started_usec: int = Time.get_ticks_usec()
	_test_input_defer_wait_count += 1
	while _test_input_capture_must_defer(purpose):
		# Reuse the original whole loop deadline; Starter retries also share 90s.
		var original_deadline: int = mini(_deadline_msec, _test_starter_ack_deadline_msec) if _test_starter_ack_deadline_msec > 0 else _deadline_msec
		if Time.get_ticks_msec() >= original_deadline:
			_fail("natural input deferred beyond original loop deadline: " + purpose)
			return false
		_test_input_defer_wait_frames += 1
		await process_frame
	var elapsed_usec: int = Time.get_ticks_usec() - started_usec
	_test_input_defer_wait_total_usec += elapsed_usec
	_test_input_defer_wait_max_usec = maxi(_test_input_defer_wait_max_usec, elapsed_usec)
	return true

func _test_capture_gated_card_click(card: Control, purpose: String) -> void:
	if not await _test_wait_capture_input_idle(purpose):
		return
	if card == null or not is_instance_valid(card) or not _control_on_screen(card):
		return
	var rect := card.get_global_rect()
	var node_path := str(card.get_path())
	var center := rect.get_center()
	_push_mouse_motion(center, Vector2.ZERO)
	await process_frame
	if not await _test_wait_capture_input_idle(purpose):
		return
	if not is_instance_valid(card) or not _control_on_screen(card) or not card.get_global_rect().has_point(center):
		return
	_push_mouse_button(center, true)
	await process_frame
	_push_mouse_button(center, false)
	await _frames(2)
	_input_trace.append({"purpose": purpose, "node_path": node_path, "rendered_rect": _json_safe(rect), "position": _json_safe(center), "separate_frame_motion_press_release": true})

## Opt-in Hidden child-viewport GUI functionality only. Parent topmost routing,
## OS focus and physical occlusion are explicitly outside this evidence.
func _test_owned_embedded_view_pointer(button: Button, purpose: String) -> Window:
	if OS.get_environment("V076_TEST_OWNED_EMBEDDED_VIEW_GUI") != "1" or purpose not in ["natural_attack_select_recorded_window", "natural_attack_pin_recorded_window"]:
		return null
	var expected_field: String = "select_button" if purpose == "natural_attack_select_recorded_window" else "pin_button"
	for record: Dictionary in (_surface.get("_combat_observatory_windows") as Dictionary).values():
		if not is_same(record.get(expected_field), button):
			continue
		var popup: Window = record.get("popup_window") as Window
		if is_instance_valid(popup) and is_same(popup, button.get_viewport()) and popup != root and popup.visible and popup.is_embedded():
			return popup
	return null


func _test_capture_gated_button_click(button: Button, purpose: String) -> bool:
	if not await _test_wait_capture_input_idle(purpose):
		return false
	if button == null or not is_instance_valid(button) or not button.is_visible_in_tree() or button.disabled:
		_test_pointer_precondition_failure(button, purpose, "invalid_hidden_or_disabled")
		return false
	var rect := button.get_global_rect()
	if _surface != null and _surface.has_method("_combat_observatory_control_rect"):
		rect = _surface.call("_combat_observatory_control_rect", button)
	if not rect.has_area() or not Rect2(Vector2.ZERO, Vector2(root.size)).has_point(rect.get_center()):
		_test_pointer_precondition_failure(button, purpose, "geometry_outside_root")
		return false
	var position := rect.get_center()
	var owned_view: Window = _test_owned_embedded_view_pointer(button, purpose)
	var observed := {"pressed": false, "gui_down": 0, "gui_up": 0}
	var observe_press := func() -> void:
		observed["pressed"] = true
		observed["instant_active_receipt_id"] = str(_surface.get("_active_combat_observatory_receipt_id"))
		_test_window_lifecycle_probe("actual_pressed/" + purpose)
	button.pressed.connect(observe_press, CONNECT_ONE_SHOT)
	var observe_gui := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed: observed["gui_down"] += 1
			else: observed["gui_up"] += 1
	button.gui_input.connect(observe_gui)
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	if is_instance_valid(owned_view):
		# Embedded Window direct Motion cannot establish Control hover in 4.7.
		# Route all mouse events through the actual root embedder instead.
		owned_view.grab_focus()
		root.push_input(motion, true)
	else:
		Input.parse_input_event(motion)
	await process_frame
	if not await _test_wait_capture_input_idle(purpose):
		if is_instance_valid(button) and button.pressed.is_connected(observe_press):
			button.pressed.disconnect(observe_press)
		return false
	# Live layout may settle during a long frame. Press at the current Control
	# coordinates rather than at the earlier motion's stale location.
	if not is_instance_valid(button) or not button.is_visible_in_tree() or button.disabled:
		return false
	var press_rect := button.get_global_rect()
	if _surface != null and _surface.has_method("_combat_observatory_control_rect"):
		press_rect = _surface.call("_combat_observatory_control_rect", button)
	position = press_rect.get_center()
	if is_instance_valid(owned_view):
		var fresh_motion := InputEventMouseMotion.new()
		fresh_motion.position = position
		fresh_motion.global_position = position
		root.push_input(fresh_motion, true)
	else:
		_push_mouse_motion(position, position - rect.get_center())
	var hovered := owned_view.gui_get_hovered_control() if is_instance_valid(owned_view) else root.gui_get_hovered_control()
	var hovered_path := str(hovered.get_path()) if is_instance_valid(hovered) else ""
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.position = position
	press.global_position = position
	press.pressed = true
	if is_instance_valid(owned_view):
		press.position = button.get_global_transform_with_canvas() * (button.size * 0.5)
		owned_view.push_input(press, true)
	else:
		Input.parse_input_event(press)
	await process_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = position
	release.global_position = position
	release.pressed = false
	if is_instance_valid(owned_view):
		release.position = button.get_global_transform_with_canvas() * (button.size * 0.5) if is_instance_valid(button) else press.position
		owned_view.push_input(release, true)
	else:
		Input.parse_input_event(release)
	await _frames(2)
	if is_instance_valid(button) and button.pressed.is_connected(observe_press):
		button.pressed.disconnect(observe_press)
	if is_instance_valid(button) and button.gui_input.is_connected(observe_gui):
		button.gui_input.disconnect(observe_gui)
	_input_trace.append({
		"pointer_route": "HIDDEN_OWNED_FOCUS_ROOT_MOTION_CHILD_BUTTON_GUI" if is_instance_valid(owned_view) else "ORIGINAL_ROOT_INPUT",
		"os_focus_or_parent_occlusion_accepted": false,
		"purpose": purpose,
		"node_path": str(button.get_path()) if is_instance_valid(button) else "freed_after_pointer",
		"button_text": button.text if is_instance_valid(button) else "",
		"rendered_rect": _json_safe(rect),
		"press_rect": _json_safe(press_rect),
		"hovered_control_at_press": hovered_path,
		"position": _json_safe(position),
		"separate_frame_motion_press_release": true,
		"pressed_signal_observed": bool(observed["pressed"]),
		"active_receipt_at_pressed_callback": str(observed.get("instant_active_receipt_id", "")),
		"actual_child_hover_is_target": is_same(hovered, button),
		"embedded_window_focus_requested_for_functional_test": is_instance_valid(owned_view),
		"gui_left_down": int(observed["gui_down"]),
		"gui_left_up": int(observed["gui_up"]),
		"wall_msec": Time.get_ticks_msec() - _started_msec,
	})
	return bool(observed["pressed"])

func _run_human_natural() -> void:
	process_frame.connect(_observe_publication_ledger)
	_started_msec = Time.get_ticks_msec()
	_no_frame_readback = OS.get_environment("V076_COMBAT_NO_FRAME_READBACK") == "1"
	_deadline_msec = _started_msec + HUMAN_NATURAL_WALL_TIMEOUT_MS
	_capture_root = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.to_lower().begins_with("e:/") or not _capture_root.is_absolute_path():
		_fail("V076_COMBAT_CAPTURE_ROOT must be an absolute E: evidence directory")
		await _finish()
		return
	if DisplayServer.get_name() == "headless":
		_fail("natural animation capture requires a headed renderer")
		await _finish()
		return
	var directory_error := DirAccess.make_dir_recursive_absolute(_capture_root)
	if directory_error not in [OK, ERR_ALREADY_EXISTS]:
		_fail("cannot create the requested capture directory")
		await _finish()
		return
	root.size = TEST_VIEWPORT
	root.content_scale_size = TEST_VIEWPORT
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("real scenes/main.tscn did not load")
		await _finish()
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	_flow = _application.get_node_or_null("V075RuntimeComposition") as Node
	if _screen == null or _flow == null:
		_fail("real Main is missing its production Screen or RuntimeComposition")
		await _finish()
		return
	_runtime = _flow.get_node_or_null("V075RuntimeOwner") as Node
	_surface = _screen.find_child("CombatSurface", true, false) as Control
	if _runtime == null or _surface == null:
		_fail("real Main is missing RuntimeOwner or CombatSurface")
		await _finish()
		return
	# Fail before starting a match if the exact timing wiring is absent. Reads
	# only primitive counters; never call Flow/Owner debug to collect diagnostics.
	if not _no_frame_readback:
		_fail("projection section profile requires V076_COMBAT_NO_FRAME_READBACK=1")
		await _finish()
		return
	var screen_sections := _profile_screen_section_counters()
	var flow_sections := _flow.call("combat_frame_performance_snapshot") as Dictionary
	for section in PROFILE_REQUIRED_SCREEN_SECTIONS:
		if not screen_sections.has(section):
			_fail("missing production Screen timing section: %s" % section)
	for section in PROFILE_REQUIRED_FLOW_SECTIONS:
		if not flow_sections.has(section):
			_fail("missing production Flow timing section: %s" % section)
	if not _failures.is_empty():
		await _finish()
		return
	_flow.connect("receipt_ready", _on_application_receipt)
	_surface.connect("combat_observatory_animation_finished", _on_animation_finished)
	await _save_still("00-main-menu.png")
	if not await _start_from_normal_menu():
		await _finish()
		return
	if not await _wait_match_started(20000):
		_fail("normal New Game pointer input did not start a match")
		await _finish()
		return
	_consumer = _flow.call("combat_presentation_consumer") as Node
	if _consumer == null or not _consumer.has_signal("presentation_cue_ready"):
		_fail("production public CombatPresentationConsumer is unavailable")
		await _finish()
		return
	_consumer.connect("presentation_cue_ready", _on_public_combat_cue)
	var skip := _visible_button("CoachSkipAll")
	if skip != null:
		if not await _click_button(skip, "normal_coach_skip_all"):
			_fail("visible CoachSkipAll did not receive the pointer click")
		await _frames(6)
	await _save_still("01-normal-table.png")
	_next_drive_msec = Time.get_ticks_msec() + 1000
	while Time.get_ticks_msec() < _deadline_msec:
		await process_frame
		_record_phase()
		_midrun_checkpoint_if_phase_or_batch_changed()
		if not _failures.is_empty():
			break
		if str(_runtime.get("_phase")) == "settled" and not _capture_running:
			_input_trace.append({"kind": "normal_match_terminal_stop", "batch": int(_runtime.get("_batch_number")), "wall_msec": Time.get_ticks_msec() - _started_msec, "reason": "settled cannot produce another original-match attack"})
			break
		if _episodes.size() >= MIN_EPISODES and _has_captured_monster_duel() and not _capture_running and _human_observer.has_completed_human_chain():
			break
		if Time.get_ticks_msec() >= _next_drive_msec and not _capture_running:
			await _drive_normal_actions()
			_next_drive_msec = Time.get_ticks_msec() + 700
	_accept_new_captures = false
	if _capture_running:
		while _capture_running and Time.get_ticks_msec() < _deadline_msec + EPISODE_TIMEOUT_MS:
			await process_frame
	if _episodes.size() < MIN_EPISODES:
		_fail("%d-second natural run did not capture two separate attack episodes; observed=%d" % [HUMAN_NATURAL_WALL_TIMEOUT_MS / 1000, _episodes.size()])
	var monster_attack_count := 0
	for row in _episodes:
		if str(row.get("event_kind", "")) in ["monster_basic_attack", "monster_private_skill_resolved"]:
			monster_attack_count += 1
	if monster_attack_count == 0:
		_fail("no natural monster attack/skill episode was captured; trample and military alone do not prove a monster duel")
	await _verify_natural_window_controls()
	await _verify_post_combat_operation()
	await _finish()



func _wait_match_started(timeout_ms: int) -> bool:
	if _first_match_human_gate_frozen:
		# Recovery is a separate bounded UI check; never rebind the first observer.
		var recovery_deadline := Time.get_ticks_msec() + timeout_ms
		while is_instance_valid(_screen) and Time.get_ticks_msec() < recovery_deadline:
			if bool((_screen.get("_snapshot") as Dictionary).get("match_started", false)):
				return true
			await process_frame
		return false
	var ready: bool = await super._wait_match_started(timeout_ms)
	if ready and not _human_observer_ready:
		_human_observer_ready = _human_observer.bind(self)
		if not _human_observer_ready:
			_fail("human observer cannot bind actual own player and official signals")
			return false
	return ready

func _drive_normal_actions() -> void:
	if not _human_observer_ready:
		_fail("human legal strategy observer unavailable")
		return
	if not await _await_official_input_completion("before_next_normal_action"):
		return
	_human_observer.record_post_ack_boundary("before_next_normal_action")
	var skip := _visible_button("CoachSkipAll")
	if skip != null:
		await _click_button(skip, "normal_coach_skip_all")
		return
	var phase := str(_runtime.get("_phase"))
	var batch := int(_runtime.get("_batch_number"))
	if phase != "submission" or batch == _last_pass_batch:
		return
	if await _try_buy_visible_track_card(batch, false):
		return
	if await _try_play_visible_hand_card(batch):
		return
	var economy_plan: Dictionary = _human_observer.next_economy_plan()
	if not economy_plan.is_empty():
		var economic_input: bool = await _human_observer.execute_free_starter(economy_plan)
		_input_trace.append({"kind":"human_existing_starter_economy", "batch":batch, "plan_kind":economy_plan.get("kind", ""), "pointer_received":economic_input, "no_world_state_injection":true})
		print("V076_NATURAL_HUMAN_ECONOMY|batch=%d|kind=%s|input=%s" % [batch, str(economy_plan.get("kind", "")), str(economic_input)])
		if economic_input:
			return
		if str(economy_plan.get("kind", "")) == "free_starter":
			_fail("human legal Starter target/confirm input failed; preserve exact diagnostic instead of passing further batches")
			return
	if _historical_warehouse_purchase_count == 0 and await _try_buy_visible_track_card(batch, true):
		return
	var lock := _visible_button("LockSubmitButton")
	if lock == null:
		lock = _visible_button("LockButton")
	if lock != null and not lock.disabled:
		if await _click_button(lock, "human_normal_submission_with_existing_economy"):
			_last_pass_batch = batch

func _freeze_first_match_human_gate(purpose: String) -> bool:
	if _first_match_human_gate_frozen:
		return true
	if not _human_observer_ready or not is_instance_valid(_flow) or not is_instance_valid(_runtime):
		_fail("cannot freeze the original human chain without its live official Owner/Flow")
		return false
	var pause := _visible_button("PauseButton")
	if pause != null and int((_flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) != 0:
		if not await _click_button(pause, "human_chain_finish_normal_pause_and_full_ack"):
			_fail("original human chain normal Pause did not complete its official ACK")
			return false
	if not await _await_official_input_completion(purpose):
		_fail("original human chain cannot freeze before complete ACK/FIFO")
		return false
	_human_observer.record_post_ack_boundary(purpose)
	_first_match_human_gate = (_human_observer.finish_gate() as Dictionary).duplicate(true)
	if _runtime.has_method("v076_consume_stage_performance_snapshot"):
		_first_match_stage_snapshot = (_runtime.call("v076_consume_stage_performance_snapshot") as Dictionary).duplicate(true)
	if is_instance_valid(_consumer):
		_first_match_consumer_debug = (_consumer.call("debug_snapshot") as Dictionary).duplicate(true)
	_observe_publication_ledger(true)
	_first_match_human_gate_frozen = true
	_human_observer_ready = false # Old references may be freed; never bind this observer to a new match.
	_write_json_evidence("%s/human-chain.json" % _capture_root, _first_match_human_gate)
	return true


func _verify_post_combat_operation() -> void:
	if is_instance_valid(_runtime) and str(_runtime.get("_phase")) == "settled":
		await _verify_terminal_menu_recovery()
		return # The inherited debt check must not run against the replacement match.
	await super._verify_post_combat_operation()
	# Preserve every inherited failure/report, including debt catch-up failure.
	# The debt check may have moved the SAME match into its terminal drain.
	if _first_match_human_gate_frozen or not is_instance_valid(_runtime) or not is_instance_valid(_flow):
		return # An inherited successful recovery may already have replaced Main.
	var phase_after_super: String = str(_runtime.get("_phase"))
	var continuation: Dictionary = {"phase_after_inherited_check": phase_after_super,
		"inherited_failures_preserved": _failures.duplicate(),
		"original_elapsed_after_inherited_check": _flow.call("retained_elapsed_snapshot"),
		"original_match_id": str(_runtime.get("_match_id")),
		"new_rules_inputs": 0, "clock_or_debt_writes": 0, "whole_match_extension": false}
	_debt_recovery_report["terminal_menu_continuation"] = continuation
	if phase_after_super not in ["terminal_draining", "settled"]:
		continuation["status"] = "NOT_EXERCISED_ORIGINAL_MATCH_NOT_TERMINAL"
		return # Do not start another whole match just to manufacture terminal proof.
	var deadline: int = Time.get_ticks_msec() + 30000
	var ready: bool = false
	while is_instance_valid(_runtime) and is_instance_valid(_flow) and Time.get_ticks_msec() < deadline:
		var pending: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
		var publication: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary
		if not str(pending.get("fault_reason", "")).is_empty() or not str(publication.get("fault_reason", "")).is_empty():
			continuation["status"] = "FAULT_NO_RESTART"
			_fail("terminal continuation refused failed consumer/publication")
			return
		var contexts: Dictionary = _screen.get("_v076_buffered_action_context_by_intent") as Dictionary
		ready = str(_runtime.get("_phase")) == "settled" and str(_flow.call("runtime_phase")) == "settled" and pending.get("consumer_pending") == false and int(pending.get("buffered_input_count", -1)) == 0 and publication.get("pending") == false and int(publication.get("pending_event_count", -1)) == 0 and not bool(publication.get("capture_active", true)) and contexts.is_empty()
		if ready:
			break
		await process_frame # Existing normal Flow/Kernel processing alone drains.
	continuation["terminal_ready"] = ready
	continuation["elapsed_at_terminal_ready"] = _flow.call("retained_elapsed_snapshot") if is_instance_valid(_flow) else {}
	if not ready:
		continuation["status"] = "TERMINAL_ACK_FIFO_DEADLINE_FAIL"
		_fail("terminal continuation did not naturally complete ACK/FIFO within30seconds")
		return
	await _verify_terminal_menu_recovery()
	continuation["status"] = "PASS" if bool(_post_operation.get("second_actual_genesis_verified", false)) else "FAIL"
	continuation["second_run"] = _post_operation.duplicate(true)


func _verify_terminal_menu_recovery() -> void:
	if not await _await_official_input_completion("terminal_result_before_normal_visible_UI_actions"):
		return
	# Flow final publication and Screen final Tween have separate completion.
	# Observe only existing fixed fields/sizes per frame, never finish/cancel it.
	var trace_begin: Dictionary = TerminalPresentationObserver.edge_sample(_screen, _human_observer)
	var trace_counts: Dictionary = trace_begin.get("counts", {}) as Dictionary
	var trace_progress: Array[Dictionary] = []
	var trace_dropped: int = 0
	var trace_start_msec: int = Time.get_ticks_msec()
	var presentation_deadline: int = Time.get_ticks_msec() + 30000
	var presentation_ready: bool = false
	while is_instance_valid(_screen) and Time.get_ticks_msec() < presentation_deadline:
		var pending_final: Dictionary = _screen.get("_pending_final_settlement") as Dictionary
		var active_receipts: Dictionary = _screen.get("_card_table_presentation_active_receipts") as Dictionary
		presentation_ready = pending_final.is_empty() and int(_screen.get("_pending_final_settlement_present_count")) == 1 and str(_screen.get("_final_settlement_active_receipt_id")).is_empty() and active_receipts.is_empty()
		var next_counts: Dictionary = TerminalPresentationObserver.count_sample(_screen)
		if next_counts != trace_counts:
			trace_counts = next_counts
			if trace_progress.size() < 512:
				var progress_row: Dictionary = next_counts.duplicate(false)
				progress_row["parallel_resource_edge"] = TerminalPresentationObserver.resource_edge_sample(_screen)
				progress_row["elapsed_msec"] = Time.get_ticks_msec() - trace_start_msec
				progress_row["process_frame"] = Engine.get_process_frames()
				trace_progress.append(progress_row)
			else:
				trace_dropped += 1
		if presentation_ready:
			break
		await process_frame
	var trace_end: Dictionary = TerminalPresentationObserver.edge_sample(_screen, _human_observer)
	var terminal_trace: Dictionary = {"schema": "V076TerminalPresentationBoundedTailTraceV1", "diagnostic_only": true, "timeout_msec": 30000, "original_episode_timing_unchanged": true, "authority_or_playback_writes": false, "begin": trace_begin, "count_changes": trace_progress, "count_change_limit": 512, "dropped_count_changes": trace_dropped, "end": trace_end, "elapsed_msec": Time.get_ticks_msec() - trace_start_msec, "raw_gate_ready_before_exact_once_check": presentation_ready, "inherited_failures_preserved": _failures.duplicate()}
	_write_json_evidence("%s/facility-lifecycle-trace.json" % _capture_root, trace_end.get("facility_lifecycle_trace", {}))
	_write_json_evidence("%s/terminal-presentation-drain.json" % _capture_root, terminal_trace)
	_post_operation["terminal_presentation_tail_trace"] = terminal_trace
	# The existing terminal wait and both episode sampling timers are finished.
	# Read only the already accumulated primitive counters of this original Owner.
	# Do not construct full authority/debug state, alter ACKs, or extend any wait.
	if is_instance_valid(_runtime) and _runtime.has_method("combat_projection_performance_snapshot"):
		var primitive_observed_wall_msec: int = Time.get_ticks_msec()
		var primitive_read_started_usec: int = Time.get_ticks_usec()
		var terminal_owner_primitive_counters: Dictionary = _runtime.call("combat_projection_performance_snapshot") as Dictionary
		var primitive_read_elapsed_usec: int = Time.get_ticks_usec() - primitive_read_started_usec
		_write_json_evidence("%s/terminal-owner-primitive-profile.json" % _capture_root, {
			"schema": "V076TerminalOwnerPrimitiveProfileV1",
			"diagnostic_only": true,
			"authority_or_playback_writes": false,
			"timings_may_nest_do_not_sum": true,
			"outside_episode_and_terminal_wait_timing": true,
			"observation_scope": "original_match_after_existing_terminal_wait_before_retry_or_scene_replacement",
			"owner_instance_id": _runtime.get_instance_id(),
			"match_sha256": str(_runtime.get("_match_id")).sha256_text(),
			"tick": int(_runtime.get("_v076_last_committed_tick")),
			"batch": int(_runtime.get("_batch_number")),
			"phase": str(_runtime.get("_phase")),
			"observed_wall_msec": primitive_observed_wall_msec,
			"profile_read_elapsed_usec": primitive_read_elapsed_usec,
			"original_terminal_wait_elapsed_msec": int(terminal_trace["elapsed_msec"]),
			"original_terminal_wait_timeout_msec": int(terminal_trace["timeout_msec"]),
			"raw_gate_ready_before_exact_once_check": presentation_ready,
			"primitive_counters": terminal_owner_primitive_counters,
		})
	# Read factory-local primitive metrics once after the original terminal wait.
	# This neither qualifies/warmups the helper nor observes any episode frame.
	if is_instance_valid(_runtime):
		var maintenance_metrics_factory: Callable = _runtime.get("_v076_batch_maintenance")
		if maintenance_metrics_factory.is_valid():
			_write_json_evidence("%s/terminal-maintenance-helper-metrics.json" % _capture_root, {
				"schema": "V076TerminalMaintenanceHelperMetricsV1",
				"outside_episode_and_terminal_wait_timing": true,
				"authority_or_playback_writes": false,
				"metrics": maintenance_metrics_factory.call("metrics"),
			})
	_write_terminal_native_optimization_primitives()
	_write_terminal_monster_result_plan_metrics()
	var terminal_presentation: Dictionary = _screen.call("card_table_presentation_debug_snapshot") as Dictionary
	var final_counts: Dictionary = (terminal_presentation.get("cue_counts", {}) as Dictionary).get("FINAL_SETTLEMENT", {}) as Dictionary
	presentation_ready = presentation_ready and terminal_presentation.get("exact_once") == true and int(terminal_presentation.get("pending_final_settlement_timeout_count", -1)) == 0 and int(final_counts.get("production_queued_count", -1)) == 1 and int(final_counts.get("production_finished_count", -1)) == 1 and int(final_counts.get("fixture_queued_count", -1)) == 0
	if not presentation_ready:
		_post_operation["terminal_presentation_blocked"] = terminal_presentation
		_fail("terminal menu recovery requires the real final settlement Tween exact-once finish within30seconds")
		return
	# Dismiss only actually visible result/questionnaire Controls by real pointer.
	# Closing these overlays preserves rule state; do not click behind a modal.
	var settlement_close: Button = _visible_button("SettlementClose")
	if settlement_close != null and not await _click_button(settlement_close, "terminal_result_normal_close"):
		_fail("visible SettlementClose did not receive its normal pointer")
		return
	var questionnaire_skip: Button = _visible_button("QuestionnaireSkip")
	if questionnaire_skip != null and not await _click_button(questionnaire_skip, "terminal_questionnaire_normal_skip"):
		_fail("visible QuestionnaireSkip did not receive its normal pointer")
		return
	if not await _freeze_first_match_human_gate("before_terminal_menu_original_match_full_ack"):
		return
	var menu := _visible_button("CommercialMenuButton")
	if menu == null or not await _click_button(menu, "terminal_normal_menu"):
		_fail("terminal normal pause menu pointer was not received")
		return
	var back := _visible_button("MenuBackButton")
	if back == null or not await _click_button(back, "terminal_menu_back_to_root"):
		_fail("terminal MenuBackButton pointer was not received")
		return
	await _frames(4)
	var lobby := _application.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	if lobby == null or not lobby.is_visible_in_tree() or not lobby.has_method("get_action_button"):
		_fail("terminal root lobby was not visible after normal MenuBackButton")
		return
	var new_run := lobby.call("get_action_button", "new_run") as Button
	var first_scene_id := _application.get_instance_id()
	var first_flow_id: int = _flow.get_instance_id()
	var first_owner_id: int = _runtime.get_instance_id()
	var first_kernel: Node = _flow.get("_v076_kernel") as Node
	var first_kernel_id: int = first_kernel.get_instance_id() if is_instance_valid(first_kernel) else -1
	# This real pointer crosses a scene replacement. Its old Flow is already ACKed;
	# await the fresh scene before reading completion instead of dereferencing it.
	# This fixed terminal-only route observation runs outside attack timing.
	# Neither root position nor the native manager position controls opt-in.
	_input_trace.append(_terminal_hidden_input_selection_observation())
	if _terminal_managed_hidden_window_input():
		if not await _click_terminal_hidden_viewport_button(new_run, first_scene_id):
			_fail("terminal hidden new_run did not receive its single normal viewport pointer and callback within3seconds")
			return
	else:
		if not await _await_terminal_lobby_pointer_ready(new_run):
			_fail("terminal lobby new_run did not become GUI-hit-ready within3seconds")
			return
		if not await super._click_button(new_run, "terminal_lobby_new_run"):
			_fail("terminal lobby new_run pointer was not received")
			return
	var replacement_deadline := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < replacement_deadline:
		if is_instance_valid(current_scene) and current_scene.get_instance_id() != first_scene_id:
			break
		await process_frame
	if not is_instance_valid(current_scene) or current_scene.get_instance_id() == first_scene_id:
		_fail("terminal normal new_run did not replace the actual Main scene")
		return
	_application = current_scene
	await _frames(4)
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	_flow = _application.get_node_or_null("V075RuntimeComposition") as Node
	_runtime = _flow.get_node_or_null("V075RuntimeOwner") as Node if is_instance_valid(_flow) else null
	_surface = _screen.find_child("CombatSurface", true, false) as Control if is_instance_valid(_screen) else null
	if not is_instance_valid(_screen) or not is_instance_valid(_flow) or not is_instance_valid(_runtime) or not is_instance_valid(_surface):
		_fail("replacement actual Main is missing its normal Screen/Flow/Owner/Surface")
		return
	_consumer = _flow.call("combat_presentation_consumer") as Node
	_flow.connect("receipt_ready", _on_terminal_recovery_receipt)
	if not await _await_official_input_completion("terminal_new_scene_ready_full_ack"):
		return
	var start := _visible_button("StartConfiguredButton")
	var started := start != null and await _click_button(start, "terminal_second_match_start")
	if started:
		started = await _wait_match_started(12000)
	var skip := _visible_button("CoachSkipAll")
	if started and skip != null:
		await _click_button(skip, "recovery_match_coach_skip")
	await _save_still("91-post-terminal-new-match-recovery.png")
	_post_operation = {"recovery_kind": "normal_menu_back_lobby_new_game_second_match", "combat_evidence_from_original_match": true, "original_human_gate_frozen_before_scene_replacement": true, "second_match_started_through_real_pointer": started, "phase": str(_runtime.get("_phase")), "recovery_receipts_separate_from_original_human_chain": _terminal_recovery_receipts.duplicate(true)}
	if not started:
		_fail("terminal normal MenuBackButton/lobby new_run did not start the recovery match")
		return
	_post_operation["original_terminal_presentation"] = terminal_presentation
	var genesis_count: int = 0
	for receipt: Dictionary in _terminal_recovery_receipts:
		if str(receipt.get("intent_kind", "")) == "new_game.start" and receipt.get("accepted") == true:
			genesis_count += 1
	var second_kernel: Node = _flow.get("_v076_kernel") as Node
	var new_objects: bool = _application.get_instance_id() != first_scene_id and _flow.get_instance_id() != first_flow_id and _runtime.get_instance_id() != first_owner_id and is_instance_valid(second_kernel) and second_kernel.get_instance_id() != first_kernel_id
	var pending: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
	var publication: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary
	var guard: Dictionary = _flow.call("presentation_authority_guard_snapshot") as Dictionary
	var capture: Dictionary = second_kernel.call("capture_snapshot") as Dictionary if is_instance_valid(second_kernel) else {}
	var complete: bool = pending.get("consumer_pending") == false and int(pending.get("buffered_input_count", -1)) == 0 and str(pending.get("fault_reason", "")).is_empty() and publication.get("pending") == false and int(publication.get("pending_event_count", -1)) == 0 and str(publication.get("fault_reason", "")).is_empty()
	var second_verified: bool = new_objects and _application.scene_file_path == MAIN_SCENE and genesis_count == 1 and bool((_screen.get("_snapshot") as Dictionary).get("match_started", false)) and complete and guard.get("valid") == true and int(guard.get("component_count", -1)) == 7 and capture.get("accepted") == true and capture.get("snapshot") is Dictionary
	_post_operation["second_actual_genesis_verified"] = second_verified
	_post_operation["distinct_real_Main_Flow_Owner_Kernel"] = new_objects
	_post_operation["second_accepted_new_game_start_receipt_count"] = genesis_count
	_post_operation["second_authority_guard"] = guard
	_post_operation["second_complete_kernel_snapshot_sha256"] = _recovery_hash(var_to_bytes(capture.get("snapshot", {})))
	_post_operation["first_scene_id"] = first_scene_id
	_post_operation["second_scene_id"] = _application.get_instance_id()
	_post_operation["second_match_id"] = str(_runtime.get("_match_id"))
	_post_operation["session_id_increase_not_required_fresh_Flow_resets_sequence"] = true
	_post_operation["inherited_failures_preserved"] = _failures.duplicate()
	if not second_verified:
		_fail("terminal new_run must replace actual Main/Flow/Owner/Kernel and deliver one official complete second genesis")
	print("V076_TERMINAL_NEXT_RUN|status=%s|distinct_actual_objects=%s|accepted_genesis_count=%d|second_complete_authority=%s|original_human_gate_frozen=%s|inherited_failure_count=%d" % ["PASS" if second_verified else "FAIL", str(new_objects), genesis_count, str(complete and guard.get("valid") == true), str(_first_match_human_gate_frozen), _failures.size()])


func _terminal_managed_hidden_window_input() -> bool:
	# Explicit terminal-only opt-in is a user argument after --. The managed
	# launcher owns hiding; a cached Window.position is not its authority.
	# Events remain inside this actual root viewport, never OS input/focus APIs.
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var actual_window: Window = root as Window
	return arguments.has("--terminal-hidden-input=true") and is_instance_valid(actual_window)


func _terminal_hidden_input_selection_observation() -> Dictionary:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var actual_window: Window = root as Window
	var actual_window_valid: bool = is_instance_valid(actual_window)
	var window_id: int = actual_window.get_window_id() if actual_window_valid else -1
	var cached_position: Variant = null
	var native_position: Variant = null
	if actual_window_valid:
		cached_position = {"x": actual_window.position.x, "y": actual_window.position.y}
	if actual_window_valid and window_id >= 0 and DisplayServer.get_name() != "headless":
		var observed_native_position: Vector2i = DisplayServer.window_get_position(window_id)
		native_position = {"x": observed_native_position.x, "y": observed_native_position.y}
	return {
		"schema": "V076TerminalInputRouteSelectionV1",
		"kind": "terminal_input_route_selection_observation",
		"purpose": "terminal_lobby_new_run",
		"marker_present": arguments.has("--terminal-hidden-input=true"),
		"selected_route": "managed_hidden_root_viewport_normal_mouse_events" if _terminal_managed_hidden_window_input() else "original_visible_pointer_hover_gate",
		"actual_root_window_valid": actual_window_valid,
		"actual_root_window_id": window_id,
		"display_server": DisplayServer.get_name(),
		"cached_root_window_position": cached_position,
		"actual_display_server_window_position": native_position,
		"window_position_is_diagnostic_only": true,
		"os_mouse_keyboard_or_focus_api_used": false,
		"authority_or_playback_writes": false,
		"normal_GUI_delivery_and_official_second_genesis_still_required": true,
	}


func _terminal_hidden_pointer_target(button: Button, first_scene_id: int) -> Dictionary:
	if not is_instance_valid(button) or button.is_queued_for_deletion() or not button.is_visible_in_tree() or button.disabled or button.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return {"valid": false, "reason": "button_unavailable"}
	if not is_instance_valid(current_scene) or current_scene.get_instance_id() != first_scene_id:
		return {"valid": false, "reason": "old_actual_Main_changed_before_press"}
	if button.get_viewport() != root or button.get_window() != root or root.get("gui_disable_input") != false or root.gui_is_dragging() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return {"valid": false, "reason": "root_viewport_input_or_drag_guard"}
	var lobby: Control = current_scene.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	if not is_instance_valid(lobby) or not lobby.has_method("get_action_button") or lobby.call("get_action_button", "new_run") != button:
		return {"valid": false, "reason": "current_lobby_getter_identity_changed"}
	if not is_instance_valid(_surface) or _surface.get_viewport() != root or not _surface.has_method("_combat_observatory_visible_control_rect"):
		return {"valid": false, "reason": "actual_root_clipped_rect_reader_unavailable"}
	var clipped: Rect2 = _surface.call("_combat_observatory_visible_control_rect", button)
	var center: Vector2 = clipped.get_center()
	var transform: Transform2D = button.get_global_transform_with_canvas()
	if not clipped.has_area() or not root.get_visible_rect().has_point(center) or absf(transform.determinant()) <= 0.000001:
		return {"valid": false, "reason": "root_clipped_center_unavailable"}
	var local_center: Vector2 = transform.affine_inverse() * center
	if not Rect2(Vector2.ZERO, button.size).has_point(local_center):
		return {"valid": false, "reason": "center_outside_actual_button"}
	var ancestor: Node = button.get_parent()
	while is_instance_valid(ancestor) and ancestor != root:
		if ancestor is Control and (ancestor as Control).clip_contents:
			var control: Control = ancestor as Control
			var clip_transform: Transform2D = control.get_global_transform_with_canvas()
			if absf(clip_transform.determinant()) <= 0.000001 or not Rect2(Vector2.ZERO, control.size).has_point(clip_transform.affine_inverse() * center):
				return {"valid": false, "reason": "center_outside_actual_ancestor_clip"}
		ancestor = ancestor.get_parent()
	var window_id: int = root.get_window_id()
	if window_id < 0:
		return {"valid": false, "reason": "actual_root_native_window_id_unavailable"}
	return {"valid": true, "center": center, "clipped_rect": clipped, "local_center": local_center, "window_id": window_id, "button_instance_id": button.get_instance_id()}


func _terminal_current_main_setup_observation() -> Dictionary:
	# Resolve through current actual Main/Screen owners; never the old _application.
	if not is_instance_valid(current_scene) or current_scene.scene_file_path != MAIN_SCENE:
		return {"visible": false, "reason": "current_actual_Main_unavailable"}
	var screen: Control = current_scene.get_node_or_null("V075GameScreen") as Control
	if not is_instance_valid(screen):
		return {"visible": false, "reason": "current_actual_Main_Screen_unavailable"}
	var overlay: Control = screen.get_node_or_null("%StartOverlay") as Control
	var start: Button = screen.get_node_or_null("%StartConfiguredButton") as Button
	if not is_instance_valid(overlay) or not is_instance_valid(start) or screen.get("_start_overlay") != overlay or not overlay.is_ancestor_of(start) or overlay.get_viewport() != root or start.get_viewport() != root:
		return {"visible": false, "reason": "current_Main_owned_Setup_getter_identity_unavailable"}
	return {"visible": overlay.is_visible_in_tree() and start.is_visible_in_tree() and not overlay.is_queued_for_deletion() and not start.is_queued_for_deletion(),
		"actual_Main_instance_id": current_scene.get_instance_id(), "actual_Screen_instance_id": screen.get_instance_id(),
		"overlay_instance_id": overlay.get_instance_id(), "button_instance_id": start.get_instance_id(),
		"overlay_path": str(overlay.get_path()), "button_path": str(start.get_path()), "start_button_disabled": start.disabled,
		"owned_StartOverlay_identity": true, "UI_getters": "current_scene/V075GameScreen:%StartOverlay,%StartConfiguredButton"}


func _click_terminal_hidden_viewport_button(button: Button, first_scene_id: int) -> bool:
	# One terminal-only gesture. Observers read normal GUI delivery; they never
	# emit pressed, accept events, call a setup callback, or mutate authority.
	var deadline: int = Time.get_ticks_msec() + 3000
	var target: Dictionary = _terminal_hidden_pointer_target(button, first_scene_id)
	var probe: Dictionary = {"gui_left_press_count": 0, "pressed_count": 0, "local_press_inside": false}
	var dispatch: Dictionary = {"motion": 0, "press": 0, "release": 0}
	var post_press_route_snapshot: Dictionary = {}
	var accepted: bool = false
	var scene_replaced: bool = false
	var setup_appeared: bool = false
	var reason: String = str(target.get("reason", "normal_callback_not_observed"))
	var setup_before: Dictionary = _terminal_current_main_setup_observation()
	var setup_after: Dictionary = {}
	var button_size: Vector2 = button.size if is_instance_valid(button) else Vector2.ZERO
	var gui_observer: Callable = func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mouse: InputEventMouseButton = event as InputEventMouseButton
			if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
				probe["gui_left_press_count"] = int(probe["gui_left_press_count"]) + 1
				probe["local_press_position"] = mouse.position
				probe["local_press_inside"] = Rect2(Vector2.ZERO, button_size).has_point(mouse.position)
				probe["gui_window_id"] = mouse.window_id
	var pressed_observer: Callable = func() -> void:
		probe["pressed_count"] = int(probe["pressed_count"]) + 1
	if _terminal_managed_hidden_window_input() and target.get("valid") == true:
		button.gui_input.connect(gui_observer)
		button.pressed.connect(pressed_observer)
		var center: Vector2 = target["center"]
		var window_id: int = int(target["window_id"])
		var motion := InputEventMouseMotion.new()
		motion.window_id = window_id
		motion.position = center
		motion.global_position = center
		motion.relative = Vector2.ZERO
		motion.button_mask = 0
		root.push_input(motion, true)
		dispatch["motion"] = 1
		await process_frame
		var before_press: Dictionary = _terminal_hidden_pointer_target(button, first_scene_id)
		if Time.get_ticks_msec() < deadline and before_press.get("valid") == true and (before_press["center"] as Vector2).is_equal_approx(center) and int(before_press["window_id"]) == window_id:
			var press := InputEventMouseButton.new()
			press.window_id = window_id
			press.position = center
			press.global_position = center
			press.button_index = MOUSE_BUTTON_LEFT
			press.button_mask = MOUSE_BUTTON_MASK_LEFT
			press.pressed = true
			root.push_input(press, true)
			dispatch["press"] = 1
			# One bounded UI-only read after the normal press; no input/authority writes.
			post_press_route_snapshot = TerminalGuiRouteObserver.capture(root, button, center)
			await process_frame
			# Always complete the one gesture, even if its callback replaced Main.
			var release := InputEventMouseButton.new()
			release.window_id = window_id
			release.position = center
			release.global_position = center
			release.button_index = MOUSE_BUTTON_LEFT
			release.button_mask = 0
			release.pressed = false
			root.push_input(release, true)
			dispatch["release"] = 1
			await process_frame
			while Time.get_ticks_msec() < deadline:
				scene_replaced = is_instance_valid(current_scene) and current_scene.get_instance_id() != first_scene_id
				setup_after = _terminal_current_main_setup_observation()
				# A previously visible same-instance Setup is not a causal outcome.
				setup_appeared = setup_after.get("visible") == true and (setup_before.get("visible") != true or int(setup_after.get("overlay_instance_id", -1)) != int(setup_before.get("overlay_instance_id", -1)) or int(setup_after.get("button_instance_id", -1)) != int(setup_before.get("button_instance_id", -1)))
				accepted = int(probe["gui_left_press_count"]) == 1 and int(probe["pressed_count"]) == 1 and probe["local_press_inside"] == true and int(probe.get("gui_window_id", -1)) == window_id and setup_appeared
				if accepted:
					break
				await process_frame
		else:
			reason = str(before_press.get("reason", "target_changed_or_three_second_budget_expired"))
	if is_instance_valid(button):
		if button.gui_input.is_connected(gui_observer):
			button.gui_input.disconnect(gui_observer)
		if button.pressed.is_connected(pressed_observer):
			button.pressed.disconnect(pressed_observer)
	_input_trace.append({"kind": "terminal_hidden_viewport_pointer_observation", "purpose": "terminal_lobby_new_run", "input_class": "managed_hidden_root_viewport_normal_mouse_events",
		"timeout_msec": 3000, "accepted": accepted, "single_gesture_dispatch": dispatch, "gui_delivery": _json_safe(probe), "target": _json_safe(target),
		"post_press_route_readonly_snapshot": post_press_route_snapshot,
		"actual_Main_replaced": scene_replaced, "normal_Setup_control_appeared": setup_appeared, "actual_Setup_before": setup_before, "actual_Setup_after": setup_after, "hidden_userarg": "--terminal-hidden-input=true", "actual_root_window_position": _json_safe(root.position), "failure_reason": "" if accepted else reason,
		"wall_msec": Time.get_ticks_msec() - _started_msec, "direct_authority_or_playback_writes": false})
	return accepted


func _await_terminal_lobby_pointer_ready(button: Button) -> bool:
	# Visibility/layout alone does not establish GUI input readiness after the
	# pause shell is replaced by the lobby. Move the real pointer and wait for
	# the current GUI hit before the existing, single press/release sequence.
	var deadline: int = Time.get_ticks_msec() + 3000
	var attempts: int = 0
	var ready: bool = false
	var observation: Dictionary = {}
	while is_instance_valid(button) and Time.get_ticks_msec() < deadline:
		attempts += 1
		var rect: Rect2 = button.get_global_rect()
		if is_instance_valid(_surface) and _surface.has_method("_combat_observatory_control_rect"):
			rect = _surface.call("_combat_observatory_control_rect", button)
		var center: Vector2 = rect.get_center()
		var visible: bool = button.is_visible_in_tree()
		var enabled: bool = not button.disabled
		var in_viewport: bool = rect.has_area() and Rect2(Vector2.ZERO, Vector2(root.size)).has_point(center)
		if visible and enabled and in_viewport:
			_push_mouse_motion(center, Vector2.ZERO)
		await process_frame
		if not is_instance_valid(button):
			break
		var hovered: Control = root.gui_get_hovered_control()
		ready = button.is_visible_in_tree() and not button.disabled and in_viewport and (hovered == button or (is_instance_valid(hovered) and button.is_ancestor_of(hovered)))
		observation = {"visible": button.is_visible_in_tree(), "disabled": button.disabled,
			"button_path": str(button.get_path()), "button_mouse_filter": button.mouse_filter,
			"rendered_rect": _json_safe(rect), "center_in_viewport": in_viewport,
			"hovered_control": str(hovered.get_path()) if is_instance_valid(hovered) else "",
			"root_gui_disable_input": root.get("gui_disable_input")}
		if ready:
			break
	# One bounded UI-only read after the unchanged three-second gate. This
	# diagnoses clipping/identity without dispatching a press or changing input.
	observation["geometry_end"] = _terminal_lobby_pointer_geometry_snapshot(button)
	_input_trace.append({"kind": "terminal_pointer_ready_observation", "purpose": "terminal_lobby_new_run_gui_ready",
		"timeout_msec": 3000, "attempts": attempts, "ready": ready, "ui": observation,
		"wall_msec": Time.get_ticks_msec() - _started_msec, "press_or_release_dispatched": false,
		"authority_or_playback_writes": false})
	return ready


func _terminal_lobby_pointer_geometry_snapshot(button: Button) -> Dictionary:
	var read_started_usec: int = Time.get_ticks_usec()
	if not is_instance_valid(button):
		return {"button_valid": false, "authority_or_playback_writes": false}
	var viewport: Viewport = button.get_viewport()
	var viewport_mouse: Vector2 = viewport.get_mouse_position()
	var focused_window: Window = Window.get_focused_window()
	var owning_window: Window = button.get_window()
	var rect: Rect2 = button.get_global_rect()
	var clipped_rect: Rect2 = rect
	if is_instance_valid(_surface) and _surface.has_method("_combat_observatory_control_rect"):
		rect = _surface.call("_combat_observatory_control_rect", button)
	if is_instance_valid(_surface) and _surface.has_method("_combat_observatory_visible_control_rect"):
		clipped_rect = _surface.call("_combat_observatory_visible_control_rect", button)
	var center: Vector2 = rect.get_center()
	var lobby: Control = _application.find_child("MainMenuPlanetLobbyPanel", true, false) as Control if is_instance_valid(_application) else null
	var current_new_run: Button = lobby.call("get_action_button", "new_run") as Button if is_instance_valid(lobby) and lobby.has_method("get_action_button") else null
	var ancestor_rows: Array[Dictionary] = []
	var ancestor: Node = button
	while is_instance_valid(ancestor) and ancestor_rows.size() < 24:
		if ancestor is Control:
			var control: Control = ancestor as Control
			var transform: Transform2D = control.get_global_transform_with_canvas()
			var determinant: float = transform.determinant()
			var local_mouse: Variant = null
			var local_center: Variant = null
			var local_mouse_inside: bool = false
			var local_center_inside: bool = false
			if absf(determinant) > 0.000001:
				local_mouse = transform.affine_inverse() * viewport_mouse
				local_center = transform.affine_inverse() * center
				local_mouse_inside = Rect2(Vector2.ZERO, control.size).has_point(local_mouse)
				local_center_inside = Rect2(Vector2.ZERO, control.size).has_point(local_center)
			var row: Dictionary = {
				"path": str(control.get_path()), "instance_id": control.get_instance_id(),
				"visible": control.is_visible_in_tree(), "queued_for_deletion": control.is_queued_for_deletion(),
				"mouse_filter": control.mouse_filter, "clip_contents": control.clip_contents,
				"size": _json_safe(control.size), "global_rect": _json_safe(control.get_global_rect()),
				"canvas_transform": {"x": _json_safe(transform.x), "y": _json_safe(transform.y), "origin": _json_safe(transform.origin)},
				"transform_invertible": absf(determinant) > 0.000001,
				"local_mouse": _json_safe(local_mouse), "local_mouse_inside": local_mouse_inside,
				"requested_center_local": _json_safe(local_center), "requested_center_inside": local_center_inside,
			}
			if control is ScrollContainer:
				var scroll: ScrollContainer = control as ScrollContainer
				row["scroll_vertical"] = scroll.scroll_vertical
				row["scroll_horizontal"] = scroll.scroll_horizontal
			ancestor_rows.append(row)
		if ancestor is Window:
			break
		ancestor = ancestor.get_parent()
	return {
		"schema": "V076TerminalLobbyReadOnlyGeometryObservationV1",
		"button_valid": true, "button_instance_id": button.get_instance_id(),
		"queued_for_deletion": button.is_queued_for_deletion(),
		"current_lobby_getter_is_same_button": current_new_run == button,
		"current_lobby_getter_instance_id": current_new_run.get_instance_id() if is_instance_valid(current_new_run) else -1,
		"button_viewport_is_root": viewport == root,
		"button_viewport_path": str(viewport.get_path()),
		"owning_window_path": str(owning_window.get_path()) if is_instance_valid(owning_window) else "",
		"focused_window_path": str(focused_window.get_path()) if is_instance_valid(focused_window) else "",
		"root_mouse_position": _json_safe(root.get_mouse_position()),
		"button_viewport_mouse_position": _json_safe(viewport_mouse),
		"requested_center": _json_safe(center), "rendered_rect": _json_safe(rect),
		"clipped_rect": _json_safe(clipped_rect), "center_inside_clipped_rect": clipped_rect.has_point(center),
		"root_gui_is_dragging": root.gui_is_dragging(),
		"input_left_pressed": Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT),
		"input_mouse_mode": Input.get_mouse_mode(), "ancestor_limit": 24, "ancestors": ancestor_rows,
		"read_elapsed_usec": Time.get_ticks_usec() - read_started_usec,
		"authority_or_playback_writes": false, "additional_input_dispatched": false,
	}


func _on_terminal_recovery_receipt(receipt: Dictionary) -> void:
	_terminal_recovery_receipts.append(receipt.duplicate(true))


func _write_json_evidence(path: String, value: Dictionary) -> void:
	var output := value
	if str(value.get("schema", "")) == "V076PostTimingConsumeStagesV1":
		output = value.duplicate(false)
		output["capture_inputs_changed"] = true
		output["matched_same_input_fps_comparison"] = false
		if _first_match_human_gate_frozen:
			output["stages"] = _first_match_stage_snapshot
			output["counter_match_scope"] = "original_match_before_terminal_scene_replacement"
	if path.ends_with("/natural-debt-recovery.json"):
		output = value.duplicate(false)
		output["capture_inputs_changed"] = true
		output["matched_same_input_fps_comparison"] = false
		output["scope"] = "human_v5_strategy_original_match_then_normal_pointer_recovery; no matched-input claim"
	super._write_json_evidence(path, output)


func _json_safe(value: Variant) -> Variant:
	if value is Dictionary and str((value as Dictionary).get("schema", "")) == "V076NaturalCombatAnimationCaptureV1":
		var manifest: Dictionary = (value as Dictionary).duplicate(false)
		manifest["scenario_local_strategy"] = HUMAN_NATURAL_STRATEGY_V5
		manifest["wall_timeout_msec"] = HUMAN_NATURAL_WALL_TIMEOUT_MS
		manifest["wall_timeout_scope"] = "original human normal-action loop; inherited episode/ACK/recovery completion bounds remain explicit"
		manifest["matched_same_input_fps_comparison"] = false
		manifest["original_human_gate_frozen_before_scene_replacement"] = _first_match_human_gate_frozen
		if _first_match_human_gate_frozen:
			manifest["consumer_final_debug"] = _first_match_consumer_debug
			manifest["consumer_final_debug_match_scope"] = "original_match_before_terminal_scene_replacement"
		return super._json_safe(manifest)
	return super._json_safe(value)

func _try_play_visible_hand_card(batch: int) -> bool:
	# Test strategy only: finish an already selected legal commodity operation
	# through its original GUI path before the inherited Monster browser switches
	# the hand tab. This creates no card/resource and bypasses no authorization.
	var commodity: Button = _visible_button("CommodityHandTabButton")
	if _human_observer_ready and commodity != null and commodity.button_pressed:
		var current_plan: Dictionary = _human_observer.next_economy_plan()
		if str(current_plan.get("kind", "")) == "commodity_install":
			return false
	return await super._try_play_visible_hand_card(batch)

# Once-only metrics after both capture timers and the existing terminal wait.
# No qualification, readiness, full authority, image readback, or new waiting.
func _write_terminal_native_optimization_primitives() -> void:
	var sample_started: int = Time.get_ticks_usec()
	var sample: Dictionary = {"schema": "V076TerminalNativeOptimizationPrimitiveMetricsV1", "diagnostic_only": true, "authority_or_playback_writes": false, "once_only_after_existing_terminal_wait": true, "timings_may_nest_do_not_sum": true, "kernel": {}, "flow": {}, "actor_capture": {}, "owned_epoch": []}
	if is_instance_valid(_runtime):
		sample["owner_instance_id"] = _runtime.get_instance_id()
		sample["tick"] = int(_runtime.get("_v076_last_committed_tick"))
		sample["phase"] = str(_runtime.get("_phase"))
		sample["batch"] = int(_runtime.get("_batch_number"))
		sample["match_sha256"] = str(_runtime.get("_match_id")).sha256_text()
		var port: RefCounted = _runtime.get("_track_port") as RefCounted
		if port != null and port.get_script() == (load("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd") as Script) and port.has_method("v076_actor_checkpoint_capture_performance_snapshot"):
			sample["actor_capture"] = port.call("v076_actor_checkpoint_capture_performance_snapshot")
		var cores: Dictionary = _runtime.get("_dbg_by_player") as Dictionary
		for actor: Variant in cores.keys():
			var core: RefCounted = cores[actor] as RefCounted
			if core == null or core.get_script() != (load("res://scripts/v07_semantic/v07_dbg_deck_core.gd") as Script):
				continue
			var epoch: Callable = core.get("_native_owned_ready_epoch")
			if not epoch.is_valid():
				continue
			var raw: Dictionary = epoch.call("metrics") as Dictionary
			var row: Dictionary = {"actor_id_sha256": str(actor).sha256_text()}
			for field: String in ["ready_calls", "cache_hits", "complete_misses", "invalidations", "fallbacks", "generation", "checked_generation", "enabled", "core_fp_hits", "core_fp_computations", "state_fp_hits", "state_fp_computations"]:
				row[field] = raw.get(field)
			(sample["owned_epoch"] as Array).append(row)
	if is_instance_valid(_flow):
		var kernel: Node = _flow.get("_v076_kernel") as Node
		if is_instance_valid(kernel):
			var kernel_rows: Dictionary = {}
			if kernel.has_method("tick_primitive_performance_snapshot"):
				kernel_rows = kernel.call("tick_primitive_performance_snapshot") as Dictionary
			sample["kernel"] = {"primitive_counters": kernel_rows, "empty_due_stage_count": kernel.call("empty_due_stage_count") if kernel.has_method("empty_due_stage_count") else -1}
		if _flow.has_method("combat_frame_performance_snapshot"):
			var full_rows: Dictionary = _flow.call("combat_frame_performance_snapshot") as Dictionary
			for section: String in ["kernel_qualification", "kernel_advance", "kernel_excluding_tick_callback", "tick_callback", "tick_monster_receipt_drain", "runtime_consume", "projection_observers"]:
				(sample["flow"] as Dictionary)[section] = full_rows.get(section, {})
	sample["metric_read_elapsed_usec"] = Time.get_ticks_usec() - sample_started
	_write_json_evidence("%s/terminal-native-optimization-primitives.json" % _capture_root, sample)

func _write_terminal_monster_result_plan_metrics() -> void:
	# One bounded primitive read after all original episode and terminal wait
	# timers. No authority/debug checkpoint, pixel read, ACK or input change.
	var read_started_usec: int = Time.get_ticks_usec()
	var sample: Dictionary = {
		"schema": "V076TerminalMonsterResultPlanPrimitiveMetricsV1",
		"diagnostic_only": true, "outside_episode_and_terminal_wait_timing": true,
		"once_only_before_original_scene_replacement": true,
		"authority_or_playback_writes": false, "per_frame_calls": 0,
		"new_plan_flag": OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MONSTER_FACILITY_PLAN_PENDING"),
		"new_private_skill_plan_flag": OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_SKILL_FACILITY_PENDING"),
		"status": "OWNER_UNAVAILABLE", "plan_status": {}, "last_metrics": {}, "last_private_metrics": {}, "private_metrics_available": false,
		"timings_may_nest_do_not_sum": true,
	}
	if is_instance_valid(_runtime) and _runtime.has_method("v076_monster_production_result_plan_status"):
		var raw: Dictionary = _runtime.call("v076_monster_production_result_plan_status") as Dictionary
		sample["status"] = "OBSERVED"
		for key: String in ["accepted", "active", "pending", "guard_blocked", "fault_reason", "tick", "writes_authority"]:
			(sample["plan_status"] as Dictionary)[key] = raw.get(key)
		var metrics: Dictionary = raw.get("last_metrics", {}) as Dictionary
		for key: String in ["tick", "movement_id", "facility_intent_count", "input_bytes", "admission_usec", "worker_usec", "ready_resume_usec", "main_original_commit_usec", "accepted", "apply_taken_once", "writes_authority_in_worker"]:
			(sample["last_metrics"] as Dictionary)[key] = metrics.get(key)
		sample["metrics_available"] = not metrics.is_empty()
		var private_metrics: Dictionary = raw.get("last_private_metrics", {}) as Dictionary
		for key: String in ["tick", "plan_kind", "movement_id", "facility_intent_count", "input_bytes", "admission_usec", "worker_usec", "ready_resume_usec", "main_original_commit_usec", "accepted", "apply_taken_once", "writes_authority_in_worker"]:
			(sample["last_private_metrics"] as Dictionary)[key] = private_metrics.get(key)
		sample["private_metrics_available"] = not private_metrics.is_empty()
		sample["owner_instance_id"] = _runtime.get_instance_id()
		sample["match_sha256"] = str(_runtime.get("_match_id")).sha256_text()
		sample["observed_tick"] = int(_runtime.get("_v076_last_committed_tick"))
		sample["observed_phase"] = str(_runtime.get("_phase"))
	sample["metric_read_elapsed_usec"] = Time.get_ticks_usec() - read_started_usec
	_write_json_evidence("%s/terminal-monster-result-plan-metrics.json" % _capture_root, sample)

# Bounded targeted view evidence, never authority or per-frame work.
func _test_window_lifecycle_probe(reason: String, exiting: Dictionary = {}) -> void:
	if reason.begins_with("actual_pressed/") and reason not in ["actual_pressed/natural_attack_select_recorded_window", "actual_pressed/natural_attack_pin_recorded_window"]:
		return
	if _test_window_lifecycle_samples.size() >= 24 or not is_instance_valid(_surface):
		return
	var records: Dictionary = _surface.get("_combat_observatory_windows")
	var targets: Array[Dictionary] = []
	for episode: Dictionary in _episodes:
		var id := str(episode.get("receipt_id", ""))
		var row: Dictionary = records.get(id, {})
		var panel: Node = row.get("panel") as Node
		var stage: Node = row.get("attack_stage") as Node
		targets.append({"receipt_id": id, "record_exists": records.has(id),
			"pinned": bool(row.get("pinned", false)), "hidden": bool(row.get("hidden", false)),
			"panel_valid": is_instance_valid(panel), "stage_valid": is_instance_valid(stage),
			"panel_id": panel.get_instance_id() if is_instance_valid(panel) else 0,
			"stage_id": stage.get_instance_id() if is_instance_valid(stage) else 0})
	var counts: Dictionary = {}
	for field: String in ["create", "evict", "pin", "unpin", "close", "reopen"]:
		counts[field] = int(_surface.get("_combat_observatory_window_" + field + "_count")) if field in ["create", "evict"] else int(_surface.get("_combat_observatory_" + field + "_count"))
	_test_window_lifecycle_samples.append({"reason": reason, "wall_msec": Time.get_ticks_msec() - _started_msec,
		"surface_id": _surface.get_instance_id(), "combat_session_key": str(_screen.get("_combat_session_key")),
		"active_receipt_id": str(_surface.get("_active_combat_observatory_receipt_id")),
		"window_count": records.size(), "counters": counts, "targets": targets, "exiting": exiting})


func _test_window_node_exiting(receipt_id: String, field: String, instance_id: int) -> void:
	_test_window_lifecycle_probe("actual_node_tree_exiting", {"receipt_id": receipt_id, "field": field, "instance_id": instance_id})


func _verify_natural_window_controls() -> void:
	_test_window_lifecycle_probe("before_original_window_verification")
	await super._verify_natural_window_controls()
	_test_window_lifecycle_probe("after_original_window_verification")
	_write_json_evidence(_capture_root + "/targeted-window-lifecycle.json", {
		"schema": "V076TargetedActualWindowLifecycleObservationV1", "bounded_rows": 24,
		"authority_mutations": 0, "assertions_relaxed": false,
		"physical_os_focus_or_occlusion_acceptance": false, "samples": _test_window_lifecycle_samples})

func _test_bounded_ui_scalars() -> Dictionary:
	var result: Dictionary = {}
	var widget: Node = _screen.get("_central_public_action_arrangement") as Node
	for spec: Array in [[_screen, "screen", "bounded_projection_render_snapshot"], [_flow, "flow", "bounded_ui_publication_snapshot"], [widget, "arrangement", "bounded_render_snapshot"]]:
		var node: Node = spec[0] as Node
		if is_instance_valid(node) and node.has_method(str(spec[2])):
			var snapshot: Dictionary = node.call(str(spec[2]))
			result[str(spec[1])] = snapshot
	return result
func _test_pointer_precondition_failure(button: Button, purpose: String, reason: String) -> void:
	# Failure-only fixed UI scalars outside episode timing; no authority getters.
	var evidence: String = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not evidence.to_lower().begins_with("e:/") or not evidence.is_absolute_path():
		return
	var row: Dictionary = {
		"purpose": purpose, "reason": reason, "root_size": _json_safe(root.size),
		"button_valid": is_instance_valid(button), "bounded_ui": _test_bounded_ui_scalars(),
		"authority_writes": false, "outside_episode_timer": not _test_thin_sampling_active,
	}
	if is_instance_valid(button):
		row["button"] = {"name": str(button.name), "visible": button.is_visible_in_tree(),
			"disabled": button.disabled, "rect": _json_safe(button.get_global_rect())}
	var file := FileAccess.open(evidence + "/pointer-precondition-failure.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(row, "\t"))
