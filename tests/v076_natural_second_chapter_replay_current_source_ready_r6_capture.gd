extends "res://tests/v076_natural_second_chapter_warehouse_resume_capture.gd"

# Leaf-only natural replay of the current revision-three commodity/warehouse
# lesson. Ancestors and production rules remain unchanged.
const ChapterReadyHelper := preload("res://tests/v076_natural_chapter_publication_ready_helper.gd")
const CURRENT_CHAPTER_READY_HELPER_SHA := "d9181a2e7b16fafcf99c89812fa494864bbbe19191311b0a8fd51c250ce338a9"
const ReplayIdentity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const CURRENT_REPLAY_DEFAULT_FLAGS := {
	"SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER": "1",
	"SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING": "1",
	"SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING": "1",
	"V076_PARALLEL_PUBLIC_LANES_EXPERIMENT": "1",
	"SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING": "1",
	"V076_SCREEN_PROJECTION_STEPS": "1",
	"V076_MILITARY_CLAIM_SCOPED_WITHDRAWAL": "1",
	"V076_MILITARY_PROJECTION_CONTINUATION": "1",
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
	"V076_STATIC_DISTRICT_NODE_REUSE": "0",
	"V076_PLANET_BOUNDED_UI_REFRESH": "0",
	"V076_EXPANDED_PLAYFIELD_LAYOUT": "0"
}
const CURRENT_REPLAY_SOURCE_BINDINGS := {
	"res://scenes/main.tscn": "6224984c80953c2cc01a067a35dcd4959539bd5916c022e6cec91cf99b76edcd",
	"res://scenes/runtime/V075RuntimeComposition.tscn": "d64ce37daa3634a97ce6fb3cfb5d4b40182839832d62922c7999441762f9f0b9",
	"res://scenes/ui/map/PlanetDistrictNode.tscn": "58dd92d0a3f94f648fc9eb750fc49736d6c955f50e8249008b73604023446349",
	"res://scenes/ui/MenuOverlay.tscn": "71e0e1adfdd23977bdf65746f2d0a71b142b87754c62b8ea25898930338052bb",
	"res://scenes/ui/PlanetBoard.tscn": "f187ef008cf4fd60130261f92a008781cad73ed189fa134c81ed42f91b3b4273",
	"res://scenes/ui/PlanetMapView.tscn": "ba9c576444a90a083700b3e0022e8b6b83d7e943b3cc16e70b7662d72e578b07",
	"res://scenes/ui/V073SampleGameScreen.tscn": "2d9ad96839d15bb4642e1538ef4eab8f6182cf30f15b14e22ebacc861d5262e9",
	"res://scenes/ui/v075/V075SampleGameScreen.tscn": "7348acec96da91b453fcda06fcee8a4d9968546c5273a13dcddb35b38e83bfed",
	"res://scenes/ui/v076/v076_chapter_goal_readable_layout.tscn": "eccd01b111a88883f936b8cef6ba2deda814f6feb47c35584915f4cf758fcef1",
	"res://scenes/ui/v076/v076_vertical_supply_rail_layout.tscn": "c67f8489bcd5443ae1dee0345560781ddd71487e97e1e0cdfc18379ff501f59b",
	"res://scenes/ui/v076/V076ChapterSelectionPanel.tscn": "136091f659023328b2e6ea64066f095cf302500866699b0e47f97c56897d9e4c",
	"res://scenes/ui/v076/V076WarehousePracticeReadOnlyOverlay.tscn": "865fe1e8d82b59772c522696c869e38172c7079422dd346aacb8356bcfad0286",
	"res://scripts/CardUI.gd": "6fe462f252c521819445f41c64339f46806195a904eb8e92be6e9fc444320a57",
	"res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd": "e0034baea043d9458b2ee876977510d470d1aca5819422e88f5803be6b89ff96",
	"res://scripts/presentation/v076_batch_combat_maintenance_pending.gd": "b9ef5f9281f69add7797be3b3bbf47e818ca4d4fdff63855a095c661bc3dc1e3",
	"res://scripts/presentation/v076_combat_attack_stage.gd": "43bd2f0abf765fee1830056cea8c950da9ed6eaecc72778840229b6ed8174be5",
	"res://scripts/presentation/v076_facility_damage_plan_worker_job.gd": "84abcc5c341d79f6681e4a5efed6c90ea560f71d55774dfe6dacc7c53eb6edd2",
	"res://scripts/presentation/v076_facility_damage_plan.gd": "26cd08fad019f723830e0ad3b304f52920be9f26ed6a2e3309ec82baaba8e816",
	"res://scripts/presentation/v076_native_actor_acquisition_checkpoint.gd": "b716766eb83c253604c0d46412df3b9e5bc8784a9345e9b42cc8423ae483018b",
	"res://scripts/presentation/v076_native_rollback_pre_read_stager.gd": "f0af8fd6648dfac764d8d90a0ed86d0f96430354c1d0cafe2fd44b183d2cd19e",
	"res://scripts/presentation/v076_parallel_public_resolution_lanes.gd": "cd08f4c6f2eca6f9d0bc8627c105ebfeb8673108fd2765c18311096e273af04a",
	"res://scripts/presentation/v076_player_snapshot_tail.gd": "2d4ea044ca14bc1d3de0907f309753856abccc38acbef5d3ea65ea8edc18b288",
	"res://scripts/presentation/v076_presentation_animation_director.gd": "12a70d31e5c65704393bc211c3aae2594caaac900c441102b1fd0d205637183d",
	"res://scripts/presentation/v076_public_dbg_monster_arrangement.gd": "61abd97ce3303b05d42e829ec549a3684bf073ebbd66db4a173a4acc40b9dcf4",
	"res://scripts/ui/bottom_countdown_bar.gd": "2939bafd762e9c1dc343ab66db2155f7d35220681f468e958b6249d083cc1ed8",
	"res://scripts/ui/map/planet_city_marker.gd": "fb1500da5d9ecd8902f72928a96f6b73e9ae589eab4fba0b7b57cb5cf0e23b51",
	"res://scripts/ui/map/planet_district_node.gd": "df907533864d385c0e69c1709924a3f3fa3ea69850edc2215d8080926bc0c06c",
	"res://scripts/ui/menu_overlay.gd": "645f0571e2108199a0587b0093e0338be4955f901fcc2ddbd667ae26e01cff25",
	"res://scripts/ui/menu_root_lobby.gd": "279c922fc6fbbe99ebab39de61dcebc7017fe9409b472aae66068c3f009f3b95",
	"res://scripts/ui/planet_board.gd": "a01fafe307ebd895fe201828209e0429ba02ed63e4d7a3d5f5f4879334feb56c",
	"res://scripts/ui/planet_map_view.gd": "1f945cbe13fe0ef39311d79326f8acccaba08982312a57d29528267f53425e16",
	"res://scripts/ui/v073/v073_sample_game_screen.gd": "6fb50ef3c639efc1b9ee51f79b1cf5cbe914c9739c80c33a97e15a0bd3e29b56",
	"res://scripts/ui/v074/v074_asset_pip_group.gd": "840189034cbe404aba6257169438e9bf6d4967b586e3918fcebdbec623d4d709",
	"res://scripts/ui/v074/v074_sample_game_screen.gd": "0eb38127fef11651bb45b999417c02b8b6d8e10015a9096c2682edd5e2d60603",
	"res://scripts/ui/v075/v075_combat_player_surface.gd": "990b5816261d57ca3e59c829902c8a9f51b898b760a13a1fbb3549da0d621c4a",
	"res://scripts/ui/v075/v075_new_game_loading_overlay.gd": "00b4816eb8a82447bdaa9e8dbebcd9b075412c43c97259926cf547cd29762e44",
	"res://scripts/ui/v075/v075_public_action_arrangement.gd": "e7c9be8f8de0078e077cc0f04c023e7ee0bea3af727ecbb270df5592020df9d4",
	"res://scripts/ui/v075/v075_sample_game_screen.gd": "b468162e9b7ca3c6571ad3598cc715d0c8e72f509dd825d481d0983b28ce95c6",
	"res://scripts/ui/v076/v076_chapter_goal_readable_layout.gd": "ff81ad7acb0149a312832b1b5736f924f0eaebb9c770941cbe846c9a70a7ad6c",
	"res://scripts/ui/v076/v076_chapter_selection_panel.gd": "94df3bc9980986675c274ccb5ece515a71d526253c5abfe85737e31d113767e3",
	"res://scripts/ui/v076/v076_combat_reopen_header_bridge.gd": "3922011e2e995f6d137f62e6bb56bc4dd0f34c1ff344baeeed9f97d05079707d",
	"res://scripts/ui/v076/v076_combat_window_focus_policy.gd": "2187af7d695950611d361925d4b19ba8c06991dd111875b0cbf3060069d42691",
	"res://scripts/ui/v076/v076_expanded_playfield_layout.gd": "c7280bc665a3d858c8a89eb3353c79e2e04e5075d21a9dac69677c13c53d2d02",
	"res://scripts/ui/v076/v076_monster_confirm_edge_observer.gd": "4216be2d84457e4d9a48538369eb77ca1d86591d52f31d1ca71c686b9a098ceb",
	"res://scripts/ui/v076/v076_monster_target_commitment.gd": "ca0ec8fd1aa0e83e6496075b6219083a77902c9a2236c912d18078d29e192b85",
	"res://scripts/ui/v076/v076_planet_focus_zoom_controller.gd": "c31c41f00e0ad9374c2f5a7bb0c882f71a8e48a66ad51e6a4edad73968222aac",
	"res://scripts/ui/v076/v076_readable_card_detail.gd": "0c9937b4e4de5b7215fcbad5561f1610a8a61c0661df4ff1bd339d6f17fefd89",
	"res://scripts/ui/v076/v076_vertical_supply_rail_layout.gd": "833ee5418ec7c6f1d05e0efd9db8430e14c4d4c443d61546e7e32011b1e7e972",
	"res://scripts/ui/v076/v076_warehouse_practice_readonly_overlay.gd": "3e09c38c3d079cf9b8db75e9cd9905fb8cdce81e6bf572e00ffa1fb061753216",
	"res://scripts/v07_adapters/v07_canonical_data_codec.gd": "f193745779d7fedccbb18bb880545eff48985c7cca8a360d686cd51ce58cbdd9",
	"res://scripts/v07_semantic/v07_asset_batch_core.gd": "e3f3c34d025e9111a398ef74cdf45c825781cd5e542557b4fb0155ed04b06ead",
	"res://scripts/v07_semantic/v07_dbg_deck_core.gd": "09a9fe7ef7ada808ef281f235a248c279036cd532b7d3068501c50e4ea14e50e",
	"res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd": "bcd344bbc47235e461838f57c66b14cc8258df7f7fc3e8621a799e201e94fe86",
	"res://scripts/v07_semantic/v07_unified_card_track_core.gd": "1537ffd8ef9514ff28a50d32ce80976a5a73a55ef370289041db7dcac0a75d7d",
	"res://scripts/v073_runtime/v073_sample_runtime_owner.gd": "73fb4e32ce74663cf89b44731d5ee2e10295fb5c9476d22ff931283e0cbce7ab",
	"res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd": "b0afb6891956c818f3bddd1491195e5c5cceb16f722dbc6528b4b7364aa1bfbd",
	"res://scripts/v074/facility/v074_facility_runtime_core.gd": "30a5bf10275113db848f71acb9c7407d1a0fc56809a1fae82c74cd65790a031f",
	"res://scripts/v074/track/v074_shared_sushi_track_core.gd": "9f96d2d6ccdee44508709f5117e1988220f31ee5281ab6a5414f6591be046cfb",
	"res://scripts/v074/warehouse/v074_warehouse_card_catalog.gd": "e1d39c7793aa2c61cd3e8dd3fe984159458c831d75aeab38a2a001fa5b5e509c",
	"res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd": "8270bda05e0d518959e14d824910fd9a2665732ef13ccff61cc829bb4601d285",
	"res://scripts/v075_runtime/v075_application_flow.gd": "916b9073cd6f68dae276e9bb54a18d10c2ac4fffe08db93c6ca47ef0703cc05e",
	"res://scripts/v075_runtime/v075_runtime_owner.gd": "858d63a97e0a7cbc4860ea333aa51147b73ba17b64a5295c3412cc91ef66443b",
	"res://scripts/v075/ai/v075_combat_ai_adapter.gd": "5864188be9236d5efde8d123260e972dd1c6b23ddafb467d077f32f07ed12ef5",
	"res://scripts/v075/cards/v075_card_definition_registry.gd": "0a06f99a7ed010595865ed7d1c339fe15516586891e60c2c912729a745d92932",
	"res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd": "053299b83b352cb12df92dcb197e55247f80db769540d6d06af73d0e3e69878a",
	"res://scripts/v075/military/v075_military_mission_core.gd": "ce8899f979da72dbeb3c62ec42d2acbad9eaf8cd53366c26c35f0037a972442b",
	"res://scripts/v075/monster/v075_monster_source_core.gd": "d3f9f9d47aa9def1436f44aa88ce1bc644de0583e2f9da230b16d454c1038850",
	"res://scripts/v075/runtime/v075_combat_runtime_owner.gd": "b150dd4f3bbadc2395b114e78b52c24d2bae2147a8f14cb74b8d11e2dc5b56a0",
	"res://scripts/v075/runtime/v075_public_action_batch_core.gd": "bb75f1eec3d5f5f0af6f22e916f6ee92d0ebb2489cc7085163a2428730a5e994",
	"res://scripts/v076/chapter/v076_chapter_catalog.gd": "30724bd5dded81709fae8892b3f22b295736f4eda760991124e6c4243455701b",
	"res://scripts/v076/chapter/v076_chapter_commodity_supply_profile.gd": "cafe4581931147dee96a4ea77ff454891a37a0e9ebe7dffb6cfae451859fd62b",
	"res://scripts/v076/chapter/v076_chapter_coordinator.gd": "7090f9f39b90176aeb00ec53c670974d9e328eb329d95f8405bba153cc9ddbfe",
	"res://scripts/v076/chapter/v076_chapter_objective_adapter.gd": "d1c4b8e87cea5137e0aea1df0307cc700102b90c160340e0166bb03a0370b058",
	"res://scripts/v076/chapter/v076_chapter_progress.gd": "bad541ed2d9f8fa13101678fd63ad2aad6dce2fd52ca6ca0de6320353b63a655",
	"res://scripts/v076/chapter/v076_chapter_runtime_setup_contract.gd": "a496ad01e4f0de9c0a48bb3c975fa8313cb6a13ea69188c49a22f974adf0b319",
	"res://scripts/v076/chapter/v076_chapter_second_revision1_compatibility.gd": "eaba7a74c032edaf948055ceadd17e52315d63330dfb2a25b6c29c3831043a80",
	"res://scripts/v076/chapter/v076_chapter_warehouse_pressure_preset.gd": "412b3539df0166388fdd0ebc970ab967b865eb1e30186aa138a2a115eca89df9",
	"res://scripts/v076/chapter/v076_integrated_chapter_objective.gd": "795f8aa27d2f76e878d857e40653481b65d9f9dac91a5e6cafe2abc437082c6c",
	"res://scripts/v076/chapter/v076_military_chapter_objective.gd": "222c6675e3f72b7e887081afa86ca3db5fac4bdaa310aafd398c9e319e3f7c68",
	"res://scripts/v076/chapter/v076_military_chapter_witness.gd": "185b0912b82a71f49a6ba5d1883dab0f870a8fa8747f15ff8b297a81eca107a6",
	"res://scripts/v076/chapter/v076_monster_chapter_objective.gd": "aafbb4d228bd7e4dfc5da826024d9207abf35f33e0f6319bc8ee8cd663c31ecf",
	"res://scripts/v076/diagnostics/v076_ai_observation_witness_hashes.gd": "69fbbf71b8930b1a12c9e2d8eaa19e35cc6b40edca02968e92a6b417ca77e827",
	"res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd": "c9236c66578dd1b8dc821d1acbda8cad81e29c22db11480aa807e63b1b2cfffb",
	"res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd": "a69c16d54e2c978ccff4468f459c15d10926ab3869e8fb462313d49e1d3fe734",
	"res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd": "986ad371f0effd6a25ca6ea9fce5ffe1f52e3f92a856b5a7e1a3880f61950cd6",
	"res://scripts/v076/simulation/v076_authority_success_validator.gd": "72c27279dcca4cfcd0cd86695af02caea5d5a54e0afa7064f89ed31558541a72",
	"res://scripts/v076/simulation/v076_deterministic_kernel.gd": "4edf2b638198dcfb642e85f33ce0e5358bcd9a2a30b05ddbc77cacff4a92e639",
	"res://tools/launch_local_playtest.ps1": "68aad96828031abaf93fc2d93aa822e68c7e6edcec8c6b2b5b1d1307701080c3",
	"res://tools/run_natural_army_mode_sections_pair.ps1": "75777b047198e48a7bdccf7766a44884b17f19413c7a5263839f766f94821e10",
	"res://tests/v076_natural_combat_animation_capture.gd": "62ef1551eb3d39b1ca148ad385194b118aa760ef4f57d24ac145246b8bf30ed6",
	"res://tests/v076_natural_loop_playability_capture.gd": "8c357ddc235081d15fffacdd5954e544d4659714ff8b5912e5ada9ac534e864f",
	"res://tests/v076_natural_first_chapter_capture.gd": "278264061c852837192a08555afb620782f4b72a665661ea6c3185e1630f4d8b",
	"res://tests/v076_natural_first_chapter_replay_capture.gd": "dd23924700edf23f7398a2c67453317606158475250df6e1156bbdb91c8c327c",
	"res://tests/v076_natural_second_chapter_capture.gd": "6833e2e888f17776073aac368519df0c791ad51088c7539ec706e6e7c97cd57e",
	"res://tests/v076_natural_second_chapter_commodity_chain_capture.gd": "a719008d1f6d3f43f33803fddbe8e4c43a2abb626af9e33af73348edc708bed4",
	"res://tests/v076_natural_second_chapter_warehouse_resume_capture.gd": "5f588fc92cc69d882e577cbdbd6464516902a7a7d5cabb12c75dd329cfedf971",
	"res://tests/v076_natural_second_chapter_replay_capture.gd": "1e18a6ba4b2feaad73251ec5bd74187f8e01543f24d5be0b401701c7e3fa866a"
}
const REPLAY_THIRD_ID := "chapter.03.twin_monster_families"
var _current_chapter_ready: Dictionary = {"schema": "V076NaturalChapterReadinessV1", "scope": "GUI pace publication boundaries under original budgets", "maximum_scalar_rows": 32, "wait_budget_extended": false, "force_hold_release": false, "authority_writes": 0, "extra_gestures": 0, "shared_phase_deadlines": {}, "rows": []}
var _replay_current_source_validation: Dictionary = {}
var _replay_initial_progress: Dictionary = {}
var _replay_execution: Dictionary = {}
var _replay_current_identity: Dictionary = {}
var _replay_full_completions: Array[Dictionary] = []
var _replay_archived_rows: Array[Dictionary] = []
var _replay_all_purchases: Array[Dictionary] = []
var _replay_all_lifecycle: Array[Dictionary] = []
var _replay_progress_rows: Array[Dictionary] = []
var _replay_archived_stages: Dictionary = {}
var _replay_retry_verified := false
var _replay_goal_verified := false
var _replay_standard_verified := false
var _replay_third_unlock: Dictionary = {}
var _replay_free_start: Dictionary = {}
var _replay_batches_total := 0
var _replay_maximum_per_goal := 12
var _replay_post_goal_world_batch := -1
var _replay_post_goal_nonempty_batches := 0


func _current_chapter_pace_control_note(stage: String, name: String, expected_phase: String, deadline: int) -> void:
	var button := _visible_button(name)
	var hovered := root.gui_get_hovered_control()
	var state := ChapterReadyHelper.observe(self, expected_phase, deadline)
	state["requested_button_name"] = name
	state["button_valid"] = is_instance_valid(button)
	state["button_path"] = str(button.get_path()) if is_instance_valid(button) else ""
	state["button_rect"] = str(button.get_global_rect()) if is_instance_valid(button) else ""
	state["parent_cached_centre_if_clicked_now"] = str(button.get_global_rect().get_center()) if is_instance_valid(button) else ""
	state["button_visible"] = button.is_visible_in_tree() if is_instance_valid(button) else false
	state["button_disabled"] = button.disabled if is_instance_valid(button) else true
	state["button_live"] = _loop_control_live(button) if is_instance_valid(button) else false
	state["root_mouse_position"] = str(root.get_mouse_position())
	state["hover_path"] = str(hovered.get_path()) if is_instance_valid(hovered) else ""
	state["hover_rect"] = str(hovered.get_global_rect()) if is_instance_valid(hovered) else ""
	state["hover_matches_button"] = is_instance_valid(button) and is_instance_valid(hovered) and (hovered == button or button.is_ancestor_of(hovered))
	ChapterReadyHelper.note(_current_chapter_ready, stage, state)


func _loop_set_speed(name: String, multiplier: int) -> bool:
	# Only Pause uses the initial/submission readiness contract. Other pace
	# requests retain the original legal resolving behavior and exact budget.
	if name != "PauseButton" or multiplier != 0:
		return await super._loop_set_speed(name, multiplier)
	# Original single real GUI gesture and 20-second acknowledgement budget.
	# Readiness and acknowledgement share this one deadline, never reset it.
	var expected_phase := _loop_phase()
	var deadline := mini(ChapterReadyHelper.phase_deadline(self, _current_chapter_ready, expected_phase), Time.get_ticks_msec() + 20000)
	_current_chapter_pace_control_note("before_original_" + name + "_ready_wait", name, expected_phase, deadline)
	if not await ChapterReadyHelper.wait_ready(self, _current_chapter_ready, "before_original_" + name, expected_phase, deadline):
		return false
	_current_chapter_pace_control_note("before_original_" + name + "_single_pointer", name, expected_phase, deadline)
	var pace := _screen.get("_pacing_state") as Dictionary
	if int(pace.get("effective_multiplier", -1)) == multiplier:
		return true
	var button := _visible_button(name)
	if button == null or not await _loop_click(button, "normal_%s" % name):
		_current_chapter_pace_control_note("original_" + name + "_single_pointer_failed_no_retry", name, expected_phase, deadline)
		return false
	_current_chapter_pace_control_note("after_original_" + name + "_single_pointer", name, expected_phase, deadline)
	while Time.get_ticks_msec() < deadline:
		pace = _screen.get("_pacing_state") as Dictionary
		var state := ChapterReadyHelper.observe(self, expected_phase, deadline)
		if int(pace.get("effective_multiplier", -1)) == multiplier and bool(state.get("ready", false)):
			ChapterReadyHelper.note(_current_chapter_ready, "original_" + name + "_acknowledged", state)
			_current_chapter_pace_control_note("original_" + name + "_ack_controls", name, expected_phase, deadline)
			return true
		if not bool(state.get("binding_ready", false)) or not bool(state.get("fault_free", false)) or not bool(state.get("phase_preserved", false)):
			break
		await process_frame
	ChapterReadyHelper.note(_current_chapter_ready, "original_" + name + "_ack_failed", ChapterReadyHelper.observe(self, expected_phase, deadline))
	return false


func _replay_validate_current_source() -> bool:
	if FileAccess.get_sha256("res://tests/v076_natural_chapter_publication_ready_helper.gd") != CURRENT_CHAPTER_READY_HELPER_SHA:
		_fail("current chapter readiness requires its pinned read-only helper source")
		return false
	var flags: Dictionary = {}
	var actual_hashes: Dictionary = {}
	var flags_exact := true
	var sources_exact := true
	for key in CURRENT_REPLAY_DEFAULT_FLAGS:
		flags[key] = OS.get_environment(key)
		flags_exact = flags_exact and flags[key] == CURRENT_REPLAY_DEFAULT_FLAGS[key]
	for path in CURRENT_REPLAY_SOURCE_BINDINGS:
		actual_hashes[path] = FileAccess.get_sha256(path)
		sources_exact = sources_exact and actual_hashes[path] == CURRENT_REPLAY_SOURCE_BINDINGS[path]
	_replay_current_source_validation = {"schema": "V076CurrentReplaySourceBindingV1", "runtime_actual_flags": flags, "default_launcher_24_flags_exact": flags_exact, "runtime_actual_bound_source_sha256": actual_hashes, "current_source_bindings_exact": sources_exact, "bound_source_count": CURRENT_REPLAY_SOURCE_BINDINGS.size(), "actual_driver_resource": "res://tests/v076_natural_second_chapter_replay_current_source_ready_r6_capture.gd", "actual_driver_sha256": FileAccess.get_sha256("res://tests/v076_natural_second_chapter_replay_current_source_ready_r6_capture.gd"), "source_scope": "89 production bindings for pending result-modal-mask v5 with Surface and ChapterCoordinator candidate pins, plus eight unchanged replay/input ancestors; root must apply and independently verify final production vector and this leaf before/after", "no_runtime_rule_or_state_change": true}
	_replay_current_source_validation["GUI_publication_readiness"] = _current_chapter_ready

	if not _chapter_expect(flags_exact, "current Second replay uses all 24 actual default launcher flags; unqualified planet candidate stays off"):
		return false
	return _chapter_expect(sources_exact, "current Second replay binds the exact current production and unchanged input ancestors before gameplay")


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 600000
	_loop_phase_budget_ms = 90000
	_loop_mode = "one_batch"
	_loop_strategy = "economy"
	_loop_players = 4
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
	_replay_execution = _replay_actual_execution()
	_replay_maximum_per_goal = clampi(int(_loop_argument("--loop-max-batches", "12")), 1, 12)
	if _loop_argument("--loop-wall-seconds", "600") != "600" or _loop_argument("--loop-phase-seconds", "90") != "90":
		_fail("second replay preserves the shared 600-second and 90-second phase budgets")
		await _finish()
		return
	var size_argument := _loop_argument("--loop-window", "1600x960")
	if size_argument == "1280x800":
		_chapter_visual_size = Vector2i(1280, 800)
	elif size_argument != "1600x960":
		_fail("second replay supports only 1600x960 or 1280x800")
		await _finish()
		return
	_capture_root = OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or DisplayServer.get_name() == "headless" or FileAccess.file_exists(_capture_root.path_join("manifest.json")):
		_fail("second replay requires fresh guarded E evidence and Hidden headed Main")
		_capture_root = ""
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("second replay E evidence directory cannot be created")
		await _finish()
		return
	if not _replay_validate_current_source():
		await _finish()
		return
	_replay_execution["current_source_validation"] = _replay_current_source_validation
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
	_replay_initial_progress = _chapter_baseline_progress.duplicate(true)
	var initial_results := _replay_initial_progress.get("completed_by_chapter", {}) as Dictionary
	if not _chapter_expect(bool(ChapterProgress.validation_report(_replay_initial_progress).get("valid", false)) and initial_results.size() == 1 and initial_results.has(FIRST_ID) and not initial_results.has(SECOND_ID) and int(_chapter_snapshot().get("progress_load_count", 0)) >= 1, "fresh E profile restores only the actual naturally completed first chapter; no synthetic unlock or resources") or not _replay_check_disk("second_prerequisite_actual_disk_load"):
		await _finish()
		return
	if not await _chapter_start_selected() or not await _chapter_drive_goal(1):
		await _finish()
		return
	_chapter_first_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var first_results := _chapter_first_progress.get("completed_by_chapter", {}) as Dictionary
	if not _chapter_expect(first_results.size() == 2 and first_results.has(SECOND_ID) and first_results.get(FIRST_ID) == initial_results.get(FIRST_ID) and int(_chapter_first_progress.get("revision", -1)) == int(_replay_initial_progress.get("revision", -1)) + 1, "first real second goal preserves exact C1 and saves one new revision") or not _replay_check_disk("second_first_natural_goal_saved"):
		await _finish()
		return
	if not await _chapter_click_result_and_rebind("retry", "second_retry_fresh_main"):
		await _finish()
		return
	# Only the harness comparison baseline changes: the production save is
	# already real, and subsequent pre-goal observations must preserve it.
	_chapter_baseline_progress = _chapter_first_progress.duplicate(true)
	if not await _chapter_start_selected():
		await _finish()
		return
	_replay_retry_verified = true
	if not await _chapter_drive_goal(2):
		await _finish()
		return
	var second_progress := (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	if not _chapter_expect(second_progress == _chapter_first_progress and (second_progress.get("completed_by_chapter", {}) as Dictionary).get(FIRST_ID) == initial_results.get(FIRST_ID), "second whole natural goal keeps the exact existing C1/C2 results and revision") or not _replay_check_disk("second_second_natural_goal_saved"):
		await _finish()
		return
	if not _replay_check_distinct_attempts():
		await _finish()
		return
	_replay_goal_verified = true
	# Existing warehouse ancestor performs real Continue, transfer/UI/label
	# observations and normal EndPractice. Its original <=12 world-batch bound
	# and observation deadlines are unchanged and belong to the second world.
	if not await _chapter_click_result_and_rebind("chapters", "completed_selector_reloaded"):
		await _finish()
		return
	_replay_archive_test_state(2, "second_goal_existing_warehouse_continue")
	_second_reloaded_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	if not _chapter_expect(_second_reloaded_progress == _chapter_first_progress and _warehouse_resume_done and _warehouse_basic_verified and _warehouse_visible_label_verified, "real warehouse continuation and fresh selector readback preserve the completed goal") or not _replay_check_disk("second_completed_selector_disk_reloaded"):
		await _finish()
		return
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var view: Dictionary = selector.call("public_view_snapshot")
	var second_row := _second_row(view, SECOND_ID)
	var third_row := _second_row(view, REPLAY_THIRD_ID)
	var third_start := selector.call("get_chapter_start_button", REPLAY_THIRD_ID) as Button
	var third_access := ChapterProgress.chapter_access(_second_reloaded_progress, REPLAY_THIRD_ID)
	_replay_third_unlock = {"actual_second_row": second_row, "actual_third_row": third_row, "actual_third_access": third_access, "actual_third_button_exists": third_start != null, "actual_third_button_disabled": third_start.disabled if third_start != null else null, "progress_fingerprint": _second_reloaded_progress.get("progress_fingerprint")}
	if not _chapter_expect(bool(second_row.get("completed", false)) and bool(second_row.get("unlocked", false)) and bool(third_row.get("unlocked", false)) and bool(third_access.get("available", false)) and third_start != null and not third_start.disabled, "actual completed C2 unlocks the real chapter-three selection action without starting or injecting it"):
		await _finish()
		return
	await _chapter_capture_still("second_replay_completed_selector")
	var close := selector.find_child("ChapterCloseButton", true, false) as Button
	if close == null or not await _loop_click(close, "normal_second_replay_selector_close"):
		_fail("normal chapter close did not restore the free root menu")
		await _finish()
		return
	await _frames(4)
	var receipt_start := _loop_receipts.size()
	var pointer_start := _input_trace.size()
	var started := await _loop_start_normal_game(false)
	var starts: Array[Dictionary] = []
	for row in _loop_receipts.slice(receipt_start):
		if str(row.get("intent_kind", "")) == "new_game.start":
			starts.append(row.duplicate(true))
	_replay_free_start = {"normal_new_run_menu_gesture": true, "helper_restarted_argument": false, "accepted": started, "application_receipt_start_inclusive": receipt_start, "application_receipt_end_exclusive": _loop_receipts.size(), "pointer_start_inclusive": pointer_start, "pointer_end_exclusive": _input_trace.size(), "actual_new_game_start_receipts": starts, "normal_configuration": _normal_configuration.duplicate(true)}
	if not started or not await _loop_set_speed("PauseButton", 0):
		_fail("real independent free NewRun/setup did not start")
		await _finish()
		return
	var setup: Dictionary = _runtime.call("chapter_runtime_setup_snapshot")
	_replay_free_start["actual_runtime_setup"] = setup
	_replay_free_start["actual_owner_phase"] = _loop_phase()
	_replay_free_start["actual_chapter_coordinator_status"] = _chapter_snapshot().get("status")
	_replay_standard_verified = _chapter_expect(str(setup.get("chapter_id", "")).is_empty() and str(setup.get("match_victory_policy", "")) == "unchanged_runtime_default" and not bool(setup.get("standard_match_rules_changed", true)) and str(_chapter_snapshot().get("active_chapter_id", "")).is_empty() and _loop_phase() == "submission", "actual free NewRun clears chapter setup and retains the standard victory policy")
	_chapter_final_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	if not _chapter_expect(_chapter_final_progress == _chapter_first_progress, "free NewRun does not mutate the real chapter progress") or not _replay_check_disk("second_free_new_run_preserves_disk_progress"):
		await _finish()
		return
	if _failures.is_empty():
		_chapter_status = "PASS"
	await _finish()


func _chapter_bind_main() -> bool:
	if not super._chapter_bind_main():
		return false
	if not _flow.has_signal("deck_lifecycle_presentation_receipt_ready") or not _runtime.has_method("chapter_runtime_setup_snapshot"):
		_fail("production local lifecycle/setup read API is absent")
		return false
	if not _flow.is_connected("deck_lifecycle_presentation_receipt_ready", _second_on_lifecycle):
		_flow.connect("deck_lifecycle_presentation_receipt_ready", _second_on_lifecycle)
	return true


func _replay_reset_second_state() -> void:
	# Harness-only bookkeeping. Never alter Main, Owner, decks, resources,
	# supply, goals, save state, bindings or native authority.
	_second_restore_policy()
	for name in ["_second_purchase", "_second_policy_holds", "_second_completion", "_second_resolution_evidence", "_second_paid_changes", "_second_reloaded_progress", "_goods_sale_proof", "_goods_refresh_proof", "_goods_reset_proof", "_goods_reset_genesis", "_warehouse_extra_offer", "_warehouse_extra_queue", "_warehouse_extra_consumption", "_warehouse_fresh_genesis", "_warehouse_fact", "_warehouse_current_native", "_warehouse_continue_proof", "_warehouse_exit_proof", "_warehouse_seen_transfers", "_warehouse_last_view", "_warehouse_baseline", "_warehouse_ui_final_proof", "_warehouse_visible_label_proof"]:
		(get(name) as Dictionary).clear()
	for name in ["_second_lifecycle", "_second_decisions", "_goods_claims", "_goods_queues", "_goods_selection_proofs", "_goods_batches", "_goods_timeline", "_goods_supply", "_goods_native_consumes", "_goods_ai_proof", "_goods_start_diagnostics", "_goods_goal_diagnostics", "_goods_track_pointer_diagnostics", "_extra_claims", "_warehouse_observations", "_warehouse_transfer_samples", "_loop_purchases"]:
		(get(name) as Array).clear()
	for name in ["_second_color", "_second_card_id", "_goods_product", "_goods_color", "_goods_region", "_goods_session", "_warehouse_id"]:
		set(name, "")
	for name in ["_second_draw_batch", "_second_hand_visible_batch"]:
		set(name, -1)
	for name in ["_second_batches", "_goods_core_instance", "_warehouse_ingress_bound_checks", "_warehouse_capacity_checks", "_warehouse_gdp_checks", "_warehouse_peak_available"]:
		set(name, 0)
	for name in ["_goods_verified", "_goods_observe_reset_genesis", "_warehouse_extra_attempted", "_warehouse_pressure_covered", "_warehouse_ingress_binding_observed", "_warehouse_basic_verified", "_warehouse_resume_done", "_warehouse_fresh_verified", "_warehouse_report_written", "_warehouse_ui_projection_verified", "_warehouse_visible_label_verified", "_warehouse_ui_blocker_captured"]:
		set(name, false)
	_goods_running = true
	_warehouse_pressure_reason = "third_same_sku_not_observed_in_batch_3"
	_loop_attempts.clear()
	_loop_roles = {"factory": 0, "market": 0, "warehouse": 0, "monster": 0, "military": 0, "resource_acquisition": 0}
	_loop_factory_color = ""


func _chapter_start_selected() -> bool:
	_replay_reset_second_state()
	var pointer_start := _input_trace.size()
	var receipt_start := _loop_receipts.size()
	var lifecycle_start := _replay_all_lifecycle.size()
	var purchase_start := _replay_all_purchases.size()
	_replay_current_identity = {"attempt": _replay_full_completions.size() + 1, "pointer_start_inclusive": pointer_start, "application_receipt_start_inclusive": receipt_start, "lifecycle_start_inclusive": lifecycle_start, "purchase_start_inclusive": purchase_start, "reset_second_harness_before_normal_start": {"sole_purchase_empty": _second_purchase.is_empty(), "owned_instance_empty": _second_card_id.is_empty(), "draw_batch": _second_draw_batch, "lifecycle_count": _second_lifecycle.size(), "current_completion_empty": _second_completion.is_empty(), "goal_batch_count": _second_batches, "current_goods_claim_count": _goods_claims.size(), "current_native_consume_count": _goods_native_consumes.size(), "current_warehouse_id_empty": _warehouse_id.is_empty()}}
	if not await super._chapter_start_selected():
		return false
	_replay_current_identity.merge({"main_instance_id": _application.get_instance_id(), "coordinator_instance_id": _chapter_coordinator.get_instance_id(), "runtime_instance_id": _runtime.get_instance_id(), "flow_instance_id": _flow.get_instance_id(), "match_id": str(_runtime.get("_match_id")), "play_start_inclusive": _chapter_play_start, "resolution_start_inclusive": _chapter_resolution_start, "baseline_progress_fingerprint": _chapter_baseline_progress.get("progress_fingerprint")}, true)
	var setup: Dictionary = _runtime.call("chapter_runtime_setup_snapshot")
	return _chapter_expect(_second_purchase.is_empty() and _second_batches == 0 and _goods_claims.is_empty() and _goods_queues.is_empty() and _goods_native_consumes.is_empty() and _goods_running and not _goods_verified and str(setup.get("chapter_id", "")) == SECOND_ID and str(_runtime.get("_v076_commodity_policy")) == GoodsProfile.PROFILE_ID, "each actual C2 start resets only harness records and has a fresh current commodity-policy world")


func _warehouse_resume_and_observe() -> bool:
	var observed := await super._warehouse_resume_and_observe()
	_replay_post_goal_world_batch = _loop_batch()
	_replay_post_goal_nonempty_batches = 1 if not _warehouse_extra_queue.is_empty() and not _warehouse_extra_consumption.is_empty() else 0
	return observed


func _second_on_lifecycle(receipt: Dictionary) -> void:
	var before := _second_lifecycle.size()
	super._second_on_lifecycle(receipt)
	for row in _second_lifecycle.slice(before):
		var recorded: Dictionary = (row as Dictionary).duplicate(true)
		recorded["attempt"] = int(_replay_current_identity.get("attempt", 0))
		recorded["actual_flow_instance_id"] = _flow.get_instance_id() if is_instance_valid(_flow) else 0
		_replay_all_lifecycle.append(recorded)


func _loop_try_purchase(batch: int) -> bool:
	var before := _loop_purchases.size()
	var processed := await super._loop_try_purchase(batch)
	for row in _loop_purchases.slice(before):
		var recorded: Dictionary = (row as Dictionary).duplicate(true)
		recorded["attempt"] = int(_replay_current_identity.get("attempt", 0))
		_replay_all_purchases.append(recorded)
	return processed


func _chapter_drive_goal(attempt: int) -> bool:
	var purchase_count_before := _replay_all_purchases.size()
	# Goods ancestor invokes Second._loop_try_purchase via super, so its
	# successful purchase may bypass this leaf override. Archive its one actual
	# current purchase only after the complete current chain returns.
	if not await super._chapter_drive_goal(attempt):
		return false
	if _replay_all_purchases.size() == purchase_count_before and not _second_purchase.is_empty():
		var purchase := _second_purchase.duplicate(true)
		purchase["attempt"] = attempt
		_replay_all_purchases.append(purchase)
	if not _chapter_expect(_goods_verified and _goods_claims.size() == 2 and _goods_native_consumes.size() == 2 and not _goods_sale_proof.is_empty() and not _goods_refresh_proof.is_empty() and not _goods_ai_proof.is_empty() and _second_batches <= _replay_maximum_per_goal and _loop_batch() <= WAREHOUSE_BATCH_CAP, "each whole goal includes its own real commodity production/demand, sale GDP, asset refresh and paid facility within the original twelve-batch bound"):
		return false
	var identity := _replay_current_identity.duplicate(true)
	identity.merge({"attempt": attempt, "chapter_id": SECOND_ID, "nonempty_batches": _second_batches, "world_batch_at_goal": _loop_batch(), "purchase_end_exclusive": _replay_all_purchases.size(), "lifecycle_end_exclusive": _replay_all_lifecycle.size(), "pointer_end_exclusive": _input_trace.size(), "application_receipt_end_exclusive": _loop_receipts.size(), "play_end_exclusive": _loop_plays.size(), "resolution_end_exclusive": _loop_resolutions.size(), "actual_goods_core_instance_id": _goods_core_instance, "actual_goods_session_id": _goods_session, "owned_card_instance_id": _second_card_id, "definition_id": _second_purchase.get("definition_id"), "track_source_instance_id": _second_purchase.get("source_instance_id"), "bought_batch": _second_purchase.get("batch"), "actual_draw_batch": _second_draw_batch, "actual_hand_visible_batch": _second_hand_visible_batch, "primary_color": _second_color, "full_native_completion_index": _replay_full_completions.size(), "completion": {"full_document_location": "actual_full_native_completions", "full_document_index": _replay_full_completions.size(), "result_fingerprint": _second_completion.get("result_fingerprint"), "actual_native_completion_canonical_sha256": ReplayIdentity.canonical_sha256(_second_completion)}}, true)
	_replay_full_completions.append(_second_completion.duplicate(true))
	_replay_batches_total += _second_batches
	_chapter_attempts[_chapter_attempts.size() - 1] = identity
	_replay_archive_test_state(attempt, "full_natural_goal")
	return true


func _replay_check_distinct_attempts() -> bool:
	if not _chapter_expect(_chapter_attempts.size() == 2 and _replay_full_completions.size() == 2, "two complete native C2 goals were independently observed"):
		return false
	var first := _chapter_attempts[0]
	var second := _chapter_attempts[1]
	var distinct := true
	for field in ["main_instance_id", "coordinator_instance_id", "runtime_instance_id", "flow_instance_id", "actual_goods_core_instance_id"]:
		# RefCounted ObjectIDs can have the high bit set in a signed GDScript int.
		# Both IDs came from the actual is_instance_valid core.get_instance_id().
		var left_id := int(first.get(field, 0))
		var right_id := int(second.get(field, 0))
		var valid_ids := left_id != 0 and right_id != 0
		if field != "actual_goods_core_instance_id":
			valid_ids = valid_ids and left_id > 0 and right_id > 0
		distinct = distinct and valid_ids and left_id != right_id
	for scope in ["pointer", "application_receipt", "play", "resolution", "lifecycle", "purchase"]:
		distinct = distinct and int(second.get(scope + "_start_inclusive", -1)) >= int(first.get(scope + "_end_exclusive", 0)) and int(second.get(scope + "_end_exclusive", -1)) > int(second.get(scope + "_start_inclusive", 0))
	return _chapter_expect(distinct, "two actual Main/Coordinator/Runtime/Flow/economy instances and disjoint real input/acquire/draw/receipt slices prevent reuse; fixed-seed card IDs may match")


func _replay_check_disk(stage: String) -> bool:
	if not _chapter_check_saved_progress(stage):
		return false
	var snapshot := _chapter_snapshot()
	var progress := (snapshot.get("progress", {}) as Dictionary).duplicate(true)
	var path := str(snapshot.get("save_path", "")).replace("\\", "/")
	_replay_progress_rows.append({"stage": stage, "actual_progress": progress, "save_path": path, "save_bytes": FileAccess.get_file_as_bytes(path).size(), "save_sha256": FileAccess.get_sha256(path)})
	return true


func _replay_archive_test_state(attempt: int, stage: String) -> void:
	var key := str(attempt) + ":" + stage
	if _replay_archived_stages.has(key):
		return
	_replay_archived_stages[key] = true
	# Preserve complete test-owned witnesses without copying authority back.
	# Arrays use one row per element so a bounded report can split losslessly.
	for property in get_property_list():
		var field := str(property.get("name", ""))
		if not (field.begins_with("_second_") or field.begins_with("_goods_") or field.begins_with("_warehouse_") or field == "_extra_claims"):
			continue
		var value: Variant = get(field)
		if value is Array:
			var rows := value as Array
			if rows.is_empty():
				_replay_archived_rows.append({"attempt": attempt, "stage": stage, "field": field, "array_size": 0, "empty_array": true})
			for index in range(rows.size()):
				_replay_archived_rows.append({"attempt": attempt, "stage": stage, "field": field, "array_size": rows.size(), "array_index": index, "value": _json_safe(rows[index])})
		elif value is Dictionary or typeof(value) in [TYPE_STRING, TYPE_BOOL, TYPE_INT, TYPE_FLOAT]:
			_replay_archived_rows.append({"attempt": attempt, "stage": stage, "field": field, "value": _json_safe(value)})


func _replay_actual_execution() -> Dictionary:
	var flags: Dictionary = {}
	for name in CURRENT_REPLAY_DEFAULT_FLAGS:
		flags[name] = OS.get_environment(name)
	var sources: Dictionary = {}
	for path in ["res://tests/v076_natural_second_chapter_replay_current_source_ready_r6_capture.gd", "res://tests/v076_natural_second_chapter_warehouse_resume_capture.gd", "res://tests/v076_natural_second_chapter_commodity_chain_capture.gd", "res://tests/v076_natural_second_chapter_capture.gd", "res://tests/v076_natural_first_chapter_capture.gd", "res://tests/v076_natural_loop_playability_capture.gd", MAIN_SCENE, "res://scripts/v076/chapter/v076_chapter_catalog.gd", "res://scripts/v076/chapter/v076_chapter_coordinator.gd", "res://tools/launch_local_playtest.ps1", "res://Launch Local Playtest.cmd"]:
		sources[path] = FileAccess.get_sha256(path)
	return {"actual_process_environment_flags": flags, "actual_supporting_source_sha256": sources, "actual_user_arguments": OS.get_cmdline_user_args(), "display_server": DisplayServer.get_name(), "flags_observed_only_default_launcher_comparison_is_external": false, "runtime_24_flag_and_current_source_validation_required": true}


func _replay_progress_summary(progress: Dictionary) -> Dictionary:
	return {"revision": progress.get("revision"), "completed_chapter_ids": (progress.get("completed_by_chapter", {}) as Dictionary).keys(), "progress_fingerprint": progress.get("progress_fingerprint"), "actual_native_state_canonical_sha256": ReplayIdentity.canonical_sha256(progress)}


func _replay_sidecar_document(field: String, rows: Array, start: int, part: int) -> Dictionary:
	var parsed: Variant = JSON.parse_string(JSON.stringify({"rows": _json_safe(rows)}))
	return {"schema": "V076NaturalSecondReplayEvidenceSidecarV1", "field": field, "part": part, "row_start_inclusive": start, "row_end_exclusive": start + rows.size(), "row_count": rows.size(), "rows": _json_safe(rows), "complete_original_array": true, "actual_rows_canonical_sha256": ReplayIdentity.canonical_sha256(parsed), "canonical_hash_scope": "actual_saved_JSON_parse_string_number_domain", "driver_source_sha256": FileAccess.get_sha256("res://tests/v076_natural_second_chapter_replay_current_source_ready_r6_capture.gd")}


func _replay_write_sidecars(field: String, all_rows: Array) -> Dictionary:
	var parts: Array[Dictionary] = []
	var start := 0
	var part := 0
	while start < all_rows.size():
		var rows: Array = []
		var document: Dictionary = {}
		var encoded := ""
		var next := start
		var bounded_payload_bytes := 4096 # Conservative metadata allowance; cap unchanged.
		while next < all_rows.size():
			var row_bytes := JSON.stringify(_json_safe(all_rows[next])).to_utf8_buffer().size() + 1
			if bounded_payload_bytes + row_bytes > MAX_REPORT_BYTES:
				break
			rows.append(all_rows[next])
			bounded_payload_bytes += row_bytes
			next += 1
		if not rows.is_empty():
			document = _replay_sidecar_document(field, rows, start, part)
			encoded = JSON.stringify(document) + "\n"
		if rows.is_empty() or encoded.is_empty() or encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
			_fail("one complete second replay evidence row exceeds the unchanged 192 KiB cap: " + field)
			return {}
		var path := _capture_root.path_join("evidence-" + field + "-%03d.json" % part)
		if FileAccess.file_exists(path):
			_fail("refusing to overwrite second replay sidecar: " + path)
			return {}
		var output := FileAccess.open(path, FileAccess.WRITE)
		if output == null:
			_fail("second replay sidecar cannot be saved: " + path)
			return {}
		output.store_string(encoded)
		output.close()
		var file_sha := FileAccess.get_sha256(path)
		if file_sha != encoded.sha256_text() or FileAccess.get_file_as_string(path) != encoded:
			_fail("second replay sidecar full byte readback mismatch: " + path)
			return {}
		var parsed_document: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		var parsed_rows := (parsed_document as Dictionary).get("rows", []) as Array
		if parsed_rows.size() != rows.size() or ReplayIdentity.canonical_sha256({"rows": parsed_rows}) != document.get("actual_rows_canonical_sha256"):
			_fail("second replay sidecar stored JSON canonical or row count mismatch: " + path)
			return {}
		parts.append({"path": path, "part": part, "row_start_inclusive": start, "row_end_exclusive": next, "row_count": rows.size(), "encoded_bytes": encoded.to_utf8_buffer().size(), "maximum_report_bytes": MAX_REPORT_BYTES, "file_sha256": file_sha, "actual_document_canonical_sha256": ReplayIdentity.canonical_sha256(parsed_document), "actual_rows_canonical_sha256": document.get("actual_rows_canonical_sha256"), "canonical_hash_scope": "actual_saved_JSON_parse_string_number_domain", "full_byte_readback_verified": true})
		start = next
		part += 1
	return {"schema": "V076NaturalSecondReplayEvidenceArrayReferenceV1", "field": field, "row_count": all_rows.size(), "complete_original_array": true, "parts": parts}


func _replay_full_pointer_payload() -> Dictionary:
	var encoded := JSON.stringify(_json_safe(_input_trace))
	var bytes := encoded.to_utf8_buffer()
	var compressed := bytes.compress(FileAccess.COMPRESSION_ZSTD)
	var physical_hash := HashingContext.new()
	physical_hash.start(HashingContext.HASH_SHA256)
	physical_hash.update(compressed)
	var compressed_sha := physical_hash.finish().hex_encode()
	var decoded := compressed.decompress(bytes.size(), FileAccess.COMPRESSION_ZSTD)
	if decoded != bytes:
		_fail("inline complete second replay pointer data failed lossless byte roundtrip")
		return {}
	var parsed: Variant = JSON.parse_string(decoded.get_string_from_utf8())
	if not parsed is Array or (parsed as Array).size() != _input_trace.size():
		_fail("inline complete second replay pointer data failed JSON row roundtrip")
		return {}
	return {"schema": "V076CompleteInlinePointerTraceZstdV1", "encoding": "zstd_base64_utf8_json", "uncompressed_utf8_bytes": bytes.size(), "compressed_bytes": compressed.size(), "compressed_sha256": compressed_sha, "row_count": _input_trace.size(), "uncompressed_utf8_sha256": encoded.sha256_text(), "stored_JSON_rows_canonical_sha256": ReplayIdentity.canonical_sha256({"rows": parsed}), "payload": Marshalls.raw_to_base64(compressed), "complete_original_array": true, "full_decoded_byte_readback_verified": true}


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if not _failures.is_empty():
		_chapter_status = "FAIL"
	if not _capture_root.is_empty():
		_replay_archive_test_state(int(_replay_current_identity.get("attempt", 0)), "final_or_failure_current_test_state")
	var references: Dictionary = {}
	if not _capture_root.is_empty():
		var arrays := {"actual_test_owned_evidence": _replay_archived_rows, "actual_purchases": _replay_all_purchases, "actual_owner_private_card_lifecycle": _replay_all_lifecycle, "actual_progress_disk_readbacks": _replay_progress_rows, "actual_application_receipts": _loop_receipts, "actual_public_resolution_receipts": _loop_resolutions, "actual_accepted_plays": _loop_plays}
		for field in arrays:
			var ref := _replay_write_sidecars(str(field), arrays[field] as Array)
			if ref.is_empty():
				_chapter_status = "FAIL"
				break
			references[field] = ref
	var manifest := {"schema": "V076NaturalSecondChapterReplayCaptureV1", "status": _chapter_status, "chapter_id": SECOND_ID, "main_scene": MAIN_SCENE, "scope": "two_whole_current_commodity_warehouse_paid_goals_normal_retry_actual_warehouse_continue_disk_unlock3_and_standard_newrun", "evidence_class": "PRODUCTION_MAIN_SECOND_CHAPTER_REAL_GOAL_REPLAY_NORMAL_POINTER_AUTOMATION", "window_size": _chapter_visual_size, "process_id": OS.get_process_id(), "actual_execution": _replay_execution, "checks": _chapter_checks, "passed_checks": _chapter_passed_checks, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "maximum_wall_seconds": 600, "maximum_phase_seconds": 90, "maximum_nonempty_batches_per_goal": _replay_maximum_per_goal, "maximum_nonempty_goal_batches_total": 2 * _replay_maximum_per_goal, "resolved_nonempty_goal_batches_total": _replay_batches_total, "post_goal_warehouse_world_batch_cap": WAREHOUSE_BATCH_CAP, "post_goal_warehouse_scope": "existing second-world Continue; optional extra-production batch and at most original world batch12; not a third goal or extra per-goal allowance", "actual_post_goal_world_batch": _replay_post_goal_world_batch, "actual_post_goal_warehouse_nonempty_batches": _replay_post_goal_nonempty_batches, "attempts": _chapter_attempts, "actual_full_native_completions": _replay_full_completions, "retry_genesis_verified": _replay_retry_verified, "natural_goal_replay_verified": _replay_goal_verified, "standard_mode_reset_verified": _replay_standard_verified, "prerequisite_actual_loaded_progress_summary": _replay_progress_summary(_replay_initial_progress), "saved_progress_after_goal_summary": _replay_progress_summary(_chapter_first_progress), "fresh_main_reloads": _chapter_reloads, "actual_third_chapter_unlock": _replay_third_unlock, "free_new_run_evidence": _replay_free_start, "actual_warehouse_continue": _warehouse_continue_proof, "actual_warehouse_exit": _warehouse_exit_proof, "warehouse_basic_buffer_verified": _warehouse_basic_verified, "warehouse_visible_label_verified": _warehouse_visible_label_verified, "timeline": _chapter_timeline, "auxiliary_arrays_externalized": true, "auxiliary_sidecars": references, "auxiliary_sidecar_policy": "complete original witness rows, ordered lossless parts; every file <=192KiB and stored JSON-domain canonical/byte readback verified; two full native completions and all pointer rows remain inline", "normal_pointer_input_trace": _input_trace, "small_viewport_stills": _chapter_stills, "maximum_report_bytes": MAX_REPORT_BYTES, "maximum_PNG_count": 4, "natural_gameplay_automation": true, "normal_pointer_navigation_automation": true, "fixture_progress_count": 0, "direct_gameplay_command_count": 0, "direct_authority_state_write_count": 0, "OS_input_count": 0, "video_count": 0, "human_green": false, "human_fun_proven": false, "visual_acceptance": false, "production_green": false, "failures": _failures, "limitations": ["current commodity/sale/warehouse candidate path is inherited; plain slot-GDP helper is not used", "fixed-seed native receipt/card IDs can repeat across distinct worlds; actual instances/event slices distinguish replays", "stock/warehouse continuation witnesses are not a counterfactual or pressure-coverage claim", "static PNG and automation are not FPS, human fun, release or production acceptance"]}
	var encoded := JSON.stringify(_json_safe(manifest)) + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		var full_pointer := _replay_full_pointer_payload()
		var readable: Array[Dictionary] = []
		for row in _input_trace:
			readable.append({"purpose": row.get("purpose"), "route": row.get("route"), "mouse_down": row.get("mouse_down"), "mouse_up": row.get("mouse_up"), "pressed": row.get("pressed"), "ok": row.get("ok"), "wall_msec": row.get("wall_msec"), "full_inline_row_index": readable.size()})
		manifest["normal_pointer_input_trace"] = readable
		manifest["complete_pointer_trace_inline"] = full_pointer
		manifest["pointer_trace_encoding_reason"] = "complete raw inline trace exceeded unchanged main-report cap; every detail remains in byte-roundtrip-verified inline compressed payload"
		encoded = JSON.stringify(_json_safe(manifest)) + "\n"
	if not _failures.is_empty():
		_chapter_status = "FAIL"
		manifest["status"] = _chapter_status
		encoded = JSON.stringify(_json_safe(manifest)) + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		_fail("complete second replay main report exceeds unchanged 192 KiB cap")
		_chapter_status = "FAIL"
	elif not _capture_root.is_empty():
		var path := _capture_root.path_join("manifest.json")
		if FileAccess.file_exists(path):
			_fail("refusing to overwrite second replay manifest")
			_chapter_status = "FAIL"
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				_fail("second replay manifest cannot be saved")
				_chapter_status = "FAIL"
			else:
				file.store_string(encoded)
				file.close()
				if FileAccess.get_sha256(path) != encoded.sha256_text() or FileAccess.get_file_as_string(path) != encoded:
					_fail("second replay manifest full byte readback mismatch")
					_chapter_status = "FAIL"
				if manifest.has("complete_pointer_trace_inline"):
					var stored := JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
					var payload := stored.get("complete_pointer_trace_inline", {}) as Dictionary
					var packed_bytes := Marshalls.base64_to_raw(str(payload.get("payload", "")))
					var decoded := packed_bytes.decompress(int(payload.get("uncompressed_utf8_bytes", 0)), FileAccess.COMPRESSION_ZSTD)
					var physical_hash := HashingContext.new()
					physical_hash.start(HashingContext.HASH_SHA256)
					physical_hash.update(packed_bytes)
					var parsed_rows: Variant = JSON.parse_string(decoded.get_string_from_utf8())
					if physical_hash.finish().hex_encode() != str(payload.get("compressed_sha256", "")) or decoded.get_string_from_utf8().sha256_text() != str(payload.get("uncompressed_utf8_sha256", "")) or not parsed_rows is Array or (parsed_rows as Array).size() != int(payload.get("row_count", -1)) or ReplayIdentity.canonical_sha256({"rows": parsed_rows}) != str(payload.get("stored_JSON_rows_canonical_sha256", "")):
						_fail("actual stored inline pointer decode/physical SHA/canonical/row readback mismatch")
						_chapter_status = "FAIL"
	print("V076_NATURAL_SECOND_REPLAY|status=%s|passed=%d|checks=%d|failures=%d|whole_goals=%d|goal_nonempty_batches=%d|retry=%s|goal_replay=%s|standard_reset=%s|bytes=%d|root=%s" % [_chapter_status, _chapter_passed_checks, _chapter_checks, _failures.size(), _replay_full_completions.size(), _replay_batches_total, str(_replay_retry_verified), str(_replay_goal_verified), str(_replay_standard_verified), encoded.to_utf8_buffer().size(), _capture_root])
	if is_instance_valid(current_scene):
		var ending := current_scene
		current_scene = null
		ending.queue_free()
	await _frames(2)
	quit(0 if _chapter_status == "PASS" and _failures.is_empty() else 1)
