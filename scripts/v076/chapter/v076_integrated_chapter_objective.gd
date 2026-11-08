extends "res://scripts/v076/chapter/v076_monster_chapter_objective.gd"
class_name V076IntegratedChapterObjective

# Fifth-chapter only, read-only Main observer. Inherit the existing immutable
# track/native monster/payment joins; never initialize them with a pretend
# third-chapter contract and never call the third two-source goal evaluator.
const MonsterEvidence := preload("res://scripts/v076/chapter/v076_monster_chapter_objective.gd")
const DrawEvidence := preload("res://scripts/v076/chapter/v076_military_chapter_objective.gd")
const FacilityCore := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const DbgCore := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const INTEGRATED_CHAPTER_ID := "chapter.05.economy_monster_frontier"
const INTEGRATED_OBJECTIVE_ID := "cross_region_facilities_and_same_color_active_monster"
const DRAW_SCHEMA := "V076ChapterMonsterDrawProofV1"
const DRAW_FIELDS := ["schema", "card_instance_id", "card_definition_id", "drawn_batch_id", "presentation_receipt", "native_dbg_receipt", "proof_fingerprint"]
const FACILITY_EVIDENCE_FIELDS := ["committed_batch_id", "bound_action", "public_receipt", "created_facility_id", "asset_settlement_receipt"]
const INTEGRATED_RESULT_FIELDS := ["schema", "catalog_id", "chapter_id", "chapter_revision", "chapter_fingerprint", "match_id", "local_player_id", "status", "objective_id", "committed_action_count", "committed_action_ids", "source_receipt_ids", "completed_batch_id", "batch_state_fingerprint", "completion_boundary", "completion_scope", "match_victory_rules_changed", "world_state_written", "result_fingerprint", "acquisition_proofs", "monster_draw_proof", "monster_deployment_evidence", "active_monster_source", "facility_build_evidence", "current_owned_facility_slots", "combat_checkpoint_fingerprint", "monster_state_fingerprint", "asset_batch_state_fingerprint", "character_capacity_semantic"]
const MAX_FIFTH_PURCHASES := 32
const MAX_FIFTH_BUILDS := 96

var _drawn_by_card_id: Dictionary = {}
var _facility_builds_by_id: Dictionary = {}
var _current_owned_facility_slots: Array = []
var _last_reason := ""


func initialize(contract: Dictionary, match_id: String, local_player_id: String) -> Dictionary:
	if not _contract.is_empty():
		return {"accepted": false, "reason_code": "chapter_objective_already_initialized"}
	if not bool(Catalog.validate_start_contract(contract).get("valid", false)) \
		or str(contract.get("chapter_id", "")) != INTEGRATED_CHAPTER_ID \
		or str((contract.get("objective_spec", {}) as Dictionary).get("objective_id", "")) != INTEGRATED_OBJECTIVE_ID \
		or str(contract.get("match_victory_policy", "")) != "chapter_goal_only" \
		or match_id.is_empty() or local_player_id.is_empty():
		return {"accepted": false, "reason_code": "chapter_integrated_contract_invalid"}
	_contract = contract.duplicate(true)
	_match_id = match_id
	_local_player_id = local_player_id
	return {"accepted": true, "reason_code": "chapter_integrated_objective_initialized"}


func _is_paid_objective() -> bool:
	return str((_contract.get("objective_spec", {}) as Dictionary).get("objective_id", "")) == INTEGRATED_OBJECTIVE_ID


func observe_track_acquisition(presentation: Dictionary, track_receipt: Dictionary, port_journal: Dictionary) -> Dictionary:
	var card_id := str(presentation.get("card_instance_id", ""))
	if not _acquired_by_card_id.has(card_id) and _acquired_by_card_id.size() >= MAX_FIFTH_PURCHASES:
		return {"accepted": false, "reason_code": "chapter_integrated_acquisition_capacity"}
	return super.observe_track_acquisition(presentation, track_receipt, port_journal)


func observe_card_draw(presentation: Dictionary, native_dbg_receipt: Dictionary) -> Dictionary:
	if _contract.is_empty():
		return {"accepted": false, "reason_code": "chapter_objective_not_initialized"}
	# Generic native DBG/current-player validator does not change military data.
	if not DrawEvidence._draw_inputs_valid(presentation, native_dbg_receipt, _match_id, _local_player_id):
		return {"accepted": false, "reason_code": "chapter_integrated_draw_invalid"}
	var count := 0
	for row_variant in presentation.get("drawn_card_projections", []) as Array:
		var row := row_variant as Dictionary
		var card_id := str(row.get("instance_id", ""))
		if not _acquired_by_card_id.has(card_id) or _drawn_by_card_id.has(card_id):
			continue
		var acquisition := _acquired_by_card_id[card_id] as Dictionary
		var definition_id := str(row.get("definition_id", row.get("card_definition_id", "")))
		# A purchase during submission can be drawn by the native refill at
		# the end of that same batch. The acquisition was already observed;
		# it need not consume an additional empty batch before the draw.
		if definition_id != str(acquisition.get("card_definition_id", "")) \
			or not _purchase_batch_allows_draw(str(acquisition.get("acquired_batch_id", "")), str(presentation.get("batch_id", ""))):
			continue
		var proof := {"schema": DRAW_SCHEMA, "card_instance_id": card_id, "card_definition_id": definition_id, "drawn_batch_id": str(presentation.get("batch_id", "")), "presentation_receipt": presentation.duplicate(true), "native_dbg_receipt": native_dbg_receipt.duplicate(true)}
		proof["proof_fingerprint"] = Identity.canonical_sha256(proof)
		if not _monster_draw_proof_valid(proof, _match_id, _local_player_id):
			return {"accepted": false, "reason_code": "chapter_integrated_draw_join_invalid"}
		_drawn_by_card_id[card_id] = proof
		count += 1
	return {"accepted": true, "reason_code": "chapter_integrated_draw_observed", "new_drawn_cards": count}


func observe_committed_batch(batch: Dictionary, checkpoint: Dictionary, asset_state: Dictionary) -> Dictionary:
	if _contract.is_empty():
		return {"accepted": false, "reason_code": "chapter_objective_not_initialized"}
	if not _boundary_inputs_valid(batch, checkpoint, asset_state):
		return {"accepted": false, "reason_code": "chapter_integrated_boundary_authority_invalid"}
	if not _completion.is_empty():
		return {"accepted": true, "reason_code": "chapter_objective_completion_replay", "newly_completed": false, "progress": snapshot(), "completion": _completion.duplicate(true)}
	var monster_state := (checkpoint.get("state", {}) as Dictionary).get("monster_state", {}) as Dictionary
	var native_journal := monster_state.get("receipt_journal", []) as Array
	var queue := batch.get("authority_queue", []) as Array
	var public_receipts := batch.get("resolution_receipts", []) as Array
	var observed_new_actions := 0
	for index in range(queue.size()):
		var action := (queue[index] as Dictionary).get("action", {}) as Dictionary
		var evidence := _deployment_evidence(batch, action, public_receipts[index] as Dictionary, native_journal, asset_state)
		if not evidence.is_empty():
			var card_id := str(evidence.get("card_instance_id", ""))
			if _drawn_by_card_id.has(card_id) and _batch_precedes(str((_drawn_by_card_id[card_id] as Dictionary).get("drawn_batch_id", "")), str(batch.get("batch_id", ""))):
				var source_id := str(evidence.get("source_instance_id", ""))
				if _deployments_by_source.has(source_id) and _deployments_by_source[source_id] != evidence:
					return {"accepted": false, "reason_code": "chapter_monster_deployment_identity_collision"}
				if not _deployments_by_source.has(source_id):
					_deployments_by_source[source_id] = evidence
					observed_new_actions += 1
		var facility_evidence := _facility_build_evidence(batch, action, public_receipts[index] as Dictionary, asset_state)
		if not facility_evidence.is_empty():
			var facility_id := str(facility_evidence.get("created_facility_id", ""))
			if _facility_builds_by_id.has(facility_id) and _facility_builds_by_id[facility_id] != facility_evidence:
				return {"accepted": false, "reason_code": "chapter_integrated_facility_identity_collision"}
			if not _facility_builds_by_id.has(facility_id):
				if _facility_builds_by_id.size() >= MAX_FIFTH_BUILDS:
					return {"accepted": false, "reason_code": "chapter_integrated_facility_observation_capacity"}
				_facility_builds_by_id[facility_id] = facility_evidence
				observed_new_actions += 1
	_last_counted_batch_id = str(batch.get("batch_id", ""))
	var semantic := (monster_state.get("character_capacity_semantics", {}) as Dictionary).get(_local_player_id, {}) as Dictionary
	_effective_capacity = CapacityPort.effective_capacity(semantic)
	_current_owned_facility_slots = []
	var facility_state := batch.get("facility_substate", {}) as Dictionary
	var slots := facility_state.get("facility_slots", {}) as Dictionary
	var slot_ids := slots.keys()
	slot_ids.sort()
	for slot_id in slot_ids:
		var slot := slots[slot_id] as Dictionary
		var facility_id := str(slot.get("facility_id", ""))
		if _facility_builds_by_id.has(facility_id) and _current_facility_matches(slot, _facility_builds_by_id[facility_id] as Dictionary, _match_id, _local_player_id, _last_counted_batch_id):
			_current_owned_facility_slots.append(slot.duplicate(true))
	_active_sources = []
	var sources := monster_state.get("sources", {}) as Dictionary
	var source_ids := sources.keys()
	source_ids.sort()
	for source_id in source_ids:
		var source := sources[source_id] as Dictionary
		if source.get("owner_player_id") == _local_player_id and source.get("status") == "active" \
			and int(source.get("hp", 0)) > 0 and _deployments_by_source.has(str(source_id)):
			_active_sources.append(source.duplicate(true))
	var choice := _select_goal_pair(_current_owned_facility_slots, _active_sources, _deployments_by_source)
	_last_reason = "chapter_integrated_economy_or_active_monster_pending"
	var newly_completed := false
	if not choice.is_empty() and _default_capacity_valid(semantic, _local_player_id):
		_completion = _build_integrated_completion(batch, checkpoint, asset_state, monster_state, semantic, choice)
		var valid := validate_integrated_completion(_completion)
		if not bool(valid.get("valid", false)):
			_completion = {}
			_last_reason = str(valid.get("reason_code", "chapter_integrated_completion_validation_failed"))
			return {"accepted": false, "reason_code": _last_reason, "newly_completed": false}
		newly_completed = true
		_last_reason = "chapter_integrated_goal_completed"
	return {"accepted": true, "reason_code": _last_reason, "observed_new_actions": observed_new_actions, "newly_completed": newly_completed, "progress": snapshot(), "completion": _completion.duplicate(true)}


func _facility_build_evidence(batch: Dictionary, action: Dictionary, public_receipt: Dictionary, asset_state: Dictionary) -> Dictionary:
	if action.get("action_domain") != "facility" or action.get("actor_id") != _local_player_id \
		or public_receipt.get("action_id") != action.get("action_id") or public_receipt.get("actor_id") != _local_player_id \
		or public_receipt.get("outcome_id") != "facility_action_resolved" or public_receipt.get("facility_created") != true:
		return {}
	var bound_action := action.duplicate(true)
	bound_action.erase("action_domain")
	var settlement: Dictionary = {}
	for row_variant in asset_state.get("receipts", []) as Array:
		var row := row_variant as Dictionary
		if row.get("action_id") == action.get("action_id") and row.get("operation_id") == "settle_next_action":
			if not settlement.is_empty():
				return {}
			settlement = row
	var matched_reservation := false
	for row_variant in asset_state.get("authority_queue", []) as Array:
		var row := row_variant as Dictionary
		if row.get("action_id") == action.get("action_id") and row.get("actor_id") == _local_player_id \
			and row.get("reservation") == action.get("reserved_assets"):
			matched_reservation = true
	if not matched_reservation:
		return {}
	var evidence := {"committed_batch_id": str(batch.get("batch_id", "")), "bound_action": bound_action, "public_receipt": public_receipt.duplicate(true), "created_facility_id": FacilityCore._created_facility_id(bound_action), "asset_settlement_receipt": settlement.duplicate(true)}
	return evidence if _facility_evidence_valid(evidence, _match_id, _local_player_id, str(batch.get("batch_id", ""))) else {}


static func _facility_evidence_valid(value: Variant, match_id: String, owner_id: String, completed_batch: String) -> bool:
	if not value is Dictionary or not DbgCore.is_pure_data(value):
		return false
	var evidence := value as Dictionary
	if not MonsterEvidence._exact_fields(evidence, FACILITY_EVIDENCE_FIELDS):
		return false
	for field in ["bound_action", "public_receipt", "asset_settlement_receipt"]:
		if not evidence.get(field) is Dictionary:
			return false
	var action := evidence.get("bound_action") as Dictionary
	var receipt := evidence.get("public_receipt") as Dictionary
	var settled := evidence.get("asset_settlement_receipt") as Dictionary
	var batch_id := str(evidence.get("committed_batch_id", ""))
	if not batch_id.begins_with("batch.%s." % match_id) or (batch_id != completed_batch and not MonsterEvidence._batch_precedes(batch_id, completed_batch)) \
		or not FacilityCore._action_error(action).is_empty() \
		or action.get("actor_id") != owner_id or action.get("facility_action_mode") != "BUILD_NEW" \
		or receipt.get("actor_id") != owner_id or receipt.get("action_id") != action.get("action_id") or receipt.get("batch_id") != batch_id \
		or receipt.get("facility_action_mode") != "BUILD_NEW" or receipt.get("facility_created") != true \
		or receipt.get("facility_upgraded") != false or receipt.get("facility_repaired") != false \
		or receipt.get("asset_reservation_consumed") != true or receipt.get("asset_reservation_released") != false \
		or evidence.get("created_facility_id") != FacilityCore._created_facility_id(action):
		return false
	if not _facility_public_receipt_valid(receipt, action, batch_id):
		return false
	var origin := str(action.get("origin_class", ""))
	if origin == "starter_bootstrap" and (str(action.get("facility_type", "")) not in ["factory", "market"] or action.get("source_card_rank") != 1):
		return false
	if origin not in ["starter_bootstrap", "standard"]:
		return false
	var expected := {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}
	if origin == "standard":
		var definition_id := CardRegistry.standard_definition_id(str(action.get("facility_type", "")), str(action.get("industry_id", "")), int(action.get("source_card_rank", 0)))
		var definition := CardRegistry.definition(definition_id)
		if definition.is_empty() or definition.get("origin_class") != "standard":
			return false
		expected[str(action.get("industry_id", ""))] = int(definition.get("primary_asset_cost", -1))
	if action.get("reserved_assets") != expected or not AssetCore._receipt_error(settled).is_empty() \
		or settled.get("operation_id") != "settle_next_action" or settled.get("batch_id") != batch_id \
		or settled.get("actor_id") != owner_id or settled.get("action_id") != action.get("action_id") \
		or settled.get("accepted") != true or settled.get("outcome_id") != "success" or settled.get("asset_refund_applied") != false:
		return false
	return true


static func _facility_public_receipt_valid(public_receipt: Dictionary, action: Dictionary, batch_id: String) -> bool:
	var fields := FacilityCore.RECEIPT_FIELDS.duplicate()
	fields.append_array(["action_domain", "action_binding"])
	if not MonsterEvidence._exact_fields(public_receipt, fields) or public_receipt.get("action_domain") != "facility" \
		or public_receipt.get("action_binding") != {} or public_receipt.get("schema_version") != FacilityCore.SCHEMA_VERSION \
		or public_receipt.get("contract_id") != FacilityCore.RECEIPT_ID or public_receipt.get("accepted") != true \
		or public_receipt.get("outcome_id") != "facility_action_resolved" or public_receipt.get("reason_code") != "facility_action_resolved" \
		or public_receipt.get("invalid_target_policy_id") != FacilityCore.INVALID_TARGET_POLICY_ID \
		or public_receipt.get("normal_card_destination") != "discard" or public_receipt.get("action_slot_refunded") != false \
		or public_receipt.get("target_reselected") != false or not public_receipt.get("state_revision") is int \
		or int(public_receipt.get("state_revision", 0)) <= 0 \
		or public_receipt.get("asset_release_amount") != {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}:
		return false
	for field in ["accepted", "asset_reservation_released", "asset_reservation_consumed", "action_slot_refunded", "target_reselected", "facility_created", "facility_upgraded", "facility_repaired", "exact_once"]:
		if not public_receipt.get(field) is bool:
			return false
	# Actual V075 stores this authority receipt, not the temporary legacy
	# FacilityCore receipt. Keep its native signature unchanged; do not rebuild
	# or re-sign an alleged legacy receipt. The official wrapper identity binds
	# batch and full action, avoiding queue-local ID collisions across batches.
	var public_action := action.duplicate(true)
	public_action["action_domain"] = "facility"
	var entry := {"anonymous_action_id": public_receipt.get("anonymous_action_id"), "action_id": action.get("action_id"), "actor_id": action.get("actor_id"), "action_domain": "facility", "action": public_action}
	return BatchCore._receipt_binding_valid(public_receipt, entry, batch_id)


static func _current_facility_matches(slot: Dictionary, evidence: Dictionary, match_id: String, owner_id: String, completed_batch: String) -> bool:
	if not bool(FacilityCore.slot_validation_report(slot).get("valid", false)) or not _facility_evidence_valid(evidence, match_id, owner_id, completed_batch):
		return false
	var action := evidence.get("bound_action", {}) as Dictionary
	return slot.get("occupancy") == "occupied" and slot.get("owner_id") == owner_id \
		and slot.get("facility_id") == evidence.get("created_facility_id") and slot.get("slot_id") == action.get("target_slot_id") \
		and slot.get("region_id") == action.get("region_id") and slot.get("facility_type") == action.get("facility_type") \
		and slot.get("industry_id") == action.get("industry_id") and int(slot.get("facility_generation", 0)) >= 1 \
		and int(slot.get("rank", 0)) >= int(action.get("source_card_rank", 0))


static func _select_goal_pair(slots: Array, active_sources: Array, deployments: Dictionary) -> Dictionary:
	for source_variant in active_sources:
		var source := source_variant as Dictionary
		var evidence := deployments.get(str(source.get("source_instance_id", "")), {}) as Dictionary
		var color := str(CardRegistry.definition(str(evidence.get("card_definition_id", ""))).get("primary_color", ""))
		if color.is_empty():
			continue
		for first_index in range(slots.size()):
			var first := slots[first_index] as Dictionary
			for second_index in range(first_index + 1, slots.size()):
				var second := slots[second_index] as Dictionary
				if first.get("region_id") != second.get("region_id") and (first.get("industry_id") == color or second.get("industry_id") == color):
					return {"source": source.duplicate(true), "slots": [first.duplicate(true), second.duplicate(true)]}
	return {}


func _build_integrated_completion(batch: Dictionary, checkpoint: Dictionary, asset_state: Dictionary, monster_state: Dictionary, semantic: Dictionary, choice: Dictionary) -> Dictionary:
	var source := choice.get("source", {}) as Dictionary
	var deployment := _deployments_by_source[str(source.get("source_instance_id", ""))] as Dictionary
	var card_id := str(deployment.get("card_instance_id", ""))
	var facility_proofs: Array = []
	var actions: Array = []
	var receipts: Array = []
	for slot_variant in choice.get("slots", []) as Array:
		var slot := slot_variant as Dictionary
		var proof := _facility_builds_by_id[str(slot.get("facility_id", ""))] as Dictionary
		facility_proofs.append(proof.duplicate(true))
		actions.append(str((proof.get("bound_action", {}) as Dictionary).get("action_id", "")))
		receipts.append(str((proof.get("public_receipt", {}) as Dictionary).get("receipt_id", "")))
	var result := {
		"schema": RESULT_SCHEMA, "catalog_id": Catalog.CATALOG_ID, "chapter_id": INTEGRATED_CHAPTER_ID,
		"chapter_revision": int(_contract.get("chapter_revision", 0)), "chapter_fingerprint": str(_contract.get("chapter_fingerprint", "")),
		"match_id": _match_id, "local_player_id": _local_player_id, "status": "completed", "objective_id": INTEGRATED_OBJECTIVE_ID,
		"committed_action_count": 3, "committed_action_ids": actions + [str(deployment.get("action_id", ""))],
		"source_receipt_ids": receipts + [str(deployment.get("native_receipt_id", ""))],
		"completed_batch_id": str(batch.get("batch_id", "")), "batch_state_fingerprint": str(batch.get("state_fingerprint", "")),
		"completion_boundary": "full_public_batch_resolved", "completion_scope": "chapter_only", "match_victory_rules_changed": true, "world_state_written": false,
		"acquisition_proofs": [(_acquired_by_card_id[card_id] as Dictionary).duplicate(true)],
		"monster_draw_proof": (_drawn_by_card_id[card_id] as Dictionary).duplicate(true), "monster_deployment_evidence": deployment.duplicate(true),
		"active_monster_source": source.duplicate(true), "facility_build_evidence": facility_proofs, "current_owned_facility_slots": (choice.get("slots", []) as Array).duplicate(true),
		"combat_checkpoint_fingerprint": str(checkpoint.get("checkpoint_fingerprint", "")), "monster_state_fingerprint": str(monster_state.get("state_fingerprint", "")),
		"asset_batch_state_fingerprint": Identity.canonical_sha256(asset_state), "character_capacity_semantic": semantic.duplicate(true),
	}
	result["result_fingerprint"] = Identity.canonical_sha256(result)
	return result


static func _default_capacity_valid(semantic: Dictionary, owner_id: String) -> bool:
	return semantic.get("player_id") == owner_id and semantic.get("monster_control_capacity_modifier") == 0 \
		and bool(CapacityPort.validation_report(semantic).get("valid", false)) and CapacityPort.effective_capacity(semantic) == 1


static func _purchase_batch_allows_draw(acquired_batch: String, drawn_batch: String) -> bool:
	return not acquired_batch.is_empty() and (acquired_batch == drawn_batch or MonsterEvidence._batch_precedes(acquired_batch, drawn_batch))


static func _monster_draw_proof_valid(value: Variant, match_id: String, owner_id: String) -> bool:
	if not value is Dictionary or not DbgCore.is_pure_data(value):
		return false
	var proof := value as Dictionary
	if not MonsterEvidence._exact_fields(proof, DRAW_FIELDS) or proof.get("schema") != DRAW_SCHEMA \
		or not proof.get("presentation_receipt") is Dictionary or not proof.get("native_dbg_receipt") is Dictionary:
		return false
	var presentation := proof.get("presentation_receipt") as Dictionary
	var native := proof.get("native_dbg_receipt") as Dictionary
	var definition := CardRegistry.definition(str(proof.get("card_definition_id", "")))
	if not DrawEvidence._draw_inputs_valid(presentation, native, match_id, owner_id) \
		or proof.get("drawn_batch_id") != presentation.get("batch_id") or definition.get("level") != 1 \
		or not MonsterEvidence._paid_definition_allowed(definition) or str(proof.get("card_instance_id", "")).is_empty():
		return false
	var matches := 0
	for row_variant in presentation.get("drawn_card_projections", []) as Array:
		var row := row_variant as Dictionary
		if row.get("instance_id") == proof.get("card_instance_id") and str(row.get("definition_id", row.get("card_definition_id", ""))) == str(proof.get("card_definition_id", "")):
			matches += 1
	var unsealed := proof.duplicate(true)
	unsealed.erase("proof_fingerprint")
	# Native complete_batch reports changed_instance_ids=[]; RuntimeOwner signs
	# the actual before/after local-hand difference as drawn_card_projections.
	# _draw_inputs_valid above binds that presentation to the native request.
	return matches == 1 and proof.get("proof_fingerprint") == Identity.canonical_sha256(unsealed)


static func validate_integrated_completion(value: Variant) -> Dictionary:
	if not value is Dictionary or not DbgCore.is_pure_data(value):
		return {"valid": false, "reason_code": "chapter_integrated_completion_not_closed_data"}
	var result := value as Dictionary
	if not MonsterEvidence._exact_fields(result, INTEGRATED_RESULT_FIELDS):
		return {"valid": false, "reason_code": "chapter_integrated_completion_fields_invalid"}
	var contract := Catalog.start_contract(INTEGRATED_CHAPTER_ID)
	if contract.is_empty() or result.get("schema") != RESULT_SCHEMA or result.get("catalog_id") != Catalog.CATALOG_ID \
		or result.get("chapter_id") != INTEGRATED_CHAPTER_ID or result.get("objective_id") != INTEGRATED_OBJECTIVE_ID \
		or result.get("status") != "completed" or result.get("chapter_revision") != contract.get("chapter_revision") \
		or result.get("chapter_fingerprint") != contract.get("chapter_fingerprint") or contract.get("match_victory_policy") != "chapter_goal_only" \
		or result.get("completion_boundary") != "full_public_batch_resolved" or result.get("completion_scope") != "chapter_only" \
		or result.get("world_state_written") != false or result.get("match_victory_rules_changed") != true or result.get("committed_action_count") != 3:
		return {"valid": false, "reason_code": "chapter_integrated_completion_contract_invalid"}
	if not result.get("chapter_revision") is int or not result.get("committed_action_count") is int \
		or not result.get("world_state_written") is bool or not result.get("match_victory_rules_changed") is bool:
		return {"valid": false, "reason_code": "chapter_integrated_completion_types_invalid"}
	var match_id := str(result.get("match_id", ""))
	var owner_id := str(result.get("local_player_id", ""))
	var batch_id := str(result.get("completed_batch_id", ""))
	if match_id.is_empty() or owner_id.is_empty() or not batch_id.begins_with("batch.%s." % match_id):
		return {"valid": false, "reason_code": "chapter_integrated_completion_context_invalid"}
	for field in ["batch_state_fingerprint", "combat_checkpoint_fingerprint", "monster_state_fingerprint", "asset_batch_state_fingerprint"]:
		if not Identity.valid_sha256(str(result.get(field, ""))):
			return {"valid": false, "reason_code": "chapter_integrated_completion_authority_fingerprint_invalid"}
	for field in ["committed_action_ids", "source_receipt_ids", "acquisition_proofs", "facility_build_evidence", "current_owned_facility_slots"]:
		var required_count := 3 if field in ["committed_action_ids", "source_receipt_ids"] else (1 if field == "acquisition_proofs" else 2)
		if not result.get(field) is Array or (result.get(field) as Array).size() != required_count:
			return {"valid": false, "reason_code": "chapter_integrated_completion_count_invalid"}
	for field in ["monster_draw_proof", "monster_deployment_evidence", "active_monster_source", "character_capacity_semantic"]:
		if not result.get(field) is Dictionary:
			return {"valid": false, "reason_code": "chapter_integrated_completion_payload_invalid"}
	var proof_variant: Variant = (result.get("acquisition_proofs") as Array)[0]
	if not MonsterEvidence._proof_valid(proof_variant, match_id, owner_id):
		return {"valid": false, "reason_code": "chapter_integrated_completion_acquisition_invalid"}
	var proof := proof_variant as Dictionary
	var draw := result.get("monster_draw_proof") as Dictionary
	var deployment := result.get("monster_deployment_evidence") as Dictionary
	var source := result.get("active_monster_source") as Dictionary
	if not _monster_draw_proof_valid(draw, match_id, owner_id) or proof.get("card_instance_id") != draw.get("card_instance_id") \
		or proof.get("card_definition_id") != draw.get("card_definition_id") \
		or not _purchase_batch_allows_draw(str(proof.get("acquired_batch_id", "")), str(draw.get("drawn_batch_id", ""))) \
		or not MonsterEvidence._batch_precedes(str(draw.get("drawn_batch_id", "")), str(deployment.get("committed_batch_id", ""))) \
		or not MonsterEvidence._completion_deployment_valid(deployment, source, proof, match_id, owner_id, batch_id) \
		or not _default_capacity_valid(result.get("character_capacity_semantic") as Dictionary, owner_id):
		return {"valid": false, "reason_code": "chapter_integrated_completion_monster_chain_invalid"}
	var actions := result.get("committed_action_ids") as Array
	var receipts := result.get("source_receipt_ids") as Array
	var builds := result.get("facility_build_evidence") as Array
	var slots := result.get("current_owned_facility_slots") as Array
	var seen := {}
	for index in range(2):
		if not builds[index] is Dictionary or not slots[index] is Dictionary \
			or not _current_facility_matches(slots[index] as Dictionary, builds[index] as Dictionary, match_id, owner_id, batch_id):
			return {"valid": false, "reason_code": "chapter_integrated_completion_facility_chain_invalid"}
		var build := builds[index] as Dictionary
		if actions[index] != (build.get("bound_action", {}) as Dictionary).get("action_id") \
			or receipts[index] != (build.get("public_receipt", {}) as Dictionary).get("receipt_id"):
			return {"valid": false, "reason_code": "chapter_integrated_completion_facility_identity_invalid"}
	for ids in [actions, receipts]:
		seen = {}
		for id_variant in ids:
			if not id_variant is String or str(id_variant).is_empty() or seen.has(str(id_variant)):
				return {"valid": false, "reason_code": "chapter_integrated_completion_duplicate_identity"}
			seen[str(id_variant)] = true
	if actions[2] != deployment.get("action_id") or receipts[2] != deployment.get("native_receipt_id") \
		or _select_goal_pair(slots, [source], {str(source.get("source_instance_id", "")): deployment}).is_empty():
		return {"valid": false, "reason_code": "chapter_integrated_completion_spatial_color_goal_invalid"}
	var unsealed := result.duplicate(true)
	unsealed.erase("result_fingerprint")
	if result.get("result_fingerprint") != Identity.canonical_sha256(unsealed):
		return {"valid": false, "reason_code": "chapter_integrated_completion_fingerprint_invalid"}
	return {"valid": true, "reason_code": "chapter_integrated_completion_valid"}


func snapshot() -> Dictionary:
	var regions := {}
	for slot_variant in _current_owned_facility_slots:
		regions[str((slot_variant as Dictionary).get("region_id", ""))] = true
	return {"chapter_id": str(_contract.get("chapter_id", "")), "match_id": _match_id,
		"committed_action_count": 0 if _completion.is_empty() else 3, "minimum_committed_actions": 3,
		"owned_confirmed_facility_count": _current_owned_facility_slots.size(), "owned_facility_region_count": regions.size(),
		"active_monster_count": _active_sources.size(), "acquired_monster_count": _acquired_by_card_id.size(), "drawn_monster_count": _drawn_by_card_id.size(),
		"same_color_spatial_combination_ready": not _select_goal_pair(_current_owned_facility_slots, _active_sources, _deployments_by_source).is_empty(),
		"effective_monster_control_capacity": _effective_capacity, "last_counted_batch_id": _last_counted_batch_id,
		"completed": not _completion.is_empty(), "completion": _completion.duplicate(true), "last_reason_code": _last_reason, "writes_gameplay_authority": false}


func acquisition_snapshot() -> Dictionary:
	return {"chapter_id": str(_contract.get("chapter_id", "")), "acquired_monster_count": _acquired_by_card_id.size(), "drawn_monster_count": _drawn_by_card_id.size(), "writes_gameplay_authority": false}
