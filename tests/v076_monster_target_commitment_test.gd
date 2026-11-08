extends SceneTree

const Commitment := preload("res://scripts/ui/v076/v076_monster_target_commitment.gd")
var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	var base := _binding()
	var before := var_to_bytes(base)
	_expect(Commitment.matches(base, base), "unchanged full typed binding")
	var fresh := base.duplicate(true)
	fresh.expected_world_revision = 4
	fresh.prebound_monster_action.bound_state_revision = 4
	for key in ["candidate_id", "option_id", "target_slot_id", "candidate_fingerprint"]:
		fresh[key] = "fresh-" + key
	fresh.prebound_monster_action.action_fingerprint = "fresh-seal"
	_expect(Commitment.matches(base, fresh), "same business target with forward global revision")
	_expect(not Commitment.matches(fresh, base), "global revision cannot move backwards")
	var same_revision := fresh.duplicate(true)
	same_revision.expected_world_revision = 3
	same_revision.prebound_monster_action.bound_state_revision = 3
	_expect(Commitment.matches(base, same_revision), "derived token refresh at same global revision")
	for key in ["actor_id", "card_instance_id", "card_definition_id", "card_generation",
			"card_rank", "primary_color", "primary_asset_cost", "target_region_id",
			"expected_region_revision", "expected_hp_revision", "public_information_fingerprint",
			"private_information_fingerprint", "unknown_business_field"]:
		var changed := fresh.duplicate(true)
		if typeof(changed[key]) == TYPE_INT:
			changed[key] += 1
		else:
			changed[key] = str(changed[key]) + "-changed"
		_expect(not Commitment.matches(base, changed), "business change rejected: " + key)
	for key in ["asset_cost", "card_action_binding", "target_binding"]:
		var changed := fresh.duplicate(true)
		(changed[key] as Dictionary)["future_field"] = "different"
		_expect(not Commitment.matches(base, changed), "full nested/unknown change rejected: " + key)
	for key in ["expected_hp_revision", "expected_region_revision", "target_source_generation",
			"monster_card_mode", "definition_snapshot", "mode_auto_conversion_allowed", "future_nested"]:
		var changed := fresh.duplicate(true)
		(changed.prebound_monster_action as Dictionary)[key] = "changed"
		_expect(not Commitment.matches(base, changed), "prebound commitment preserved: " + key)
	var changed := fresh.duplicate(true)
	changed.card_generation = 8.0
	_expect(not Commitment.matches(base, changed), "INT/FLOAT identity kept strict")
	changed = fresh.duplicate(true)
	changed.prebound_monster_action.bound_state_revision = 4.0
	_expect(not Commitment.matches(base, changed), "world revision INT type strict")
	changed = fresh.duplicate(true)
	changed.expected_world_revision = 5
	_expect(not Commitment.matches(base, changed), "outer and prebound revision agree")
	changed = fresh.duplicate(true)
	changed.card_action_binding.zone_revision = 9
	_expect(not Commitment.matches(base, changed), "no cross-batch DBG rebind")
	changed = fresh.duplicate(true)
	changed.asset_cost.life = 3
	_expect(not Commitment.matches(base, changed), "cost cannot refresh")
	_expect(not Commitment.matches({}, fresh), "empty pending cannot select a fresh target")
	for mode in ["REFRESH_EXISTING", "UPGRADE_EXISTING", "REPLACE_EXISTING"]:
		var expected := _binding()
		expected.monster_card_mode = mode
		expected.prebound_monster_action.monster_card_mode = mode
		expected.target_source_instance_id = "monster.original"
		expected.target_source_generation = 2
		if mode == "UPGRADE_EXISTING":
			expected.target_rank = 2
		if mode == "REPLACE_EXISTING":
			expected.withdraw_source_id = "monster.original"
			expected.withdraw_source_generation = 2
			expected.deploy_target_region_id = "region.000"
		var current := expected.duplicate(true)
		current.expected_world_revision = 4
		current.prebound_monster_action.bound_state_revision = 4
		current.prebound_monster_action.action_fingerprint = "new-seal"
		current.option_id = "new-option"
		current.target_slot_id = "new-slot"
		_expect(Commitment.matches(expected, current), "same commitment for " + mode)
		current.target_source_generation = 3
		_expect(not Commitment.matches(expected, current), "entity generation kept for " + mode)
	_expect(var_to_bytes(base) == before, "observer never mutates original frozen binding")
	print("V076_MONSTER_TARGET_COMMITMENT|status=%s|checks=%d|failures=%s|scope=component_not_gameplay_or_fps" %
		["PASS" if _failures.is_empty() else "FAIL", _checks, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)


func _binding() -> Dictionary:
	return {
		"schema_version": "1.0.0", "contract_id": "v075.ai.combat_action_candidate.v1",
		"variant_type": "MonsterCardCandidate", "actor_id": "player.local", "actor_player_id": "player.local",
		"card_instance_id": "card.000013", "card_definition_id": "monster.r1",
		"card_generation": 8, "card_rank": 1, "primary_color": "life", "primary_asset_cost": 2,
		"action_domain": "monster", "action_kind": "monster_card", "monster_card_mode": "DEPLOY_NEW",
		"target_region_id": "region.000", "target_source_instance_id": "",
		"expected_hp_revision": -1, "expected_region_revision": 1, "expected_world_revision": 3,
		"candidate_id": "old-candidate", "option_id": "old-option", "target_slot_id": "old-slot",
		"candidate_fingerprint": "old-fingerprint", "public_information_fingerprint": "public-seal",
		"private_information_fingerprint": "private-seal", "unknown_business_field": "kept",
		"score": 0, "priority_features": {"score": 0}, "enabled": true, "legality_reason": "current_legal_action",
		"asset_cost": {"life": 2}, "card_action_binding": {"zone_revision": 8, "binding_fingerprint": "dbg-seal"},
		"target_binding": {"target_region_id": "region.000", "expected_region_revision": 1},
		"mode_prebound": true, "target_bound": true, "runtime_reselection_allowed": false,
		"runtime_mode_conversion_allowed": false,
		"prebound_monster_action": {"bound_state_revision": 3, "action_fingerprint": "old-seal",
			"monster_card_mode": "DEPLOY_NEW", "target_region_id": "region.000",
			"target_source_generation": 0, "expected_hp_revision": -1, "expected_region_revision": 1,
			"definition_snapshot": {"rank": 1, "ability": "original"}, "mode_auto_conversion_allowed": false,
			"future_nested": "kept"},
	}


func _expect(value: bool, label: String) -> void:
	_checks += 1
	if not value:
		_failures.append(label)