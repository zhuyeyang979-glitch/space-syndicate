extends RefCounted

# A declared new-game teaching pool, not a runtime refill or card grant.
# Each ID is the first existing Alpha01 rank-one SKU in its native colour.
# Only chapter 2 revision 3 supplies this profile through its sealed contract.
const POOL_ID := "v076.chapter2.one_sku_per_color.v1"
const CHAPTER_ID := "chapter.02.normal_paid_facility"
const CHAPTER_REVISION := 3
const COLORS := ["life", "energy", "industry", "technology", "commerce", "shipping"]
const DEFINITION_IDS := [
	"commodity.deep_sea_fungal_mat.rank_1",
	"commodity.ring_crystal_battery.rank_1",
	"commodity.gravity_ceramic.rank_1",
	"commodity.living_chip.rank_1",
	"commodity.dream_fragrance.rank_1",
	"commodity.blue_tide_algae.rank_1",
]


static func declaration() -> Dictionary:
	return {
		"policy": POOL_ID,
		"open_domains": ["facility", "monster", "military", "commodity"],
		"custom_filter_applied": true,
		"normal_pool_policy": "inherit_registered_v075_supply",
		"commodity_definition_ids": DEFINITION_IDS.duplicate(),
		"selection_source": "first_alpha01_registered_rank1_sku_per_native_color",
		"temporary_chapter_rule": true,
		"acquisition_refill_policy": "shared_scroll_vacancy",
		"normal_card_ratio_basis_points": 6000,
		"commodity_card_ratio_basis_points": 4000,
	}


static func track_config() -> Dictionary:
	return {"commodity_definition_pool_id": POOL_ID, "commodity_definition_ids": DEFINITION_IDS.duplicate()}


static func track_config_for_contract(contract: Dictionary) -> Dictionary:
	# Caller must first validate the exact live Catalog contract. These guards
	# also prevent an old match or unscoped setup from selecting the new pool.
	if typeof(contract.get("chapter_id")) != TYPE_STRING or contract.get("chapter_id") != CHAPTER_ID \
			or typeof(contract.get("chapter_revision")) != TYPE_INT or contract.get("chapter_revision") != CHAPTER_REVISION:
		return {}
	var setup: Variant = contract.get("setup_declaration")
	if not setup is Dictionary or not (setup as Dictionary).get("card_pool") is Dictionary:
		return {}
	var pool := (setup as Dictionary).get("card_pool") as Dictionary
	if pool != declaration():
		return {}
	return track_config()
