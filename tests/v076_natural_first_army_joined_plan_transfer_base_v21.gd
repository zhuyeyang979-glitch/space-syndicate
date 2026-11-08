extends "res://tests/v076_natural_kernel_failfast_diagnostic.gd"
## Derived V14 normal8p inputs, first PUBLIC resolved army; explicit map-motion diagnostic only.
## Actual pre/post-draw is connected before New Game; never reads pixels.
const FA_MARKER := "V076_NATURAL_FIRST_ARMY_JOINED_PLAN_TRANSFER_BASE_V21"
const FA_BINDINGS := {
	"scripts/v075/military/v075_military_mission_core.gd": "CE8899F979DA72DBEB3C62EC42D2ACBAD9EAF8CD53366C26C35F0037A972442B",
	"scripts/ui/v074/v074_sample_game_screen.gd": "0EB38127FEF11651BB45B999417C02B8B6D8E10015A9096C2682EDD5E2D60603",
	"tests/v076_natural_first_army_bounded_frame_capture.gd": "5AC0F46481A1ADC390DB5B256E41C47ED43A1DF73F79EB83437E110A67F63D1A",
	"scenes/main.tscn": "6224984C80953C2CC01A067A35DCD4959539BD5916C022E6CEC91CF99B76EDCD",
	"scenes/ui/v075/V075SampleGameScreen.tscn": "7348ACEC96DA91B453FCDA06FCEE8A4D9968546C5273A13DCDDB35B38E83BFED",
	"scenes/ui/MenuOverlay.tscn": "71E0E1ADFDD23977BDF65746F2D0A71B142B87754C62B8EA25898930338052BB",
	"scenes/ui/v076/V076WarehousePracticeReadOnlyOverlay.tscn": "865FE1E8D82B59772C522696C869E38172C7079422DD346AACB8356BCFAD0286",
	"scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd": "E0034BAEA043D9458B2EE876977510D470D1ACA5819422E88F5803BE6B89FF96",
	"scripts/presentation/v076_batch_combat_maintenance_pending.gd": "B9EF5F9281F69ADD7797BE3B3BBF47E818CA4D4FDFF63855A095C661BC3DC1E3",
	"scripts/presentation/v076_combat_attack_stage.gd": "43BD2F0ABF765FEE1830056CEA8C950DA9ED6EAECC72778840229B6ED8174BE5",
	"scripts/presentation/v076_facility_damage_plan_worker_job.gd": "84ABCC5C341D79F6681E4A5EFED6C90EA560F71D55774DFE6DACC7C53EB6EDD2",
	"scripts/presentation/v076_facility_damage_plan.gd": "26CD08FAD019F723830E0AD3B304F52920BE9F26ED6A2E3309EC82BAABA8E816",
	"scripts/presentation/v076_native_actor_acquisition_checkpoint.gd": "B716766EB83C253604C0D46412DF3B9E5BC8784A9345E9B42CC8423AE483018B",
	"scripts/presentation/v076_native_rollback_pre_read_stager.gd": "F0AF8FD6648DFAC764D8D90A0ED86D0F96430354C1D0CAFE2FD44B183D2CD19E",
	"scripts/presentation/v076_parallel_public_resolution_lanes.gd": "CD08F4C6F2ECA6F9D0BC8627C105EBFEB8673108FD2765C18311096E273AF04A",
	"scripts/presentation/v076_player_snapshot_tail.gd": "2D4EA044CA14BC1D3DE0907F309753856ABCCC38ACBEF5D3EA65EA8EDC18B288",
	"scripts/presentation/v076_presentation_animation_director.gd": "12A70D31E5C65704393BC211C3AAE2594CAAAC900C441102B1FD0D205637183D",
	"scripts/presentation/v076_public_dbg_monster_arrangement.gd": "61ABD97CE3303B05D42E829EC549A3684BF073EBBD66DB4A173A4ACC40B9DCF4",
	"scripts/ui/bottom_countdown_bar.gd": "2939BAFD762E9C1DC343AB66DB2155F7D35220681F468E958B6249D083CC1ED8",
	"scripts/ui/map/planet_city_marker.gd": "FB1500DA5D9ECD8902F72928A96F6B73E9AE589EAB4FBA0B7B57CB5CF0E23B51",
	"scripts/ui/menu_overlay.gd": "645F0571E2108199A0587B0093E0338BE4955F901FCC2DDBD667AE26E01CFF25",
	"scripts/ui/menu_root_lobby.gd": "279C922FC6FBBE99EBAB39DE61DCEBC7017FE9409B472AAE66068C3F009F3B95",
	"scripts/ui/planet_map_view.gd": "89D6EF9C232CA84D46362E76FFCEDD661BB731259A583D0860A81CE29B587C0D",
	"scripts/ui/planet_board.gd": "24747AE99AE3C83BB58845A015FD5234293F8E8726A909A3E3D625BD48E27841",
	"scripts/ui/v075/v075_combat_player_surface.gd": "3AAD1CEA916A2DB6151B0B9B08356728FD3B97936A48D3515F7E8E6E8FA13A29",
	"scripts/ui/v075/v075_new_game_loading_overlay.gd": "00B4816EB8A82447BDAA9E8DBEBCD9B075412C43C97259926CF547CD29762E44",
	"scripts/ui/v075/v075_public_action_arrangement.gd": "E7C9BE8F8DE0078E077CC0F04C023E7EE0BEA3AF727ECBB270DF5592020DF9D4",
	"scripts/ui/v075/v075_sample_game_screen.gd": "B468162E9B7CA3C6571AD3598CC715D0C8E72F509DD825D481D0983B28CE95C6",
	"scripts/ui/v076/v076_chapter_selection_panel.gd": "94DF3BC9980986675C274CCB5ECE515A71D526253C5ABFE85737E31D113767E3",
	"scripts/ui/v076/v076_monster_confirm_edge_observer.gd": "4216BE2D84457E4D9A48538369EB77CA1D86591D52F31D1CA71C686B9A098CEB",
	"scripts/ui/v076/v076_monster_target_commitment.gd": "CA0EC8FD1AA0E83E6496075B6219083A77902C9A2236C912D18078D29E192B85",
	"scripts/ui/v076/v076_readable_card_detail.gd": "0C9937B4E4DE5B7215FCBAD5561F1610A8A61C0661DF4FF1BD339D6F17FEFD89",
	"scripts/ui/v076/v076_warehouse_practice_readonly_overlay.gd": "3E09C38C3D079CF9B8DB75E9CD9905FB8CDCE81E6BF572E00FFA1FB061753216",
	"scripts/v07_adapters/v07_canonical_data_codec.gd": "F193745779D7FEDCCBB18BB880545EFF48985C7CCA8A360D686CD51CE58CBDD9",
	"scripts/v07_semantic/v07_asset_batch_core.gd": "E3F3C34D025E9111A398EF74CDF45C825781CD5E542557B4FB0155ED04B06EAD",
	"scripts/v07_semantic/v07_dbg_deck_core.gd": "09A9FE7EF7ADA808EF281F235A248C279036CD532B7D3068501C50E4EA14E50E",
	"scripts/v07_semantic/v07_track_acquisition_authority_port.gd": "BCD344BBC47235E461838F57C66B14CC8258DF7F7FC3E8621A799E201E94FE86",
	"scripts/v07_semantic/v07_unified_card_track_core.gd": "1537FFD8EF9514FF28A50D32CE80976A5A73A55EF370289041DB7DCAC0A75D7D",
	"scripts/v073_runtime/v073_sample_runtime_owner.gd": "73FB4E32CE74663CF89B44731D5EE2E10295FB5C9476D22FF931283E0CBCE7AB",
	"scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd": "B0AFB6891956C818F3BDDD1491195E5C5CCEB16F722DBC6528B4B7364AA1BFBD",
	"scripts/v074/facility/v074_facility_runtime_core.gd": "30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F",
	"scripts/v074/track/v074_shared_sushi_track_core.gd": "9F96D2D6CCDEE44508709F5117E1988220F31EE5281AB6A5414F6591BE046CFB",
	"scripts/v074/warehouse/v074_warehouse_card_catalog.gd": "E1D39C7793AA2C61CD3E8DD3FE984159458C831D75AEAB38A2A001FA5B5E509C",
	"scripts/v074/warehouse/v074_warehouse_runtime_policy.gd": "8270BDA05E0D518959E14D824910FD9A2665732EF13CCFF61CC829BB4601D285",
	"scripts/v075_runtime/v075_application_flow.gd": "916B9073CD6F68DAE276E9BB54A18D10C2AC4FFFE08DB93C6CA47EF0703CC05E",
	"scripts/v075_runtime/v075_runtime_owner.gd": "858D63A97E0A7CBC4860EA333AA51147B73BA17B64A5295C3412CC91EF66443B",
	"scripts/v075/ai/v075_combat_ai_adapter.gd": "5864188BE9236D5EFDE8D123260E972DD1C6B23DDAFB467D077F32F07ED12EF5",
	"scripts/v075/cards/v075_card_definition_registry.gd": "0A06F99A7ED010595865ED7D1C339FE15516586891E60C2C912729A745D92932",
	"scripts/v075/combat/v075_facility_combat_damage_bridge.gd": "053299B83B352CB12DF92DCB197E55247F80DB769540D6D06AF73D0E3E69878A",
	"scripts/v075/monster/v075_monster_source_core.gd": "D3F9F9D47AA9DEF1436F44AA88CE1BC644DE0583E2F9DA230B16D454C1038850",
	"scripts/v075/runtime/v075_combat_runtime_owner.gd": "B150DD4F3BBADC2395B114E78B52C24D2BAE2147A8F14CB74B8D11E2DC5B56A0",
	"scripts/v075/runtime/v075_public_action_batch_core.gd": "BB75F1EEC3D5F5F0AF6F22E916F6EE92D0EBB2489CC7085163A2428730A5E994",
	"scripts/v076/chapter/v076_chapter_coordinator.gd": "1022E5399468191ADBD251BDB155151EA3BCFB3DD7B62CA05E51AAA103FEF6DA",
	"scripts/v076/chapter/v076_chapter_objective_adapter.gd": "D1C4B8E87CEA5137E0AEA1DF0307CC700102B90C160340E0166BB03A0370B058",
	"scripts/v076/chapter/v076_military_chapter_objective.gd": "222C6675E3F72B7E887081AFA86CA3DB5FAC4BDAA310AAFD398C9E319E3F7C68",
	"scripts/v076/chapter/v076_military_chapter_witness.gd": "185B0912B82A71F49A6BA5D1883DAB0F870A8FA8747F15FF8B297A81ECA107A6",
	"scripts/v076/diagnostics/v076_ai_observation_witness_hashes.gd": "69FBBF71B8930B1A12C9E2D8EAA19E35CC6B40EDCA02968E92A6B417CA77E827",
	"scripts/v076/direct_action/v076_military_withdrawal_identity.gd": "C9236C66578DD1B8DC821D1ACBDA8CAD81E29C22DB11480AA807E63B1B2CFFFB",
	"scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd": "A69C16D54E2C978CCFF4468F459C15D10926AB3869E8FB462313D49E1D3FE734",
	"scripts/v076/direct_action/v076_v075_production_adapter_v1.gd": "986AD371F0EFFD6A25CA6EA9FCE5FFE1F52E3F92A856B5A7E1A3880F61950CD6",
	"scripts/v076/simulation/v076_authority_success_validator.gd": "72C27279DCCA4CFCD0CD86695AF02CAEA5D5A54E0AFA7064F89ED31558541A72",
	"scripts/v076/simulation/v076_deterministic_kernel.gd": "4EDF2B638198DCFB642E85F33CE0E5358BCD9A2A30B05DDBC77CACFF4A92E639",
	"tests/v076_human_chain_observation_helper.gd": "6D75291D2A8386950EB837EC5AA2C5C87875C61551B2736BA351D7789D65688A",
	"tests/v076_natural_combat_debt_recovery_capture.gd": "3B7FA87E7D20C036DE7DA3124182196D9A642AB9FAD14C096E3F885BCBE868BD",
	"tests/v076_natural_combat_projection_sections_profile.gd": "306569D9A8B8C7896D7345DE9D5E2812B62F6E5D22081944BB136B70A4E770D6",
	"tests/v076_natural_combat_publication_ledger_profile.gd": "8901CA8D4DE641D934D1DBBB486D56F92B6BE1054BB4B1412B577620FFA36EE8",
	"tests/v076_natural_kernel_failfast_diagnostic.gd": "D5F94A8FD05433A89F8534E1FF1B4DE3BA4DF7D168BEC53F3CC51B4C9F2F9967",
	"tests/v076_natural_pending_ack_capture.gd": "71F8249B36709D91249D7262CFA094775A43AF946D67E555D763A2E16A504157",
	"tests/v076_terminal_gui_route_readonly_observer.gd": "10F2B41754B8525CFCE992C30A039EA4AF96DE4BA2B6713529C332C238D57006",
	"tests/v076_terminal_presentation_observer.gd": "7D8C7D4E88AC15F014BD09ED1637090B7C20A7AE8F94A6FEA4C1C49EC201772F",
	"tools/launch_local_playtest.ps1": "68AAD96828031ABAF93FC2D93AA822E68C7E6EDCEC8C6B2B5B1D1307701080C3",
	"scripts/CardUI.gd": "6FE462F252C521819445F41C64339F46806195A904EB8E92BE6E9FC444320A57",
	"scripts/ui/v076/v076_chapter_goal_readable_layout.gd": "FF81AD7ACB0149A312832B1B5736F924F0EAEBB9C770941CBE846C9A70A7AD6C",
}
const FA_FLAGS := {
	"SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER": "1",
	"SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING": "1",
	"SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING": "1",
	"V076_PARALLEL_PUBLIC_LANES_EXPERIMENT": "1",
	"SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING": "1",
	"SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE": "0",
	"V076_MAP_MOTION_CPU_PROFILE": "0",
	"V076_KERNEL_COMPLETE_SUCCESS_VALIDATION": "1",
	"V076_CARD_DETAIL_OWNED_CLOSE_PREFILTER": "1",
	"V076_NATIVE_REGISTRATION_REUSE": "1",
	"V076_MONSTER_MODE_SAME_CALL_STATE_READ": "1",
	"V076_PLANET_STATIC_GEOMETRY_MEMO": "0",
	"V076_MONSTER_SINGLE_CARD_PREBIND_BATCH": "0",
	"V076_KERNEL_COMMAND_HASH_CHAIN_REUSE": "0",
	"V076_NATIVE_PREPARE_LOCAL_READS": "0",
	"V076_NATIVE_PREPARE_LOCAL_FULL_HASH": "0",
	"V076_BOUNDED_PUBLIC_RAIL_RENDER": "0",
	"V076_SINGLE_EMBEDDED_PLANET_PAYLOAD": "0",
	"V076_EXPANDED_PLAYFIELD_LAYOUT": "0",
}
const FA_ROW_CAP := 256
const FA_MANIFEST_BYTES := 196608
var _fa_cue: Dictionary = {}
var _fa_cue_usec := 0
var _fa_done := false
var _fa_observing := false
var _fa_last_post_usec := 0
var _fa_last_pre_usec := 0
var _fa_last_pre_process := 0
var _fa_before: Array[Dictionary] = []
var _fa_during: Array[Dictionary] = []
var _fa_draw_count := 0
var _fa_draw_total_usec := 0
var _fa_draw_max_usec := 0
var _fa_first_post_usec := 0
var _fa_first_pre_usec := 0
var _fa_threshold_counts := {"33334": 0, "100000": 0, "500000": 0}
var _fa_recorder_total_usec := 0
var _fa_recorder_max_usec := 0
var _fa_recorder_count := 0
var _fa_cue_observer_usec := 0
var _fa_omitted_draw_rows := 0
var _fa_episode: Dictionary = {}
var _fa_sources: Dictionary = {}
var _fa_renderer: Dictionary = {}
var _fa_visible_begin: Dictionary = {}
var _fa_visible_end: Dictionary = {}
var _fa_cue_tick: Dictionary = {}

func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + HUMAN_NATURAL_WALL_TIMEOUT_MS
	_capture_root = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	_no_frame_readback = true
	_accept_new_captures = true
	_fault_report_path = _capture_root.path_join("kernel-fatal.json")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or FileAccess.file_exists(_capture_root.path_join("manifest.json")):
		_fail("first army requires fresh guarded E evidence")
		_capture_root = ""
	if DisplayServer.get_name() == "headless" or OS.get_environment("V076_COMBAT_NO_FRAME_READBACK") != "1":
		_fail("first army requires headed Hidden/no-frame-readback")
	if not _test_input_defer_enabled:
		_fail("existing test input defer during episode must be enabled")
	for flag: String in FA_FLAGS:
		var expected_flag: String = str(FA_FLAGS[flag])
		if flag == "V076_SINGLE_EMBEDDED_PLANET_PAYLOAD":
			expected_flag = OS.get_environment("V076_TEST_SINGLE_PAYLOAD_EXPECTED")
			if expected_flag not in ["0", "1"]:
				_fail("explicit single-payload experiment expectation required")
		elif flag == "V076_MAP_MOTION_CPU_PROFILE":
			expected_flag = OS.get_environment("V076_TEST_MAP_MOTION_EXPECTED")
			if expected_flag not in ["0", "1"]:
				_fail("explicit map-motion diagnostic expectation required")
		if OS.get_environment(flag) != expected_flag:
			_fail("qualified default flag differs: " + flag)
	for path: String in FA_BINDINGS:
		var actual := FileAccess.get_sha256("res://" + path).to_upper()
		_fa_sources[path] = {"expected": FA_BINDINGS[path], "actual_before": actual}
		if actual != str(FA_BINDINGS[path]):
			_fail("new leaf source binding differs: " + path)
	if not _failures.is_empty():
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("cannot create guarded E evidence")
		await _finish()
		return
	_fault_probe_enabled = true
	_fa_renderer = {"display_server": DisplayServer.get_name(), "engine_arguments": OS.get_cmdline_args(), "low_processor_usage_mode": OS.get("low_processor_usage_mode"), "engine_max_fps": Engine.get("max_fps"), "vsync_mode": DisplayServer.window_get_vsync_mode(root.get_window_id()), "pixels": 0}
	root.size = TEST_VIEWPORT
	root.content_scale_size = TEST_VIEWPORT
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("formal Main could not load")
		await _finish()
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	_flow = _application.get_node_or_null("V075RuntimeComposition") as Node
	_runtime = _flow.get_node_or_null("V075RuntimeOwner") as Node if _flow != null else null
	_surface = _screen.find_child("CombatSurface", true, false) as Control if _screen != null else null
	if not is_instance_valid(_screen) or not is_instance_valid(_flow) or not is_instance_valid(_runtime) or not is_instance_valid(_surface):
		_fail("formal Main Screen/Flow/Owner/Surface unavailable")
		await _finish()
		return
	_flow.connect("receipt_ready", _on_application_receipt)
	_surface.connect("combat_observatory_animation_finished", _on_animation_finished)
	RenderingServer.frame_pre_draw.connect(_fa_on_pre_draw)
	RenderingServer.frame_post_draw.connect(_fa_on_post_draw)
	_fa_observing = true
	if not await _start_from_normal_menu() or not await _wait_match_started(20000):
		_fail("normal New Game did not finish")
		await _finish()
		return
	_consumer = _flow.call("combat_presentation_consumer") as Node
	if not is_instance_valid(_consumer) or not _consumer.has_signal("presentation_cue_ready"):
		_fail("production public consumer unavailable")
		await _finish()
		return
	_consumer.connect("presentation_cue_ready", _on_public_combat_cue)
	var skip := _visible_button("CoachSkipAll")
	if skip != null:
		await _click_button(skip, "normal_coach_skip_all")
		await _frames(6)
	_next_drive_msec = Time.get_ticks_msec() + 1000
	while Time.get_ticks_msec() < _deadline_msec and _failures.is_empty() and not _fa_done:
		await process_frame
		_record_phase()
		if int(_runtime.get("_batch_number")) > 12 and _fa_cue.is_empty():
			_fail("first army not reached within12 original batches")
			break
		if str(_runtime.get("_phase")) in ["settled", "failed"] and not _capture_running:
			_fail("original match ended before first resolved army")
			break
		if Time.get_ticks_msec() >= _next_drive_msec and not _capture_running:
			await _drive_normal_actions()
			_next_drive_msec = Time.get_ticks_msec() + 700
	_accept_new_captures = false
	if _capture_running:
		var deadline := mini(_deadline_msec + EPISODE_TIMEOUT_MS, int(_fa_cue_usec / 1000) + EPISODE_TIMEOUT_MS)
		while _capture_running and Time.get_ticks_msec() < deadline:
			await process_frame
	if not _fa_done and _failures.is_empty():
		_fail("original360s first-army deadline expired")
	_fa_observing = false
	# Ordinary Pause AFTER measuring, uses inherited official ACK/FIFO.
	var pause := _visible_button("PauseButton")
	if pause != null and not await _click_button(pause, "first_army_end_normal_pause"):
		_fail("post-witness Pause failed original ACK")
	await _finish()

func _on_public_combat_cue(cue: Dictionary) -> void:
	if _finished or not _accept_new_captures or not _fa_cue.is_empty():
		return
	var kind := str(cue.get("event_kind", ""))
	var payload: Dictionary = cue.get("public_payload", {}) as Dictionary
	if kind not in ["military_region_assault", "military_monster_assault"] or str(payload.get("outcome", "")) != "resolved":
		return
	if str(cue.get("audience_scope", "")) != "PUBLIC" or str(cue.get("presentation_receipt_id", "")).is_empty() or str(cue.get("source_receipt_id", "")).is_empty() or str(cue.get("source_receipt_fingerprint", "")).is_empty():
		_fail("resolved army cue lacks public stable source identity")
		return
	var start := Time.get_ticks_usec()
	_fa_cue_usec = start
	_fa_cue = cue.duplicate(true)
	_fa_cue["observed_wall_msec"] = Time.get_ticks_msec() - _started_msec
	_fa_cue["observed_runtime_match_id"] = str(_runtime.get("_match_id"))
	var kernel: Node = _flow.get("_v076_kernel") as Node
	_fa_cue_tick = {"kernel_tick": kernel.get("_current_tick") if is_instance_valid(kernel) else null, "owner_last_committed_tick": _runtime.get("_v076_last_committed_tick"), "owner_batch": _runtime.get("_batch_number"), "flow_pending_tick": _flow.get("_v076_ai_pending_tick"), "process_frame": Engine.get_process_frames(), "frames_drawn": Engine.get_frames_drawn(), "last_post_draw_usec": _fa_last_post_usec, "cue_usec": start}
	_public_cues.append(_fa_cue.duplicate(true))
	_capture_running = true
	_test_thin_sampling_active = true
	_capture_requested_count = 1
	_fa_cue_observer_usec = Time.get_ticks_usec() - start
	call_deferred("_fa_capture_first_army")

func _fa_on_pre_draw() -> void:
	if not _fa_observing:
		return
	_fa_last_pre_usec = Time.get_ticks_usec()
	_fa_last_pre_process = Engine.get_process_frames()
	if _fa_cue_usec > 0 and _fa_first_pre_usec == 0:
		_fa_first_pre_usec = _fa_last_pre_usec

func _fa_on_post_draw() -> void:
	if not _fa_observing:
		return
	var started := Time.get_ticks_usec()
	var interval := started - _fa_last_post_usec if _fa_last_post_usec > 0 else 0
	var row := {"post_draw_usec": started, "previous_post_draw_usec": _fa_last_post_usec, "interval_usec": interval, "last_pre_draw_usec": _fa_last_pre_usec, "pre_to_post_usec": maxi(0, started - _fa_last_pre_usec), "process_frame": Engine.get_process_frames(), "process_frame_at_pre_draw": _fa_last_pre_process, "frames_drawn": Engine.get_frames_drawn(), "cue_already_published": _fa_cue_usec > 0}
	if _fa_cue_usec == 0:
		_fa_before.append(row)
		if _fa_before.size() > 8:
			_fa_before.pop_front()
	else:
		if _fa_first_post_usec == 0:
			_fa_first_post_usec = started
		_fa_draw_count += 1
		_fa_draw_total_usec += interval
		_fa_draw_max_usec = maxi(_fa_draw_max_usec, interval)
		for threshold: String in _fa_threshold_counts:
			if interval > int(threshold):
				_fa_threshold_counts[threshold] = int(_fa_threshold_counts[threshold]) + 1
		if _fa_during.size() < FA_ROW_CAP:
			_fa_during.append(row)
		else:
			_fa_omitted_draw_rows += 1
	_fa_last_post_usec = started
	var observer_usec := Time.get_ticks_usec() - started
	_fa_recorder_total_usec += observer_usec
	_fa_recorder_max_usec = maxi(_fa_recorder_max_usec, observer_usec)
	_fa_recorder_count += 1

func _fa_capture_first_army() -> void:
	var receipt := str(_fa_cue.get("presentation_receipt_id", ""))
	var deadline := int(_fa_cue_usec / 1000) + EPISODE_TIMEOUT_MS
	# Real visibility read until the actual receipt reaches its unfinished stage.
	# Initial visibility polling cost is included, not called free observer CPU.
	while Time.get_ticks_msec() < deadline:
		if int(_finish_counts.get(receipt, 0)) != 0:
			break
		var observation: Dictionary = _window_observation(receipt, 0)
		var stage: Dictionary = observation.get("stage", {}) as Dictionary
		if str(observation.get("actual_receipt_id", "")) == receipt and bool(observation.get("visible", false)) and bool(observation.get("animation_pending", false)) and str(stage.get("event_kind", "")) == str(_fa_cue.get("event_kind", "")) and not bool(stage.get("finished", true)):
			_fa_visible_begin = observation
			break
		await process_frame
	if _fa_visible_begin.is_empty():
		_fail("actual army never reached its own visible unfinished stage")
	while _failures.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
		if Time.get_ticks_usec() - _fa_cue_usec >= CAPTURE_DURATION_MS * 1000 and _fa_draw_count >= 2 and int(_finish_counts.get(receipt, 0)) == 1:
			break
	_fa_observing = false
	_test_thin_sampling_active = false
	var stop := Time.get_ticks_usec()
	_fa_visible_end = _window_observation(receipt, int((stop - _fa_cue_usec) / 1000))
	var finish := int(_finish_counts.get(receipt, 0))
	if finish != 1:
		_fail("actual army must finish exactly once")
	if _fa_draw_count < 2 or _fa_first_post_usec <= _fa_cue_usec or _fa_before.is_empty():
		_fail("actual army lacks real pre/post-cue draw boundaries")
	if _fa_first_pre_usec < _fa_cue_usec:
		_fail("no real pre-draw reached after army cue")
	if stop - _fa_cue_usec < CAPTURE_DURATION_MS * 1000 or Time.get_ticks_msec() >= deadline:
		_fail("first army did not complete its4second witness within original45second deadline")
	_fa_episode = {"schema": "V076NaturalFirstArmyWholeDispatchFrameWitnessV1", "actual_public_cue": _fa_cue, "actual_source_receipt_id": _fa_cue.get("source_receipt_id"), "actual_presentation_receipt_id": receipt, "first_cue_tick": _fa_cue_tick, "cue_usec": _fa_cue_usec, "end_usec": stop, "duration_from_cue_usec": stop - _fa_cue_usec, "pre_cue_actual_draw_edges": _fa_before, "post_cue_actual_draw_edges": _fa_during, "actual_post_draw_count": _fa_draw_count, "draw_interval_total_usec": _fa_draw_total_usec, "max_actual_post_draw_interval_usec": _fa_draw_max_usec, "threshold_counts": _fa_threshold_counts, "omitted_draw_rows": _fa_omitted_draw_rows, "row_cap": FA_ROW_CAP, "cue_to_first_pre_draw_usec": _fa_first_pre_usec - _fa_cue_usec, "cue_to_first_post_draw_usec": _fa_first_post_usec - _fa_cue_usec, "first_pre_to_post_draw_usec": _fa_first_post_usec - _fa_first_pre_usec, "cue_observer_usec": _fa_cue_observer_usec, "draw_recorder_count": _fa_recorder_count, "draw_recorder_total_usec": _fa_recorder_total_usec, "draw_recorder_max_usec": _fa_recorder_max_usec, "animation_finish_count": finish, "animation_finish_evidence": _finish_evidence.get(receipt, {}), "visible_unfinished_begin": _fa_visible_begin, "visible_end": _fa_visible_end, "pixels": 0, "perframe_authority_or_debug_reads": 0, "initial_visibility_poll_included_in_measurement": true, "test_calls_tick_or_dispatch": 0, "scope": "Continuous post_draw starts before formal New Game. First cue-containing interval begins at previous actual post_draw and includes production tick before publication plus synchronous dispatch after publication. Cue-to-first-pre/post-draw is explicit. Inclusive wall time, not isolated CPU; first army plus4seconds only."}
	_episodes.append(_fa_episode)
	_capture_running = false
	_fa_done = finish == 1 and _fa_draw_count >= 2 and not _fa_visible_begin.is_empty() and stop - _fa_cue_usec >= CAPTURE_DURATION_MS * 1000 and Time.get_ticks_msec() < deadline
	print(FA_MARKER + "|episode=first_army|finish=" + str(finish))

func _finish() -> void:
	if _finished:
		return
	_fa_observing = false
	_fault_probe_enabled = false
	for path: String in FA_BINDINGS:
		if _fa_sources.has(path):
			var actual := FileAccess.get_sha256("res://" + path).to_upper()
			(_fa_sources[path] as Dictionary)["actual_after"] = actual
			if actual != str(FA_BINDINGS[path]):
				_fail("source changed during witness: " + path)
	if not _fa_done and _failures.is_empty():
		_fail("no complete first-army witness")
	var manifest := {"schema": "V076NaturalFirstArmyBoundedManifestV1", "status": "PASS" if _failures.is_empty() else "FAIL", "natural_gameplay": true, "main_scene": MAIN_SCENE, "normal_ui_configuration": _normal_configuration, "strategy": HUMAN_NATURAL_STRATEGY_V5, "first_army_may_be_AI": true, "local_army_chain_claimed": false, "fixture_count": 0, "direct_authority_hand_asset_writes": 0, "new_rules_inputs": 0, "default_flags": FA_FLAGS, "source_bindings_before_after": _fa_sources, "frozen_parent_stale_bindings_replaced_in_new_leaf_only": true, "renderer": _fa_renderer, "original_wall_timeout_ms": HUMAN_NATURAL_WALL_TIMEOUT_MS, "original_episode_timeout_ms": EPISODE_TIMEOUT_MS, "original_ACK_timeouts_inherited": true, "episode": _fa_episode, "input_trace": _input_trace, "application_receipts": _receipt_trace, "phase_trace": _phase_trace, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "failures": _failures, "fluidity_claimed": false, "visual_acceptance": false, "full_loop_or_recovery_claimed": false, "manifest_byte_limit": FA_MANIFEST_BYTES}
	# Keep all original traces in ordered, byte-verified, individually bounded files.
	for trace_name: String in ["input_trace", "application_receipts", "phase_trace"]:
		manifest[trace_name] = _fa_store_full_trace(trace_name, manifest[trace_name] as Array)
	manifest["status"] = "PASS" if _failures.is_empty() and _fa_done else "FAIL"
	manifest["failures"] = _failures.duplicate()
	manifest["screen_steps_experiment"] = {"selected_flag": OS.get_environment("V076_SCREEN_PROJECTION_STEPS"), "current_screen_steps_after_timing": _screen.call("screen_projection_steps_snapshot") if is_instance_valid(_screen) else {}, "no_perframe_profile_added": true}
	var encoded := JSON.stringify(_json_safe(manifest)) + "\n"
	if encoded.to_utf8_buffer().size() > FA_MANIFEST_BYTES:
		_fail("manifest exceeds192KiB; no silent evidence discarding")
		manifest["status"] = "FAIL"
		manifest["failures"] = _failures.duplicate()
		encoded = JSON.stringify(_json_safe(manifest)) + "\n"
	if not _capture_root.is_empty():
		var path := _capture_root.path_join("manifest.json")
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			_fail("manifest write failed")
		else:
			file.store_string(encoded)
			file.close()
			if FileAccess.get_file_as_string(path) != encoded:
				_fail("manifest exact readback failed")
	_finished = true
	var status := "PASS" if _failures.is_empty() and _fa_done else "FAIL"
	print(FA_MARKER + "|status=" + status + "|draws=" + str(_fa_draw_count) + "|max_usec=" + str(_fa_draw_max_usec))
	quit(0 if status == "PASS" else 1)

func _fa_store_full_trace(label: String, rows: Array) -> Dictionary:
	var pages: Array[Dictionary] = []
	var offset: int = 0
	while offset < rows.size():
		var count: int = mini(32, rows.size() - offset)
		var encoded: String = ""
		while count > 0:
			var packet: Dictionary = {"schema": "V076FirstArmyFullTracePageV1", "trace": label,
				"row_start": offset, "row_count": count, "total_rows": rows.size(),
				"rows": rows.slice(offset, offset + count)}
			encoded = JSON.stringify(_json_safe(packet)) + "\n"
			if encoded.to_utf8_buffer().size() <= FA_MANIFEST_BYTES:
				break
			count -= 1
		if count == 0:
			_fail("single trace row exceeds original192KiB bound: " + label)
			return {"failed": true, "full_original_rows_retained": false}
		var basename: String = label + "-%03d.json" % pages.size()
		var path: String = _capture_root.path_join(basename)
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			_fail("full trace sidecar write failed: " + label)
			return {"failed": true, "full_original_rows_retained": false}
		file.store_string(encoded)
		file.close()
		if FileAccess.get_file_as_string(path) != encoded:
			_fail("full trace sidecar byte readback failed: " + label)
		pages.append({"file": basename, "row_start": offset, "row_count": count,
			"bytes": encoded.to_utf8_buffer().size(), "sha256_utf8": encoded.sha256_text()})
		offset += count
	return {"schema": "V076FirstArmyFullTraceIndexV1", "total_rows": rows.size(),
		"pages": pages, "full_original_rows_retained": offset == rows.size(),
		"purpose": "Exact original trace in bounded files; no authority or performance changes."}
