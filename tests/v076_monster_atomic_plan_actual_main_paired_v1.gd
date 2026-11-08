extends "res://tests/v076_batch_tail_cursor_component_v3.gd"
# Actual Main native Flow/Owner/Kernel; original legal input DTOs only.
# Replays authority admission ticks, NOT original pending transport timing.
# Integrated scripted regression, NOT natural GUI, visual or FPS acceptance.
const ATOMIC_FLAG := "SPACE_SYNDICATE_EXPERIMENTAL_MONSTER_FACILITY_PLAN_PENDING"
const ISOLATED_PRIVATE_SKILL_FLAG := "SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_SKILL_FACILITY_PENDING"
const FIXED_FLAGS := ["SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING", "SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING", "SPACE_SYNDICATE_EXPERIMENTAL_MONSTER_RECEIPT_DRAIN_PENDING", "SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE"]
const SOURCE_BINDINGS := {"res://scripts/presentation/map_presentation_snapshot.gd":"68C335A894BB5719C305F10007AF3E8C70A7998AF7F9ADACF92EE872C602B221","res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd":"6F64A199927250B4B54E0240E525077AD19ED9BF10203411A0807102F3B5B0A4","res://scripts/presentation/v076_facility_damage_plan.gd":"26CD08FAD019F723830E0AD3B304F52920BE9F26ED6A2E3309EC82BAABA8E816","res://scripts/presentation/v076_facility_damage_plan_worker_job.gd":"F421C94D2B0D5A29AF3EEAEFCD1D5AB32A9C231AFBA9C1AE1D74B338F2565881","res://scripts/presentation/v076_frozen_native_read_context.gd":"06230B18B4328368229ADB8E1542A9C13F4A01B84A4A7E67E4F858E8F58201A5","res://scripts/semantic/semantic_wire_v1.gd":"64B9D6805EFCCDB3BECEEC7D5BCAC34122BCA8D3F44C6682AE902BBE67F10DCA","res://scripts/v073_runtime/v073_sample_runtime_owner.gd":"73FB4E32CE74663CF89B44731D5EE2E10295FB5C9476D22FF931283E0CBCE7AB","res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd":"B0AFB6891956C818F3BDDD1491195E5C5CCEB16F722DBC6528B4B7364AA1BFBD","res://scripts/v074/facility/v074_card_definition_registry.gd":"D67E6E6C5C6A8F962075EA83FFD6A1AB0DEE7F9C644C0D845D9927152F68FB7E","res://scripts/v074/facility/v074_facility_runtime_core.gd":"30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F","res://scripts/v074/facility/v074_facility_slot_registry.gd":"7770FAAD923302F4A141A84446A7890614025684D65169E8D09F41FC3A9B78B8","res://scripts/v074/facility/v074_facility_type_registry.gd":"4801EB041311ECF8B5D7616E58CCA49E7B1D98B14380D2F49FF1F966871250FF","res://scripts/v074/map/map_genesis_receipt_v1.gd":"2CFA5207186A150652C3068A17C6035B04EB8DEBF4A334FD2A729F1A964A4D8E","res://scripts/v074/map/map_genesis_request_v1.gd":"D360D2620B132174C367EAA09D5633BFFC6FA3C6E11E35B38BDDF5383F69EB30","res://scripts/v074/map/v074_geodesic_microgrid.gd":"8B01795036A94320CA9D485E8F42B11994BEFA3B10A7EDCEC49179748959C7C4","res://scripts/v074/map/v074_map_genesis_core.gd":"86DC2A68C6DE051229B9B58945B11C4D84F7A054EBC91B9A4813679160117D28","res://scripts/v074/map/v074_map_genesis_rng.gd":"F9E1EB368FB74033DF8966AB09D7463797C73B7E0CCF3FB2E5B3BCA40A1909A5","res://scripts/v074/player/v074_map_target_binding_v1.gd":"65A151F5F88322E07718EB1EC17656ABAC5E218F2BC7C21A81A9A134BDF7F4DC","res://scripts/v074/player/v074_player_map_projection_adapter.gd":"E382C9A54CC2CB91074CA31949D6E941D46F77386B00E86DF2EEDDA262F91391","res://scripts/v074/player/v074_region_popup_dto_v1.gd":"0DA7050C20961D5EDC92617F6343E15467183C59DADDB95DEE12444808E37621","res://scripts/v074/track/v074_shared_sushi_track_core.gd":"9F96D2D6CCDEE44508709F5117E1988220F31EE5281AB6A5414F6591BE046CFB","res://scripts/v074/warehouse/v074_warehouse_card_catalog.gd":"E1D39C7793AA2C61CD3E8DD3FE984159458C831D75AEAB38A2A001FA5B5E509C","res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd":"8270BDA05E0D518959E14D824910FD9A2665732EF13CCFF61CC829BB4601D285","res://scripts/v074_runtime/v074_runtime_owner.gd":"ECB4F43409B024F0C7E094696CCB0131A31C70EDE72CA22FDD6A7B6C222593C5","res://scripts/v075/cards/v075_card_definition_registry.gd":"0A06F99A7ED010595865ED7D1C339FE15516586891E60C2C912729A745D92932","res://scripts/v075/combat/facility_combat_damage_intent_v1.gd":"FA8778EF542C8422E01C37C576505652862A01E170A7D031A98CD35F4570F83B","res://scripts/v075/combat/v075_combat_capability_catalog.gd":"72A77C7D3933EAD8ADE671C2EC35B8CF6985F21BA303FA1FA5FE509F8D495302","res://scripts/v075/combat/v075_combat_catalog.gd":"794A96F01864BAD5BFD78BBE396D585326916CD7A01CA4A2BAEACD7B17C97B19","res://scripts/v075/combat/v075_combat_checkpoint_v1.gd":"3572D6C8EABCCBF38AD67338DC32DF40A7BB54D94F126639FA1A9B9C9D3A4644","res://scripts/v075/combat/v075_combat_damage_core.gd":"347F9112214045C4A4F4E39B157F135EE665009F39A420DDEAC79E536D982135","res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd":"053299B83B352CB12DF92DCB197E55247F80DB769540D6D06AF73D0E3E69878A","res://scripts/v075/military/v075_military_mission_core.gd":"E18A873DBCC6A9924297FED36ABDB57EE4CD8E45760F987AF48E5BEFDBF9E72B","res://scripts/v075/monster/v075_character_monster_capacity_port.gd":"7CF69774CDF0A17D4EC279FEF4FD52D9C0C2B5E3957FB246DFD72C9DBC6B75D1","res://scripts/v075/monster/v075_monster_autonomy_core.gd":"28D2DEB54EF36EA3EFCBB8593FA5AF1DC140955C8176C23A39169E4A886EDCE7","res://scripts/v075/monster/v075_monster_private_skill_core.gd":"400A40EC157C0CEAAA51BA5D7B13F18FBEFAF99EA95557B608FE4669D418DF58","res://scripts/v075/monster/v075_monster_source_core.gd":"5465DBD0EA424CDFB58670468783F0C0DB224FA2FB80A2D63325E2C0871C38A5","res://scripts/v075/monster/v075_monster_trample_core.gd":"ACAB08648EA17DE6CD15C7D7A54946288EEE0759E5079F165D9FD36337E35E68","res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd":"9526D0726B598BBD25998C52BBFF4A8B22B806D35087CDCC4F40961EC73D0945","res://scripts/v075/runtime/v075_combat_runtime_owner.gd":"8C7645E5DD98943C091CABB497A9C49B5F01B86BB3EE04526763DFA9394C78B1","res://scripts/v075/runtime/v075_public_action_batch_core.gd":"BB75F1EEC3D5F5F0AF6F22E916F6EE92D0EBB2489CC7085163A2428730A5E994","res://scripts/v076/chapter/v076_chapter_commodity_supply_profile.gd":"CAFE4581931147DEE96A4EA77FF454891A37A0E9EBE7DFFB6CFAE451859FD62B","res://scripts/v076/chapter/v076_chapter_objective_adapter.gd":"D1C4B8E87CEA5137E0AEA1DF0307CC700102B90C160340E0166BB03A0370B058","res://scripts/v076/chapter/v076_military_chapter_objective.gd":"222C6675E3F72B7E887081AFA86CA3DB5FAC4BDAA310AAFD398C9E319E3F7C68","res://scripts/v076/chapter/v076_military_chapter_witness.gd":"185B0912B82A71F49A6BA5D1883DAB0F870A8FA8747F15FF8B297A81ECA107A6","res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd":"C9236C66578DD1B8DC821D1ACBDA8CAD81E29C22DB11480AA807E63B1B2CFFFB","res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd":"9DD8782661F449553D6EBD7BF556767C0F95CFC6649B8504574967DA6CC33804","res://scripts/v076/direct_action/v076_private_direct_action_reducer_v1.gd":"175500A29A11553656C0D3CE79DA398FC5C030ACF565DF445603C9A59873F84C","res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd":"04F11E84E7DDA9AFB72B4164CA22BE91C31D78EC5DECBE9C9D5EE017D2F9A799","res://scripts/v076/map/v076_partition_authority_codec_v1.gd":"9D545CFB135C1F6389A89A38D698D3992EC1323E6A56611CCB1CA89839A423EA","res://scripts/v076/map/v076_partition_validator_v1.gd":"0CE12EBA89C90BF9D947CBC7516D5DC09957DD8C45F1AEFCB37DB7EAADBD18FE","res://scripts/v076/map/v076_shared_half_edge_partition_v1.gd":"E744EBE674DEC3DE873C1E4907333A9DFAB579CFFB4CBB24BB3689AA0FE531A8","res://scripts/v076/map/v076_spherical_microgrid_index_v1.gd":"91F1152E6CE36EB96E9C9CF57B8A029287A8FB5677BBC7956496151C2D680A8F","res://scripts/v076/military/v076_military_card_crosswalk_v1.gd":"C38D217550F10A343E7900B60B14378358C541E56E6E417331CA3664EED2219B","res://scripts/v076/military/v076_military_physical_eta_owner_v1.gd":"8BB334009387CD30942D500DEDB41191E65EDAE8FF2E8AAB825E406E926751DA","res://scripts/v076/military/v076_military_unit_profile_catalog_v1.gd":"D84FFD882E341BEC700633F063C74D697B776A6012B87BA7AD3B344AF5B68BF4","res://scripts/v076/monster/v076_integer_geodesic_metric_v1.gd":"72E3A0833AE274F23065B2992DF65CE5662280D68E6F5E40F0257EEDAC89DA79","res://scripts/v076/monster/v076_monster_l1_authority_codec_v1.gd":"D35C545D56F9F197941C3A018E25D2EF82871F7029406942DB627B1424ECFADE","res://scripts/v076/monster/v076_monster_l1_reducer_v1.gd":"259FA0AC5465DD782FA1E7CBB578A2CA65B1CF5798D2A9AD4832FFC61FF5418D","res://scripts/v076/simulation/v076_authority_command_v1.gd":"704B69E2550CCF36011B0DBEE867EF7F22277D221B5680172C613496BFA108B2","res://scripts/v076/simulation/v076_authority_state_codec.gd":"408F415D96E79F718EF40059C84E7BCF759B1FDAFA6F8EA43AD7A3EA8B6E0D2E","res://scripts/v076/simulation/v076_deterministic_kernel.gd":"7E3CE50634DF235338F04C0100D3AA2340D73AEC91EABE2068FE7BE4C5F983C4","res://scripts/v076/simulation/v076_domain_rng.gd":"D5E2786CED74B29B0AA0EE1FFA0698F3456D818E8549F1B40330D65D884C719E","res://scripts/v07_adapters/v07_canonical_ai_observation_adapter.gd":"197090EFC1468AA21BDE38F997FAD603C90AF3DEC119808812A6106DB6CD8B28","res://scripts/v07_adapters/v07_canonical_data_codec.gd":"F193745779D7FEDCCBB18BB880545EFF48985C7CCA8A360D686CD51CE58CBDD9","res://scripts/v07_adapters/v07_canonical_player_projection_adapter.gd":"84C83FC5A800A6A477095BAA471363C67D691C951762173C62493CB12D790393","res://scripts/v07_semantic/v072_card_definition_registry.gd":"66BFD6D5D019A88CDACE6AA763F3B3A68955A797F0450235BE663C02D0EE6452","res://scripts/v07_semantic/v073_fixed_order_facility_contention_core.gd":"B579F402765F1BACAC8E756D744D5F884C47F836011501E9BB42ED726F588309","res://scripts/v07_semantic/v07_asset_batch_core.gd":"E3F3C34D025E9111A398EF74CDF45C825781CD5E542557B4FB0155ED04B06EAD","res://scripts/v07_semantic/v07_dbg_deck_core.gd":"A373CC9A0A768082053C97869DC36B1B68835BC3D4378581F49304131ECC6829","res://scripts/v07_semantic/v07_solar_victory_core.gd":"AF8EFE725F702EA4FC25BC25624FD10ACB7FD060AAAA14CC3E06E9539CDE4B52","res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd":"04D90A05068EC86B583DECCAD3D467C6928F1398554296E6802B4DF59A1FE88F","res://scripts/v07_semantic/v07_unified_card_track_core.gd":"60C15D379EDDE69E5DD325165D1502E668E788AFBD82C4BC86581DE9A6BFCC0B","res://scripts/v075_runtime/v075_runtime_owner.gd":"96A1251888EBAD3EA1A11F68F6768BB6478CA682DDAEB60A48EFCAB99B8001D3","res://scripts/v075_runtime/v075_application_flow.gd":"89F1E652445235F50D7412CBBE646D6882FD457CB7B41EDF8F64B7C438C7C191","res://scripts/presentation/v076_native_actor_acquisition_checkpoint.gd":"0E995F75A47BFADC6C4F96850E034FAA8655BB2B2DB9D0E07D9EA6BB1ED4CAF9","res://scripts/presentation/v076_batch_combat_maintenance_pending.gd":"D0BBE2DE30301F43387C2356B56FCE067E5F11F755DA9E4382B8F6CA8F5E5D74","res://scenes/main.tscn":"E11C35A360997145D54830558BC7280E638B244767C4F4092DA002D493AF9FD3","res://scenes/runtime/V075RuntimeComposition.tscn":"D64CE37DAA3634A97CE6FB3CFB5D4B40182839832D62922C7999441762F9F0B9","res://scripts/ui/v075/v075_sample_game_screen.gd":"E0CDE6B26B02D31BC729AA81F89B633FBCE052A78B87E9CF9D51995D639E7510","res://tests/v076_pending_actual_main_fifo_paired.gd":"68993D91E3155C97461F513A550FCB9373A41B1208BCC6DDEB4D01EED5D3686E","res://tests/v076_batch_tail_cursor_component_v3.gd":"A5AD6A1BD62CAC96D572BE308D15801BEAA278C9B06952885E60A7988B9AA08A","res://scripts/v076/chapter/v076_chapter_catalog.gd":"30724BD5DDED81709FAE8892B3F22B295736F4EDA760991124E6C4243455701B","res://scripts/v076/economy/v076_commodity_runtime_core.gd":"59ABB89FFFC7F66CD5BA0BEEDC11F4F6E623DC641CB0AEFDB48C9D1E2B3838EF"}
const RECORDED_INPUTS := [{"source_sequence":4,"accepted_sequence":3,"tick":8,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000007","intent_kind":"track.acquire","parameters":{"source_instance_id":"track.card.00000049"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":10,"accepted_sequence":9,"tick":150,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000008","intent_kind":"card.queue","parameters":{"card_instance_id":"dbg.player.local.000005","target_binding":{"asset_cost":0,"binding_contract_id":"v074.map_target_binding.v1","binding_fingerprint":"bf39a2a97eee337ff52ad10752e49e13488f765daf5c3214e02168e97348d5c8","binding_id":"binding.v074.ff8d9870ba4f03705897a7ea","card_definition_id":"starter.facility.factory.industry.rank_1","card_instance_id":"dbg.player.local.000005","expected_damage_revision":0,"expected_facility_generation":0,"expected_facility_id":"","expected_owner_id":"","expected_rank":0,"facility_action_mode":"BUILD_NEW","facility_type":"factory","industry_id":"industry","ruleset_id":"v0.7.4","schema_version":1,"selection_revision":0,"source_surface":"planet_map","target_region_id":"region.014","target_revision":1,"target_slot_generation":0,"target_slot_id":"slot.region.014.factory.industry"},"target_slot_id":"slot.region.014.factory.industry"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":16,"accepted_sequence":15,"tick":211,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000009","intent_kind":"card.queue","parameters":{"card_instance_id":"dbg.player.local.000009","target_binding":{"asset_cost":0,"binding_contract_id":"v074.map_target_binding.v1","binding_fingerprint":"bee3af40aa9ad216efec6712ab2f63b52995d20e4140ea90b58c5dd0563d7e89","binding_id":"binding.v074.f59f15cb8f682dabcdaa197f","card_definition_id":"starter.facility.factory.commerce.rank_1","card_instance_id":"dbg.player.local.000009","expected_damage_revision":0,"expected_facility_generation":0,"expected_facility_id":"","expected_owner_id":"","expected_rank":0,"facility_action_mode":"BUILD_NEW","facility_type":"factory","industry_id":"commerce","ruleset_id":"v0.7.4","schema_version":1,"selection_revision":0,"source_surface":"planet_map","target_region_id":"region.007","target_revision":1,"target_slot_generation":0,"target_slot_id":"slot.region.007.factory.commerce"},"target_slot_id":"slot.region.007.factory.commerce"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":22,"accepted_sequence":21,"tick":246,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000010","intent_kind":"card.queue","parameters":{"card_instance_id":"dbg.player.local.000001","target_binding":{"asset_cost":0,"binding_contract_id":"v074.map_target_binding.v1","binding_fingerprint":"5fd61b19935e2faf4f64c47aecfbc4764342dfcc2f5374ea5f19498b028b0cf6","binding_id":"binding.v074.ee41ec855054056d4cf7bd8f","card_definition_id":"starter.facility.factory.life.rank_1","card_instance_id":"dbg.player.local.000001","expected_damage_revision":0,"expected_facility_generation":0,"expected_facility_id":"","expected_owner_id":"","expected_rank":0,"facility_action_mode":"BUILD_NEW","facility_type":"factory","industry_id":"life","ruleset_id":"v0.7.4","schema_version":1,"selection_revision":0,"source_surface":"planet_map","target_region_id":"region.005","target_revision":1,"target_slot_generation":0,"target_slot_id":"slot.region.005.factory.life"},"target_slot_id":"slot.region.005.factory.life"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":28,"accepted_sequence":27,"tick":266,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000011","intent_kind":"track.acquire","parameters":{"source_instance_id":"track.card.00000044"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":33,"accepted_sequence":32,"tick":289,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000012","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":135,"accepted_sequence":134,"tick":499,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000013","intent_kind":"card.queue","parameters":{"card_instance_id":"dbg.player.local.000002","target_binding":{"asset_cost":0,"binding_contract_id":"v074.map_target_binding.v1","binding_fingerprint":"e8c2d532ad06eef6e156ffe33b68125532fcef21e1d4c334212d9982d51b7fe7","binding_id":"binding.v074.e4730864171bb72afc331a73","card_definition_id":"starter.facility.market.life.rank_1","card_instance_id":"dbg.player.local.000002","expected_damage_revision":0,"expected_facility_generation":0,"expected_facility_id":"","expected_owner_id":"","expected_rank":0,"facility_action_mode":"BUILD_NEW","facility_type":"market","industry_id":"life","ruleset_id":"v0.7.4","schema_version":1,"selection_revision":0,"source_surface":"planet_map","target_region_id":"region.005","target_revision":1,"target_slot_generation":0,"target_slot_id":"slot.region.005.market.life"},"target_slot_id":"slot.region.005.market.life"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":140,"accepted_sequence":139,"tick":565,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000014","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":234,"accepted_sequence":233,"tick":772,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000015","intent_kind":"card.queue","parameters":{"card_instance_id":"dbg.player.local.000011","target_binding":{"asset_cost":0,"binding_contract_id":"v074.map_target_binding.v1","binding_fingerprint":"7b17c6ee87d05cddca266747198655688057dcf40c8358bfb99bd19168493146","binding_id":"binding.v074.702d1600fd2e0a97e9f41bc1","card_definition_id":"starter.facility.factory.shipping.rank_1","card_instance_id":"dbg.player.local.000011","expected_damage_revision":0,"expected_facility_generation":0,"expected_facility_id":"","expected_owner_id":"","expected_rank":0,"facility_action_mode":"BUILD_NEW","facility_type":"factory","industry_id":"shipping","ruleset_id":"v0.7.4","schema_version":1,"selection_revision":0,"source_surface":"planet_map","target_region_id":"region.000","target_revision":1,"target_slot_generation":0,"target_slot_id":"slot.region.000.factory.shipping"},"target_slot_id":"slot.region.000.factory.shipping"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":240,"accepted_sequence":239,"tick":878,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000016","intent_kind":"card.queue","parameters":{"card_instance_id":"dbg.player.local.000007","target_binding":{"asset_cost":0,"binding_contract_id":"v074.map_target_binding.v1","binding_fingerprint":"7f39fb1153a9c3ca74691fde39880c0b713378d649d4f3ea1f517e98a19d378d","binding_id":"binding.v074.9abb548f9de60177f13bf160","card_definition_id":"starter.facility.factory.technology.rank_1","card_instance_id":"dbg.player.local.000007","expected_damage_revision":0,"expected_facility_generation":0,"expected_facility_id":"","expected_owner_id":"","expected_rank":0,"facility_action_mode":"BUILD_NEW","facility_type":"factory","industry_id":"technology","ruleset_id":"v0.7.4","schema_version":1,"selection_revision":0,"source_surface":"planet_map","target_region_id":"region.009","target_revision":1,"target_slot_generation":0,"target_slot_id":"slot.region.009.factory.technology"},"target_slot_id":"slot.region.009.factory.technology"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":245,"accepted_sequence":244,"tick":939,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000017","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":348,"accepted_sequence":347,"tick":1146,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000020","intent_kind":"track.acquire","parameters":{"source_instance_id":"track.card.00000013"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":353,"accepted_sequence":352,"tick":1206,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000021","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":441,"accepted_sequence":440,"tick":1403,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000023","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":531,"accepted_sequence":530,"tick":1617,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000026","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":620,"accepted_sequence":619,"tick":1838,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000029","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":694,"accepted_sequence":698,"tick":2021,"source_transport_pending":true,"intent":{"intent_id":"intent.v075.sample.000030","intent_kind":"track.acquire","parameters":{"source_instance_id":"track.card.00000043"},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}},{"source_sequence":712,"accepted_sequence":711,"tick":2028,"source_transport_pending":false,"intent":{"intent_id":"intent.v075.sample.000032","intent_kind":"submission.lock","parameters":{},"ruleset_id":"v0.7.5","schema":"V075ApplicationIntentV1"}}]
const INPUT_PROVENANCE := {"source":"natural-macro-drain-profile-447/human-chain.json","sha256":"11F8347706E497C1AD53EC8B960B0557D7450959FB2DD1903A642D35C96198F2","count":18,"level":"Original accepted inputs, scripted actual Main authority admission replay; not natural GUI","original_pending_transport_replayed":false,"pending_transport_original_count":1,"original_identity_preserved":true}
const MAX_OUTPUT_BYTES := 268435456
const MAX_MANUAL_CALLS := 30000
const MAX_ADVANCE_TICKS := 4000
const BRANCH_WALL_LIMIT_MSEC := 420000
var atomic_diffs: Array[String] = []

func _atomic_same(a: Variant, b: Variant, path: String) -> bool:
 if typeof(a) != typeof(b):
  if atomic_diffs.size() < 32: atomic_diffs.append(path + ":TYPE")
  return false
 var equal: bool = true
 if a is Dictionary:
  if a.size() != b.size():
   if atomic_diffs.size() < 32: atomic_diffs.append(path + ":SIZE")
   equal = false
  for key: Variant in a:
   if not b.has(key):
    if atomic_diffs.size() < 32: atomic_diffs.append(path + ":MISSING:" + str(key))
    equal = false
   elif not _atomic_same(a[key], b[key], path + "." + str(key)):
    equal = false
 elif a is Array:
  if a.size() != b.size():
   if atomic_diffs.size() < 32: atomic_diffs.append(path + ":SIZE")
   equal = false
  for index: int in range(mini(a.size(), b.size())):
   if not _atomic_same(a[index], b[index], path + "[" + str(index) + "]"):
    equal = false
 elif a != b:
  if atomic_diffs.size() < 32: atomic_diffs.append(path + ":VALUE")
  equal = false
 return equal

func _atomic_quiet(flow: Node, owner: Node) -> bool:
 return int(flow.get("_v076_ai_pending_tick")) == 0 \
  and not bool(flow.call("_v076_projection_barrier_active")) \
  and not bool((flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)) \
  and not bool(owner.get("_v076_projection_flush_scheduled")) and not bool(owner.get("_projection_emit_pending"))

func _atomic_faults(flow: Node, kernel: Node, owner: Node) -> Dictionary:
 return {"consumer": flow.get("_v076_ai_pending_fault"), "projection": flow.get("_v076_projection_barrier_fault"),
  "kernel": kernel.get("_world_consumer_failure"), "plan": owner.call("v076_monster_production_result_plan_status")}

func _atomic_fault_free(flow: Node, kernel: Node, owner: Node) -> bool:
 var status: Dictionary = _atomic_faults(flow, kernel, owner)
 return str(status["consumer"]).is_empty() and str(status["projection"]).is_empty() and str(status["kernel"]).is_empty() \
  and not bool((status["plan"] as Dictionary).get("guard_blocked", false))

func _atomic_final_authority(flow: Node, owner: Node, kernel: Node) -> Dictionary:
 # Complete native checkpoints called once after ACK, never on worker polls.
 var authority: Dictionary = _test_complete_authority(owner)
 authority["combat_transaction_state"] = owner.call("_capture_combat_transaction_state")
 authority["final_readonly_full_state"] = _test_tail_readonly_state(owner)
 for field: String in ["_ai_submission_started", "_v076_last_committed_tick", "_processed_facility_damage_intents", "_facility_effect_commit_witness", "_facility_damage_bridge_state", "_facility_effect_attempt_count", "_facility_effect_replay_count", "_facility_effect_duplicate_commit_count", "_facility_effect_identity_collision_count", "_facility_effect_orphan_replay_count", "_combat_facility_damage_receipt_count", "_combat_facility_damage_fizzle_count", "_combat_autonomy_completed_batch_id", "_v076_monster_production_commit_count"]:
  authority[field] = _copy(owner.get(field))
 authority["kernel_complete_snapshot"] = kernel.call("capture_snapshot")
 authority["kernel_final_ack_contract"] = {"required": bool(kernel.get("_tick_consumer_ack_required")), "active": bool(kernel.get("_tick_consumer_active")), "pending": bool(kernel.get("_tick_consumer_pending")), "acknowledged": bool(kernel.get("_tick_consumer_acknowledged")), "owner_last_tick": int(owner.get("_v076_last_committed_tick"))}
 var adapter: Node = flow.get("_v076_production_adapter") as Node
 authority["monster_adapter_original_counters"] = {}
 for field: String in ["_monster_terminal_receipt_attempt_count", "_monster_terminal_receipt_commit_count", "_monster_consumer_failure_count"]:
  authority["monster_adapter_original_counters"][field] = _copy(adapter.get(field))
 var direct: Node = flow.get("_v076_private_direct_action_owner") as Node
 authority["private_direct_action_original_state"] = {}
 for field: String in ["_configured", "_submission_fingerprint_by_id", "_submitted_result_by_id", "_settlement_fingerprint_by_id", "_damage_settlement_by_id", "_intake_settlement_fingerprint_by_id", "_intake_settlement_result_by_id", "_intake_settlement_order", "_rejection_count", "_collision_count"]:
  authority["private_direct_action_original_state"][field] = _copy(direct.get(field))
 return authority

func _atomic_probe_intent(flow: Node, kind: String, suffix: String, parameters: Dictionary = {}) -> Dictionary:
 # Distinct legal client DTO identity, outside the equality branches.
 return flow.call("submit_intent", {"schema": "V075ApplicationIntentV1", "ruleset_id": "v0.7.5", "intent_id": "intent.atomic.probe." + suffix, "intent_kind": kind, "parameters": parameters}) as Dictionary

func _atomic_probe(flow: Node, owner: Node, kernel: Node) -> Dictionary:
 # Opt-in third branch: extra official rejections never filtered from parity.
 var tick: int = int(kernel.call("current_tick"))
 var before: PackedByteArray = owner.call("_v076_monster_result_plan_authority_packet")
 var before_status: Dictionary = owner.call("v076_monster_production_result_plan_status")
 var published: PackedByteArray = var_to_bytes(flow.get("_v076_last_published_snapshot"))
 var saved: Dictionary = _atomic_probe_intent(flow, "persistence.save", "save")
 var continued: Dictionary = _atomic_probe_intent(flow, "persistence.continue", "continue")
 for row: Dictionary in [saved, continued]:
  check(not bool(row.get("accepted", true)) and str(row.get("reason_code", "")) == "tick_consumer_pending", "actual Monster plan rejects save/continue at original pending barrier")
 var buffered: Dictionary = _atomic_probe_intent(flow, "submission.lock", "lock")
 check(bool(buffered.get("buffered", false)) and not buffered.has("accepted") and buffered.get("authority_committed") == false, "active plan input is unaccepted transport only")
 var canceled: Dictionary = _atomic_probe_intent(flow, "ui.pending_input.cancel", "cancel", {"intent_id": "intent.atomic.probe.lock"})
 check(not canceled.has("accepted") and canceled.get("authority_committed") == false, "cancel removes only unaccepted probe input")
 var wrong_close: Dictionary = owner.call("close_v076_monster_production_result_plan_for_shutdown", null) as Dictionary
 check(not bool(wrong_close.get("accepted", true)) and int(wrong_close.get("authority_writes", -1)) == 0, "unowned shutdown cannot clear active plan")
 check(owner.call("_v076_monster_result_plan_authority_packet") == before and var_to_bytes(owner.call("v076_monster_production_result_plan_status")) == var_to_bytes(before_status), "probe rejection preserves authority and owned lease")
 check(var_to_bytes(flow.call("local_snapshot")) == published and int(kernel.call("current_tick")) == tick, "active plan preserves complete player publication and original Tick")
 var checkpoint: Dictionary = kernel.call("capture_snapshot") as Dictionary
 check(not bool(checkpoint.get("accepted", true)) and str(checkpoint.get("reason", "")) == "tick_consumer_not_committed", "complete Kernel checkpoint blocked before ACK")
 return {"tick": tick, "save": saved, "continue": continued, "buffered": buffered, "cancel": canceled, "unowned_close": wrong_close, "kernel_capture": checkpoint}

func _atomic_capture(enabled: bool, probe: bool = false) -> Dictionary:
 OS.set_environment(ATOMIC_FLAG, "1" if enabled else "")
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
 var stopped_on_six: bool = false
 var deadline: int = Time.get_ticks_msec() + BRANCH_WALL_LIMIT_MSEC
 var stop_after_six: bool = OS.get_environment("V076_ATOMIC_PLAN_STOP_AFTER_SIX") == "1"
 while calls < MAX_MANUAL_CALLS and int(kernel.call("current_tick")) < MAX_ADVANCE_TICKS and Time.get_ticks_msec() < deadline:
  var quiet: bool = _atomic_quiet(flow, owner)
  var current: int = int(kernel.call("current_tick"))
  if quiet:
   while next_input < RECORDED_INPUTS.size() and int(RECORDED_INPUTS[next_input]["tick"]) == current:
    var recorded: Dictionary = RECORDED_INPUTS[next_input]
    # Entire original DTO including ID/target commitment; no repair or reissue.
    var original_intent: Dictionary = (recorded["intent"] as Dictionary).duplicate(true)
    var issued: Dictionary = flow.call("submit_intent", original_intent) as Dictionary
    decisions.append({"source_sequence": recorded["source_sequence"], "tick": current, "intent": original_intent, "result": issued})
    check(bool(issued.get("accepted", false)), "original replay accepted at tick " + str(current) + " " + str(original_intent["intent_kind"]))
    if not bool(issued.get("accepted", false)): break
    next_input += 1
   if next_input < RECORDED_INPUTS.size() and int(RECORDED_INPUTS[next_input]["tick"]) < current:
    check(false, "authority admission Tick skipped; no late catchup or target repair")
    break
   if str(owner.call("phase")) in ["settled", "failed"]:
    quiet_terminal = str(owner.call("phase")) == "settled"
    break
   if stop_after_six and next_input == RECORDED_INPUTS.size() and _atomic_six_receipt_count(receipts) > 0:
    stopped_on_six = true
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
  if bool(status.get("active", false)):
   active_steps += 1
   pending_tokens[token] = true
   if str(owner.call("phase")) == "settled": settled_active_steps += 1
   check(int(flow.get("_v076_ai_pending_tick")) == int(status.get("tick", -1)) and int(kernel.call("current_tick")) == int(status.get("tick", -1)), "actual private plan shares original Flow/Kernel pending Tick")
   check(not bool(status.get("writes_authority", true)), "worker status is readonly")
   if not lease_authority.has(token):
    lease_authority[token] = owner.call("_v076_monster_result_plan_authority_packet")
    lease_publication[token] = var_to_bytes(flow.get("_v076_last_published_snapshot"))
    var rejected_capture: Dictionary = kernel.call("capture_snapshot") as Dictionary
    check(not bool(rejected_capture.get("accepted", true)) and str(rejected_capture.get("reason", "")) == "tick_consumer_not_committed", "native complete checkpoint blocked during actual plan")
   elif token_before == token:
    check(owner.call("_v076_monster_result_plan_authority_packet") == lease_authority[token], "worker poll preserves full original facility/runtime/combat authority packet")
    check(var_to_bytes(flow.get("_v076_last_published_snapshot")) == lease_publication[token], "worker poll cannot publish partial facility result")
    frozen_poll_checks += 1
   if probe and probe_result.is_empty(): probe_result = _atomic_probe(flow, owner, kernel)
  var last: Dictionary = status.get("last_metrics", {}) as Dictionary
  if not last.is_empty():
   var key: String = str(last.get("tick", -1)) + ":" + str(last.get("movement_id", ""))
   if not metrics_seen.has(key):
    metrics_seen[key] = true
    metrics.append(last.duplicate(true))
    check(bool(last.get("accepted", false)) and bool(last.get("apply_taken_once", false)) and last.get("writes_authority_in_worker") == false, "Main-thread original consume takes actual worker output once without worker authority writes")
  await process_frame
 check(_atomic_fault_free(flow, kernel, owner), "no actual consumer/worker/publication fault")
 check(next_input == RECORDED_INPUTS.size(), "all 18 original legal inputs replayed at exact authority admission ticks")
 check(_atomic_quiet(flow, owner), "final original ACK and complete publication drain restored input")
 check(not bool((owner.call("v076_monster_production_result_plan_status") as Dictionary).get("active", true)), "no owned plan remains after completion")
 var kernel_final: Dictionary = kernel.call("capture_snapshot") as Dictionary
 check(bool(kernel_final.get("accepted", false)), "complete Kernel/RNG checkpoint accepted only after ACK")
 check(bool(kernel.get("_tick_consumer_ack_required")) and bool(kernel.get("_tick_consumer_acknowledged")) and not bool(kernel.get("_tick_consumer_active")) and not bool(kernel.get("_tick_consumer_pending")) and int(owner.get("_v076_last_committed_tick")) == int(kernel.call("current_tick")), "unique official consumer ACKs final Tick exactly")
 check(quiet_terminal if not stop_after_six else quiet_terminal or stopped_on_six, "original complete-round terminal, or explicitly requested actual six-intent bounded checkpoint")
 var six_count: int = _atomic_six_receipt_count(receipts)
 check(six_count > 0, "original public Monster trample and six consecutive facility damage cues delivered")
 var six_plans: int = 0
 for row: Dictionary in metrics:
  if int(row.get("facility_intent_count", -1)) == 6: six_plans += 1
 if enabled: check(six_plans > 0 and not pending_tokens.is_empty(), "ON admits and commits genuine six-intent native worker plan")
 else: check(metrics.is_empty() and pending_tokens.is_empty(), "OFF retains original sync facility boundary with Drain1")
 if probe: check(not probe_result.is_empty(), "opt-in barrier probes ran on actual active Monster plan")
 var result: Dictionary = {"enabled": enabled, "probe_branch": probe, "tick": kernel.call("current_tick"), "terminal_phase": owner.call("phase"), "complete_round_terminal": quiet_terminal, "stopped_after_six": stopped_on_six,
  "authority": _atomic_final_authority(flow, owner, kernel), "raw_receipts": receipts, "public_views": views, "public_view_process_metadata": metadata, "delivered_stream": stream, "decisions": decisions,
  "plan_metrics": metrics, "six_intent_public_receipts": six_count, "six_intent_plans": six_plans, "unique_plan_leases": pending_tokens.size(), "active_plan_steps": active_steps, "settled_active_plan_steps": settled_active_steps,
  "frozen_worker_poll_checks": frozen_poll_checks, "max_monster_commits_per_call": max_commit_delta, "movement_commits": int(owner.get("_v076_monster_production_commit_count")), "calls": calls,
  "cpu_total_usec": cpu_total, "cpu_max_call_usec": cpu_max, "fault_observation": _atomic_faults(flow, kernel, owner), "probe_result": probe_result}
 print("V076_MONSTER_ATOMIC_BRANCH|" + JSON.stringify(_atomic_branch_summary(result)))
 main.queue_free()
 for unused: int in range(4): await process_frame
 return result

func _atomic_six_receipt_count(rows: Array) -> int:
 # Genuine original public cues only, not a newly constructed production result.
 var count: int = 0
 var consecutive: int = 0
 var movement: String = ""
 for row: Dictionary in rows:
  if str(row.get("channel", "")) != "combat_cue": continue
  var cue: Dictionary = row.get("receipt", {}) as Dictionary
  var kind: String = str(cue.get("event_kind", ""))
  if kind == "monster_trample_resolved":
   movement = str((cue.get("public_payload", {}) as Dictionary).get("movement_id", ""))
   consecutive = 0
  elif kind == "facility_combat_damaged" and not movement.is_empty():
   consecutive += 1
   if consecutive == 6: count += 1
  else:
   movement = ""
   consecutive = 0
 return count

func _atomic_compare(off: Dictionary, on: Dictionary) -> Dictionary:
 for field: String in ["authority", "raw_receipts", "decisions"]:
  check(_atomic_same(off[field], on[field], field), "OFF/ON complete typed " + field + " equality")
 var off_proof: Dictionary = _atomic_branch_adapter_metadata(off, "OFF")
 var on_proof: Dictionary = _atomic_branch_adapter_metadata(on, "ON")
 var distinct: bool = bool(off_proof.get("valid", false)) and bool(on_proof.get("valid", false))
 check(distinct, "sole per-publication native adapter Object ID exception independently proven for every actual instance")
 var raw_views_equal: bool = var_to_bytes(off["public_views"]) == var_to_bytes(on["public_views"])
 var views_equal: bool = _atomic_same(_test_exact_public_views_without_adapter_id(off["public_views"]), _test_exact_public_views_without_adapter_id(on["public_views"]), "public_views_except_verified_native_id") if distinct else _atomic_same(off["public_views"], on["public_views"], "raw_public_views")
 check(views_equal, "complete typed public projections preserve all content except independently proven native adapter ID")
 var left: Array = (off["delivered_stream"] as Array).duplicate(true)
 var right: Array = (on["delivered_stream"] as Array).duplicate(true)
 if distinct:
  for branch: Array in [left, right]:
   for row: Dictionary in branch:
    if str(row.get("channel", "")) == "projection":
     ((row["payload"] as Dictionary)["map_player_read_model_identity"] as Dictionary).erase("adapter_instance_id")
 var stream_equal: bool = _atomic_same(left, right, "complete_cross_channel_FIFO")
 check(stream_equal, "complete original cross-channel receipt/projection delivery FIFO unchanged")
 return {"raw_public_views_byte_equal": raw_views_equal, "typed_public_views_equal_except_verified_id": views_equal, "cross_channel_FIFO_equal": stream_equal, "metadata_exception_applied": distinct,
  "sole_metadata_path": "projection.map_player_read_model_identity.adapter_instance_id", "off_native_metadata_proof": off_proof, "on_native_metadata_proof": on_proof}

func _atomic_identity_observation(flow: Node, view: Dictionary, index: int) -> Dictionary:
 # Existing exact native script/actual Owner._player_map_adapters proof, plus
 # the actual producer's complete identity. A native worker publishes a new
 # adapter for a later projection; scene-wide fixed Object ID is not a rule.
 var proof: Dictionary = _test_adapter_identity_observation(flow, view, index)
 proof["complete_native_identity_equal"] = false
 if not bool(proof.get("valid", false)): return proof
 var owner: Node = flow.get_node("V075RuntimeOwner")
 var adapter: RefCounted = (owner.get("_player_map_adapters") as Dictionary).get(view.get("viewer_id")) as RefCounted
 if adapter == null or adapter.get_script() != _test_native_map_adapter: return proof
 var actual: Dictionary = adapter.call("read_model_identity") as Dictionary
 proof["complete_native_identity_equal"] = var_to_bytes(actual) == var_to_bytes(view.get("map_player_read_model_identity"))
 proof["actual_native_identity"] = actual.duplicate(true)
 proof["valid"] = bool(proof["valid"]) and bool(proof["complete_native_identity_equal"])
 return proof

func _atomic_branch_adapter_metadata(branch: Dictionary, label: String) -> Dictionary:
 var views: Array = branch["public_views"] as Array
 var proofs: Array = branch["public_view_process_metadata"] as Array
 var complete: bool = not views.is_empty() and proofs.size() == views.size()
 var valid: bool = complete
 var actual_ids: Dictionary = {}
 var replacements: int = 0
 var previous: String = ""
 for index: int in range(mini(views.size(), proofs.size())):
  var proof: Dictionary = proofs[index] as Dictionary
  var identity: Dictionary = (views[index] as Dictionary).get("map_player_read_model_identity", {}) as Dictionary
  var row_valid: bool = int(proof.get("row_index", -1)) == index and bool(proof.get("valid", false)) and bool(proof.get("exact_native_script", false)) and bool(proof.get("complete_native_identity_equal", false)) \
   and typeof(proof.get("native_adapter_instance_id")) == TYPE_STRING and proof.get("snapshot_adapter_instance_id") == identity.get("adapter_instance_id") \
   and proof.get("snapshot_adapter_instance_id") == proof.get("native_adapter_instance_id") and var_to_bytes(proof.get("actual_native_identity")) == var_to_bytes(identity)
  valid = valid and row_valid
  var actual_id: String = str(proof.get("native_adapter_instance_id", ""))
  actual_ids[actual_id] = true
  if index > 0 and actual_id != previous: replacements += 1
  previous = actual_id
 check(complete, label + " native identity witness covers every original projection")
 check(valid, label + " every projection identity is complete/exact and belongs to its actual currently bound native producer")
 return {"valid": valid, "row_count": views.size(), "proof_count": proofs.size(), "unique_actual_native_ids": actual_ids.size(), "actual_producer_replacements": replacements,
  "scene_wide_fixed_instance_required": false, "proof_scope": "per publication actual bound exact native script/read_model_identity; only adapter_instance_id excluded from cross-scene semantic comparison"}

func _atomic_lossless_export(branch: Dictionary) -> Dictionary:
 # Each original payload stored once; exact typed references retain full FIFO.
 var exported: Dictionary = branch.duplicate(false)
 var encoded: Array = []
 var decoded: Array = []
 var views: Array = branch["public_views"] as Array
 var receipts: Array = branch["raw_receipts"] as Array
 var receipt_cursor: int = 0
 for original: Dictionary in branch["delivered_stream"] as Array:
  var row: Dictionary = original.duplicate(false)
  var collection: String = ""
  var index: int = -1
  if str(row.get("channel", "")) == "projection":
   var view_index: int = int(row.get("view_index", -1))
   if view_index >= 0 and view_index < views.size() and var_to_bytes(row.get("payload")) == var_to_bytes(views[view_index]):
    collection = "public_views"
    index = view_index
  else:
   for candidate: int in range(receipt_cursor, receipts.size()):
    if (receipts[candidate] as Dictionary).get("channel") == row.get("channel") and var_to_bytes((receipts[candidate] as Dictionary).get("receipt")) == var_to_bytes(row.get("payload")):
     collection = "raw_receipts"
     index = candidate
     receipt_cursor = candidate + 1
     break
  if index >= 0:
   row.erase("payload")
   row["payload_ref"] = {"collection": collection, "index": index}
   var restored: Dictionary = row.duplicate(false)
   restored.erase("payload_ref")
   restored["payload"] = views[index] if collection == "public_views" else (receipts[index] as Dictionary)["receipt"]
   check(var_to_bytes(restored) == var_to_bytes(original), "lossless typed FIFO reference restores every original field")
   decoded.append(restored)
  else: decoded.append(original)
  encoded.append(row)
 check(var_to_bytes(decoded) == var_to_bytes(branch["delivered_stream"]), "single stored stream decodes to original complete typed FIFO")
 exported["delivered_stream"] = encoded
 exported["stream_storage_codec"] = "V076LosslessTypedPayloadReferencesV1"
 return exported

func _atomic_typed_sha256(value: Variant) -> String:
 return _atomic_raw_sha256(var_to_bytes(value))

func _atomic_raw_sha256(bytes: PackedByteArray) -> String:
 var context: HashingContext = HashingContext.new()
 if context.start(HashingContext.HASH_SHA256) != OK: return ""
 if context.update(bytes) != OK: return ""
 return context.finish().hex_encode()

func _atomic_encode_typed_evidence(result: Dictionary) -> Dictionary:
 # Only a storage codec. No projection/receipt/authority field is dropped.
 var original: PackedByteArray = var_to_bytes(result)
 var digest: String = _atomic_raw_sha256(original)
 var codec: int = FileAccess.COMPRESSION_ZSTD
 var packed: PackedByteArray = original.compress(codec)
 check(not packed.is_empty() and not digest.is_empty(), "native ZSTD compresses complete original typed evidence")
 var decoded: PackedByteArray = packed.decompress(original.size(), codec)
 var lossless: bool = decoded == original and _atomic_raw_sha256(decoded) == digest
 check(lossless, "native ZSTD decompression preserves every original typed byte and SHA256 before admission")
 var envelope: Dictionary = {"schema": "V076MonsterAtomicPlanTypedZstdV1", "compression_name": "ZSTD", "compression_mode": codec, "uncompressed_size": original.size(),
  "uncompressed_sha256": digest, "payload_variant_codec": "GodotVariantBinaryV1", "decoded_stream_codec": "V076LosslessTypedPayloadReferencesV1", "payload": packed}
 var encoded: PackedByteArray = var_to_bytes(envelope)
 var restored_envelope: Variant = bytes_to_var(encoded)
 check(restored_envelope is Dictionary and var_to_bytes(restored_envelope) == var_to_bytes(envelope), "complete typed envelope roundtrip preserves codec/size/SHA and packed payload")
 return {"bytes": encoded, "codec_lossless": lossless, "uncompressed_bytes": original.size(), "compressed_payload_bytes": packed.size(), "stored_envelope_bytes": encoded.size(), "uncompressed_sha256": digest,
  "compression_mode": codec, "compression_name": "ZSTD"}

func _atomic_branch_summary(branch: Dictionary) -> Dictionary:
 return {"enabled": branch.get("enabled", false), "probe_branch": branch.get("probe_branch", false), "tick": branch.get("tick", -1), "terminal_phase": branch.get("terminal_phase", ""), "complete_round_terminal": branch.get("complete_round_terminal", false), "stopped_after_six": branch.get("stopped_after_six", false),
  "raw_receipts": (branch.get("raw_receipts", []) as Array).size(), "public_views": (branch.get("public_views", []) as Array).size(), "delivered_stream": (branch.get("delivered_stream", []) as Array).size(), "replayed_inputs": (branch.get("decisions", []) as Array).size(),
  "authority_typed_sha256": _atomic_typed_sha256(branch.get("authority", {})), "plan_metrics": branch.get("plan_metrics", []), "six_intent_public_receipts": branch.get("six_intent_public_receipts", 0), "six_intent_plans": branch.get("six_intent_plans", 0), "unique_plan_leases": branch.get("unique_plan_leases", 0), "active_plan_steps": branch.get("active_plan_steps", 0), "settled_active_plan_steps": branch.get("settled_active_plan_steps", 0), "frozen_worker_poll_checks": branch.get("frozen_worker_poll_checks", 0), "movement_commits": branch.get("movement_commits", 0), "calls": branch.get("calls", 0), "cpu_total_usec": branch.get("cpu_total_usec", 0), "cpu_max_call_usec": branch.get("cpu_max_call_usec", 0)}

func run() -> void:
 for path: String in SOURCE_BINDINGS:
  check(FileAccess.get_sha256(path).to_upper() == str(SOURCE_BINDINGS[path]), "physical final selected source binding " + path)
 if not failures.is_empty():
  print("V076_MONSTER_ATOMIC_PAIRED|status=FAIL_SOURCE_BINDING|failures=" + JSON.stringify(failures))
  quit(1)
  return
 var output: String = OS.get_environment("V076_ATOMIC_PLAN_PAIRED_OUTPUT_DIR").replace("\\", "/").trim_suffix("/")
 check(output.begins_with("E:/SpaceSyndicateData/evidence/") and not output.contains("../") and not output.contains("/./"), "explicit guarded E evidence directory required")
 if not failures.is_empty():
  quit(1)
  return
 var saved_flags: Dictionary = {ATOMIC_FLAG: OS.get_environment(ATOMIC_FLAG)}
 for flag: String in FIXED_FLAGS:
  saved_flags[flag] = OS.get_environment(flag)
  OS.set_environment(flag, "1")
 saved_flags[ISOLATED_PRIVATE_SKILL_FLAG] = OS.get_environment(ISOLATED_PRIVATE_SKILL_FLAG)
 OS.set_environment(ISOLATED_PRIVATE_SKILL_FLAG, "0")
 var off: Dictionary = await _atomic_capture(false)
 var on: Dictionary = await _atomic_capture(true)
 var comparison: Dictionary = _atomic_compare(off, on)
 var probes: Dictionary = {}
 if OS.get_environment("V076_ATOMIC_PLAN_REGRESSION_PROBES") == "1": probes = await _atomic_capture(true, true)
 for flag: String in saved_flags: OS.set_environment(flag, str(saved_flags[flag]))
 var coverage: Dictionary = {"actual_native_six_intent_plan": int(on.get("six_intent_plans", 0)) > 0, "one_take_original_consume": not (on.get("plan_metrics", []) as Array).is_empty(), "final_ACK_input_recovery": _atomic_final_ack_from_branch(off) and _atomic_final_ack_from_branch(on),
  "input_save_continue_unowned_close": "OBSERVED_SEPARATE_REAL_PLAN_PROBE_BRANCH" if not (probes.get("probe_result", {}) as Dictionary).is_empty() else "UNCOVERED_OPTIONAL_THIRD_BRANCH_DISABLED",
  "second_intent_failure_audit_rollback": "UNCOVERED_NO_NATURAL_FAILURE_FORCED", "active_unowned_result_reentry": "UNCOVERED_NO_PRODUCTION_RESULT_FORGED", "owned_shutdown_while_worker_active": "UNCOVERED_NO_ACTIVE_GAME_TEARDOWN_FORCED",
  "settled_phase_continuation": "OBSERVED" if int(on.get("settled_active_plan_steps", 0)) > 0 else "UNCOVERED_NO_PHASE_INJECTION",
  "complete_major_round_terminal": bool(off.get("complete_round_terminal", false)) and bool(on.get("complete_round_terminal", false))}
 var result: Dictionary = {"schema": "V076MonsterAtomicPlanActualMainPairedV1", "scope": "actual Main scripted legal replay; not natural GUI, visual or FPS acceptance", "input_provenance": INPUT_PROVENANCE, "fixed_flags": FIXED_FLAGS, "comparison": comparison, "coverage": coverage, "diffs": atomic_diffs,
  "off": _atomic_lossless_export(off), "on": _atomic_lossless_export(on), "probes": _atomic_lossless_export(probes) if not probes.is_empty() else {}, "checks": checks, "failures": failures}
 var encoded: Dictionary = _atomic_encode_typed_evidence(result)
 var typed_bytes: PackedByteArray = encoded["bytes"] as PackedByteArray
 var summary: Dictionary = {"schema": "V076MonsterAtomicPlanActualMainPairedSummaryV1", "status": "PASS_WITH_EXPLICIT_UNCOVERED_NEGATIVE_CASES" if failures.is_empty() else "FAIL", "checks": checks, "failures": failures, "diffs": atomic_diffs, "scope": result["scope"], "natural_gameplay": false, "visual_acceptance": false, "performance_acceptance": false,
  "off": _atomic_branch_summary(off), "on": _atomic_branch_summary(on), "probes": _atomic_branch_summary(probes) if not probes.is_empty() else {}, "comparison": comparison, "coverage": coverage,
  "timing_contract": "admission and worker separate; ready_resume includes nested main_original_commit, never sum them; manual-call CPU includes harness/UI and is not FPS evidence",
  "raw_typed_artifact": "monster-atomic-plan-paired.typed.bin", "raw_typed_codec": "Godot store_var V076MonsterAtomicPlanTypedZstdV1 envelope, decoded V076LosslessTypedPayloadReferencesV1",
  "uncompressed_typed_bytes": encoded["uncompressed_bytes"], "compressed_payload_bytes": encoded["compressed_payload_bytes"], "typed_payload_bytes": typed_bytes.size(), "uncompressed_typed_sha256": encoded["uncompressed_sha256"], "compression_mode": encoded["compression_mode"], "compression_name": encoded["compression_name"], "codec_lossless_before_write": encoded["codec_lossless"], "budget_bytes": MAX_OUTPUT_BYTES}
 var summary_text: String = JSON.stringify(summary, "\t")
 var within_budget: bool = typed_bytes.size() + summary_text.to_utf8_buffer().size() + 4 + 1048576 <= MAX_OUTPUT_BYTES
 check(within_budget, "single typed artifact plus bounded summary within declared 0.25GiB including 1MiB log allowance")
 if within_budget and bool(encoded["codec_lossless"]):
  var directory_error: Error = DirAccess.make_dir_recursive_absolute(output)
  check(directory_error == OK, "guarded E evidence directory created")
  var typed_file: FileAccess = FileAccess.open(output.path_join("monster-atomic-plan-paired.typed.bin"), FileAccess.WRITE)
  check(typed_file != null, "single typed evidence file writable")
  if typed_file != null:
   typed_file.store_32(typed_bytes.size())
   typed_file.store_buffer(typed_bytes)
   typed_file.close()
  summary["checks"] = checks
  summary["failures"] = failures
  summary["status"] = "PASS_WITH_EXPLICIT_UNCOVERED_NEGATIVE_CASES" if failures.is_empty() else "FAIL"
  var summary_file: FileAccess = FileAccess.open(output.path_join("monster-atomic-plan-paired-summary.json"), FileAccess.WRITE)
  check(summary_file != null, "bounded JSON summary writable")
  if summary_file != null:
   summary_file.store_string(JSON.stringify(summary, "\t"))
   summary_file.close()
 print("V076_MONSTER_ATOMIC_PAIRED|status=%s|checks=%d|off_tick=%d|on_tick=%d|six_plans=%d|typed_bytes=%d|failures=%s|diffs=%s" % ["PASS_WITH_EXPLICIT_UNCOVERED_NEGATIVE_CASES" if failures.is_empty() else "FAIL", checks, int(off.get("tick", -1)), int(on.get("tick", -1)), int(on.get("six_intent_plans", 0)), typed_bytes.size(), JSON.stringify(failures), JSON.stringify(atomic_diffs)])
 quit(0 if failures.is_empty() else 1)

func _atomic_final_ack_from_branch(branch: Dictionary) -> bool:
 var contract: Dictionary = (branch.get("authority", {}) as Dictionary).get("kernel_final_ack_contract", {}) as Dictionary
 return bool(contract.get("required", false)) and bool(contract.get("acknowledged", false)) and not bool(contract.get("active", true)) and not bool(contract.get("pending", true)) and int(contract.get("owner_last_tick", -2)) == int(branch.get("tick", -1))

func _atomic_identity_codec_preflight_capture(enabled: bool) -> Dictionary:
 # Small authored-Main prefix only. No terminal/six-intent coverage claimed.
 OS.set_environment(ATOMIC_FLAG, "1" if enabled else "")
 var main: Node = MainScene.instantiate()
 var flow: Node = main.get_node("V075RuntimeComposition")
 flow.process_mode = Node.PROCESS_MODE_DISABLED
 root.add_child(main)
 for frame: int in range(4): await process_frame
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
 check(bool(intent(flow, "new_game.start", {"player_count": 8, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}).get("accepted", false)), "short actual Main official seeded genesis")
 for frame: int in range(4): await process_frame
 for node: Node in main.find_children("CoachSkipAll", "Button", true, false):
  var button: Button = node as Button
  if button.is_visible_in_tree() and not button.disabled: button.emit_signal("pressed")
 for frame: int in range(6): await process_frame
 var menu: Node = main.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
 if menu != null and menu.has_method("close_to_table"): check(bool(menu.call("close_to_table")), "short original menu release")
 check(bool(intent(flow, "ui.pacing.set", {"multiplier": 1}).get("accepted", false)), "short existing 1x pace")
 for frame: int in range(3): await process_frame
 var owner: Node = flow.get_node("V075RuntimeOwner")
 var kernel: Node = flow.get_node("V076DeterministicKernel")
 check(int(kernel.call("current_tick")) == 0 and owner.get("_v076_projection_port") == flow and owner.get("_v076_time_kernel") == kernel, "short exact actual native source binding")
 var decisions: Array = []
 var acquired: bool = false
 var calls: int = 0
 var deadline: int = Time.get_ticks_msec() + 90000
 while calls < 3000 and Time.get_ticks_msec() < deadline:
  var quiet: bool = _atomic_quiet(flow, owner)
  var tick: int = int(kernel.call("current_tick"))
  if quiet and tick == 8 and not acquired:
   var original: Dictionary = (RECORDED_INPUTS[0]["intent"] as Dictionary).duplicate(true)
   var result: Dictionary = flow.call("submit_intent", original) as Dictionary
   check(bool(result.get("accepted", false)), "short original legal first Monster purchase at tick8")
   decisions.append({"source_sequence": RECORDED_INPUTS[0]["source_sequence"], "tick": tick, "intent": original, "result": result})
   acquired = bool(result.get("accepted", false))
  if quiet and tick >= 64: break
  if not _atomic_fault_free(flow, kernel, owner): break
  var quantum: int = int(kernel.call("next_tick_elapsed_input_us")) if quiet else 0
  flow.call("_process", float(quantum) / 1000000.0 if quiet else 0.0)
  calls += 1
  await process_frame
 check(_atomic_fault_free(flow, kernel, owner) and _atomic_quiet(flow, owner) and int(kernel.call("current_tick")) == 64 and acquired, "short legal prefix reaches exact tick64 after full ACK/publication")
 check(bool((kernel.call("capture_snapshot") as Dictionary).get("accepted", false)), "short full native export after ACK")
 var captured: Dictionary = {"enabled": enabled, "tick": kernel.call("current_tick"), "terminal_phase": owner.call("phase"), "complete_round_terminal": false,
  "authority": _atomic_final_authority(flow, owner, kernel), "raw_receipts": receipts, "public_views": views, "public_view_process_metadata": metadata, "delivered_stream": stream, "decisions": decisions,
  "calls": calls, "codec_preflight_only": true}
 main.queue_free()
 for frame: int in range(4): await process_frame
 return captured

func _atomic_identity_codec_preflight_run() -> void:
 for path: String in SOURCE_BINDINGS:
  check(FileAccess.get_sha256(path).to_upper() == str(SOURCE_BINDINGS[path]), "short exact selected physical source " + path)
 if not failures.is_empty():
  print("V076_MONSTER_ATOMIC_IDENTITY_CODEC_PREFLIGHT|status=FAIL_SOURCE_BINDING|failures=" + JSON.stringify(failures))
  quit(1)
  return
 var output: String = OS.get_environment("V076_ATOMIC_PLAN_PAIRED_OUTPUT_DIR").replace("\\", "/").trim_suffix("/")
 check(output.begins_with("E:/SpaceSyndicateData/evidence/") and not output.contains("../") and not output.contains("/./"), "short guarded E output required")
 if not failures.is_empty():
  quit(1)
  return
 var saved: Dictionary = {ATOMIC_FLAG: OS.get_environment(ATOMIC_FLAG)}
 for flag: String in FIXED_FLAGS:
  saved[flag] = OS.get_environment(flag)
  OS.set_environment(flag, "1")
 saved[ISOLATED_PRIVATE_SKILL_FLAG] = OS.get_environment(ISOLATED_PRIVATE_SKILL_FLAG)
 OS.set_environment(ISOLATED_PRIVATE_SKILL_FLAG, "0")
 var off: Dictionary = await _atomic_identity_codec_preflight_capture(false)
 var on: Dictionary = await _atomic_identity_codec_preflight_capture(true)
 var comparison: Dictionary = _atomic_compare(off, on)
 check(int((comparison["off_native_metadata_proof"] as Dictionary).get("actual_producer_replacements", 0)) > 0 and int((comparison["on_native_metadata_proof"] as Dictionary).get("actual_producer_replacements", 0)) > 0, "short test actually observes native producer replacement; no fixed-ID assumption")
 var result: Dictionary = {"schema": "V076MonsterAtomicIdentityCodecPreflightV1", "scope": "actual native Main first64 ticks and legal purchase; identity and codec regression only", "comparison": comparison,
  "off": _atomic_lossless_export(off), "on": _atomic_lossless_export(on), "checks": checks, "failures": failures, "diffs": atomic_diffs,
  "six_intent_combat_covered": false, "complete_round_terminal_covered": false, "natural_gameplay": false, "performance_acceptance": false}
 var encoded: Dictionary = _atomic_encode_typed_evidence(result)
 var typed_bytes: PackedByteArray = encoded["bytes"] as PackedByteArray
 var summary: Dictionary = {"schema": "V076MonsterAtomicIdentityCodecPreflightSummaryV1", "scope": result["scope"], "comparison": comparison, "checks": checks, "failures": failures, "diffs": atomic_diffs,
  "off": _atomic_branch_summary(off), "on": _atomic_branch_summary(on), "uncompressed_bytes": encoded["uncompressed_bytes"], "stored_envelope_bytes": typed_bytes.size(), "compressed_payload_bytes": encoded["compressed_payload_bytes"],
  "uncompressed_sha256": encoded["uncompressed_sha256"], "compression_name": encoded["compression_name"], "compression_mode": encoded["compression_mode"], "codec_lossless_before_write": encoded["codec_lossless"], "budget_bytes": MAX_OUTPUT_BYTES,
  "raw_typed_artifact": "monster-atomic-identity-codec-preflight.typed.bin", "container_schema": "V076MonsterAtomicPlanTypedZstdV1", "six_intent_combat_covered": false, "complete_round_terminal_covered": false, "natural_gameplay": false, "visual_acceptance": false, "performance_acceptance": false}
 var within_budget: bool = typed_bytes.size() + JSON.stringify(summary).to_utf8_buffer().size() + 4 + 1048576 <= MAX_OUTPUT_BYTES
 check(within_budget, "short exact compressed envelope+summary+log allowance within0.25GiB")
 if within_budget and bool(encoded["codec_lossless"]):
  check(DirAccess.make_dir_recursive_absolute(output) == OK, "short guarded E directory writable")
  var file: FileAccess = FileAccess.open(output.path_join("monster-atomic-identity-codec-preflight.typed.bin"), FileAccess.WRITE)
  check(file != null, "short single typed compressed artifact writable")
  if file != null:
   file.store_32(typed_bytes.size())
   file.store_buffer(typed_bytes)
   file.close()
  # Read back the ACTUAL saved native container and decode, not just RAM codec.
  var readback: FileAccess = FileAccess.open(output.path_join("monster-atomic-identity-codec-preflight.typed.bin"), FileAccess.READ)
  check(readback != null, "short actual compressed file readback available")
  if readback != null:
   var envelope: Variant = readback.get_var()
   readback.close()
   var restored: PackedByteArray = (envelope["payload"] as PackedByteArray).decompress(int(envelope["uncompressed_size"]), int(envelope["compression_mode"]))
   check(_atomic_raw_sha256(restored) == str(envelope["uncompressed_sha256"]) and var_to_bytes(bytes_to_var(restored)) == var_to_bytes(result), "short file readback reconstructs COMPLETE original typed authority/receipt/projection/FIFO result")
  summary["checks"] = checks
  summary["failures"] = failures
  summary["status"] = "PASS" if failures.is_empty() else "FAIL"
  var summary_file: FileAccess = FileAccess.open(output.path_join("monster-atomic-identity-codec-preflight-summary.json"), FileAccess.WRITE)
  check(summary_file != null, "short bounded summary writable")
  if summary_file != null:
   summary_file.store_string(JSON.stringify(summary, "\t"))
   summary_file.close()
 for flag: String in saved: OS.set_environment(flag, str(saved[flag]))
 print("V076_MONSTER_ATOMIC_IDENTITY_CODEC_PREFLIGHT|status=%s|checks=%d|uncompressed_bytes=%d|stored_bytes=%d|failures=%s|diffs=%s" % ["PASS" if failures.is_empty() else "FAIL", checks, int(encoded["uncompressed_bytes"]), typed_bytes.size(), JSON.stringify(failures), JSON.stringify(atomic_diffs)])
 quit(0 if failures.is_empty() else 1)
