extends SceneTree

# Source draft only: component regression, not a natural Main/gameplay result.
const Core := preload("res://scripts/v075/military/v075_military_mission_core.gd")
const Original := preload("res://tests/fixtures/v076_military_original_mission_core_positive_allocation_reference.gd")
const Captured := preload("res://tests/fixtures/v076_military_positive_allocation_captured_048.gd")
const DamageCore := preload("res://scripts/v075/combat/v075_combat_damage_core.gd")
const DamageIntent := preload("res://scripts/v075/combat/facility_combat_damage_intent_v1.gd")
const REFERENCE_SHA := "00A7C03FC3EB6CA46F3745BD15AC367C54271A5E62FC25AEEBBED164743F0544"
const CAPTURED_SHA := "B37F3B301B04959C80B2895F4E059EEFA6B9B3170BBC375D2C0710170AD06A50"
const BASELINE_SOURCE_SHA := "E18A873DBCC6A9924297FED36ABDB57EE4CD8E45760F987AF48E5BEFDBF9E72B"
var _failures: Array[String] = []
var _checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_expect(FileAccess.get_sha256("res://scripts/v075/military/v075_military_mission_core.gd").to_upper() == "CE8899F979DA72DBEB3C62EC42D2ACBAD9EAF8CD53366C26C35F0037A972442B", "actual installed candidate complete source pin")
	_expect(FileAccess.get_sha256("res://tests/fixtures/v076_military_original_mission_core_positive_allocation_reference.gd").to_upper() == REFERENCE_SHA, "classless original reference source is pinned")
	_expect(FileAccess.get_sha256("res://tests/fixtures/v076_military_positive_allocation_captured_048.gd").to_upper() == CAPTURED_SHA, "captured048 integer-literal fixture is pinned")
	if _failures.is_empty():
		_captured_counterexample()
		_positive_parity_case("equal8", 8, 8, [1, 1, 1, 1, 1, 1, 1, 1])
		_positive_parity_case("remainder11", 11, 8, [2, 2, 2, 1, 1, 1, 1, 1])
		_positive_parity_case("few2", 5, 2, [3, 2])
		_positive_parity_case("single1", 5, 1, [5])
		_positive_parity_case("existing8of3", 8, 3, [3, 3, 2])
		_rejection_parity_cases()
	print("V076_MILITARY_POSITIVE_ALLOCATION_REGRESSION|scope=COMPONENT_ONLY|status=%s|checks=%d|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)


func _captured_counterexample() -> void:
	var locked: Dictionary = Captured.LOCK.duplicate(true)
	var public_targets: Array = Captured.PUBLIC_TARGETS.duplicate(true)
	_expect(bool(Original.mission_lock_validation_report(locked).get("valid", false)), "048 unchanged native lock validates in original")
	_expect(bool(Core.mission_lock_validation_report(locked).get("valid", false)), "048 unchanged native lock validates in candidate")
	_expect(locked.get("region_strike_damage_budget") == 5 and (locked.get("locked_facility_targets") as Array).size() == 8 and public_targets.size() == 8, "048 is the real budget5/eight-locked-target counterexample")
	for view: Dictionary in public_targets:
		_expect(not Original._public_facility_view(view).is_empty(), "048 projected public facility is legal: " + str(view.get("facility_id")))
	var lock_before := var_to_bytes(locked)
	var public_before := var_to_bytes(public_targets)
	var old := Original.resolve_region_assault(locked, public_targets)
	_expect(var_to_bytes(locked) == lock_before and var_to_bytes(public_targets) == public_before, "original resolve preserves captured inputs")
	_expect(old.get("outcome") == Captured.ORIGINAL_OUTCOME and old.get("reason_code") == Captured.ORIGINAL_REASON and old.get("outcome") == "fizzled", "original reproduces048 facility_damage_intent_build_failed")
	_validate_receipt(old, "048 original fizzle")
	var receipt := Core.resolve_region_assault(locked, public_targets)
	_expect(var_to_bytes(locked) == lock_before and var_to_bytes(public_targets) == public_before, "candidate preserves all captured lock/public bytes")
	_assert_positive(locked, receipt, [1, 1, 1, 1, 1], "048 positive5of8")
	# Original and candidate keep the same complete native receipt schema/bindings.
	_expect(receipt.size() == Original.RECEIPT_FIELDS.size(), "048 receipt retains exact original field count")
	for field: String in Original.RECEIPT_FIELDS:
		_expect(receipt.has(field), "048 receipt retains field " + field)
	for field: String in ["schema_version", "contract_id", "ruleset_id", "combat_receipt_id", "mission_id", "task_kind", "owner_player_id", "card_instance_id", "target_region_id", "expected_region_revision", "locked_enemy_facility_ids", "facility_generations", "target_monster_source_instance_id", "target_source_generation", "target_monster_revision", "target_monster_owner_player_id", "public_target_region_id", "lock_fingerprint", "monster_damage_intents", "locked_target_count", "retarget_count", "persistent_source_count", "bound_action_count", "direct_facility_write_count", "direct_dbg_write_count", "mission_state_after", "dbg_lifecycle_intent"]:
		_expect(var_to_bytes(receipt.get(field)) == var_to_bytes(old.get(field)), "048 immutable receipt binding " + field)
	for pair in [["military_withdrawal_intent", "reason_code", "military_region_assault_resolved"], ["asset_settlement_intent", "policy_id", "existing_normal_action_success"]]:
		var current: Dictionary = (receipt.get(str(pair[0])) as Dictionary).duplicate(true)
		var previous: Dictionary = (old.get(str(pair[0])) as Dictionary).duplicate(true)
		_expect(current.get(str(pair[1])) == pair[2], "048 normal success transition " + str(pair[0]))
		current.erase(str(pair[1]))
		previous.erase(str(pair[1]))
		_expect(var_to_bytes(current) == var_to_bytes(previous), "048 all other nested receipt binding bytes " + str(pair[0]))
	_expect((receipt.get("locked_enemy_facility_ids") as Array).size() == 8 and (receipt.get("facility_generations") as Dictionary).size() == 8 and receipt.get("resolved_target_count") == 8, "zero-allocation targets remain all eight locked/resolved bindings")
	var reversed := public_targets.duplicate(true)
	reversed.reverse()
	_expect(var_to_bytes(Core.resolve_region_assault(locked, reversed)) == var_to_bytes(receipt), "public input order does not change the ordered positive receipt")


func _positive_parity_case(tag: String, budget: int, count: int, expected: Array) -> void:
	var facilities := _facilities(count)
	var locked := _factory_lock(tag, budget, facilities)
	var before := var_to_bytes({"lock": locked, "facilities": facilities})
	var receipt := Core.resolve_region_assault(locked, facilities)
	var original := Original.resolve_region_assault(locked, facilities)
	_assert_positive(locked, receipt, expected, tag)
	_expect(var_to_bytes(receipt) == var_to_bytes(original), tag + " complete original receipt byte parity")
	_expect(var_to_bytes({"lock": locked, "facilities": facilities}) == before, tag + " inputs immutable")


func _assert_positive(locked: Dictionary, receipt: Dictionary, expected: Array, tag: String) -> void:
	_expect(receipt.get("outcome") == "resolved" and receipt.get("reason_code") == "military_region_assault_resolved", tag + " resolves through the native damage builder")
	_validate_receipt(receipt, tag)
	var intents := receipt.get("facility_damage_intents", []) as Array
	var targets := locked.get("locked_facility_targets", []) as Array
	_expect(intents.size() == expected.size(), tag + " exact positive intent count")
	var sum := 0
	var expected_allocations: Array = []
	for index in range(expected.size()):
		var target := targets[index] as Dictionary
		expected_allocations.append({"target_facility_id": target.get("target_facility_id"), "expected_generation": target.get("expected_generation"), "damage_amount": expected[index]})
		if index >= intents.size():
			continue
		var intent := intents[index] as Dictionary
		var amount := int(intent.get("damage_amount", 0))
		_expect(amount == int(expected[index]) and amount > 0 and intent.get("target_facility_id") == target.get("target_facility_id") and intent.get("expected_generation") == target.get("expected_generation"), tag + " ordered exact positive allocation " + str(index))
		_expect(bool(DamageIntent.validation_report(intent).get("valid", false)), tag + " positive intent keeps the original strict validator")
		sum += amount
	var oracle := DamageCore.build_facility_damage_batch(str(locked.get("source_effect_id")), str(receipt.get("combat_receipt_id")), "military_region_assault", expected_allocations)
	_expect(bool(oracle.get("accepted", false)) and var_to_bytes(intents) == var_to_bytes(oracle.get("intents", [])), tag + " all intent fields match native positive-allocation factory")
	_expect(sum == int(locked.get("region_strike_damage_budget")) and receipt.get("allocated_damage_total") == sum, tag + " exact conserved budget")
	_expect(receipt.get("locked_target_count") == targets.size() and receipt.get("resolved_target_count") == targets.size(), tag + " entire legal locked set remains resolved")


func _rejection_parity_cases() -> void:
	var facilities := _facilities(8)
	var locked := _factory_lock("rejection", 8, facilities)
	var stale := facilities.duplicate(true)
	(stale[0] as Dictionary)["facility_generation"] = 2
	for row in [["empty current", []], ["stale generation", stale]]:
		var receipt := Core.resolve_region_assault(locked, row[1] as Array)
		var original := Original.resolve_region_assault(locked, row[1] as Array)
		_expect(receipt.get("outcome") == "fizzled" and receipt.get("reason_code") == "locked_facility_target_invalid", str(row[0]) + " keeps original rejection reason")
		_expect(var_to_bytes(receipt) == var_to_bytes(original), str(row[0]) + " full receipt byte parity")
		_validate_receipt(receipt, str(row[0]))
	_expect(var_to_bytes(Core.resolve_region_assault({}, facilities)) == var_to_bytes(Original.resolve_region_assault({}, facilities)) and Core.resolve_region_assault({}, facilities).get("reason_code") == "military_region_lock_invalid", "empty invalid lock keeps original rejection bytes/reason")
	var request := Core.build_region_request("request.zero", "mission.zero", "player.one", "card.zero", "slot.zero", "reservation.zero", "region.006")
	var zero := Core.build_card_authority("military.line.rank.1", 1, 0, 3, "effect.zero", 2)
	var original_zero := Original.build_card_authority("military.line.rank.1", 1, 0, 3, "effect.zero", 2)
	_expect(zero.is_empty() and var_to_bytes(zero) == var_to_bytes(original_zero), "zero damage authority remains rejected with original bytes")
	var rejected := Core.lock_region_assault(request, zero, 12, facilities)
	_expect(rejected.get("reason_code") == "military_card_authority_invalid" and var_to_bytes(rejected) == var_to_bytes(Original.lock_region_assault(request, original_zero, 12, facilities)), "zero-invalid lock keeps original reason and full byte parity")
	var valid_authority := Core.build_card_authority("military.line.rank.1", 1, 5, 3, "effect.empty", 2)
	var empty := Core.lock_region_assault(request, valid_authority, 12, [])
	_expect(empty.get("reason_code") == "military_region_has_no_enemy_facility" and var_to_bytes(empty) == var_to_bytes(Original.lock_region_assault(request, valid_authority, 12, [])), "empty lock factory keeps original refusal bytes/reason")
	var invalid_allocation := [{"target_facility_id": "facility.enemy.00", "expected_generation": 1, "damage_amount": 0}]
	_expect(not bool(DamageCore.build_facility_damage_batch("effect.zero", "combat.zero", "military_region_assault", invalid_allocation).get("accepted", false)), "the actual native batch builder still rejects a zero damage intent")


func _factory_lock(tag: String, budget: int, facilities: Array) -> Dictionary:
	# Same legal production constructor sequence used by the existing budget test.
	var request := Core.build_region_request("request." + tag, "mission." + tag, "player.one", "card." + tag, "slot." + tag, "reservation." + tag, "region.006")
	var original_request := Original.build_region_request("request." + tag, "mission." + tag, "player.one", "card." + tag, "slot." + tag, "reservation." + tag, "region.006")
	var authority := Core.build_card_authority("military.line.rank.2", 2, budget, 4, "effect." + tag, 3)
	var original_authority := Original.build_card_authority("military.line.rank.2", 2, budget, 4, "effect." + tag, 3)
	var locked := Core.lock_region_assault(request, authority, 12, facilities)
	_expect(var_to_bytes(request) == var_to_bytes(original_request) and var_to_bytes(authority) == var_to_bytes(original_authority) and var_to_bytes(locked) == var_to_bytes(Original.lock_region_assault(original_request, original_authority, 12, facilities)), tag + " factory request/authority/full lock byte parity")
	_expect(bool(Core.mission_lock_validation_report(locked).get("valid", false)), tag + " factory lock is genuinely legal")
	return locked


func _facilities(count: int) -> Array:
	var facilities: Array = []
	for index in range(count):
		facilities.append({"facility_id": "facility.enemy.%02d" % index, "facility_generation": 1, "owner_player_id": "player.two", "region_id": "region.006", "facility_type": ["factory", "market", "warehouse"][index % 3], "industry_id": "life", "status": "active"})
	return facilities


func _validate_receipt(receipt: Dictionary, tag: String) -> void:
	_expect(bool(Core.receipt_validation_report(receipt).get("valid", false)) and bool(Original.receipt_validation_report(receipt).get("valid", false)), tag + " strict candidate and original receipt validators")
	_expect(bool(Core.lifecycle_intents_validation_report(receipt).get("valid", false)) and bool(Original.lifecycle_intents_validation_report(receipt).get("valid", false)), tag + " strict candidate and original lifecycle validators")


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
