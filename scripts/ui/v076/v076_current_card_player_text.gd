extends RefCounted
## Display text for an already-authorized, canonical V075 card definition.
## This helper has no runtime owner, target lookup, payload, catalog load, RNG,
## receipt mutation, or rules decision. Unknown definitions get no new text.

const PlayerFaceTokens := preload(
	"res://scripts/presentation/card_player_face_public_token_manifest_v1.gd"
)

const COLORS := {
	"life": "生命", "energy": "能源", "industry": "工业",
	"technology": "科技", "commerce": "商业", "shipping": "航运",
}
const FACILITY_NAMES := {"factory": "工厂", "market": "市场", "warehouse": "仓库"}
const MONSTER_NAMES := {
	"spore_tide_emperor": "孢雾海皇",
	"meteor_sentinel": "流星哨兵",
	"sand_armor_rover": "砂铠陆行兽",
	"blue_edge_knight": "蓝锋骑士",
	"prism_blade_colossus": "棱刃重甲",
	"mirror_hunter": "镜像猎兵",
}
const MILITARY_NAMES := {
	"planetary_defense_force": "行星防卫军",
	"air_superiority_fighter": "制空战斗机",
	"submarine_fleet": "潜航舰队",
}


static func rank_label(level: int) -> String:
	return str(PlayerFaceTokens.RANK_LABEL_BY_RANK.get(level, ""))


static func for_registered_card(definition: Dictionary) -> Dictionary:
	# The screen supplies its canonical static registry result, never a public
	# hidden-card DTO. In particular, this helper never reconstructs a face from
	# an opaque source/instance ID or looks up an opponent's private card.
	var card_type := str(definition.get("card_type", ""))
	var color := str(definition.get("primary_color", ""))
	var level := int(definition.get("level", 0))
	var primary_cost := int(definition.get("primary_asset_cost", -1))
	if not COLORS.has(color) or level < 1 or level > 4 or primary_cost < 0:
		return {}
	var result := {
		"rank": rank_label(level),
		"cost": "免费" if primary_cost == 0
			else "%d %s资产" % [primary_cost, str(COLORS[color])],
	}
	if FACILITY_NAMES.has(card_type):
		var starter := str(definition.get("origin_class", "")) == "starter_bootstrap"
		result.merge({
			"name": "%s%s" % [str(COLORS[color]), str(FACILITY_NAMES[card_type])],
			"type": "起始设施牌" if starter else "设施牌",
			"use_case": "建设、升级或修复",
			"target": "同色、同类型的设施槽位",
			"requirement": "建造需空槽；升级需自己的较低等级设施；修复需自己的受损设施，且牌面等级不高于设施等级。",
			"short_effect": "空槽建造；高阶升级；受损修复。",
			"effect": "选择一种操作并绑定目标：空槽建造本牌等级的设施；高阶牌将自己的同类设施升至牌面等级；同级或低阶牌修复自己的同类受损设施。锁定时预留整批资产。结算中目标失效时退回预留资产，卡牌仍进入弃牌堆；操作和目标不会自动更换。\n已占有设施参与对应色系的经济结算，实际收益请查看结算后的资源反馈。",
		})
		if starter:
			result["effect"] = str(result["effect"]) + "\n本张起始牌的资产费用为零；合成后的标准牌按新等级付费。"
		return result
	if card_type.begins_with("monster."):
		var family := card_type.trim_prefix("monster.")
		if not MONSTER_NAMES.has(family):
			return {}
		result.merge({
			"name": str(MONSTER_NAMES[family]),
			"type": "怪兽牌",
			"use_case": "部署或强化自己的怪兽",
			"target": "合法区域或自己的怪兽",
			"requirement": "新部署需剩余控制容量且没有同族；回血、升级仅用于自己控制的同族；异族替换需容量已满。",
			"short_effect": "部署；同族回血或升级；满容量异族替换。",
			"effect": "先选择操作与目标：新部署占用怪兽控制容量；同级或低阶同族牌按牌面等级回血；更高阶同族牌升级至牌面等级并恢复新最大生命，已有技能冷却保留，新解锁技能可用；容量已满时可撤回自己的异族怪兽并部署本牌。操作与目标绑定后不会自动改选。\n怪兽在地图上自主行动；其私有技能在独立技能区使用。卡牌使用后进入自己的弃牌堆。",
		})
		return result
	if card_type.begins_with("military."):
		var family := card_type.trim_prefix("military.")
		if not MILITARY_NAMES.has(family):
			return {}
		result.merge({
			"name": str(MILITARY_NAMES[family]),
			"type": "军队行动牌",
			"use_case": "执行一次攻击任务",
			"target": "含敌方设施的区域或敌方怪兽",
			"requirement": "先选择区域攻击或怪兽攻击，再选择对应合法目标；需要本牌颜色的资产。",
			"short_effect": "攻击敌方设施区域或敌方怪兽，任务后撤出。",
			"effect": "区域攻击将本次总伤害分配给选定区域内锁定的敌方设施；怪兽攻击作用于选定的敌方怪兽。任务独立执行，目标失效时不会自动改靶。攻击后军队撤出，卡牌进入自己的弃牌堆。",
		})
		return result
	return {}


static func for_owned_hand(definition: Dictionary, commodity_enabled: bool, standard_trade: bool = false) -> Dictionary:
	var result := for_registered_card(definition)
	var kind := str(definition.get("card_type", ""))
	if result.is_empty() or definition.get("origin_class") != "starter_bootstrap" or kind not in ["factory", "market"]:
		return result
	var facility := str(FACILITY_NAMES[kind])
	var purpose := "建造或修复%s" % facility
	var economy := "基础经济按设施所在区域的效率，将己方占有设施的贡献计入对应颜色的 GDP。"
	var short_effect := purpose
	var can_load_goods := commodity_enabled or standard_trade
	if can_load_goods:
		if kind == "factory":
			short_effect = "装同色商品可生产"
			economy = "建成后，可将自己的同色商品牌装入工厂，生产该商品。"
		else:
			short_effect = "装同色商品增需求"
			economy = "建成后，可将自己的同色商品牌装入市场，增加对该商品的需求。"
		economy += "安装商品另占一次行动。"
		if standard_trade:
			economy += "成交时卖方收款，成交额计入市场所在地区的商品 GDP。"
		else:
			economy += "实际售出才计入 GDP。"
	result["use_case"] = "%s，%s" % [purpose, short_effect] if can_load_goods else purpose
	result["short_effect"] = short_effect
	# The separate dock caption can omit the facility noun already visible in its title.
	result["starter_face_effect"] = short_effect if can_load_goods else "建造或修复"
	result["requirement"] = "建造需同色同类型的空槽。修复需自己的同色同类型受损设施。"
	result["effect"] = "用本牌建造 I 级%s，或修复自己的同类受损设施。%s\n本张起始牌的资产费用为零，合成后的标准牌按新等级付费。目标失效时，操作和目标不会自动更换，本牌仍进入弃牌堆。" % [facility, economy]
	return result
