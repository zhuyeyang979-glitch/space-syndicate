extends "res://tests/v076_natural_fourth_chapter_capture.gd"

# Independent short diagnostic, not full C4/retry/terminal/visual acceptance.
# Reuses unchanged parent purchase, Starter, DBG, target, private-ack and native
# goal checks. New sampling only reads real publication/animation signals.
const SHORT_MARKER := "V076_NATURAL_FOURTH_FIRST_MISSION"
const SHORT_PARENT_SHA := "D4F109C99CE3129A684F5B4D102600D179E855D561C1A17C3FD5BF632D7099AA"
const SHORT_PRODUCTION_BINDINGS := {
  "scripts/v076/direct_action/v076_v075_production_adapter_v1.gd": "98D3329EA693E806C9E4D54F93FD5C4A83A927608DD58A169048BE987A2AE93F",
  "scripts/presentation/v076_combat_attack_stage.gd": "43BD2F0ABF765FEE1830056CEA8C950DA9ED6EAECC72778840229B6ED8174BE5",
  "scripts/presentation/v076_batch_combat_maintenance_pending.gd": "13528C43291801435C697729DA56EE7FAAE267D7F43A166ECB2DB190CD9025FF",
  "scripts/v076/direct_action/v076_military_withdrawal_identity.gd": "C9236C66578DD1B8DC821D1ACBDA8CAD81E29C22DB11480AA807E63B1B2CFFFB",
  "scripts/v076/chapter/v076_military_chapter_witness.gd": "185B0912B82A71F49A6BA5D1883DAB0F870A8FA8747F15FF8B297A81ECA107A6",
  "scripts/v076/chapter/v076_military_chapter_objective.gd": "222C6675E3F72B7E887081AFA86CA3DB5FAC4BDAA310AAFD398C9E319E3F7C68",
  "scripts/v076/chapter/v076_chapter_objective_adapter.gd": "D1C4B8E87CEA5137E0AEA1DF0307CC700102B90C160340E0166BB03A0370B058",
  "scripts/v07_semantic/v07_dbg_deck_core.gd": "C62D599138E8FB9446973ECEC2385EEE9E3E6C5EC9F9C991785B4B57C3F351F1",
  "scripts/ui/v075/v075_combat_player_surface.gd": "55E5FD65D8290E35F4F79791A8E74F2E8CBC2B85A39610D7C135D7774BEEF738",
  "scripts/ui/bottom_countdown_bar.gd": "2939BAFD762E9C1DC343AB66DB2155F7D35220681F468E958B6249D083CC1ED8",
  "scripts/v075_runtime/v075_application_flow.gd": "3E9BF79456D5A9935BA55899DDF45C5ABF547EDFAF0E1A45BECF71A08CD96EBB",
  "scripts/v075_runtime/v075_runtime_owner.gd": "1423F0AE6F2D63994ACA877E8B7BC228D969A9C13D5D6C1AA08399602D733FC9",
  "scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd": "9DD8782661F449553D6EBD7BF556767C0F95CFC6649B8504574967DA6CC33804",
  "scripts/presentation/v076_facility_damage_plan.gd": "26CD08FAD019F723830E0AD3B304F52920BE9F26ED6A2E3309EC82BAABA8E816",
  "scripts/presentation/v076_facility_damage_plan_worker_job.gd": "F421C94D2B0D5A29AF3EEAEFCD1D5AB32A9C231AFBA9C1AE1D74B338F2565881",
  "scripts/v074/facility/v074_facility_runtime_core.gd": "30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F",
  "scripts/v074/warehouse/v074_warehouse_runtime_policy.gd": "8270BDA05E0D518959E14D824910FD9A2665732EF13CCFF61CC829BB4601D285",
  "scripts/v075/runtime/v075_public_action_batch_core.gd": "BB75F1EEC3D5F5F0AF6F22E916F6EE92D0EBB2489CC7085163A2428730A5E994",
  "scripts/v075/combat/v075_facility_combat_damage_bridge.gd": "51E53C6C79B48B9057BF311ADBFB5DDE254DD4329A3FFA9A1CB0F46040EFEF6E",
  "scripts/ui/v075/v075_sample_game_screen.gd": "E0CDE6B26B02D31BC729AA81F89B633FBCE052A78B87E9CF9D51995D639E7510",
  "tests/v076_natural_loop_playability_capture.gd": "8C357DDC235081D15FFFACDD5954E544D4659714FF8B5912E5ADA9AC534E864F",
  "scenes/main.tscn": "E11C35A360997145D54830558BC7280E638B244767C4F4092DA002D493AF9FD3",
  "scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd": "6F64A199927250B4B54E0240E525077AD19ED9BF10203411A0807102F3B5B0A4",
  "scripts/presentation/v076_player_snapshot_tail.gd": "2D4EA044CA14BC1D3DE0907F309753856ABCCC38ACBEF5D3EA65EA8EDC18B288",
  "scripts/presentation/v076_public_dbg_monster_arrangement.gd": "61ABD97CE3303B05D42E829EC549A3684BF073EBBD66DB4A173A4ACC40B9DCF4",
  "scripts/ui/planet_map_view.gd": "534360DA333751EC0BA69F0DBADF7018E10FC0981C4383EE9C2352616F34AC80",
  "scripts/ui/map/planet_city_marker.gd": "30215F9B4A368D173FA353D204C8F98FD534309D13BDEC088997E72E79A3CEB6",
  "tests/v076_terminal_presentation_observer.gd": "7D8C7D4E88AC15F014BD09ED1637090B7C20A7AE8F94A6FEA4C1C49EC201772F",
  "scripts/presentation/v076_parallel_public_resolution_lanes.gd": "CD08F4C6F2ECA6F9D0BC8627C105EBFEB8673108FD2765C18311096E273AF04A",
  "tests/v076_human_chain_observation_helper.gd": "35951DCFE8507551C8E0264E95E3FA93DEA425BC48754279FACF97438BA5058E",
  "scripts/v07_adapters/v07_canonical_data_codec.gd": "F193745779D7FEDCCBB18BB880545EFF48985C7CCA8A360D686CD51CE58CBDD9",
  "scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd": "B0AFB6891956C818F3BDDD1491195E5C5CCEB16F722DBC6528B4B7364AA1BFBD",
  "scripts/v07_semantic/v07_asset_batch_core.gd": "E3F3C34D025E9111A398EF74CDF45C825781CD5E542557B4FB0155ED04B06EAD",
  "scripts/v07_semantic/v07_track_acquisition_authority_port.gd": "04D90A05068EC86B583DECCAD3D467C6928F1398554296E6802B4DF59A1FE88F",
  "scripts/ui/v075/v075_public_action_arrangement.gd": "4EF730282503C36F5447DDBDD112BACD98B22550D505B6241C018EE30BBC35AF",
  "scripts/v073_runtime/v073_sample_runtime_owner.gd": "73FB4E32CE74663CF89B44731D5EE2E10295FB5C9476D22FF931283E0CBCE7AB",
  "scripts/v076/diagnostics/v076_ai_observation_witness_hashes.gd": "69FBBF71B8930B1A12C9E2D8EAA19E35CC6B40EDCA02968E92A6B417CA77E827",
  "tests/v076_natural_combat_debt_recovery_capture.gd": "3B7FA87E7D20C036DE7DA3124182196D9A642AB9FAD14C096E3F885BCBE868BD",
  "tests/v076_natural_combat_publication_ledger_profile.gd": "8901CA8D4DE641D934D1DBBB486D56F92B6BE1054BB4B1412B577620FFA36EE8",
  "tests/v076_natural_combat_projection_sections_profile.gd": "306569D9A8B8C7896D7345DE9D5E2812B62F6E5D22081944BB136B70A4E770D6",
  "scripts/v076/simulation/v076_deterministic_kernel.gd": "7E3CE50634DF235338F04C0100D3AA2340D73AEC91EABE2068FE7BE4C5F983C4",
  "scripts/v07_semantic/v07_unified_card_track_core.gd": "60C15D379EDDE69E5DD325165D1502E668E788AFBD82C4BC86581DE9A6BFCC0B",
  "scripts/presentation/v076_native_rollback_pre_read_stager.gd": "F0AF8FD6648DFAC764D8D90A0ED86D0F96430354C1D0CAFE2FD44B183D2CD19E",
  "scripts/v075/cards/v075_card_definition_registry.gd": "0A06F99A7ED010595865ED7D1C339FE15516586891E60C2C912729A745D92932",
  "scripts/v075/ai/v075_combat_ai_adapter.gd": "5864188BE9236D5EFDE8D123260E972DD1C6B23DDAFB467D077F32F07ED12EF5",
  "scripts/v074/warehouse/v074_warehouse_card_catalog.gd": "E1D39C7793AA2C61CD3E8DD3FE984159458C831D75AEAB38A2A001FA5B5E509C",
  "scripts/v075/runtime/v075_combat_runtime_owner.gd": "8C7645E5DD98943C091CABB497A9C49B5F01B86BB3EE04526763DFA9394C78B1",
  "scripts/v074/track/v074_shared_sushi_track_core.gd": "9F96D2D6CCDEE44508709F5117E1988220F31EE5281AB6A5414F6591BE046CFB",
  "scripts/presentation/v076_native_actor_acquisition_checkpoint.gd": "7CD4CE99FC6AA88E9574792A02E11165230AFCCF05C18780EE401B95AEF066B9",
  "scripts/ui/v075/v075_new_game_loading_overlay.gd": "00B4816EB8A82447BDAA9E8DBEBCD9B075412C43C97259926CF547CD29762E44",
  "scripts/v076/chapter/v076_chapter_coordinator.gd": "58C2B62A509C0CFDB324B2CED7557CBB05FBAD2681AC2E36485D68E899D5DFB5",
  "scripts/ui/v076/v076_chapter_selection_panel.gd": "94DF3BC9980986675C274CCB5ECE515A71D526253C5ABFE85737E31D113767E3",
  "scripts/ui/v076/v076_warehouse_practice_readonly_overlay.gd": "B021182D9D2C47D3AF9704E23064BB38EB99F26093D5245285FD07750D79603C",
  "scenes/ui/v076/V076WarehousePracticeReadOnlyOverlay.tscn": "1F2AE36E86838933D53DF1C429E836C589B70F3C0242B2CEEC5C3392AE3709BF",
}
const SHORT_CATALOG_SHA := "30724BD5DDED81709FAE8892B3F22B295736F4EDA760991124E6C4243455701B"
var _short_status := "NOT_STARTED"
var _short_renderer_info: Dictionary = {}
var _short_cue: Dictionary = {}
var _short_episode: Dictionary = {}
var _short_capture_running := false
var _short_finish_counts: Dictionary = {}
var _short_finish_evidence: Dictionary = {}
var _short_binding: Dictionary = {}
var _short_request_counter_before: Dictionary = {}
var _short_pre_input_counters: Dictionary = {}
var _short_pre_input_boundary: Dictionary = {"status": "NOT_OBSERVED", "scope": "immediately_before_original_military_Confirm_release_Input_parse"}
var _short_request_wall_msec := -1
var _short_last_post_draw_usec := 0
var _short_whole_frame_active := false
var _short_whole_frame_summary: Dictionary = {}
var _short_sampler_callback_timings: Dictionary = {}
# Presentation Nodes only; no authority Node or Object enters an evidence DTO.
# Resolve owned Screen/Planet at Main bind; resolve this receipt's stage only
# at cue/capture boundaries, never in the per-frame sampling loop.
var _short_profile_screen: Node = null
var _short_profile_planet: Node = null
var _short_profile_attack: Node = null
var _short_profile_attack_bind_attempts := 0

func _run() -> void:
	if not _short_check_source_binding():
		await _finish()
		return
	_short_renderer_info = _short_renderer_information_once()
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + clampi(int(_loop_argument("--loop-wall-seconds", "180")), 120, 600) * 1000
	_loop_phase_budget_ms = clampi(int(_loop_argument("--loop-phase-seconds", "90")), 30, 120) * 1000
	# one_batch suppresses monsters; this harness mode changes no game rules.
	_loop_mode = "chapter_military_assault"
	_loop_strategy = "combat"
	_loop_players = 4
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
	var saved_only_argument := _loop_argument("--loop-saved-only", "false")
	if saved_only_argument not in ["true", "false"]:
		_fail("loop-saved-only must be true or false")
		await _finish()
		return
	_chapter_saved_only = saved_only_argument == "true"
	var requested := _loop_argument("--loop-window", "1600x960")
	if requested == "1280x800":
		_chapter_visual_size = Vector2i(1280, 800)
	elif requested != "1600x960":
		_fail("fourth supports only 1600x960 or 1280x800")
		await _finish()
		return
	_capture_root = OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or DisplayServer.get_name() == "headless" or FileAccess.file_exists(_capture_root.path_join("manifest.json")):
		_fail("fourth requires headed Hidden Main and fresh guarded E evidence")
		_capture_root = ""
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("fourth E evidence directory cannot be created")
		await _finish()
		return
	root.size = _chapter_visual_size
	root.content_scale_size = _chapter_visual_size
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("formal Main cannot load")
		await _finish()
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	if not _chapter_bind_main() or not await _chapter_open_from_root_menu():
		await _finish()
		return
	_chapter_baseline_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var prior := _chapter_baseline_progress.get("completed_by_chapter", {}) as Dictionary
	if not _chapter_expect(bool(ChapterProgress.validation_report(_chapter_baseline_progress).get("valid", false)) and prior.has(FIRST_ID) and prior.has(SECOND_ID) and prior.has(THIRD_ID) and int(_chapter_snapshot().get("progress_load_count", 0)) >= 1, "fourth requires actual existing first, second and third E disk completions") or not _chapter_check_saved_progress("fourth_actual_prerequisites_loaded"):
		await _finish()
		return
	if _chapter_saved_only:
		if await _chapter_verify_saved_only():
			_chapter_status = "PASS"
		await _finish()
		return
	if not await _chapter_start_selected() or not await _chapter_drive_goal(1):
		await _finish()
		return
	_chapter_first_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	if not _chapter_check_saved_progress("short_first_military_real_goal_saved"):
		await _finish()
		return
	var visual_deadline := mini(_deadline_msec, Time.get_ticks_msec() + EPISODE_TIMEOUT_MS)
	while (_short_capture_running or _short_episode.is_empty()) and Time.get_ticks_msec() < visual_deadline and _failures.is_empty():
		await process_frame
	var completion: Dictionary = ((_chapter_snapshot().get("objective", {}) as Dictionary).get("completion", {}) as Dictionary)
	var mission: Dictionary = (completion.get("military_native_witness", {}) as Dictionary).get("mission_receipt", {}) as Dictionary
	var actual_source_id := str(mission.get("combat_receipt_id", ""))
	var presentation_id := str(_short_cue.get("presentation_receipt_id", ""))
	if _short_episode.is_empty() or actual_source_id.is_empty() or actual_source_id != str(_short_cue.get("source_receipt_id", "")) or int(_short_finish_counts.get(presentation_id, 0)) != 1:
		_fail("short diagnostic requires the same actual mission's native completion and exact-once real visual finish")
	else:
		_short_status = "FIRST_MISSION_ONLY_PASS" if _failures.is_empty() else "FAIL"
	await _finish()


func _short_check_source_binding() -> bool:
	if _loop_argument("--loop-saved-only", "false") != "false" or _loop_argument("--loop-fourth-replay", "false") != "false":
		_fail("short diagnostic does not execute saved-only or replay acceptance")
		return false
	_short_binding = {
		"parent_path": "res://tests/v076_natural_fourth_chapter_capture.gd",
		"parent_sha256": FileAccess.get_sha256("res://tests/v076_natural_fourth_chapter_capture.gd").to_upper(),
		"catalog_path": "res://scripts/v076/chapter/v076_chapter_catalog.gd",
		"catalog_sha256": FileAccess.get_sha256("res://scripts/v076/chapter/v076_chapter_catalog.gd").to_upper(),
	}
	if str(_short_binding.get("parent_sha256", "")) != SHORT_PARENT_SHA or str(_short_binding.get("catalog_sha256", "")) != SHORT_CATALOG_SHA:
		_fail("short diagnostic parent or chapter catalog differs from the frozen source binding")
		return false
	for relative: String in SHORT_PRODUCTION_BINDINGS:
		if FileAccess.get_sha256("res://" + relative).to_upper() != str(SHORT_PRODUCTION_BINDINGS[relative]):
			_fail("short production source differs: " + relative)
			return false
	return true


func _chapter_bind_main() -> bool:
	if not super._chapter_bind_main():
		return false
	if _surface == null or not _surface.has_signal("combat_observatory_animation_finished"):
		_fail("short diagnostic needs actual CombatSurface animation completion signal")
		return false
	if not _surface.is_connected("combat_observatory_animation_finished", _short_on_visual_finish):
		_surface.connect("combat_observatory_animation_finished", _short_on_visual_finish)
	if not RenderingServer.frame_post_draw.is_connected(_short_on_actual_post_draw):
		RenderingServer.frame_post_draw.connect(_short_on_actual_post_draw)
	# Match the presentation source used by runtime-shared Screen. No Object is
	# placed in a DTO and no alternate synthetic presentation is constructed.
	var source: Node = _flow if _flow.has_signal("combat_presentation_cue_ready") else _consumer
	var signal_name := "combat_presentation_cue_ready" if source == _flow else "presentation_cue_ready"
	if source == null or not source.has_signal(signal_name):
		_fail("short diagnostic lacks actual bound cue source")
		return false
	if not source.is_connected(signal_name, _short_on_cue):
		source.connect(signal_name, _short_on_cue)
	_short_bind_presentation_profile_nodes_once()
	return true


func _short_renderer_information_once() -> Dictionary:
	# Startup-only read, before Main creation and every measured input interval.
	# Requested CLI/config names are labeled separately from actual adapter data.
	var adapter: Dictionary = {}
	var method_metadata: Array = RenderingServer.get_method_list()
	for method_name: String in ["get_video_adapter_name", "get_video_adapter_vendor", "get_video_adapter_api_version", "get_video_adapter_type", "get_current_rendering_driver_name", "get_rendering_driver"]:
		if not RenderingServer.has_method(method_name):
			adapter[method_name] = {"status": "NOT_AVAILABLE"}
			continue
		var no_required_arguments := false
		for metadata_variant: Variant in method_metadata:
			if metadata_variant is Dictionary:
				var metadata: Dictionary = metadata_variant as Dictionary
				if str(metadata.get("name", "")) == method_name:
					var args: Array = metadata.get("args", []) as Array
					var defaults: Array = metadata.get("default_args", []) as Array
					no_required_arguments = args.size() <= defaults.size()
					break
		if not no_required_arguments:
			adapter[method_name] = {"status": "NOT_CALLED_REQUIRED_ARGUMENTS_OR_METADATA_UNAVAILABLE"}
			continue
		var value: Variant = RenderingServer.call(method_name)
		adapter[method_name] = {"status": "OBSERVED", "value": value} if value is String or value is int or value is float or value is bool else {"status": "NON_SCALAR_NOT_EXPORTED", "variant_type": typeof(value)}
	var requested: Dictionary = {"rendering_driver": "NOT_SPECIFIED", "rendering_method": "NOT_SPECIFIED", "display_driver": "NOT_SPECIFIED"}
	var engine_args: PackedStringArray = OS.get_cmdline_args()
	for index: int in range(engine_args.size()):
		for flag: String in ["--rendering-driver", "--rendering-method", "--display-driver"]:
			var key: String = flag.trim_prefix("--").replace("-", "_")
			if engine_args[index] == flag and index + 1 < engine_args.size():
				requested[key] = engine_args[index + 1]
			elif engine_args[index].begins_with(flag + "="):
				requested[key] = engine_args[index].trim_prefix(flag + "=")
	return {"schema": "V076ShortActualRendererInformationV1", "sample_count": 1, "scope": "startup_before_Main_before_measured_GUI", "display_server": DisplayServer.get_name(), "os": OS.get_name(), "actual_adapter_methods": adapter, "requested_engine_driver_arguments": requested, "configured_project_rendering_method": str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "NOT_CONFIGURED")), "engine_max_fps": Engine.get("max_fps"), "os_low_processor_usage_mode": OS.get("low_processor_usage_mode"), "os_low_processor_usage_mode_sleep_usec": OS.get("low_processor_usage_mode_sleep_usec"), "window_vsync_mode": DisplayServer.window_get_vsync_mode(root.get_window_id()), "interpretation": "Adapter/API observations and requested/configured driver names do not establish physical-versus-virtual monitor routing, CPU bottleneck, GPU bottleneck or hidden-window throttle cause."}


func _push_mouse_button(position: Vector2, pressed: bool) -> void:
	# One read-only sample before the existing helper forwards this exact release.
	# The tuple and real Confirm control are observed; no target is resolved here.
	if not pressed and _short_pre_input_counters.is_empty() and not _fourth_armed_card_id.is_empty() and is_instance_valid(_screen):
		var confirm: Button = _screen.get("_current_action_confirm_button") as Button
		var binding: Dictionary = _screen.get("_pending_confirm_binding") as Dictionary
		if is_instance_valid(confirm) and confirm.is_visible_in_tree() and not confirm.disabled and confirm.get_global_rect().has_point(position) and str(_screen.get("_current_action_mode")) == "military" and str(_screen.get("_selected_card_id")) == _fourth_armed_card_id and str(binding.get("card_instance_id", "")) == _fourth_armed_card_id and str(binding.get("task_kind", "")) == "assault_region":
			var observer_started_usec := Time.get_ticks_usec()
			_short_pre_input_counters = _short_counter_snapshot()
			_short_pre_input_boundary = {"status": "OBSERVED", "scope": "immediately_before_original_military_Confirm_release_Input_parse", "card_instance_id": _fourth_armed_card_id, "target_region_id": str(binding.get("target_region_id", "")), "task_kind": str(binding.get("task_kind", "")), "binding_fingerprint": str(binding.get("binding_fingerprint", "")), "control_path": str(confirm.get_path()), "wall_msec": Time.get_ticks_msec() - _started_msec, "process_frame": Engine.get_process_frames(), "engine_frames_drawn": Engine.get_frames_drawn(), "observer_counter_read_usec": Time.get_ticks_usec() - observer_started_usec}
	super._push_mouse_button(position, pressed)


func _fourth_on_actual_ui_intent(intent: Dictionary) -> void:
	super._fourth_on_actual_ui_intent(intent)
	if str(intent.get("intent_kind", "")) == "combat.military_mission.select" and not _fourth_active_gui_intent_id.is_empty() and _short_request_counter_before.is_empty():
		# Counter-only POST-submit signal-listener sample before later native ticks.
		# The callback observes the real GUI signal; it never dispatches it.
		_short_request_counter_before = _short_counter_snapshot()
		_short_request_wall_msec = Time.get_ticks_msec() - _started_msec
		_short_whole_frame_active = true
		_short_whole_frame_summary = {"scope": "last_actual_post_draw_before_GUI_through_actual_animation_finish", "actual_post_draw_intervals": 0, "interval_total_usec": 0, "max_interval_usec": 0, "over_33334_usec": 0, "over_100000_usec": 0, "over_500000_usec": 0, "before_cue_max_interval_usec": 0, "cue_or_later_max_interval_usec": 0, "bounded_intervals": [], "retained_interval_cap": 256, "pending_observations": [], "pending_observation_cap": 64, "pixels": 0}

func _short_on_actual_post_draw() -> void:
	var callback_started_usec := Time.get_ticks_usec()
	var callback_section := (
		"post_draw_recorder_before_cue" if _short_cue.is_empty()
		else "post_draw_recorder_cue_or_later"
	) if _short_whole_frame_active else ""
	var now_usec := Time.get_ticks_usec()
	if _short_whole_frame_active and _short_last_post_draw_usec > 0:
		var interval := now_usec - _short_last_post_draw_usec
		_short_whole_frame_summary["actual_post_draw_intervals"] = int(_short_whole_frame_summary.get("actual_post_draw_intervals", 0)) + 1
		_short_whole_frame_summary["interval_total_usec"] = int(_short_whole_frame_summary.get("interval_total_usec", 0)) + interval
		_short_whole_frame_summary["max_interval_usec"] = maxi(int(_short_whole_frame_summary.get("max_interval_usec", 0)), interval)
		for threshold in [33334, 100000, 500000]:
			if interval > threshold:
				var key := "over_%d_usec" % threshold
				_short_whole_frame_summary[key] = int(_short_whole_frame_summary.get(key, 0)) + 1
		var phase_key := "before_cue_max_interval_usec" if _short_cue.is_empty() else "cue_or_later_max_interval_usec"
		_short_whole_frame_summary[phase_key] = maxi(int(_short_whole_frame_summary.get(phase_key, 0)), interval)
		var retained: Array = _short_whole_frame_summary.get("bounded_intervals", [])
		if retained.size() < 256:
			retained.append({"wall_msec": Time.get_ticks_msec() - _started_msec, "interval_usec": interval, "cue_already_published": not _short_cue.is_empty(), "engine_frames_drawn": Engine.get_frames_drawn()})
		# Fixed-size transport metadata only; no player/world/debug projection.
		if _flow.has_method("pending_submission_tick_snapshot"):
			var pending: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
			var pending_rows: Array = _short_whole_frame_summary.get("pending_observations", [])
			if bool(pending.get("consumer_pending", false)) and bool(pending.get("private_waiting_for_plan", false)) and pending_rows.size() < 64:
				pending_rows.append({"wall_msec": Time.get_ticks_msec() - _started_msec, "pending_tick": pending.get("current_tick"), "pending_nonce": pending.get("pending_nonce"), "phase_cursor": pending.get("private_phase_cursor"), "runtime_started": pending.get("private_runtime_started"), "ai_lane": pending.get("private_runtime_ai_lane"), "owner_clock_msec": _runtime.get("_clock_msec"), "buffered_input_count": pending.get("buffered_input_count"), "fault_reason": pending.get("fault_reason")})
		if int(_short_finish_counts.get(str(_short_cue.get("presentation_receipt_id", "")), 0)) == 1:
			_short_whole_frame_active = false
	_short_last_post_draw_usec = now_usec
	if not callback_section.is_empty():
		_short_record_sampler_callback(callback_section, callback_started_usec)


func _short_record_sampler_callback(section: String, started_usec: int) -> void:
	# Synchronous test body only: excludes awaited frames. Native waits inside
	# the original body remain inclusive; this is not OS thread CPU or TIME_PROCESS.
	var elapsed_usec := maxi(0, Time.get_ticks_usec() - started_usec)
	var row: Dictionary = _short_sampler_callback_timings.get(section, {}) as Dictionary
	row["count"] = int(row.get("count", 0)) + 1
	row["total_usec"] = int(row.get("total_usec", 0)) + elapsed_usec
	row["max_usec"] = maxi(int(row.get("max_usec", 0)), elapsed_usec)
	row["last_usec"] = elapsed_usec
	_short_sampler_callback_timings[section] = row


func _short_on_cue(cue: Dictionary) -> void:
	if _finished or not _short_cue.is_empty() or _fourth_active_gui_intent_id.is_empty() or str(cue.get("event_kind", "")) != "military_region_assault":
		return
	var expected_source := "combat.mission.v076.production.military.%s.resolution" % _fourth_active_gui_intent_id
	if str(cue.get("source_receipt_id", "")) != expected_source:
		return
	_short_cue = cue.duplicate(true)
	_short_cue["observed_wall_msec"] = Time.get_ticks_msec() - _started_msec
	_short_bind_receipt_attack_profile_node()
	_short_capture_running = true
	call_deferred("_short_capture_first_episode")


func _short_on_visual_finish(receipt_id: String, evidence: Dictionary) -> void:
	if _short_cue.is_empty() or receipt_id != str(_short_cue.get("presentation_receipt_id", "")):
		return
	_short_finish_counts[receipt_id] = int(_short_finish_counts.get(receipt_id, 0)) + 1
	_short_finish_evidence[receipt_id] = evidence.duplicate(true)


func _short_bind_presentation_profile_nodes_once() -> void:
	if not is_instance_valid(_screen) or _screen.get_script() != load("res://scripts/ui/v075/v075_sample_game_screen.gd"):
		return
	_short_profile_screen = _screen
	# This verified Screen helper returns its already-owned embedded map Node.
	if _screen.has_method("_combat_map_view"):
		var candidate: Node = _screen.call("_combat_map_view") as Node
		if is_instance_valid(candidate) and candidate.get_script() == load("res://scripts/ui/planet_map_view.gd"):
			_short_profile_planet = candidate


func _short_bind_receipt_attack_profile_node() -> void:
	if is_instance_valid(_short_profile_attack) or _short_profile_attack_bind_attempts >= 3 or _short_cue.is_empty():
		return
	_short_profile_attack_bind_attempts += 1
	if not is_instance_valid(_surface) or _surface.get_script() != load("res://scripts/ui/v075/v075_combat_player_surface.gd"):
		return
	var records_variant: Variant = _surface.get("_combat_observatory_windows")
	if not (records_variant is Dictionary):
		return
	var receipt_id := str(_short_cue.get("presentation_receipt_id", ""))
	var record_variant: Variant = records_variant.get(receipt_id, {})
	if not (record_variant is Dictionary) or str(record_variant.get("receipt_id", "")) != receipt_id:
		return
	var stage: Node = record_variant.get("attack_stage", null) as Node
	if is_instance_valid(stage) and stage.get_script() == load("res://scripts/presentation/v076_combat_attack_stage.gd") and _surface.is_ancestor_of(stage):
		_short_profile_attack = stage


func _short_presentation_cpu_node_snapshot(node: Node) -> Dictionary:
	if not is_instance_valid(node):
		return {"status": "NOT_BOUND", "counters": {}, "interval_baseline_available": false}
	if not node.has_method("presentation_cpu_profile_snapshot"):
		return {"status": "METHOD_NOT_AVAILABLE", "counters": {}, "interval_baseline_available": false}
	var snapshot: Dictionary = node.call("presentation_cpu_profile_snapshot") as Dictionary
	return {"status": "BOUND", "node_instance_id": node.get_instance_id(), "primitive_profile": snapshot}


func _short_presentation_cpu_profile_delta(before: Dictionary, after: Dictionary) -> Dictionary:
	var before_profiles: Dictionary = before.get("presentation_cpu", {}) as Dictionary
	var after_profiles: Dictionary = after.get("presentation_cpu", {}) as Dictionary
	var result: Dictionary = {"schema": "V076PresentationCpuBoundaryDeltaV1", "gpu_timing": false, "timings_may_nest_do_not_sum": true, "max_scope": "max_usec fields are Node-lifetime maxima; subtracting maxima does not produce an interval maximum"}
	for section: String in ["screen", "planet", "attack_stage"]:
		var previous: Dictionary = before_profiles.get(section, {}) as Dictionary
		var current: Dictionary = after_profiles.get(section, {}) as Dictionary
		if previous.get("status") != "BOUND" or current.get("status") != "BOUND" or previous.get("node_instance_id") != current.get("node_instance_id"):
			result[section] = {"status": "INTERVAL_BASELINE_NOT_AVAILABLE", "before_status": previous.get("status", "NOT_SAMPLED"), "after_status": current.get("status", "NOT_SAMPLED"), "before_empty_is_not_zero": true}
			continue
		var previous_profile: Dictionary = previous.get("primitive_profile", {}) as Dictionary
		var current_profile: Dictionary = current.get("primitive_profile", {}) as Dictionary
		var previous_counters: Dictionary = previous_profile.get("counters", {}) as Dictionary
		var current_counters: Dictionary = current_profile.get("counters", {}) as Dictionary
		var rows: Dictionary = {}
		for counter_name: String in current_counters:
			if not previous_counters.has(counter_name):
				continue
			var previous_row: Dictionary = previous_counters[counter_name] as Dictionary
			var current_row: Dictionary = current_counters[counter_name] as Dictionary
			rows[counter_name] = {"count_delta": int(current_row.get("count", 0)) - int(previous_row.get("count", 0)), "total_usec_delta": int(current_row.get("total_usec", 0)) - int(previous_row.get("total_usec", 0)), "lifetime_max_before_usec": int(previous_row.get("max_usec", 0)), "lifetime_max_after_usec": int(current_row.get("max_usec", 0)), "lifetime_max_grew": int(current_row.get("max_usec", 0)) > int(previous_row.get("max_usec", 0))}
		result[section] = {"status": "SAME_NODE_PRIMITIVE_DELTA", "enabled_before": previous_profile.get("enabled", false), "enabled_after": current_profile.get("enabled", false), "counters": rows}
	return result

func _short_counter_snapshot() -> Dictionary:
	var private_owner: Node = _flow.get("_v076_private_direct_action_owner") as Node
	return {
		"private_damage_plan": private_owner.call("private_damage_plan_performance_snapshot") if is_instance_valid(private_owner) and private_owner.has_method("private_damage_plan_performance_snapshot") else {},
		"flow": _flow.call("combat_frame_performance_snapshot") if _flow.has_method("combat_frame_performance_snapshot") else {},
		"pending_tick": _flow.call("pending_submission_tick_snapshot") if _flow.has_method("pending_submission_tick_snapshot") else {},
		"owner": _runtime.call("combat_projection_performance_snapshot") if _runtime.has_method("combat_projection_performance_snapshot") else {},
		"ui": _screen.call("combat_ui_performance_snapshot") if _screen.has_method("combat_ui_performance_snapshot") else {},
		"ui_sections": _screen.call("v076_projection_section_performance_snapshot") if _screen.has_method("v076_projection_section_performance_snapshot") else {},
		"presentation_cpu": {
			"screen": _short_presentation_cpu_node_snapshot(_short_profile_screen),
			"planet": _short_presentation_cpu_node_snapshot(_short_profile_planet),
			"attack_stage": _short_presentation_cpu_node_snapshot(_short_profile_attack),
		},
	}


func _short_capture_first_episode() -> void:
	var receipt_id := str(_short_cue.get("presentation_receipt_id", ""))
	var start_usec := Time.get_ticks_usec()
	var previous_draw_usec := start_usec
	var frames_drawn_before := Engine.get_frames_drawn()
	var process_before := Engine.get_process_frames()
	_short_bind_receipt_attack_profile_node()
	var before := _short_counter_snapshot()
	var samples: Array[Dictionary] = []
	var observed_visible := false
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + EPISODE_TIMEOUT_MS)
	while Time.get_ticks_msec() < deadline:
		await process_frame
		await RenderingServer.frame_post_draw
		var capture_body_started_usec := Time.get_ticks_usec()
		var now_usec := Time.get_ticks_usec()
		if samples.size() < 128:
			samples.append({"elapsed_usec": now_usec - start_usec, "frame_interval_usec": now_usec - previous_draw_usec, "engine_frames_drawn": Engine.get_frames_drawn(), "process_frame": Engine.get_process_frames(), "main_thread_process_usec": int(Performance.get_monitor(Performance.TIME_PROCESS) * 1000000.0)})
		previous_draw_usec = now_usec
		if not observed_visible:
			var observation_started_usec := Time.get_ticks_usec()
			var observation := _window_observation(receipt_id, int((now_usec - start_usec) / 1000))
			observed_visible = bool(observation.get("visible", false))
			_short_record_sampler_callback("first_visible_window_observation", observation_started_usec)
		var capture_complete := now_usec - start_usec >= CAPTURE_DURATION_MS * 1000 and samples.size() >= 2 and int(_short_finish_counts.get(receipt_id, 0)) == 1
		_short_record_sampler_callback("post_draw_capture_body", capture_body_started_usec)
		if capture_complete:
			break
	_short_bind_receipt_attack_profile_node()
	var after := _short_counter_snapshot()
	_short_episode = {"schema": "V076NaturalFourthFirstMissionEpisodeV1", "scope": "first_actual_local_military_episode_only", "natural_gameplay": true, "event_kind": "military_region_assault", "actual_public_cue": _short_cue, "receipt_id": receipt_id, "source_receipt_id": _short_cue.get("source_receipt_id"), "duration_usec": Time.get_ticks_usec() - start_usec, "actual_engine_drawn_delta": Engine.get_frames_drawn() - frames_drawn_before, "actual_process_frame_delta": Engine.get_process_frames() - process_before, "retained_samples": samples, "observed_actual_attack_stage_fully_visible": observed_visible, "visual_finish_count": int(_short_finish_counts.get(receipt_id, 0)), "visual_finish_evidence": _short_finish_evidence.get(receipt_id, {}), "timing_before": before, "timing_after": after, "actual_gui_pre_input_counters": _short_pre_input_counters, "actual_gui_pre_input_boundary": _short_pre_input_boundary, "actual_gui_request_timing_before": _short_request_counter_before, "actual_gui_request_timing_boundary": "post_Main_bootstrap_submit_intent_signal_listener_legacy_before_key", "actual_gui_request_wall_msec": _short_request_wall_msec, "counter_scope_note": "The legacy actual_gui_request_timing_before key samples the test signal listener AFTER Main bootstrap submit_intent returns, before later native ticks. Episode timing starts after cue publication. Existing post-draw intervals retain their original physical scope. Groups are inclusive and must not be added as disjoint CPU.", "whole_request_render_intervals": _short_whole_frame_summary.duplicate(true), "pixel_capture_count": 0, "per_frame_world_debug_count": 0, "sampler_callback_timings": _short_sampler_callback_timings.duplicate(true), "sampler_callback_scope": "synchronous_original_test_bodies_excluding_awaits; first_visible_window_observation is nested in post_draw_capture_body; TIME_PROCESS is a one-second Main process_max including draw, not per-frame exclusive CPU", "render_interval_note": "Sampled actual post-draw intervals; retained samples are capped at 128 and are not an FPS denominator.", "visual_acceptance": false, "human_green": false, "production_green": false}
	_short_episode["presentation_cpu_profile_delta"] = _short_presentation_cpu_profile_delta(before, after)
	_short_episode["presentation_cpu_profile_scope"] = "Existing counter snapshots only; owned Screen and Planet cached once at Main bind, actual receipt stage resolved at most three cue/capture boundaries; no per-frame diagnostic getter; count/total differences require same Node, maxima remain lifetime maxima; missing before is NOT a zero baseline"
	if not observed_visible or samples.size() < 2 or int(_short_finish_counts.get(receipt_id, 0)) != 1:
		_fail("short actual mission must have visible attack stage, at least two actual rendered samples, and exact-once visual finish")
	# Persist before retry/terminal or even the outer goal continuation. A later
	# process loss cannot silently erase this already-completed episode evidence.
	if not _capture_root.is_empty():
		_write_json_evidence(_capture_root.path_join("first-local-military-episode.json"), _short_episode)
	_short_capture_running = false


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if not _failures.is_empty():
		_short_status = "FAIL"
	var report: Dictionary = {"schema": "V076NaturalFourthFirstMissionDiagnosticV1", "status": _short_status, "main_scene": MAIN_SCENE, "chapter_id": FOURTH_ID, "scope": "FIRST_MISSION_ONLY_NOT_FULL_CHAPTER_ACCEPTANCE", "source_binding": _short_binding, "production_source_bindings": SHORT_PRODUCTION_BINDINGS, "actual_experimental_flags": {"map_worker": OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER"), "private_damage_pending": OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING"), "ai_tick_pending": OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING")}, "renderer_information_once": _short_renderer_info, "normal_gameplay_configuration": {"player_count": 4, "seed": 20260930, "map_seed": 900626424, "region_count": 12, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED", "initial_assets": "six_colors_zero", "initial_facilities": "empty", "match_victory_policy": "chapter_goal_only"}, "standard_mode_rules_changed": false, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "actual_prerequisite_progress": _fourth_progress_summary(_chapter_baseline_progress), "actual_source_chain": _fourth_source_evidence, "actual_native_completions": _fourth_completions, "actual_gui_requests": _fourth_gui_military_requests, "actual_owner_private_acks": _fourth_private_acks, "actual_runtime_faults": _fourth_runtime_faults.duplicate(true), "actual_lifecycle": _fourth_lifecycle, "accepted_real_hand_actions": _loop_plays, "strategy_choices": _fourth_decisions, "actual_input_trace": _input_trace, "first_episode_path": _capture_root.path_join("first-local-military-episode.json"), "first_episode": _short_episode, "failure_only_recent_actual_receipts": _loop_receipts.slice(maxi(0, _loop_receipts.size() - 64)) if not _failures.is_empty() else [], "failure_only_publication_boundary": _flow.call("projection_publication_snapshot") if not _failures.is_empty() and _flow.has_method("projection_publication_snapshot") else {}, "failure_only_pending_tick_boundary": _flow.call("pending_submission_tick_snapshot") if not _failures.is_empty() and _flow.has_method("pending_submission_tick_snapshot") else {}, "executed_inherited_goal_checks": _chapter_checks, "passed_inherited_goal_checks": _chapter_passed_checks, "full_chapter_acceptance": false, "retry_checked": false, "terminal_checked": false, "pixels": 0, "direct_gameplay_commands": 0, "direct_authority_writes": 0, "human_green": false, "visual_acceptance": false, "production_green": false, "failures": _failures}
	if not _capture_root.is_empty():
		_write_json_evidence(_capture_root.path_join("first-mission-diagnostic-manifest.json"), report)
	print("%s|status=%s|goal_checks=%d|passed=%d|first_visual_finish=%d|pixels=0|full_chapter_acceptance=false|failures=%s|root=%s" % [SHORT_MARKER, _short_status, _chapter_checks, _chapter_passed_checks, int(_short_finish_counts.get(str(_short_cue.get("presentation_receipt_id", "")), 0)), JSON.stringify(_failures), _capture_root])
	if is_instance_valid(current_scene):
		var ending_scene := current_scene
		current_scene = null
		ending_scene.queue_free()
	await _frames(2)
	quit(0 if _short_status == "FIRST_MISSION_ONLY_PASS" and _failures.is_empty() else 1)