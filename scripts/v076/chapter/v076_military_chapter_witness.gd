extends RefCounted
class_name V076MilitaryChapterWitness

# Derived, bounded chapter proof assembled only after native settlement. This
# is not a new gameplay receipt and never changes or re-signs native receipts.
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const StateCodec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const MissionCore := preload("res://scripts/v075/military/v075_military_mission_core.gd")
const DamageBridge := preload("res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd")
const AssetCore := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const DbgCore := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const CardRegistry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const MilitaryWithdrawalIdentity := preload("res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd")
const FOURTH_CHAPTER_ID := "chapter.04.first_military_assault"
const SCHEMA := "V076DerivedLocalMilitaryChapterWitnessV1"
const FIELDS := ["schema", "chapter_id", "match_id", "local_player_id", "observed_batch_id", "native_input_owner_instance_id", "native_kernel_instance_id", "submission_id", "actor_id", "card_instance_id", "card_definition_id", "action_kind", "phase", "native_submission_fingerprint", "root_authority_sequence", "intake_tick", "arrival_tick", "execution_tick", "withdrawal_ready_tick", "execution_count", "withdrawal_intent_count", "transition_order", "last_transition_fingerprint", "native_settlement_fingerprint", "mission_lock", "mission_receipt", "damage_settlement", "asset_consumption", "dbg_withdrawal_receipt", "unit_withdrawal_applied", "witness_fingerprint"]
const RESERVATION_FIELDS := ["schema_version", "contract_id", "receipt_id", "reservation_id", "request_id", "owner_player_id", "source_instance_id", "accepted", "reason_code", "committed_asset_revision", "reserved_asset_cost_by_color", "reservation_request_fingerprint", "receipt_fingerprint"]
const CONSUMPTION_FIELDS := ["accepted", "authorized", "committed", "transaction_id", "revision", "reservation_receipt", "outcome", "settlement_receipt"]
const DAMAGE_FIELDS := ["accepted", "reason", "input_fingerprint", "facility_intent_count", "facility_receipts", "monster_intent_count", "monster_receipts", "direct_reducer_mutation_count", "settlement_fingerprint"]
const COLORS := ["life", "energy", "industry", "technology", "commerce", "shipping"]


static func build_completed(context: Dictionary, entry: Dictionary, asset_consumption: Dictionary, damage_settlement: Dictionary, withdrawal_receipt: Dictionary, native_settlement_fingerprint: String, input_owner_id: int, kernel_id: int, build_diagnostic: Dictionary = {}) -> Dictionary:
	# Caller is the current native InputOwner's successful completion tail.
	# Omit root payload, other actors, inventories, cash, route and Kernel state.
	var root_payload := entry.get("root_payload", {}) as Dictionary
	var action_payload := root_payload.get("action_payload", {}) as Dictionary
	var lock := action_payload.get("mission_lock", {}) as Dictionary
	var witness := {
		"schema": SCHEMA, "chapter_id": str(context.get("chapter_id", "")),
		"match_id": str(context.get("match_id", "")), "local_player_id": str(context.get("local_player_id", "")),
		"observed_batch_id": str(context.get("batch_id", "")),
		"native_input_owner_instance_id": input_owner_id, "native_kernel_instance_id": kernel_id,
		"submission_id": str(entry.get("submission_id", "")), "actor_id": str(entry.get("actor_id", "")),
		"card_instance_id": str(lock.get("card_instance_id", "")),
		# The native lock retains the canonical V06 unit identity; the actual
		# paid V075 gameplay card is independently sealed in the root payload.
		"card_definition_id": str(action_payload.get("catalog_card_id", "")),
		"action_kind": str(entry.get("action_kind", "")), "phase": str(entry.get("phase", "")),
		"native_submission_fingerprint": str(entry.get("request_fingerprint", "")),
		"root_authority_sequence": int(entry.get("root_authority_sequence", 0)),
		"intake_tick": int(entry.get("intake_tick", -1)), "arrival_tick": int(entry.get("arrival_tick", -1)),
		"execution_tick": int(entry.get("execution_tick", -1)), "withdrawal_ready_tick": int(entry.get("withdrawal_ready_tick", -1)),
		"execution_count": int(entry.get("execution_count", 0)), "withdrawal_intent_count": int(entry.get("withdrawal_intent_count", 0)),
		"transition_order": (entry.get("transition_order", []) as Array).duplicate(true),
		"last_transition_fingerprint": str(entry.get("last_transition_fingerprint", "")),
		"native_settlement_fingerprint": native_settlement_fingerprint,
		"mission_lock": lock.duplicate(true), "mission_receipt": (entry.get("mission_receipt", {}) as Dictionary).duplicate(true),
		"damage_settlement": damage_settlement.duplicate(true), "asset_consumption": asset_consumption.duplicate(true),
		"dbg_withdrawal_receipt": withdrawal_receipt.duplicate(true), "unit_withdrawal_applied": true,
	}
	witness["witness_fingerprint"] = Identity.canonical_sha256(witness)
	var valid := validation_report(witness)
	build_diagnostic.clear()
	build_diagnostic.merge(valid.duplicate(true))
	return witness if bool(valid.get("valid", false)) else {}


static func validation_report(value: Variant) -> Dictionary:
	# Current native completion always requires the exact mission-bound ID.
	return _validation_report(value, false)


static func validation_report_for_stored_progress(value: Variant) -> Dictionary:
	# Historical local profile evidence only. Never an input or live reward
	# path; retain the original signed receipt instead of rewriting history.
	return _validation_report(value, true)


static func _validation_report(value: Variant, allow_stored_history: bool) -> Dictionary:
	if not value is Dictionary or not DbgCore.is_pure_data(value):
		return _invalid("military_chapter_witness_not_closed_data")
	var witness := value as Dictionary
	if not _exact_fields(witness, FIELDS):
		return _invalid("military_chapter_witness_fields_invalid")
	var match_id := str(witness.get("match_id", ""))
	var owner_id := str(witness.get("local_player_id", ""))
	var submission_id := str(witness.get("submission_id", ""))
	var card_id := str(witness.get("card_instance_id", ""))
	if witness.get("schema") != SCHEMA or witness.get("chapter_id") != FOURTH_CHAPTER_ID \
		or match_id.is_empty() or owner_id.is_empty() or submission_id.is_empty() or card_id.is_empty() \
		or witness.get("actor_id") != owner_id \
		or not str(witness.get("observed_batch_id", "")).begins_with("batch.%s." % match_id) \
		or witness.get("action_kind") != "MILITARY" or witness.get("phase") != "WITHDRAWAL_READY" \
		or witness.get("unit_withdrawal_applied") != true:
		return _invalid("military_chapter_witness_context_invalid")
	for field in ["native_input_owner_instance_id", "native_kernel_instance_id", "root_authority_sequence"]:
		if not witness.get(field) is int or int(witness.get(field, 0)) <= 0:
			return _invalid("military_chapter_witness_native_identity_invalid")
	if witness.get("execution_count") != 1 or witness.get("withdrawal_intent_count") != 1 \
		or witness.get("transition_order") != ["INTAKE_ACCEPTED", "ARRIVED", "EXECUTED_ONCE", "WITHDRAWAL_READY"]:
		return _invalid("military_chapter_witness_sequence_invalid")
	var previous_tick := -1
	for field in ["intake_tick", "arrival_tick", "execution_tick", "withdrawal_ready_tick"]:
		if not witness.get(field) is int or int(witness.get(field, -1)) < 0 or int(witness.get(field, -1)) < previous_tick:
			return _invalid("military_chapter_witness_ticks_invalid")
		previous_tick = int(witness.get(field))
	for field in ["native_submission_fingerprint", "last_transition_fingerprint", "native_settlement_fingerprint", "witness_fingerprint"]:
		if not Identity.valid_sha256(str(witness.get(field, ""))):
			return _invalid("military_chapter_witness_fingerprint_invalid")
	var definition := CardRegistry.definition(str(witness.get("card_definition_id", "")))
	if not paid_definition_allowed(definition):
		return _invalid("military_chapter_witness_rank_or_card_invalid")
	for field in ["mission_lock", "mission_receipt", "damage_settlement", "asset_consumption", "dbg_withdrawal_receipt"]:
		if not witness.get(field) is Dictionary:
			return _invalid("military_chapter_witness_native_payload_invalid")
	var lock := witness.get("mission_lock") as Dictionary
	var native_source_card_id := "unit.military.%s.rank_%d" % [
		str(definition.get("card_type", "")).trim_prefix("military."),
		int(definition.get("level", 0)),
	]
	if str(lock.get("card_definition_id", "")) != native_source_card_id:
		return _invalid("military_chapter_witness_catalog_native_identity_mismatch")
	var mission := witness.get("mission_receipt") as Dictionary
	if not bool(MissionCore.mission_lock_validation_report(lock).get("valid", false)) \
		or not bool(MissionCore.receipt_validation_report(mission).get("valid", false)) \
		or not bool(MissionCore.lifecycle_intents_validation_report(mission).get("valid", false)) \
		or str(lock.get("owner_player_id", "")) != owner_id or str(mission.get("owner_player_id", "")) != owner_id \
		or str(lock.get("card_instance_id", "")) != card_id or str(mission.get("card_instance_id", "")) != card_id \
		or str(lock.get("card_definition_id", "")) != native_source_card_id \
		or lock.get("card_rank") != 1 or lock.get("task_kind") != "assault_region" or mission.get("task_kind") != "assault_region" \
		or mission.get("outcome") != "resolved" or mission.get("mission_state_after") != "withdrawn" \
		or int(mission.get("allocated_damage_total", 0)) <= 0 \
		or mission.get("lock_fingerprint") != lock.get("lock_fingerprint") \
		or mission.get("mission_id") != lock.get("mission_id") \
		or mission.get("target_region_id") != lock.get("target_region_id") \
		or mission.get("expected_region_revision") != lock.get("target_region_revision"):
		return _invalid("military_chapter_witness_mission_binding_invalid")
	var target_by_id := {}
	for target_variant in lock.get("locked_facility_targets", []) as Array:
		var target := target_variant as Dictionary
		var target_id := str(target.get("target_facility_id", ""))
		if target_id.is_empty() or target_by_id.has(target_id) or str(target.get("expected_owner_player_id", "")).is_empty() \
			or str(target.get("expected_owner_player_id", "")) == owner_id:
			return _invalid("military_chapter_witness_enemy_target_invalid")
		target_by_id[target_id] = target
	if target_by_id.size() != (mission.get("locked_enemy_facility_ids", []) as Array).size():
		return _invalid("military_chapter_witness_target_count_invalid")
	for target_id in mission.get("locked_enemy_facility_ids", []) as Array:
		if not target_by_id.has(target_id) or int((mission.get("facility_generations", {}) as Dictionary).get(target_id, 0)) \
			!= int((target_by_id[target_id] as Dictionary).get("expected_generation", -1)):
			return _invalid("military_chapter_witness_target_generation_invalid")
	if not _asset_consumption_valid(witness, definition):
		return _invalid("military_chapter_witness_asset_not_consumed")
	var withdrawal := witness.get("dbg_withdrawal_receipt") as Dictionary
	var expected_withdrawal_id := MilitaryWithdrawalIdentity.request_id(submission_id, owner_id, card_id)
	if allow_stored_history and withdrawal.get("request_id") == "intent.v076.military.withdraw.%s" % card_id:
		expected_withdrawal_id = "intent.v076.military.withdraw.%s" % card_id
	if not DbgCore.validate_receipt(withdrawal).is_empty() or withdrawal.get("success") != true \
		or withdrawal.get("action_kind") != DbgCore.ACTION_PLAY_CARD or withdrawal.get("destination_zone") != "discard" \
		or withdrawal.get("changed_instance_ids") != [card_id] \
		or withdrawal.get("request_id") != expected_withdrawal_id:
		return _invalid("military_chapter_witness_dbg_withdrawal_invalid")
	var damage := witness.get("damage_settlement") as Dictionary
	if not _exact_fields(damage, DAMAGE_FIELDS) or damage.get("accepted") != true \
		or not damage.get("facility_receipts") is Array or not damage.get("monster_receipts") is Array \
		or damage.get("monster_intent_count") != 0 or not (damage.get("monster_receipts") as Array).is_empty() \
		or damage.get("direct_reducer_mutation_count") != 0 \
		or not _native_sealed_valid(damage, "settlement_fingerprint"):
		return _invalid("military_chapter_witness_damage_settlement_invalid")
	var intents := mission.get("facility_damage_intents", []) as Array
	var sinks := damage.get("facility_receipts", []) as Array
	if sinks.is_empty() or sinks.size() != intents.size() or damage.get("facility_intent_count") != intents.size():
		return _invalid("military_chapter_witness_damage_count_invalid")
	var input_fingerprint := StateCodec.fingerprint({"submission_id": submission_id, "mission_receipt_fingerprint": str(mission.get("receipt_fingerprint", "")), "facility_damage_intents": intents.duplicate(true), "monster_damage_intents": []})
	if damage.get("input_fingerprint") != input_fingerprint:
		return _invalid("military_chapter_witness_damage_input_invalid")
	var applied_total := 0
	var seen_intents := {}
	for index in range(sinks.size()):
		if not sinks[index] is Dictionary or not intents[index] is Dictionary:
			return _invalid("military_chapter_witness_damage_sink_invalid")
		var sink := sinks[index] as Dictionary
		var intent := intents[index] as Dictionary
		var target_id := str(intent.get("target_facility_id", ""))
		var target := target_by_id.get(target_id, {}) as Dictionary
		if not bool(DamageBridge.receipt_validation_report(sink).get("valid", false)) \
			or seen_intents.has(str(intent.get("intent_fingerprint", ""))) or target.is_empty() \
			or sink.get("intent_fingerprint") != intent.get("intent_fingerprint") \
			or sink.get("combat_receipt_id") != mission.get("combat_receipt_id") \
			or sink.get("damage_kind") != "military_region_assault" \
			or sink.get("target_facility_id") != target_id \
			or sink.get("expected_generation") != target.get("expected_generation") \
			or sink.get("warehouse_private_stock_disclosure_count") != 0:
			return _invalid("military_chapter_witness_damage_target_invalid")
		seen_intents[str(intent.get("intent_fingerprint", ""))] = true
		if sink.get("accepted") == true and int(sink.get("applied_damage", 0)) > 0:
			if sink.get("effect_application_count") != 1 \
				or int(sink.get("damage_points_after", 0)) <= int(sink.get("damage_points_before", 0)) \
				or int(sink.get("damage_points_after", 0)) != mini(int(sink.get("damage_points_before", 0)) + int(sink.get("applied_damage", 0)), int(sink.get("facility_max_hp", 0))):
				return _invalid("military_chapter_witness_damage_application_invalid")
			applied_total += int(sink.get("applied_damage", 0))
	if applied_total <= 0:
		return _invalid("military_chapter_witness_no_applied_facility_damage")
	var expected_settlement := StateCodec.fingerprint({"submission_id": submission_id, "receipt_fingerprint": str(mission.get("receipt_fingerprint", "")), "withdrawal_transition_fingerprint": str(witness.get("last_transition_fingerprint", "")), "damage_settlement_fingerprint": str(damage.get("settlement_fingerprint", ""))})
	if witness.get("native_settlement_fingerprint") != expected_settlement or not _derived_sealed_valid(witness, "witness_fingerprint"):
		return _invalid("military_chapter_witness_seal_invalid")
	return {"valid": true, "reason_code": "military_chapter_witness_valid", "applied_damage_total": applied_total}


static func _asset_consumption_valid(witness: Dictionary, definition: Dictionary) -> bool:
	var consumed := witness.get("asset_consumption") as Dictionary
	if not _exact_fields(consumed, CONSUMPTION_FIELDS) or consumed.get("accepted") != true or consumed.get("authorized") != true \
		or consumed.get("committed") != true or consumed.get("outcome") != "consumed" \
		or not consumed.get("reservation_receipt") is Dictionary or not consumed.get("settlement_receipt") is Dictionary:
		return false
	var reservation := consumed.get("reservation_receipt") as Dictionary
	var settlement := consumed.get("settlement_receipt") as Dictionary
	var reservation_id := "reservation.private.direct.action.%s" % str(witness.get("submission_id", ""))
	if not _exact_fields(reservation, RESERVATION_FIELDS) or not _derived_sealed_valid(reservation, "receipt_fingerprint") \
		or reservation.get("contract_id") != AssetCore.PRIVATE_DIRECT_ACTION_RESERVATION_RECEIPT_ID or reservation.get("schema_version") != 1 \
		or reservation.get("accepted") != true or reservation.get("reservation_id") != reservation_id \
		or reservation.get("owner_player_id") != witness.get("local_player_id") or reservation.get("source_instance_id") != witness.get("card_instance_id") \
		or consumed.get("transaction_id") != reservation_id \
		or (witness.get("mission_lock") as Dictionary).get("asset_reservation_id") != reservation_id \
		or not paid_cost_matches(reservation.get("reserved_asset_cost_by_color"), definition) \
		or not AssetCore._receipt_error(settlement).is_empty() or settlement.get("accepted") != true \
		or settlement.get("operation_id") != "commit_private_direct_action_assets" or settlement.get("outcome_id") != "assets_debited" \
		or settlement.get("asset_refund_applied") != false or settlement.get("actor_id") != witness.get("local_player_id") \
		or settlement.get("action_id") != reservation_id or consumed.get("revision") != settlement.get("state_revision"):
		return false
	return true


static func paid_definition_allowed(definition: Dictionary) -> bool:
	return str(definition.get("origin_class", "")) == "standard" \
		and str(definition.get("card_type", "")).begins_with("military.") \
		and str(definition.get("card_type", "")).trim_prefix("military.") in CardRegistry.MILITARY_DEFINITION_IDS \
		and definition.get("level") == 1 and definition.get("primary_asset_cost") == 2 \
		and definition.get("secondary_asset_cost") == 0 and definition.get("any_asset_cost") == 0


static func paid_cost_matches(value: Variant, definition: Dictionary) -> bool:
	if not value is Dictionary or not paid_definition_allowed(definition) or not _exact_fields(value as Dictionary, COLORS):
		return false
	for color in COLORS:
		var expected := 2 if color == str(definition.get("primary_color", "")) else 0
		if not (value as Dictionary).get(color) is int or int((value as Dictionary).get(color, -1)) != expected:
			return false
	return true


static func _native_sealed_valid(value: Dictionary, field: String) -> bool:
	var unsealed := value.duplicate(true)
	unsealed.erase(field)
	return Identity.valid_sha256(str(value.get(field, ""))) and value.get(field) == StateCodec.fingerprint(unsealed)


static func _derived_sealed_valid(value: Dictionary, field: String) -> bool:
	var unsealed := value.duplicate(true)
	unsealed.erase(field)
	return Identity.valid_sha256(str(value.get(field, ""))) and value.get(field) == Identity.canonical_sha256(unsealed)


static func _exact_fields(value: Dictionary, fields: Array) -> bool:
	if value.size() != fields.size():
		return false
	for key in fields:
		if not value.has(key):
			return false
	return true


static func _invalid(reason_code: String) -> Dictionary:
	return {"valid": false, "reason_code": reason_code}