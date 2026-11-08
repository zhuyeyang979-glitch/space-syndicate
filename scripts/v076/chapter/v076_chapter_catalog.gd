extends RefCounted
class_name V076ChapterCatalog

const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const CardRegistry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const CommodityTeachingPool := preload("res://scripts/v076/chapter/v076_chapter_commodity_supply_profile.gd")
const WarehousePressurePreset := preload("res://scripts/v076/chapter/v076_chapter_warehouse_pressure_preset.gd")
const CATALOG_ID := "v076.chapter.catalog.v1"
const FIRST_CHAPTER_ID := "chapter.01.first_starter_facility"
const SECOND_CHAPTER_ID := "chapter.02.normal_paid_facility"
const THIRD_CHAPTER_ID := "chapter.03.twin_monster_families"
const FOURTH_CHAPTER_ID := "chapter.04.first_military_assault"
const FIFTH_CHAPTER_ID := "chapter.05.economy_monster_frontier"
const TWIN_MONSTER_ROLE_ID := "role.22.twin_monster_stable_alliance"
const START_CONTRACT_SCHEMA := "V076ChapterStartContractV1"


static func chapter_ids() -> Array[String]:
	return [FIRST_CHAPTER_ID, SECOND_CHAPTER_ID, THIRD_CHAPTER_ID, FOURTH_CHAPTER_ID, FIFTH_CHAPTER_ID]


static func variants(chapter_id: String) -> Array[Dictionary]:
	return WarehousePressurePreset.public_variants(chapter_id)


static func definition(chapter_id: String, variant_id: String = "") -> Dictionary:
	if not variant_id.is_empty():
		if chapter_id != SECOND_CHAPTER_ID or variant_id != WarehousePressurePreset.VARIANT_ID:
			return {}
		var practice := _second_definition()
		practice["variant_id"] = variant_id
		practice["title"] = "第二章：错峰仓储练习"
		practice["description"] = "固定供牌练习：先保留同款商品，增加生产，再延后安装需求。仓库按策略选择；练习不记录章节完成。"
		var parameters := practice["game_parameters"] as Dictionary
		parameters["seed"] = WarehousePressurePreset.SEED
		parameters["map_seed"] = WarehousePressurePreset.MAP_SEED
		(practice["setup_declaration"] as Dictionary)["practice_scenario"] = WarehousePressurePreset.declaration()
		return practice
	if chapter_id == FIFTH_CHAPTER_ID:
		return _fifth_definition()
	if chapter_id == FOURTH_CHAPTER_ID:
		return _fourth_definition()
	if chapter_id == THIRD_CHAPTER_ID:
		return _third_definition()
	if chapter_id == SECOND_CHAPTER_ID:
		return _second_definition()
	if chapter_id != FIRST_CHAPTER_ID:
		return {}
	return {
		"schema": "V076ChapterDefinitionV1",
		"catalog_id": CATALOG_ID,
		"chapter_id": FIRST_CHAPTER_ID,
		"chapter_revision": 1,
		"title": "第一章：从零建造",
		"description": "用原生零成本 Starter 建成一座设施，完成本批结算。",
		"prerequisite_chapter_ids": [],
		"game_parameters": {
			"player_count": 4, "seed": 900626424, "map_seed": 900626424,
			"region_count": 6, "geography_complexity": "SIMPLE",
			"land_ocean_profile": "BALANCED",
		},
		"setup_declaration": {
			"card_pool": {
				"policy": "inherit_registered_v075_supply",
				"open_domains": ["facility", "monster", "military", "commodity"],
				"custom_filter_applied": false,
			},
			"roles": {"policy": "runtime_default_no_role_bonus", "assigned_role_ids": []},
			"initial_assets": {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0},
			"initial_facilities": [],
			"initial_dbg": {"policy": "registered_starter_default", "starter_card_count": 12, "hand_limit": 5, "specified_hand": false},
			"initial_cash": {"policy": "runtime_default", "credits_per_player": 24},
			"ai": {"policy": "runtime_default_v075", "seat_count": 3, "custom_weights_applied": false, "disabled_seats": []},
			"map_topology": {"policy": "generated_v074_from_request", "custom_adjacency_applied": false, "initial_sun_override_applied": false},
		},
		"objective_spec": {
			"objective_id": "starter_facility_committed",
			"minimum_committed_actions": 1,
			"allowed_facility_types": ["factory", "market"],
			"allowed_industry_ids": ["life", "energy", "industry", "technology", "commerce", "shipping"],
			"required_origin_class": "starter_bootstrap",
			"required_asset_cost": 0,
			"required_action_mode": "BUILD_NEW",
			"completion_boundary": "full_public_batch_resolved",
		},
		"victory_declaration": {"chapter_goal": "starter_facility_committed", "match_victory_policy": "unchanged_runtime_default", "global_threshold_override_applied": false},
		"unlock_spec": {"completed_flag": FIRST_CHAPTER_ID, "chapter_ids": [], "role_ids": []},
	}


static func field_support_report() -> Array[Dictionary]:
	# These describe the actual existing Main/Owner baseline. A declaration is
	# never evidence that a new genesis consumer or a gameplay modifier exists.
	return [
		{"field": "player_count", "support": "supported", "allowed": [3, 4, 5, 6, 7, 8], "unsupported": [2]},
		{"field": "seed", "support": "supported", "effect": "match track and owner-bound Starter RNG"},
		{"field": "map_seed", "support": "supported", "effect": "explicit generated map seed, separate from match seed"},
		{"field": "region_count", "support": "supported", "minimum": 6, "maximum": 30},
		{"field": "geography_complexity", "support": "supported", "allowed": ["SIMPLE", "STANDARD", "COMPLEX"]},
		{"field": "land_ocean_profile", "support": "supported", "allowed": ["CONTINENTAL", "BALANCED", "ARCHIPELAGO"]},
		{"field": "card_pool", "support": "supported_default_only", "default": "registered_v075_supply", "custom_filter": "requires_owner_genesis_consumer"},
		{"field": "roles", "support": "supported_default_only", "default": "no_role_bonus", "custom_roles": "requires_owner_genesis_binding", "art_prompts_are_gameplay_rules": false},
		{"field": "initial_assets", "support": "supported_default_only", "default": "six_colors_zero", "nonzero_override": "requires_owner_genesis_consumer"},
		{"field": "initial_cash", "support": "supported_default_only", "default": 24, "custom_override": "requires_owner_genesis_consumer"},
		{"field": "initial_facilities", "support": "supported_default_only", "default": "empty_slots", "prebuilt_or_damaged": "requires_owner_genesis_consumer"},
		{"field": "initial_dbg", "support": "supported_default_only", "default": "12_registered_starter_draw_5", "custom_deck_or_hand": "requires_owner_genesis_consumer"},
		{"field": "ai", "support": "supported_default_only", "default": "one_human_remaining_default_ai", "custom_weights_or_disable": "requires_owner_genesis_consumer"},
		{"field": "map_topology", "support": "supported_default_only", "default": "generated_from_request", "custom_terrain_adjacency_or_sun": "requires_map_genesis_consumer"},
		{"field": "chapter_goal", "support": "requires_main_owner_observer_wiring", "adapter_changes_gameplay_rules": false},
		{"field": "unlock_spec", "support": "requires_main_local_progress_wiring", "default": "explicit_empty_unlock_lists"},
		{"field": "match_victory", "support": "supported_default_only", "default": "unchanged_runtime_default", "global_threshold_override": "not_requested"},
	]


static func start_contract(chapter_id: String, variant_id: String = "") -> Dictionary:
	var chapter := definition(chapter_id, variant_id)
	if chapter.is_empty():
		return {}
	var result := {
		"schema": START_CONTRACT_SCHEMA,
		"catalog_id": CATALOG_ID,
		"chapter_id": chapter_id,
		"chapter_revision": int(chapter.get("chapter_revision", 0)),
		"chapter_fingerprint": Identity.canonical_sha256(chapter),
		"game_parameters": (chapter.get("game_parameters", {}) as Dictionary).duplicate(true),
		"setup_declaration": (chapter.get("setup_declaration", {}) as Dictionary).duplicate(true),
		"objective_spec": (chapter.get("objective_spec", {}) as Dictionary).duplicate(true),
		"unlock_spec": (chapter.get("unlock_spec", {}) as Dictionary).duplicate(true),
		"match_victory_policy": "unchanged_runtime_default",
		"contract_fingerprint": "",
	}
	if chapter_id in [SECOND_CHAPTER_ID, THIRD_CHAPTER_ID, FOURTH_CHAPTER_ID, FIFTH_CHAPTER_ID]:
		# RuntimeOwner consumes only this sealed chapter-local policy. Standard
		# games and chapter 1 retain their original sample victory boundary.
		result["match_victory_policy"] = "chapter_goal_only"
	if not variant_id.is_empty():
		result["variant_id"] = variant_id
	result.erase("contract_fingerprint")
	result["contract_fingerprint"] = Identity.canonical_sha256(result)
	return result


static func validate_start_contract(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {"valid": false, "reason_code": "chapter_contract_not_dictionary"}
	var provided := value as Dictionary
	if provided.has("variant_id") and typeof(provided["variant_id"]) != TYPE_STRING:
		return {"valid": false, "reason_code": "chapter_variant_type_invalid"}
	var expected := start_contract(str(provided.get("chapter_id", "")), str(provided.get("variant_id", "")))
	if expected.is_empty():
		return {"valid": false, "reason_code": "chapter_id_unknown"}
	if provided != expected:
		return {"valid": false, "reason_code": "chapter_contract_not_catalog_definition"}
	return {"valid": true, "reason_code": "chapter_contract_valid"}


static func starter_definition_allowed(definition_id: String) -> bool:
	var card := CardRegistry.definition(definition_id)
	return not card.is_empty() \
		and str(card.get("origin_class", "")) == "starter_bootstrap" \
		and str(card.get("card_type", "")) in ["factory", "market"] \
		and int(card.get("primary_asset_cost", -1)) == 0


static func _second_definition() -> Dictionary:
	# Preserve the first chapter's entire definition and fingerprint. Unlocking
	# this new chapter is a prerequisite check, not a retroactive first reward.
	var chapter := definition(FIRST_CHAPTER_ID)
	chapter["chapter_id"] = SECOND_CHAPTER_ID
	chapter["chapter_revision"] = 3
	chapter["title"] = "第二章：购买与资源建造"
	chapter["description"] = "从零资源起步，本章每种颜色只开放一种商品。先领取同商品的生产与需求卡，为同色工厂和市场配置产销，再购买普通设施卡，经正常抽牌后支付资源并建成。本章以教学目标完成为结束条件。"
	(chapter["setup_declaration"] as Dictionary)["card_pool"] = CommodityTeachingPool.declaration()
	chapter["prerequisite_chapter_ids"] = [FIRST_CHAPTER_ID]
	chapter["objective_spec"] = {
		"objective_id": "normal_paid_facility_committed",
		"minimum_committed_actions": 1,
		"allowed_facility_types": ["factory", "market", "warehouse"],
		"allowed_industry_ids": ["life", "energy", "industry", "technology", "commerce", "shipping"],
		"required_origin_class": "standard",
		"required_asset_cost": 1,
		"required_action_mode": "BUILD_NEW",
		"required_acquisition_route": "committed_track_purchase_to_personal_discard",
		"required_source_card_rank": 1,
		"completion_boundary": "full_public_batch_resolved",
	}
	# Provisional chapter-only pacing correction: Starter preparation must not
	# terminate this lesson at the sample facility-progress threshold before
	# real goods sales and the unchanged paid-card lifecycle can occur.
	chapter["victory_declaration"] = {"chapter_goal": "normal_paid_facility_committed", "match_victory_policy": "chapter_goal_only", "global_threshold_override_applied": false, "runtime_policy_consumer_applied": true}
	chapter["unlock_spec"] = {"completed_flag": SECOND_CHAPTER_ID, "chapter_ids": [], "role_ids": []}
	return chapter


static func _third_definition() -> Dictionary:
	# Candidate definition only. Adding this record cannot implement an Owner
	# genesis capability, a two-monster observer, or a goal-only victory policy.
	# Keep the first and second dictionaries/contract fingerprints unchanged.
	var chapter := definition(FIRST_CHAPTER_ID)
	chapter["chapter_id"] = THIRD_CHAPTER_ID
	chapter["title"] = "第三章：孪星兽栏"
	chapter["description"] = "购入并抽回不同家族的怪兽卡，支付资源部署，让本人同时拥有两只活跃怪兽。"
	chapter["prerequisite_chapter_ids"] = [SECOND_CHAPTER_ID]
	chapter["game_parameters"] = {
		"player_count": 4, "seed": 900626425, "map_seed": 900626424,
		"region_count": 12, "geography_complexity": "STANDARD",
		"land_ocean_profile": "BALANCED",
	}
	var setup := chapter.get("setup_declaration", {}) as Dictionary
	setup["roles"] = {
		"policy": "chapter_local_character_capacity_v1",
		"assigned_role_ids": [TWIN_MONSTER_ROLE_ID],
		"assignment_scope": "actual_local_player_only",
		"temporary_rule": true,
		"requested_effective_monster_control_capacity": 2,
	}
	chapter["objective_spec"] = {
		"objective_id": "two_distinct_active_monster_families",
		"minimum_active_sources": 2,
		"minimum_distinct_monster_families": 2,
		"required_owner_scope": "actual_local_player",
		"required_source_status": "active",
		"required_card_action_mode": "DEPLOY_NEW",
		"source_authority": "v075_monster_source_core",
		"required_acquisition_route": "committed_track_purchase_to_personal_discard",
		"completion_boundary": "full_public_batch_resolved",
	}
	chapter["victory_declaration"] = {
		"chapter_goal": "two_distinct_active_monster_families",
		"match_victory_policy": "chapter_goal_only",
		"global_threshold_override_applied": false,
		"runtime_policy_consumer_applied": true,
	}
	chapter["runtime_support_declaration"] = {
		"setup_contract_module": "owner_genesis_catalog_bound",
		"monster_objective_observer": "wired_pending_natural_verification",
		"match_victory_policy_consumer": "chapter_only_owner_macro_boundary",
		"formal_main_start": "typed_new_game_start_with_catalog_contract",
		"combat_tutorial_completion": "not_claimed",
	}
	chapter["unlock_spec"] = {"completed_flag": THIRD_CHAPTER_ID, "chapter_ids": [], "role_ids": []}
	return chapter


static func _fourth_definition() -> Dictionary:
	var chapter := definition(FIRST_CHAPTER_ID)
	chapter["chapter_id"] = FOURTH_CHAPTER_ID
	chapter["title"] = "第四章：军队与设施攻防"
	chapter["description"] = "购入并抽回一张 I 阶军队牌，支付主色 2 资产，对对手设施造成实际伤害并完成撤退。"
	chapter["prerequisite_chapter_ids"] = [THIRD_CHAPTER_ID]
	chapter["game_parameters"] = {"player_count": 4, "seed": 20260930, "map_seed": 900626424, "region_count": 12, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}
	chapter["objective_spec"] = {
		"objective_id": "paid_military_region_damage_withdrawn", "minimum_committed_actions": 1,
		"required_source_card_rank": 1, "required_origin_class": "standard", "required_primary_asset_cost": 2,
		"required_acquisition_route": "committed_track_purchase_to_personal_discard",
		"required_draw_route": "normal_dbg_draw_to_hand", "required_task_kind": "assault_region",
		"required_owner_scope": "actual_local_player", "minimum_actual_facility_damage_increase": 1,
		"required_mission_state_after": "withdrawn", "completion_boundary": "private_direct_action_withdrawn",
		"source_authority": "v076_private_direct_action_input_owner_and_native_damage_sink",
	}
	chapter["victory_declaration"] = {"chapter_goal": "paid_military_region_damage_withdrawn", "match_victory_policy": "chapter_goal_only", "global_threshold_override_applied": false, "runtime_policy_consumer_applied": true}
	chapter["runtime_support_declaration"] = {"setup_contract_module": "owner_genesis_catalog_bound", "military_objective_observer": "candidate_pending_natural_verification", "formal_main_start": "typed_new_game_start_with_catalog_contract", "visual_or_fluency_acceptance": "not_claimed"}
	chapter["unlock_spec"] = {"completed_flag": FOURTH_CHAPTER_ID, "chapter_ids": [], "role_ids": []}
	return chapter


static func _fifth_definition() -> Dictionary:
	# New record only. First-four definition dictionaries and fingerprints stay
	# byte-for-byte semantically unchanged; no old save is migrated or rewritten.
	var chapter := definition(FIRST_CHAPTER_ID)
	chapter["chapter_id"] = FIFTH_CHAPTER_ID
	chapter["title"] = "第五章：群岛经济与兽栏"
	chapter["description"] = "在不同区域保有两座亲手建成的设施，并让一只购入、抽回、支付资源部署的活跃怪兽与其中一座设施同色。"
	chapter["prerequisite_chapter_ids"] = [FOURTH_CHAPTER_ID]
	chapter["game_parameters"] = {"player_count": 4, "seed": 900626425, "map_seed": 900626424, "region_count": 18, "geography_complexity": "COMPLEX", "land_ocean_profile": "ARCHIPELAGO"}
	chapter["objective_spec"] = {
		"objective_id": "cross_region_facilities_and_same_color_active_monster",
		"minimum_owned_confirmed_facilities": 2, "minimum_distinct_owned_facility_regions": 2,
		"allowed_facility_origins": ["starter_bootstrap", "standard"], "allowed_facility_types": ["factory", "market", "warehouse"],
		"required_facility_build_mode": "BUILD_NEW", "allowed_source_facility_card_ranks": [1, 2, 3, 4],
		"minimum_active_monster_sources": 1, "required_source_monster_card_rank": 1,
		"required_source_status": "active", "required_owner_scope": "actual_local_player",
		"required_color_relation": "at_least_one_owned_facility_matches_monster_primary_color",
		"required_card_action_mode": "DEPLOY_NEW", "required_monster_primary_asset_cost": 2,
		"required_acquisition_route": "committed_track_purchase_to_personal_discard", "required_draw_route": "normal_dbg_draw_to_hand",
		"completion_boundary": "full_public_batch_resolved",
		"source_authority": "v075_public_facility_receipt_monster_source_and_asset_settlement",
	}
	chapter["victory_declaration"] = {"chapter_goal": "cross_region_facilities_and_same_color_active_monster", "match_victory_policy": "chapter_goal_only", "global_threshold_override_applied": false, "runtime_policy_consumer_applied": true}
	chapter["runtime_support_declaration"] = {"setup_contract_module": "owner_genesis_catalog_bound", "integrated_objective_observer": "candidate_pending_natural_verification", "formal_main_start": "typed_new_game_start_with_catalog_contract", "new_production_consumption_rules": false, "visual_or_fluency_acceptance": "not_claimed"}
	chapter["unlock_spec"] = {"completed_flag": FIFTH_CHAPTER_ID, "chapter_ids": [], "role_ids": []}
	return chapter
