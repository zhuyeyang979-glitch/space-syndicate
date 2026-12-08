extends RefCounted
class_name V076TabletopCardArtwork
## Resolves cohesive full-color original Sci-Fi Tabletop card illustrations
## under res://assets/art/cards/tabletop/ (100% release-safe across Editor & Windows export).

const FACILITY_ART_PATHS := {
	"factory": "res://assets/art/cards/tabletop/card_facility_factory.png",
	"market": "res://assets/art/cards/tabletop/card_facility_market.png",
	"warehouse": "res://assets/art/cards/tabletop/card_facility_warehouse.png",
}

const MONSTER_ART_PATHS := {
	"spore_tide_emperor": "res://assets/art/cards/v06/style_lock/monster/spore_tide_emperor_v01.png",
	"meteor_sentinel": "res://assets/art/cards/tabletop/card_monster_meteor_sentinel.png",
	"sand_armor_rover": "res://assets/art/cards/tabletop/card_monster_sand_armor_rover.png",
	"blue_edge_knight": "res://assets/art/cards/tabletop/card_monster_blue_edge_knight.png",
	"prism_blade_colossus": "res://assets/art/cards/tabletop/card_monster_prism_blade_colossus.png",
	"mirror_hunter": "res://assets/art/cards/tabletop/card_monster_mirror_hunter.png",
	"flame_ring_proto_star": "res://assets/art/cards/tabletop/card_monster_flame_ring_proto_star.svg",
	"oasis_repairer": "res://assets/art/cards/tabletop/card_monster_oasis_repairer.svg",
}

const MILITARY_ART_PATHS := {
	"planetary_defense_force": "res://assets/art/cards/tabletop/card_military_planetary_defense.png",
	"air_superiority_fighter": "res://assets/art/cards/tabletop/card_military_air_superiority.png",
	"submarine_fleet": "res://assets/art/cards/tabletop/card_military_submarine_fleet.png",
}

const INTERACTION_ART_PATHS := {
	"phase_veto": "res://assets/art/cards/tabletop/card_interaction_phase_veto.png",
	"shadow_warehouse_traction": "res://assets/art/cards/tabletop/card_interaction_shadow_warehouse_traction.svg",
	"starlink_dismantle": "res://assets/art/cards/tabletop/card_interaction_starlink_dismantle.svg",
}

const SUPPLY_DEMAND_ART_PATHS := {
	"near_land_supply": "res://assets/art/cards/v06/style_lock/supply_demand/near_land_supply_v01.png",
	"remote_sea_order": "res://assets/art/cards/v06/style_lock/supply_demand/remote_sea_order_v02.png",
}

static var _texture_cache: Dictionary = {}


static func path_for_definition(definition_id: String, card_type: String = "") -> String:
	var def_id := definition_id.strip_edges().to_lower()
	var ctype := card_type.strip_edges().to_lower()
	for fam_key in MONSTER_ART_PATHS.keys():
		var fam := str(fam_key)
		if def_id.contains(fam) or ctype.contains(fam):
			return str(MONSTER_ART_PATHS[fam])
	for mil_key in MILITARY_ART_PATHS.keys():
		var mil := str(mil_key)
		if def_id.contains(mil) or ctype.contains(mil):
			return str(MILITARY_ART_PATHS[mil])
	for int_key in INTERACTION_ART_PATHS.keys():
		var ik := str(int_key)
		if def_id.contains(ik) or ctype.contains(ik):
			return str(INTERACTION_ART_PATHS[ik])
	for sd_key in SUPPLY_DEMAND_ART_PATHS.keys():
		var sk := str(sd_key)
		if def_id.contains(sk) or ctype.contains(sk):
			return str(SUPPLY_DEMAND_ART_PATHS[sk])
	if def_id.contains(".factory.") or ctype == "factory" or ctype.contains("工厂"):
		return str(FACILITY_ART_PATHS["factory"])
	if def_id.contains(".market.") or ctype == "market" or ctype.contains("市场"):
		return str(FACILITY_ART_PATHS["market"])
	if def_id.contains(".warehouse.") or ctype == "warehouse" or ctype.contains("仓库"):
		return str(FACILITY_ART_PATHS["warehouse"])
	if def_id.contains("military") or ctype.contains("military") or ctype.contains("军队"):
		return str(MILITARY_ART_PATHS["planetary_defense_force"])
	if def_id.contains("monster") or ctype.contains("monster") or ctype.contains("怪兽"):
		return str(MONSTER_ART_PATHS["spore_tide_emperor"])
	return ""


static func path_for_monster_family(family_id: String) -> String:
	var fam := family_id.strip_edges().to_lower()
	if MONSTER_ART_PATHS.has(fam):
		return str(MONSTER_ART_PATHS[fam])
	return ""


static func path_for_military_unit(unit_hint: String) -> String:
	var clean := unit_hint.strip_edges().to_lower()
	for mil_key in MILITARY_ART_PATHS.keys():
		var mil := str(mil_key)
		if clean.contains(mil):
			return str(MILITARY_ART_PATHS[mil])
	if clean.contains("air") or clean.contains("fighter") or clean.contains("战机") or clean.contains("空优"):
		return str(MILITARY_ART_PATHS["air_superiority_fighter"])
	if clean.contains("sub") or clean.contains("marine") or clean.contains("潜艇") or clean.contains("潜航"):
		return str(MILITARY_ART_PATHS["submarine_fleet"])
	return str(MILITARY_ART_PATHS["planetary_defense_force"])


static func path_for_facility_type(facility_type: String) -> String:
	var clean := facility_type.strip_edges().to_lower()
	if FACILITY_ART_PATHS.has(clean):
		return str(FACILITY_ART_PATHS[clean])
	return ""


static func texture_for_path(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _texture_cache.has(path):
		return _texture_cache[path] as Texture2D
	if not ResourceLoader.exists(path, "Texture2D"):
		return null
	var tex := load(path) as Texture2D
	if tex != null:
		_texture_cache[path] = tex
	return tex


static func texture_for_definition(definition_id: String, card_type: String = "") -> Texture2D:
	return texture_for_path(path_for_definition(definition_id, card_type))
