extends RefCounted

# Sealed, opt-in chapter-2 new-game preset. These values do not grant cards,
# resources or facilities, and never change commodity/warehouse statistics.
const VARIANT_ID := "warehouse_pressure_v1"
const POLICY_ID := "v076.chapter2.warehouse_pressure.v1"
const CHAPTER_ID := "chapter.02.normal_paid_facility"
const SEED := 900631999
const MAP_SEED := 900626424
const PRODUCT_ID := "commodity.deep_sea_fungal_mat.rank_1"
const PRIMARY_COLOR := "life"


static func public_variants(chapter_id: String) -> Array[Dictionary]:
	if chapter_id != CHAPTER_ID:
		return []
	return [{
		"variant_id": VARIANT_ID,
		"title": "错峰仓储练习",
		"description": "固定供牌练习：可先保留同款商品，增加生产，再延后安装需求。仓库按策略选择；练习不记录章节完成。",
	}]


static func declaration() -> Dictionary:
	return {
		"policy": POLICY_ID,
		"temporary_chapter_rule": true,
		"source": "normal_seeded_new_game_genesis",
		"match_seed": SEED,
		"map_seed": MAP_SEED,
		"product_id": PRODUCT_ID,
		"primary_color": PRIMARY_COLOR,
		"supply_policy": "unchanged_six_sku_bag_and_six_color_weights",
		"suggested_production_instances": 2,
		"suggested_early_demand_instances": 1,
		"suggested_late_demand_instances": 2,
		"warehouse_required": false,
		"chapter_progress_writes": false,
		"numeric_gameplay_overrides": false,
	}
