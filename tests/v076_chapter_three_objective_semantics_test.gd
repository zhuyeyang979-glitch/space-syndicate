extends SceneTree

const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const Objective := preload("res://scripts/v076/chapter/v076_monster_chapter_objective.gd")
const MonsterCore := preload("res://scripts/v075/monster/v075_monster_source_core.gd")
const CombatCatalog := preload("res://scripts/v075/combat/v075_combat_catalog.gd")
const CardRegistry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const CapacityPort := preload("res://scripts/v075/monster/v075_character_monster_capacity_port.gd")
const BatchCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const FacilityCore := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const AssetCore := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const TrackCore := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const TrackPort := preload("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd")
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const MATCH_ID := "match.chapter.three.semantic"
const LOCAL_ID := "player.local"
const PLAYERS := [LOCAL_ID, "player.ai.1", "player.ai.2", "player.ai.3"]
const BATCH_ID := "batch.match.chapter.three.semantic.0003"

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var contract := Catalog.start_contract(Catalog.THIRD_CHAPTER_ID)
	var adapter := Objective.new()
	_expect(bool(adapter.initialize(contract, MATCH_ID, LOCAL_ID).get("accepted", false)), "third Catalog objective initializes")
	_expect(not bool(adapter.snapshot().get("completed", true)), "empty observer cannot grant completion")
	var semantic_id := "character.chapter.twin.monster." + Identity.canonical_sha256({"chapter_id": Catalog.THIRD_CHAPTER_ID, "local_player_id": LOCAL_ID}).left(32)
	var semantic := CapacityPort.build_semantic(LOCAL_ID, 1, 1, semantic_id)
	var monster_state := MonsterCore.new_state(PLAYERS, {LOCAL_ID: semantic})
	_expect(bool(MonsterCore.validation_report(monster_state).get("valid", false)), "semantic uses valid native MonsterCore state")
	var actions: Array = []
	var native_receipts: Array = []
	var definitions := ["monster.spore_tide_emperor.life.rank_1", "monster.meteor_sentinel.energy.rank_1"]
	for index in range(2):
		var card_id := "card.semantic.monster.%d" % index
		var definition_id := str(definitions[index])
		var acquired := _acquisition_fixture(card_id, definition_id, index)
		var presentation := acquired.get("presentation", {}) as Dictionary
		var accepted := adapter.observe_track_acquisition(presentation, acquired.get("track", {}) as Dictionary, acquired.get("journal", {}) as Dictionary)
		_expect(bool(accepted.get("accepted", false)), "synthetic sealed own acquisition proof accepted for schema test %d" % index)
		var replay := adapter.observe_track_acquisition(presentation, acquired.get("track", {}) as Dictionary, acquired.get("journal", {}) as Dictionary)
		_expect(bool(replay.get("accepted", false)) and not bool(replay.get("new_acquisition", true)), "same purchase counts once %d" % index)
		var family := str(CardRegistry.definition(definition_id).get("card_type", "")).trim_prefix("monster.")
		var request := {"request_id": "request.semantic.deploy.%d" % index, "card_instance_id": card_id, "card_definition_id": definition_id,
			"owner_player_id": LOCAL_ID, "card_rank": 1, "monster_card_mode": "DEPLOY_NEW", "target_region_id": "region.%03d" % index,
			"target_source_instance_id": "", "expected_region_revision": -1}
		var bound := MonsterCore.prebind_card_mode(monster_state, request, CombatCatalog.monster_source_definition(family))
		_expect(bool(bound.get("accepted", false)), "native DEPLOY_NEW prebind validates %d" % index)
		var prebound := bound.get("action", {}) as Dictionary
		var resolved := MonsterCore.resolve_prebound_card(monster_state, prebound)
		_expect(bool(resolved.get("accepted", false)) and str((resolved.get("receipt", {}) as Dictionary).get("outcome_id", "")) == "monster_card_resolved", "native deployment actually creates source %d" % index)
		monster_state = resolved.get("state", {}) as Dictionary
		native_receipts.append((resolved.get("receipt", {}) as Dictionary).duplicate(true))
		actions.append({"action_id": "action.semantic.deploy.%d" % index, "actor_id": LOCAL_ID, "local_action_index": index,
			"action_domain": "monster", "source_card_instance_id": card_id, "source_card_definition_id": definition_id,
			"combat_binding": {"prebound_action": prebound}})
	var slot := FacilityCore.build_empty_slot("region.000", 0, "factory", "life", 0)
	var batch := BatchCore.lock_batch(BATCH_ID, PLAYERS, PLAYERS, {LOCAL_ID: actions, "player.ai.1": [], "player.ai.2": [], "player.ai.3": []}, [slot])
	for index in range(2):
		var resolved := BatchCore.resolve_next(batch)
		_expect(bool(resolved.get("accepted", false)), "real public queue Core reaches semantic boundary %d" % index)
		batch = resolved.get("state", {}) as Dictionary
	_expect(bool(BatchCore.validation_report(batch).get("valid", false)), "closed public Batch validates")
	# Asset rows below are synthetic schema witnesses, NOT real purchases or an
	# AssetCore game. They are never submitted to Flow/Owner/DBG. Full observer
	# must reject this asset stub, even while the completion validator is tested.
	var asset_stub := {"authority_queue": [], "receipts": []}
	for index in range(2):
		var action := actions[index] as Dictionary
		var definition := CardRegistry.definition(str(action.get("source_card_definition_id", "")))
		var reservation := _cost(definition)
		(asset_stub.get("authority_queue", []) as Array).append({"action_id": action.get("action_id"), "actor_id": LOCAL_ID, "reservation": reservation})
		(asset_stub.get("receipts", []) as Array).append(_settlement_fixture(str(action.get("action_id", "")), index))
	var batch_receipts := batch.get("resolution_receipts", []) as Array
	for index in range(2):
		var evidence := adapter._deployment_evidence(batch, actions[index] as Dictionary, batch_receipts[index] as Dictionary, native_receipts, asset_stub)
		_expect(not evidence.is_empty(), "schema join connects purchased card/public action/native deployment/payment %d" % index)
		(adapter.get("_deployments_by_source") as Dictionary)[str(evidence.get("source_instance_id", ""))] = evidence
	var sources: Array = []
	for receipt_variant in native_receipts:
		var receipt := receipt_variant as Dictionary
		sources.append(((monster_state.get("sources", {}) as Dictionary).get(str(receipt.get("source_instance_id", "")), {}) as Dictionary).duplicate(true))
	adapter.set("_active_sources", sources)
	adapter.set("_effective_capacity", 2)
	var state_bytes := var_to_bytes(monster_state)
	var checkpoint_stub := {"checkpoint_fingerprint": "a".repeat(64)}
	var completion := adapter._build_completion(batch, checkpoint_stub, asset_stub, monster_state, semantic)
	_expect(bool(Objective.validate_completion(completion).get("valid", false)), "two distinct active native sources and paired schema evidence validate")
	_expect(var_to_bytes(monster_state) == state_bytes, "goal/completion never mutate native sources")
	_expect(completion.get("match_victory_rules_changed") == true, "lesson-only terminal policy is declared rather than concealed")
	_expect(not bool(adapter.observe_committed_batch(batch, checkpoint_stub, asset_stub).get("accepted", true)), "full production observer rejects synthetic checkpoint/payment stub")
	_expect(int(adapter.acquisition_snapshot().get("acquired_monster_count", -1)) == 2, "acquisition HUD count has an explicit interface")
	_expect(int(adapter.snapshot().get("active_source_count", -1)) == 2 and int(adapter.snapshot().get("distinct_family_count", -1)) == 2, "goal HUD count exposes local aggregate only")
	for invalid_kind in ["source_card", "same_family", "downed", "payment_zero", "refunded", "native_fizzle", "foreign_owner", "same_buy_batch", "unbound_capacity", "missing_second", "changed_fingerprint"]:
		var candidate := completion.duplicate(true)
		var evidence := (candidate.get("monster_deployment_evidence", []) as Array)[0] as Dictionary
		var source := (candidate.get("active_monster_sources", []) as Array)[0] as Dictionary
		var native := evidence.get("native_receipt", {}) as Dictionary
		var settled := evidence.get("asset_settlement_receipt", {}) as Dictionary
		match invalid_kind:
			"source_card": source["created_from_card_instance_id"] = "card.semantic.unpurchased"
			"same_family": source["monster_family_id"] = "meteor_sentinel"
			"downed": source["status"] = "downed"
			"payment_zero": evidence["reserved_assets"] = _assets(0, "life")
			"refunded": settled["asset_refund_applied"] = true
			"native_fizzle": native["outcome_id"] = "monster_card_fizzled"
			"foreign_owner": native["owner_player_id"] = "player.ai.1"
			"same_buy_batch":
				var proof := (candidate.get("acquisition_proofs", []) as Array)[0] as Dictionary
				proof["acquired_batch_id"] = BATCH_ID
				_seal(proof, "proof_fingerprint")
			"unbound_capacity": candidate["character_capacity_semantic"] = CapacityPort.build_semantic(LOCAL_ID, 1)
			"missing_second": (candidate.get("active_monster_sources", []) as Array).resize(1)
			"changed_fingerprint": candidate["result_fingerprint"] = "d".repeat(64)
		_seal(source, "source_fingerprint")
		_seal(native, "receipt_fingerprint")
		_seal(settled, "receipt_fingerprint")
		evidence["native_receipt_fingerprint"] = native.get("receipt_fingerprint")
		evidence["asset_settlement_receipt_fingerprint"] = settled.get("receipt_fingerprint")
		if invalid_kind != "changed_fingerprint":
			_seal(candidate, "result_fingerprint")
		_expect(not bool(Objective.validate_completion(candidate).get("valid", true)), "resealed invalid semantic completion rejects: " + invalid_kind)
	var acquisition := _acquisition_fixture("card.semantic.enemy", str(definitions[0]), 9)
	var presentation := acquisition.get("presentation", {}) as Dictionary
	presentation["owner_player_id"] = "player.ai.1"
	_seal(presentation, "receipt_fingerprint")
	_expect(not bool(adapter.observe_track_acquisition(presentation, acquisition.get("track", {}) as Dictionary, acquisition.get("journal", {}) as Dictionary).get("accepted", true)), "enemy purchase cannot count as own objective")
	_finish()


func _settlement_fixture(action_id: String, index: int) -> Dictionary:
	var row := {"schema_version": AssetCore.SCHEMA_VERSION, "contract_id": AssetCore.INTERNAL_RECEIPT_ID,
		"receipt_id": "receipt.semantic.asset.%d" % index, "batch_id": BATCH_ID, "lineage_fingerprint": "f".repeat(64),
		"operation_id": "settle_next_action", "accepted": true, "reason_code": "action_settled", "state_revision": 30 + index,
		"actor_id": LOCAL_ID, "action_id": action_id, "outcome_id": "success", "invalid_target_policy_id": "FIZZLE_FULL_ASSET_REFUND",
		"public_history_reason_code": "action_resolved_success", "asset_refund_applied": false,
		"normal_card_destination": "not_attested", "action_slot_refunded": false, "intent_id": "", "intent_fingerprint": ""}
	_seal(row, "receipt_fingerprint")
	return row


func _cost(definition: Dictionary) -> Dictionary:
	return _assets(int(definition.get("primary_asset_cost", -1)), str(definition.get("primary_color", "")))


func _assets(cost: int, color: String) -> Dictionary:
	var row := {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}
	row[color] = cost
	return row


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
	print("V076ChapterThreeObjectiveSemantics %s checks=%d failures=%d natural_gameplay=false production_integrated=false visual_acceptance=false asset_inputs=synthetic_schema_witness" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)



func _acquisition_fixture(card_id: String, definition_id: String, index: int) -> Dictionary:
	# Synthetic immutable receipts exercise validator semantics only. They are
	# never injected into a Main, Flow, Owner, DBG, Track, or gameplay authority.
	var request_id := "request.semantic.track.normal.%d" % index
	var transaction_id := "transaction.semantic.track.normal.%d" % index
	var track := TrackCore.sealed_copy({
		"schema_version": TrackCore.SCHEMA_VERSION, "interface_id": TrackCore.RECEIPT_INTERFACE_ID, "domain_id": TrackCore.DOMAIN_ID,
		"request_id": request_id, "receipt_id": "receipt.semantic.track.normal.%d" % index, "intent_id": request_id,
		"action_id": TrackCore.ACTION_PURCHASE_VISIBLE_NORMAL_CARD, "intent_fingerprint": "a".repeat(64), "accepted": true, "reason_code": "acquisition_committed",
		"source_revision": 1, "result_revision": 2, "committed_core_revision": 2, "destination_zone": "personal_discard",
		"cash_delta": {"external_authority_id": "fixture.cash.local"}, "inventory_commit": {"external_authority_id": "fixture.discard.local"},
		"external_authority_commit_required": true, "public_facts": {},
	}, "receipt_fingerprint")
	var rows: Array = []
	for role in ["cash", "personal_discard"]:
		rows.append({"transaction_id": transaction_id, "request_id": request_id, "participant_role": role,
			"authority_id": "fixture.cash.local" if role == "cash" else "fixture.discard.local", "reservation_id": "fixture.reservation.%s" % role,
			"participant_receipt_fingerprint": "b".repeat(64), "finalize_count": 1})
	var composite := TrackCore.sealed_copy({
		"schema_version": TrackPort.SCHEMA_VERSION, "interface_id": TrackPort.COMPOSITE_RECEIPT_INTERFACE_ID, "ruleset_id": TrackPort.RULESET_ID, "domain_id": TrackPort.DOMAIN_ID,
		"transaction_id": transaction_id, "request_id": request_id, "intent_fingerprint": track.get("intent_fingerprint"), "action_id": TrackCore.ACTION_PURCHASE_VISIBLE_NORMAL_CARD,
		"accepted": true, "reason_code": "acquisition_committed", "source_revision": 1, "result_revision": 2,
		"destination_zone": "personal_discard", "track_receipt": track, "participant_commits": rows, "external_participants_finalized": true,
	}, "receipt_fingerprint")
	var journal := TrackCore.sealed_copy({"schema_version": TrackPort.SCHEMA_VERSION, "interface_id": TrackPort.RECEIPT_JOURNAL_INTERFACE_ID,
		"ruleset_id": TrackPort.RULESET_ID, "domain_id": TrackPort.DOMAIN_ID, "match_instance_id": MATCH_ID,
		"authority_binding_fingerprint": "c".repeat(64), "composite_receipts": [composite]}, "journal_fingerprint")
	var presentation := {"schema": "V076OwnerPrivateCardLifecyclePresentationReceiptV1", "accepted": true, "receipt_scope": "owner_private", "privacy_class": "CURRENT_PLAYER", "current_player_authorized": true,
		"owner_player_id": LOCAL_ID, "event_kind": "CARD_ACQUIRE", "source_zone": "track", "target_zone": "discard", "batch_id": "batch.%s.0001" % MATCH_ID,
		"receipt_id": "presentation.semantic.acquire.%d" % index, "source_receipt_id": track.get("receipt_id"), "source_receipt_fingerprint": track.get("receipt_fingerprint"),
		"source_authority_receipt_id": request_id, "source_authority_receipt_fingerprint": track.get("receipt_fingerprint"),
		"source_track_instance_id": "track.semantic.normal.%d" % index, "card_instance_id": card_id, "card_definition_id": definition_id,
		"card_projection": {"instance_id": card_id, "definition_id": definition_id, "origin_class": "standard", "card_type": str(CardRegistry.definition(definition_id).get("card_type", "")), "level": 1}}
	presentation["receipt_fingerprint"] = Identity.canonical_sha256(presentation)
	return {"presentation": presentation, "track": track, "journal": journal}
