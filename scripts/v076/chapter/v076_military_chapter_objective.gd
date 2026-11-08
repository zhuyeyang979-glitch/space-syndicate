extends RefCounted
class_name V076MilitaryChapterObjective

# Current Main-owned, read-only lesson observer. No authority commands, asset
# grants, card injections, target changes or animation completion callbacks.
const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const Witness := preload("res://scripts/v076/chapter/v076_military_chapter_witness.gd")
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const CardRegistry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const DbgCore := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const TrackCore := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const TrackPort := preload("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd")
const OBJECTIVE_ID := "paid_military_region_damage_withdrawn"
const RESULT_SCHEMA := "V076ChapterObjectiveResultV1"
const RESULT_FIELDS := ["schema", "catalog_id", "chapter_id", "chapter_revision", "chapter_fingerprint", "match_id", "local_player_id", "status", "objective_id", "committed_action_count", "committed_action_ids", "source_receipt_ids", "completed_batch_id", "batch_state_fingerprint", "completion_boundary", "completion_scope", "match_victory_rules_changed", "world_state_written", "result_fingerprint", "acquisition_proofs", "military_draw_proof", "military_native_witness"]
const ACQUISITION_PROOF_FIELDS := ["schema", "card_instance_id", "card_definition_id", "source_track_instance_id", "owner_player_id", "acquired_batch_id", "source_receipt_id", "source_authority_request_id", "source_receipt_fingerprint", "composite_receipt_fingerprint", "presentation_receipt_id", "presentation_receipt_fingerprint", "proof_fingerprint"]
const DRAW_PROOF_FIELDS := ["schema", "card_instance_id", "card_definition_id", "drawn_batch_id", "presentation_receipt", "native_dbg_receipt", "proof_fingerprint"]
const MAX_TRACKED_CARDS := 32
const MAX_SEEN_NATIVE_SUBMISSIONS := 8

var _contract: Dictionary = {}
var _match_id := ""
var _local_player_id := ""
var _acquired_by_card_id: Dictionary = {}
var _drawn_by_card_id: Dictionary = {}
var _seen_native_submissions: Dictionary = {}
var _completion: Dictionary = {}
var _last_counted_batch_id := ""
var _last_reason := ""


func initialize(contract: Dictionary, match_id: String, local_player_id: String) -> Dictionary:
	if not _contract.is_empty():
		return {"accepted": false, "reason_code": "chapter_objective_already_initialized"}
	if not bool(Catalog.validate_start_contract(contract).get("valid", false)) \
		or str(contract.get("chapter_id", "")) != Witness.FOURTH_CHAPTER_ID \
		or str((contract.get("objective_spec", {}) as Dictionary).get("objective_id", "")) != OBJECTIVE_ID \
		or str((contract.get("objective_spec", {}) as Dictionary).get("completion_boundary", "")) != "private_direct_action_withdrawn" \
		or str(contract.get("match_victory_policy", "")) != "chapter_goal_only" \
		or match_id.is_empty() or local_player_id.is_empty():
		return {"accepted": false, "reason_code": "chapter_military_contract_invalid"}
	_contract = contract.duplicate(true)
	_match_id = match_id
	_local_player_id = local_player_id
	return {"accepted": true, "reason_code": "chapter_military_objective_initialized"}


func observe_card_draw(presentation: Dictionary, native_dbg_receipt: Dictionary) -> Dictionary:
	if _contract.is_empty():
		return {"accepted": false, "reason_code": "chapter_objective_not_initialized"}
	if not _draw_inputs_valid(presentation, native_dbg_receipt, _match_id, _local_player_id):
		return {"accepted": false, "reason_code": "chapter_military_draw_invalid"}
	var new_count := 0
	for row_variant in presentation.get("drawn_card_projections", []) as Array:
		var row := row_variant as Dictionary
		var card_id := str(row.get("instance_id", ""))
		if not _acquired_by_card_id.has(card_id):
			continue
		var acquisition := _acquired_by_card_id[card_id] as Dictionary
		var definition_id := str(row.get("definition_id", row.get("card_definition_id", "")))
		if definition_id != str(acquisition.get("card_definition_id", "")) \
			or not _batch_precedes(str(acquisition.get("acquired_batch_id", "")), str(presentation.get("batch_id", ""))):
			continue
		var proof := {"schema": "V076ChapterMilitaryDrawProofV1", "card_instance_id": card_id, "card_definition_id": definition_id, "drawn_batch_id": str(presentation.get("batch_id", "")), "presentation_receipt": presentation.duplicate(true), "native_dbg_receipt": native_dbg_receipt.duplicate(true)}
		proof["proof_fingerprint"] = Identity.canonical_sha256(proof)
		if _drawn_by_card_id.has(card_id):
			# First real draw is enough; a later reshuffle does not replace history.
			continue
		_drawn_by_card_id[card_id] = proof
		new_count += 1
	return {"accepted": true, "reason_code": "chapter_military_draw_observed", "new_drawn_cards": new_count}


func observe_completed_private_action(witness: Dictionary) -> Dictionary:
	if _contract.is_empty():
		return {"accepted": false, "reason_code": "chapter_objective_not_initialized", "newly_completed": false}
	var validation := Witness.validation_report(witness)
	if not bool(validation.get("valid", false)) or str(witness.get("match_id", "")) != _match_id \
		or str(witness.get("local_player_id", "")) != _local_player_id:
		_last_reason = str(validation.get("reason_code", "chapter_military_context_invalid"))
		return {"accepted": false, "reason_code": _last_reason, "newly_completed": false}
	var submission_id := str(witness.get("submission_id", ""))
	var fingerprint := str(witness.get("witness_fingerprint", ""))
	if _seen_native_submissions.has(submission_id):
		if str(_seen_native_submissions[submission_id]) != fingerprint:
			return {"accepted": false, "reason_code": "chapter_military_submission_collision", "newly_completed": false}
		return {"accepted": true, "reason_code": "chapter_military_submission_replay", "newly_completed": false, "completion": _completion.duplicate(true)}
	if not _completion.is_empty():
		return {"accepted": true, "reason_code": "chapter_military_goal_already_completed", "newly_completed": false, "completion": _completion.duplicate(true)}
	var card_id := str(witness.get("card_instance_id", ""))
	if not _acquired_by_card_id.has(card_id) or not _drawn_by_card_id.has(card_id):
		_last_reason = "chapter_military_purchase_and_draw_required"
		return {"accepted": false, "reason_code": _last_reason, "newly_completed": false}
	var acquisition := _acquired_by_card_id[card_id] as Dictionary
	var draw := _drawn_by_card_id[card_id] as Dictionary
	var completion := _build_completion(witness, acquisition, draw)
	var report := validate_completion(completion)
	if not bool(report.get("valid", false)):
		_last_reason = str(report.get("reason_code", "chapter_military_completion_invalid"))
		return {"accepted": false, "reason_code": _last_reason, "newly_completed": false}
	if _seen_native_submissions.size() >= MAX_SEEN_NATIVE_SUBMISSIONS:
		return {"accepted": false, "reason_code": "chapter_military_observation_capacity", "newly_completed": false}
	_seen_native_submissions[submission_id] = fingerprint
	_completion = completion
	_last_counted_batch_id = str(witness.get("observed_batch_id", ""))
	_last_reason = "chapter_military_goal_completed"
	return {"accepted": true, "reason_code": _last_reason, "newly_completed": true, "completion": _completion.duplicate(true)}


func _build_completion(witness: Dictionary, acquisition: Dictionary, draw: Dictionary) -> Dictionary:
	var result := {
		"schema": RESULT_SCHEMA, "catalog_id": Catalog.CATALOG_ID, "chapter_id": Witness.FOURTH_CHAPTER_ID,
		"chapter_revision": int(_contract.get("chapter_revision", 0)), "chapter_fingerprint": str(_contract.get("chapter_fingerprint", "")),
		"match_id": _match_id, "local_player_id": _local_player_id, "status": "completed", "objective_id": OBJECTIVE_ID,
		"committed_action_count": 1, "committed_action_ids": [str(witness.get("submission_id", ""))],
		"source_receipt_ids": [str((witness.get("mission_receipt", {}) as Dictionary).get("combat_receipt_id", ""))],
		"completed_batch_id": str(witness.get("observed_batch_id", "")),
		# Common progress field identifies the private completion witness here;
		# completion_boundary explicitly does not attest public batch resolution.
		"batch_state_fingerprint": str(witness.get("witness_fingerprint", "")),
		"completion_boundary": "private_direct_action_withdrawn", "completion_scope": "chapter_only",
		"match_victory_rules_changed": true, "world_state_written": false,
		"acquisition_proofs": [acquisition.duplicate(true)], "military_draw_proof": draw.duplicate(true), "military_native_witness": witness.duplicate(true),
	}
	result["result_fingerprint"] = Identity.canonical_sha256(result)
	return result


func snapshot() -> Dictionary:
	return {"chapter_id": str(_contract.get("chapter_id", "")), "match_id": _match_id, "committed_action_count": 0 if _completion.is_empty() else 1, "minimum_committed_actions": 1, "acquired_military_count": _acquired_by_card_id.size(), "drawn_military_count": _drawn_by_card_id.size(), "last_counted_batch_id": _last_counted_batch_id, "completed": not _completion.is_empty(), "completion": _completion.duplicate(true), "last_reason_code": _last_reason, "writes_gameplay_authority": false}


func acquisition_snapshot() -> Dictionary:
	return {"chapter_id": str(_contract.get("chapter_id", "")), "acquired_military_count": _acquired_by_card_id.size(), "drawn_military_count": _drawn_by_card_id.size(), "writes_gameplay_authority": false}


static func validate_completion(value: Variant) -> Dictionary:
	return _validate_completion(value, false)


static func validate_stored_completion(value: Variant) -> Dictionary:
	# Only ObjectiveAdapter's stored-progress validation calls this entry.
	return _validate_completion(value, true)


static func _validate_completion(value: Variant, allow_stored_history: bool) -> Dictionary:
	if not value is Dictionary or not DbgCore.is_pure_data(value):
		return {"valid": false, "reason_code": "chapter_military_completion_not_closed_data"}
	var result := value as Dictionary
	if not _exact_fields(result, RESULT_FIELDS):
		return {"valid": false, "reason_code": "chapter_military_completion_fields_invalid"}
	var contract := Catalog.start_contract(Witness.FOURTH_CHAPTER_ID)
	if contract.is_empty() or result.get("schema") != RESULT_SCHEMA or result.get("catalog_id") != Catalog.CATALOG_ID \
		or result.get("chapter_id") != Witness.FOURTH_CHAPTER_ID or result.get("status") != "completed" \
		or result.get("objective_id") != OBJECTIVE_ID or result.get("chapter_revision") != contract.get("chapter_revision") \
		or result.get("chapter_fingerprint") != contract.get("chapter_fingerprint") or contract.get("match_victory_policy") != "chapter_goal_only" \
		or result.get("completion_boundary") != "private_direct_action_withdrawn" or result.get("completion_scope") != "chapter_only" \
		or result.get("match_victory_rules_changed") != true or result.get("world_state_written") != false \
		or result.get("committed_action_count") != 1:
		return {"valid": false, "reason_code": "chapter_military_completion_contract_invalid"}
	for field in ["committed_action_ids", "source_receipt_ids", "acquisition_proofs"]:
		if not result.get(field) is Array or (result.get(field) as Array).size() != 1:
			return {"valid": false, "reason_code": "chapter_military_completion_count_invalid"}
	if not result.get("military_native_witness") is Dictionary or not result.get("military_draw_proof") is Dictionary:
		return {"valid": false, "reason_code": "chapter_military_completion_evidence_invalid"}
	var witness := result.get("military_native_witness") as Dictionary
	var acquisition: Variant = (result.get("acquisition_proofs") as Array)[0]
	var draw := result.get("military_draw_proof") as Dictionary
	var match_id := str(result.get("match_id", ""))
	var owner_id := str(result.get("local_player_id", ""))
	var witness_validation := Witness.validation_report_for_stored_progress(witness) if allow_stored_history else Witness.validation_report(witness)
	if not bool(witness_validation.get("valid", false)) \
		or witness.get("match_id") != match_id or witness.get("local_player_id") != owner_id \
		or not _proof_valid(acquisition, match_id, owner_id) or not _draw_proof_valid(draw, match_id, owner_id):
		return {"valid": false, "reason_code": "chapter_military_completion_native_evidence_invalid"}
	var proof := acquisition as Dictionary
	if proof.get("card_instance_id") != witness.get("card_instance_id") or proof.get("card_definition_id") != witness.get("card_definition_id") \
		or draw.get("card_instance_id") != witness.get("card_instance_id") or draw.get("card_definition_id") != witness.get("card_definition_id") \
		or not _batch_precedes(str(proof.get("acquired_batch_id", "")), str(draw.get("drawn_batch_id", ""))) \
		or not _batch_precedes(str(draw.get("drawn_batch_id", "")), str(witness.get("observed_batch_id", ""))) \
		or (result.get("committed_action_ids") as Array)[0] != witness.get("submission_id") \
		or (result.get("source_receipt_ids") as Array)[0] != (witness.get("mission_receipt") as Dictionary).get("combat_receipt_id") \
		or result.get("completed_batch_id") != witness.get("observed_batch_id") \
		or result.get("batch_state_fingerprint") != witness.get("witness_fingerprint"):
		return {"valid": false, "reason_code": "chapter_military_completion_chain_invalid"}
	var unsealed := result.duplicate(true)
	unsealed.erase("result_fingerprint")
	if not Identity.valid_sha256(str(result.get("result_fingerprint", ""))) or result.get("result_fingerprint") != Identity.canonical_sha256(unsealed):
		return {"valid": false, "reason_code": "chapter_military_completion_fingerprint_invalid"}
	return {"valid": true, "reason_code": "chapter_military_completion_valid"}


static func _draw_proof_valid(value: Variant, match_id: String, owner_id: String) -> bool:
	if not value is Dictionary:
		return false
	var proof := value as Dictionary
	if not _exact_fields(proof, DRAW_PROOF_FIELDS) or proof.get("schema") != "V076ChapterMilitaryDrawProofV1" \
		or not proof.get("presentation_receipt") is Dictionary or not proof.get("native_dbg_receipt") is Dictionary \
		or str(proof.get("card_instance_id", "")).is_empty() or not str(proof.get("drawn_batch_id", "")).begins_with("batch.%s." % match_id) \
		or not _paid_definition_allowed(CardRegistry.definition(str(proof.get("card_definition_id", "")))):
		return false
	var presentation := proof.get("presentation_receipt") as Dictionary
	if not _draw_inputs_valid(presentation, proof.get("native_dbg_receipt") as Dictionary, match_id, owner_id) or proof.get("drawn_batch_id") != presentation.get("batch_id"):
		return false
	var found := 0
	for row_variant in presentation.get("drawn_card_projections", []) as Array:
		var row := row_variant as Dictionary
		if row.get("instance_id") == proof.get("card_instance_id") \
			and str(row.get("definition_id", row.get("card_definition_id", ""))) == str(proof.get("card_definition_id", "")):
			found += 1
	var unsealed := proof.duplicate(true)
	unsealed.erase("proof_fingerprint")
	return found == 1 and proof.get("proof_fingerprint") == Identity.canonical_sha256(unsealed)


static func _draw_inputs_valid(presentation: Dictionary, native: Dictionary, match_id: String, owner_id: String) -> bool:
	if not DbgCore.is_pure_data(presentation) or not DbgCore.validate_receipt(native).is_empty() \
		or native.get("success") != true or native.get("action_kind") != DbgCore.ACTION_COMPLETE_BATCH \
		or native.get("destination_zone") != "hand" or int(native.get("refill_count", 0)) <= 0 \
		or presentation.get("schema") != "V076OwnerPrivateCardLifecyclePresentationReceiptV1" \
		or presentation.get("accepted") != true or presentation.get("event_kind") != "CARD_DRAW" \
		or presentation.get("receipt_scope") != "owner_private" or presentation.get("privacy_class") != "CURRENT_PLAYER" \
		or presentation.get("current_player_authorized") != true or presentation.get("owner_player_id") != owner_id \
		or presentation.get("source_zone") != "draw_pile" or presentation.get("target_zone") != "hand" \
		or not str(presentation.get("batch_id", "")).begins_with("batch.%s." % match_id) \
		or presentation.get("source_authority_receipt_id") != native.get("request_id") \
		or presentation.get("source_receipt_fingerprint") != native.get("receipt_fingerprint") \
		or presentation.get("source_authority_receipt_fingerprint") != native.get("receipt_fingerprint") \
		or presentation.get("refill_count") != native.get("refill_count") \
		or not presentation.get("drawn_card_projections") is Array:
		return false
	var rows := presentation.get("drawn_card_projections") as Array
	if rows.size() != int(presentation.get("projection_card_count", -1)) or rows.size() > 5 or rows.size() <= 0:
		return false
	for row in rows:
		if not row is Dictionary:
			return false
	var unsealed := presentation.duplicate(true)
	unsealed.erase("receipt_fingerprint")
	return presentation.get("receipt_fingerprint") == Identity.canonical_sha256(unsealed)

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
	if _acquired_by_card_id.size() >= MAX_TRACKED_CARDS:
		return {"accepted": false, "reason_code": "chapter_military_acquisition_capacity"}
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
	return Witness.paid_definition_allowed(definition)