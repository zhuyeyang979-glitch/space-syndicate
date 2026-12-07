extends RefCounted
## Candidate-only display text for an already-authorized visible commodity card.
## Caller keeps current own inventory/visible track membership authorization.
## This file owns no rule, receipt, payload mutation, resource fee, or visibility.

const Profile := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const Manifest := preload("res://resources/content/alpha01/alpha01_content_manifest.tres")
const Catalog := preload("res://resources/cards/runtime/card_runtime_catalog_v06.tres")

static var _parameters_loaded := false
static var _definitions: Dictionary = {}
static var _quantity_scale := 0


static func for_authorized_card(card: Dictionary, candidate_enabled: bool) -> Dictionary:
	if not candidate_enabled:
		return {} # Caller preserves legacy authored text byte-for-byte.
	var id := str(card.get("commodity_id", card.get("definition_id", card.get("card_definition_id", ""))))
	if not id.begins_with("commodity.") or str(card.get("card_kind", "commodity_card")) != "commodity_card":
		return {} # A normal acquisition proxy keeps its existing authored face.
	var raw_level: Variant = card.get("level", 1)
	if typeof(raw_level) not in [TYPE_INT, TYPE_FLOAT] or float(raw_level) != float(int(raw_level)):
		return _unconfirmed()
	var level := int(raw_level)
	if level < 1 or level > 3 or not id.begins_with("commodity.") or not id.ends_with(".rank_1"):
		return _unconfirmed()
	_load_public_profile_parameters()
	var definition := _definitions.get(_key(id, level), {}) as Dictionary
	if definition.is_empty() or definition.get("primary_color") != card.get("primary_color") or _quantity_scale <= 0:
		return _unconfirmed()
	var denominator := int(definition.get("rate_denominator", 0))
	if denominator <= 0:
		return _unconfirmed()
	var ticks_per_minute := 60 * Profile.TICKS_PER_SECOND
	var production := float(definition.production_numerator) * float(ticks_per_minute) / float(denominator * _quantity_scale)
	var demand := float(definition.demand_numerator) * float(ticks_per_minute) / float(denominator * _quantity_scale)
	var short_text := TranslationServer.translate("候选：产 %s／需 %s 单位/分") % [_number(production), _number(demand)]
	var full_text := TranslationServer.translate("商品经济候选：本级基础生产 %s 单位/分，基础需求 %s 单位/分。\n选择一种用途配置到己方同色工厂或市场；零资产费，占1个普通行动槽。\n这是商品基础速率。设施吞吐、可用容量和撮合需求另计，以本局实际产销为准；入库与搬运不计GDP，实际售出才计GDP。") % [_number(production), _number(demand)]
	return {
		"short_effect": short_text, "effect": full_text, "full_effect": full_text,
		"rates_confirmed": true, "profile_id": Profile.PROFILE_ID,
		"commodity_id": id, "level": level,
		"production_units_per_minute": production, "demand_units_per_minute": demand,
	}


static func catalog_text_for_authorized_visible_commodity(card: Dictionary) -> Dictionary:
	# The caller already checked current visible supply membership. An opaque
	# or anonymous public projection never authorizes a Catalog reconstruction.
	if str(card.get("card_kind", "")) != "commodity_card" \
			or str(card.get("card_face_mode", "face")) != "face" \
			or bool(card.get("anonymous", false)) \
			or not str(card.get("anonymous_action_id", "")).is_empty():
		return {}
	var raw_level: Variant = card.get("level", 1)
	if typeof(raw_level) not in [TYPE_INT, TYPE_FLOAT] or float(raw_level) != 1.0:
		return {}
	var id: String = str(card.get("commodity_id", card.get("definition_id", card.get("card_definition_id", ""))))
	if not id.begins_with("commodity.") or not id.ends_with(".rank_1") \
			or not Manifest.acquisition_card_ids().has(id):
		return {}
	for field in ["commodity_id", "definition_id", "card_definition_id"]:
		if card.has(field) and str(card[field]) != id:
			return {}
	var catalog: Dictionary = Catalog.card_snapshot(id)
	var machine: Dictionary = catalog.get("machine", {}) as Dictionary
	var raw_rank: Variant = machine.get("rank")
	if typeof(raw_rank) not in [TYPE_INT, TYPE_FLOAT] or float(raw_rank) != 1.0 \
			or str(machine.get("card_id", "")) != id \
			or str(machine.get("category_id", "")) != "commodity" \
			or str(machine.get("industry_id", "")) != str(card.get("primary_color", "")):
		return {}
	var player: Dictionary = catalog.get("player", {}) as Dictionary
	for field in ["name", "effect", "short_effect"]:
		if typeof(player.get(field)) != TYPE_STRING or str(player[field]).strip_edges().is_empty():
			return {}
	# Fixed public fields only; never return machine/developer rows or any
	# owner, source receipt, stock, demand, route, or future supply from input.
	return {"name": player["name"], "effect": player["effect"], "short_effect": player["short_effect"]}

static func _load_public_profile_parameters() -> void:
	if _parameters_loaded:
		return
	_parameters_loaded = true
	# Public selected definitions only. No runtime actor/hand, stock, demand,
	# route, future supply order, source ID, or hidden card reconstruction.
	var rows: Array = []
	for value in Manifest.acquisition_card_ids():
		if not str(value).begins_with("commodity."):
			continue
		var item := Catalog.card_snapshot(str(value))
		var machine := item.get("machine", {}) as Dictionary
		var raw_rank: Variant = machine.get("rank")
		if typeof(raw_rank) not in [TYPE_INT, TYPE_FLOAT] or float(raw_rank) != 1.0:
			return
		rows.append({"commodity_id": machine.get("card_id"), "primary_color": machine.get("industry_id"), "level": 1})
	var prepared := Profile.build_runtime_config(rows)
	if prepared.get("accepted") != true:
		return
	var config := prepared.get("config", {}) as Dictionary
	var configured_scale: Variant = config.get("quantity_scale")
	if typeof(configured_scale) != TYPE_INT or int(configured_scale) <= 0:
		return
	var resolved: Dictionary = {}
	for value in config.get("commodity_definitions", []) as Array:
		if not value is Dictionary:
			return
		var row := value as Dictionary
		resolved[_key(str(row.get("commodity_id", "")), int(row.get("level", 0)))] = row.duplicate(true)
	_quantity_scale = int(configured_scale)
	_definitions = resolved


static func _key(id: String, level: int) -> String:
	return "%s:%d" % [id, level]


static func _number(value: float) -> String:
	return str(int(value)) if value == float(int(value)) else "%.2f" % value


static func _unconfirmed() -> Dictionary:
	var text := TranslationServer.translate("本局商品候选的基础速率待确认，请查看实际生产、库存与售出反馈。")
	return {"short_effect": TranslationServer.translate("候选：基础速率待确认"), "effect": text, "full_effect": text, "rates_confirmed": false}