extends "res://tests/v076_natural_warehouse_practice_overlay_capture.gd"

# Current-source observer leaf. Original economics, budgets and legal gameplay,
# with normal maintenance4x and restored native text scrolling. No authority writes.
const CMP_EXPECTED_SOURCE := {
    "res://scenes/main.tscn": "6224984C80953C2CC01A067A35DCD4959539BD5916C022E6CEC91CF99B76EDCD",
    "res://scenes/runtime/V075RuntimeComposition.tscn": "D64CE37DAA3634A97CE6FB3CFB5D4B40182839832D62922C7999441762F9F0B9",
    "res://scenes/ui/map/PlanetDistrictNode.tscn": "58DD92D0A3F94F648FC9EB750FC49736D6C955F50E8249008B73604023446349",
    "res://scenes/ui/MenuOverlay.tscn": "71E0E1ADFDD23977BDF65746F2D0A71B142B87754C62B8EA25898930338052BB",
    "res://scenes/ui/PlanetBoard.tscn": "F187EF008CF4FD60130261F92A008781CAD73ED189FA134C81ED42F91B3B4273",
    "res://scenes/ui/PlanetMapView.tscn": "BA9C576444A90A083700B3E0022E8B6B83D7E943B3CC16E70B7662D72E578B07",
    "res://scenes/ui/V073SampleGameScreen.tscn": "2D9AD96839D15BB4642E1538EF4EAB8F6182CF30F15B14E22EBACC861D5262E9",
    "res://scenes/ui/v075/V075SampleGameScreen.tscn": "7348ACEC96DA91B453FCDA06FCEE8A4D9968546C5273A13DCDDB35B38E83BFED",
    "res://scenes/ui/v076/v076_chapter_goal_readable_layout.tscn": "ECCD01B111A88883F936B8CEF6BA2DEDA814F6FEB47C35584915F4CF758FCEF1",
    "res://scenes/ui/v076/v076_vertical_supply_rail_layout.tscn": "C67F8489BCD5443AE1DEE0345560781DDD71487E97E1E0CDFC18379FF501F59B",
    "res://scenes/ui/v076/V076ChapterSelectionPanel.tscn": "136091F659023328B2E6EA64066F095CF302500866699B0E47F97C56897D9E4C",
    "res://scenes/ui/v076/V076WarehousePracticeReadOnlyOverlay.tscn": "865FE1E8D82B59772C522696C869E38172C7079422DD346AACB8356BCFAD0286",
    "res://scripts/CardUI.gd": "6FE462F252C521819445F41C64339F46806195A904EB8E92BE6E9FC444320A57",
    "res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd": "E0034BAEA043D9458B2EE876977510D470D1ACA5819422E88F5803BE6B89FF96",
    "res://scripts/presentation/v076_batch_combat_maintenance_pending.gd": "B9EF5F9281F69ADD7797BE3B3BBF47E818CA4D4FDFF63855A095C661BC3DC1E3",
    "res://scripts/presentation/v076_combat_attack_stage.gd": "43BD2F0ABF765FEE1830056CEA8C950DA9ED6EAECC72778840229B6ED8174BE5",
    "res://scripts/presentation/v076_facility_damage_plan_worker_job.gd": "84ABCC5C341D79F6681E4A5EFED6C90EA560F71D55774DFE6DACC7C53EB6EDD2",
    "res://scripts/presentation/v076_facility_damage_plan.gd": "26CD08FAD019F723830E0AD3B304F52920BE9F26ED6A2E3309EC82BAABA8E816",
    "res://scripts/presentation/v076_native_actor_acquisition_checkpoint.gd": "B716766EB83C253604C0D46412DF3B9E5BC8784A9345E9B42CC8423AE483018B",
    "res://scripts/presentation/v076_native_rollback_pre_read_stager.gd": "F0AF8FD6648DFAC764D8D90A0ED86D0F96430354C1D0CAFE2FD44B183D2CD19E",
    "res://scripts/presentation/v076_parallel_public_resolution_lanes.gd": "CD08F4C6F2ECA6F9D0BC8627C105EBFEB8673108FD2765C18311096E273AF04A",
    "res://scripts/presentation/v076_player_snapshot_tail.gd": "2D4EA044CA14BC1D3DE0907F309753856ABCCC38ACBEF5D3EA65EA8EDC18B288",
    "res://scripts/presentation/v076_presentation_animation_director.gd": "12A70D31E5C65704393BC211C3AAE2594CAAAC900C441102B1FD0D205637183D",
    "res://scripts/presentation/v076_public_dbg_monster_arrangement.gd": "61ABD97CE3303B05D42E829EC549A3684BF073EBBD66DB4A173A4ACC40B9DCF4",
    "res://scripts/ui/bottom_countdown_bar.gd": "2939BAFD762E9C1DC343AB66DB2155F7D35220681F468E958B6249D083CC1ED8",
    "res://scripts/ui/map/planet_city_marker.gd": "FB1500DA5D9ECD8902F72928A96F6B73E9AE589EAB4FBA0B7B57CB5CF0E23B51",
    "res://scripts/ui/map/planet_district_node.gd": "DF907533864D385C0E69C1709924A3F3FA3EA69850EDC2215D8080926BC0C06C",
    "res://scripts/ui/menu_overlay.gd": "645F0571E2108199A0587B0093E0338BE4955F901FCC2DDBD667AE26E01CFF25",
    "res://scripts/ui/menu_root_lobby.gd": "279C922FC6FBBE99EBAB39DE61DCEBC7017FE9409B472AAE66068C3F009F3B95",
    "res://scripts/ui/planet_board.gd": "A01FAFE307EBD895FE201828209E0429BA02ED63E4D7A3D5F5F4879334FEB56C",
    "res://scripts/ui/planet_map_view.gd": "1F945CBE13FE0EF39311D79326F8ACCCABA08982312A57D29528267F53425E16",
    "res://scripts/ui/v073/v073_sample_game_screen.gd": "6FB50EF3C639EFC1B9EE51F79B1CF5CBE914C9739C80C33A97E15A0BD3E29B56",
    "res://scripts/ui/v074/v074_asset_pip_group.gd": "840189034CBE404ABA6257169438E9BF6D4967B586E3918FCEBDBEC623D4D709",
    "res://scripts/ui/v074/v074_sample_game_screen.gd": "0EB38127FEF11651BB45B999417C02B8B6D8E10015A9096C2682EDD5E2D60603",
    "res://scripts/ui/v075/v075_combat_player_surface.gd": "990B5816261D57CA3E59C829902C8A9F51B898B760A13A1FBB3549DA0D621C4A",
    "res://scripts/ui/v075/v075_new_game_loading_overlay.gd": "00B4816EB8A82447BDAA9E8DBEBCD9B075412C43C97259926CF547CD29762E44",
    "res://scripts/ui/v075/v075_public_action_arrangement.gd": "E7C9BE8F8DE0078E077CC0F04C023E7EE0BEA3AF727ECBB270DF5592020DF9D4",
    "res://scripts/ui/v075/v075_sample_game_screen.gd": "B468162E9B7CA3C6571AD3598CC715D0C8E72F509DD825D481D0983B28CE95C6",
    "res://scripts/ui/v076/v076_chapter_goal_readable_layout.gd": "40287A02BBCAC4DB25DD49FB5B276B3A8441746AD4A8A2337943C71BFCA775EA",
    "res://scripts/ui/v076/v076_chapter_selection_panel.gd": "94DF3BC9980986675C274CCB5ECE515A71D526253C5ABFE85737E31D113767E3",
    "res://scripts/ui/v076/v076_combat_reopen_header_bridge.gd": "3922011E2E995F6D137F62E6BB56BC4DD0F34C1FF344BAEEED9F97D05079707D",
    "res://scripts/ui/v076/v076_combat_window_focus_policy.gd": "2187AF7D695950611D361925D4B19BA8C06991DD111875B0CBF3060069D42691",
    "res://scripts/ui/v076/v076_expanded_playfield_layout.gd": "C7280BC665A3D858C8A89EB3353C79E2E04E5075D21A9DAC69677C13C53D2D02",
    "res://scripts/ui/v076/v076_monster_confirm_edge_observer.gd": "4216BE2D84457E4D9A48538369EB77CA1D86591D52F31D1CA71C686B9A098CEB",
    "res://scripts/ui/v076/v076_monster_target_commitment.gd": "CA0EC8FD1AA0E83E6496075B6219083A77902C9A2236C912D18078D29E192B85",
    "res://scripts/ui/v076/v076_planet_focus_zoom_controller.gd": "C31C41F00E0AD9374C2F5A7BB0C882F71A8E48A66AD51E6A4EDAD73968222AAC",
    "res://scripts/ui/v076/v076_readable_card_detail.gd": "0C9937B4E4DE5B7215FCBAD5561F1610A8A61C0661DF4FF1BD339D6F17FEFD89",
    "res://scripts/ui/v076/v076_vertical_supply_rail_layout.gd": "833EE5418EC7C6F1D05E0EFD9DB8430E14C4D4C443D61546E7E32011B1E7E972",
    "res://scripts/ui/v076/v076_warehouse_practice_readonly_overlay.gd": "3E09C38C3D079CF9B8DB75E9CD9905FB8CDCE81E6BF572E00FFA1FB061753216",
    "res://scripts/v07_adapters/v07_canonical_data_codec.gd": "F193745779D7FEDCCBB18BB880545EFF48985C7CCA8A360D686CD51CE58CBDD9",
    "res://scripts/v07_semantic/v07_asset_batch_core.gd": "E3F3C34D025E9111A398EF74CDF45C825781CD5E542557B4FB0155ED04B06EAD",
    "res://scripts/v07_semantic/v07_dbg_deck_core.gd": "09A9FE7EF7ADA808EF281F235A248C279036CD532B7D3068501C50E4EA14E50E",
    "res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd": "BCD344BBC47235E461838F57C66B14CC8258DF7F7FC3E8621A799E201E94FE86",
    "res://scripts/v07_semantic/v07_unified_card_track_core.gd": "1537FFD8EF9514FF28A50D32CE80976A5A73A55EF370289041DB7DCAC0A75D7D",
    "res://scripts/v073_runtime/v073_sample_runtime_owner.gd": "73FB4E32CE74663CF89B44731D5EE2E10295FB5C9476D22FF931283E0CBCE7AB",
    "res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd": "B0AFB6891956C818F3BDDD1491195E5C5CCEB16F722DBC6528B4B7364AA1BFBD",
    "res://scripts/v074/facility/v074_facility_runtime_core.gd": "30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F",
    "res://scripts/v074/track/v074_shared_sushi_track_core.gd": "9F96D2D6CCDEE44508709F5117E1988220F31EE5281AB6A5414F6591BE046CFB",
    "res://scripts/v074/warehouse/v074_warehouse_card_catalog.gd": "E1D39C7793AA2C61CD3E8DD3FE984159458C831D75AEAB38A2A001FA5B5E509C",
    "res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd": "8270BDA05E0D518959E14D824910FD9A2665732EF13CCFF61CC829BB4601D285",
    "res://scripts/v075_runtime/v075_application_flow.gd": "916B9073CD6F68DAE276E9BB54A18D10C2AC4FFFE08DB93C6CA47EF0703CC05E",
    "res://scripts/v075_runtime/v075_runtime_owner.gd": "858D63A97E0A7CBC4860EA333AA51147B73BA17B64A5295C3412CC91EF66443B",
    "res://scripts/v075/ai/v075_combat_ai_adapter.gd": "5864188BE9236D5EFDE8D123260E972DD1C6B23DDAFB467D077F32F07ED12EF5",
    "res://scripts/v075/cards/v075_card_definition_registry.gd": "0A06F99A7ED010595865ED7D1C339FE15516586891E60C2C912729A745D92932",
    "res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd": "053299B83B352CB12DF92DCB197E55247F80DB769540D6D06AF73D0E3E69878A",
    "res://scripts/v075/military/v075_military_mission_core.gd": "CE8899F979DA72DBEB3C62EC42D2ACBAD9EAF8CD53366C26C35F0037A972442B",
    "res://scripts/v075/monster/v075_monster_source_core.gd": "D3F9F9D47AA9DEF1436F44AA88CE1BC644DE0583E2F9DA230B16D454C1038850",
    "res://scripts/v075/runtime/v075_combat_runtime_owner.gd": "B150DD4F3BBADC2395B114E78B52C24D2BAE2147A8F14CB74B8D11E2DC5B56A0",
    "res://scripts/v075/runtime/v075_public_action_batch_core.gd": "BB75F1EEC3D5F5F0AF6F22E916F6EE92D0EBB2489CC7085163A2428730A5E994",
    "res://scripts/v076/chapter/v076_chapter_catalog.gd": "30724BD5DDED81709FAE8892B3F22B295736F4EDA760991124E6C4243455701B",
    "res://scripts/v076/chapter/v076_chapter_commodity_supply_profile.gd": "CAFE4581931147DEE96A4EA77FF454891A37A0E9EBE7DFFB6CFAE451859FD62B",
    "res://scripts/v076/chapter/v076_chapter_coordinator.gd": "7090F9F39B90176AEB00EC53C670974D9E328EB329D95F8405BBA153CC9DDBFE",
    "res://scripts/v076/chapter/v076_chapter_objective_adapter.gd": "D1C4B8E87CEA5137E0AEA1DF0307CC700102B90C160340E0166BB03A0370B058",
    "res://scripts/v076/chapter/v076_chapter_progress.gd": "BAD541ED2D9F8FA13101678FD63AD2AAD6DCE2FD52CA6CA0DE6320353B63A655",
    "res://scripts/v076/chapter/v076_chapter_runtime_setup_contract.gd": "A496AD01E4F0DE9C0A48BB3C975FA8313CB6A13EA69188C49A22F974ADF0B319",
    "res://scripts/v076/chapter/v076_chapter_second_revision1_compatibility.gd": "EABA7A74C032EDAF948055CEADD17E52315D63330DFB2A25B6C29C3831043A80",
    "res://scripts/v076/chapter/v076_chapter_warehouse_pressure_preset.gd": "412B3539DF0166388FDD0EBC970AB967B865EB1E30186AA138A2A115ECA89DF9",
    "res://scripts/v076/chapter/v076_integrated_chapter_objective.gd": "795F8AA27D2F76E878D857E40653481B65D9F9DAC91A5E6CAFE2ABC437082C6C",
    "res://scripts/v076/chapter/v076_military_chapter_objective.gd": "222C6675E3F72B7E887081AFA86CA3DB5FAC4BDAA310AAFD398C9E319E3F7C68",
    "res://scripts/v076/chapter/v076_military_chapter_witness.gd": "185B0912B82A71F49A6BA5D1883DAB0F870A8FA8747F15FF8B297A81ECA107A6",
    "res://scripts/v076/chapter/v076_monster_chapter_objective.gd": "AAFBB4D228BD7E4DFC5DA826024D9207ABF35F33E0F6319BC8EE8CD663C31ECF",
    "res://scripts/v076/diagnostics/v076_ai_observation_witness_hashes.gd": "69FBBF71B8930B1A12C9E2D8EAA19E35CC6B40EDCA02968E92A6B417CA77E827",
    "res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd": "C9236C66578DD1B8DC821D1ACBDA8CAD81E29C22DB11480AA807E63B1B2CFFFB",
    "res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd": "A69C16D54E2C978CCFF4468F459C15D10926AB3869E8FB462313D49E1D3FE734",
    "res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd": "986AD371F0EFFD6A25CA6EA9FCE5FFE1F52E3F92A856B5A7E1A3880F61950CD6",
    "res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd": "DC15182C62CACACBE65E88AFA35B74EF89AAEE3D276BB12FF618BA88E3EE6249",
    "res://scripts/v076/economy/v076_commodity_install_authority_bridge.gd": "215900C707EFD4BFE5125415102E65E825D8AF0D91C7BD273193E15CB7B568CC",
    "res://scripts/v076/economy/v076_commodity_inventory_transaction.gd": "A284C71C6F6CFD0821B6E96984C3FD2722333EA2537FC7BC8556F6142349396C",
    "res://scripts/v076/economy/v076_commodity_native_owner_facade.gd": "1CBD031BC69D343ED6B9589AC77F874161AC479B7985A717DFF9B4E112380F37",
    "res://scripts/v076/economy/v076_commodity_native_source_adapter.gd": "CFAD49188FFA3B9F7FCD9E8C573172E6FBC46F90FDB48AFAAC6697615423D7DC",
    "res://scripts/v076/economy/v076_commodity_runtime_config.gd": "F281B27F720CF33FBF5964D9D4B9B23676944629BA048C34D7761F8DCC70000C",
    "res://scripts/v076/economy/v076_commodity_runtime_core.gd": "59ABB89FFFC7F66CD5BA0BEEDC11F4F6E623DC641CB0AEFDB48C9D1E2B3838EF",
    "res://scripts/v076/economy/v076_commodity_wire.gd": "9B8F943BA6A5AE5C7080CFBB011B570769F753E13E66492E79324C18E015E588",
    "res://scripts/v076/simulation/v076_authority_success_validator.gd": "72C27279DCCA4CFCD0CD86695AF02CAEA5D5A54E0AFA7064F89ED31558541A72",
    "res://scripts/v076/simulation/v076_deterministic_kernel.gd": "4EDF2B638198DCFB642E85F33CE0E5358BCD9A2A30B05DDBC77CACFF4A92E639",
    "res://tools/launch_local_playtest.ps1": "68AAD96828031ABAF93FC2D93AA822E68C7E6EDCEC8C6B2B5B1D1307701080C3",
    "res://tools/run_natural_army_mode_sections_pair.ps1": "75777B047198E48A7BDCCF7766A44884B17F19413C7A5263839F766F94821E10",
    "res://tests/v076_natural_combat_animation_capture.gd": "62EF1551EB3D39B1CA148AD385194B118AA760EF4F57D24AC145246B8BF30ED6",
    "res://tests/v076_natural_loop_playability_capture.gd": "8C357DDC235081D15FFFACDD5954E544D4659714FF8B5912E5ADA9AC534E864F",
    "res://tests/v076_natural_first_chapter_capture.gd": "278264061C852837192A08555AFB620782F4B72A665661EA6C3185E1630F4D8B",
    "res://tests/v076_natural_second_chapter_capture.gd": "6833E2E888F17776073AAC368519DF0C791AD51088C7539EC706E6E7C97CD57E",
    "res://tests/v076_natural_second_chapter_commodity_chain_capture.gd": "A719008D1F6D3F43F33803FDDBE8E4C43A2ABB626AF9E33AF73348EDC708BED4",
    "res://tests/v076_natural_warehouse_pressure_preset_capture.gd": "B6C5279EEF42843A21168F674A2128FEE36825E8F85C0C27855D8350B7A0D7B2",
    "res://tests/v076_natural_warehouse_practice_overlay_capture.gd": "A27BC1DDA3DFF6230584442701B511D76A5DDFD3E9BD2DA57AD88FFD982B1478",
}

const CMP_REPORT_BUDGET := 65536
const CMP_EVENT_LIMIT := 48
const CMP_GUI_LIMIT := 10
var _cmp_source_before: Dictionary = {}
var _cmp_source_after: Dictionary = {}
var _cmp_events: Array[Dictionary] = []
var _cmp_gui: Array[Dictionary] = []
var _cmp_paid_resolutions: Array[Dictionary] = []
var _cmp_initial: Dictionary = {}
var _cmp_report_saved := false
var _cmp_speed_ready_wait_calls := 0
var _cmp_speed_ready_wait_msec := 0
const CMP_WAIT_DIAGNOSTIC_BUDGET := 32768
var _cmp_submission_wait_calls: int = 0
var _cmp_maintenance_resume_gestures: int = 0
var _cmp_maintenance_resume_events: Array[Dictionary] = []


func _run() -> void:
	_cmp_source_before = _cmp_source_report()
	if _cmp_source_before.get("matched") != true:
		_fail("current warehouse comparison source binding mismatch: " + JSON.stringify(_cmp_source_before))
		await _finish()
		return
	await super._run()


func _cmp_source_report() -> Dictionary:
	var errors: Array[Dictionary] = []
	var actual_count := 0
	for path: String in CMP_EXPECTED_SOURCE:
		var actual := FileAccess.get_sha256(path).to_upper()
		actual_count += 1
		if actual != CMP_EXPECTED_SOURCE[path] and errors.size() < 8:
			errors.append({"path": path, "expected_sha256": CMP_EXPECTED_SOURCE[path], "actual_sha256": actual})
	return {"matched": errors.is_empty() and actual_count == CMP_EXPECTED_SOURCE.size(),
		"actual_count": actual_count, "expected_count": CMP_EXPECTED_SOURCE.size(),
		"production_count": 97, "inherited_driver_count": 7, "mismatches": errors}


func _cmp_tick() -> int:
	if not is_instance_valid(_runtime):
		return -1
	var value: Variant = _runtime.get("_v076_commodity_world_tick")
	return int(value) if typeof(value) == TYPE_INT else -1


func _cmp_context(stage: String) -> Dictionary:
	var assets: Dictionary = _chapter_local_assets() if is_instance_valid(_runtime) else {}
	return {"stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec,
		"world_tick": _cmp_tick(), "batch": _loop_batch() if is_instance_valid(_runtime) else -1,
		"local_assets": assets,
		"source_card_instance_id": _second_card_id, "owned_warehouse_id": _pressure_warehouse_id}


func _cmp_record(stage: String, extra: Dictionary = {}) -> void:
	if _cmp_events.size() >= CMP_EVENT_LIMIT:
		_fail("bounded warehouse comparison event budget exceeded")
		return
	var row := _cmp_context(stage)
	row.merge(extra)
	_cmp_events.append(row)


func _cmp_initial_rendered_cards() -> Dictionary:
	var result: Dictionary = {"supply": [], "hand": [], "source": "current actual rendered local controls only; no future bag or rival query"}
	for pair in [["supply", "TrackRail"], ["hand", "HandRail"]]:
		var rail := _screen.find_child(str(pair[1]), true, false) as Control
		if rail == null:
			continue
		for child in rail.get_children():
			if not child is Control or not child.has_method("payload") or not child.is_visible_in_tree():
				continue
			var payload: Dictionary = child.call("payload") as Dictionary
			if str(pair[0]) == "supply" and payload.get("claimable") != true:
				continue
			var row: Dictionary = {}
			for key in ["instance_id", "definition_id", "card_definition_id", "card_kind", "primary_color", "primary_asset_cost", "local_slot_index", "claimable", "claimability_state", "cash_price"]:
				if payload.has(key):
					row[key] = payload[key]
			if (result[str(pair[0])] as Array).size() < 16:
				(result[str(pair[0])] as Array).append(row)
	return result

func _chapter_start_selected() -> bool:
	if not await super._chapter_start_selected():
		return false
	_cmp_initial = _cmp_context("normal_practice_new_game")
	_cmp_initial["actual_variant_id"] = _chapter_snapshot().get("active_variant_id")
	_cmp_initial["actual_product_id"] = _goods_product
	_cmp_initial["actual_cash"] = _goods_cash_remaining(str(_runtime.call("local_player_id")))
	_cmp_initial["actual_facility_count"] = _loop_owned_facilities().size()
	_cmp_initial["actual_rendered_local_opening_cards"] = _cmp_initial_rendered_cards()
	_cmp_record("normal_practice_new_game", _cmp_initial)
	return true


# Same economic route and original phase/global limits. In actually published
# paused maintenance, a normal speed button lets remaining AI maintenance tick.
func _loop_wait_for_submission() -> bool:
	_cmp_submission_wait_calls += 1
	var began: int = Time.get_ticks_msec()
	var original_budget: int = _loop_phase_budget_ms
	var deadline: int = mini(_deadline_msec, began + original_budget)
	var resume_before: int = _cmp_maintenance_resume_gestures
	var diagnostic: Dictionary = {"schema": "v076.warehouse_submission_wait_diagnostic.v1",
		"wait_call": _cmp_submission_wait_calls, "status": "BEFORE_ORIGINAL_WAIT",
		"original_phase_budget_msec": original_budget,
		"original_deadline_remaining_msec": maxi(0, deadline - began),
		"before": _cmp_submission_wait_snapshot(), "runtime_authority_writes": 0,
		"added_input_gestures": 0, "per_frame_sampling": false}
	if not _cmp_save_submission_wait_diagnostic(diagnostic):
		return false
	var pace: Dictionary = _screen.get("_pacing_state") as Dictionary
	var resume_ok: bool = true
	if _loop_phase() == "maintenance" and str(_runtime.get("_phase")) == "maintenance" \
			and int(pace.get("multiplier", -1)) == 0 and int(pace.get("effective_multiplier", -1)) == 0:
		resume_ok = await _cmp_resume_paused_maintenance(deadline)
	var accepted: bool = false
	var remaining: int = deadline - Time.get_ticks_msec()
	if resume_ok and remaining > 0:
		# This driver-only remaining allowance includes ready wait and the normal
		# speed gesture within the same original90s. Global600s is untouched.
		_loop_phase_budget_ms = mini(original_budget, remaining)
		accepted = await super._loop_wait_for_submission()
		_loop_phase_budget_ms = original_budget
	elif resume_ok:
		_goods_fail("normal maintenance ready/speed choice exhausted the original phase deadline")
	diagnostic["status"] = "ORIGINAL_WAIT_RETURNED_TRUE" if accepted else "ORIGINAL_WAIT_RETURNED_FALSE"
	diagnostic["elapsed_wait_msec"] = Time.get_ticks_msec() - began
	diagnostic["added_input_gestures"] = _cmp_maintenance_resume_gestures - resume_before
	diagnostic["all_added_resume_gestures"] = _cmp_maintenance_resume_gestures
	diagnostic["actual_latest_resume_events"] = _cmp_maintenance_resume_events
	diagnostic["phase_allowance_enlarged"] = false
	diagnostic["after"] = _cmp_submission_wait_snapshot()
	diagnostic["actual_failure_count"] = _failures.size()
	diagnostic["actual_latest_failures"] = _pressure_report_bounded_failures()
	if not _cmp_save_submission_wait_diagnostic(diagnostic):
		return false
	if not accepted and _failures.is_empty():
		return _goods_fail("original natural submission wait returned false without a reason; inspect warehouse-submission-wait-diagnostic.json")
	return accepted


func _cmp_resume_paused_maintenance(deadline: int) -> bool:
	var last: Dictionary = {}
	var ready: bool = false
	while Time.get_ticks_msec() < deadline:
		var pending: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
		var publication: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary
		var screen_pending: bool = bool(_screen.get("_v076_publication_controls_pending"))
		last = {"consumer_pending": pending.get("consumer_pending"), "current_tick": pending.get("current_tick"),
			"pending_nonce": pending.get("pending_nonce"), "buffered_input_count": pending.get("buffered_input_count"),
			"publication_pending": publication.get("pending"), "pending_event_count": publication.get("pending_event_count"),
			"screen_pending": screen_pending, "phase": _loop_phase()}
		if not str(pending.get("fault_reason", "")).is_empty() or not str(publication.get("fault_reason", "")).is_empty():
			return _goods_fail("normal maintenance resume encountered an actual pending/publication fault: " + JSON.stringify(last))
		ready = pending.get("consumer_pending") != true and int(pending.get("buffered_input_count", 0)) == 0 \
			and publication.get("pending") != true and not screen_pending
		if ready:
			break
		await process_frame
	if not ready:
		return _goods_fail("normal maintenance resume publication/UI gate exceeded the original wait deadline: " + JSON.stringify(last))
	var pace: Dictionary = _screen.get("_pacing_state") as Dictionary
	if _loop_phase() != "maintenance" or str(_runtime.get("_phase")) != "maintenance" \
			or int(pace.get("multiplier", -1)) != 0 or int(pace.get("effective_multiplier", -1)) != 0:
		return true # The published state already advanced or is already running.
	var button: Button = _visible_button("Speed4xButton")
	if button == null or not _loop_control_live(button):
		return _goods_fail("published paused maintenance has no live normal Speed4xButton")
	var before_tick: int = _cmp_tick()
	var before_batch: int = _loop_batch()
	var receipt_start: int = _loop_receipts.size()
	if not await _loop_click(button, "warehouse_normal_paused_maintenance_resume_4x"):
		return _goods_fail("normal Speed4xButton pointer did not activate during paused maintenance")
	_cmp_maintenance_resume_gestures += 1
	var actual_receipt: Dictionary = {}
	var applied: bool = false
	while Time.get_ticks_msec() < deadline:
		for index in range(receipt_start, _loop_receipts.size()):
			var receipt: Dictionary = _loop_receipts[index] as Dictionary
			if receipt.get("intent_kind") == "ui.pacing.set" and receipt.get("accepted") == true:
				actual_receipt = _pressure_report_fields(receipt, ["schema", "intent_id", "intent_kind", "accepted", "reason_code"])
		pace = _screen.get("_pacing_state") as Dictionary
		applied = int(pace.get("multiplier", -1)) == 4 and int(pace.get("effective_multiplier", -1)) == 4 \
			and not actual_receipt.is_empty()
		if applied:
			break
		await process_frame
	if not applied:
		return _goods_fail("normal maintenance Speed4xButton pace/accepted receipt did not confirm within original wait deadline")
	_cmp_maintenance_resume_events.append({"wall_msec": Time.get_ticks_msec() - _started_msec,
		"actual_batch_before": before_batch, "actual_tick_before": before_tick,
		"actual_batch_after": _loop_batch(), "actual_tick_after": _cmp_tick(),
		"actual_accepted_pacing_receipt": actual_receipt, "actual_pace_after": pace,
		"normal_button_path": str(button.get_path()), "publication_gate_clear_before_click": true,
		"runtime_authority_writes": 0, "actual_added_speed_gesture": 1})
	if _cmp_maintenance_resume_events.size() > 8:
		_cmp_maintenance_resume_events.pop_front()
	return true

func _cmp_submission_wait_snapshot() -> Dictionary:
	var pending: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
	var publication: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary
	var pace: Dictionary = _screen.get("_pacing_state") as Dictionary
	var controls: Dictionary = {}
	for control_name: String in ["FinishMaintenanceButton", "LockButton", "PauseButton", "Speed4xButton"]:
		var control: Control = _application.find_child(control_name, true, false) as Control
		var row: Dictionary = _pressure_report_fields(_cmp_control_reading(control),
			["present", "path", "visible", "inside_viewport", "rect", "disabled", "actual_text"])
		if is_instance_valid(control):
			row["mouse_filter"] = control.mouse_filter
			row["actual_live"] = _loop_control_live(control)
		controls[control_name] = row
	var window: Window = _screen.get_window()
	var focus: Control = window.gui_get_focus_owner() if is_instance_valid(window) else null
	var hovered: Control = root.gui_get_hovered_control()
	var trace_tail: Array[Dictionary] = []
	for index in range(maxi(0, _input_trace.size() - 8), _input_trace.size()):
		var row: Dictionary = _pressure_report_fields(_input_trace[index] as Dictionary,
			["purpose", "path", "node_path", "window_path", "route", "mouse_down", "mouse_up",
			"mouse_release_dispatched", "pressed", "button_down", "button_up", "ok", "wall_msec",
			"root_position", "position"])
		row["actual_trace_index"] = index
		trace_tail.append(row)
	var receipt_tail: Array[Dictionary] = []
	for index in range(maxi(0, _loop_receipts.size() - 8), _loop_receipts.size()):
		var row: Dictionary = _pressure_report_fields(_loop_receipts[index] as Dictionary,
			["schema", "intent_id", "intent_kind", "accepted", "reason_code", "batch_id", "match_id",
			"active_match_id", "receipt_id", "card_kind", "destination_zone"])
		row["actual_receipt_index"] = index
		receipt_tail.append(row)
	return {"wall_msec": Time.get_ticks_msec() - _started_msec,
		"screen_phase": _loop_phase(), "actual_runtime_phase": str(_runtime.get("_phase")),
		"actual_batch": _loop_batch(), "actual_local_commodity_world_tick": _cmp_tick(),
		"actual_pace": pace, "screen_publication_controls_pending": bool(_screen.get("_v076_publication_controls_pending")),
		"pending_tick": _pressure_report_fields(pending, ["consumer_pending", "current_tick", "pending_nonce",
			"buffered_input_count", "fault_reason", "can_resume", "candidate_enabled", "private_phase_cursor",
			"private_ordered_index", "private_ordered_count", "private_waiting_for_plan", "private_runtime_started"]),
		"publication": _pressure_report_fields(publication, ["pending", "capture_active", "pending_event_count", "delivered_event_count",
			"barrier_retained_elapsed_us", "fault_reason", "experimental_worker_enabled", "writes_authority"]),
		"actual_controls": controls, "actual_window_path": str(window.get_path()) if is_instance_valid(window) else "",
		"actual_window_visible": window.visible if is_instance_valid(window) else false,
		"actual_window_focused": window.has_focus() if is_instance_valid(window) else false,
		"actual_gui_focus_path": str(focus.get_path()) if is_instance_valid(focus) else "",
		"actual_gui_hover_path": str(hovered.get_path()) if is_instance_valid(hovered) else "",
		"actual_pointer_trace_count": _input_trace.size(), "actual_input_receipt_count": _loop_receipts.size(),
		"actual_maintenance_trace_count": _cmp_maintenance_count(_input_trace, false),
		"actual_maintenance_receipt_count": _cmp_maintenance_count(_loop_receipts, true),
		"actual_latest_pointer_trace": trace_tail, "actual_latest_input_receipts": receipt_tail,
		"only_local_input_and_published_gui_observed": true, "owner_authority_dump": false}


func _cmp_maintenance_count(rows: Array, receipts: bool) -> int:
	var count: int = 0
	for value in rows:
		if value is Dictionary and _cmp_is_maintenance_row(value as Dictionary, receipts):
			count += 1
	return count


func _cmp_is_maintenance_row(row: Dictionary, receipts: bool) -> bool:
	return str(row.get("intent_kind", "")) == "maintenance.finish" if receipts \
		else str(row.get("purpose", "")) in ["normal_maintenance_finish", "normal_maintenance_finish_retry"]


func _cmp_save_submission_wait_diagnostic(diagnostic: Dictionary) -> bool:
	var encoded: String = JSON.stringify(_json_safe(diagnostic)) + "\n"
	if encoded.to_utf8_buffer().size() > CMP_WAIT_DIAGNOSTIC_BUDGET:
		return _goods_fail("bounded submission-wait diagnostic exceeds 32KiB; original gameplay budget was not raised")
	var file: FileAccess = FileAccess.open(_capture_root.path_join("warehouse-submission-wait-diagnostic.json"), FileAccess.WRITE)
	if file == null:
		return _goods_fail("cannot save actual E submission-wait boundary diagnostic")
	file.store_string(encoded)
	file.close()
	return true


# Report projection only: keep all original non-maintenance evidence, complete
# paid costs/install/endpoints/Native consumes and the unchanged 192KiB cap.
# Repeated maintenance rows remain count/hash bound with their first/last eight.
func _pressure_bounded_report(raw: Dictionary) -> Dictionary:
	var report: Dictionary = super._pressure_bounded_report(raw)
	var budget: Dictionary = report.get("report_budget", {}) as Dictionary
	report.erase("report_budget")
	var sections: Dictionary = {"actual_pointer_trace": "pointer-trace", "actual_pointer_input_receipts": "input-receipts", "actual_samples": "native-samples"}
	for section: String in sections:
		var rows: Array = raw.get(section, []) as Array
		var reference: Dictionary = _cmp_save_complete_sidecar(str(sections[section]), rows, rows.size())
		report[section] = {"complete_artifact": reference, "original_row_count": rows.size(),
			"all_identities_status_card_target_cost_and_order_preserved": true, "omitted_rows": 0}
	budget["compression_policy"] = str(budget.get("compression_policy", "")) \
		+ "; complete raw pointer/receipt/sample sequences in finite SHA/count/full-UTF8-readback artifacts; no row omission or main-cap increase"
	report["original_economic_rules_costs_and_assertions_unchanged"] = true
	report["additional_normal_maintenance_resume_gestures"] = _cmp_maintenance_resume_gestures
	report["actual_latest_normal_resume_events"] = _cmp_maintenance_resume_events
	report["phase_budget_enlarged"] = false
	report["legal_input_order_change"] = "published paused-maintenance normal4x then original Finish/wait and caller Pause; checkpoints use normal restored wheel"
	report["complete_evidence_artifacts"] = _cmp_sidecar_limits()
	if not _failures.is_empty():
		report["status"] = "FAIL"
		report["failures"] = _failures.duplicate()
	budget["retained_section_bytes"] = _pressure_report_section_bytes(report)
	report["report_budget"] = budget
	return report

func _cmp_project_maintenance_rows(rows: Array, receipts: bool) -> Dictionary:
	var maintenance: Array[Dictionary] = []
	for value in rows:
		if value is Dictionary and _cmp_is_maintenance_row(value as Dictionary, receipts):
			maintenance.append(value as Dictionary)
	var retained: Array[Dictionary] = []
	var retained_indices: Array[int] = []
	var maintenance_index: int = 0
	var retained_maintenance_count: int = 0
	for index in range(rows.size()):
		var row: Dictionary = rows[index] as Dictionary
		var keep: bool = true
		if _cmp_is_maintenance_row(row, receipts):
			keep = maintenance_index < 8 or maintenance_index >= maintenance.size() - 8
			maintenance_index += 1
			if keep:
				retained_maintenance_count += 1
		if keep:
			retained.append(row)
			retained_indices.append(index)
	return {"rows": retained, "summary": {"original_projected_row_count": rows.size(),
		"original_maintenance_row_count": maintenance.size(), "retained_maintenance_row_count": retained_maintenance_count,
		"omitted_maintenance_row_count": maintenance.size() - retained_maintenance_count,
		"all_non_maintenance_rows_retained": true, "retained_original_indices": retained_indices,
		"full_projected_maintenance_sha256": JSON.stringify(_json_safe(maintenance)).sha256_text().to_upper(),
		"selection_policy": "first eight and last eight original maintenance rows; all other rows in original order"}}

func _loop_set_speed(name: String, multiplier: int) -> bool:
	if is_instance_valid(_flow) and is_instance_valid(_screen) and _loop_phase() == "submission":
		var beginning: int = Time.get_ticks_msec()
		var deadline: int = mini(_deadline_msec, beginning + _loop_phase_budget_ms)
		_cmp_speed_ready_wait_calls += 1
		# The original Pause gesture precedes the first overlay capture. Wait for
		# normal first-playable and its published controls before that gesture;
		# requiring pace zero here would wait for the command we have not sent.
		var ready: bool = await _cmp_wait_normal_main_ready(deadline, "before_original_" + name, name)
		_cmp_speed_ready_wait_msec += Time.get_ticks_msec() - beginning
		if not ready:
			return false
	var accepted: bool = await super._loop_set_speed(name, multiplier)
	if not accepted:
		return _goods_fail("original normal speed gesture/pace confirmation failed: " + JSON.stringify({
			"control": name, "requested_multiplier": multiplier, "phase": _loop_phase(),
			"actual_pace": _screen.get("_pacing_state") as Dictionary,
			"actual_button": _cmp_control_reading(_visible_button(name))}))
	return true

func _pressure_buy_warehouse() -> bool:
	_cmp_record("paid_warehouse_before_normal_purchase")
	var accepted := await super._pressure_buy_warehouse()
	_cmp_record("paid_warehouse_after_normal_purchase", {
		"accepted": accepted,
		"actual_cash_before": _second_purchase.get("cash_before"),
		"actual_cash_after": _second_purchase.get("cash_after"),
		"actual_destination_zone": (_second_purchase.get("source_transition_evidence", {}) as Dictionary).get("destination_zone"),
		"actual_purchase_batch": _second_purchase.get("batch"),
	})
	return accepted


func _second_on_lifecycle(receipt: Dictionary) -> void:
	super._second_on_lifecycle(receipt)
	if _second_card_id.is_empty() or receipt.get("event_kind") != "CARD_DRAW" \
			or receipt.get("current_player_authorized") != true:
		return
	for card in receipt.get("drawn_card_projections", []) as Array:
		if card is Dictionary and card.get("instance_id") == _second_card_id:
			_cmp_record("paid_warehouse_actual_dbg_draw", {"receipt_id": receipt.get("receipt_id"),
				"source_zone": receipt.get("source_zone"), "target_zone": receipt.get("target_zone")})


func _cmp_control_reading(control: Control) -> Dictionary:
	if not is_instance_valid(control):
		return {"present": false}
	var rect := control.get_global_rect()
	var row: Dictionary = {"present": true, "path": str(control.get_path()),
		"visible": control.is_visible_in_tree(), "inside_viewport": Rect2(Vector2.ZERO, Vector2(root.size)).encloses(rect),
		"rect": {"x": rect.position.x, "y": rect.position.y, "width": rect.size.x, "height": rect.size.y},
		"tooltip_text": control.tooltip_text.left(2048), "actual_font_size": control.get_theme_font_size("font_size")}
	if control is RichTextLabel:
		var rich := control as RichTextLabel
		row["actual_text"] = rich.text.left(4096)
		row["scroll_active"] = rich.scroll_active
		row["visible_line_count"] = rich.get_visible_line_count()
		row["line_count"] = rich.get_line_count()
	elif control is Label:
		row["actual_text"] = (control as Label).text.left(4096)
		row["text_overrun_behavior"] = (control as Label).text_overrun_behavior
		row["max_lines_visible"] = (control as Label).max_lines_visible
	elif control is Button:
		row["actual_text"] = (control as Button).text.left(4096)
		row["disabled"] = (control as Button).disabled
	return row


func _cmp_visible_control_rect(control: Control) -> Rect2:
	if not is_instance_valid(control) or not control.is_visible_in_tree():
		return Rect2()
	var result := control.get_global_rect().intersection(Rect2(Vector2.ZERO, Vector2(root.size)))
	var ancestor := control.get_parent()
	var depth := 0
	while ancestor != null and depth < 32:
		if ancestor is Control and (ancestor as Control).clip_contents:
			result = result.intersection((ancestor as Control).get_global_rect())
		ancestor = ancestor.get_parent()
		depth += 1
	return result


func _cmp_reading_rect(rect: Rect2) -> Dictionary:
	return {"x": rect.position.x, "y": rect.position.y, "width": rect.size.x, "height": rect.size.y}


func _cmp_action_reading_geometry() -> Dictionary:
	var label := _screen.find_child("CurrentActionDetails", true, false) as Label
	var scroll := _screen.find_child("CurrentActionDetailsScroll", true, false) as ScrollContainer
	var confirm := _screen.find_child("CurrentActionConfirmButton", true, false) as Button
	var cancel := _screen.find_child("CurrentActionCancelButton", true, false) as Button
	var targets := _screen.find_child("RegionPopupTargetChoices", true, false) as Control
	var result: Dictionary = {"scope": "existing selected own action controls only; readonly geometry and complete original text",
		"viewport": {"width": root.size.x, "height": root.size.y},
		"label_present": label != null, "scroll_present": scroll != null, "confirm_present": confirm != null,
		"cancel_present": cancel != null, "native_scroll_was_actually_used_by_observer": false,
		"observer_scroll_value_writes": 0, "observer_pointer_movements": 0, "authority_writes": 0}
	if label == null:
		return result
	# This exact plaintext is already visible to the local viewer; no private
	# card registry or hidden/rival state is queried, and no text is shortened.
	result["actual_full_original_text"] = label.text
	result["actual_full_text_utf8_bytes"] = label.text.to_utf8_buffer().size()
	result["actual_original_tooltip"] = label.tooltip_text
	result["label_path"] = str(label.get_path())
	result["label_instance_id"] = label.get_instance_id()
	var authored_control: Variant = _screen.get("_current_action_details")
	result["original_screen_unique_reference_preserved"] = authored_control is Label \
		and (authored_control as Label).get_instance_id() == label.get_instance_id()
	result["actual_font_size"] = label.get_theme_font_size("font_size")
	result["actual_text_overrun_behavior"] = label.text_overrun_behavior
	result["actual_max_lines_visible"] = label.max_lines_visible
	result["actual_visible_characters"] = label.visible_characters
	result["actual_label_content_rect"] = _cmp_reading_rect(label.get_global_rect())
	var label_visible := _cmp_visible_control_rect(label)
	result["actual_label_rect_after_viewport_and_ancestor_clips"] = _cmp_reading_rect(label_visible)
	result["actual_confirm"] = _cmp_control_reading(confirm)
	result["actual_cancel"] = _cmp_control_reading(cancel)
	result["visible_label_overlaps_confirm"] = confirm != null and confirm.is_visible_in_tree() \
		and label_visible.intersects(confirm.get_global_rect())
	result["legal_target_choices_currently_visible"] = targets != null and targets.is_visible_in_tree()
	result["visible_label_overlaps_visible_targets"] = targets != null and targets.is_visible_in_tree() \
		and label_visible.intersects(_cmp_visible_control_rect(targets))
	if scroll == null:
		return result
	var bar := scroll.get_v_scroll_bar()
	var bar_present := bar != null
	var scroll_visible := _cmp_visible_control_rect(scroll)
	var content_height := label.get_global_rect().size.y
	var page: float = float(bar.page) if bar_present else 0.0
	var maximum: float = float(bar.max_value) if bar_present else 0.0
	var minimum: float = float(bar.min_value) if bar_present else 0.0
	var needs_scroll: bool = content_height > page + 0.5
	result["scroll_path"] = str(scroll.get_path())
	result["label_is_direct_native_scroll_child"] = label.get_parent() == scroll
	result["scroll_bounds"] = _cmp_reading_rect(scroll.get_global_rect())
	result["scroll_bounds_after_ancestor_clips"] = _cmp_reading_rect(scroll_visible)
	result["scroll_fully_inside_viewport_and_unclipped"] = scroll_visible.encloses(scroll.get_global_rect())
	result["horizontal_scroll_mode"] = scroll.horizontal_scroll_mode
	result["vertical_scroll_mode"] = scroll.vertical_scroll_mode
	result["native_current_vertical_scroll"] = scroll.scroll_vertical
	result["native_content_height"] = content_height
	result["native_vscroll"] = {"present": bar_present,
		"visible": bar.is_visible_in_tree() if bar_present else false,
		"minimum": minimum, "maximum": maximum, "page": page,
		"value": float(bar.value) if bar_present else 0.0}
	result["content_requires_vertical_scroll"] = needs_scroll
	# A native reachable range is capability evidence. It is not a claim that
	# the observer moved the scroll or visually checked the last line.
	result["native_range_can_reach_content_bottom"] = not needs_scroll or (bar_present \
		and bar.is_visible_in_tree() and page > 0.0 and maximum - minimum >= content_height - 0.5)
	result["scroll_overlaps_confirm"] = confirm != null and confirm.is_visible_in_tree() \
		and scroll_visible.intersects(confirm.get_global_rect())
	result["scroll_overlaps_cancel"] = cancel != null and cancel.is_visible_in_tree() \
		and scroll_visible.intersects(cancel.get_global_rect())
	result["scroll_overlaps_visible_legal_targets"] = targets != null and targets.is_visible_in_tree() \
		and scroll_visible.intersects(_cmp_visible_control_rect(targets))
	return result

func _loop_click(control: Control, purpose: String, require_pressed: bool = true, card_id: String = "", target: Dictionary = {}, purchase_source: Dictionary = {}, purchase_receipt_start: int = -1) -> bool:
	if is_instance_valid(control) and control.name == "CurrentActionConfirmButton" \
			and _cmp_gui.size() < CMP_GUI_LIMIT and is_instance_valid(_screen):
		var pending: Dictionary = _screen.get("_pending_confirm_binding") as Dictionary
		var selected := str(pending.get("card_instance_id", pending.get("source_card_instance_id", card_id)))
		if purpose == "normal_goods_fixed_confirm" or (not _second_card_id.is_empty() and selected == _second_card_id):
			_cmp_gui.append({"purpose": purpose, "world_tick": _cmp_tick(), "batch": _loop_batch(),
				"card_instance_id": selected, "actual_binding": pending.duplicate(true),
				"current_action_details": _cmp_control_reading(_screen.find_child("CurrentActionDetails", true, false) as Control),
				"confirm_control": _cmp_control_reading(control),
				"commodity_popup_body": _cmp_control_reading(_screen.find_child("RegionPopupBody", true, false) as Control),
				"complete_details_scroll_confirm_geometry": _cmp_action_reading_geometry(),
				"before_original_normal_input": true})
	return await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)


# One read-only ready boundary shared by the original speed gesture and the
# existing overlay preparation. The caller supplies its original phase/global
# deadline; no ticks, publication refresh, loading dismissal or pause is forced.
func _cmp_wait_normal_main_ready(deadline: int, purpose: String, control_name: String) -> bool:
	var loading: Control = _application.find_child("V075NewGameLoadingOverlay", true, false) as Control
	var layout: Node = _chapter_coordinator.find_child("ChapterGoalReadableLayout", true, false)
	if loading == null or layout == null or not loading.has_method("debug_snapshot") \
			or not layout.has_method("layout_snapshot"):
		return _goods_fail("actual normal Main loading/goal presentation is absent before " + purpose)
	var last: Dictionary = {}
	while Time.get_ticks_msec() < deadline:
		var pending: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
		var publication: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary
		var timing: Dictionary = loading.call("debug_snapshot") as Dictionary
		var goal: Dictionary = layout.call("layout_snapshot") as Dictionary
		var pace: Dictionary = _screen.get("_pacing_state") as Dictionary
		var control: Button = _visible_button(control_name)
		var screen_pending: bool = bool(_screen.get("_v076_publication_controls_pending"))
		var publication_ready: bool = pending.get("consumer_pending") != true \
			and int(pending.get("buffered_input_count", 0)) == 0 \
			and publication.get("pending") != true and not screen_pending
		var loading_ready: bool = not loading.is_visible_in_tree() and timing.get("active") == false \
			and timing.get("stage_id") == "first_playable" and timing.get("receipt_accepted") == true \
			and timing.get("presentation_fixture_active") == false
		var controls_ready: bool = goal.get("layout_pending") == false \
			and goal.get("focus_enabled") == false and _loop_control_live(control)
		last = {"purpose": purpose, "phase": _loop_phase(), "pending_tick": pending,
			"publication": publication, "screen_pending": screen_pending,
			"loading": timing, "actual_loading_visible": loading.is_visible_in_tree(),
			"goal": goal, "pace": pace, "required_control": control_name,
			"actual_control": _cmp_control_reading(control), "publication_ready": publication_ready,
			"loading_ready": loading_ready, "controls_ready": controls_ready}
		if not str(pending.get("fault_reason", "")).is_empty() \
				or not str(publication.get("fault_reason", "")).is_empty() \
				or not str(timing.get("last_failure_reason", "")).is_empty():
			return _goods_fail("actual normal Main pending/publication/startup fault: " + JSON.stringify(last))
		if _loop_phase() == "submission" and publication_ready and loading_ready and controls_ready:
			return true
		await process_frame
	return _goods_fail("bounded normal Main first-playable/published-controls wait expired: " + JSON.stringify(last))

# UI-only preparation for the existing three paused overlay checkpoints.
# Loading visibility and publication are read; normal goal buttons alone open
# and close the real presentation. No pause request, show(), or refresh call.
func _cmp_prepare_goal_details(stage: String, deadline: int) -> bool:
	var began: int = Time.get_ticks_msec()
	if not await _cmp_wait_normal_main_ready(deadline, "before_goal_details_" + stage, "ChapterGoalToggleButton"):
		return false
	var loading: Control = _application.find_child("V075NewGameLoadingOverlay", true, false) as Control
	var layout: Node = _chapter_coordinator.find_child("ChapterGoalReadableLayout", true, false)
	var toggle: Button = _chapter_coordinator.find_child("ChapterGoalToggleButton", true, false) as Button
	if loading == null or layout == null or toggle == null \
			or not loading.has_method("debug_snapshot") or not layout.has_method("layout_snapshot"):
		return _goods_fail("actual Main loading/compact goal presentation controls are absent")
	var timing: Dictionary = {}
	var goal: Dictionary = {}
	var pace: Dictionary = {}
	var ready: bool = false
	while Time.get_ticks_msec() < deadline:
		timing = loading.call("debug_snapshot") as Dictionary
		goal = layout.call("layout_snapshot") as Dictionary
		pace = _screen.get("_pacing_state") as Dictionary
		if not str(timing.get("last_failure_reason", "")).is_empty():
			return _goods_fail("actual Main startup failed before warehouse overlay UI preparation")
		ready = _loop_phase() == "submission" and not loading.is_visible_in_tree() \
			and timing.get("active") == false and timing.get("stage_id") == "first_playable" \
			and timing.get("receipt_accepted") == true and timing.get("presentation_fixture_active") == false \
			and goal.get("layout_pending") == false and goal.get("toggle_visible") == true \
			and goal.get("focus_enabled") == false and _loop_control_live(toggle) \
			and int(pace.get("multiplier", -1)) == 0 and int(pace.get("effective_multiplier", -1)) == 0
		if ready:
			break
		await process_frame
	if not ready:
		return _goods_fail("bounded normal Main playable/goal UI ready wait expired: " + JSON.stringify({
			"loading": timing, "goal": goal, "pace": pace, "phase": _loop_phase()}))
	var opened: bool = false
	if goal.get("expanded") != true or goal.get("detail_visible") != true:
		if not await _loop_click(toggle, "warehouse_normal_goal_details_open_" + stage):
			return _goods_fail("real ChapterGoalToggleButton pointer did not open goal details")
		opened = true
	var overlay: Control = _overlay_control()
	var detail: PanelContainer = _chapter_coordinator.find_child("ChapterGoalDetailPanel", true, false) as PanelContainer
	while Time.get_ticks_msec() < deadline:
		goal = layout.call("layout_snapshot") as Dictionary
		if goal.get("layout_pending") == false and goal.get("expanded") == true \
				and goal.get("detail_visible") == true and detail != null and detail.is_visible_in_tree() \
				and overlay != null and overlay.is_visible_in_tree():
			break
		await process_frame
	var visible: bool = Time.get_ticks_msec() < deadline and goal.get("layout_pending") == false \
		and goal.get("expanded") == true and goal.get("detail_visible") == true \
		and detail != null and detail.is_visible_in_tree() and overlay != null and overlay.is_visible_in_tree()
	if not visible:
		return _goods_fail("normal goal-details expansion did not reveal the actual warehouse overlay")
	_cmp_record("warehouse_overlay_normal_gui_ready", {"checkpoint": stage,
		"ready_wait_msec": Time.get_ticks_msec() - began,
		"actual_loading_stage": timing.get("stage_id"), "actual_loading_visible": loading.is_visible_in_tree(),
		"actual_goal_toggle_path": str(toggle.get_path()), "normal_goal_open_clicked": opened,
		"actual_goal_detail_path": str(detail.get_path()), "actual_goal_expanded": goal.get("expanded"),
		"actual_goal_detail_visible": detail.is_visible_in_tree(),
		"actual_overlay_visible": overlay.is_visible_in_tree(),
		"authority_writes": 0, "forced_ui_refreshes": 0, "direct_visibility_writes": 0})
	return true


func _overlay_goal_panel(overlay: Control) -> PanelContainer:
	# The existing compact layout reparented the original goal row into this
	# top-level visible detail panel. The separate header strip is not its clip.
	var ancestor: Node = overlay.get_parent() if overlay != null else null
	for unused in range(8):
		if ancestor == null:
			break
		if ancestor is PanelContainer and ancestor.name == "ChapterGoalDetailPanel":
			return ancestor as PanelContainer
		ancestor = ancestor.get_parent()
	return null


func _chapter_capture_still(stage: String) -> void:
	if stage not in OVERLAY_STILL_STAGES or _loop_argument("--loop-small-stills", "false") != "true":
		await super._chapter_capture_still(stage)
		return
	for previous: Dictionary in _chapter_stills:
		if previous.get("stage") == stage:
			return
	var reading_deadline: int = mini(_deadline_msec, Time.get_ticks_msec() + _loop_phase_budget_ms)
	if not await _cmp_prepare_goal_details(stage, reading_deadline):
		return
	if not await _cmp_prepare_segmented_reading(stage, reading_deadline):
		return
	# Parent quantity/tick match, font/width/height/EndPractice checks,
	# sample/image counts, report bounds and 1500ms normal Timer wait stay intact.
	await super._chapter_capture_still(stage)
	var close: Button = _chapter_coordinator.find_child("ChapterGoalCloseButton", true, false) as Button
	if close == null or not await _loop_click(close, "warehouse_normal_goal_details_close_" + stage):
		_goods_fail("real ChapterGoalCloseButton pointer did not restore unobscured normal gameplay")
		return
	await _frames(2)
	var layout: Node = _chapter_coordinator.find_child("ChapterGoalReadableLayout", true, false)
	var goal: Dictionary = layout.call("layout_snapshot") as Dictionary if layout != null else {}
	if goal.get("expanded") == true or goal.get("detail_visible") == true:
		_goods_fail("goal details remained visible after their normal Close button")
	if Time.get_ticks_msec() >= reading_deadline:
		_goods_fail("normal ready/open/read/still/restore/close exceeded original shared phase deadline")

func _cmp_cost_sum(value: Variant) -> int:
	if not value is Dictionary or value.is_empty():
		return -1
	var total := 0
	for amount in value.values():
		if typeof(amount) != TYPE_INT or int(amount) < 0:
			return -1
		total += int(amount)
	return total


func _goods_lock_and_resolve(purpose: String, require_income: bool) -> bool:
	var before := _cmp_context("before_original_lock_and_full_batch")
	if not await super._goods_lock_and_resolve(purpose, require_income):
		return false
	if _pressure_with_warehouse and not _second_card_id.is_empty():
		var state: Dictionary = _runtime.get("_facility_state") as Dictionary
		var queue: Array = state.get("authority_queue", []) as Array
		var receipts: Array = state.get("resolution_receipts", []) as Array
		for index in range(mini(queue.size(), receipts.size())):
			var action: Dictionary = (queue[index] as Dictionary).get("action", {}) as Dictionary
			if action.get("source_card_instance_id") != _second_card_id:
				continue
			var receipt: Dictionary = receipts[index] as Dictionary
			var reserved: Dictionary = action.get("reserved_assets", {}) as Dictionary
			var sum := _cmp_cost_sum(reserved)
			var exact: bool = state.get("status") == "resolved" and action.get("action_id") == receipt.get("action_id") \
				and action.get("facility_action_mode") == "BUILD_NEW" and action.get("facility_type") == "warehouse" \
				and action.get("industry_id") == _goods_color and action.get("region_id") == _goods_region \
				and receipt.get("accepted") == true and receipt.get("outcome_id") == "facility_action_resolved" \
				and receipt.get("facility_created") == true and receipt.get("asset_reservation_consumed") == true \
				and receipt.get("exact_once") == true and sum == 1
			var proof: Dictionary = {"purpose": purpose, "before": before, "after": _cmp_context("after_original_full_batch"),
				"full_batch_id": state.get("batch_id"), "full_batch_status": state.get("status"),
				"source_card_instance_id": action.get("source_card_instance_id"), "action_id": action.get("action_id"),
				"actual_target_region_id": action.get("region_id"), "actual_facility_type": action.get("facility_type"),
				"reserved_assets": reserved.duplicate(true), "reserved_asset_sum": sum,
				"actual_receipt": receipt.duplicate(true), "verified_exact_once_paid_build": exact}
			_cmp_paid_resolutions.append(proof)
			if not _chapter_expect(exact, "current warehouse strategy proves the original actual one-asset same-region BUILD_NEW receipt consumed exactly once"):
				return false
			_cmp_record("paid_warehouse_actual_resolved_cost", {"actual_action_id": action.get("action_id"),
				"reserved_assets": reserved.duplicate(true), "actual_consumed": receipt.get("asset_reservation_consumed")})
	return true


func _cmp_endpoint(row: Dictionary) -> Dictionary:
	return {"stage": row.get("stage"), "world_tick": row.get("world_tick"), "batch": row.get("batch"),
		"cash": row.get("cash"), "assets": row.get("assets"), "counts": row.get("counts"),
		"totals_quanta": row.get("totals"), "seller_gdp_milli": row.get("seller_gdp_milli"),
		"actual_sunlight_and_warehouse_facts": row.get("facilities"),
		"warehouse_facts": row.get("warehouse_facts"), "warehouse_rates": row.get("warehouse_rates"),
		"actual_warehouse_sale_samples": row.get("actual_warehouse_sale_samples")}


func _cmp_interval(source: Dictionary) -> Dictionary:
	if source.is_empty():
		return {}
	var beginning: Dictionary = source.get("start", {}) as Dictionary
	var ending: Dictionary = source.get("end", {}) as Dictionary
	return {"requested_ticks": source.get("requested_ticks"), "actual_ticks": source.get("actual_ticks"),
		"start": _cmp_endpoint(beginning), "end": _cmp_endpoint(ending),
		"sold_delta_quanta": int((ending.get("totals", {}) as Dictionary).get("sold", 0)) - int((beginning.get("totals", {}) as Dictionary).get("sold", 0)),
		"gdp_delta_milli": int(ending.get("seller_gdp_milli", 0)) - int(beginning.get("seller_gdp_milli", 0))}


func _finish() -> void:
	if _finished:
		return
	_cmp_source_after = _cmp_source_report()
	if _chapter_status == "PASS" and _failures.is_empty():
		_chapter_expect(_cmp_source_after.get("matched") == true,
			"current production plus original gameplay parent source bytes stayed frozen across this entire route")
		_chapter_expect(_cmp_initial.get("actual_cash") == 24 and _cmp_initial.get("actual_facility_count") == 0 \
			and (_cmp_initial.get("local_assets", {}) as Dictionary).get("sum") == 0,
			"both current-source routes started normal preset with cash 24, assets zero and no owned facilities")
		if _pressure_with_warehouse:
			_chapter_expect(_cmp_paid_resolutions.size() == 1 \
				and _cmp_paid_resolutions[0].get("verified_exact_once_paid_build") == true,
				"warehouse route has exactly one source-bound paid build consumption, separate from income refresh")
		else:
			_chapter_expect(_second_purchase.is_empty() and _cmp_paid_resolutions.is_empty(),
				"no-warehouse route made no ordinary purchase and no paid warehouse build")
	var report: Dictionary = {"schema": "v076.warehouse_strategy_current_source.v1",
		"status": "PASS" if _chapter_status == "PASS" and _failures.is_empty() else "FAIL",
		"scope": "one real Main optional chapter practice route; compare separate same-preset reports",
		"base_gameplay_unchanged": false, "original_economic_rules_costs_and_assertions_unchanged": true,
		"additional_normal_maintenance_resume_gestures": _cmp_maintenance_resume_gestures,
		"actual_latest_normal_resume_events": _cmp_maintenance_resume_events, "phase_budget_enlarged": false, "route": "paid_warehouse" if _pressure_with_warehouse else "no_warehouse",
		"variant_id": PressurePreset.VARIANT_ID, "match_seed": PressurePreset.SEED, "map_seed": PressurePreset.MAP_SEED,
		"actual_initial": _cmp_initial, "actual_product_id": _goods_product, "actual_region_id": _goods_region,
		"source_before": _cmp_source_before, "source_after": _cmp_source_after,
		"actual_purchase": _pressure_report_acquisition(_second_purchase) if not _second_purchase.is_empty() else {},
		"actual_draw_batch": _second_draw_batch, "actual_hand_visible_batch": _second_hand_visible_batch,
		"actual_one_asset_resolution": _cmp_paid_resolutions, "actual_sale_asset_refresh": _goods_refresh_proof,
		"speed_ready_wait_calls": _cmp_speed_ready_wait_calls, "speed_ready_wait_msec": _cmp_speed_ready_wait_msec,
		"actual_resource_timeline": _cmp_events, "actual_confirm_reading": _cmp_gui,
		"surplus_interval": _cmp_interval(_pressure_surplus), "delayed_sale_interval": _cmp_interval(_pressure_delayed),
		"actual_progress_preserved": (_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_baseline_progress if is_instance_valid(_chapter_coordinator) else false,
		"no_handled_manual_stock_command_exists": true, "stock_and_sale_mechanism": "automatic native factory-first sale, then warehouse sale; remainder auto-ingress",
		"stock_quantity_scale": GoodsProfile.QUANTITY_SCALE, "world_ticks_per_second": GoodsProfile.TICKS_PER_SECOND,
		"runtime_authority_writes": 0, "direct_gameplay_commands": 0, "os_input_count": 0,
		"meaning_of_feedback": "owned inventory and actual SaleReceipt GDP; transfer is not GDP, GDP is not cash; asset refresh only after locked complete batch",
		"elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "failures": _failures,
		"limitations": ["same genesis does not imply identical AI/events or input timing",
			"requested 500-tick intervals can overshoot; compare actual ticks, phase start stocks and native sun/rates before causal benefit claim",
			"saved overflow is future option, not already realized GDP",
			"purchase cash, one color asset, one ordinary slot and DBG draw delay are distinct opportunity costs",
			"automatic tests and these local samples do not prove human fun, full standard-match winner or FPS qualification"]}
	# Freeze the complete three-checkpoint sidecar once. Early summaries carry
	# indices, not stale hashes of an overwritten cumulative file.
	var complete_reading: Dictionary = _cmp_save_complete_sidecar("scroll-reading", _cmp_scroll_proofs, _cmp_scroll_proofs.size())
	for checkpoint: String in _cmp_scroll_by_stage:
		var summary: Dictionary = _cmp_scroll_by_stage[checkpoint] as Dictionary
		summary["complete_artifact"] = complete_reading
		summary["complete_artifact_pending_finish"] = false
	for observation: Dictionary in _overlay_observations:
		if observation.get("critical_paused_checkpoint") == true:
			var summary: Dictionary = observation.get("normal_segmented_reading", {}) as Dictionary
			summary["complete_artifact"] = complete_reading
			summary["complete_artifact_pending_finish"] = false
	var timeline: Dictionary = _cmp_save_complete_sidecar("resource-timeline", _cmp_events, _cmp_events.size())
	var reading: Dictionary = _cmp_save_complete_sidecar("confirm-reading", _cmp_gui, _cmp_gui.size())
	report["actual_resource_timeline"] = {"complete_artifact": timeline, "original_row_count": _cmp_events.size(), "omitted_rows": 0}
	report["actual_confirm_reading"] = {"complete_artifact": reading, "original_row_count": _cmp_gui.size(), "omitted_rows": 0}
	report["complete_evidence_artifacts"] = _cmp_sidecar_limits()
	report["readability_oracle"] = "normal restored native scrolling: complete top/middle/bottom text coverage with original font/width/height/privacy/quantity/exit gates"
	report["status"] = "PASS" if _chapter_status == "PASS" and _failures.is_empty() else "FAIL"
	var encoded: String = JSON.stringify(_json_safe(report)) + "\n"
	if encoded.to_utf8_buffer().size() > CMP_REPORT_BUDGET:
		_fail("bounded warehouse strategy observation report exceeded 64 KiB")
	elif not _capture_root.is_empty():
		var output := FileAccess.open(_capture_root.path_join("warehouse-strategy-observation.json"), FileAccess.WRITE)
		if output == null:
			_fail("actual E warehouse strategy observation cannot be saved")
		else:
			output.store_string(encoded)
			output.close()
			_cmp_report_saved = true
	await super._finish()

# Finite complete evidence artifacts; the original 64/192KiB main caps stay.
const CMP_SIDECAR_MAX_FILES: int = 6
const CMP_SIDECAR_MAX_BYTES: int = 196608
const CMP_SIDECAR_TOTAL_BYTES: int = 1048576
const CMP_SCROLL_WHEEL_LIMIT: int = 12
var _cmp_sidecars: Dictionary = {}
var _cmp_scroll_proofs: Array[Dictionary] = []
var _cmp_scroll_by_stage: Dictionary = {}


func _cmp_save_complete_sidecar(key: String, payload: Variant, row_count: int) -> Dictionary:
	var allowed: Array[String] = ["pointer-trace", "input-receipts", "native-samples", "resource-timeline", "confirm-reading", "scroll-reading"]
	if key not in allowed or _capture_root.is_empty():
		_goods_fail("invalid complete warehouse evidence artifact identity/root")
		return {}
	if not _cmp_sidecars.has(key) and _cmp_sidecars.size() >= CMP_SIDECAR_MAX_FILES:
		_goods_fail("complete warehouse evidence artifact count exceeds fixed six-file cap")
		return {}
	var safe_payload: Variant = _json_safe(payload)
	var body: Dictionary = {"schema": "v076.warehouse_complete_evidence_sidecar.v1", "key": key,
		"row_count": row_count, "sequence_sha256": JSON.stringify(safe_payload).sha256_text().to_upper(),
		"complete_original_order": true, "payload": safe_payload}
	var encoded: String = JSON.stringify(body) + "\n"
	var bytes: PackedByteArray = encoded.to_utf8_buffer()
	var total: int = bytes.size()
	for existing: String in _cmp_sidecars:
		if existing != key:
			total += int((_cmp_sidecars[existing] as Dictionary).get("bytes", 0))
	if bytes.size() > CMP_SIDECAR_MAX_BYTES or total > CMP_SIDECAR_TOTAL_BYTES:
		_goods_fail("complete warehouse evidence artifact exceeds fixed 192KiB/file or 1MiB/six-file total cap: " + key)
		return {}
	var path: String = _capture_root.path_join("warehouse-complete-" + key + ".json")
	var output: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if output == null:
		_goods_fail("complete warehouse evidence artifact cannot be opened: " + key)
		return {}
	output.store_buffer(bytes)
	output.close()
	var input: FileAccess = FileAccess.open(path, FileAccess.READ)
	if input == null:
		_goods_fail("complete warehouse evidence artifact cannot be read back: " + key)
		return {}
	var actual: PackedByteArray = input.get_buffer(input.get_length())
	input.close()
	var decoded: Variant = JSON.parse_string(actual.get_string_from_utf8())
	var sha: String = FileAccess.get_sha256(path).to_upper()
	var valid: bool = actual == bytes and sha == encoded.sha256_text().to_upper() \
		and decoded is Dictionary and int((decoded as Dictionary).get("row_count", -1)) == row_count \
		and (decoded as Dictionary).get("sequence_sha256") == body["sequence_sha256"]
	if payload is Array:
		valid = valid and decoded is Dictionary and (decoded as Dictionary).get("payload") is Array \
			and ((decoded as Dictionary).get("payload") as Array).size() == row_count
	if not valid:
		_goods_fail("complete warehouse evidence artifact full UTF8 byte/SHA/count/order readback failed: " + key)
		return {}
	var reference: Dictionary = {"path": path, "sha256": sha, "bytes": bytes.size(), "row_count": row_count,
		"sequence_sha256": body["sequence_sha256"], "complete_original_order": true,
		"full_utf8_byte_readback_matches": true, "json_count_matches": true}
	_cmp_sidecars[key] = reference
	return reference


func _cmp_sidecar_limits() -> Dictionary:
	var total: int = 0
	for key: String in _cmp_sidecars:
		total += int((_cmp_sidecars[key] as Dictionary).get("bytes", 0))
	return {"maximum_files": CMP_SIDECAR_MAX_FILES, "maximum_file_bytes": CMP_SIDECAR_MAX_BYTES,
		"maximum_total_bytes": CMP_SIDECAR_TOTAL_BYTES, "actual_files": _cmp_sidecars.size(),
		"actual_total_bytes": total, "main_strategy_cap_bytes": CMP_REPORT_BUDGET,
		"main_manifest_cap_bytes": MAX_REPORT_BYTES, "artifacts": _cmp_sidecars.duplicate(true)}


func _cmp_scroll_pose(overlay: Control, outer: ScrollContainer, inner: ScrollContainer, numbers: Label) -> Dictionary:
	var overlay_rect: Rect2 = overlay.get_global_rect()
	var overlay_visible: Rect2 = _overlay_effective_rect(overlay)
	var number_rect: Rect2 = numbers.get_global_rect()
	var number_visible: Rect2 = _overlay_effective_rect(numbers)
	var header: Control = overlay.find_child("PracticeHeader", true, false) as Control
	var hint: Label = overlay.find_child("PracticeHint", true, false) as Label
	var current: Dictionary = _overlay_snapshot().get("current", {}) as Dictionary
	var pace: Dictionary = _screen.get("_pacing_state") as Dictionary
	return {"outer_value": outer.get_v_scroll_bar().value, "inner_value": inner.get_v_scroll_bar().value,
		"overlay_slice": {"start": maxf(0.0, overlay_visible.position.y - overlay_rect.position.y),
			"end": minf(overlay_rect.size.y, overlay_visible.end.y - overlay_rect.position.y)},
		"numbers_slice": {"start": maxf(0.0, number_visible.position.y - number_rect.position.y),
			"end": minf(number_rect.size.y, number_visible.end.y - number_rect.position.y)},
		"overlay_full_width_visible": overlay_visible.size.x >= overlay_rect.size.x - 0.5,
		"numbers_full_width_visible": number_visible.size.x >= number_rect.size.x - 0.5,
		"numbers_viewport": {"actual_rect": _cmp_reading_rect(inner.get_global_rect()), "visible_rect": _cmp_reading_rect(_overlay_effective_rect(inner))}, "numbers_content": {"actual_rect": _cmp_reading_rect(number_rect), "visible_rect": _cmp_reading_rect(number_visible)},
		"header_fully_visible": header != null and _overlay_effective_rect(header).encloses(header.get_global_rect()),
		"hint_fully_visible": hint != null and _overlay_effective_rect(hint).encloses(hint.get_global_rect()),
		"numbers_no_ellipsis": numbers.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and numbers.visible_characters < 0 and numbers.max_lines_visible < 0,
		"hint_no_ellipsis": hint != null and hint.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and hint.visible_characters < 0 and hint.max_lines_visible < 0,
		"world_tick": _cmp_tick(), "current_sha256": JSON.stringify(_json_safe(current)).sha256_text().to_upper(),
		"pace_zero": int(pace.get("multiplier", -1)) == 0 and int(pace.get("effective_multiplier", -1)) == 0,
		"numbers_text_sha256": numbers.text.sha256_text().to_upper()}


func _cmp_normal_wheel_to(bar: VScrollBar, target: float, purpose: String, deadline: int,
		overlay: Control, outer: ScrollContainer, inner: ScrollContainer, numbers: Label, poses: Array[Dictionary]) -> bool:
	if Time.get_ticks_msec() >= deadline:
		return _goods_fail("original paused reading deadline expired at normal wheel boundary: " + purpose)
	if absf(bar.value - target) <= 0.5:
		poses.append(_cmp_scroll_pose(overlay, outer, inner, numbers))
		return true
	var previous_delta: float = 0.0
	for attempt in range(CMP_SCROLL_WHEEL_LIMIT):
		if Time.get_ticks_msec() >= deadline:
			return _goods_fail("original paused reading deadline expired before normal wheel: " + purpose)
		var visible: Rect2 = _overlay_effective_rect(bar)
		if not bar.is_visible_in_tree() or not visible.has_area():
			return _goods_fail("actual native warehouse reading scrollbar is not visible: " + purpose)
		var point: Vector2 = visible.get_center()
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = point
		motion.global_position = point
		root.push_input(motion, true)
		await process_frame
		var hovered: Control = root.gui_get_hovered_control()
		if hovered != bar and (hovered == null or not bar.is_ancestor_of(hovered)):
			return _goods_fail("normal warehouse reading wheel hover missed native scrollbar: " + purpose)
		var before: float = bar.value
		var remaining: float = absf(target - before)
		var factor: float = minf(1.0, remaining / previous_delta) if previous_delta > 0.5 else 1.0
		var direction: int = MOUSE_BUTTON_WHEEL_DOWN if target > before else MOUSE_BUTTON_WHEEL_UP
		var observed: Dictionary = {"pressed": 0, "released": 0}
		var on_gui: Callable = func(event: InputEvent) -> void:
			if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == direction:
				var key: String = "pressed" if (event as InputEventMouseButton).pressed else "released"
				observed[key] = int(observed[key]) + 1
		bar.gui_input.connect(on_gui)
		for pressed: bool in [true, false]:
			var event: InputEventMouseButton = InputEventMouseButton.new()
			event.position = point
			event.global_position = point
			event.button_index = direction
			event.pressed = pressed
			event.factor = factor
			root.push_input(event, true)
			await process_frame
		if bar.gui_input.is_connected(on_gui):
			bar.gui_input.disconnect(on_gui)
		var after: float = bar.value
		_input_trace.append({"purpose": purpose, "path": str(bar.get_path()), "position": _json_safe(point),
			"wheel_pressed": observed["pressed"], "wheel_released": observed["released"],
			"normal_wheel_direction": int(direction), "normal_wheel_factor": factor,
			"actual_value_before": before, "actual_value_after": after,
			"wall_msec": Time.get_ticks_msec() - _started_msec, "ok": int(observed["pressed"]) > 0 and after != before})
		poses.append(_cmp_scroll_pose(overlay, outer, inner, numbers))
		if Time.get_ticks_msec() >= deadline:
			return _goods_fail("original paused reading deadline expired after actual wheel: " + purpose)
		if int(observed["pressed"]) == 0 or absf(after - before) <= 0.01:
			return _goods_fail("normal warehouse reading wheel did not reach/change native scrollbar: " + purpose)
		previous_delta = absf(after - before) / maxf(0.001, factor)
		if absf(after - target) <= 0.5:
			return true
	return _goods_fail("normal warehouse reading wheel exceeded fixed twelve gestures per edge: " + purpose)


func _cmp_read_coverage(poses: Array[Dictionary], key: String, height: float) -> Dictionary:
	var intervals: Array[Dictionary] = []
	for pose: Dictionary in poses:
		var item: Dictionary = pose.get(key, {}) as Dictionary
		if float(item.get("end", 0.0)) > float(item.get("start", 0.0)):
			intervals.append(item)
	intervals.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["start"]) < float(b["start"]))
	var covered: float = 0.0
	var gap: bool = false
	for item: Dictionary in intervals:
		if float(item["start"]) > covered + 0.5:
			gap = true
		covered = maxf(covered, float(item["end"]))
	return {"complete": not gap and covered >= height - 0.5,
		"covered_end": covered, "required_height": height, "interval_count": intervals.size(), "gap_detected": gap}


func _cmp_prepare_segmented_reading(stage: String, deadline: int) -> bool:
	var began: int = Time.get_ticks_msec()
	var overlay: Control = _overlay_control()
	var outer: ScrollContainer = _chapter_coordinator.find_child("ChapterGoalScroll", true, false) as ScrollContainer
	var inner: ScrollContainer = overlay.find_child("PracticeNumbersScroll", true, false) as ScrollContainer if overlay != null else null
	var numbers: Label = overlay.find_child("PracticeNumbers", true, false) as Label if overlay != null else null
	if overlay == null or outer == null or inner == null or numbers == null:
		return _goods_fail("actual paused warehouse nested reading controls are absent")
	var outer_bar: VScrollBar = outer.get_v_scroll_bar()
	var inner_bar: VScrollBar = inner.get_v_scroll_bar()
	# Pause changes the rate readout on the ordinary Timer; wait without refresh.
	var timer_deadline: int = deadline
	var published: Dictionary = {}
	while Time.get_ticks_msec() < timer_deadline:
		published = _overlay_snapshot().get("current", {}) as Dictionary
		if published.get("available") == true and int(published.get("world_tick", -1)) == _cmp_tick() \
				and published.get("observed_production_rate_known") == false:
			break
		await process_frame
	if published.get("available") != true or int(published.get("world_tick", -1)) != _cmp_tick() \
			or published.get("observed_production_rate_known") != false:
		return _goods_fail("ordinary paused Timer did not publish stable same-tick text within original shared phase/global deadline")
	var original_outer: float = outer_bar.value
	var original_inner: float = inner_bar.value
	var baseline: Dictionary = _overlay_snapshot().get("current", {}) as Dictionary
	var original_tick: int = _cmp_tick()
	var text: String = numbers.text
	var poses: Array[Dictionary] = []
	poses.append(_cmp_scroll_pose(overlay, outer, inner, numbers))
	if not await _cmp_normal_wheel_to(outer_bar, 0.0, "warehouse_read_outer_top_" + stage, deadline, overlay, outer, inner, numbers, poses):
		return false
	var top: Dictionary = _cmp_scroll_pose(overlay, outer, inner, numbers)
	poses.append(top)
	if not await _cmp_normal_wheel_to(outer_bar, maxf(0.0, outer_bar.max_value - outer_bar.page), "warehouse_read_outer_bottom_" + stage, deadline, overlay, outer, inner, numbers, poses):
		return false
	if not await _cmp_normal_wheel_to(inner_bar, 0.0, "warehouse_read_numbers_top_" + stage, deadline, overlay, outer, inner, numbers, poses):
		return false
	var inner_max: float = maxf(0.0, inner_bar.max_value - inner_bar.page)
	if not await _cmp_normal_wheel_to(inner_bar, inner_max / 2.0, "warehouse_read_numbers_middle_" + stage, deadline, overlay, outer, inner, numbers, poses):
		return false
	if not await _cmp_normal_wheel_to(inner_bar, inner_max, "warehouse_read_numbers_bottom_" + stage, deadline, overlay, outer, inner, numbers, poses):
		return false
	var bottom: Dictionary = _cmp_scroll_pose(overlay, outer, inner, numbers)
	poses.append(bottom)
	if not await _cmp_normal_wheel_to(inner_bar, original_inner, "warehouse_read_numbers_restore_" + stage, deadline, overlay, outer, inner, numbers, poses):
		return false
	if not await _cmp_normal_wheel_to(outer_bar, original_outer, "warehouse_read_outer_restore_" + stage, deadline, overlay, outer, inner, numbers, poses):
		return false
	var overlay_coverage: Dictionary = _cmp_read_coverage(poses, "overlay_slice", overlay.get_global_rect().size.y)
	var number_coverage: Dictionary = _cmp_read_coverage(poses, "numbers_slice", numbers.get_global_rect().size.y)
	var invariant: bool = _cmp_tick() == original_tick and (_overlay_snapshot().get("current", {}) as Dictionary) == baseline
	var width: bool = true
	for pose: Dictionary in poses:
		invariant = invariant and pose.get("world_tick") == original_tick and pose.get("current_sha256") == JSON.stringify(_json_safe(baseline)).sha256_text().to_upper() \
			and pose.get("pace_zero") == true and pose.get("numbers_text_sha256") == text.sha256_text().to_upper()
		width = width and pose.get("overlay_full_width_visible") == true and pose.get("numbers_full_width_visible") == true
	var restored: bool = absf(outer_bar.value - original_outer) <= 0.5 and absf(inner_bar.value - original_inner) <= 0.5
	var verified: bool = top.get("header_fully_visible") == true and top.get("hint_fully_visible") == true \
		and top.get("hint_no_ellipsis") == true and bottom.get("numbers_no_ellipsis") == true \
		and overlay_coverage.get("complete") == true and number_coverage.get("complete") == true \
		and width and invariant and restored and Time.get_ticks_msec() < deadline
	var proof: Dictionary = {"stage": stage, "verified": verified, "world_tick": original_tick,
		"same_paused_quantity_pace_text_invariant": invariant, "all_horizontal_text_visible": width,
		"normal_scroll_restored_original_values": restored, "original_outer": original_outer, "original_inner": original_inner,
		"top_title_and_rules_fully_visible": top.get("header_fully_visible") == true and top.get("hint_fully_visible") == true,
		"overlay_coverage": overlay_coverage, "numbers_coverage": number_coverage,
		"actual_complete_numbers_text": text, "actual_published_current_baseline": baseline, "repeated_current_policy": "each actual pose records SHA of the complete unchanged current dictionary; the shared complete value appears once", "actual_line_count": numbers.get_line_count(),
		"top": top, "bottom": bottom, "poses": poses, "elapsed_msec": Time.get_ticks_msec() - began,
		"direct_scroll_or_visibility_writes": 0, "forced_ui_refreshes": 0, "authority_writes": 0}
	_cmp_scroll_proofs.append(proof)
	var summary: Dictionary = {"verified": verified, "complete_artifact_pending_finish": true, "payload_index": _cmp_scroll_proofs.size() - 1, "stage": stage,
		"world_tick": original_tick, "current_sha256": JSON.stringify(_json_safe(baseline)).sha256_text().to_upper(), "numbers_text_sha256": text.sha256_text().to_upper(), "same_paused_quantity_pace_text_invariant": invariant,
		"normal_scroll_restored_original_values": restored, "overlay_coverage": overlay_coverage,
		"numbers_coverage": number_coverage, "actual_line_count": numbers.get_line_count(),
		"top_title_and_rules_fully_visible": proof["top_title_and_rules_fully_visible"],
		"all_horizontal_text_visible": width, "direct_scroll_or_visibility_writes": 0}
	_cmp_scroll_by_stage[stage] = summary
	return _chapter_expect(verified, "normal native top/middle/bottom warehouse scrolling covers every text line at the unchanged paused tick and restores the original positions")

func _overlay_record(stage: String, actual: Dictionary, require_exact: bool) -> bool:
	if _overlay_observations.size() >= OVERLAY_OBSERVATION_LIMIT:
		return true if not require_exact else _chapter_expect(false, "overlay observer exceeded its fixed sample cap")
	var overlay := _overlay_control()
	var snapshot := _overlay_snapshot()
	var current: Dictionary = snapshot.get("current", {}) as Dictionary
	var scroll: Control = overlay.find_child("PracticeNumbersScroll", true, false) as Control if overlay != null else null
	var numbers: Label = overlay.find_child("PracticeNumbers", true, false) as Label if overlay != null else null
	var abort: Button = _chapter_coordinator.call("abort_button") as Button if is_instance_valid(_chapter_coordinator) else null
	var same_tick: bool = current.get("available") == true and current.get("world_tick") == actual.get("world_tick")
	var totals: Dictionary = actual.get("totals", {}) as Dictionary
	var counts: Dictionary = actual.get("counts", {}) as Dictionary
	var actual_quantities_match: bool = _overlay_matches_actual(current, actual)
	var quantities := {"world_tick": actual.get("world_tick"), "counts": counts,
		"factory_available_quanta": totals.get("factory_available"),
		"warehouse_available_quanta": totals.get("warehouse_available"),
		"warehouse_sold_quanta": totals.get("warehouse_sold"),
		"actual_sale_gdp_milli": actual.get("seller_gdp_milli")}
	if not require_exact:
		# Intermediate samples retain age and actual quantities only. Full GUI
		# strings, baseline and bounds are bounded to the three paused checkpoints.
		_overlay_observations.append({"stage": stage, "critical_paused_checkpoint": false,
			"actual_own_physical_quantities": quantities,
			"overlay_available": current.get("available", false), "overlay_world_tick": current.get("world_tick"),
			"same_effective_tick": same_tick, "actual_quantities_match": actual_quantities_match})
		return true
	var overlay_bounds := _overlay_rect(overlay)
	var scroll_bounds := _overlay_rect(scroll)
	var goal := _overlay_goal_panel(overlay)
	var goal_content := _overlay_goal_content(goal)
	var overlay_visible := _overlay_effective_rect(overlay)
	var scroll_visible := _overlay_effective_rect(scroll)
	var vertical_bar: VScrollBar = (scroll as ScrollContainer).get_v_scroll_bar() if scroll is ScrollContainer else null
	var text_requires_scroll: bool = numbers != null and scroll != null \
		and numbers.get_global_rect().size.y > scroll_visible.size.y
	var overflow_accessible: bool = not text_requires_scroll or (vertical_bar != null \
		and vertical_bar.is_visible_in_tree() and vertical_bar.max_value > vertical_bar.page)
	var font_size: int = numbers.get_theme_font_size("font_size") if numbers != null else 0
	var controls_separated := overlay != null and abort != null \
		and not overlay.get_global_rect().intersects(abort.get_global_rect())
	var simultaneous_readable: bool = overlay != null and numbers != null and scroll != null \
		and overlay.is_visible_in_tree() and scroll.is_visible_in_tree() \
		and Rect2(Vector2.ZERO, Vector2(root.size)).encloses(overlay.get_global_rect()) \
		and overlay_visible.encloses(overlay.get_global_rect()) \
		and goal != null and goal_content.encloses(overlay.get_global_rect()) \
		and scroll_visible.size.x >= 220.0 and scroll_visible.size.y >= 48.0 \
		and font_size >= 12 and controls_separated and overflow_accessible
	# A150px outer page cannot contain163px simultaneously. Keep that fact and
	# require actual complete restored scrolling; all other original gates remain.
	var scroll_reading: Dictionary = _cmp_scroll_by_stage.get(stage, {}) as Dictionary
	var segmented_readable: bool = scroll_reading.get("verified") == true \
		and scroll_reading.get("world_tick") == actual.get("world_tick") \
		and scroll_reading.get("current_sha256") == JSON.stringify(_json_safe(current)).sha256_text().to_upper() \
		and numbers != null and scroll_reading.get("numbers_text_sha256") == numbers.text.sha256_text().to_upper() \
		and overlay != null and numbers != null and scroll != null \
		and overlay.is_visible_in_tree() and scroll.is_visible_in_tree() \
		and goal != null and goal_content.encloses(overlay_visible) \
		and Rect2(Vector2.ZERO, Vector2(root.size)).encloses(overlay_visible) \
		and overlay_visible.size.x >= overlay.get_global_rect().size.x - 0.5 \
		and scroll_visible.size.x >= 220.0 and scroll_visible.size.y >= 48.0 \
		and font_size >= 12 and controls_separated and overflow_accessible
	var readable: bool = simultaneous_readable or segmented_readable
	_overlay_observations.append({"stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec,
		"critical_paused_checkpoint": require_exact, "snapshot": snapshot,
		"actual_own_physical_quantities": quantities, "same_effective_tick": same_tick,
		"actual_quantities_match": actual_quantities_match,
		"overlay_bounds": overlay_bounds, "numbers_scroll_bounds": scroll_bounds,
		"goal_panel_bounds": _overlay_rect(goal),
		"goal_content_rect": {"x": goal_content.position.x, "y": goal_content.position.y,
			"width": goal_content.size.x, "height": goal_content.size.y},
		"overlay_fits_actual_goal_content": goal != null and overlay != null \
			and goal_content.encloses(overlay.get_global_rect()),
		"numbers_text_requires_vertical_scroll": text_requires_scroll,
		"numbers_overflow_has_visible_scrollbar": overflow_accessible,
		"all_number_lines_currently_visible": numbers != null \
			and _overlay_effective_rect(numbers).encloses(numbers.get_global_rect()),
		"vertical_scroll": {"present": vertical_bar != null,
			"value": vertical_bar.value if vertical_bar != null else 0.0,
			"page": vertical_bar.page if vertical_bar != null else 0.0,
			"maximum": vertical_bar.max_value if vertical_bar != null else 0.0},
		"numbers_content_bounds": _overlay_rect(numbers), "abort_bounds": _overlay_rect(abort),
		"numbers_font_size": font_size, "abort_not_overlapped": controls_separated,
		"bounded_readable_surface": readable, "simultaneous_full_overlay_unclipped": simultaneous_readable, "normal_segmented_reading": scroll_reading,
		"authority_writes": 0, "gameplay_commands": 0, "forced_ui_refreshes": 0})
	var ok: bool = _chapter_expect(snapshot.get("schema") == "v076.warehouse_practice_readonly.v1" \
		and snapshot.get("candidate") == true and snapshot.get("available") == true,
		"actual Main exposes the selected candidate overlay and its available read-only snapshot")
	ok = _chapter_expect(snapshot.get("authority_or_save_writes") == false \
		and snapshot.get("gameplay_intents") == 0 and current.get("global_or_rival_demand_observed") == false,
		"overlay reports no gameplay/save writes and only this player's nominal demand") and ok
	ok = _chapter_expect(actual_quantities_match,
		"paused overlay stock, sold quantity, GDP and own nominal rates match actual same-tick Native commodity state") and ok
	ok = _chapter_expect(readable and not str(snapshot.get("actual_gui_numbers", "")).is_empty(),
		"actual requested-size overlay is completely readable by normal restored segmented scrolling, preserves font/width/height and leaves EndPractice unobstructed") and ok
	_overlay_checkpoints[stage] = {"verified": ok, "world_tick": actual.get("world_tick"),
		"warehouse_stock_units": current.get("warehouse_stock_units"),
		"warehouse_sold_units": current.get("warehouse_sold_units"),
		"held_product_cards": current.get("held_product_cards"), "locked_product_cards": current.get("locked_product_cards"),
		"sale_gdp_units": current.get("sale_gdp_units")}
	return ok
