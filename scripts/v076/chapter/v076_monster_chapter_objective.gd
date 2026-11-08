extends RefCounted
class_name V076MonsterChapterObjective

# Read-only Main-owned goal witness. No gameplay grant, intent or state writer.
# This module does not load ObjectiveAdapter or Progress (no preload cycle).
const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const BatchCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const CombatCheckpoint := preload("res://scripts/v075/combat/v075_combat_checkpoint_v1.gd")
const MonsterCore := preload("res://scripts/v075/monster/v075_monster_source_core.gd")
const CapacityPort := preload("res://scripts/v075/monster/v075_character_monster_capacity_port.gd")
const AssetCore := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const CardRegistry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const TrackCore := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const TrackPort := preload("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd")
const RESULT_SCHEMA := "V076ChapterObjectiveResultV1"
const OBJECTIVE_ID := "two_distinct_active_monster_families"
const RESULT_FIELDS := ["schema", "catalog_id", "chapter_id", "chapter_revision", "chapter_fingerprint", "match_id", "local_player_id", "status", "objective_id", "committed_action_count", "committed_action_ids", "source_receipt_ids", "completed_batch_id", "batch_state_fingerprint", "completion_boundary", "completion_scope", "match_victory_rules_changed", "world_state_written", "result_fingerprint", "acquisition_proofs", "monster_deployment_evidence", "active_monster_sources", "combat_checkpoint_fingerprint", "monster_state_fingerprint", "asset_batch_state_fingerprint", "character_capacity_semantic"]
const ACQUISITION_PROOF_FIELDS := ["schema", "card_instance_id", "card_definition_id", "source_track_instance_id", "owner_player_id", "acquired_batch_id", "source_receipt_id", "source_authority_request_id", "source_receipt_fingerprint", "composite_receipt_fingerprint", "presentation_receipt_id", "presentation_receipt_fingerprint", "proof_fingerprint"]
const DEPLOYMENT_FIELDS := ["action_id", "card_instance_id", "card_definition_id", "committed_batch_id", "public_receipt_id", "public_receipt_fingerprint", "native_receipt_id", "native_receipt_fingerprint", "source_instance_id", "monster_family_id", "monster_card_mode", "reserved_assets", "asset_settlement_receipt_id", "asset_settlement_receipt_fingerprint", "asset_reservation_consumed", "prebound_action", "native_receipt", "asset_settlement_receipt"]

var _contract: Dictionary = {}
var _match_id := ""
var _local_player_id := ""
var _acquired_by_card_id: Dictionary = {}
var _deployments_by_source: Dictionary = {}
var _active_sources: Array = []
var _completion: Dictionary = {}
var _last_counted_batch_id := ""
var _effective_capacity := -1


func initialize(contract: Dictionary, match_id: String, local_player_id: String) -> Dictionary:
	if not bool(Catalog.validate_start_contract(contract).get("valid", false)) \
		or str((contract.get("objective_spec", {}) as Dictionary).get("objective_id", "")) != OBJECTIVE_ID:
		return {"accepted": false, "reason_code": "chapter_monster_contract_invalid"}
	if match_id.is_empty() or local_player_id.is_empty():
		return {"accepted": false, "reason_code": "chapter_session_identity_missing"}
	_contract = contract.duplicate(true)
	_match_id = match_id
	_local_player_id = local_player_id
	_acquired_by_card_id = {}
	_deployments_by_source = {}
	_active_sources = []
	_completion = {}
	_last_counted_batch_id = ""
	_effective_capacity = -1
	return {"accepted": true, "reason_code": "chapter_monster_objective_initialized"}


func observe_committed_batch(batch: Dictionary, checkpoint: Dictionary, asset_state: Dictionary) -> Dictionary:
	if _contract.is_empty():
		return {"accepted": false, "reason_code": "chapter_objective_not_initialized"}
	if not _boundary_inputs_valid(batch, checkpoint, asset_state):
		return {"accepted": false, "reason_code": "chapter_monster_boundary_authority_invalid"}
	if not _completion.is_empty():
		return {"accepted": true, "reason_code": "chapter_objective_completion_replay", "newly_completed": false, "progress": snapshot(), "completion": _completion.duplicate(true)}
	var combat_state := checkpoint.get("state", {}) as Dictionary
	var monster_state := combat_state.get("monster_state", {}) as Dictionary
	var native_journal := monster_state.get("receipt_journal", []) as Array
	var queue := batch.get("authority_queue", []) as Array
	var public_receipts := batch.get("resolution_receipts", []) as Array
	var observed_new_actions := 0
	for index in range(queue.size()):
		var action := (queue[index] as Dictionary).get("action", {}) as Dictionary
		var public_receipt := public_receipts[index] as Dictionary
		var evidence := _deployment_evidence(batch, action, public_receipt, native_journal, asset_state)
		if evidence.is_empty():
			continue
		var source_id := str(evidence.get("source_instance_id", ""))
		if _deployments_by_source.has(source_id):
			if _deployments_by_source[source_id] != evidence:
				return {"accepted": false, "reason_code": "chapter_monster_deployment_identity_collision"}
			continue
		_deployments_by_source[source_id] = evidence
		observed_new_actions += 1
	_last_counted_batch_id = str(batch.get("batch_id", ""))
	var semantic := (monster_state.get("character_capacity_semantics", {}) as Dictionary).get(_local_player_id, {}) as Dictionary
	_effective_capacity = CapacityPort.effective_capacity(semantic)
	_active_sources = []
	var sources := monster_state.get("sources", {}) as Dictionary
	var source_ids := sources.keys()
	source_ids.sort()
	var counted_families: Dictionary = {}
	for source_id_variant in source_ids:
		var source := sources[source_id_variant] as Dictionary
		var source_id := str(source_id_variant)
		var family := str(source.get("monster_family_id", ""))
		if str(source.get("owner_player_id", "")) != _local_player_id \
			or str(source.get("status", "")) != "active" or int(source.get("hp", 0)) <= 0 \
			or not _deployments_by_source.has(source_id) or counted_families.has(family):
			continue
		var evidence := _deployments_by_source[source_id] as Dictionary
		if str(source.get("created_from_card_instance_id", "")) != str(evidence.get("card_instance_id", "")) \
			or family != str(evidence.get("monster_family_id", "")):
			continue
		counted_families[family] = true
		_active_sources.append(source.duplicate(true))
	var newly_completed := false
	if _active_sources.size() >= 2 and _effective_capacity == 2:
		_active_sources.resize(2)
		_completion = _build_completion(batch, checkpoint, asset_state, monster_state, semantic)
		if not bool(validate_completion(_completion).get("valid", false)):
			_completion = {}
			return {"accepted": false, "reason_code": "chapter_monster_completion_validation_failed"}
		newly_completed = true
	return {"accepted": true, "reason_code": "chapter_monster_objective_observed", "observed_new_actions": observed_new_actions, "newly_completed": newly_completed, "progress": snapshot(), "completion": _completion.duplicate(true)}


func _boundary_inputs_valid(batch: Dictionary, checkpoint: Dictionary, asset_state: Dictionary) -> bool:
	if not bool(BatchCore.validation_report(batch).get("valid", false)) \
		or not bool(CombatCheckpoint.validation_report(checkpoint).get("valid", false)) \
		or not bool(AssetCore.validation_report(asset_state).get("valid", false)):
		return false
	var batch_id := str(batch.get("batch_id", ""))
	var combat_state := checkpoint.get("state", {}) as Dictionary
	var monster_state := combat_state.get("monster_state", {}) as Dictionary
	return batch_id.begins_with("batch.%s." % _match_id) \
		and str(batch.get("status", "")) == "resolved" \
		and int(batch.get("resolution_cursor", -1)) == (batch.get("authority_queue", []) as Array).size() \
		and (batch.get("player_ids", []) as Array).has(_local_player_id) \
		and str(combat_state.get("batch_id", "")) == batch_id \
		and combat_state.get("initialized") == true \
		and str(asset_state.get("batch_id", "")) == batch_id \
		and int(asset_state.get("resolution_cursor", -1)) == (asset_state.get("authority_queue", []) as Array).size() \
		and bool(MonsterCore.validation_report(monster_state).get("valid", false)) \
		and (monster_state.get("player_ids", []) as Array).has(_local_player_id)


func _deployment_evidence(batch: Dictionary, action: Dictionary, public_receipt: Dictionary, native_journal: Array, asset_state: Dictionary) -> Dictionary:
	var batch_id := str(batch.get("batch_id", ""))
	var action_id := str(action.get("action_id", ""))
	var card_id := str(action.get("source_card_instance_id", ""))
	var definition_id := str(action.get("source_card_definition_id", ""))
	var definition := CardRegistry.definition(definition_id)
	if str(action.get("actor_id", "")) != _local_player_id \
		or str(action.get("action_domain", "")) != "monster" \
		or not _acquired_by_card_id.has(card_id) or not _paid_definition_allowed(definition):
		return {}
	var proof := _acquired_by_card_id[card_id] as Dictionary
	if str(proof.get("card_definition_id", "")) != definition_id \
		or not _batch_precedes(str(proof.get("acquired_batch_id", "")), batch_id) \
		or str(public_receipt.get("action_id", "")) != action_id \
		or str(public_receipt.get("actor_id", "")) != _local_player_id \
		or str(public_receipt.get("action_domain", "")) != "monster" \
		or str(public_receipt.get("outcome_id", "")) != "combat_action_ready" \
		or public_receipt.get("accepted") != true or public_receipt.get("exact_once") != true \
		or public_receipt.get("asset_reservation_released") != false:
		return {}
	var prebound := (action.get("combat_binding", {}) as Dictionary).get("prebound_action", {}) as Dictionary
	if not bool(MonsterCore.prebound_action_validation_report(prebound).get("valid", false)) \
		or str(prebound.get("monster_card_mode", "")) != "DEPLOY_NEW" \
		or str(prebound.get("card_instance_id", "")) != card_id \
		or str(prebound.get("card_definition_id", "")) != definition_id \
		or str(prebound.get("owner_player_id", "")) != _local_player_id:
		return {}
	var native: Dictionary = {}
	for row_variant in native_journal:
		var row := row_variant as Dictionary
		if str(row.get("request_id", "")) == str(prebound.get("request_id", "")):
			if not native.is_empty():
				return {}
			native = row
	if native.is_empty() or str(native.get("outcome_id", "")) != "monster_card_resolved" \
		or native.get("accepted") != true or native.get("exact_once") != true \
		or str(native.get("action_fingerprint", "")) != str(prebound.get("action_fingerprint", "")) \
		or str(native.get("card_instance_id", "")) != card_id \
		or str(native.get("card_definition_id", "")) != definition_id \
		or str(native.get("owner_player_id", "")) != _local_player_id \
		or str(native.get("monster_card_mode", "")) != "DEPLOY_NEW" \
		or native.get("mode_auto_converted") != false:
		return {}
	var reservation: Dictionary = {}
	for entry_variant in asset_state.get("authority_queue", []) as Array:
		var entry := entry_variant as Dictionary
		if str(entry.get("action_id", "")) == action_id and str(entry.get("actor_id", "")) == _local_player_id:
			reservation = entry.get("reservation", {}) as Dictionary
	if not _paid_cost_matches(reservation, definition):
		return {}
	var settled: Dictionary = {}
	for row_variant in asset_state.get("receipts", []) as Array:
		var row := row_variant as Dictionary
		if str(row.get("action_id", "")) == action_id and str(row.get("operation_id", "")) == "settle_next_action":
			if not settled.is_empty():
				return {}
			settled = row
	if settled.is_empty() or str(settled.get("batch_id", "")) != batch_id \
		or str(settled.get("actor_id", "")) != _local_player_id \
		or str(settled.get("outcome_id", "")) != "success" or settled.get("accepted") != true \
		or settled.get("asset_refund_applied") != false:
		return {}
	return {
		"action_id": action_id, "card_instance_id": card_id, "card_definition_id": definition_id,
		"committed_batch_id": batch_id, "public_receipt_id": str(public_receipt.get("receipt_id", "")),
		"public_receipt_fingerprint": str(public_receipt.get("receipt_fingerprint", "")),
		"native_receipt_id": str(native.get("receipt_id", "")), "native_receipt_fingerprint": str(native.get("receipt_fingerprint", "")),
		"source_instance_id": str(native.get("source_instance_id", "")), "monster_family_id": str(definition.get("card_type", "")).trim_prefix("monster."),
		"monster_card_mode": "DEPLOY_NEW", "reserved_assets": reservation.duplicate(true),
		"asset_settlement_receipt_id": str(settled.get("receipt_id", "")), "asset_settlement_receipt_fingerprint": str(settled.get("receipt_fingerprint", "")),
		"asset_reservation_consumed": true, "prebound_action": prebound.duplicate(true),
		"native_receipt": native.duplicate(true), "asset_settlement_receipt": settled.duplicate(true),
	}


func _build_completion(batch: Dictionary, checkpoint: Dictionary, asset_state: Dictionary, monster_state: Dictionary, semantic: Dictionary) -> Dictionary:
	var actions: Array = []
	var receipts: Array = []
	var proofs: Array = []
	var deployments: Array = []
	for source_variant in _active_sources:
		var source := source_variant as Dictionary
		var evidence := _deployments_by_source[str(source.get("source_instance_id", ""))] as Dictionary
		actions.append(str(evidence.get("action_id", "")))
		receipts.append(str(evidence.get("native_receipt_id", "")))
		proofs.append((_acquired_by_card_id[str(evidence.get("card_instance_id", ""))] as Dictionary).duplicate(true))
		deployments.append(evidence.duplicate(true))
	var result := {
		"schema": RESULT_SCHEMA, "catalog_id": Catalog.CATALOG_ID, "chapter_id": str(_contract.get("chapter_id", "")),
		"chapter_revision": int(_contract.get("chapter_revision", 0)), "chapter_fingerprint": str(_contract.get("chapter_fingerprint", "")),
		"match_id": _match_id, "local_player_id": _local_player_id, "status": "completed", "objective_id": OBJECTIVE_ID,
		"committed_action_count": actions.size(), "committed_action_ids": actions, "source_receipt_ids": receipts,
		"completed_batch_id": str(batch.get("batch_id", "")), "batch_state_fingerprint": str(batch.get("state_fingerprint", "")),
		"completion_boundary": "full_public_batch_resolved", "completion_scope": "chapter_only",
		"match_victory_rules_changed": true, "world_state_written": false,
		"acquisition_proofs": proofs, "monster_deployment_evidence": deployments, "active_monster_sources": _active_sources.duplicate(true),
		"combat_checkpoint_fingerprint": str(checkpoint.get("checkpoint_fingerprint", "")),
		"monster_state_fingerprint": str(monster_state.get("state_fingerprint", "")),
		"asset_batch_state_fingerprint": Identity.canonical_sha256(asset_state), "character_capacity_semantic": semantic.duplicate(true),
	}
	result["result_fingerprint"] = Identity.canonical_sha256(result)
	return result


func snapshot() -> Dictionary:
	return {"chapter_id": str(_contract.get("chapter_id", "")), "match_id": _match_id,
		"committed_action_count": _active_sources.size(), "minimum_committed_actions": 2,
		"active_monster_count": _active_sources.size(), "distinct_active_family_count": _active_sources.size(),
		"active_source_count": _active_sources.size(), "distinct_family_count": _active_sources.size(),
		"confirmed_deployment_count": _deployments_by_source.size(), "acquired_normal_monster_count": _acquired_by_card_id.size(), "acquired_monster_count": _acquired_by_card_id.size(),
		"effective_monster_control_capacity": _effective_capacity, "last_counted_batch_id": _last_counted_batch_id,
		"completed": not _completion.is_empty(), "completion": _completion.duplicate(true), "writes_gameplay_authority": false}


func acquisition_snapshot() -> Dictionary:
	return {"chapter_id": str(_contract.get("chapter_id", "")), "acquired_normal_monster_count": _acquired_by_card_id.size(), "acquired_monster_count": _acquired_by_card_id.size(),
		"proofs": _acquired_by_card_id.values().duplicate(true), "writes_gameplay_authority": false}


static func validate_completion(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {"valid": false, "reason_code": "chapter_monster_completion_not_dictionary"}
	var result := value as Dictionary
	if not _exact_fields(result, RESULT_FIELDS):
		return {"valid": false, "reason_code": "chapter_monster_completion_fields_invalid"}
	var contract := Catalog.start_contract(str(result.get("chapter_id", "")))
	if contract.is_empty() or str(result.get("schema", "")) != RESULT_SCHEMA \
		or str(result.get("catalog_id", "")) != Catalog.CATALOG_ID \
		or str(result.get("status", "")) != "completed" or str(result.get("objective_id", "")) != OBJECTIVE_ID \
		or result.get("chapter_revision") != contract.get("chapter_revision") \
		or result.get("chapter_fingerprint") != contract.get("chapter_fingerprint") \
		or str(contract.get("match_victory_policy", "")) != "chapter_goal_only" \
		or str(result.get("completion_boundary", "")) != "full_public_batch_resolved" \
		or str(result.get("completion_scope", "")) != "chapter_only" \
		or result.get("match_victory_rules_changed") != true or result.get("world_state_written") != false:
		return {"valid": false, "reason_code": "chapter_monster_completion_contract_invalid"}
	var match_id := str(result.get("match_id", ""))
	var owner_id := str(result.get("local_player_id", ""))
	var completed_batch := str(result.get("completed_batch_id", ""))
	if match_id.is_empty() or owner_id.is_empty() or not completed_batch.begins_with("batch.%s." % match_id):
		return {"valid": false, "reason_code": "chapter_monster_completion_context_invalid"}
	for field in ["batch_state_fingerprint", "combat_checkpoint_fingerprint", "monster_state_fingerprint", "asset_batch_state_fingerprint"]:
		if not Identity.valid_sha256(str(result.get(field, ""))):
			return {"valid": false, "reason_code": "chapter_monster_completion_evidence_fingerprint_invalid"}
	var semantic: Variant = result.get("character_capacity_semantic")
	if not semantic is Dictionary or not _chapter_semantic_valid(semantic as Dictionary, str(result.get("chapter_id", "")), owner_id):
		return {"valid": false, "reason_code": "chapter_monster_completion_capacity_invalid"}
	for field in ["committed_action_ids", "source_receipt_ids", "acquisition_proofs", "monster_deployment_evidence", "active_monster_sources"]:
		if not result.get(field) is Array or (result.get(field) as Array).size() != 2:
			return {"valid": false, "reason_code": "chapter_monster_completion_count_invalid"}
	if not result.get("committed_action_count") is int or int(result.get("committed_action_count", 0)) != 2:
		return {"valid": false, "reason_code": "chapter_monster_completion_count_invalid"}
	var actions := result.get("committed_action_ids", []) as Array
	var receipts := result.get("source_receipt_ids", []) as Array
	var proofs := result.get("acquisition_proofs", []) as Array
	var deployments := result.get("monster_deployment_evidence", []) as Array
	var sources := result.get("active_monster_sources", []) as Array
	var seen: Dictionary = {}
	var families: Dictionary = {}
	for index in range(2):
		if not _proof_valid(proofs[index], match_id, owner_id) or not deployments[index] is Dictionary or not sources[index] is Dictionary:
			return {"valid": false, "reason_code": "chapter_monster_completion_deployment_invalid"}
		var proof := proofs[index] as Dictionary
		var evidence := deployments[index] as Dictionary
		var source := sources[index] as Dictionary
		if not _completion_deployment_valid(evidence, source, proof, match_id, owner_id, completed_batch) \
			or str(actions[index]) != str(evidence.get("action_id", "")) \
			or str(receipts[index]) != str(evidence.get("native_receipt_id", "")):
			return {"valid": false, "reason_code": "chapter_monster_completion_deployment_invalid"}
		for identity in ["action_id", "card_instance_id", "native_receipt_id", "source_instance_id"]:
			var key := "%s|%s" % [identity, str(evidence.get(identity, ""))]
			if seen.has(key):
				return {"valid": false, "reason_code": "chapter_monster_completion_duplicate_identity"}
			seen[key] = true
		var family := str(source.get("monster_family_id", ""))
		if families.has(family):
			return {"valid": false, "reason_code": "chapter_monster_completion_families_not_distinct"}
		families[family] = true
	var unsealed := result.duplicate(true)
	unsealed.erase("result_fingerprint")
	if str(result.get("result_fingerprint", "")) != Identity.canonical_sha256(unsealed):
		return {"valid": false, "reason_code": "chapter_completion_fingerprint_invalid"}
	return {"valid": true, "reason_code": "chapter_monster_completion_valid"}


static func _completion_deployment_valid(evidence: Dictionary, source: Dictionary, proof: Dictionary, match_id: String, owner_id: String, completed_batch: String) -> bool:
	if not _exact_fields(evidence, DEPLOYMENT_FIELDS) or not _exact_fields(source, MonsterCore.SOURCE_FIELDS):
		return false
	var card_id := str(proof.get("card_instance_id", ""))
	var definition_id := str(proof.get("card_definition_id", ""))
	var definition := CardRegistry.definition(definition_id)
	var family := str(definition.get("card_type", "")).trim_prefix("monster.")
	var committed_batch := str(evidence.get("committed_batch_id", ""))
	if not committed_batch.begins_with("batch.%s." % match_id) \
		or not _batch_precedes(str(proof.get("acquired_batch_id", "")), committed_batch) \
		or (committed_batch != completed_batch and not _batch_precedes(committed_batch, completed_batch)) \
		or str(evidence.get("card_instance_id", "")) != card_id \
		or str(evidence.get("card_definition_id", "")) != definition_id \
		or str(evidence.get("monster_family_id", "")) != family \
		or str(evidence.get("monster_card_mode", "")) != "DEPLOY_NEW" \
		or evidence.get("asset_reservation_consumed") != true \
		or not _paid_cost_matches(evidence.get("reserved_assets"), definition):
		return false
	for key in ["action_id", "public_receipt_id", "native_receipt_id", "source_instance_id", "asset_settlement_receipt_id"]:
		if not evidence.get(key) is String or str(evidence.get(key, "")).is_empty():
			return false
	for key in ["public_receipt_fingerprint", "native_receipt_fingerprint", "asset_settlement_receipt_fingerprint"]:
		if not Identity.valid_sha256(str(evidence.get(key, ""))):
			return false
	if not evidence.get("prebound_action") is Dictionary or not evidence.get("native_receipt") is Dictionary \
		or not evidence.get("asset_settlement_receipt") is Dictionary:
		return false
	var prebound := evidence.get("prebound_action", {}) as Dictionary
	var native := evidence.get("native_receipt", {}) as Dictionary
	var settled := evidence.get("asset_settlement_receipt", {}) as Dictionary
	if not bool(MonsterCore.prebound_action_validation_report(prebound).get("valid", false)) \
		or not _exact_fields(native, MonsterCore.RECEIPT_FIELDS) or not _exact_fields(settled, AssetCore.RECEIPT_FIELDS) \
		or not _sealed_valid(native, "receipt_fingerprint") or not _sealed_valid(settled, "receipt_fingerprint") \
		or not _sealed_valid(source, "source_fingerprint"):
		return false
	return str(native.get("schema_version", "")) == MonsterCore.SCHEMA_VERSION \
		and str(native.get("contract_id", "")) == MonsterCore.RECEIPT_CONTRACT_ID \
		and str(native.get("ruleset_id", "")) == MonsterCore.RULESET_ID \
		and str(source.get("schema_version", "")) == MonsterCore.SCHEMA_VERSION \
		and str(source.get("contract_id", "")) == MonsterCore.SOURCE_CONTRACT_ID \
		and str(source.get("ruleset_id", "")) == MonsterCore.RULESET_ID \
		and settled.get("schema_version") == AssetCore.SCHEMA_VERSION \
		and str(settled.get("contract_id", "")) == AssetCore.INTERNAL_RECEIPT_ID \
		and str(prebound.get("monster_card_mode", "")) == "DEPLOY_NEW" \
		and str(prebound.get("card_instance_id", "")) == card_id and str(prebound.get("card_definition_id", "")) == definition_id \
		and str(prebound.get("owner_player_id", "")) == owner_id \
		and str(native.get("request_id", "")) == str(prebound.get("request_id", "")) \
		and str(native.get("action_fingerprint", "")) == str(prebound.get("action_fingerprint", "")) \
		and str(native.get("card_instance_id", "")) == card_id and str(native.get("card_definition_id", "")) == definition_id \
		and str(native.get("owner_player_id", "")) == owner_id and str(native.get("monster_card_mode", "")) == "DEPLOY_NEW" \
		and native.get("outcome_id") == "monster_card_resolved" and native.get("accepted") == true \
		and native.get("exact_once") == true and native.get("mode_auto_converted") == false \
		and int(native.get("mode_auto_conversion_count", -1)) == 0 \
		and str(native.get("source_instance_id", "")) == str(evidence.get("source_instance_id", "")) \
		and str(native.get("receipt_id", "")) == str(evidence.get("native_receipt_id", "")) \
		and str(native.get("receipt_fingerprint", "")) == str(evidence.get("native_receipt_fingerprint", "")) \
		and str(native.get("card_destination", "")) == "personal_discard" \
		and str(source.get("source_instance_id", "")) == str(evidence.get("source_instance_id", "")) \
		and str(source.get("owner_player_id", "")) == owner_id and str(source.get("monster_family_id", "")) == family \
		and str(source.get("created_from_card_instance_id", "")) == card_id \
		and str(source.get("status", "")) == "active" and int(source.get("hp", 0)) > 0 \
		and int(source.get("rank", 0)) >= int(native.get("new_rank", 0)) \
		and str(settled.get("operation_id", "")) == "settle_next_action" \
		and str(settled.get("outcome_id", "")) == "success" and settled.get("accepted") == true \
		and settled.get("asset_refund_applied") == false \
		and str(settled.get("batch_id", "")) == committed_batch and str(settled.get("actor_id", "")) == owner_id \
		and str(settled.get("action_id", "")) == str(evidence.get("action_id", "")) \
		and str(settled.get("receipt_id", "")) == str(evidence.get("asset_settlement_receipt_id", "")) \
		and str(settled.get("receipt_fingerprint", "")) == str(evidence.get("asset_settlement_receipt_fingerprint", ""))


static func _sealed_valid(value: Dictionary, field: String) -> bool:
	var unsealed := value.duplicate(true)
	unsealed.erase(field)
	return str(value.get(field, "")) == Identity.canonical_sha256(unsealed)


static func _chapter_semantic_valid(semantic: Dictionary, chapter_id: String, owner_id: String) -> bool:
	var semantic_id := "character.chapter.twin.monster." + Identity.canonical_sha256({
		"chapter_id": chapter_id, "local_player_id": owner_id,
	}).left(32)
	return bool(CapacityPort.validation_report(semantic).get("valid", false)) \
		and str(semantic.get("player_id", "")) == owner_id \
		and str(semantic.get("character_semantic_id", "")) == semantic_id \
		and semantic.get("revision") == 1 and semantic.get("monster_control_capacity_modifier") == 1 \
		and CapacityPort.effective_capacity(semantic) == 2



func observe_track_acquisition(presentation: Dictionary, track_receipt: Dictionary, port_journal: Dictionary) -> Dictionary:
	# Only Main's owned Coordinator calls this with the live RuntimeOwner's
	# immutable CARD_ACQUIRE signal and actual Track/Port reads. UI intents and
	# arbitrary client-supplied proof payloads are not accepted gameplay routes.
	if _contract.is_empty():
		return {"accepted": false, "reason_code": "chapter_objective_not_initialized"}
	if not _is_paid_objective():
		return {"accepted": false, "reason_code": "chapter_acquisition_not_required"}
	var composite := _matching_composite(port_journal, str(track_receipt.get("request_id", "")))
	if not _acquisition_inputs_valid(presentation, track_receipt, port_journal, composite):
		return {"accepted": false, "reason_code": "chapter_paid_acquisition_invalid"}
	var card_id := str(presentation.get("card_instance_id", ""))
	var proof := {
		"schema": "V076ChapterTrackAcquisitionProofV1",
		"card_instance_id": card_id,
		"card_definition_id": str(presentation.get("card_definition_id", "")),
		"source_track_instance_id": str(presentation.get("source_track_instance_id", "")),
		"owner_player_id": _local_player_id,
		"acquired_batch_id": str(presentation.get("batch_id", "")),
		"source_receipt_id": str(track_receipt.get("receipt_id", "")),
		"source_authority_request_id": str(track_receipt.get("request_id", "")),
		"source_receipt_fingerprint": str(track_receipt.get("receipt_fingerprint", "")),
		"composite_receipt_fingerprint": str(composite.get("receipt_fingerprint", "")),
		"presentation_receipt_id": str(presentation.get("receipt_id", "")),
		"presentation_receipt_fingerprint": str(presentation.get("receipt_fingerprint", "")),
	}
	proof["proof_fingerprint"] = Identity.canonical_sha256(proof)
	if _acquired_by_card_id.has(card_id):
		if (_acquired_by_card_id[card_id] as Dictionary) != proof:
			return {"accepted": false, "reason_code": "chapter_acquired_card_identity_collision"}
		return {"accepted": true, "reason_code": "chapter_acquisition_replay", "new_acquisition": false}
	_acquired_by_card_id[card_id] = proof
	return {"accepted": true, "reason_code": "chapter_acquisition_observed", "new_acquisition": true}


func _acquisition_inputs_valid(presentation: Dictionary, track_receipt: Dictionary, journal: Dictionary, composite: Dictionary) -> bool:
	if not TrackCore.is_pure_data(track_receipt) or not TrackCore.is_pure_data(journal) or not TrackCore.is_pure_data(composite):
		return false
	if not _exact_fields(journal, TrackPort.RECEIPT_JOURNAL_FIELDS) \
		or int(journal.get("schema_version", -1)) != TrackPort.SCHEMA_VERSION \
		or str(journal.get("interface_id", "")) != TrackPort.RECEIPT_JOURNAL_INTERFACE_ID \
		or str(journal.get("ruleset_id", "")) != TrackPort.RULESET_ID \
		or str(journal.get("domain_id", "")) != TrackPort.DOMAIN_ID \
		or str(journal.get("match_instance_id", "")) != _match_id \
		or str(journal.get("journal_fingerprint", "")) != TrackCore.fingerprint(journal, "journal_fingerprint"):
		return false
	if not bool(track_receipt.get("accepted", false)) \
		or str(track_receipt.get("action_id", "")) != TrackCore.ACTION_PURCHASE_VISIBLE_NORMAL_CARD \
		or str(track_receipt.get("destination_zone", "")) != "personal_discard" \
		or str(track_receipt.get("receipt_fingerprint", "")) != TrackCore.fingerprint(track_receipt, "receipt_fingerprint"):
		return false
	if not _exact_fields(composite, TrackPort.COMPOSITE_RECEIPT_FIELDS) \
		or int(composite.get("schema_version", -1)) != TrackPort.SCHEMA_VERSION \
		or str(composite.get("interface_id", "")) != TrackPort.COMPOSITE_RECEIPT_INTERFACE_ID \
		or str(composite.get("ruleset_id", "")) != TrackPort.RULESET_ID \
		or str(composite.get("domain_id", "")) != TrackPort.DOMAIN_ID \
		or not bool(composite.get("accepted", false)) \
		or not bool(composite.get("external_participants_finalized", false)) \
		or not composite.get("participant_commits") is Array \
		or composite.get("track_receipt") != track_receipt \
		or str(composite.get("action_id", "")) != str(track_receipt.get("action_id", "")) \
		or str(composite.get("intent_fingerprint", "")) != str(track_receipt.get("intent_fingerprint", "")) \
		or str(composite.get("request_id", "")) != str(track_receipt.get("request_id", "")) \
		or str(composite.get("destination_zone", "")) != "personal_discard" \
		or str(composite.get("receipt_fingerprint", "")) != TrackCore.fingerprint(composite, "receipt_fingerprint"):
		return false
	var participants := composite.get("participant_commits", []) as Array
	if participants.size() != 2:
		return false
	var found_roles: Array[String] = []
	for row_variant in participants:
		if not row_variant is Dictionary:
			return false
		var row := row_variant as Dictionary
		var role := str(row.get("participant_role", ""))
		if not _exact_fields(row, TrackPort.PARTICIPANT_COMMIT_FIELDS) \
			or role not in ["cash", "personal_discard"] or role in found_roles \
			or row.get("finalize_count") != 1 \
			or str(row.get("request_id", "")) != str(composite.get("request_id", "")) \
			or str(row.get("transaction_id", "")) != str(composite.get("transaction_id", "")) \
			or not Identity.valid_sha256(str(row.get("participant_receipt_fingerprint", ""))):
			return false
		var authority_delta := track_receipt.get("cash_delta" if role == "cash" else "inventory_commit", {}) as Dictionary
		if str(row.get("authority_id", "")) != str(authority_delta.get("external_authority_id", "")) or str(row.get("authority_id", "")).is_empty():
			return false
		found_roles.append(role)
	if str(presentation.get("schema", "")) != "V076OwnerPrivateCardLifecyclePresentationReceiptV1" \
		or not bool(presentation.get("accepted", false)) \
		or str(presentation.get("receipt_scope", "")) != "owner_private" \
		or str(presentation.get("privacy_class", "")) != "CURRENT_PLAYER" \
		or not bool(presentation.get("current_player_authorized", false)) \
		or str(presentation.get("owner_player_id", "")) != _local_player_id \
		or str(presentation.get("event_kind", "")) != "CARD_ACQUIRE" \
		or str(presentation.get("source_zone", "")) != "track" \
		or str(presentation.get("target_zone", "")) != "discard" \
		or not str(presentation.get("batch_id", "")).begins_with("batch.%s." % _match_id) \
		or str(presentation.get("source_authority_receipt_id", "")) != str(track_receipt.get("request_id", "")) \
		or str(presentation.get("source_receipt_id", "")) != str(track_receipt.get("receipt_id", "")) \
		or str(presentation.get("source_receipt_fingerprint", "")) != str(track_receipt.get("receipt_fingerprint", "")) \
		or str(presentation.get("source_authority_receipt_fingerprint", "")) != str(track_receipt.get("receipt_fingerprint", "")) \
		or not presentation.get("card_projection") is Dictionary:
		return false
	var unsealed := presentation.duplicate(true)
	unsealed.erase("receipt_fingerprint")
	if str(presentation.get("receipt_fingerprint", "")) != Identity.canonical_sha256(unsealed):
		return false
	var card := presentation.get("card_projection", {}) as Dictionary
	var card_id := str(presentation.get("card_instance_id", ""))
	var definition_id := str(presentation.get("card_definition_id", ""))
	var definition := CardRegistry.definition(definition_id)
	return not card_id.is_empty() and card_id == str(card.get("instance_id", "")) \
		and definition_id == str(card.get("definition_id", card.get("card_definition_id", ""))) \
		and not str(presentation.get("source_track_instance_id", "")).is_empty() \
		and str(card.get("origin_class", "")) == "standard" \
		and int(card.get("level", -1)) == int(definition.get("level", -2)) \
		and str(card.get("card_type", "")) == str(definition.get("card_type", "")) \
		and _paid_definition_allowed(definition)


static func _matching_composite(journal: Dictionary, request_id: String) -> Dictionary:
	if request_id.is_empty() or not journal.get("composite_receipts") is Array:
		return {}
	var found: Dictionary = {}
	for receipt_variant in journal.get("composite_receipts", []) as Array:
		if not receipt_variant is Dictionary:
			return {}
		var receipt := receipt_variant as Dictionary
		if str(receipt.get("request_id", "")) == request_id:
			if not found.is_empty():
				return {}
			found = receipt
	return found


static func _proof_valid(value: Variant, match_id: String, owner_id: String) -> bool:
	if not value is Dictionary:
		return false
	var proof := value as Dictionary
	if not _exact_fields(proof, ACQUISITION_PROOF_FIELDS) \
		or str(proof.get("schema", "")) != "V076ChapterTrackAcquisitionProofV1" \
		or str(proof.get("owner_player_id", "")) != owner_id \
		or not str(proof.get("acquired_batch_id", "")).begins_with("batch.%s." % match_id) \
		or not _paid_definition_allowed(CardRegistry.definition(str(proof.get("card_definition_id", "")))):
		return false
	for key in ["card_instance_id", "source_track_instance_id", "source_receipt_id", "source_authority_request_id", "presentation_receipt_id"]:
		if not proof.get(key) is String or str(proof.get(key, "")).is_empty():
			return false
	for key in ["source_receipt_fingerprint", "composite_receipt_fingerprint", "presentation_receipt_fingerprint", "proof_fingerprint"]:
		if not Identity.valid_sha256(str(proof.get(key, ""))):
			return false
	var unsealed := proof.duplicate(true)
	unsealed.erase("proof_fingerprint")
	return str(proof.get("proof_fingerprint", "")) == Identity.canonical_sha256(unsealed)


static func _exact_fields(value: Dictionary, fields: Array) -> bool:
	if value.size() != fields.size():
		return false
	for key in fields:
		if not value.has(key):
			return false
	return true


static func _batch_precedes(earlier: String, later: String) -> bool:
	var earlier_index := earlier.get_slice(".", earlier.get_slice_count(".") - 1)
	var later_index := later.get_slice(".", later.get_slice_count(".") - 1)
	return earlier_index.is_valid_int() and later_index.is_valid_int() and int(earlier_index) >= 1 and int(earlier_index) < int(later_index)


func _is_paid_objective() -> bool:
	return str((_contract.get("objective_spec", {}) as Dictionary).get("objective_id", "")) == OBJECTIVE_ID


static func _paid_definition_allowed(definition: Dictionary) -> bool:
	return str(definition.get("origin_class", "")) == "standard" \
		and str(definition.get("card_type", "")).begins_with("monster.") \
		and str(definition.get("card_type", "")).trim_prefix("monster.") in CardRegistry.MONSTER_FAMILY_IDS \
		and int(definition.get("level", -1)) >= 1 and int(definition.get("level", -1)) <= 4 \
		and int(definition.get("primary_asset_cost", -1)) == int(definition.get("level", -1)) + 1 \
		and int(definition.get("secondary_asset_cost", -1)) == 0 \
		and int(definition.get("any_asset_cost", -1)) == 0


static func _paid_cost_matches(value: Variant, definition: Dictionary) -> bool:
	if not value is Dictionary or not _paid_definition_allowed(definition):
		return false
	var assets := value as Dictionary
	var colors := ["life", "energy", "industry", "technology", "commerce", "shipping"]
	if not _exact_fields(assets, colors):
		return false
	for color in colors:
		var expected := int(definition.get("primary_asset_cost", -1)) if color == str(definition.get("primary_color", "")) else 0
		if not assets.get(color) is int or int(assets.get(color, -1)) != expected:
			return false
	return true
