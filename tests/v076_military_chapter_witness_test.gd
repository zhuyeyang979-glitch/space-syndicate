extends SceneTree

# Contract and privacy fixture only: no Main, UI inputs, grants, purchases,
# progress writes or natural-gameplay/visual/fluency acceptance claims.
const Coordinator := preload("res://scripts/v076/chapter/v076_chapter_coordinator.gd")
const MilitaryWithdrawalIdentity := preload("res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd")
const Witness := preload("res://scripts/v076/chapter/v076_military_chapter_witness.gd")
const Objective := preload("res://scripts/v076/chapter/v076_military_chapter_objective.gd")
const InputOwner := preload("res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd")
const MissionCore := preload("res://scripts/v075/military/v075_military_mission_core.gd")
const FacilityCore := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const DamageBridge := preload("res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd")
const AssetCore := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const DbgCore := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const StateCodec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const MATCH := "match.chapter.four.contract"
const LOCAL := "player.local"
const ENEMY := "player.enemy"
const DEFINITION := "military.air_superiority_fighter.industry.rank_1"
const NATIVE_DEFINITION := "unit.military.air_superiority_fighter.rank_1"

class LocalContext:
	extends Node
	var _match_id := MATCH
	var context: Dictionary = {}
	func local_player_id() -> String:
		return str(context.get("local_player_id", ""))
	var withdrawal: Dictionary = {}
	func v076_chapter_military_witness_context() -> Dictionary:
		return context.duplicate(true)
	func v076_chapter_local_dbg_receipt(request_id: String) -> Dictionary:
		return withdrawal.duplicate(true) if withdrawal.get("request_id") == request_id else {}

var _checks := 0
var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var input_owner := InputOwner.new()
	var kernel := Node.new()
	var local_context := LocalContext.new()
	root.add_child(input_owner)
	root.add_child(kernel)
	root.add_child(local_context)
	var fixture := _native_core_fixture(input_owner.get_instance_id(), kernel.get_instance_id(), 0, 3)
	var witness := fixture.get("witness", {}) as Dictionary
	_expect(not witness.is_empty(), "native mission, damage bridge, consumed AssetCore and DBG withdrawal fixture produce bounded derived witness")
	if witness.is_empty():
		_finish()
		return
	_expect(bool(Witness.validation_report(witness).get("valid", false)), "native core fixture validates independently")
	_expect((witness.get("mission_lock") as Dictionary).get("card_definition_id") == NATIVE_DEFINITION and witness.get("card_definition_id") == DEFINITION, "native V06 mission identity stays distinct from the actual paid V075 catalog identity")
	var missing_catalog := (fixture.get("entry") as Dictionary).duplicate(true)
	(((missing_catalog.get("root_payload") as Dictionary).get("action_payload")) as Dictionary).erase("catalog_card_id")
	_expect(Witness.build_completed(fixture.get("context"), missing_catalog, fixture.get("asset"), fixture.get("damage"), fixture.get("withdrawal"), fixture.get("settlement_fingerprint"), input_owner.get_instance_id(), kernel.get_instance_id()).is_empty(), "missing native catalog binding cannot borrow the lock semantic identity")
	var mismatched_catalog := (fixture.get("entry") as Dictionary).duplicate(true)
	(((mismatched_catalog.get("root_payload") as Dictionary).get("action_payload")) as Dictionary)["catalog_card_id"] = "military.submarine_fleet.energy.rank_1"
	var mismatch_diagnostic: Dictionary = {}
	_expect(Witness.build_completed(fixture.get("context"), mismatched_catalog, fixture.get("asset"), fixture.get("damage"), fixture.get("withdrawal"), fixture.get("settlement_fingerprint"), input_owner.get_instance_id(), kernel.get_instance_id(), mismatch_diagnostic).is_empty() and mismatch_diagnostic.get("reason_code") == "military_chapter_witness_catalog_native_identity_mismatch", "another paid rank1 family is rejected at the canonical native/catalog binding")
	var original := var_to_bytes(witness)
	Witness.validation_report(witness)
	_expect(var_to_bytes(witness) == original, "validation never mutates native or derived data")
	_expect(not witness.has("root_payload") and not witness.has("kernel_state") and not witness.has("all_players"), "witness excludes full native ledger and other actors")
	var overkill := _native_core_fixture(input_owner.get_instance_id(), kernel.get_instance_id(), 3, 5)
	_expect(not (overkill.get("witness", {}) as Dictionary).is_empty(), "legitimate damage caps at facility max HP instead of requiring uncapped increase")
	for bad in ["foreign_actor", "wrong_match", "released_cost", "wrong_cost", "wrong_source_card", "duplicate_execution", "withdrawal_pending", "missing_withdrawal", "wrong_generation", "same_owner_target", "zero_sink", "repeat_sink", "private_warehouse", "native_mission_fizzle", "changed_native_signature", "unknown_field", "float_tick", "missing_native_owner"]:
		var value := witness.duplicate(true)
		var mission := value.get("mission_receipt") as Dictionary
		var lock := value.get("mission_lock") as Dictionary
		var consumed := value.get("asset_consumption") as Dictionary
		var damage := value.get("damage_settlement") as Dictionary
		var sink := (damage.get("facility_receipts") as Array)[0] as Dictionary
		match bad:
			"foreign_actor": value["actor_id"] = ENEMY
			"wrong_match": value["match_id"] = "match.unrelated"
			"released_cost": consumed["outcome"] = "released"
			"wrong_cost":
				var reservation := consumed.get("reservation_receipt") as Dictionary
				(reservation.get("reserved_asset_cost_by_color") as Dictionary)["industry"] = 0
				_seal(reservation, "receipt_fingerprint")
			"wrong_source_card": value["card_instance_id"] = "card.unpurchased"
			"duplicate_execution": value["execution_count"] = 2
			"withdrawal_pending": value["phase"] = "EXECUTED_ONCE"
			"missing_withdrawal": value["unit_withdrawal_applied"] = false
			"wrong_generation":
				var target := (lock.get("locked_facility_targets") as Array)[0] as Dictionary
				target["expected_generation"] = 99
				_seal(lock, "lock_fingerprint")
				mission["lock_fingerprint"] = lock.get("lock_fingerprint")
				_seal(mission, "receipt_fingerprint")
			"same_owner_target":
				((lock.get("locked_facility_targets") as Array)[0] as Dictionary)["expected_owner_player_id"] = LOCAL
				_seal(lock, "lock_fingerprint")
				mission["lock_fingerprint"] = lock.get("lock_fingerprint")
				_seal(mission, "receipt_fingerprint")
			"zero_sink": sink["applied_damage"] = 0
			"repeat_sink": sink["effect_application_count"] = 2
			"private_warehouse": sink["warehouse_stock"] = ["secret.enemy.item"]
			"native_mission_fizzle":
				mission["outcome"] = "fizzled"
				_seal(mission, "receipt_fingerprint")
			"changed_native_signature": mission["receipt_fingerprint"] = "a".repeat(64)
			"unknown_field": value["public_batch_entry_count"] = 0
			"float_tick": value["execution_tick"] = 4.0
			"missing_native_owner": value["native_input_owner_instance_id"] = 0
		_seal(sink, "receipt_fingerprint")
		_native_seal(damage, "settlement_fingerprint")
		_seal(value, "witness_fingerprint")
		_expect(not bool(Witness.validation_report(value).get("valid", false)), "reject bounded witness: " + bad)
	local_context.context = fixture.get("context", {}) as Dictionary
	local_context.withdrawal = fixture.get("withdrawal", {}) as Dictionary
	input_owner.set("_configured", true)
	input_owner.set("_kernel", kernel)
	input_owner.set("_facility_damage_intent_owner", local_context)
	input_owner.set("_settlement_fingerprint_by_id", {witness.get("submission_id"): witness.get("native_settlement_fingerprint")})
	input_owner.call("_capture_completed_local_chapter_military_witness", fixture.get("entry"), fixture.get("asset"), fixture.get("damage"), fixture.get("settlement_fingerprint"))
	var own := input_owner.completed_local_military_chapter_witness(str(witness.get("submission_id")))
	_expect(own == witness, "readonly getter returns only current local settled witness")
	own["actor_id"] = ENEMY
	_expect(input_owner.completed_local_military_chapter_witness(str(witness.get("submission_id"))).get("actor_id") == LOCAL, "getter detaches caller mutations")
	_expect(input_owner.completed_local_military_chapter_witness("unknown").is_empty(), "unknown/other submission identity reveals nothing")
	local_context.context["local_player_id"] = ENEMY
	_expect(input_owner.completed_local_military_chapter_witness(str(witness.get("submission_id"))).is_empty(), "actual current local identity change rejects prior witness")
	local_context.context["local_player_id"] = LOCAL
	local_context.context["match_id"] = "match.new"
	_expect(input_owner.completed_local_military_chapter_witness(str(witness.get("submission_id"))).is_empty(), "new match cannot reuse prior completion")
	local_context.context["match_id"] = MATCH
	local_context.context["chapter_id"] = ""
	_expect(input_owner.completed_local_military_chapter_witness(str(witness.get("submission_id"))).is_empty(), "standard mode cannot access chapter witness")
	local_context.context = fixture.get("context", {}) as Dictionary
	var contract := Catalog.start_contract(Witness.FOURTH_CHAPTER_ID)
	var objective := Objective.new()
	_expect(bool(objective.initialize(contract, MATCH, LOCAL).get("accepted", false)), "validated fourth objective initializes")
	_expect(not bool(objective.observe_completed_private_action(witness).get("accepted", true)), "native combat without prior purchase and DBG draw cannot award chapter")
	_expect(not bool(Objective.validate_completion({"chapter_id": Witness.FOURTH_CHAPTER_ID}).get("valid", true)), "partial/client-authored chapter payload rejected")
	_test_result_outcome(fixture, overkill, input_owner.get_instance_id(), kernel.get_instance_id(), local_context)
	input_owner.queue_free()
	kernel.queue_free()
	local_context.queue_free()
	await process_frame
	_finish()

func _test_result_outcome(first: Dictionary, overkill: Dictionary, owner_id: int, kernel_id: int, local_context: LocalContext) -> void:
	var coordinator := Coordinator.new()
	coordinator._owner = local_context
	coordinator._active_id = Catalog.FOURTH_CHAPTER_ID
	coordinator._contract = Catalog.start_contract(Catalog.FOURTH_CHAPTER_ID)
	coordinator._objective_match_id = MATCH
	coordinator._objective_local_player_id = LOCAL
	var first_goal := _display_objective(first)
	var second_goal := _display_objective(_native_core_fixture(owner_id, kernel_id, 0, 5, true))
	var destroyed_goal := _display_objective(overkill)
	var first_completion := first_goal.snapshot()["completion"] as Dictionary
	var valid_fixtures := not first_completion.is_empty() and not (second_goal.snapshot()["completion"] as Dictionary).is_empty() and not (destroyed_goal.snapshot()["completion"] as Dictionary).is_empty()
	_expect(valid_fixtures, "controlled current objectives validate positive native sinks for single, multi and destroyed outcomes")
	coordinator._objective = first_goal
	var previous_locale := TranslationServer.get_locale()
	TranslationServer.set_locale("zh_Hans")
	var first_text := coordinator._chapter_completion_message(true)
	_expect(first_text.contains("本次攻击命中 1 座敌方设施，击毁 0 座。"), "one surviving facility is one hit and zero destroyed")
	coordinator._progress = {"completed_by_chapter": {Catalog.FOURTH_CHAPTER_ID: first_completion.duplicate(true)}}
	var original_progress := var_to_bytes(coordinator._progress)
	coordinator._objective = second_goal
	var replay_text := coordinator._chapter_completion_message(true)
	_expect(replay_text.contains("本次攻击命中 3 座敌方设施，击毁 0 座。") and not replay_text.contains("命中 1 座"), "replay shows three current targets instead of the first win or five damage points")
	_expect(var_to_bytes(coordinator._progress) == original_progress and replay_text.contains("进度已保存"), "showing a replay leaves the first win bytes and saved status intact")
	_expect(not replay_text.contains("facility.enemy.") and not replay_text.contains("submission.chapter."), "result copy excludes private native identifiers")
	coordinator._objective = destroyed_goal
	coordinator._save_message = "测试存储不可用"
	var overkill_text := coordinator._chapter_completion_message(false)
	_expect(overkill_text.contains("本次攻击命中 1 座敌方设施，击毁 1 座。") and overkill_text.contains("进度未能保存：测试存储不可用"), "capped lethal damage counts one destruction and retains the real save failure")
	coordinator._objective = Objective.new()
	_expect(_unknown_outcome(coordinator._chapter_completion_message(true)), "missing current mission cannot borrow the first win or claim zero hits")
	coordinator._objective = first_goal
	local_context._match_id = "match.after.replay"
	_expect(_unknown_outcome(coordinator._chapter_completion_message(true)), "a changed live match cannot reuse a valid earlier mission")
	local_context._match_id = MATCH
	local_context.context["local_player_id"] = ENEMY
	_expect(_unknown_outcome(coordinator._chapter_completion_message(true)), "a changed local seat cannot display another player's valid result")
	local_context.context["local_player_id"] = LOCAL
	var changed := first_completion.duplicate(true)
	if not changed.is_empty():
		var actual_witness := changed["military_native_witness"] as Dictionary
		var damage := actual_witness["damage_settlement"] as Dictionary
		(damage["facility_receipts"][0] as Dictionary)["facility_destroyed"] = true
	first_goal.set("_completion", changed)
	_expect(_unknown_outcome(coordinator._chapter_completion_message(true)), "a modified native damage receipt cannot become a reported destruction")
	TranslationServer.set_locale("en")
	_expect(coordinator._chapter_completion_message(true).contains("The facility damage could not be verified."), "English rejects a changed damage witness")
	coordinator._objective = second_goal
	_expect(coordinator._chapter_completion_message(true).contains("Opposing facilities · 3 hit, 0 destroyed."), "English formats the current distinct hit and destroyed counts")
	TranslationServer.set_locale(previous_locale)
	coordinator.free()


func _unknown_outcome(message: String) -> bool:
	return message.contains("本次攻击的设施战果未能核实。") and not message.contains("本次攻击命中")


func _display_objective(fixture: Dictionary) -> Objective:
	# This component test supplies a sealed acquisition proof and local draw projection.
	# The region attack, its damage sinks, and the withdrawn card use the native cores above.
	var objective := Objective.new()
	objective.initialize(Catalog.start_contract(Catalog.FOURTH_CHAPTER_ID), MATCH, LOCAL)
	var witness := fixture.get("witness", {}) as Dictionary
	if witness.is_empty():
		return objective
	var card_id := str(witness["card_instance_id"])
	var acquisition := {
		"schema": "V076ChapterTrackAcquisitionProofV1", "card_instance_id": card_id, "card_definition_id": DEFINITION,
		"source_track_instance_id": "track.fixture", "owner_player_id": LOCAL, "acquired_batch_id": "batch.%s.0001" % MATCH,
		"source_receipt_id": "receipt.fixture", "source_authority_request_id": "request.fixture",
		"source_receipt_fingerprint": "a".repeat(64), "composite_receipt_fingerprint": "b".repeat(64),
		"presentation_receipt_id": "presentation.fixture", "presentation_receipt_fingerprint": "c".repeat(64),
	}
	_seal(acquisition, "proof_fingerprint")
	(objective.get("_acquired_by_card_id") as Dictionary)[card_id] = acquisition
	var native := fixture["draw_receipt"] as Dictionary
	var presentation := {
		"schema": "V076OwnerPrivateCardLifecyclePresentationReceiptV1", "accepted": true, "event_kind": "CARD_DRAW",
		"receipt_scope": "owner_private", "privacy_class": "CURRENT_PLAYER", "current_player_authorized": true,
		"owner_player_id": LOCAL, "source_zone": "draw_pile", "target_zone": "hand", "batch_id": "batch.%s.0002" % MATCH,
		"source_authority_receipt_id": native["request_id"], "source_receipt_fingerprint": native["receipt_fingerprint"],
		"source_authority_receipt_fingerprint": native["receipt_fingerprint"], "refill_count": native["refill_count"],
		"projection_card_count": 1, "drawn_card_projections": [{"instance_id": card_id, "definition_id": DEFINITION}],
	}
	_seal(presentation, "receipt_fingerprint")
	objective.observe_card_draw(presentation, native)
	objective.observe_completed_private_action(witness)
	return objective


func _native_core_fixture(owner_id: int, kernel_id: int, initial_damage: int, damage_budget: int, multi_target: bool = false) -> Dictionary:
	# These native cores run on isolated synthetic state. The DBG card identity
	# is generic and the acquisition route is deliberately absent; it cannot
	# complete the production chapter. This tests witness contracts, not play.
	var dbg := DbgCore.new()
	dbg.initialize(LOCAL, 20260930)
	var dbg_state := dbg.get("_state") as Dictionary
	var card_id := str(((dbg_state.get("hand") as Array)[0] as Dictionary).get("instance_id"))
	var submission_id := "submission.chapter.four.fixture.%d.%d" % [initial_damage, damage_budget]
	var withdrawal_intent := dbg.create_intent(MilitaryWithdrawalIdentity.request_id(submission_id, LOCAL, card_id), LOCAL, DbgCore.ACTION_PLAY_CARD, {"instance_id": card_id})
	var withdrawal := dbg.apply_intent(withdrawal_intent)
	var reservation_id := "reservation.private.direct.action.%s" % submission_id
	var context := {"chapter_id": Witness.FOURTH_CHAPTER_ID, "match_id": MATCH, "local_player_id": LOCAL, "batch_id": "batch.%s.0004" % MATCH}
	var players := [LOCAL, ENEMY]
	var cost := _colors(2)
	var asset_state := AssetCore.create_state("batch.%s.0004" % MATCH, players, players, {LOCAL: _colors(2), ENEMY: _colors(0)})
	var request := {"schema_version": 1, "contract_id": AssetCore.PRIVATE_DIRECT_ACTION_RESERVATION_REQUEST_ID, "reservation_id": reservation_id, "request_id": "request." + submission_id,
		"owner_player_id": LOCAL, "source_instance_id": card_id, "source_generation": 1, "asset_snapshot_revision": int(asset_state.get("revision", 0)), "asset_cost_by_color": cost,
		"purpose": "private_direct_action", "request_fingerprint": "c".repeat(64)}
	_seal(request, "reservation_request_fingerprint")
	var reserved := AssetCore.prepare_private_direct_action_asset_reservation(asset_state, request)
	asset_state = reserved.get("state", {}) as Dictionary
	var settlement_intent := {"schema_version": 1, "contract_id": AssetCore.PRIVATE_DIRECT_ACTION_SETTLEMENT_INTENT_ID, "settlement_intent_id": "settlement." + submission_id,
		"reservation_id": reservation_id, "request_id": request.get("request_id"), "owner_player_id": LOCAL, "source_instance_id": card_id, "action": "commit", "asset_cost_by_color": cost,
		"full_reservation_release": false, "effect_receipt_id": "effect.receipt." + submission_id}
	_seal(settlement_intent, "settlement_fingerprint")
	var settled := AssetCore.commit_private_direct_action_asset_reservation(asset_state, settlement_intent)
	var asset := {"accepted": true, "authorized": true, "committed": true, "transaction_id": reservation_id, "revision": int((settled.get("state", {}) as Dictionary).get("revision", 0)),
		"reservation_receipt": reserved.get("reservation_receipt", {}), "outcome": "consumed", "settlement_receipt": settled.get("receipt", {})}
	var facility_id := "facility.enemy.factory.industry"
	var slot := FacilityCore.build_occupied_slot("region.001", 1, "factory", "industry", 1, facility_id, 1, ENEMY, 1, 1, initial_damage, "sunlit")
	var slots := [slot]
	var public_facilities := [{"facility_id": facility_id, "facility_generation": 1, "owner_player_id": ENEMY, "region_id": "region.001", "facility_type": "factory", "industry_id": "industry", "status": "active"}]
	if multi_target:
		for color in ["energy", "life"]:
			var id := "facility.enemy.factory.%s" % color
			slots.append(FacilityCore.build_occupied_slot("region.001", 1, "factory", color, 1, id, 1, ENEMY, 1, 1, 0, "sunlit"))
			public_facilities.append({"facility_id": id, "facility_generation": 1, "owner_player_id": ENEMY, "region_id": "region.001", "facility_type": "factory", "industry_id": color, "status": "active"})
	var facility_state := FacilityCore.lock_batch("batch.%s.0004" % MATCH, players, players, {LOCAL: [], ENEMY: []}, slots)
	var mission_request := MissionCore.build_region_request("request.mission." + submission_id, "mission." + submission_id, LOCAL, card_id, "slot.private." + submission_id, reservation_id, "region.001")
	var authority := MissionCore.build_card_authority(NATIVE_DEFINITION, 1, damage_budget, 3, "effect." + submission_id, 2)
	var lock := MissionCore.lock_region_assault(mission_request, authority, 1, public_facilities)
	var mission := MissionCore.resolve_region_assault(lock, public_facilities)
	var bridge_state := DamageBridge.create_state(facility_state)
	var sinks: Array = []
	for intent in mission.get("facility_damage_intents", []) as Array:
		var applied := DamageBridge.apply_intent(bridge_state, intent as Dictionary)
		bridge_state = applied.get("state", {}) as Dictionary
		sinks.append(applied.get("receipt", {}))
	var damage := {"accepted": true, "reason": "", "input_fingerprint": StateCodec.fingerprint({"submission_id": submission_id, "mission_receipt_fingerprint": str(mission.get("receipt_fingerprint", "")), "facility_damage_intents": mission.get("facility_damage_intents", []), "monster_damage_intents": []}),
		"facility_intent_count": sinks.size(), "facility_receipts": sinks, "monster_intent_count": 0, "monster_receipts": [], "direct_reducer_mutation_count": 0}
	_native_seal(damage, "settlement_fingerprint")
	var transition := "d".repeat(64)
	var native_settlement := StateCodec.fingerprint({"submission_id": submission_id, "receipt_fingerprint": str(mission.get("receipt_fingerprint", "")), "withdrawal_transition_fingerprint": transition, "damage_settlement_fingerprint": str(damage.get("settlement_fingerprint", ""))})
	var entry := {"submission_id": submission_id, "actor_id": LOCAL, "action_kind": "MILITARY", "phase": "WITHDRAWAL_READY", "root_payload": {"action_payload": {"mission_lock": lock, "catalog_card_id": DEFINITION}}, "request_fingerprint": "e".repeat(64),
		"root_authority_sequence": 1, "intake_tick": 1, "arrival_tick": 2, "execution_tick": 3, "withdrawal_ready_tick": 4, "execution_count": 1, "withdrawal_intent_count": 1,
		"transition_order": ["INTAKE_ACCEPTED", "ARRIVED", "EXECUTED_ONCE", "WITHDRAWAL_READY"], "last_transition_fingerprint": transition, "mission_receipt": mission}
	var witness := Witness.build_completed(context, entry, asset, damage, withdrawal, native_settlement, owner_id, kernel_id)
	var draw := dbg.apply_intent(dbg.create_authority_intent("request.fixture.refill", DbgCore.ACTION_COMPLETE_BATCH))
	return {"draw_receipt": draw, "context": context, "entry": entry, "asset": asset, "damage": damage, "withdrawal": withdrawal, "settlement_fingerprint": native_settlement, "witness": witness}

func _colors(industry_amount: int) -> Dictionary:
	return {"life": 0, "energy": 0, "industry": industry_amount, "technology": 0, "commerce": 0, "shipping": 0}

func _seal(value: Dictionary, field: String) -> void:
	value.erase(field)
	value[field] = Identity.canonical_sha256(value)

func _native_seal(value: Dictionary, field: String) -> void:
	value.erase(field)
	value[field] = StateCodec.fingerprint(value)

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _finish() -> void:
	print("V076_MILITARY_CHAPTER_WITNESS_TEST|checks=%d|failures=%d|natural_gameplay=false|visual_acceptance=false" % [_checks, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)