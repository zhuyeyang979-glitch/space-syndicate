extends RefCounted

# Storage validation only. Exact frozen chapter-2 revisions before the teaching
# SKU pool. Neither historical contract is offered as a current new-game start.
# Source C673532ED7455BDC0FE2A4FE96049C7C43C36D578344680CECCBDF83DA7487CD.
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const CATALOG_ID := "v076.chapter.catalog.v1"
const FIRST_CHAPTER_ID := "chapter.01.first_starter_facility"
const SECOND_CHAPTER_ID := "chapter.02.normal_paid_facility"


static func start_contract_for_storage(revision: int = 1) -> Dictionary:
	if revision not in [1, 2]:
		return {}
	var chapter := _frozen_second_definition()
	if revision == 2:
		chapter["chapter_revision"] = 2
		chapter["description"] = "从零资源起步，通过商品生产与消费获得资源，购买普通设施卡，经正常抽牌后支付资源并实际建成。本章以教学目标完成为结束条件。"
		chapter["victory_declaration"] = {"chapter_goal": "normal_paid_facility_committed", "match_victory_policy": "chapter_goal_only", "global_threshold_override_applied": false, "runtime_policy_consumer_applied": true}
	var result := {
		"schema": "V076ChapterStartContractV1",
		"catalog_id": CATALOG_ID,
		"chapter_id": SECOND_CHAPTER_ID,
		"chapter_revision": int(chapter.get("chapter_revision", 0)),
		"chapter_fingerprint": Identity.canonical_sha256(chapter),
		"game_parameters": (chapter.get("game_parameters", {}) as Dictionary).duplicate(true),
		"setup_declaration": (chapter.get("setup_declaration", {}) as Dictionary).duplicate(true),
		"objective_spec": (chapter.get("objective_spec", {}) as Dictionary).duplicate(true),
		"unlock_spec": (chapter.get("unlock_spec", {}) as Dictionary).duplicate(true),
		"match_victory_policy": "unchanged_runtime_default",
	}
	if revision == 2:
		result["match_victory_policy"] = "chapter_goal_only"
	result["contract_fingerprint"] = Identity.canonical_sha256(result)
	return result


static func _frozen_first_definition() -> Dictionary:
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


static func _frozen_second_definition() -> Dictionary:
	# Preserve the first chapter's entire definition and fingerprint. Unlocking
	# this new chapter is a prerequisite check, not a retroactive first reward.
	var chapter := _frozen_first_definition()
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
