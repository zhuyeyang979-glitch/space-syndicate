extends "res://tests/v075_combat_ai_test.gd"
# Focused component contract, NOT natural gameplay, visual, or FPS acceptance.
# Existing production candidate builders are inherited unchanged.
const Composition := preload("res://scenes/runtime/V075RuntimeComposition.tscn")
const ScopeOwner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")

class FactsHarness extends V075RuntimeOwner:
	var fixture_legal: Array = []
	var fixture_zone: Array = []
	var legal_probe_calls: int = 0

	func legal_card_actions(_actor_id: String) -> Array:
		legal_probe_calls += 1
		return fixture_legal.duplicate(true)

	func _public_occupied_facilities() -> Array:
		return []

	func _v075_owner_skill_zone(_actor_id: String, _public_facilities: Array = []) -> Array:
		return fixture_zone.duplicate(true)

	func configure(actor: String, legal: Array, zone: Array, assets: Dictionary) -> void:
		fixture_legal = legal.duplicate(true)
		fixture_zone = zone.duplicate(true)
		_asset_state = {"players": {actor: {"assets": assets.duplicate(true)}}}

	func authority_probe() -> Dictionary:
		return {"asset_state": _asset_state.duplicate(true), "legal_source": fixture_legal.duplicate(true), "private_zone_source": fixture_zone.duplicate(true)}

func _run() -> void:
	_test_monster_dynamic_fixtures()
	_test_military_dynamic_fixtures()
	_test_whole_private_choice_differential()
	_test_owner_private_fact_scope_contract()
	await _test_actual_native_read_queries()
	print("V076_PRIVATE_FACT_SCOPE_DIFFERENTIAL|status=%s|checks=%d|failures=%s|natural_gameplay=false|visual_acceptance=false" % ["PASS" if _failures.is_empty() else "FAIL", _checks, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)

func _scope_base_own() -> Dictionary:
	var monster_rows: Array = []
	var military_rows: Array = []
	for row: Dictionary in _fixture_candidates:
		if row.get("variant_type") == CombatCandidate.VARIANT_MONSTER_CARD:
			monster_rows.append(row.duplicate(true))
		else:
			military_rows.append(row.duplicate(true))
	return {
		"viewer_player_id": ACTOR_ID,
		"available_unreserved_assets": _six_assets(6),
		"monster_card_options": _group_candidates(monster_rows, "monster"),
		"military_card_options": _group_candidates(military_rows, "military"),
		"military_options": [],
		"owned_monsters": [{
			"source_instance_id": "monster.scope.owner",
			"source_generation": 1, "owner_player_id": ACTOR_ID,
			"status": "active", "hp": 80, "max_hp": 100,
			"batch_active_skill_used": false,
			"private_skills": [
				{"skill_definition_id": "skill.scope.damage", "state": "READY",
				"effect_kind": "single_facility_damage",
				"asset_cost_by_color": {"technology": 1}, "target_contract": "enemy_facility",
				"target_binding": {"target_kind": "facility", "target_id": "facility.scope.enemy", "target_facility_id": "facility.scope.enemy", "target_facility_generation": 1},
				"ultimate": false},
				{"skill_definition_id": "skill.scope.ultimate", "state": "READY",
				"effect_kind": "single_facility_damage",
				"asset_cost_by_color": {"technology": 2}, "target_contract": "enemy_facility",
				"target_binding": {"target_kind": "facility", "target_id": "facility.scope.enemy", "target_facility_id": "facility.scope.enemy", "target_facility_generation": 1},
				"ultimate": true}
			]
		}]
	}

func _scope_public() -> Dictionary:
	return {"phase": "batch_active", "regions": ["region.scope"],
		"facilities": [_facility("facility.scope.enemy", 1, "factory", "technology")],
		"monsters": []}

func _scope_without_cards(own: Dictionary) -> Dictionary:
	var result: Dictionary = own.duplicate(true)
	result["monster_card_options"] = []
	result["military_card_options"] = []
	var no_military: Array[Dictionary] = []
	result["military_options"] = no_military
	return result

func _scope_pair(label: String, own: Dictionary, public_facts: Dictionary, accepted: bool, expected_reason: String = "") -> void:
	var before_own: PackedByteArray = var_to_bytes(own)
	var before_public: PackedByteArray = var_to_bytes(public_facts)
	var full: Dictionary = CombatAIAdapter.new().choose_private_skill(own, public_facts)
	var narrow: Dictionary = CombatAIAdapter.new().choose_private_skill(_scope_without_cards(own), public_facts)
	_expect(var_to_bytes(full) == var_to_bytes(narrow), label + ": complete typed returned result equals original full facts, including target/cost/order/reason")
	_expect(bool(full.get("accepted", false)) == accepted, label + ": meaningful acceptance oracle")
	if not expected_reason.is_empty():
		_expect(str(full.get("reason_code", "")) == expected_reason, label + ": stable result reason")
	_expect(var_to_bytes(own) == before_own and var_to_bytes(public_facts) == before_public, label + ": selection does not mutate either input")

func _test_whole_private_choice_differential() -> void:
	var own: Dictionary = _scope_base_own()
	var public_facts: Dictionary = _scope_public()
	var enumerated: Dictionary = CombatAIAdapter.new().enumerate_candidates(own, public_facts)
	var non_private_count: int = 0
	for candidate: Dictionary in enumerated.get("candidates", []):
		if candidate.get("action_kind") != "monster_private_skill":
			non_private_count += 1
	_expect(non_private_count > 0, "control full facts actually enumerate card actions, not an empty-options tautology")
	_scope_pair("two ready legal skills plus real prebound cards", own, public_facts, true)
	var first: Dictionary = CombatAIAdapter.new().choose_private_skill(own, public_facts)
	_expect((first.get("action", {}) as Dictionary).get("skill_definition_id") == "skill.scope.ultimate", "original highest private score remains selected despite higher-ranked card alternatives")
	var cost_limited: Dictionary = own.duplicate(true)
	cost_limited["available_unreserved_assets"]["technology"] = 1
	_scope_pair("unreserved budget permits one skill only", cost_limited, public_facts, true)
	var limited: Dictionary = CombatAIAdapter.new().choose_private_skill(cost_limited, public_facts)
	_expect((limited.get("action", {}) as Dictionary).get("skill_definition_id") == "skill.scope.damage", "exact cost filtering still excludes unaffordable ultimate")
	var unpaid: Dictionary = own.duplicate(true)
	unpaid["available_unreserved_assets"] = _six_assets(0)
	_scope_pair("no unreserved budget", unpaid, public_facts, false, "no_ready_private_skill")
	var used: Dictionary = own.duplicate(true)
	used["owned_monsters"][0]["batch_active_skill_used"] = true
	_scope_pair("batch skill already consumed", used, public_facts, false, "no_ready_private_skill")
	var spent: Dictionary = own.duplicate(true)
	for skill: Dictionary in spent["owned_monsters"][0]["private_skills"]:
		skill["state"] = "USED"
	_scope_pair("all private skills used", spent, public_facts, false, "no_ready_private_skill")
	var absent: Dictionary = own.duplicate(true)
	absent["owned_monsters"] = []
	_scope_pair("no deployed private source", absent, public_facts, false, "no_ready_private_skill")
	var healing: Dictionary = own.duplicate(true)
	healing["owned_monsters"][0]["private_skills"] = [{
		"skill_definition_id": "skill.scope.heal", "state": "READY", "effect_kind": "self_heal",
		"asset_cost_by_color": {"life": 1}, "target_contract": "self",
		"target_binding": {"target_kind": "monster", "target_id": "monster.scope.owner", "target_source_generation": 1},
		"ultimate": false}]
	_scope_pair("damaged own source may heal", healing, public_facts, true)
	healing["owned_monsters"][0]["hp"] = healing["owned_monsters"][0]["max_hp"]
	_scope_pair("full HP blocks self heal", healing, public_facts, false, "no_ready_private_skill")
	for terminal: String in CombatAIAdapter.TERMINAL_PHASES:
		var terminal_public: Dictionary = public_facts.duplicate(true)
		terminal_public["phase"] = terminal
		_scope_pair("terminal " + terminal, own, terminal_public, false, "terminal_combat_quiescent")
	for key: String in ["opponent_skill", "other_private_skill", "other_available_assets"]:
		var leaked: Dictionary = own.duplicate(true)
		leaked[key] = {"player.enemy": ["canary"]}
		_scope_pair("enemy private field rejection " + key, leaked, public_facts, false)
		var result: Dictionary = CombatAIAdapter.new().choose_private_skill(_scope_without_cards(leaked), public_facts)
		_expect(int(result.get("hidden_info_violation_count", 0)) == 1 and str(result.get("reason_code", "")).begins_with("own_facts_contains_opponent_private_field:"), "unchanged adapter privacy guard rejects " + key)
	for key: String in ["private_skill_zones_by_player", "opponent_skill_cooldowns"]:
		var leaked_public: Dictionary = public_facts.duplicate(true)
		leaked_public[key] = {"player.enemy": ["canary"]}
		_scope_pair("public private-field rejection " + key, own, leaked_public, false)
		var result: Dictionary = CombatAIAdapter.new().choose_private_skill(_scope_without_cards(own), leaked_public)
		_expect(int(result.get("hidden_info_violation_count", 0)) == 1, "public privacy rejection retains violation count")

func _test_owner_private_fact_scope_contract() -> void:
	var own: Dictionary = _scope_base_own()
	var zone: Array = (own["owned_monsters"] as Array).duplicate(true)
	for source: Dictionary in zone:
		source["skills"] = source["private_skills"]
		source.erase("private_skills")
		for skill: Dictionary in source["skills"]:
			skill["target_contract"] = {"target_kind": "enemy_public_facility"}
	var legal: Array = []
	for row: Dictionary in own["monster_card_options"]:
		for option: Dictionary in row["options"]:
			legal.append(option.duplicate(true))
	var runtime := FactsHarness.new()
	runtime.configure(ACTOR_ID, legal, zone, _six_assets(6))
	root.add_child(runtime)
	var authority_before: PackedByteArray = var_to_bytes(runtime.authority_probe())
	var legal_before: Array = runtime.legal_card_actions(ACTOR_ID)
	var default_facts: Dictionary = runtime.call("_combat_ai_private_facts", ACTOR_ID)
	var legal_calls_before: int = runtime.legal_probe_calls
	var narrow_facts: Dictionary = runtime.call("_combat_ai_private_facts", ACTOR_ID, false)
	_expect(runtime.legal_probe_calls == legal_calls_before, "false scope never invokes legal_card_actions")
	_expect(not (default_facts["monster_card_options"] as Array).is_empty(), "default scope builds actual prebound monster options")
	var explicit_full: Dictionary = runtime.call("_combat_ai_private_facts", ACTOR_ID, true)
	_expect(var_to_bytes(default_facts) == var_to_bytes(explicit_full), "default true preserves full facts exactly")
	var without_options: Dictionary = default_facts.duplicate(true)
	var narrow_without_options: Dictionary = narrow_facts.duplicate(true)
	for key: String in ["monster_card_options", "military_card_options", "military_options"]:
		_expect((narrow_facts[key] as Array).is_empty(), "only omitted unused card array " + key)
		without_options.erase(key)
		narrow_without_options.erase(key)
	_expect(var_to_bytes(without_options) == var_to_bytes(narrow_without_options), "all retained private fields, available unreserved assets, READY states and targets equal")
	_expect(var_to_bytes(CombatAIAdapter.new().choose_private_skill(default_facts, _scope_public())) == var_to_bytes(CombatAIAdapter.new().choose_private_skill(narrow_facts, _scope_public())), "actual Owner fact builder feeds identical complete private choice")
	_expect(var_to_bytes(legal_before) == var_to_bytes(runtime.legal_card_actions(ACTOR_ID)), "subsequent normal card legal query unchanged")
	_expect(var_to_bytes(default_facts) == var_to_bytes(runtime.call("_combat_ai_private_facts", ACTOR_ID)), "next full card query after narrow query unchanged")
	_expect(var_to_bytes(runtime.authority_probe()) == authority_before, "query optimization never mutates source zone, source legal cards or authority costs")
	runtime.queue_free()

func _test_actual_native_read_queries() -> void:
	var flow: Node = Composition.instantiate()
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(flow)
	await process_frame
	var parameters: Dictionary = {"player_count": 4, "seed": 900626424,
		"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}
	var start: Dictionary = flow.call("submit_intent", flow.call("issue_intent", "new_game.start", parameters)) as Dictionary
	_expect(bool(start.get("accepted", false)), "official native composition genesis for subsequent-query isolation")
	if bool(start.get("accepted", false)):
		var owner: Node = flow.get_node("V075RuntimeOwner")
		_expect(owner.get_script() == ScopeOwner and owner.get("_v076_projection_port") == flow, "read-query case uses native bound owner, not fixture subclass")
		var actor: String = str(owner.get("_local_player_id"))
		var legal_before: Array = owner.call("legal_card_actions", actor)
		var full_before: Dictionary = owner.call("_combat_ai_private_facts", actor)
		var kernel: Node = flow.get_node("V076DeterministicKernel")
		var authority_before: Dictionary = kernel.call("capture_snapshot") as Dictionary
		var narrow: Dictionary = owner.call("_combat_ai_private_facts", actor, false)
		var full_after: Dictionary = owner.call("_combat_ai_private_facts", actor)
		var authority_after: Dictionary = kernel.call("capture_snapshot") as Dictionary
		_expect(var_to_bytes(legal_before) == var_to_bytes(owner.call("legal_card_actions", actor)), "native subsequent legal card query remains complete and identical")
		_expect(var_to_bytes(full_before) == var_to_bytes(full_after), "native default AI card facts identical after narrow read")
		_expect(var_to_bytes(authority_before) == var_to_bytes(authority_after), "read only native narrow query preserves complete Kernel authority snapshot")
		var public_facts: Dictionary = owner.call("_combat_ai_public_facts")
		_expect(var_to_bytes(CombatAIAdapter.new().choose_private_skill(full_before, public_facts)) == var_to_bytes(CombatAIAdapter.new().choose_private_skill(narrow, public_facts)), "native genesis whole private result equivalence")
	flow.queue_free()
	await process_frame
