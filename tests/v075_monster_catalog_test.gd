extends SceneTree

const Catalog := preload(
	"res://scripts/v075/combat/v075_combat_catalog.gd"
)
const ReceiptIdentity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const ProjectionAdapter := preload("res://scripts/v075/player/v075_combat_projection_adapter.gd")
const Bench := preload("res://scripts/tools/v075/v075_combat_player_surface_bench.gd")
const DockScene := preload("res://scenes/ui/v075/V075MonsterPrivateSkillDock.tscn")
const MonsterSourceCore := preload(
	"res://scripts/v075/monster/v075_monster_source_core.gd"
)
const MonsterSkillCore := preload(
	"res://scripts/v075/monster/v075_monster_private_skill_core.gd"
)

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var report := Catalog.validation_report()
	_expect(bool(report.get("valid", false)), "catalog validates")
	_expect(
		int(report.get("active_monster_family_count", 0)) == 6,
		"six active monster families"
	)
	_expect(
		int(report.get("active_monster_skill_definition_count", 0)) == 24,
		"twenty-four active monster skills"
	)
	_expect(
		int(report.get("active_monster_preferred_color_coverage", 0)) == 6,
		"preferred industry colors cover six of six"
	)
	_expect(
		int(report.get("active_military_definition_count", 0)) == 3,
		"three active military definitions"
	)
	_expect(
		int(report.get("monster_l4_ultimate_count", 0)) == 6,
		"each family has one level-four ultimate"
	)

	var colors: Array[String] = []
	for family_id in Catalog.monster_family_ids():
		var family := Catalog.monster_family(family_id)
		var color := str(family.get("preferred_industry_color", ""))
		if not colors.has(color):
			colors.append(color)
		var definition := Catalog.monster_source_definition(family_id)
		_expect(
			not MonsterSourceCore.normalize_definition(definition).is_empty(),
			"source definition normalizes for %s" % family_id
		)
		_expect(
			(definition.get("active_skill_definition_ids", []) as Array)
			.size() == 4,
			"family has four ordered skills for %s" % family_id
		)
		for budget_variant in (
			definition.get("movement_budget_milli_arc_by_rank", []) as Array
		):
			var budget := int(budget_variant)
			_expect(
				budget >= 2000000 and budget <= 3000000,
				"movement budget matches dynamic-map geodesic scale for %s"
					% family_id
			)
	_expect(colors.size() == 6, "runtime preferred color coverage is unique")
	_expect(
		int(Catalog.trample_balance().get(
			"trample_distance_step_milli_arc",
			0
		)) == 250000,
		"trample distance step matches the audited map scale"
	)

	var skill_ids: Array[String] = []
	for definition_variant in Catalog.monster_skill_definitions():
		var definition := definition_variant as Dictionary
		var skill_id := str(definition.get("skill_definition_id", ""))
		if not skill_ids.has(skill_id):
			skill_ids.append(skill_id)
		_expect(
			bool(definition.get("ultimate", false))
			== (int(definition.get("required_rank", 0)) == 4),
			"ultimate flag matches rank four for %s" % skill_id
		)
	_expect(skill_ids.size() == 24, "all private skill identities are unique")
	_assert_private_skill_names()

	for definition_id in Catalog.military_definition_ids():
		var definition := Catalog.military_definition(definition_id)
		_expect(
			definition.get("mission_kinds", []) == [
				"assault_region",
				"assault_monster",
			],
			"military definition exposes exactly two tasks"
		)
		_expect(
			not bool(definition.get("persistent_source", true))
			and int(definition.get("bound_action_count", -1)) == 0
			and int(definition.get("guard_task_count", -1)) == 0,
			"military definition has no persistent, bound, or guard capability"
		)
		for rank in range(1, 5):
			var profile := Catalog.military_rank_profile(
				definition_id,
				rank
			)
			_expect(
				int(profile.get("region_damage_budget", 0)) > 0
				and int(profile.get("monster_damage", 0)) > 0,
				"military rank profile is complete"
			)
	_finish()


func _assert_private_skill_names() -> void:
	var previous := TranslationServer.get_locale()
	for locale: String in ["zh_Hans", "en"]:
		TranslationServer.set_locale(locale)
		_check_private_skill_names(locale == "en")
	TranslationServer.set_locale(previous)


func _check_private_skill_names(english: bool) -> void:
	var rules := Catalog.monster_skill_definitions()
	var rule_bytes := var_to_bytes(rules)
	var rule_by_id := {}
	var fingerprints := {}
	for rule: Dictionary in rules:
		rule_by_id[rule["skill_definition_id"]] = rule
		fingerprints[rule["skill_definition_id"]] = rule["definition_fingerprint"]
	print("V075_PRIVATE_SKILL_DISPLAY_RULES|count=%d|sha256=%s" % [fingerprints.size(), ReceiptIdentity.canonical_sha256(fingerprints)])
	var authority := Bench.make_authority_snapshot()
	var source := authority["private_skill_zones_by_player"]["player.local"][0] as Dictionary
	# The bench provides typed, viewer-valid bindings for each kind of target.
	var bindings := {}
	for skill: Dictionary in source["skills"]:
		bindings[str(skill["target_contract"])] = skill["target_binding"]
	var target_kinds := {
		"self_source": "self", "enemy_public_monster": "enemy_monster", "enemy_public_facility": "enemy_facility",
		"enemy_facilities_in_public_region": "region", "enemy_facilities_in_current_region": "region",
	}
	var dock := DockScene.instantiate() as V075MonsterPrivateSkillDock
	root.add_child(dock)
	var cards := dock.get_node("%SkillCards") as HBoxContainer
	var submissions: Array[Dictionary] = []
	dock.private_target_selection_requested.connect(func(request: Dictionary) -> void: submissions.append(request.duplicate(true)))
	var adapter := ProjectionAdapter.new()
	var checked: Array[String] = []
	var request_contracts_unchanged := true
	var last_source: Dictionary = {}
	for family: Dictionary in Catalog.catalog()["monster_families"]:
		source["skills"] = []
		var expected := {}
		for authored: Dictionary in family["skill_definitions"]:
			var id := str(authored["skill_definition_id"])
			var rule := rule_by_id[id] as Dictionary
			var contract := rule["target_contract"] as Dictionary
			var binding := (bindings[target_kinds[contract["target_kind"]]] as Dictionary).duplicate()
			if contract["target_kind"] == "enemy_facilities_in_current_region":
				binding = {"target_kind": "region", "target_id": "region.07", "target_region_id": "region.07"}
			(source["skills"] as Array).append({
				"skill_definition_id": id, "display_name": id, "state": "READY", "asset_cost_by_color": rule["asset_cost_by_color"],
				"target_contract": contract, "target_binding": binding, "cooldown_remaining_batches": 0,
				"ultimate": rule["ultimate"], "required_rank": rule["required_rank"], "public_effect_id": rule["public_effect_id"],
			})
			expected[id] = str(authored["legacy_action_name_zh"])
		var projected := adapter.project_for_viewer(authority, "player.local")
		var sources := projected.get("own_monster_skill_sources", []) as Array
		if sources.is_empty():
			continue
		var own := sources[0] as Dictionary
		var original := var_to_bytes(own)
		dock.configure(own, true, true)
		for child in cards.get_children():
			var button := child as Button
			var id := str(button.get_meta("skill_definition_id"))
			var name_zh := str(expected.get(id, ""))
			var label_name := str(TranslationServer.translate(name_zh))
			var labels := button.find_children("*", "Label", true, false)
			var title := labels[0] as Label
			_expect(not name_zh.is_empty() and (not english or label_name != name_zh) and title.is_visible_in_tree() and title.text == label_name
				and button.tooltip_text.begins_with(label_name + (" · " if english else "；")) and button.get_meta("accessibility_label") == button.tooltip_text
				and not button.tooltip_text.contains(id), "owner card title and tooltip use the authored name: " + id)
			var actual_tip := button.tooltip_text
			var profile: Dictionary = Catalog.monster_skill_profile(id)
			var qualified: bool = profile.get("effect_kind") == "single_facility_damage" and (rule_by_id[id] as Dictionary).get("public_effect_id") == "combat.effect.single_facility_damage" and (button.get_meta("target_binding") as Dictionary).get("target_kind") == "facility"
			if qualified:
				var damage: int = int(profile["primary_amount"])
				var hops: int = int(profile["maximum_range_hops"])
				var expected_damage := ("Base damage: %d" if english else "基础伤害 %d") % damage
				var expected_range := ("Range: up to %d hops" if english else "射程不超过 %d 跳") % hops
				if hops == 1:
					expected_range = "Range: up to 1 hop" if english else "射程不超过 1 跳"
				elif hops == 0:
					expected_range = "Range: same region" if english else "射程：同一区域"
				_expect(actual_tip.contains(expected_damage) and actual_tip.ends_with(expected_range), "damage and range match resolved single-facility profile: " + id)
			else:
				_expect(not actual_tip.contains("Base damage:") and not actual_tip.contains("基础伤害"), "no single-target damage advertised for other effects: " + id)
			if id == "skill.monster.prism_blade_colossus.electric_kick":
				var stable_id := button.get_instance_id()
				var stable_binding: Dictionary = (button.get_meta("target_binding") as Dictionary).duplicate(true)
				var stable_requests := submissions.size()
				button.grab_focus()
				TranslationServer.set_locale("zh_Hans" if english else "en")
				dock.refresh_display_language()
				var switched_label := "电击踢" if english else "Electric Kick"
				_expect(is_instance_valid(button) and button.get_instance_id() == stable_id and button.has_focus() and title.text == switched_label and button.tooltip_text.begins_with(switched_label) and button.get_meta("target_binding") == stable_binding and submissions.size() == stable_requests, "changing the visible skill language keeps focus, binding and pending input untouched")
				TranslationServer.set_locale("en" if english else "zh_Hans")
				dock.refresh_display_language()
				_expect(title.text == label_name and button.tooltip_text == actual_tip and var_to_bytes(own) == original, "returning to the original language restores the same text and leaves the owner projection intact")
			checked.append(id)
			var count := submissions.size()
			button.pressed.emit()
			var request: Dictionary = submissions.back() if submissions.size() == count + 1 else {}
			request_contracts_unchanged = request_contracts_unchanged and request.get("skill_definition_id") == id \
				and request.get("source_instance_id") == own["source_instance_id"] and request.get("source_generation") == own["source_generation"] \
				and request.get("target_binding") == button.get_meta("target_binding") and request.get("target_contract") == (rule_by_id[id] as Dictionary)["target_contract"] \
				and button.get_meta("asset_cost_by_color") == (rule_by_id[id] as Dictionary)["asset_cost_by_color"]
		request_contracts_unchanged = request_contracts_unchanged and var_to_bytes(own) == original
		last_source = own
	var unique := {}
	for id in checked:
		unique[id] = true
	_expect(checked.size() == 24 and unique.size() == 24, "all 24 registered skills reached the actual owner dock")
	_expect(request_contracts_unchanged and var_to_bytes(Catalog.monster_skill_definitions()) == rule_bytes,
		"display names leave signed rule definitions, costs, source lifetimes, skill IDs and target bindings unchanged")
	if not last_source.is_empty():
		var unknown := (last_source["skills"][0] as Dictionary).duplicate(true)
		unknown["skill_definition_id"] = "skill.fixture.unregistered"
		last_source["skills"] = [unknown]
		var mismatch := unknown.duplicate(true)
		mismatch["skill_definition_id"] = "skill.monster.prism_blade_colossus.electric_kick"
		mismatch["public_effect_id"] = "combat.effect.other"
		mismatch["target_contract"] = {"target_kind":"enemy_public_facility"}
		mismatch["target_binding"] = {"target_kind":"facility","target_id":"facility.test","target_facility_id":"facility.test","target_facility_generation":1}
		last_source["skills"] = [mismatch]
		dock.configure(last_source, true, true)
		var mismatch_tip := (cards.get_child(0) as Button).tooltip_text
		_expect(not mismatch_tip.contains("Base damage:") and not mismatch_tip.contains("基础伤害"), "projected effect must match the authoritative single-facility definition")
		last_source["skills"] = [unknown]
		var unnamed := "Unnamed Skill" if english else "未命名技能"
		var cases := {
			"自定义招式": unnamed if english else "自定义招式",
			"skill.fixture.unregistered": unnamed, "combat.effect.fake": unnamed,
			"ui.card.pending": unnamed, "未命名技能": unnamed,
			"Dr. Écho-7": "Dr. Écho-7", "Night_Runner": "Night_Runner",
		}
		for fallback: String in cases:
			if fallback == "未命名技能":
				unknown.erase("display_name")
			else:
				unknown["display_name"] = fallback
			dock.configure(last_source, true, true)
			var button := cards.get_child(0) as Button
			var title := button.find_children("*", "Label", true, false)[0] as Label
			var safe := str(cases[fallback])
			_expect(title.text == safe and button.tooltip_text.begins_with(safe) and not button.tooltip_text.contains("skill.fixture"), "unknown skill exposes only its public name: " + fallback)
	var rival := adapter.project_for_viewer(authority, "player.ai.1")
	var leaks := false
	for rival_source: Dictionary in rival.get("own_monster_skill_sources", []):
		leaks = leaks or rival_source.get("source_instance_id") == source["source_instance_id"]
	dock.configure(last_source, false, true)
	_expect(not leaks and not dock.is_visible_in_tree() and cards.get_child_count() == 0
		and not adapter.public_projection(authority).has("own_monster_skill_sources"), "rivals and public projections cannot reveal the local player's skill titles")
	dock.free()


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


func _finish() -> void:
	print(
		"V075_MONSTER_CATALOG_TEST|status=%s|passed=%d|total=%d|failures=%s"
		% [
			"PASS" if _failures.is_empty() else "FAIL",
			_checks - _failures.size(),
			_checks,
			JSON.stringify(_failures),
		]
	)
	quit(0 if _failures.is_empty() else 1)
