extends SceneTree

const CardDefinitions := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const PlayerText := preload("res://scripts/ui/v076/v076_current_card_player_text.gd")
const ReadableDetail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")

var _failures: Array[String] = []
var _checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, message: String) -> void:
	_checks += 1
	if not value:
		_failures.append(message)


func _run() -> void:
	_check_owned_starter_purposes()
	var starter := _text("starter.facility.factory.life.rank_1")
	var standard := _text("facility.factory.life.rank_1")
	var warehouse := _text("facility.warehouse.shipping.rank_2")
	var rank_labels: Array[String] = []
	for level in range(1, 5):
		rank_labels.append(PlayerText.rank_label(level))
	_check(rank_labels == ["I", "II", "III", "IV"], "all_current_card_levels_use_the_authoritative_Roman_face_labels")
	_check(PlayerText.rank_label(0).is_empty() and PlayerText.rank_label(5).is_empty(), "out_of_range_levels_get_no_invented_face_label")
	_check(starter.get("cost", "") == "免费" and standard.get("cost", "") == "1 生命资产", "starter_and_paid_asset_costs_are_distinct")
	_check(starter.get("name", "") == "生命工厂" and standard.get("name", "") == "生命工厂" and starter.get("type", "") == "起始设施牌" and standard.get("type", "") == "设施牌", "compact_facility_name_keeps_starter_identity_in_its_explicit_type")
	_check(warehouse.get("name", "") == "航运仓库" and warehouse.get("rank", "") == "II" and warehouse.get("cost", "") == "2 航运资产", "warehouse_color_Roman_rank_and_cost_follow_current_registry")
	_check(str(starter.get("effect", "")).contains("合成后的标准牌按新等级付费"), "starter_text_does_not_promise_inherited_free_upgrade")
	_check(str(standard.get("effect", "")).contains("操作和目标不会自动更换") and str(standard.get("effect", "")).contains("退回预留资产"), "facility_commit_and_fizzle_are_readable")
	_check(str(standard.get("requirement", "")).contains("自己的") and str(standard.get("requirement", "")).contains("牌面等级不高于设施等级"), "facility_ownership_and_repair_rank_restrictions_are_present")
	var facility_text := ReadableDetail.authorized_text(standard)
	var legacy_claims_absent := true
	for phrase in ["40 单位", "付租", "共享生命", "现金 4", "打出免费", "120 秒"]:
		legacy_claims_absent = legacy_claims_absent and not facility_text.contains(phrase)
	_check(legacy_claims_absent, "detail_has_no_legacy_capacity_rent_shared_hp_or_purchase_quote")
	_check(facility_text.contains("费用：1 生命资产") and facility_text.contains("限制：") and facility_text.contains("效果："), "complete_detail_uses_current_effect_cost_and_restrictions")
	var names := {}
	for family in CardDefinitions.MONSTER_FAMILY_IDS:
		var text := _text("monster.%s.life.rank_1" % str(family))
		names[str(text.get("name", ""))] = true
	_check(names.size() == 6 and not names.has("怪兽") and not names.has(""), "all_six_registered_monster_families_have_readable_unique_names")
	var monster := _text("monster.blue_edge_knight.life.rank_1")
	_check(monster.get("cost", "") == "2 生命资产", "monster_cost_uses_this_card_color_not_family_preference")
	_check(str(monster.get("requirement", "")).contains("自己控制的同族") and str(monster.get("requirement", "")).contains("容量已满"), "monster_mode_restrictions_do_not_offer_enemy_upgrade_or_free_extra_capacity")
	_check(str(monster.get("effect", "")).contains("已有技能冷却保留") and not str(monster.get("effect", "")).contains("60 秒"), "monster_text_preserves_cooldown_and_does_not_promise_legacy_presence_extension")
	var military := _text("military.air_superiority_fighter.shipping.rank_4")
	_check(military.get("name", "") == "制空战斗机" and military.get("cost", "") == "5 航运资产", "military_name_level_and_actual_color_are_readable")
	_check(str(military.get("effect", "")).contains("军队撤出") and str(military.get("target", "")).contains("敌方"), "military_description_is_a_single_enemy_attack")
	var invalid := PlayerText.for_registered_card({})
	_check(invalid.is_empty(), "unknown_card_gets_no_invented_current_rules")
	var secret := {"name": "匿名牌", "type": "牌背", "cost": "secret_cost", "full_effect": "secret_effect", "requirement": "secret_target", "instance_id": "secret_instance", "card_definition_id": "secret_definition"}
	var hidden_text := ReadableDetail.authorized_text(secret)
	_check(not hidden_text.contains("secret") and hidden_text.contains("牌面尚未公开"), "anonymous_detail_does_not_recover_hidden_face")
	var ordinary_with_extra_fields := standard.duplicate(true)
	ordinary_with_extra_fields["private_owner_id"] = "secret_owner"
	ordinary_with_extra_fields["runtime_payload"] = "secret_payload"
	_check(not ReadableDetail.authorized_text(ordinary_with_extra_fields).contains("secret"), "only_allowlisted_display_fields_enter_full_detail")
	print(JSON.stringify({
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"checks": _checks,
		"failures": _failures,
		"test_kind": "current_card_text_contract",
		"natural_gameplay": false,
		"visual_acceptance": false,
		"human_fun_proven": false,
		"gameplay_mutation_count": 0,
	}))
	quit(0 if _failures.is_empty() else 1)


func _text(definition_id: String) -> Dictionary:
	return PlayerText.for_registered_card(CardDefinitions.definition(definition_id))


func _check_owned_starter_purposes() -> void:
	# Keep the industry fixed: the original card type and the active economy
	# must explain the different purpose, independently of its colour name.
	for example: Dictionary in [
		{"kind": "factory", "facility": "工厂", "role": "生产"},
		{"kind": "market", "facility": "市场", "role": "需求"},
	]:
		var id := "starter.facility.%s.life.rank_1" % example.kind
		var definition := CardDefinitions.definition(id)
		var original := definition.duplicate(true)
		var basic := PlayerText.for_owned_hand(definition, false)
		var goods := PlayerText.for_owned_hand(definition, true)
		var basic_short := str(basic.get("short_effect", ""))
		var goods_short := str(goods.get("short_effect", ""))
		var basic_full := str(basic.get("effect", ""))
		var goods_full := str(goods.get("effect", ""))
		_check(basic_short.contains(str(example.facility)) and basic_short.contains("建造") and basic_short.contains("修复"), id + "_basic_face_explains_its_play")
		_check(basic_full.contains("区域") and basic_full.contains("效率") and basic_full.contains("对应颜色") and basic_full.contains("GDP") and not basic_full.contains("安装商品"), id + "_basic_economy_follows_owned_facilities")
		_check(goods_short.contains("同色商品") and goods_short.contains(str(example.role)) and goods_short != basic_short, id + "_goods_face_explains_its_role")
		_check(goods_full.contains("建成后") and goods_full.contains("自己的同色商品") and goods_full.contains(str(example.role)) and goods_full.contains("另占一次行动") and goods_full.contains("实际售出才计入 GDP"), id + "_goods_detail_requires_installation_and_sale")
		_check(basic.get("cost") == "免费" and goods.get("cost") == basic.get("cost") and definition == original, id + "_presentation_preserves_registered_definition_and_cost")
	for id: String in ["facility.factory.life.rank_2", "facility.warehouse.shipping.rank_2", "monster.blue_edge_knight.life.rank_1"]:
		var definition := CardDefinitions.definition(id)
		var canonical := PlayerText.for_registered_card(definition)
		_check(not canonical.is_empty() and PlayerText.for_owned_hand(definition, false) == canonical and PlayerText.for_owned_hand(definition, true) == canonical, id + "_ordinary_face_stays_canonical")
	_check(PlayerText.for_owned_hand({}, false).is_empty() and PlayerText.for_owned_hand({}, true).is_empty(), "unknown_hand_definition_has_no_purpose_in_either_economy")
