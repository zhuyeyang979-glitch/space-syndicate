extends "res://tests/v076_monster_atomic_plan_actual_main_paired_v1.gd"
# E-only unrun candidate. Original458 legal admission replay; not natural GUI or FPS.
const PRIVATE_FLAG := "SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_SKILL_FACILITY_PENDING"
const PRIVATE_SOURCE_BINDINGS := {"res://scripts/presentation/map_presentation_snapshot.gd":"68C335A894BB5719C305F10007AF3E8C70A7998AF7F9ADACF92EE872C602B221","res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd":"6F64A199927250B4B54E0240E525077AD19ED9BF10203411A0807102F3B5B0A4","res://scripts/presentation/v076_facility_damage_plan.gd":"26CD08FAD019F723830E0AD3B304F52920BE9F26ED6A2E3309EC82BAABA8E816","res://scripts/presentation/v076_facility_damage_plan_worker_job.gd":"F421C94D2B0D5A29AF3EEAEFCD1D5AB32A9C231AFBA9C1AE1D74B338F2565881","res://scripts/presentation/v076_frozen_native_read_context.gd":"06230B18B4328368229ADB8E1542A9C13F4A01B84A4A7E67E4F858E8F58201A5","res://scripts/semantic/semantic_wire_v1.gd":"64B9D6805EFCCDB3BECEEC7D5BCAC34122BCA8D3F44C6682AE902BBE67F10DCA","res://scripts/v073_runtime/v073_sample_runtime_owner.gd":"73FB4E32CE74663CF89B44731D5EE2E10295FB5C9476D22FF931283E0CBCE7AB","res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd":"B0AFB6891956C818F3BDDD1491195E5C5CCEB16F722DBC6528B4B7364AA1BFBD","res://scripts/v074/facility/v074_card_definition_registry.gd":"D67E6E6C5C6A8F962075EA83FFD6A1AB0DEE7F9C644C0D845D9927152F68FB7E","res://scripts/v074/facility/v074_facility_runtime_core.gd":"30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F","res://scripts/v074/facility/v074_facility_slot_registry.gd":"7770FAAD923302F4A141A84446A7890614025684D65169E8D09F41FC3A9B78B8","res://scripts/v074/facility/v074_facility_type_registry.gd":"4801EB041311ECF8B5D7616E58CCA49E7B1D98B14380D2F49FF1F966871250FF","res://scripts/v074/map/map_genesis_receipt_v1.gd":"2CFA5207186A150652C3068A17C6035B04EB8DEBF4A334FD2A729F1A964A4D8E","res://scripts/v074/map/map_genesis_request_v1.gd":"D360D2620B132174C367EAA09D5633BFFC6FA3C6E11E35B38BDDF5383F69EB30","res://scripts/v074/map/v074_geodesic_microgrid.gd":"8B01795036A94320CA9D485E8F42B11994BEFA3B10A7EDCEC49179748959C7C4","res://scripts/v074/map/v074_map_genesis_core.gd":"86DC2A68C6DE051229B9B58945B11C4D84F7A054EBC91B9A4813679160117D28","res://scripts/v074/map/v074_map_genesis_rng.gd":"F9E1EB368FB74033DF8966AB09D7463797C73B7E0CCF3FB2E5B3BCA40A1909A5","res://scripts/v074/player/v074_map_target_binding_v1.gd":"65A151F5F88322E07718EB1EC17656ABAC5E218F2BC7C21A81A9A134BDF7F4DC","res://scripts/v074/player/v074_player_map_projection_adapter.gd":"E382C9A54CC2CB91074CA31949D6E941D46F77386B00E86DF2EEDDA262F91391","res://scripts/v074/player/v074_region_popup_dto_v1.gd":"0DA7050C20961D5EDC92617F6343E15467183C59DADDB95DEE12444808E37621","res://scripts/v074/track/v074_shared_sushi_track_core.gd":"9F96D2D6CCDEE44508709F5117E1988220F31EE5281AB6A5414F6591BE046CFB","res://scripts/v074/warehouse/v074_warehouse_card_catalog.gd":"E1D39C7793AA2C61CD3E8DD3FE984159458C831D75AEAB38A2A001FA5B5E509C","res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd":"8270BDA05E0D518959E14D824910FD9A2665732EF13CCFF61CC829BB4601D285","res://scripts/v074_runtime/v074_runtime_owner.gd":"ECB4F43409B024F0C7E094696CCB0131A31C70EDE72CA22FDD6A7B6C222593C5","res://scripts/v075/cards/v075_card_definition_registry.gd":"0A06F99A7ED010595865ED7D1C339FE15516586891E60C2C912729A745D92932","res://scripts/v075/combat/facility_combat_damage_intent_v1.gd":"FA8778EF542C8422E01C37C576505652862A01E170A7D031A98CD35F4570F83B","res://scripts/v075/combat/v075_combat_capability_catalog.gd":"72A77C7D3933EAD8ADE671C2EC35B8CF6985F21BA303FA1FA5FE509F8D495302","res://scripts/v075/combat/v075_combat_catalog.gd":"794A96F01864BAD5BFD78BBE396D585326916CD7A01CA4A2BAEACD7B17C97B19","res://scripts/v075/combat/v075_combat_checkpoint_v1.gd":"3572D6C8EABCCBF38AD67338DC32DF40A7BB54D94F126639FA1A9B9C9D3A4644","res://scripts/v075/combat/v075_combat_damage_core.gd":"347F9112214045C4A4F4E39B157F135EE665009F39A420DDEAC79E536D982135","res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd":"053299B83B352CB12DF92DCB197E55247F80DB769540D6D06AF73D0E3E69878A","res://scripts/v075/military/v075_military_mission_core.gd":"E18A873DBCC6A9924297FED36ABDB57EE4CD8E45760F987AF48E5BEFDBF9E72B","res://scripts/v075/monster/v075_character_monster_capacity_port.gd":"7CF69774CDF0A17D4EC279FEF4FD52D9C0C2B5E3957FB246DFD72C9DBC6B75D1","res://scripts/v075/monster/v075_monster_autonomy_core.gd":"28D2DEB54EF36EA3EFCBB8593FA5AF1DC140955C8176C23A39169E4A886EDCE7","res://scripts/v075/monster/v075_monster_private_skill_core.gd":"400A40EC157C0CEAAA51BA5D7B13F18FBEFAF99EA95557B608FE4669D418DF58","res://scripts/v075/monster/v075_monster_source_core.gd":"5465DBD0EA424CDFB58670468783F0C0DB224FA2FB80A2D63325E2C0871C38A5","res://scripts/v075/monster/v075_monster_trample_core.gd":"ACAB08648EA17DE6CD15C7D7A54946288EEE0759E5079F165D9FD36337E35E68","res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd":"9526D0726B598BBD25998C52BBFF4A8B22B806D35087CDCC4F40961EC73D0945","res://scripts/v075/runtime/v075_combat_runtime_owner.gd":"8C7645E5DD98943C091CABB497A9C49B5F01B86BB3EE04526763DFA9394C78B1","res://scripts/v075/runtime/v075_public_action_batch_core.gd":"BB75F1EEC3D5F5F0AF6F22E916F6EE92D0EBB2489CC7085163A2428730A5E994","res://scripts/v076/chapter/v076_chapter_commodity_supply_profile.gd":"CAFE4581931147DEE96A4EA77FF454891A37A0E9EBE7DFFB6CFAE451859FD62B","res://scripts/v076/chapter/v076_chapter_objective_adapter.gd":"D1C4B8E87CEA5137E0AEA1DF0307CC700102B90C160340E0166BB03A0370B058","res://scripts/v076/chapter/v076_military_chapter_objective.gd":"222C6675E3F72B7E887081AFA86CA3DB5FAC4BDAA310AAFD398C9E319E3F7C68","res://scripts/v076/chapter/v076_military_chapter_witness.gd":"185B0912B82A71F49A6BA5D1883DAB0F870A8FA8747F15FF8B297A81ECA107A6","res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd":"C9236C66578DD1B8DC821D1ACBDA8CAD81E29C22DB11480AA807E63B1B2CFFFB","res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd":"9DD8782661F449553D6EBD7BF556767C0F95CFC6649B8504574967DA6CC33804","res://scripts/v076/direct_action/v076_private_direct_action_reducer_v1.gd":"175500A29A11553656C0D3CE79DA398FC5C030ACF565DF445603C9A59873F84C","res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd":"04F11E84E7DDA9AFB72B4164CA22BE91C31D78EC5DECBE9C9D5EE017D2F9A799","res://scripts/v076/map/v076_partition_authority_codec_v1.gd":"9D545CFB135C1F6389A89A38D698D3992EC1323E6A56611CCB1CA89839A423EA","res://scripts/v076/map/v076_partition_validator_v1.gd":"0CE12EBA89C90BF9D947CBC7516D5DC09957DD8C45F1AEFCB37DB7EAADBD18FE","res://scripts/v076/map/v076_shared_half_edge_partition_v1.gd":"E744EBE674DEC3DE873C1E4907333A9DFAB579CFFB4CBB24BB3689AA0FE531A8","res://scripts/v076/map/v076_spherical_microgrid_index_v1.gd":"91F1152E6CE36EB96E9C9CF57B8A029287A8FB5677BBC7956496151C2D680A8F","res://scripts/v076/military/v076_military_card_crosswalk_v1.gd":"C38D217550F10A343E7900B60B14378358C541E56E6E417331CA3664EED2219B","res://scripts/v076/military/v076_military_physical_eta_owner_v1.gd":"8BB334009387CD30942D500DEDB41191E65EDAE8FF2E8AAB825E406E926751DA","res://scripts/v076/military/v076_military_unit_profile_catalog_v1.gd":"D84FFD882E341BEC700633F063C74D697B776A6012B87BA7AD3B344AF5B68BF4","res://scripts/v076/monster/v076_integer_geodesic_metric_v1.gd":"72E3A0833AE274F23065B2992DF65CE5662280D68E6F5E40F0257EEDAC89DA79","res://scripts/v076/monster/v076_monster_l1_authority_codec_v1.gd":"D35C545D56F9F197941C3A018E25D2EF82871F7029406942DB627B1424ECFADE","res://scripts/v076/monster/v076_monster_l1_reducer_v1.gd":"259FA0AC5465DD782FA1E7CBB578A2CA65B1CF5798D2A9AD4832FFC61FF5418D","res://scripts/v076/simulation/v076_authority_command_v1.gd":"704B69E2550CCF36011B0DBEE867EF7F22277D221B5680172C613496BFA108B2","res://scripts/v076/simulation/v076_authority_state_codec.gd":"408F415D96E79F718EF40059C84E7BCF759B1FDAFA6F8EA43AD7A3EA8B6E0D2E","res://scripts/v076/simulation/v076_deterministic_kernel.gd":"7E3CE50634DF235338F04C0100D3AA2340D73AEC91EABE2068FE7BE4C5F983C4","res://scripts/v076/simulation/v076_domain_rng.gd":"D5E2786CED74B29B0AA0EE1FFA0698F3456D818E8549F1B40330D65D884C719E","res://scripts/v07_adapters/v07_canonical_ai_observation_adapter.gd":"197090EFC1468AA21BDE38F997FAD603C90AF3DEC119808812A6106DB6CD8B28","res://scripts/v07_adapters/v07_canonical_data_codec.gd":"F193745779D7FEDCCBB18BB880545EFF48985C7CCA8A360D686CD51CE58CBDD9","res://scripts/v07_adapters/v07_canonical_player_projection_adapter.gd":"84C83FC5A800A6A477095BAA471363C67D691C951762173C62493CB12D790393","res://scripts/v07_semantic/v072_card_definition_registry.gd":"66BFD6D5D019A88CDACE6AA763F3B3A68955A797F0450235BE663C02D0EE6452","res://scripts/v07_semantic/v073_fixed_order_facility_contention_core.gd":"B579F402765F1BACAC8E756D744D5F884C47F836011501E9BB42ED726F588309","res://scripts/v07_semantic/v07_asset_batch_core.gd":"E3F3C34D025E9111A398EF74CDF45C825781CD5E542557B4FB0155ED04B06EAD","res://scripts/v07_semantic/v07_dbg_deck_core.gd":"A373CC9A0A768082053C97869DC36B1B68835BC3D4378581F49304131ECC6829","res://scripts/v07_semantic/v07_solar_victory_core.gd":"AF8EFE725F702EA4FC25BC25624FD10ACB7FD060AAAA14CC3E06E9539CDE4B52","res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd":"04D90A05068EC86B583DECCAD3D467C6928F1398554296E6802B4DF59A1FE88F","res://scripts/v07_semantic/v07_unified_card_track_core.gd":"60C15D379EDDE69E5DD325165D1502E668E788AFBD82C4BC86581DE9A6BFCC0B","res://scripts/v075_runtime/v075_runtime_owner.gd":"96A1251888EBAD3EA1A11F68F6768BB6478CA682DDAEB60A48EFCAB99B8001D3","res://scripts/v075_runtime/v075_application_flow.gd":"89F1E652445235F50D7412CBBE646D6882FD457CB7B41EDF8F64B7C438C7C191","res://scripts/presentation/v076_native_actor_acquisition_checkpoint.gd":"0E995F75A47BFADC6C4F96850E034FAA8655BB2B2DB9D0E07D9EA6BB1ED4CAF9","res://scripts/presentation/v076_batch_combat_maintenance_pending.gd":"D0BBE2DE30301F43387C2356B56FCE067E5F11F755DA9E4382B8F6CA8F5E5D74","res://scenes/main.tscn":"E11C35A360997145D54830558BC7280E638B244767C4F4092DA002D493AF9FD3","res://scenes/runtime/V075RuntimeComposition.tscn":"D64CE37DAA3634A97CE6FB3CFB5D4B40182839832D62922C7999441762F9F0B9","res://scripts/ui/v075/v075_sample_game_screen.gd":"E0CDE6B26B02D31BC729AA81F89B633FBCE052A78B87E9CF9D51995D639E7510","res://tests/v076_pending_actual_main_fifo_paired.gd":"68993D91E3155C97461F513A550FCB9373A41B1208BCC6DDEB4D01EED5D3686E","res://tests/v076_batch_tail_cursor_component_v3.gd":"A5AD6A1BD62CAC96D572BE308D15801BEAA278C9B06952885E60A7988B9AA08A","res://tests/v076_monster_atomic_plan_actual_main_paired_v1.gd":"E3D5085D387F015CDF38E434CACD1AC44B8E6D4C4E34C88AA19D5770D309E389","res://scripts/v076/chapter/v076_chapter_catalog.gd":"30724BD5DDED81709FAE8892B3F22B295736F4EDA760991124E6C4243455701B","res://scripts/v076/economy/v076_commodity_runtime_core.gd":"59ABB89FFFC7F66CD5BA0BEEDC11F4F6E623DC641CB0AEFDB48C9D1E2B3838EF"}
const PRIVATE_RECORDED_INPUTS := [{"source_sequence":4,"accepted_sequence":3,"tick":8,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000007","intent_kind":"track.acquire","parameters":{"source_instance_id":"track.card.00000049"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":10,"accepted_sequence":9,"tick":97,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000008","intent_kind":"card.queue","parameters":{"card_instance_id":"dbg.player.local.000005","target_binding":{"asset_cost":0,"binding_contract_id":"v074.map_target_binding.v1","binding_fingerprint":"bf39a2a97eee337ff52ad10752e49e13488f765daf5c3214e02168e97348d5c8","binding_id":"binding.v074.ff8d9870ba4f03705897a7ea","card_definition_id":"starter.facility.factory.industry.rank_1","card_instance_id":"dbg.player.local.000005","expected_damage_revision":0,"expected_facility_generation":0,"expected_facility_id":"","expected_owner_id":"","expected_rank":0,"facility_action_mode":"BUILD_NEW","facility_type":"factory","industry_id":"industry","ruleset_id":"v0.7.4","schema_version":1,"selection_revision":0,"source_surface":"planet_map","target_region_id":"region.014","target_revision":1,"target_slot_generation":0,"target_slot_id":"slot.region.014.factory.industry"},"target_slot_id":"slot.region.014.factory.industry"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":16,"accepted_sequence":15,"tick":120,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000009","intent_kind":"card.queue","parameters":{"card_instance_id":"dbg.player.local.000009","target_binding":{"asset_cost":0,"binding_contract_id":"v074.map_target_binding.v1","binding_fingerprint":"bee3af40aa9ad216efec6712ab2f63b52995d20e4140ea90b58c5dd0563d7e89","binding_id":"binding.v074.f59f15cb8f682dabcdaa197f","card_definition_id":"starter.facility.factory.commerce.rank_1","card_instance_id":"dbg.player.local.000009","expected_damage_revision":0,"expected_facility_generation":0,"expected_facility_id":"","expected_owner_id":"","expected_rank":0,"facility_action_mode":"BUILD_NEW","facility_type":"factory","industry_id":"commerce","ruleset_id":"v0.7.4","schema_version":1,"selection_revision":0,"source_surface":"planet_map","target_region_id":"region.007","target_revision":1,"target_slot_generation":0,"target_slot_id":"slot.region.007.factory.commerce"},"target_slot_id":"slot.region.007.factory.commerce"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":22,"accepted_sequence":21,"tick":142,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000010","intent_kind":"card.queue","parameters":{"card_instance_id":"dbg.player.local.000001","target_binding":{"asset_cost":0,"binding_contract_id":"v074.map_target_binding.v1","binding_fingerprint":"5fd61b19935e2faf4f64c47aecfbc4764342dfcc2f5374ea5f19498b028b0cf6","binding_id":"binding.v074.ee41ec855054056d4cf7bd8f","card_definition_id":"starter.facility.factory.life.rank_1","card_instance_id":"dbg.player.local.000001","expected_damage_revision":0,"expected_facility_generation":0,"expected_facility_id":"","expected_owner_id":"","expected_rank":0,"facility_action_mode":"BUILD_NEW","facility_type":"factory","industry_id":"life","ruleset_id":"v0.7.4","schema_version":1,"selection_revision":0,"source_surface":"planet_map","target_region_id":"region.005","target_revision":1,"target_slot_generation":0,"target_slot_id":"slot.region.005.factory.life"},"target_slot_id":"slot.region.005.factory.life"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":28,"accepted_sequence":27,"tick":161,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000011","intent_kind":"track.acquire","parameters":{"source_instance_id":"track.card.00000044"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":33,"accepted_sequence":32,"tick":179,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000012","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":123,"accepted_sequence":122,"tick":388,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000013","intent_kind":"card.queue","parameters":{"card_instance_id":"dbg.player.local.000002","target_binding":{"asset_cost":0,"binding_contract_id":"v074.map_target_binding.v1","binding_fingerprint":"e8c2d532ad06eef6e156ffe33b68125532fcef21e1d4c334212d9982d51b7fe7","binding_id":"binding.v074.e4730864171bb72afc331a73","card_definition_id":"starter.facility.market.life.rank_1","card_instance_id":"dbg.player.local.000002","expected_damage_revision":0,"expected_facility_generation":0,"expected_facility_id":"","expected_owner_id":"","expected_rank":0,"facility_action_mode":"BUILD_NEW","facility_type":"market","industry_id":"life","ruleset_id":"v0.7.4","schema_version":1,"selection_revision":0,"source_surface":"planet_map","target_region_id":"region.005","target_revision":1,"target_slot_generation":0,"target_slot_id":"slot.region.005.market.life"},"target_slot_id":"slot.region.005.market.life"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":128,"accepted_sequence":127,"tick":601,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000014","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":212,"accepted_sequence":211,"tick":808,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000015","intent_kind":"card.queue","parameters":{"card_instance_id":"dbg.player.local.000011","target_binding":{"asset_cost":0,"binding_contract_id":"v074.map_target_binding.v1","binding_fingerprint":"7b17c6ee87d05cddca266747198655688057dcf40c8358bfb99bd19168493146","binding_id":"binding.v074.702d1600fd2e0a97e9f41bc1","card_definition_id":"starter.facility.factory.shipping.rank_1","card_instance_id":"dbg.player.local.000011","expected_damage_revision":0,"expected_facility_generation":0,"expected_facility_id":"","expected_owner_id":"","expected_rank":0,"facility_action_mode":"BUILD_NEW","facility_type":"factory","industry_id":"shipping","ruleset_id":"v0.7.4","schema_version":1,"selection_revision":0,"source_surface":"planet_map","target_region_id":"region.000","target_revision":1,"target_slot_generation":0,"target_slot_id":"slot.region.000.factory.shipping"},"target_slot_id":"slot.region.000.factory.shipping"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":218,"accepted_sequence":217,"tick":1083,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000016","intent_kind":"card.queue","parameters":{"card_instance_id":"dbg.player.local.000007","target_binding":{"asset_cost":0,"binding_contract_id":"v074.map_target_binding.v1","binding_fingerprint":"7f39fb1153a9c3ca74691fde39880c0b713378d649d4f3ea1f517e98a19d378d","binding_id":"binding.v074.9abb548f9de60177f13bf160","card_definition_id":"starter.facility.factory.technology.rank_1","card_instance_id":"dbg.player.local.000007","expected_damage_revision":0,"expected_facility_generation":0,"expected_facility_id":"","expected_owner_id":"","expected_rank":0,"facility_action_mode":"BUILD_NEW","facility_type":"factory","industry_id":"technology","ruleset_id":"v0.7.4","schema_version":1,"selection_revision":0,"source_surface":"planet_map","target_region_id":"region.009","target_revision":1,"target_slot_generation":0,"target_slot_id":"slot.region.009.factory.technology"},"target_slot_id":"slot.region.009.factory.technology"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":223,"accepted_sequence":222,"tick":1211,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000017","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":314,"accepted_sequence":313,"tick":1418,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000020","intent_kind":"track.acquire","parameters":{"source_instance_id":"track.card.00000013"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":319,"accepted_sequence":318,"tick":1585,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000021","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":391,"accepted_sequence":390,"tick":1783,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000023","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":465,"accepted_sequence":464,"tick":1985,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000026","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":540,"accepted_sequence":539,"tick":2227,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000029","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":600,"accepted_sequence":604,"tick":2410,"source_transport_pending":true,"intent":{"intent_id":"intent.v075.sample.000030","intent_kind":"track.acquire","parameters":{"source_instance_id":"track.card.00000043"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":618,"accepted_sequence":617,"tick":2417,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000032","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}}]
const PRIVATE_INPUT_PROVENANCE := {"source":"natural-monster-plan-native-profile-458/human-chain.json","sha256":"AB2C1DE1DB7081918C7A7A5894B3169A322E857299C9A36963EAF0060763B5E5","count":18,"authority_admission_ticks_preserved":true,"pending_transport_timing_replayed":false,"original_pending_transport_count":1,"scope":"scripted actual Main original legal input replay, not natural GUI or visual/FPS acceptance"}

func _private_capture(enabled: bool, probe_kind: String = "") -> Dictionary:
 OS.set_environment(PRIVATE_FLAG, "1" if enabled else "")
 var main: Node = MainScene.instantiate()
 var flow: Node = main.get_node("V075RuntimeComposition")
 flow.process_mode = Node.PROCESS_MODE_DISABLED
 root.add_child(main)
 for unused: int in range(4): await process_frame
 var receipts: Array = _observe(flow)
 var views: Array = []
 var metadata: Array[Dictionary] = []
 var stream: Array = []
 for signal_name: String in RECEIPT_CHANNELS:
  var channel: String = str(RECEIPT_CHANNELS[signal_name])
  flow.connect(signal_name, func(row: Dictionary) -> void: stream.append({"channel": channel, "payload": row.duplicate(true)}))
 flow.connect("combat_presentation_cue_ready", func(row: Dictionary) -> void:
  receipts.append({"channel": "combat_cue", "receipt": row.duplicate(true)})
  stream.append({"channel": "combat_cue", "payload": row.duplicate(true)})
 )
 flow.connect("projection_changed", func(view: Dictionary) -> void:
  metadata.append(_atomic_identity_observation(flow, view, views.size()))
  stream.append({"channel": "projection", "view_index": views.size(), "payload": view.duplicate(true)})
  views.append(view.duplicate(true))
 )
 var started: Dictionary = intent(flow, "new_game.start", {"player_count": 8, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
 check(bool(started.get("accepted", false)), "actual Main official standard zero-resource seeded genesis")
 for unused: int in range(4): await process_frame
 for node: Node in main.find_children("CoachSkipAll", "Button", true, false):
  var button: Button = node as Button
  if button.is_visible_in_tree() and not button.disabled: button.emit_signal("pressed")
 for unused: int in range(6): await process_frame
 var screen: Node = main.get_node("V075GameScreen")
 check(not bool(screen.get("_coach_pacing_gate_active")), "existing coach skip releases pacing gate")
 var menu: Node = main.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
 check(menu != null and menu.has_method("close_to_table"), "authored Main menu lifecycle exists")
 if menu != null and menu.has_method("close_to_table"): check(bool(menu.call("close_to_table")), "official menu close restores table")
 check(bool(intent(flow, "ui.pacing.set", {"multiplier": 1}).get("accepted", false)), "both branches use legal 1x pace")
 for unused: int in range(3): await process_frame
 var owner: Node = flow.get_node("V075RuntimeOwner")
 var kernel: Node = flow.get_node("V076DeterministicKernel")
 var adapter: Node = flow.get("_v076_production_adapter") as Node
 check(owner.get("_v076_projection_port") == flow and owner.get("_v076_time_kernel") == kernel and owner.get_parent() == flow and kernel.get_parent() == flow and adapter.get_parent() == flow and int(kernel.call("current_tick")) == 0, "original native Main binding with pristine clock")
 var connections: Array[Dictionary] = kernel.get_signal_connection_list("tick_committed")
 check(connections.size() == 1 and connections[0].get("callable") == Callable(flow, "_on_v076_tick_committed") and int(connections[0].get("flags", -1)) == 0, "one original synchronous consumer owns every Tick")
 var decisions: Array = []
 var metrics: Array = []
 var metrics_seen: Dictionary = {}
 var lease_authority: Dictionary = {}
 var lease_publication: Dictionary = {}
 var pending_tokens: Dictionary = {}
 var active_steps: int = 0
 var settled_active_steps: int = 0
 var frozen_poll_checks: int = 0
 var next_input: int = 0
 var calls: int = 0
 var cpu_total: int = 0
 var cpu_max: int = 0
 var max_commit_delta: int = 0
 var probe_result: Dictionary = {}
 var quiet_terminal: bool = false
 var stopped_on_private: bool = false
 var source_fault_result: Dictionary = {}
 var deadline: int = Time.get_ticks_msec() + BRANCH_WALL_LIMIT_MSEC
 var stop_after_private: bool = true
 while calls < MAX_MANUAL_CALLS and int(kernel.call("current_tick")) < MAX_ADVANCE_TICKS and Time.get_ticks_msec() < deadline:
  var quiet: bool = _atomic_quiet(flow, owner)
  var current: int = int(kernel.call("current_tick"))
  if quiet:
   while next_input < PRIVATE_RECORDED_INPUTS.size() and int(PRIVATE_RECORDED_INPUTS[next_input]["tick"]) == current:
    var recorded: Dictionary = PRIVATE_RECORDED_INPUTS[next_input]
    # Entire original DTO including ID/target commitment; no repair or reissue.
    var original_intent: Dictionary = (recorded["intent"] as Dictionary).duplicate(true)
    var issued: Dictionary = flow.call("submit_intent", original_intent) as Dictionary
    decisions.append({"source_sequence": recorded["source_sequence"], "tick": current, "intent": original_intent, "result": issued})
    check(bool(issued.get("accepted", false)), "original replay accepted at tick " + str(current) + " " + str(original_intent["intent_kind"]))
    if not bool(issued.get("accepted", false)): break
    next_input += 1
   if next_input < PRIVATE_RECORDED_INPUTS.size() and int(PRIVATE_RECORDED_INPUTS[next_input]["tick"]) < current:
    check(false, "authority admission Tick skipped; no late catchup or target repair")
    break
   # A legal submission can schedule publication or an owned continuation.
   # Re-evaluate after the actual DTO; never stop or earn a Tick on stale quiet.
   quiet = _atomic_quiet(flow, owner)
   if quiet and stop_after_private and next_input == PRIVATE_RECORDED_INPUTS.size() and _private_resolved_cue_count(receipts) > 0:
    stopped_on_private = true
    quiet_terminal = str(owner.call("phase")) == "settled"
    break
   if quiet and str(owner.call("phase")) in ["settled", "failed"]:
    quiet_terminal = str(owner.call("phase")) == "settled"
    break
  if not _atomic_fault_free(flow, kernel, owner): break
  if not decisions.is_empty() and not bool(((decisions.back() as Dictionary).get("result", {}) as Dictionary).get("accepted", false)): break
  var pending_before: bool = int(flow.get("_v076_ai_pending_tick")) > 0
  var tick_before: int = int(kernel.call("current_tick"))
  var commits_before: int = int(owner.get("_v076_monster_production_commit_count"))
  var before_status: Dictionary = owner.call("v076_monster_production_result_plan_status") as Dictionary
  var token_before: String = str(before_status.get("plan_token", ""))
  # Current physical Kernel uses 20Hz/50_000us. Read its exact remaining
  # quantum instead of assuming a delta; pending/publication earns no debt.
  var next_elapsed_us: int = int(kernel.call("next_tick_elapsed_input_us")) if quiet else 0
  check(not quiet or next_elapsed_us > 0, "native next-Tick elapsed quantum available")
  var cpu_started: int = Time.get_ticks_usec()
  flow.call("_process", float(next_elapsed_us) / 1000000.0 if quiet else 0.0)
  var cpu_elapsed: int = Time.get_ticks_usec() - cpu_started
  cpu_total += cpu_elapsed
  cpu_max = maxi(cpu_max, cpu_elapsed)
  calls += 1
  if pending_before: check(int(kernel.call("current_tick")) == tick_before, "owned continuation retains original committed Tick")
  var delta: int = int(owner.get("_v076_monster_production_commit_count")) - commits_before
  max_commit_delta = maxi(max_commit_delta, delta)
  # A real Flow render can resume several cheap original cursor steps within
  # its existing budget. One-take is per receipt, not per reflected _process.
  check(delta >= 0, "original Monster commit ledger remains monotonic")
  var status: Dictionary = owner.call("v076_monster_production_result_plan_status") as Dictionary
  var token: String = str(status.get("plan_token", ""))
  if bool(status.get("active", false)) and str(status.get("plan_kind", "")) == "private_skill":
   active_steps += 1
   pending_tokens[token] = true
   if str(owner.call("phase")) == "settled": settled_active_steps += 1
   check(int(flow.get("_v076_ai_pending_tick")) == int(status.get("tick", -1)) and int(kernel.call("current_tick")) == int(status.get("tick", -1)), "actual private plan shares original Flow/Kernel pending Tick")
   check(not bool(status.get("writes_authority", true)), "worker status is readonly")
   if not lease_authority.has(token):
    lease_authority[token] = owner.call("_v076_monster_result_plan_authority_packet", true)
    lease_publication[token] = var_to_bytes(flow.get("_v076_last_published_snapshot"))
    var rejected_capture: Dictionary = kernel.call("capture_snapshot") as Dictionary
    check(not bool(rejected_capture.get("accepted", true)) and str(rejected_capture.get("reason", "")) == "tick_consumer_not_committed", "native complete checkpoint blocked during actual plan")
   elif token_before == token:
    check(owner.call("_v076_monster_result_plan_authority_packet", true) == lease_authority[token], "worker poll preserves full original facility/runtime/combat authority packet")
    check(var_to_bytes(flow.get("_v076_last_published_snapshot")) == lease_publication[token], "worker poll cannot publish partial facility result")
    frozen_poll_checks += 1
   if probe_kind == "barrier" and probe_result.is_empty(): probe_result = _atomic_probe(flow, owner, kernel)
   if probe_kind == "source_drift" and source_fault_result.is_empty():
    source_fault_result = await _private_source_drift_probe(flow, owner, kernel, receipts, views, stream)
    break
  var last: Dictionary = status.get("last_private_metrics", {}) as Dictionary
  if not last.is_empty():
   var key: String = str(last.get("tick", -1)) + ":private_skill"
   if not metrics_seen.has(key):
    metrics_seen[key] = true
    metrics.append(last.duplicate(true))
    check(bool(last.get("accepted", false)) and bool(last.get("apply_taken_once", false)) and last.get("writes_authority_in_worker") == false, "Main-thread original consume takes actual worker output once without worker authority writes")
  await process_frame
 if probe_kind == "source_drift":
  check(not source_fault_result.is_empty(), "source drift probe reached actual native private worker without authority injection")
  var retained: Dictionary = {"enabled": enabled, "probe_branch": true, "probe_kind": probe_kind,
   "tick": kernel.call("current_tick"), "private_fault_probe": source_fault_result,
   "decisions": decisions, "replayed_input_count_before_fault": next_input,
   "raw_receipts": receipts, "public_views": views, "public_view_process_metadata": metadata, "delivered_stream": stream,
   "authority_scope": "retained post-request private transaction only, not a complete ACKed checkpoint",
   "owned_shutdown_requested": true, "shutdown_postcondition": "UNCOVERED_NODE_FREED"}
  main.queue_free()
  for unused: int in range(4): await process_frame
  return retained
 check(_atomic_fault_free(flow, kernel, owner), "no actual private consumer/worker/publication fault")
 check(str(owner.call("phase")) != "failed", "actual Owner has not entered failed phase at private checkpoint")
 check(next_input == PRIVATE_RECORDED_INPUTS.size(), "all 18 original458 legal inputs accepted at original authority ticks")
 check(_atomic_quiet(flow, owner), "private completion restores exact ACK and complete publication/input boundary")
 check(not bool((owner.call("v076_monster_production_result_plan_status") as Dictionary).get("active", true)), "no owned private or movement plan remains")
 check(_private_resolved_cue_count(receipts) > 0, "actual original private single-facility skill cue delivered; no six-private claim")
 check(stopped_on_private, "bounded first-private checkpoint observed after original18 inputs, not an empty terminal pass")
 var private_fee_audit: Dictionary = _private_native_fee_audit(owner)
 var six_count: int = _atomic_six_receipt_count(receipts)
 var six_plans: int = 0
 if enabled:
  check(not metrics.is_empty() and not pending_tokens.is_empty(), "ON actually admits native private producer, no hidden synchronous fallback")
  for row: Dictionary in metrics:
   check(row.get("plan_kind") == "private_skill" and int(row.get("facility_intent_count", 0)) > 0, "private metrics belong to real nonempty facility intent")
 else:
  check(metrics.is_empty() and pending_tokens.is_empty(), "OFF retains synchronous original private facility boundary")
 if probe_kind == "barrier": check(not probe_result.is_empty(), "barrier/save/input probes ran in actual private worker branch")
 var result: Dictionary = {"enabled": enabled, "probe_branch": not probe_kind.is_empty(), "probe_kind": probe_kind, "tick": kernel.call("current_tick"), "terminal_phase": owner.call("phase"), "complete_round_terminal": quiet_terminal, "stopped_after_private": stopped_on_private,
  "authority": _private_final_authority(flow, owner, kernel), "private_fee_audit": private_fee_audit, "private_resolved_cues": _private_resolved_cue_count(receipts), "raw_receipts": receipts, "public_views": views, "public_view_process_metadata": metadata, "delivered_stream": stream, "decisions": decisions,
  "plan_metrics": metrics, "six_intent_public_receipts": six_count, "six_intent_plans": six_plans, "unique_plan_leases": pending_tokens.size(), "active_plan_steps": active_steps, "settled_active_plan_steps": settled_active_steps,
  "frozen_worker_poll_checks": frozen_poll_checks, "max_monster_commits_per_call": max_commit_delta, "movement_commits": int(owner.get("_v076_monster_production_commit_count")), "calls": calls,
  "cpu_total_usec": cpu_total, "cpu_max_call_usec": cpu_max, "fault_observation": _atomic_faults(flow, kernel, owner), "probe_result": probe_result}
 check(_atomic_final_ack_from_branch(result), "final original Kernel consumer ACK and Owner Tick agree")
 check(bool(((result["authority"] as Dictionary).get("kernel_complete_snapshot", {}) as Dictionary).get("accepted", false)), "final native complete checkpoint capture accepted")
 print("V076_PRIVATE_SKILL_BRANCH|" + JSON.stringify(_private_branch_summary(result)))
 main.queue_free()
 for unused: int in range(4): await process_frame
 return result


func _private_resolved_cue_count(rows: Array) -> int:
 var count: int = 0
 for row: Dictionary in rows:
  if row.get("channel") == "combat_cue" and (row.get("receipt", {}) as Dictionary).get("event_kind") == "monster_private_skill_resolved": count += 1
 return count

func _private_final_authority(flow: Node, owner: Node, kernel: Node) -> Dictionary:
 var result: Dictionary = _atomic_final_authority(flow, owner, kernel)
 result["private_owner_counters"] = {}
 for field: String in ["_private_skill_submission_entry_count", "_combat_request_sequence", "_combat_private_skill_request_count", "_combat_ai_private_skill_count", "_combat_ai_invalid_target_count"]:
  result["private_owner_counters"][field] = owner.get(field)
 return result

func _private_native_fee_audit(owner: Node) -> Dictionary:
 # Original native receipts only, not a guessed balance delta across production.
 var groups: Dictionary = {}
 var reserves: int = 0
 var commits: int = 0
 var releases: int = 0
 for row: Dictionary in (owner.get("_asset_state") as Dictionary).get("receipts", []) as Array:
  var operation: String = str(row.get("operation_id", ""))
  if operation not in ["reserve_monster_skill_assets", "commit_monster_skill_assets", "release_monster_skill_assets"]: continue
  var key: String = str(row.get("action_id", ""))
  if not groups.has(key): groups[key] = {"reserve": 0, "commit": 0, "release": 0}
  if operation == "reserve_monster_skill_assets":
   groups[key]["reserve"] += 1
   reserves += 1
  elif operation == "commit_monster_skill_assets":
   groups[key]["commit"] += 1
   commits += 1
  else:
   groups[key]["release"] += 1
   releases += 1
 for key: String in groups:
  var group: Dictionary = groups[key]
  check(int(group["reserve"]) == 1 and int(group["commit"]) + int(group["release"]) == 1, "native reservation has exactly one reserve and one settlement")
 var combat: Node = owner.get("_combat_owner") as Node
 var checkpoint: Dictionary = combat.call("_checkpoint_state") as Dictionary
 check(commits > 0 and commits == int(checkpoint.get("private_skill_commit_count", -1)), "native private success count matches unique committed fee journal")
 return {"reservation_groups": groups.size(), "reserve_receipts": reserves, "commit_receipts": commits, "release_receipts": releases,
  "private_request_count": checkpoint.get("private_skill_request_count"), "private_commit_count": checkpoint.get("private_skill_commit_count"),
  "private_fizzle_count": checkpoint.get("private_skill_fizzle_count"), "full_ledger_retained_in_typed_authority": true}

func _private_branch_summary(branch: Dictionary) -> Dictionary:
 var result: Dictionary = _atomic_branch_summary(branch)
 result["private_resolved_cues"] = branch.get("private_resolved_cues", 0)
 result["private_fee_audit"] = branch.get("private_fee_audit", {})
 result["stopped_after_private"] = branch.get("stopped_after_private", false)
 return result

func _private_source_drift_probe(flow: Node, owner: Node, kernel: Node, receipts: Array, views: Array, stream: Array) -> Dictionary:
 var status: Dictionary = owner.call("v076_monster_production_result_plan_status") as Dictionary
 check(bool(status.get("active", false)) and status.get("plan_kind") == "private_skill", "source fault begins inside real AI private plan")
 var before: PackedByteArray = owner.call("_v076_monster_result_plan_authority_packet", true) as PackedByteArray
 var published: PackedByteArray = var_to_bytes(flow.get("_v076_last_published_snapshot"))
 var counts: Array[int] = [receipts.size(), views.size(), stream.size()]
 var tick: int = int(kernel.call("current_tick"))
 var counters: Array[int] = [int(owner.get("_private_skill_submission_entry_count")), int(owner.get("_combat_request_sequence")), int(owner.get("_combat_private_skill_request_count")), int(owner.get("_combat_ai_private_skill_count"))]
 var script: GDScript = owner.get_script() as GDScript
 var original_source: String = script.source_code
 # Explicit compiled-source metadata fault only, no reload and no physical D
 # write. It is not a natural rules failure or a rollback-coverage fixture.
 script.source_code = original_source + "\n# private-native-source-drift-negative-probe\n"
 flow.call("_process", 0.0)
 var blocked: Dictionary = owner.call("v076_monster_production_result_plan_status") as Dictionary
 script.source_code = original_source
 check(bool(blocked.get("guard_blocked", false)), "admitted source drift retains guard-blocked private transaction")
 for unused: int in range(3):
  flow.call("_process", 0.0)
  await process_frame
 var held: PackedByteArray = owner.call("_v076_monster_result_plan_authority_packet", true) as PackedByteArray
 check(held == before and int(kernel.call("current_tick")) == tick, "source fault and later polls preserve full staged authority and original Tick")
 check(var_to_bytes(flow.get("_v076_last_published_snapshot")) == published and [receipts.size(), views.size(), stream.size()] == counts, "source fault publishes no partial projection or event")
 check([int(owner.get("_private_skill_submission_entry_count")), int(owner.get("_combat_request_sequence")), int(owner.get("_combat_private_skill_request_count")), int(owner.get("_combat_ai_private_skill_count"))] == counters, "source fault does not repeat request/cost or prematurely count AI success")
 var kernel_capture: Dictionary = kernel.call("capture_snapshot") as Dictionary
 check(not bool(kernel_capture.get("accepted", true)) and kernel_capture.get("reason") == "tick_consumer_not_committed", "source fault keeps complete checkpoint uncommitted")
 return {"before_typed_authority": before, "after_typed_authority": held, "compiled_source_restored": script.source_code == original_source,
  "physical_source_written": false, "authority_state_injected": false, "guard_status": blocked, "checkpoint_rejection": kernel_capture,
  "tick": tick, "raw_delivery_counts_before": counts, "original_request_counters_before": counters,
  "scope": "explicit source metadata fault on actual legally reached plan; not natural rollback failure"}

func run() -> void:
 for path: String in PRIVATE_SOURCE_BINDINGS:
  check(FileAccess.get_sha256(path).to_upper() == str(PRIVATE_SOURCE_BINDINGS[path]), "selected465 source closure " + path)
 if not failures.is_empty():
  print("V076_PRIVATE_SKILL_PAIRED|status=FAIL_SOURCE_BINDING|failures=" + JSON.stringify(failures))
  quit(1)
  return
 var output: String = OS.get_environment("V076_PRIVATE_SKILL_PAIRED_OUTPUT_DIR").replace(String.chr(92), "/").trim_suffix("/")
 check(output.begins_with("E:/SpaceSyndicateData/evidence/") and not output.contains("../") and not output.contains("/./"), "explicit guarded E evidence directory")
 if not failures.is_empty():
  quit(1)
  return
 var saved: Dictionary = {PRIVATE_FLAG: OS.get_environment(PRIVATE_FLAG)}
 for flag: String in FIXED_FLAGS + [ATOMIC_FLAG]:
  saved[flag] = OS.get_environment(flag)
  OS.set_environment(flag, "1")
 var off: Dictionary = await _private_capture(false)
 var on: Dictionary = await _private_capture(true)
 var comparison: Dictionary = _atomic_compare(off, on)
 var probes: Dictionary = {}
 var probe_kind: String = OS.get_environment("V076_PRIVATE_SKILL_NEGATIVE_PROBE")
 if probe_kind in ["barrier", "source_drift"]: probes = await _private_capture(true, probe_kind)
 for flag: String in saved: OS.set_environment(flag, str(saved[flag]))
 var coverage: Dictionary = {"actual_native_private_owned_plan": not (on.get("plan_metrics", []) as Array).is_empty(),
  "original_single_facility_skill": int(on.get("private_resolved_cues", 0)) > 0, "exact_native_fee_journal": on.get("private_fee_audit", {}),
  "all18_original458_inputs": (off.get("decisions", []) as Array).size() == 18 and (on.get("decisions", []) as Array).size() == 18,
  "final_ACK_input_recovery": _atomic_final_ack_from_branch(off) and _atomic_final_ack_from_branch(on),
  "source_fault_failstop": probe_kind == "source_drift" and not (probes.get("private_fault_probe", {}) as Dictionary).is_empty(),
  "save_input_continue_barrier": probe_kind == "barrier" and not (probes.get("probe_result", {}) as Dictionary).is_empty(),
  "natural_business_rollback": "UNCOVERED_NO_AUTHORITY_FAILURE_INJECTED", "human_async": "NOT_IN_CANDIDATE_SCOPE",
  "six_facility_private_skill": "NOT_THIS_CARD_EFFECT; original private single facility",
  "six_facility_movement": "OBSERVED" if int(on.get("six_intent_public_receipts", 0)) > 0 else "UNCOVERED_BOUNDED_BEFORE_LATER_MOVEMENT",
  "complete_major_round": "UNCOVERED_FIRST_PRIVATE_CHECKPOINT_BOUND"}
 var result: Dictionary = {"schema": "V076PrivateSkillActualMainPairedV1", "scope": PRIVATE_INPUT_PROVENANCE["scope"],
  "input_provenance": PRIVATE_INPUT_PROVENANCE, "coverage": coverage, "comparison": comparison,
  "off": _atomic_lossless_export(off), "on": _atomic_lossless_export(on), "probes": _atomic_lossless_export(probes) if not probes.is_empty() else {},
  "checks": checks, "failures": failures, "diffs": atomic_diffs}
 var encoded: Dictionary = _atomic_encode_typed_evidence(result)
 var bytes: PackedByteArray = encoded.get("bytes", PackedByteArray()) as PackedByteArray
 var summary: Dictionary = {"schema": "V076PrivateSkillActualMainPairedSummaryV1", "status": "PASS_WITH_EXPLICIT_UNCOVERED_CASES" if failures.is_empty() else "FAIL",
  "checks": checks, "failures": failures, "diffs": atomic_diffs, "scope": PRIVATE_INPUT_PROVENANCE["scope"], "input_provenance": PRIVATE_INPUT_PROVENANCE,
  "natural_gameplay": false, "visual_acceptance": false, "performance_acceptance": false,
  "off": _private_branch_summary(off), "on": _private_branch_summary(on), "comparison": comparison, "coverage": coverage,
  "probe_kind": probe_kind, "probe_result": probes.get("probe_result", {}), "source_probe_observed": probes.has("private_fault_probe"),
  "raw_typed_artifact": "private-skill-paired.typed.bin", "raw_typed_codec": "inherited native lossless ZSTD envelope; complete typed data and payload references retained",
  "uncompressed_typed_bytes": encoded.get("uncompressed_bytes"), "compressed_payload_bytes": encoded.get("compressed_payload_bytes"),
  "typed_payload_bytes": bytes.size(), "uncompressed_sha256": encoded.get("uncompressed_sha256"),
  "codec_lossless_before_write": encoded.get("codec_lossless"), "budget_bytes": MAX_OUTPUT_BYTES,
  "timing_contract": "admission/worker/main-commit separate; manual reflected process CPU is not FPS evidence"}
 var text: String = JSON.stringify(summary, "\t")
 check(bytes.size() + text.to_utf8_buffer().size() + 4 + 1048576 <= MAX_OUTPUT_BYTES, "full single compressed typed artifact within declared0.25GiB")
 if bytes.size() + text.to_utf8_buffer().size() + 4 + 1048576 <= MAX_OUTPUT_BYTES and bool(encoded.get("codec_lossless", false)):
  check(DirAccess.make_dir_recursive_absolute(output) == OK, "guarded E output available")
  var file: FileAccess = FileAccess.open(output.path_join("private-skill-paired.typed.bin"), FileAccess.WRITE)
  check(file != null, "full typed output writable")
  if file != null:
   file.store_32(bytes.size())
   file.store_buffer(bytes)
   file.close()
  summary["checks"] = checks
  summary["failures"] = failures
  summary["status"] = "PASS_WITH_EXPLICIT_UNCOVERED_CASES" if failures.is_empty() else "FAIL"
  var json_file: FileAccess = FileAccess.open(output.path_join("private-skill-paired-summary.json"), FileAccess.WRITE)
  check(json_file != null, "bounded JSON writable")
  if json_file != null:
   json_file.store_string(JSON.stringify(summary, "\t"))
   json_file.close()
 print("V076_PRIVATE_SKILL_PAIRED|status=%s|checks=%d|off_tick=%d|on_tick=%d|private_plans=%d|failures=%s|diffs=%s" % ["PASS_WITH_EXPLICIT_UNCOVERED_CASES" if failures.is_empty() else "FAIL", checks, int(off.get("tick", -1)), int(on.get("tick", -1)), (on.get("plan_metrics", []) as Array).size(), JSON.stringify(failures), JSON.stringify(atomic_diffs)])
 quit(0 if failures.is_empty() else 1)
