extends "res://tests/v076_batch_tail_cursor_component_v4.gd"
# New current-source contract; historical V4 frozen source assertions stay untouched.
# RuntimeComposition original legal Starter flow, NOT GUI / natural / FPS acceptance.
const CURRENT_BINDINGS := {
  "res://scripts/presentation/map_presentation_snapshot.gd": "68C335A894BB5719C305F10007AF3E8C70A7998AF7F9ADACF92EE872C602B221",
  "res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd": "E0034BAEA043D9458B2EE876977510D470D1ACA5819422E88F5803BE6B89FF96",
  "res://scripts/presentation/v076_facility_damage_plan.gd": "26CD08FAD019F723830E0AD3B304F52920BE9F26ED6A2E3309EC82BAABA8E816",
  "res://scripts/presentation/v076_facility_damage_plan_worker_job.gd": "F421C94D2B0D5A29AF3EEAEFCD1D5AB32A9C231AFBA9C1AE1D74B338F2565881",
  "res://scripts/presentation/v076_frozen_native_read_context.gd": "06230B18B4328368229ADB8E1542A9C13F4A01B84A4A7E67E4F858E8F58201A5",
  "res://scripts/presentation/v076_native_actor_acquisition_checkpoint.gd": "9B60F768383E168E56956D6328711B7C56A82F621001B9F3369FCD73F182C975",
  "res://scripts/semantic/semantic_wire_v1.gd": "64B9D6805EFCCDB3BECEEC7D5BCAC34122BCA8D3F44C6682AE902BBE67F10DCA",
  "res://scripts/v073_runtime/v073_sample_runtime_owner.gd": "73FB4E32CE74663CF89B44731D5EE2E10295FB5C9476D22FF931283E0CBCE7AB",
  "res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd": "B0AFB6891956C818F3BDDD1491195E5C5CCEB16F722DBC6528B4B7364AA1BFBD",
  "res://scripts/v074/facility/v074_card_definition_registry.gd": "D67E6E6C5C6A8F962075EA83FFD6A1AB0DEE7F9C644C0D845D9927152F68FB7E",
  "res://scripts/v074/facility/v074_facility_runtime_core.gd": "30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F",
  "res://scripts/v074/facility/v074_facility_slot_registry.gd": "7770FAAD923302F4A141A84446A7890614025684D65169E8D09F41FC3A9B78B8",
  "res://scripts/v074/facility/v074_facility_type_registry.gd": "4801EB041311ECF8B5D7616E58CCA49E7B1D98B14380D2F49FF1F966871250FF",
  "res://scripts/v074/map/map_genesis_receipt_v1.gd": "2CFA5207186A150652C3068A17C6035B04EB8DEBF4A334FD2A729F1A964A4D8E",
  "res://scripts/v074/map/map_genesis_request_v1.gd": "D360D2620B132174C367EAA09D5633BFFC6FA3C6E11E35B38BDDF5383F69EB30",
  "res://scripts/v074/map/v074_geodesic_microgrid.gd": "8B01795036A94320CA9D485E8F42B11994BEFA3B10A7EDCEC49179748959C7C4",
  "res://scripts/v074/map/v074_map_genesis_core.gd": "86DC2A68C6DE051229B9B58945B11C4D84F7A054EBC91B9A4813679160117D28",
  "res://scripts/v074/map/v074_map_genesis_rng.gd": "F9E1EB368FB74033DF8966AB09D7463797C73B7E0CCF3FB2E5B3BCA40A1909A5",
  "res://scripts/v074/player/v074_map_target_binding_v1.gd": "65A151F5F88322E07718EB1EC17656ABAC5E218F2BC7C21A81A9A134BDF7F4DC",
  "res://scripts/v074/player/v074_player_map_projection_adapter.gd": "E382C9A54CC2CB91074CA31949D6E941D46F77386B00E86DF2EEDDA262F91391",
  "res://scripts/v074/player/v074_region_popup_dto_v1.gd": "0DA7050C20961D5EDC92617F6343E15467183C59DADDB95DEE12444808E37621",
  "res://scripts/v074/track/v074_shared_sushi_track_core.gd": "9F96D2D6CCDEE44508709F5117E1988220F31EE5281AB6A5414F6591BE046CFB",
  "res://scripts/v074/warehouse/v074_warehouse_card_catalog.gd": "E1D39C7793AA2C61CD3E8DD3FE984159458C831D75AEAB38A2A001FA5B5E509C",
  "res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd": "8270BDA05E0D518959E14D824910FD9A2665732EF13CCFF61CC829BB4601D285",
  "res://scripts/v074_runtime/v074_runtime_owner.gd": "ECB4F43409B024F0C7E094696CCB0131A31C70EDE72CA22FDD6A7B6C222593C5",
  "res://scripts/v075/cards/v075_card_definition_registry.gd": "0A06F99A7ED010595865ED7D1C339FE15516586891E60C2C912729A745D92932",
  "res://scripts/v075/combat/facility_combat_damage_intent_v1.gd": "FA8778EF542C8422E01C37C576505652862A01E170A7D031A98CD35F4570F83B",
  "res://scripts/v075/combat/v075_combat_capability_catalog.gd": "72A77C7D3933EAD8ADE671C2EC35B8CF6985F21BA303FA1FA5FE509F8D495302",
  "res://scripts/v075/combat/v075_combat_catalog.gd": "794A96F01864BAD5BFD78BBE396D585326916CD7A01CA4A2BAEACD7B17C97B19",
  "res://scripts/v075/combat/v075_combat_checkpoint_v1.gd": "3572D6C8EABCCBF38AD67338DC32DF40A7BB54D94F126639FA1A9B9C9D3A4644",
  "res://scripts/v075/combat/v075_combat_damage_core.gd": "347F9112214045C4A4F4E39B157F135EE665009F39A420DDEAC79E536D982135",
  "res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd": "053299B83B352CB12DF92DCB197E55247F80DB769540D6D06AF73D0E3E69878A",
  "res://scripts/v075/military/v075_military_mission_core.gd": "E18A873DBCC6A9924297FED36ABDB57EE4CD8E45760F987AF48E5BEFDBF9E72B",
  "res://scripts/v075/monster/v075_character_monster_capacity_port.gd": "7CF69774CDF0A17D4EC279FEF4FD52D9C0C2B5E3957FB246DFD72C9DBC6B75D1",
  "res://scripts/v075/monster/v075_monster_autonomy_core.gd": "28D2DEB54EF36EA3EFCBB8593FA5AF1DC140955C8176C23A39169E4A886EDCE7",
  "res://scripts/v075/monster/v075_monster_private_skill_core.gd": "400A40EC157C0CEAAA51BA5D7B13F18FBEFAF99EA95557B608FE4669D418DF58",
  "res://scripts/v075/monster/v075_monster_source_core.gd": "D3F9F9D47AA9DEF1436F44AA88CE1BC644DE0583E2F9DA230B16D454C1038850",
  "res://scripts/v075/monster/v075_monster_trample_core.gd": "ACAB08648EA17DE6CD15C7D7A54946288EEE0759E5079F165D9FD36337E35E68",
  "res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd": "9526D0726B598BBD25998C52BBFF4A8B22B806D35087CDCC4F40961EC73D0945",
  "res://scripts/v075/runtime/v075_combat_runtime_owner.gd": "B150DD4F3BBADC2395B114E78B52C24D2BAE2147A8F14CB74B8D11E2DC5B56A0",
  "res://scripts/v075/runtime/v075_public_action_batch_core.gd": "BB75F1EEC3D5F5F0AF6F22E916F6EE92D0EBB2489CC7085163A2428730A5E994",
  "res://scripts/v076/chapter/v076_chapter_commodity_supply_profile.gd": "CAFE4581931147DEE96A4EA77FF454891A37A0E9EBE7DFFB6CFAE451859FD62B",
  "res://scripts/v076/chapter/v076_chapter_objective_adapter.gd": "D1C4B8E87CEA5137E0AEA1DF0307CC700102B90C160340E0166BB03A0370B058",
  "res://scripts/v076/chapter/v076_military_chapter_objective.gd": "222C6675E3F72B7E887081AFA86CA3DB5FAC4BDAA310AAFD398C9E319E3F7C68",
  "res://scripts/v076/chapter/v076_military_chapter_witness.gd": "185B0912B82A71F49A6BA5D1883DAB0F870A8FA8747F15FF8B297A81ECA107A6",
  "res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd": "C9236C66578DD1B8DC821D1ACBDA8CAD81E29C22DB11480AA807E63B1B2CFFFB",
  "res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd": "9DD8782661F449553D6EBD7BF556767C0F95CFC6649B8504574967DA6CC33804",
  "res://scripts/v076/direct_action/v076_private_direct_action_reducer_v1.gd": "175500A29A11553656C0D3CE79DA398FC5C030ACF565DF445603C9A59873F84C",
  "res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd": "500479247800239E79662309736A198456212C547E01F6778FC12D4DCF263668",
  "res://scripts/v076/map/v076_partition_authority_codec_v1.gd": "9D545CFB135C1F6389A89A38D698D3992EC1323E6A56611CCB1CA89839A423EA",
  "res://scripts/v076/map/v076_partition_validator_v1.gd": "0CE12EBA89C90BF9D947CBC7516D5DC09957DD8C45F1AEFCB37DB7EAADBD18FE",
  "res://scripts/v076/map/v076_shared_half_edge_partition_v1.gd": "E744EBE674DEC3DE873C1E4907333A9DFAB579CFFB4CBB24BB3689AA0FE531A8",
  "res://scripts/v076/map/v076_spherical_microgrid_index_v1.gd": "91F1152E6CE36EB96E9C9CF57B8A029287A8FB5677BBC7956496151C2D680A8F",
  "res://scripts/v076/military/v076_military_card_crosswalk_v1.gd": "C38D217550F10A343E7900B60B14378358C541E56E6E417331CA3664EED2219B",
  "res://scripts/v076/military/v076_military_physical_eta_owner_v1.gd": "8BB334009387CD30942D500DEDB41191E65EDAE8FF2E8AAB825E406E926751DA",
  "res://scripts/v076/military/v076_military_unit_profile_catalog_v1.gd": "D84FFD882E341BEC700633F063C74D697B776A6012B87BA7AD3B344AF5B68BF4",
  "res://scripts/v076/monster/v076_integer_geodesic_metric_v1.gd": "72E3A0833AE274F23065B2992DF65CE5662280D68E6F5E40F0257EEDAC89DA79",
  "res://scripts/v076/monster/v076_monster_l1_authority_codec_v1.gd": "D35C545D56F9F197941C3A018E25D2EF82871F7029406942DB627B1424ECFADE",
  "res://scripts/v076/monster/v076_monster_l1_reducer_v1.gd": "259FA0AC5465DD782FA1E7CBB578A2CA65B1CF5798D2A9AD4832FFC61FF5418D",
  "res://scripts/v076/simulation/v076_authority_command_v1.gd": "704B69E2550CCF36011B0DBEE867EF7F22277D221B5680172C613496BFA108B2",
  "res://scripts/v076/simulation/v076_authority_state_codec.gd": "408F415D96E79F718EF40059C84E7BCF759B1FDAFA6F8EA43AD7A3EA8B6E0D2E",
  "res://scripts/v076/simulation/v076_deterministic_kernel.gd": "4EDF2B638198DCFB642E85F33CE0E5358BCD9A2A30B05DDBC77CACFF4A92E639",
  "res://scripts/v076/simulation/v076_authority_success_validator.gd": "72C27279DCCA4CFCD0CD86695AF02CAEA5D5A54E0AFA7064F89ED31558541A72",
  "res://scripts/v076/simulation/v076_domain_rng.gd": "D5E2786CED74B29B0AA0EE1FFA0698F3456D818E8549F1B40330D65D884C719E",
  "res://scripts/v07_adapters/v07_canonical_ai_observation_adapter.gd": "197090EFC1468AA21BDE38F997FAD603C90AF3DEC119808812A6106DB6CD8B28",
  "res://scripts/v07_adapters/v07_canonical_data_codec.gd": "F193745779D7FEDCCBB18BB880545EFF48985C7CCA8A360D686CD51CE58CBDD9",
  "res://scripts/v07_adapters/v07_canonical_player_projection_adapter.gd": "84C83FC5A800A6A477095BAA471363C67D691C951762173C62493CB12D790393",
  "res://scripts/v07_semantic/v072_card_definition_registry.gd": "66BFD6D5D019A88CDACE6AA763F3B3A68955A797F0450235BE663C02D0EE6452",
  "res://scripts/v07_semantic/v073_fixed_order_facility_contention_core.gd": "B579F402765F1BACAC8E756D744D5F884C47F836011501E9BB42ED726F588309",
  "res://scripts/v07_semantic/v07_asset_batch_core.gd": "E3F3C34D025E9111A398EF74CDF45C825781CD5E542557B4FB0155ED04B06EAD",
  "res://scripts/v07_semantic/v07_dbg_deck_core.gd": "A7ACEDDC2D95CDAD18B920E2D372849A528304468D78C16FE4421D0328C0DF62",
  "res://scripts/v07_semantic/v07_solar_victory_core.gd": "AF8EFE725F702EA4FC25BC25624FD10ACB7FD060AAAA14CC3E06E9539CDE4B52",
  "res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd": "BCD344BBC47235E461838F57C66B14CC8258DF7F7FC3E8621A799E201E94FE86",
  "res://scripts/v07_semantic/v07_unified_card_track_core.gd": "1537FFD8EF9514FF28A50D32CE80976A5A73A55EF370289041DB7DCAC0A75D7D",
  "res://scripts/v075_runtime/v075_runtime_owner.gd": "AE0E335EDDA81E956F0FC5BBEEF3513A7ED12882C5F1026A18960FDD6FF0461E",
  "res://scripts/v075_runtime/v075_application_flow.gd": "1DC5AB79A4B6D923C03C0D7F6101CA406D8F3086F6AAB4CE23C4CA78C790F8E1",
  "res://scenes/runtime/V075RuntimeComposition.tscn": "D64CE37DAA3634A97CE6FB3CFB5D4B40182839832D62922C7999441762F9F0B9",
  "res://tests/v076_batch_tail_cursor_component_v4.gd": "55C7F5CCDE2D293DEA56DCABE84F4251EE3DA714BF701C36403AEAA8A4F17C78",
  "res://tests/v076_pending_actual_main_fifo_paired.gd": "68993D91E3155C97461F513A550FCB9373A41B1208BCC6DDEB4D01EED5D3686E",
  "res://scripts/presentation/v076_batch_combat_maintenance_pending.gd": "6291CDF3473331E38192E666718FBD08FEDE46C13308E5742069D6233C795DB0"
}

func run() -> void:
	for path: String in CURRENT_BINDINGS:
		check(FileAccess.get_file_as_string(path).sha256_text().to_upper() == CURRENT_BINDINGS[path], "current exact source bound " + path)
	if not failures.is_empty():
		print("V076_MAINTENANCE_BINDING_CURRENT_PAIR|status=FAIL|source_binding_invalid")
		quit(1)
		return
	await _current_qualification_negatives()
	var flags: Array[String] = [_test_flag, "SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING", "SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER"]
	var saved: Dictionary = {}
	for flag: String in flags:
		saved[flag] = OS.get_environment(flag)
		OS.set_environment(flag, "")
	# Isolate this original OFF/ON contract. Natural production comparison must
	# separately preserve all nineteen defaults; no FPS result comes from this test.
	var cases: Array[Dictionary] = []
	var diff: Array[String] = []
	for commodity_case: bool in [false, true]:
		_test_commodity_case = commodity_case
		_test_probe_tail_guard = false
		_test_inject_tail_guard_failure = false
		var off: Dictionary = await _test_one(false)
		var on: Dictionary = await _test_one(true)
		var public_comparison: Dictionary = {}
		if not off.is_empty() and not on.is_empty():
			for field: String in ["authority", "official_receipts", "raw_receipts"]:
				var compared: Variant = _test_authority_in_proven_session(on, str((off["authority"] as Dictionary).get("_v076_commodity_session", ""))) if field == "authority" else on[field]
				_test_diff(off[field], compared, ("commodity" if commodity_case else "standard") + "." + field, diff)
				check(var_to_bytes(off[field]) == var_to_bytes(compared), "whole typed OFF/ON " + field + " equality with original independently proved native session mapping only")
			public_comparison = _test_compare_verified_public_views(off, on, diff)
		check(diff.is_empty(), "no unexplained rule/state/receipt/view differences")
		cases.append({"commodity_case": commodity_case, "off": off, "on": on, "public_view_comparison": public_comparison})
	for flag: String in flags:
		OS.set_environment(flag, str(saved[flag]))
	var output: String = OS.get_environment("V076_BATCH_MAINTENANCE_COMPONENT_OUTPUT_DIR")
	if not output.is_empty():
		DirAccess.make_dir_recursive_absolute(output)
		var file: FileAccess = FileAccess.open(output.path_join("current-maintenance-binding-pair.json"), FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify({"cases": cases, "diff": diff, "failures": failures, "checks": checks, "current_bindings": CURRENT_BINDINGS, "visual_acceptance": false, "natural_gameplay": false}))
			file.close()
	print("V076_MAINTENANCE_BINDING_CURRENT_PAIR|status=%s|checks=%d|failures=%s|diff=%s|natural_gameplay=false|visual_acceptance=false" % ["PASS" if failures.is_empty() else "FAIL", checks, JSON.stringify(failures), JSON.stringify(diff)])
	quit(0 if failures.is_empty() else 1)

func _current_qualification_negatives() -> void:
	var flow: Node = _test_composition.instantiate()
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(flow)
	await process_frame
	var started: Dictionary = intent(flow, "new_game.start", {"player_count": 8, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	check(bool(started.get("accepted", false)), "official native genesis for source-guard negatives")
	var owner: Node = flow.get_node("V075RuntimeOwner")
	var kernel: Node = flow.get_node("V076DeterministicKernel")
	var helper: Callable = owner.get("_v076_batch_maintenance") as Callable
	check(helper.is_valid(), "original native maintenance callable present")
	if helper.is_valid() and bool(started.get("accepted", false)):
		var before: PackedByteArray = var_to_bytes(kernel.call("capture_snapshot"))
		check(bool((helper.call("qualified") as Dictionary).get("accepted", false)), "native exact updated adapter binding actually qualifies")
		var production: Node = flow.get("_v076_production_adapter") as Node
		var production_script: GDScript = production.get_script() as GDScript
		var original_source: String = production_script.source_code
		production_script.source_code = original_source + "\n# TEST_ONLY_SOURCE_BYTE_DRIFT\n"
		check(not bool((helper.call("qualified") as Dictionary).get("accepted", true)), "changed exact source bytes still reject qualification")
		production_script.source_code = original_source
		check(bool((helper.call("qualified") as Dictionary).get("accepted", false)), "restored exact original source requalifies without certificate")
		var original_bound: Variant = owner.get("_v076_monster_production_adapter")
		owner.set("_v076_monster_production_adapter", null)
		check(not bool((helper.call("qualified") as Dictionary).get("accepted", true)), "wrong bound production object still rejects qualification")
		owner.set("_v076_monster_production_adapter", original_bound)
		check(bool((helper.call("qualified") as Dictionary).get("accepted", false)), "exact native object binding restores qualification")
		check(var_to_bytes(kernel.call("capture_snapshot")) == before, "qualification/negative probes never mutate complete authority")
	flow.queue_free()
	for cleanup: int in range(3):
		await process_frame
