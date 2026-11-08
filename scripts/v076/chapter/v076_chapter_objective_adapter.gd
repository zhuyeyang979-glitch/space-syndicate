extends RefCounted
class_name V076ChapterObjectiveAdapter

const MonsterObjective := preload("res://scripts/v076/chapter/v076_monster_chapter_objective.gd")
const MilitaryObjective := preload("res://scripts/v076/chapter/v076_military_chapter_objective.gd")
const IntegratedObjective := preload("res://scripts/v076/chapter/v076_integrated_chapter_objective.gd")

const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const BatchCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const CardRegistry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const TrackCore := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const TrackPort := preload("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd")
const ACQUISITION_PROOF_FIELDS := ["schema", "card_instance_id", "card_definition_id", "source_track_instance_id", "owner_player_id", "acquired_batch_id", "source_receipt_id", "source_authority_request_id", "source_receipt_fingerprint", "composite_receipt_fingerprint", "presentation_receipt_id", "presentation_receipt_fingerprint", "proof_fingerprint"]
const RESULT_SCHEMA := "V076ChapterObjectiveResultV1"
const LegacySecondRevision1 := preload("res://scripts/v076/chapter/v076_chapter_second_revision1_compatibility.gd")
const RESULT_FIELDS := ["schema", "catalog_id", "chapter_id", "chapter_revision", "chapter_fingerprint", "match_id", "local_player_id", "status", "objective_id", "committed_action_count", "committed_action_ids", "source_receipt_ids", "completed_batch_id", "batch_state_fingerprint", "completion_boundary", "completion_scope", "match_victory_rules_changed", "world_state_written", "result_fingerprint"]

var _contract: Dictionary = {}
var _match_id := ""
var _local_player_id := ""
var _seen_receipts: Dictionary = {}
var _committed_action_ids: Array[String] = []
var _last_counted_batch_id := ""
var _completion: Dictionary = {}
var _acquired_by_card_id: Dictionary = {}
var _paid_action_evidence: Dictionary = {}


func initialize(contract: Dictionary, match_id: String, local_player_id: String) -> Dictionary:
	if not bool(Catalog.validate_start_contract(contract).get("valid", false)):
		return {"accepted": false, "reason_code": "chapter_contract_invalid"}
	if match_id.is_empty() or local_player_id.is_empty():
		return {"accepted": false, "reason_code": "chapter_session_identity_missing"}
	_contract = contract.duplicate(true)
	_match_id = match_id
	_local_player_id = local_player_id
	_seen_receipts = {}
	_committed_action_ids = []
	_last_counted_batch_id = ""
	_completion = {}
	_acquired_by_card_id = {}
	_paid_action_evidence = {}
	return {"accepted": true, "reason_code": "chapter_objective_initialized"}


func observe_committed_batch(state: Dictionary) -> Dictionary:
	# Production integration must feed the RuntimeOwner's actual committed
	# PublicAction state. This is a read-only observer, never a gameplay intent
	# or a route for supplying arbitrary world state. Prefer one invocation at
	# the full-batch boundary, rather than repeating validation per animation.
	if _contract.is_empty():
		return {"accepted": false, "reason_code": "chapter_objective_not_initialized"}
	if not bool(BatchCore.validation_report(state).get("valid", false)):
		return {"accepted": false, "reason_code": "chapter_batch_validation_failed"}
	var batch_id := str(state.get("batch_id", ""))
	if not batch_id.begins_with("batch.%s." % _match_id):
		return {"accepted": false, "reason_code": "chapter_batch_from_other_match"}
	if not (state.get("player_ids", []) as Array).has(_local_player_id):
		return {"accepted": false, "reason_code": "chapter_local_player_missing"}
	if not _completion.is_empty():
		return {"accepted": true, "reason_code": "chapter_objective_completion_replay", "newly_completed": false, "progress": snapshot(), "completion": _completion.duplicate(true)}
	var queue := state.get("authority_queue", []) as Array
	var receipts := state.get("resolution_receipts", []) as Array
	var observed_new_actions := 0
	for index in range(receipts.size()):
		var receipt := receipts[index] as Dictionary
		var entry := queue[index] as Dictionary
		var action := entry.get("action", {}) as Dictionary
		if not _is_goal_action(action, receipt):
			continue
		if _is_paid_objective() and not _acquisition_precedes_batch(action, batch_id):
			continue
		var receipt_id := str(receipt.get("receipt_id", ""))
		var fingerprint := Identity.canonical_sha256(receipt)
		if _seen_receipts.has(receipt_id):
			if str(_seen_receipts[receipt_id]) != fingerprint:
				return {"accepted": false, "reason_code": "chapter_receipt_identity_collision"}
			continue
		_seen_receipts[receipt_id] = fingerprint
		_committed_action_ids.append(str(action.get("action_id", "")))
		if _is_paid_objective():
			_paid_action_evidence[str(action.get("action_id", ""))] = {
				"action_id": str(action.get("action_id", "")), "card_instance_id": str(action.get("source_card_instance_id", "")),
				"facility_receipt_id": receipt_id, "reserved_assets": (action.get("reserved_assets", {}) as Dictionary).duplicate(true),
				"asset_reservation_consumed": bool(receipt.get("asset_reservation_consumed", false)),
			}
		_last_counted_batch_id = batch_id
		observed_new_actions += 1
	var objective := _contract.get("objective_spec", {}) as Dictionary
	var satisfied := _committed_action_ids.size() >= int(objective.get("minimum_committed_actions", 1))
	var boundary_complete := str(state.get("status", "")) == "resolved" \
		and int(state.get("resolution_cursor", -1)) == queue.size()
	var newly_completed := false
	if satisfied and boundary_complete:
		_completion = _build_completion(state)
		newly_completed = true
	return {"accepted": true, "reason_code": "chapter_objective_observed", "observed_new_actions": observed_new_actions, "newly_completed": newly_completed, "progress": snapshot(), "completion": _completion.duplicate(true)}


func _is_goal_action(action: Dictionary, receipt: Dictionary) -> bool:
	var objective := _contract.get("objective_spec", {}) as Dictionary
	if str(action.get("actor_id", "")) != _local_player_id \
		or str(receipt.get("actor_id", "")) != _local_player_id \
		or str(receipt.get("action_id", "")) != str(action.get("action_id", "")) \
		or str(receipt.get("action_domain", "")) != "facility" \
		or str(receipt.get("outcome_id", "")) != "facility_action_resolved" \
		or not bool(receipt.get("facility_created", false)):
		return false
	if _is_paid_objective():
		return _is_paid_goal_action(action, receipt)
	if str(action.get("origin_class", "")) != str(objective.get("required_origin_class", "")) \
		or int(action.get("source_card_rank", -1)) != 1 \
		or str(action.get("facility_action_mode", "")) != str(objective.get("required_action_mode", "")) \
		or str(action.get("facility_type", "")) not in (objective.get("allowed_facility_types", []) as Array) \
		or str(action.get("industry_id", "")) not in (objective.get("allowed_industry_ids", []) as Array):
		return false
	var reservations := action.get("reserved_assets", {}) as Dictionary
	for color in ["life", "energy", "industry", "technology", "commerce", "shipping"]:
		if int(reservations.get(color, -1)) != int(objective.get("required_asset_cost", -2)):
			return false
	return true


func _build_completion(state: Dictionary) -> Dictionary:
	var unsealed := {
		"schema": RESULT_SCHEMA,
		"catalog_id": Catalog.CATALOG_ID,
		"chapter_id": str(_contract.get("chapter_id", "")),
		"chapter_revision": int(_contract.get("chapter_revision", 0)),
		"chapter_fingerprint": str(_contract.get("chapter_fingerprint", "")),
		"match_id": _match_id,
		"local_player_id": _local_player_id,
		"status": "completed",
		"objective_id": str((_contract.get("objective_spec", {}) as Dictionary).get("objective_id", "")),
		"committed_action_count": _committed_action_ids.size(),
		"committed_action_ids": _committed_action_ids.duplicate(),
		"source_receipt_ids": _seen_receipts.keys(),
		"completed_batch_id": str(state.get("batch_id", "")),
		"batch_state_fingerprint": str(state.get("state_fingerprint", "")),
		"completion_boundary": "full_public_batch_resolved",
		"completion_scope": "chapter_only",
		"match_victory_rules_changed": false,
		"world_state_written": false,
	}
	if _is_paid_objective():
		var proofs: Array = []
		var paid_evidence: Array = []
		for action_id in _committed_action_ids:
			var evidence := _paid_action_evidence.get(action_id, {}) as Dictionary
			paid_evidence.append(evidence.duplicate(true))
			proofs.append((_acquired_by_card_id.get(str(evidence.get("card_instance_id", "")), {}) as Dictionary).duplicate(true))
		unsealed["acquisition_proofs"] = proofs
		unsealed["paid_action_evidence"] = paid_evidence
	return _seal_result(unsealed)


func snapshot() -> Dictionary:
	return {
		"chapter_id": str(_contract.get("chapter_id", "")),
		"match_id": _match_id,
		"committed_action_count": _committed_action_ids.size(),
		"minimum_committed_actions": int((_contract.get("objective_spec", {}) as Dictionary).get("minimum_committed_actions", 1)),
		"last_counted_batch_id": _last_counted_batch_id,
		"completed": not _completion.is_empty(),
		"completion": _completion.duplicate(true),
		"writes_gameplay_authority": false,
	}


static func _seal_result(unsealed: Dictionary) -> Dictionary:
	var result := unsealed.duplicate(true)
	result.erase("result_fingerprint")
	result["result_fingerprint"] = Identity.canonical_sha256(result)
	return result


static func validate_completion(value: Variant) -> Dictionary:
	return _validate_completion(value, false)


static func validate_stored_completion(value: Variant) -> Dictionary:
	# Saved history can retain the exact old chapter-2 contract. Live completion
	# submission and new-game start never accept that obsolete revision.
	return _validate_completion(value, true)


static func _validate_completion(value: Variant, allow_stored_history: bool) -> Dictionary:
	if not value is Dictionary:
		return {"valid": false, "reason_code": "chapter_completion_not_dictionary"}
	var result := value as Dictionary
	if str(result.get("chapter_id", "")) == Catalog.FIFTH_CHAPTER_ID:
		return IntegratedObjective.validate_integrated_completion(value)
	if str(result.get("chapter_id", "")) == Catalog.THIRD_CHAPTER_ID:
		return MonsterObjective.validate_completion(value)
	if str(result.get("chapter_id", "")) == Catalog.FOURTH_CHAPTER_ID:
		return MilitaryObjective.validate_stored_completion(value) if allow_stored_history else MilitaryObjective.validate_completion(value)
	var fields := RESULT_FIELDS.duplicate()
	if str(result.get("chapter_id", "")) == Catalog.SECOND_CHAPTER_ID:
		fields.append_array(["acquisition_proofs", "paid_action_evidence"])
	if result.size() != fields.size():
		return {"valid": false, "reason_code": "chapter_completion_fields_invalid"}
	for key in fields:
		if not result.has(key):
			return {"valid": false, "reason_code": "chapter_completion_fields_invalid"}
	if not result.get("committed_action_count") is int \
		or not result.get("committed_action_ids") is Array \
		or not result.get("source_receipt_ids") is Array \
		or not result.get("match_victory_rules_changed") is bool \
		or not result.get("world_state_written") is bool:
		return {"valid": false, "reason_code": "chapter_completion_types_invalid"}
	var contract := Catalog.start_contract(str(result.get("chapter_id", "")))
	if allow_stored_history and str(result.get("chapter_id", "")) == Catalog.SECOND_CHAPTER_ID and typeof(result.get("chapter_revision")) == TYPE_INT and int(result["chapter_revision"]) in [1, 2]:
		contract = LegacySecondRevision1.start_contract_for_storage(int(result["chapter_revision"]))
	if contract.is_empty() \
		or str(result.get("schema", "")) != RESULT_SCHEMA \
		or str(result.get("catalog_id", "")) != Catalog.CATALOG_ID \
		or str(result.get("status", "")) != "completed" \
		or int(result.get("chapter_revision", -1)) != int(contract.get("chapter_revision", 0)) \
		or str(result.get("chapter_fingerprint", "")) != str(contract.get("chapter_fingerprint", "")) \
		or str(result.get("objective_id", "")) != str((contract.get("objective_spec", {}) as Dictionary).get("objective_id", "")) \
		or str(result.get("completion_boundary", "")) != "full_public_batch_resolved" \
		or str(result.get("completion_scope", "")) != "chapter_only" \
		or bool(result.get("match_victory_rules_changed", true)) \
		or bool(result.get("world_state_written", true)):
		return {"valid": false, "reason_code": "chapter_completion_contract_invalid"}
	var count := int(result.get("committed_action_count", 0))
	var actions := result.get("committed_action_ids", []) as Array
	var receipts := result.get("source_receipt_ids", []) as Array
	if count < int((contract.get("objective_spec", {}) as Dictionary).get("minimum_committed_actions", 1)) \
		or actions.size() != count or receipts.size() != count \
		or str(result.get("match_id", "")).is_empty() \
		or str(result.get("local_player_id", "")).is_empty() \
		or not str(result.get("completed_batch_id", "")).begins_with("batch.%s." % str(result.get("match_id", ""))) \
		or str(result.get("batch_state_fingerprint", "")).length() != 64:
		return {"valid": false, "reason_code": "chapter_completion_evidence_invalid"}
	for ids in [actions, receipts]:
		var seen: Dictionary = {}
		for id_variant in ids:
			if not id_variant is String or str(id_variant).is_empty() or seen.has(str(id_variant)):
				return {"valid": false, "reason_code": "chapter_completion_identity_invalid"}
			seen[str(id_variant)] = true
	if str(result.get("chapter_id", "")) == Catalog.SECOND_CHAPTER_ID and not _paid_completion_evidence_valid(result):
		return {"valid": false, "reason_code": "chapter_paid_acquisition_evidence_invalid"}
	var unsealed := result.duplicate(true)
	unsealed.erase("result_fingerprint")
	if str(result.get("result_fingerprint", "")) != Identity.canonical_sha256(unsealed):
		return {"valid": false, "reason_code": "chapter_completion_fingerprint_invalid"}
	return {"valid": true, "reason_code": "chapter_completion_valid"}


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


func _is_paid_objective() -> bool:
	return str((_contract.get("objective_spec", {}) as Dictionary).get("objective_id", "")) == "normal_paid_facility_committed"


func _is_paid_goal_action(action: Dictionary, receipt: Dictionary) -> bool:
	var card_id := str(action.get("source_card_instance_id", ""))
	if not _acquired_by_card_id.has(card_id) \
		or str(action.get("origin_class", "")) != "standard" \
		or int(action.get("source_card_rank", -1)) != 1 \
		or str(action.get("facility_action_mode", "")) != "BUILD_NEW" \
		or not bool(receipt.get("asset_reservation_consumed", false)) \
		or bool(receipt.get("asset_reservation_released", true)):
		return false
	var proof := _acquired_by_card_id.get(card_id, {}) as Dictionary
	var definition := CardRegistry.definition(str(proof.get("card_definition_id", "")))
	return str(action.get("facility_type", "")) == str(definition.get("card_type", "")) \
		and str(action.get("industry_id", "")) == str(definition.get("primary_color", "")) \
		and _paid_cost_matches(action.get("reserved_assets"), definition)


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
		and int(card.get("level", -1)) == 1 \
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


static func _paid_definition_allowed(definition: Dictionary) -> bool:
	return str(definition.get("origin_class", "")) == "standard" \
		and str(definition.get("card_type", "")) in ["factory", "market", "warehouse"] \
		and int(definition.get("level", -1)) == 1 \
		and int(definition.get("primary_asset_cost", -1)) == 1 \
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
		var expected := 1 if color == str(definition.get("primary_color", "")) else 0
		if not assets.get(color) is int or int(assets.get(color, -1)) != expected:
			return false
	return true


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


static func _paid_completion_evidence_valid(result: Dictionary) -> bool:
	if not result.get("acquisition_proofs") is Array or not result.get("paid_action_evidence") is Array:
		return false
	var proofs := result.get("acquisition_proofs", []) as Array
	var evidence := result.get("paid_action_evidence", []) as Array
	var actions := result.get("committed_action_ids", []) as Array
	var receipts := result.get("source_receipt_ids", []) as Array
	if proofs.size() != actions.size() or evidence.size() != actions.size():
		return false
	for index in range(actions.size()):
		if not _proof_valid(proofs[index], str(result.get("match_id", "")), str(result.get("local_player_id", ""))) or not evidence[index] is Dictionary:
			return false
		var proof := proofs[index] as Dictionary
		var paid := evidence[index] as Dictionary
		if not _batch_precedes(str(proof.get("acquired_batch_id", "")), str(result.get("completed_batch_id", ""))):
			return false
		if not _exact_fields(paid, ["action_id", "card_instance_id", "facility_receipt_id", "reserved_assets", "asset_reservation_consumed"]) \
			or str(paid.get("action_id", "")) != str(actions[index]) \
			or str(paid.get("facility_receipt_id", "")) != str(receipts[index]) \
			or str(paid.get("card_instance_id", "")) != str(proof.get("card_instance_id", "")) \
			or paid.get("asset_reservation_consumed") != true \
			or not _paid_cost_matches(paid.get("reserved_assets"), CardRegistry.definition(str(proof.get("card_definition_id", "")))):
			return false
	return true


static func _exact_fields(value: Dictionary, fields: Array) -> bool:
	if value.size() != fields.size():
		return false
	for key in fields:
		if not value.has(key):
			return false
	return true

func acquisition_snapshot() -> Dictionary:
	return {"chapter_id": str(_contract.get("chapter_id", "")), "acquired_normal_facility_count": _acquired_by_card_id.size(), "proofs": _acquired_by_card_id.values().duplicate(true), "writes_gameplay_authority": false}

func _acquisition_precedes_batch(action: Dictionary, batch_id: String) -> bool:
	var proof := _acquired_by_card_id.get(str(action.get("source_card_instance_id", "")), {}) as Dictionary
	return _batch_precedes(str(proof.get("acquired_batch_id", "")), batch_id)


static func _batch_precedes(earlier: String, later: String) -> bool:
	var earlier_index := earlier.get_slice(".", earlier.get_slice_count(".") - 1)
	var later_index := later.get_slice(".", later.get_slice_count(".") - 1)
	return earlier_index.is_valid_int() and later_index.is_valid_int() and int(earlier_index) >= 1 and int(earlier_index) < int(later_index)
