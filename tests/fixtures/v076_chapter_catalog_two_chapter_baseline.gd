extends RefCounted
class_name V076ChapterCatalogTwoChapterBaseline

const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const CardRegistry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const CATALOG_ID := "v076.chapter.catalog.v1"
const FIRST_CHAPTER_ID := "chapter.01.first_starter_facility"
const SECOND_CHAPTER_ID := "chapter.02.normal_paid_facility"
const START_CONTRACT_SCHEMA := "V076ChapterStartContractV1"


static func chapter_ids() -> Array[String]:
	return [FIRST_CHAPTER_ID, SECOND_CHAPTER_ID]


static func definition(chapter_id: String) -> Dictionary:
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


static func start_contract(chapter_id: String) -> Dictionary:
	var chapter := definition(chapter_id)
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
	result.erase("contract_fingerprint")
	result["contract_fingerprint"] = Identity.canonical_sha256(result)
	return result


static func validate_start_contract(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {"valid": false, "reason_code": "chapter_contract_not_dictionary"}
	var provided := value as Dictionary
	var expected := start_contract(str(provided.get("chapter_id", "")))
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
	chapter["title"] = "第二章：购买与资源建造"
	chapter["description"] = "从零资源起步，购买普通设施卡，经正常抽牌后支付资源并实际建成。"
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
	chapter["victory_declaration"] = {"chapter_goal": "normal_paid_facility_committed", "match_victory_policy": "unchanged_runtime_default", "global_threshold_override_applied": false}
	chapter["unlock_spec"] = {"completed_flag": SECOND_CHAPTER_ID, "chapter_ids": [], "role_ids": []}
	return chapter