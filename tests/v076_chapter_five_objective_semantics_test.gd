extends SceneTree

# Schema/semantic counterexamples, not a natural game or visual acceptance.
# Native FacilityCore/BatchCore/MonsterCore transitions below are pure local
# fixtures. Synthetic track, DBG and asset rows never enter Main or any Owner.
const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const Objective := preload("res://scripts/v076/chapter/v076_integrated_chapter_objective.gd")
const MonsterCore := preload("res://scripts/v075/monster/v075_monster_source_core.gd")
const CombatCatalog := preload("res://scripts/v075/combat/v075_combat_catalog.gd")
const CardRegistry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const CapacityPort := preload("res://scripts/v075/monster/v075_character_monster_capacity_port.gd")
const BatchCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const FacilityCore := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const AssetCore := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const DbgCore := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const TrackCore := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const TrackPort := preload("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd")
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const MapRequest := preload("res://scripts/v074/map/map_genesis_request_v1.gd")
const Setup := preload("res://scripts/v076/chapter/v076_chapter_runtime_setup_contract.gd")
const MATCH_ID := "match.chapter.five.semantic"
const LOCAL_ID := "player.local"
const PLAYERS := [LOCAL_ID, "player.ai.1", "player.ai.2", "player.ai.3"]
const BATCH_ID := "batch.match.chapter.five.semantic.0003"
const DEFINITION_ID := "monster.spore_tide_emperor.life.rank_1"
const CARD_ID := "card.fixture.monster.fifth"

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var contract := Catalog.start_contract(Objective.INTEGRATED_CHAPTER_ID)
	_expect(not contract.is_empty(), "fifth must be a real Catalog contract, never a forged third")
	if contract.is_empty():
		_finish()
		return
	var parameters := contract.get("game_parameters", {}) as Dictionary
	var map_request := MapRequest.build(int(parameters.get("map_seed", -1)), int(parameters.get("region_count", -1)), str(parameters.get("geography_complexity", "")), str(parameters.get("land_ocean_profile", "")))
	_expect(bool(MapRequest.normalize(map_request).get("accepted", false)), "native request accepts the explicit 18-region COMPLEX ARCHIPELAGO map")
	_expect(parameters.get("region_count") == 18 and parameters.get("geography_complexity") == "COMPLEX" and parameters.get("land_ocean_profile") == "ARCHIPELAGO", "fifth declares the actual spatial variation")
	var setup := Setup.resolve(contract, parameters, LOCAL_ID, PLAYERS)
	_expect(setup.get("accepted") == true and setup.get("character_semantics_by_player") == {}, "default fifth setup grants no capacity or resources")
	var fixture := _fixture("starter")
	var completion := fixture.get("completion", {}) as Dictionary
	_expect(bool(Objective.validate_integrated_completion(completion).get("valid", false)), "cross-region native Starter builds + same-color purchased/drawn/paid active monster validate")
	if completion.is_empty():
		_finish()
		return
	var adapter := fixture.get("adapter") as RefCounted
	var before := var_to_bytes(fixture.get("monster_state"))
	Objective.validate_integrated_completion(completion)
	_expect(before == var_to_bytes(fixture.get("monster_state")), "validator never mutates native state")
	_expect(not bool(adapter.call("observe_committed_batch", fixture.get("batch"), {"checkpoint_fingerprint": "a".repeat(64)}, fixture.get("asset_stub")).get("accepted", true)), "production observer rejects fixture checkpoint and non-authoritative asset stub")
	var alternate := _fixture("paid")
	_expect(bool(Objective.validate_integrated_completion(alternate.get("completion", {})).get("valid", false)), "normal paid L1 facility is a legal alternative, not a mandatory reward route")
	var higher_rank := _fixture("paid_rank2")
	_expect(bool(Objective.validate_integrated_completion(higher_rank.get("completion", {})).get("valid", false)), "existing normal rank2 build and its registered cost also count; no hidden L1-only restriction")
	var same_batch_draw := _fixture("same_purchase_draw_batch")
	_expect(bool(Objective.validate_integrated_completion(same_batch_draw.get("completion", {})).get("valid", false)), "native end-of-purchase-batch refill can draw the just-purchased discard card before its later deployment")
	for layout in ["same_region", "wrong_color"]:
		var wrong := _fixture(layout)
		_expect(not bool(Objective.validate_integrated_completion(wrong.get("completion", {})).get("valid", true)), "fully native but irrelevant facility choices cannot complete: " + layout)
	for invalid_kind in ["lost_facility", "foreign_facility", "duplicate_facility", "missing_build", "build_fizzle", "asset_refund", "downed_monster", "foreign_monster", "unbought_card", "missing_draw", "wrong_drawn_card", "future_purchase_draw_batch", "same_draw_deploy_batch", "capacity_bonus", "future_facility_build", "duplicate_action", "float_action_count", "changed_fingerprint"]:
		var candidate := completion.duplicate(true)
		var builds := candidate.get("facility_build_evidence") as Array
		var slots := candidate.get("current_owned_facility_slots") as Array
		var deployment := candidate.get("monster_deployment_evidence") as Dictionary
		var source := candidate.get("active_monster_source") as Dictionary
		var draw := candidate.get("monster_draw_proof") as Dictionary
		var acquisition := (candidate.get("acquisition_proofs") as Array)[0] as Dictionary
		match invalid_kind:
			"lost_facility":
				var slot := slots[0] as Dictionary
				slots[0] = FacilityCore.build_empty_slot(str(slot.get("region_id")), int(slot.get("region_revision")) + 1, str(slot.get("facility_type")), str(slot.get("industry_id")), int(slot.get("slot_generation")) + 1)
			"foreign_facility": (slots[0] as Dictionary)["owner_id"] = "player.ai.1"
			"duplicate_facility":
				builds[1] = (builds[0] as Dictionary).duplicate(true)
				slots[1] = (slots[0] as Dictionary).duplicate(true)
			"missing_build": builds.resize(1)
			"build_fizzle":
				var receipt := (builds[0] as Dictionary).get("public_receipt") as Dictionary
				receipt["outcome_id"] = "facility_action_fizzled"
				receipt["facility_created"] = false
				_seal(receipt, "receipt_fingerprint")
			"asset_refund":
				var receipt := (builds[0] as Dictionary).get("asset_settlement_receipt") as Dictionary
				receipt["asset_refund_applied"] = true
				_seal(receipt, "receipt_fingerprint")
			"downed_monster":
				source["status"] = "downed"
				source["hp"] = 0
			"foreign_monster": source["owner_player_id"] = "player.ai.1"
			"unbought_card": source["created_from_card_instance_id"] = "card.fixture.not_bought"
			"missing_draw": candidate["monster_draw_proof"] = {}
			"wrong_drawn_card":
				var presentation := draw.get("presentation_receipt") as Dictionary
				((presentation.get("drawn_card_projections") as Array)[0] as Dictionary)["instance_id"] = "card.fixture.unrelated"
				_seal(presentation, "receipt_fingerprint")
			"future_purchase_draw_batch": acquisition["acquired_batch_id"] = deployment.get("committed_batch_id")
			"same_draw_deploy_batch":
				draw["drawn_batch_id"] = deployment.get("committed_batch_id")
				var presentation := draw.get("presentation_receipt") as Dictionary
				presentation["batch_id"] = draw.get("drawn_batch_id")
				_seal(presentation, "receipt_fingerprint")
			"capacity_bonus": candidate["character_capacity_semantic"] = CapacityPort.build_semantic(LOCAL_ID, 1)
			"future_facility_build": (builds[0] as Dictionary)["committed_batch_id"] = "batch.%s.0004" % MATCH_ID
			"duplicate_action": (candidate.get("committed_action_ids") as Array)[1] = (candidate.get("committed_action_ids") as Array)[0]
			"float_action_count": candidate["committed_action_count"] = 3.0
			"changed_fingerprint": candidate["result_fingerprint"] = "d".repeat(64)
		_seal(source, "source_fingerprint")
		_seal(acquisition, "proof_fingerprint")
		if invalid_kind != "missing_draw":
			_seal(draw, "proof_fingerprint")
		if invalid_kind != "changed_fingerprint":
			_seal(candidate, "result_fingerprint")
		_expect(not bool(Objective.validate_integrated_completion(candidate).get("valid", true)), "resealed irrelevant/invalid combo rejects: " + invalid_kind)
	var proof := _draw_fixture()
	var presentation := proof.get("presentation", {}) as Dictionary
	presentation["owner_player_id"] = "player.ai.1"
	_seal(presentation, "receipt_fingerprint")
	_expect(not bool(adapter.call("observe_card_draw", presentation, proof.get("native")).get("accepted", true)), "foreign private draw never counts")
	var state_before := var_to_bytes(adapter.call("snapshot"))
	var original_draw := _draw_fixture()
	var replay := adapter.call("observe_card_draw", original_draw.get("presentation"), original_draw.get("native")) as Dictionary
	_expect(replay.get("accepted") == true and replay.get("new_drawn_cards") == 0, "same immutable draw counts once")
	_expect(var_to_bytes(adapter.call("snapshot")) == state_before, "draw replay changes no goal state")
	_finish()


func _fixture(layout: String) -> Dictionary:
	var adapter := Objective.new()
	_expect(adapter.initialize(Catalog.start_contract(Objective.INTEGRATED_CHAPTER_ID), MATCH_ID, LOCAL_ID).get("accepted") == true, "actual fifth contract initializes fixture " + layout)
	var acquisition := _acquisition_fixture()
	if layout == "same_purchase_draw_batch":
		var presentation := acquisition.get("presentation", {}) as Dictionary
		presentation["batch_id"] = "batch.%s.0002" % MATCH_ID
		_seal(presentation, "receipt_fingerprint")
	_expect(adapter.observe_track_acquisition(acquisition.get("presentation"), acquisition.get("track"), acquisition.get("journal")).get("accepted") == true, "synthetic sealed acquisition is only a schema witness " + layout)
	var draw := _draw_fixture()
	_expect(adapter.observe_card_draw(draw.get("presentation"), draw.get("native")).get("accepted") == true, "synthetic native DBG receipt/presentation join " + layout)
	var state := MonsterCore.new_state(PLAYERS)
	var definition := CardRegistry.definition(DEFINITION_ID)
	var family := str(definition.get("card_type", "")).trim_prefix("monster.")
	var request := {"request_id": "request.fixture.deploy.fifth", "card_instance_id": CARD_ID, "card_definition_id": DEFINITION_ID, "owner_player_id": LOCAL_ID, "card_rank": 1, "monster_card_mode": "DEPLOY_NEW", "target_region_id": "region.000", "target_source_instance_id": "", "expected_region_revision": -1}
	var bound := MonsterCore.prebind_card_mode(state, request, CombatCatalog.monster_source_definition(family))
	var prebound := bound.get("action", {}) as Dictionary
	var resolved := MonsterCore.resolve_prebound_card(state, prebound)
	_expect(resolved.get("accepted") == true, "native MonsterCore creates exactly one source " + layout)
	state = resolved.get("state", {}) as Dictionary
	var native := resolved.get("receipt", {}) as Dictionary
	var first_color := "energy" if layout == "wrong_color" else "life"
	var slots: Array = [FacilityCore.build_empty_slot("region.000", 0, "factory", first_color, 0), FacilityCore.build_empty_slot("region.000" if layout == "same_region" else "region.001", 0, "market", "energy", 0)]
	var first_origin := "standard" if layout in ["paid", "paid_rank2"] else "starter_bootstrap"
	var first_rank := 2 if layout == "paid_rank2" else 1
	var first_cost := first_rank if first_origin == "standard" else 0
	var actions: Array = [FacilityCore.build_new_action("action.fixture.facility.0", "card.fixture.facility.0", LOCAL_ID, 0, slots[0] as Dictionary, _assets(first_cost, first_color), first_origin, first_rank), FacilityCore.build_new_action("action.fixture.facility.1", "card.fixture.facility.1", LOCAL_ID, 1, slots[1] as Dictionary, _assets(0, "energy"), "starter_bootstrap", 1), {"action_id": "action.fixture.monster.2", "actor_id": LOCAL_ID, "local_action_index": 2, "action_domain": "monster", "source_card_instance_id": CARD_ID, "source_card_definition_id": DEFINITION_ID, "combat_binding": {"prebound_action": prebound}}]
	var batch := BatchCore.lock_batch(BATCH_ID, PLAYERS, PLAYERS, {LOCAL_ID: actions, "player.ai.1": [], "player.ai.2": [], "player.ai.3": []}, slots)
	for index in range(3):
		var next := BatchCore.resolve_next(batch)
		_expect(next.get("accepted") == true, "native public batch resolves action %d %s" % [index, layout])
		batch = next.get("state", {}) as Dictionary
	_expect(bool(BatchCore.validation_report(batch).get("valid", false)), "actual native mixed batch validates " + layout)
	var queue := batch.get("authority_queue", []) as Array
	var receipts := batch.get("resolution_receipts", []) as Array
	var stub := {"authority_queue": [], "receipts": []}
	for index in range(3):
		var action := (queue[index] as Dictionary).get("action", {}) as Dictionary
		var reservation := _assets(2, "life") if index == 2 else (action.get("reserved_assets", {}) as Dictionary).duplicate(true)
		(stub.get("authority_queue") as Array).append({"action_id": action.get("action_id"), "actor_id": LOCAL_ID, "reservation": reservation})
		(stub.get("receipts") as Array).append(_settlement_fixture(str(action.get("action_id")), index))
	var builds: Array = []
	var current_slots: Array = []
	for index in range(2):
		var action := (queue[index] as Dictionary).get("action", {}) as Dictionary
		var build := adapter._facility_build_evidence(batch, action, receipts[index] as Dictionary, stub)
		_expect(not build.is_empty(), "official V075 receipt + native binding + synthetic paid witness joins facility " + layout)
		if build.is_empty():
			return {"adapter": adapter, "completion": {}}
		builds.append(build)
		(adapter.get("_facility_builds_by_id") as Dictionary)[str(build.get("created_facility_id"))] = build
		current_slots.append(((batch.get("facility_substate") as Dictionary).get("facility_slots") as Dictionary)[str(action.get("target_slot_id"))])
	var deployment := adapter._deployment_evidence(batch, (queue[2] as Dictionary).get("action") as Dictionary, receipts[2] as Dictionary, [native], stub)
	_expect(not deployment.is_empty(), "real core monster receipt connects purchased/drawn card and synthetic paid witness " + layout)
	if deployment.is_empty():
		return {"adapter": adapter, "completion": {}}
	(adapter.get("_deployments_by_source") as Dictionary)[str(deployment.get("source_instance_id"))] = deployment
	var source := (state.get("sources") as Dictionary).get(str(deployment.get("source_instance_id"))) as Dictionary
	var semantic := ((state.get("character_capacity_semantics") as Dictionary).get(LOCAL_ID)) as Dictionary
	var completion := adapter._build_integrated_completion(batch, {"checkpoint_fingerprint": "a".repeat(64)}, stub, state, semantic, {"source": source, "slots": current_slots})
	return {"adapter": adapter, "completion": completion, "batch": batch, "monster_state": state, "asset_stub": stub}


func _settlement_fixture(action_id: String, index: int) -> Dictionary:
	var row := {"schema_version": AssetCore.SCHEMA_VERSION, "contract_id": AssetCore.INTERNAL_RECEIPT_ID, "receipt_id": "receipt.fixture.asset.%d" % index, "batch_id": BATCH_ID, "lineage_fingerprint": "f".repeat(64), "operation_id": "settle_next_action", "accepted": true, "reason_code": "action_settled", "state_revision": 30 + index, "actor_id": LOCAL_ID, "action_id": action_id, "outcome_id": "success", "invalid_target_policy_id": "FIZZLE_FULL_ASSET_REFUND", "public_history_reason_code": "action_resolved_success", "asset_refund_applied": false, "normal_card_destination": "not_attested", "action_slot_refunded": false, "intent_id": "", "intent_fingerprint": ""}
	_seal(row, "receipt_fingerprint")
	return row


func _draw_fixture() -> Dictionary:
	var native := {"schema_id": DbgCore.RECEIPT_SCHEMA_ID, "schema_version": DbgCore.SCHEMA_VERSION, "state_version": DbgCore.STATE_VERSION, "ruleset_id": DbgCore.RULESET_ID, "balance_profile_id": DbgCore.BALANCE_PROFILE_ID, "balance_profile_fingerprint": DbgCore.BALANCE_PROFILE_FINGERPRINT, "domain_id": DbgCore.DOMAIN_ID, "visibility_scope": "actor_private", "request_id": "request.fixture.dbg.draw.fifth", "action_kind": DbgCore.ACTION_COMPLETE_BATCH, "intent_fingerprint": "a".repeat(64), "source_core_fingerprint": "b".repeat(64), "result_core_fingerprint": "c".repeat(64), "success": true, "reason_code": "batch_complete_hand_refilled", "revision_before": 2, "revision_after": 3, "changed_instance_ids": [], "created_instance_id": "", "destination_zone": "hand", "hand_count": 1, "draw_pile_count": 11, "discard_count": 1, "commodity_inventory_count": 0, "refill_count": 1, "reshuffle_count": 1, "source_definition_ids": [], "source_origin_classes": [], "output_definition_id": "", "output_origin_class": "", "starter_privilege_consumed": false}
	_seal(native, "receipt_fingerprint")
	var presentation := {"schema": "V076OwnerPrivateCardLifecyclePresentationReceiptV1", "accepted": true, "event_kind": "CARD_DRAW", "receipt_scope": "owner_private", "privacy_class": "CURRENT_PLAYER", "current_player_authorized": true, "owner_player_id": LOCAL_ID, "source_zone": "draw_pile", "target_zone": "hand", "batch_id": "batch.%s.0002" % MATCH_ID, "source_authority_receipt_id": native.get("request_id"), "source_receipt_fingerprint": native.get("receipt_fingerprint"), "source_authority_receipt_fingerprint": native.get("receipt_fingerprint"), "refill_count": 1, "projection_card_count": 1, "drawn_card_projections": [{"instance_id": CARD_ID, "definition_id": DEFINITION_ID}]}
	_seal(presentation, "receipt_fingerprint")
	return {"native": native, "presentation": presentation}


func _acquisition_fixture() -> Dictionary:
	var request_id := "request.fixture.track.fifth"
	var transaction_id := "transaction.fixture.track.fifth"
	var track := TrackCore.sealed_copy({"schema_version": TrackCore.SCHEMA_VERSION, "interface_id": TrackCore.RECEIPT_INTERFACE_ID, "domain_id": TrackCore.DOMAIN_ID, "request_id": request_id, "receipt_id": "receipt.fixture.track.fifth", "intent_id": request_id, "action_id": TrackCore.ACTION_PURCHASE_VISIBLE_NORMAL_CARD, "intent_fingerprint": "a".repeat(64), "accepted": true, "reason_code": "acquisition_committed", "source_revision": 1, "result_revision": 2, "committed_core_revision": 2, "destination_zone": "personal_discard", "cash_delta": {"external_authority_id": "fixture.cash.local"}, "inventory_commit": {"external_authority_id": "fixture.discard.local"}, "external_authority_commit_required": true, "public_facts": {}}, "receipt_fingerprint")
	var rows: Array = []
	for role in ["cash", "personal_discard"]:
		rows.append({"transaction_id": transaction_id, "request_id": request_id, "participant_role": role, "authority_id": "fixture.cash.local" if role == "cash" else "fixture.discard.local", "reservation_id": "fixture.reservation.%s" % role, "participant_receipt_fingerprint": "b".repeat(64), "finalize_count": 1})
	var composite := TrackCore.sealed_copy({"schema_version": TrackPort.SCHEMA_VERSION, "interface_id": TrackPort.COMPOSITE_RECEIPT_INTERFACE_ID, "ruleset_id": TrackPort.RULESET_ID, "domain_id": TrackPort.DOMAIN_ID, "transaction_id": transaction_id, "request_id": request_id, "intent_fingerprint": track.get("intent_fingerprint"), "action_id": TrackCore.ACTION_PURCHASE_VISIBLE_NORMAL_CARD, "accepted": true, "reason_code": "acquisition_committed", "source_revision": 1, "result_revision": 2, "destination_zone": "personal_discard", "track_receipt": track, "participant_commits": rows, "external_participants_finalized": true}, "receipt_fingerprint")
	var journal := TrackCore.sealed_copy({"schema_version": TrackPort.SCHEMA_VERSION, "interface_id": TrackPort.RECEIPT_JOURNAL_INTERFACE_ID, "ruleset_id": TrackPort.RULESET_ID, "domain_id": TrackPort.DOMAIN_ID, "match_instance_id": MATCH_ID, "authority_binding_fingerprint": "c".repeat(64), "composite_receipts": [composite]}, "journal_fingerprint")
	var presentation := {"schema": "V076OwnerPrivateCardLifecyclePresentationReceiptV1", "accepted": true, "receipt_scope": "owner_private", "privacy_class": "CURRENT_PLAYER", "current_player_authorized": true, "owner_player_id": LOCAL_ID, "event_kind": "CARD_ACQUIRE", "source_zone": "track", "target_zone": "discard", "batch_id": "batch.%s.0001" % MATCH_ID, "receipt_id": "presentation.fixture.acquire.fifth", "source_receipt_id": track.get("receipt_id"), "source_receipt_fingerprint": track.get("receipt_fingerprint"), "source_authority_receipt_id": request_id, "source_authority_receipt_fingerprint": track.get("receipt_fingerprint"), "source_track_instance_id": "track.fixture.fifth", "card_instance_id": CARD_ID, "card_definition_id": DEFINITION_ID, "card_projection": {"instance_id": CARD_ID, "definition_id": DEFINITION_ID, "origin_class": "standard", "card_type": str(CardRegistry.definition(DEFINITION_ID).get("card_type", "")), "level": 1}}
	_seal(presentation, "receipt_fingerprint")
	return {"presentation": presentation, "track": track, "journal": journal}


func _assets(cost: int, color: String) -> Dictionary:
	var result := {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}
	result[color] = cost
	return result


func _seal(value: Dictionary, field: String) -> void:
	value.erase(field)
	value[field] = Identity.canonical_sha256(value)


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _finish() -> void:
	for failure in _failures:
		printerr(failure)
	print("V076ChapterFiveObjectiveSemantics %s checks=%d failures=%d natural_gameplay=false production_integrated=false visual_acceptance=false track_dbg_asset_inputs=synthetic_schema_witness" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
