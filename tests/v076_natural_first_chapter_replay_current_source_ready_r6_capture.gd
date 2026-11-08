extends "res://tests/v076_natural_first_chapter_capture.gd"

# Leaf-only replay coverage. All gameplay/navigation stays on inherited genuine
# Main pointer paths. No cards, resources, goals, or saved progress are injected.
const ChapterReadyHelper := preload("res://tests/v076_natural_chapter_publication_ready_helper.gd")
const CURRENT_CHAPTER_READY_HELPER_SHA := "d9181a2e7b16fafcf99c89812fa494864bbbe19191311b0a8fd51c250ce338a9"
const FirstReplayIdentity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const FIRST_REPLAY_PARENT_SHA := "278264061c852837192a08555afb620782f4b72a665661ea6c3185e1630f4d8b"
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
const FIRST_REPLAY_SHARED_SECONDS := 600
const FIRST_REPLAY_PHASE_SECONDS := 90

var _current_chapter_ready: Dictionary = {"schema": "V076NaturalChapterReadinessV1", "scope": "GUI pace publication boundaries under original budgets", "maximum_scalar_rows": 32, "wait_budget_extended": false, "force_hold_release": false, "authority_writes": 0, "extra_gestures": 0, "shared_phase_deadlines": {}, "rows": []}
var _first_replay_current_source_validation: Dictionary = {}
var _first_replay_finishing := false
var _first_replay_initial_checked := false
var _first_replay_goal_replay_verified := false
var _first_replay_standard_reset_verified := false
var _first_replay_baseline_observation: Dictionary = {}
var _first_replay_selector_evidence: Array[Dictionary] = []
var _first_replay_leases: Array[Dictionary] = []
var _first_replay_completions: Array[Dictionary] = []
var _first_replay_source_evidence: Array[Dictionary] = []
var _first_replay_saved_readbacks: Array[Dictionary] = []
var _first_replay_free_start: Dictionary = {}
var _first_replay_first_save_sha := ""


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


func _first_replay_validate_current_source() -> bool:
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
	_first_replay_current_source_validation = {"schema": "V076CurrentReplaySourceBindingV1", "runtime_actual_flags": flags, "default_launcher_24_flags_exact": flags_exact, "runtime_actual_bound_source_sha256": actual_hashes, "current_source_bindings_exact": sources_exact, "bound_source_count": CURRENT_REPLAY_SOURCE_BINDINGS.size(), "actual_driver_resource": "res://tests/v076_natural_first_chapter_replay_current_source_ready_r6_capture.gd", "actual_driver_sha256": FileAccess.get_sha256("res://tests/v076_natural_first_chapter_replay_current_source_ready_r6_capture.gd"), "source_scope": "89 production bindings for pending result-modal-mask v5 with Surface and ChapterCoordinator candidate pins, plus eight unchanged replay/input ancestors; root must apply and independently verify final production vector and this leaf before/after", "no_runtime_rule_or_state_change": true}
	_first_replay_current_source_validation["GUI_publication_readiness"] = _current_chapter_ready

	if not _chapter_expect(flags_exact, "current First replay uses all 24 actual default launcher flags; unqualified planet candidate stays off"):
		return false
	return _chapter_expect(sources_exact, "current First replay binds the exact current production and unchanged input ancestors before gameplay")


func _chapter_bind_main() -> bool:
	# Every rebind shares the original absolute deadline; retry never resets it.
	_deadline_msec = _started_msec + FIRST_REPLAY_SHARED_SECONDS * 1000
	_loop_phase_budget_ms = FIRST_REPLAY_PHASE_SECONDS * 1000
	if not super._chapter_bind_main():
		return false
	if _first_replay_baseline_observation.is_empty():
		var flags: Dictionary = {}
		for key in CURRENT_REPLAY_DEFAULT_FLAGS:
			flags[key] = OS.get_environment(key)
		var hashes: Dictionary = {}
		for path in ["res://tests/v076_natural_first_chapter_capture.gd", "res://tests/v076_natural_first_chapter_replay_current_source_ready_r6_capture.gd", "res://tools/launch_local_playtest.ps1", MAIN_SCENE]:
			hashes[path] = FileAccess.get_sha256(path)
		_first_replay_baseline_observation = {"actual_environment_flags": flags, "actual_source_sha256": hashes, "process_id": OS.get_process_id(), "shared_absolute_deadline_msec": _deadline_msec, "shared_wall_budget_seconds": FIRST_REPLAY_SHARED_SECONDS, "phase_budget_seconds": FIRST_REPLAY_PHASE_SECONDS, "requested_first_replay_argument": _loop_argument("--loop-first-replay", "true")}
		if not _first_replay_validate_current_source():
			return false
		_first_replay_baseline_observation["current_source_validation"] = _first_replay_current_source_validation
		if not _chapter_expect(str(hashes["res://tests/v076_natural_first_chapter_capture.gd"]) == FIRST_REPLAY_PARENT_SHA, "leaf extends the unchanged frozen First parent source"):
			return false
	return true


func _chapter_check_selector(stage: String) -> bool:
	if not super._chapter_check_selector(stage):
		return false
	var snapshot := _chapter_snapshot()
	var progress := snapshot.get("progress", {}) as Dictionary
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var view: Dictionary = selector.call("public_view_snapshot")
	var second: Dictionary = {}
	for value in (view.get("projection", {}) as Dictionary).get("chapters", []) as Array:
		var row := value as Dictionary
		if str(row.get("chapter_id", "")) == ChapterCatalog.SECOND_CHAPTER_ID:
			second = row
	var button := selector.call("get_chapter_start_button", ChapterCatalog.SECOND_CHAPTER_ID) as Button
	var initial: bool = stage == "initial_selector"
	var actual_unlocked: bool = bool(second.get("unlocked", false))
	_first_replay_selector_evidence.append({"stage": stage, "run_instances": _first_replay_instance_ids(), "progress_revision": progress.get("revision"), "completed_chapter_ids": (progress.get("completed_by_chapter", {}) as Dictionary).keys(), "second_chapter_id": ChapterCatalog.SECOND_CHAPTER_ID, "second_row": second.duplicate(true), "second_button_exists": button != null, "second_button_disabled": button.disabled if button != null else true, "second_unlocked": actual_unlocked})
	if initial:
		_first_replay_initial_checked = _chapter_expect(not _chapter_saved_only and int(progress.get("revision", -1)) == 0 and (progress.get("completed_by_chapter", {}) as Dictionary).is_empty(), "fresh isolated production progress starts revision zero with no completed chapter")
		if not _first_replay_initial_checked:
			return false
		return _chapter_expect(not second.is_empty() and not actual_unlocked and button != null and button.disabled, "Chapter Two is genuinely locked before any real Chapter One completion")
	return _chapter_expect(not second.is_empty() and actual_unlocked and button != null and not button.disabled and int(progress.get("revision", -1)) == 1 and (progress.get("completed_by_chapter", {}) as Dictionary).has(FIRST_ID), "actual saved Chapter One unlocks Chapter Two without rewarding replay again")


func _first_replay_instance_ids() -> Dictionary:
	return {"main_instance_id": _application.get_instance_id() if is_instance_valid(_application) else 0, "coordinator_instance_id": _chapter_coordinator.get_instance_id() if is_instance_valid(_chapter_coordinator) else 0, "runtime_instance_id": _runtime.get_instance_id() if is_instance_valid(_runtime) else 0, "flow_instance_id": _flow.get_instance_id() if is_instance_valid(_flow) else 0}


func _first_replay_event_indices() -> Dictionary:
	return {"pointer": _input_trace.size(), "application_receipts": _loop_receipts.size(), "accepted_plays": _loop_plays.size(), "resolutions": _loop_resolutions.size(), "purchases": _loop_purchases.size()}


func _chapter_start_selected() -> bool:
	var starts := _first_replay_event_indices()
	if not await super._chapter_start_selected():
		return false
	var lease := _first_replay_instance_ids()
	lease["attempt"] = _first_replay_leases.size() + 1
	lease["runtime_match_id"] = _runtime.get("_match_id")
	lease["event_slice_starts"] = starts
	lease["goal_event_slice_starts"] = _first_replay_event_indices()
	var starts_receipts: Array[Dictionary] = []
	for value in _loop_receipts.slice(int(starts["application_receipts"])):
		var receipt := value as Dictionary
		if str(receipt.get("intent_kind", "")) == "new_game.start" and bool(receipt.get("accepted", false)):
			starts_receipts.append(receipt.duplicate(true))
	lease["accepted_new_game_start_receipts"] = starts_receipts
	if not _chapter_expect(not starts_receipts.is_empty(), "each attempt begins with a currently observed accepted normal new_game.start receipt"):
		return false
	if not _first_replay_leases.is_empty():
		var previous := _first_replay_leases.back() as Dictionary
		var all_different := true
		for key in ["main_instance_id", "coordinator_instance_id", "runtime_instance_id", "flow_instance_id"]:
			all_different = all_different and int(lease[key]) != int(previous[key]) and int(lease[key]) != 0
		if not _chapter_expect(all_different, "normal Retry replaces all four Main/Coordinator/Runtime/Flow instances without relying on match text uniqueness"):
			return false
	_first_replay_leases.append(lease)
	return true


func _chapter_drive_goal(attempt: int) -> bool:
	if not await super._chapter_drive_goal(attempt):
		return false
	var snapshot := _chapter_snapshot()
	var completion := ((snapshot.get("objective", {}) as Dictionary).get("completion", {}) as Dictionary).duplicate(true)
	_first_replay_completions.append(completion)
	var lease := _first_replay_leases.back() as Dictionary
	lease["event_slice_ends"] = _first_replay_event_indices()
	lease["resolved_nonempty_batches"] = int((_chapter_attempts.back() as Dictionary).get("batches", 0))
	lease["maximum_nonempty_batches"] = clampi(int(_loop_argument("--loop-max-batches", "6")), 1, 8)
	lease["completion_index"] = _first_replay_completions.size() - 1
	var starts := lease["goal_event_slice_starts"] as Dictionary
	_first_replay_source_evidence.append({"attempt": attempt, "run_instances": _first_replay_instance_ids(), "completion_index": _first_replay_completions.size() - 1, "completion_canonical_sha256": FirstReplayIdentity.canonical_sha256(completion), "accepted_plays": _loop_plays.slice(int(starts["accepted_plays"])).duplicate(true), "application_receipts": _loop_receipts.slice(int(starts["application_receipts"])).duplicate(true), "current_resolution_receipts": _loop_resolutions.slice(int(starts["resolutions"])).duplicate(true), "actual_owned_facility_slots_after_full_batch": _loop_owned_facilities().duplicate(true), "current_attempt_owned_receipt_verified": _chapter_current_attempt_has_owned_receipt(), "source_join": "completion.source_receipt_ids / committed_action_ids -> this attempt current_resolution_receipts + accepted_plays.target -> actual_owned_facility_slots_after_full_batch; inherited owned-slot predicate also verified"})
	if attempt == 2:
		_first_replay_goal_replay_verified = _chapter_expect(_first_replay_completions.size() == 2 and (snapshot.get("progress", {}) as Dictionary) == _chapter_first_progress, "second natural full-batch goal retains the exact original completion and revision")
		return _first_replay_goal_replay_verified
	return true


func _chapter_check_saved_progress(stage: String) -> bool:
	if not super._chapter_check_saved_progress(stage):
		return false
	var snapshot := _chapter_snapshot()
	var path := str(snapshot.get("save_path", "")).replace("\\", "/")
	var actual_bytes := FileAccess.get_file_as_bytes(path)
	var sha := FileAccess.get_sha256(path)
	_first_replay_saved_readbacks.append({"stage": stage, "save_path": path, "sha256": sha, "byte_count": actual_bytes.size(), "progress_revision": (snapshot.get("progress", {}) as Dictionary).get("revision"), "progress_canonical_sha256": FirstReplayIdentity.canonical_sha256(snapshot.get("progress", {})), "production_restore_exact_current_progress": true, "run_instances": _first_replay_instance_ids()})
	if stage == "first_goal_saved":
		_first_replay_first_save_sha = sha
	if not _first_replay_first_save_sha.is_empty():
		return _chapter_expect(not sha.is_empty() and sha == _first_replay_first_save_sha, "actual replay/reload/free navigation preserves the first completion save bytes: " + stage)
	return true


func _first_replay_start_free_game() -> bool:
	var starts := _first_replay_event_indices()
	var before_instances := _first_replay_instance_ids()
	# false means the helper itself must click the normal root New Run button.
	var accepted := await _loop_start_normal_game(false)
	var typed: Array[Dictionary] = []
	for value in _loop_receipts.slice(int(starts["application_receipts"])):
		var receipt := value as Dictionary
		if str(receipt.get("intent_kind", "")) == "new_game.start" and bool(receipt.get("accepted", false)):
			typed.append(receipt.duplicate(true))
	_first_replay_free_start = {"normal_root_new_run_gesture_required": true, "helper_restarted_argument": false, "accepted": accepted, "before_run_instances": before_instances, "after_run_instances": _first_replay_instance_ids(), "event_slice_starts": starts, "event_slice_ends": _first_replay_event_indices(), "actual_accepted_new_game_start_receipts": typed, "normal_configuration": _normal_configuration.duplicate(true)}
	if not accepted or not _chapter_expect(not typed.is_empty(), "normal root New Run and configured Start actually accept a free new-game receipt"):
		return false
	if not await _loop_set_speed("PauseButton", 0):
		_fail("normal free game Pause was not accepted")
		return false
	if not _runtime.has_method("chapter_runtime_setup_snapshot"):
		_fail("free Runtime has no chapter setup readback")
		return false
	var assets := _chapter_local_assets()
	if not _chapter_expect(bool(assets.get("valid", false)) and int(assets.get("sum", -1)) == 0 and _loop_owned_facilities().is_empty() and _chapter_occupied_slots() == 0, "normal independent free genesis starts zero assets and zero occupied facilities without replay carryover"):
		return false
	var previous := _first_replay_leases.back() as Dictionary
	var all_different := true
	for key in ["main_instance_id", "coordinator_instance_id", "runtime_instance_id", "flow_instance_id"]:
		all_different = all_different and int(before_instances[key]) != int(previous[key]) and int(before_instances[key]) != 0
	if not _chapter_expect(all_different, "normal Chapters return reloads all four instances before independent free New Run"):
		return false
	var setup: Dictionary = _runtime.call("chapter_runtime_setup_snapshot")
	_first_replay_free_start["actual_runtime_setup"] = setup.duplicate(true)
	_first_replay_free_start["phase"] = _loop_phase()
	var snapshot := _chapter_snapshot()
	_first_replay_standard_reset_verified = _chapter_expect(_loop_phase() == "submission" and str(snapshot.get("active_chapter_id", "")).is_empty() and str(setup.get("chapter_id", "")).is_empty() and str(setup.get("match_victory_policy", "")) == "unchanged_runtime_default" and not bool(setup.get("standard_match_rules_changed", true)), "actual independent free submission clears chapter setup and preserves standard victory rules")
	if not _first_replay_standard_reset_verified:
		return false
	if not _chapter_expect((snapshot.get("progress", {}) as Dictionary) == _chapter_first_progress, "actual free new-game start preserves the first saved chapter and revision"):
		return false
	_chapter_final_progress = (snapshot.get("progress", {}) as Dictionary).duplicate(true)
	_chapter_record("actual_free_new_game_started")
	return _chapter_check_saved_progress("actual_free_new_game_started")


func _first_replay_write_sidecar(field: String, rows: Array) -> Dictionary:
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or not DirAccess.dir_exists_absolute(_capture_root):
		return {"ok": false, "error": "sidecar needs the existing guarded fresh E capture root"}
	var text := JSON.stringify(_json_safe(rows)) + "\n"
	var byte_count := text.to_utf8_buffer().size()
	if byte_count > MAX_REPORT_BYTES:
		return {"ok": false, "error": "complete sidecar exceeds unchanged 192 KiB: " + field}
	var filename := "first-replay-evidence-" + field + ".json"
	var path := _capture_root.path_join(filename)
	if FileAccess.file_exists(path):
		return {"ok": false, "error": "refusing existing sidecar: " + filename}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error": "cannot write sidecar: " + filename}
	file.store_string(text)
	file.flush()
	var write_error := file.get_error()
	file.close()
	var bytes := FileAccess.get_file_as_bytes(path)
	if write_error != OK or bytes.size() != byte_count or FileAccess.get_sha256(path) != text.sha256_text():
		return {"ok": false, "error": "sidecar write/flush/full byte SHA readback failed: " + filename}
	var stored: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	if not stored is Array or (stored as Array).size() != rows.size():
		return {"ok": false, "error": "sidecar full-array JSON/row readback failed: " + filename}
	return {"ok": true, "reference": {"schema": "BoundedEvidenceReferenceV1", "field": field, "file": filename, "data_path": "$", "sha256": text.sha256_text(), "canonical_sha256": FirstReplayIdentity.canonical_sha256(stored), "canonical_value_domain": "JSON.parse_string(stored UTF8), FirstReplayIdentity.canonical_sha256", "source_canonical_sha256": FirstReplayIdentity.canonical_sha256(rows), "byte_count": byte_count, "row_count": rows.size(), "all_rows_retained": true, "maximum_file_bytes": MAX_REPORT_BYTES, "relative_to": "directory containing manifest.json", "resolve_before_existing_source_joins": true}}


func _finish() -> void:
	if _finished or _first_replay_finishing:
		return
	_first_replay_finishing = true
	if _chapter_status == "PASS" and _failures.is_empty():
		if not _chapter_expect(_first_replay_initial_checked and _first_replay_goal_replay_verified and _first_replay_completions.size() == 2, "fresh profile and both complete natural goals precede actual free restart") or not await _first_replay_start_free_game():
			_chapter_status = "FAIL"
	_finished = true
	if not _failures.is_empty():
		_chapter_status = "FAIL"
	var total_batches := 0
	for row in _chapter_attempts:
		total_batches += int(row.get("batches", 0))
	var manifest := {
		"schema": "V076NaturalFirstChapterReplayCaptureV1", "status": _chapter_status,
		"evidence_class": "PRODUCTION_MAIN_FIRST_CHAPTER_TWO_NATURAL_GOALS_REAL_FREE_RESTART",
		"main_scene": MAIN_SCENE, "chapter_id": FIRST_ID, "process_id": OS.get_process_id(),
		"window_size": _chapter_visual_size, "headed": DisplayServer.get_name() != "headless",
		"natural_gameplay_automation": true, "normal_pointer_navigation_automation": true,
		"scope": "Chapter One fresh completion/retry completion/unlock/disk restore/actual free new game; not five-chapter or fluidity acceptance",
		"human_green": false, "human_fun_proven": false, "visual_acceptance": false, "production_green": false,
		"fixture_progress_count": 0, "direct_gameplay_command_count": 0, "direct_authority_state_write_count": 0,
		"video_count": 0, "native_diagnostic_capture_count": 0, "small_viewport_stills": _chapter_stills,
		"checks": _chapter_checks, "passed_checks": _chapter_passed_checks, "failures": _failures,
		"elapsed_wall_msec": Time.get_ticks_msec() - _started_msec,
		"shared_wall_budget_seconds": FIRST_REPLAY_SHARED_SECONDS, "phase_budget_seconds": FIRST_REPLAY_PHASE_SECONDS,
		"maximum_nonempty_batches_per_attempt": 8, "configured_nonempty_batches_per_attempt": clampi(int(_loop_argument("--loop-max-batches", "6")), 1, 8),
		"maximum_attempt_count": 2, "maximum_nonempty_batches_total": 16, "resolved_nonempty_batches_total": total_batches,
		"actual_default_baseline_observation": _first_replay_baseline_observation,
		"progress_before": _chapter_baseline_progress, "progress_after_first": _chapter_first_progress, "progress_after_replay_and_free_start": _chapter_final_progress,
		"selector_unlock_evidence": _first_replay_selector_evidence, "actual_attempt_run_leases": _first_replay_leases,
		"attempts": _chapter_attempts, "actual_full_native_completions": _first_replay_completions,
		"actual_current_attempt_source_evidence": _first_replay_source_evidence,
		"actual_saved_progress_readbacks": _first_replay_saved_readbacks, "fresh_main_reloads": _chapter_reloads, "timeline": _chapter_timeline,
		"normal_pointer_input_trace": _input_trace, "free_new_run_evidence": _first_replay_free_start,
		"natural_goal_replay_verified": _first_replay_goal_replay_verified, "standard_mode_reset_verified": _first_replay_standard_reset_verified,
		"report_storage": {"maximum_file_bytes": MAX_REPORT_BYTES, "full_native_completions_retained_inline": true, "all_pointer_rows_retained_inline": true, "no_auxiliary_rows_deleted": true, "reference_resolution": "BoundedEvidenceReferenceV1 requires full adjacent-file byte/SHA/JSON-domain canonical SHA and row-count verification, then substitute its complete root array before source joins; match text alone is not run identity."},
		"limitations": ["Optional PNGs are static Hidden viewport observations, not realtime video or fluidity evidence.", "First goal completion is the complete existing facility-objective result; full actual resolution receipts and owned slots accompany it, without asserting a monster-native payload for a Starter facility.", "This leaf validates only Chapter One; Root combines independently frozen chapter results."]
	}
	var encoded := JSON.stringify(_json_safe(manifest)) + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		var candidates: Array[Dictionary] = []
		for field in ["actual_current_attempt_source_evidence", "timeline", "actual_saved_progress_readbacks", "selector_unlock_evidence", "fresh_main_reloads"]:
			candidates.append({"field": field, "bytes": JSON.stringify(_json_safe(manifest[field])).to_utf8_buffer().size()})
		candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return int(left["bytes"]) > int(right["bytes"]))
		for candidate in candidates:
			if encoded.to_utf8_buffer().size() <= MAX_REPORT_BYTES:
				break
			var field := str(candidate["field"])
			var stored := _first_replay_write_sidecar(field, manifest[field] as Array)
			if not bool(stored.get("ok", false)):
				_fail(str(stored.get("error", "sidecar persistence failed")))
				_chapter_status = "FAIL"
				break
			manifest[field] = stored["reference"]
			encoded = JSON.stringify(_json_safe(manifest)) + "\n"
	manifest["status"] = _chapter_status
	encoded = JSON.stringify(_json_safe(manifest)) + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		_fail("First replay primary report exceeds unchanged 192 KiB; no oversized report written")
		_chapter_status = "FAIL"
	elif not _capture_root.is_empty():
		var path := _capture_root.path_join("manifest.json")
		if FileAccess.file_exists(path):
			_fail("refusing existing First replay manifest")
			_chapter_status = "FAIL"
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("cannot persist First replay manifest")
				_chapter_status = "FAIL"
			else:
				output.store_string(encoded)
				output.flush()
				var write_error := output.get_error()
				output.close()
				if write_error != OK or FileAccess.get_file_as_bytes(path).size() != encoded.to_utf8_buffer().size() or FileAccess.get_sha256(path) != encoded.sha256_text():
					_fail("First replay primary report full byte readback failed")
					_chapter_status = "FAIL"
	print("V076_NATURAL_FIRST_CHAPTER_REPLAY|status=%s|passed=%d|checks=%d|failures=%d|attempts=%d|nonempty_batches=%d|json_bytes=%d|goal_replay=%s|standard_reset=%s|root=%s|visual_acceptance=false|human_fun_proven=false" % [_chapter_status, _chapter_passed_checks, _chapter_checks, _failures.size(), _first_replay_completions.size(), total_batches, encoded.to_utf8_buffer().size(), _first_replay_goal_replay_verified, _first_replay_standard_reset_verified, _capture_root])
	if is_instance_valid(current_scene):
		var ending_scene := current_scene
		current_scene = null
		ending_scene.queue_free()
	await _frames(2)
	quit(0 if _chapter_status == "PASS" and _failures.is_empty() else 1)
