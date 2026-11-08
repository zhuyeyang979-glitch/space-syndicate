extends RefCounted

# Pure, detached one-boundary plan. No Node, timer, RNG, fee owner or ACK.
const PublicActionBatchCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const FacilityCore := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const FacilityDamageBridge := preload("res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd")
const FacilityDamageIntent := preload("res://scripts/v075/combat/facility_combat_damage_intent_v1.gd")
const FrozenNativeContext := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")

const FACILITY_EFFECT_WITNESS_SCHEMA := "V075FacilityEffectCommitWitnessV1"
const FACILITY_EFFECT_WITNESS_FIELDS := [
	"schema",
	"input_fingerprint",
	"outcome_class",
	"receipt_fingerprint",
]
const FACILITY_EFFECT_OUTCOMES := ["committed", "fizzled"]
const FACILITY_EFFECT_PROCESSED_FIELDS := ["fingerprint", "receipt"]
static func build(input: Dictionary) -> Dictionary:
	# Every native validation below still runs; this ownership gate is not authority.
	if not FrozenNativeContext.is_frozen_data(input) or not FrozenNativeContext.has_exact_fields(input, ["public_batch_state", "intents", "processed", "witnesses", "bridge_state", "public_context"]):
		return {}
	for field: String in ["public_batch_state", "processed", "witnesses", "bridge_state", "public_context"]:
		if not (input.get(field) is Dictionary):
			return {}
	if not (input.get("intents") is Array):
		return {}
	var public_context: Dictionary = input.get("public_context") as Dictionary
	if not bool(PublicActionBatchCore.read_context_validation_report(public_context).get("valid", false)):
		return {}
	var read_context: Dictionary = public_context.get("facility_context") as Dictionary
	var counter_deltas: Dictionary = {}
	var updates: Dictionary = {}
	var result: Dictionary = _plan_impl(input.get("public_batch_state") as Dictionary, input.get("intents") as Array,
		input.get("processed") as Dictionary, input.get("witnesses") as Dictionary, input.get("bridge_state") as Dictionary,
		public_context, read_context, counter_deltas, updates)
	return {"result": result, "updates": updates, "counter_deltas": counter_deltas}


static func _plan_impl(
	public_batch_state: Dictionary,
	intents: Array,
	processed_input: Dictionary,
	witness_input: Dictionary,
	bridge_input: Dictionary,
	public_context: Dictionary,
	read_context: Dictionary,
	counter_deltas: Dictionary,
	updates: Dictionary
) -> Dictionary:
	# This boundary owns facility-effect ledgers, replay counters, and damage
	# receipts.  They can change without a player-state publication, so a prior
	# debug observer snapshot must not survive the attempt.
	var existing_integrity := _facility_effect_integrity_report(
		processed_input,
		witness_input,
		bridge_input,
		read_context
	)
	if not bool(existing_integrity.get("green", false)):
		var existing_reason := str(existing_integrity.get(
			"reason_code",
			"facility_damage_effect_integrity_invalid"
		))
		_register_facility_effect_integrity_violation(existing_reason, counter_deltas)
		return {
			"accepted": false,
			"reason_code": existing_reason,
			"effect_integrity": existing_integrity,
		}
	if intents.is_empty():
		return {
			"accepted": true,
			"reason_code": "facility_damage_intents_empty",
			"public_batch_state": public_batch_state.duplicate(false),
			"receipts": [],
			"newly_committed_receipts": [],
		}
	var facility_state := PublicActionBatchCore.facility_substate(
		public_batch_state,
		public_context
	)
	if facility_state.is_empty():
		return {
			"accepted": false,
			"reason_code": "facility_damage_substate_missing",
		}
	var processed_next := processed_input.duplicate(true)
	var witness_next := witness_input.duplicate(true)
	var bridge_state_next := bridge_input.duplicate(true)
	var safe_bridge_state := _build_facility_damage_bridge_state(
		facility_state,
		read_context
	)
	if safe_bridge_state.is_empty():
		return {
			"accepted": false,
			"reason_code": "facility_damage_bridge_safe_boundary_failed",
		}
	if bridge_state_next.is_empty():
		bridge_state_next = safe_bridge_state
	elif (
		bridge_state_next.get("facility_slots", [])
		!= safe_bridge_state.get("facility_slots", [])
	):
		# The bridge owns its internal resolved-batch identity. Rebase only when
		# the authoritative slots changed outside the bridge; rebuilding the same
		# slots would otherwise mutate internal metadata on an exact replay.
		bridge_state_next = FacilityDamageBridge.rebase_state(
			bridge_state_next,
			safe_bridge_state.get("facility_state", {}) as Dictionary,
			read_context
		)
		if bridge_state_next.is_empty():
			return {
				"accepted": false,
				"reason_code": "facility_damage_bridge_rebase_failed",
			}
	var receipts: Array = []
	var newly_committed_receipts: Array = []
	var committed_receipt_count := 0
	var fizzle_receipt_count := 0
	for intent_variant in intents:
		var intent := intent_variant as Dictionary
		counter_deltas["_facility_effect_attempt_count"] = int(counter_deltas.get("_facility_effect_attempt_count", 0)) + 1
		var intent_report: Dictionary = FacilityDamageIntent.validation_report(
			intent
		)
		if not bool(intent_report.get("valid", false)):
			return {
				"accepted": false,
				"reason_code": "facility_damage_intent_invalid",
				"detail": intent_report,
			}
		var receipt_key := "%s|%s" % [
			str(intent.get("combat_receipt_id", "")),
			str(intent.get("target_facility_id", "")),
		]
		var fingerprint := str(intent.get("intent_fingerprint", ""))
		var prior_witness := witness_next.get(receipt_key, {}) as Dictionary
		var bridge_journal := (
			bridge_state_next.get("receipt_journal", {}) as Dictionary
		)
		var bridge_has_commit := bridge_journal.has(fingerprint)
		if processed_next.has(receipt_key):
			var prior := processed_next.get(receipt_key, {}) as Dictionary
			var replay_integrity := _facility_effect_entry_report(
				receipt_key,
				prior,
				prior_witness,
				bridge_journal
			)
			if not bool(replay_integrity.get("green", false)):
				var replay_reason := str(replay_integrity.get(
					"reason_code",
					"facility_damage_effect_integrity_invalid"
				))
				_register_facility_effect_integrity_violation(replay_reason, counter_deltas)
				return {
					"accepted": false,
					"reason_code": replay_reason,
					"effect_integrity": replay_integrity,
				}
			if str(replay_integrity.get("input_fingerprint", "")) != fingerprint:
				counter_deltas["_facility_effect_identity_collision_count"] = int(counter_deltas.get("_facility_effect_identity_collision_count", 0)) + 1
				return {
					"accepted": false,
					"reason_code": "facility_damage_receipt_collision",
				}
			counter_deltas["_facility_effect_replay_count"] = int(counter_deltas.get("_facility_effect_replay_count", 0)) + 1
			receipts.append(
				(prior.get("receipt", {}) as Dictionary).duplicate(true)
			)
			continue
		if not prior_witness.is_empty():
			counter_deltas["_facility_effect_duplicate_commit_count"] = int(counter_deltas.get("_facility_effect_duplicate_commit_count", 0)) + 1
			return {
				"accepted": false,
				"reason_code": "facility_damage_native_ledger_divergence",
			}
		if bridge_has_commit:
			counter_deltas["_facility_effect_orphan_replay_count"] = int(counter_deltas.get("_facility_effect_orphan_replay_count", 0)) + 1
			return {
				"accepted": false,
				"reason_code": "facility_damage_outer_witness_missing_for_bridge_replay",
			}
		var applied := FacilityDamageBridge.apply_intent(
			bridge_state_next,
			intent,
			read_context
		)
		if not bool(applied.get("accepted", false)):
			var fizzle_reason := str(applied.get("reason_code", ""))
			var fizzle_receipt := (
				applied.get("receipt", {}) as Dictionary
			).duplicate(true)
			if (
				fizzle_reason not in [
					"facility_combat_damage_target_missing",
					"facility_combat_damage_target_not_occupied",
					"facility_combat_damage_generation_stale",
				]
				or not bool(
					FacilityDamageBridge.receipt_validation_report(
						fizzle_receipt
					).get("valid", false)
				)
			):
				return applied
			# A previously valid target can disappear earlier in the same atomic
			# combat boundary. Commit one zero-damage Fizzle Receipt and never
			# retarget; replay returns this receipt without a second effect.
			processed_next[receipt_key] = {
				"fingerprint": fingerprint,
				"receipt": fizzle_receipt.duplicate(true),
			}
			witness_next[receipt_key] = {
				"schema": FACILITY_EFFECT_WITNESS_SCHEMA,
				"input_fingerprint": fingerprint,
				"outcome_class": "fizzled",
				"receipt_fingerprint": str(fizzle_receipt.get(
					"receipt_fingerprint",
					""
				)),
			}
			receipts.append(fizzle_receipt.duplicate(true))
			newly_committed_receipts.append(fizzle_receipt.duplicate(true))
			fizzle_receipt_count += 1
			continue
		if bool(applied.get("duplicate", false)):
			counter_deltas["_facility_effect_orphan_replay_count"] = int(counter_deltas.get("_facility_effect_orphan_replay_count", 0)) + 1
			return {
				"accepted": false,
				"reason_code": "facility_damage_unclassified_bridge_replay",
			}
		bridge_state_next = (
			applied.get("state", {}) as Dictionary
		).duplicate(true)
		var bridged_slots := applied.get(
			"facility_slots",
			[]
		) as Array
		var local_batch := FrozenNativeContext.detached_read_only(public_batch_state)
		var bridged_batch := PublicActionBatchCore.replace_facility_slots_readonly_transaction(
			local_batch if not local_batch.is_empty() else public_batch_state,
			bridged_slots,
			public_context
		)
		if bridged_batch.is_empty():
			return {
				"accepted": false,
				"reason_code": "facility_damage_public_batch_slot_replace_failed",
			}
		public_batch_state = bridged_batch
		facility_state = PublicActionBatchCore.facility_substate(
			public_batch_state,
			public_context
		)
		var receipt := (
			applied.get("receipt", {}) as Dictionary
		).duplicate(true)
		processed_next[receipt_key] = {
			"fingerprint": fingerprint,
			"receipt": receipt.duplicate(true),
		}
		witness_next[receipt_key] = {
			"schema": FACILITY_EFFECT_WITNESS_SCHEMA,
			"input_fingerprint": fingerprint,
			"outcome_class": "committed",
			"receipt_fingerprint": str(receipt.get(
				"receipt_fingerprint",
				""
			)),
		}
		receipts.append(receipt.duplicate(true))
		newly_committed_receipts.append(receipt.duplicate(true))
		committed_receipt_count += 1
	var replaced := public_batch_state
	if replaced.is_empty():
		return {
			"accepted": false,
			"reason_code": "facility_damage_public_batch_replace_failed",
		}
	var next_integrity := _facility_effect_integrity_report(
		processed_next,
		witness_next,
		bridge_state_next,
		read_context
	)
	if not bool(next_integrity.get("green", false)):
		var next_reason := str(next_integrity.get(
			"reason_code",
			"facility_damage_effect_postcondition_invalid"
		))
		_register_facility_effect_integrity_violation(next_reason, counter_deltas)
		return {
			"accepted": false,
			"reason_code": next_reason,
			"effect_integrity": next_integrity,
		}
	updates["processed"] = processed_next
	updates["witnesses"] = witness_next
	updates["bridge_state"] = bridge_state_next
	counter_deltas["_combat_facility_damage_receipt_count"] = int(counter_deltas.get("_combat_facility_damage_receipt_count", 0)) + committed_receipt_count
	counter_deltas["_combat_facility_damage_fizzle_count"] = int(counter_deltas.get("_combat_facility_damage_fizzle_count", 0)) + fizzle_receipt_count
	return {
		"accepted": true,
		"reason_code": "facility_damage_intents_committed",
		"public_batch_state": replaced,
		"receipts": receipts,
		"newly_committed_receipts": newly_committed_receipts,
	}


static func _facility_effect_integrity_report(
	processed: Dictionary,
	witnesses: Dictionary,
	bridge_state: Dictionary,
	read_context: Variant = null
) -> Dictionary:
	var invalid_bridge_state_count := 0
	var invalid_processed_entry_count := 0
	var invalid_witness_count := 0
	var ledger_divergence_count := 0
	var committed_witness_count := 0
	var fizzled_witness_count := 0
	var first_reason := ""
	var bridge_journal: Dictionary = {}
	if not bridge_state.is_empty():
		var bridge_report := FacilityDamageBridge.validation_report(bridge_state, read_context)
		if not bool(bridge_report.get("valid", false)):
			invalid_bridge_state_count += 1
			first_reason = "facility_damage_bridge_state_integrity_invalid"
		else:
			bridge_journal = (
				bridge_state.get("receipt_journal", {}) as Dictionary
			)
	elif not processed.is_empty() or not witnesses.is_empty():
		ledger_divergence_count += 1
		first_reason = "facility_damage_bridge_ledger_divergence"

	var seen_fingerprints := {}
	var committed_fingerprints := {}
	for key_variant in processed.keys():
		var receipt_key := str(key_variant)
		var entry := _facility_effect_entry_report(
			receipt_key,
			processed.get(key_variant),
			witnesses.get(receipt_key),
			bridge_journal
		)
		if not bool(entry.get("green", false)):
			var category := str(entry.get("category", "ledger"))
			if category == "processed":
				invalid_processed_entry_count += 1
			elif category == "witness":
				invalid_witness_count += 1
			else:
				ledger_divergence_count += 1
			if first_reason.is_empty():
				first_reason = str(entry.get(
					"reason_code",
					"facility_damage_effect_integrity_invalid"
				))
			continue
		var fingerprint := str(entry.get("input_fingerprint", ""))
		if seen_fingerprints.has(fingerprint):
			ledger_divergence_count += 1
			if first_reason.is_empty():
				first_reason = "facility_damage_duplicate_fingerprint_binding"
			continue
		seen_fingerprints[fingerprint] = true
		var outcome_class := str(entry.get("outcome_class", ""))
		if outcome_class == "committed":
			committed_witness_count += 1
			committed_fingerprints[fingerprint] = true
		else:
			fizzled_witness_count += 1

	for key_variant in witnesses.keys():
		if not processed.has(str(key_variant)):
			ledger_divergence_count += 1
			if first_reason.is_empty():
				first_reason = "facility_damage_native_ledger_divergence"

	for fingerprint_variant in bridge_journal.keys():
		if not committed_fingerprints.has(str(fingerprint_variant)):
			ledger_divergence_count += 1
			if first_reason.is_empty():
				first_reason = "facility_damage_bridge_ledger_divergence"

	var violation_count := (
		invalid_bridge_state_count
		+ invalid_processed_entry_count
		+ invalid_witness_count
		+ ledger_divergence_count
	)
	return {
		"schema": "V075FacilityEffectIntegrityReportV1",
		"green": violation_count == 0,
		"reason_code": (
			"facility_damage_effect_integrity_green"
			if violation_count == 0
			else first_reason
		),
		"processed_count": processed.size(),
		"witness_count": witnesses.size(),
		"committed_witness_count": committed_witness_count,
		"fizzled_witness_count": fizzled_witness_count,
		"bridge_commit_count": bridge_journal.size(),
		"invalid_bridge_state_count": invalid_bridge_state_count,
		"invalid_processed_entry_count": invalid_processed_entry_count,
		"invalid_witness_count": invalid_witness_count,
		"ledger_divergence_count": ledger_divergence_count,
		"violation_count": violation_count,
	}


static func _facility_effect_entry_report(
	receipt_key: String,
	processed_variant: Variant,
	witness_variant: Variant,
	bridge_journal: Dictionary
) -> Dictionary:
	if not (processed_variant is Dictionary):
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_entry_invalid"
		)
	var processed := processed_variant as Dictionary
	if not _facility_dictionary_has_exact_fields(
		processed,
		FACILITY_EFFECT_PROCESSED_FIELDS
	):
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_entry_shape_invalid"
		)
	var fingerprint_variant: Variant = processed.get("fingerprint")
	if not _facility_fingerprint_valid(fingerprint_variant):
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_fingerprint_invalid"
		)
	var fingerprint := str(fingerprint_variant)
	var receipt_variant: Variant = processed.get("receipt")
	if not (receipt_variant is Dictionary):
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_receipt_invalid"
		)
	var receipt := receipt_variant as Dictionary
	if not bool(
		FacilityDamageBridge.receipt_validation_report(receipt).get(
			"valid",
			false
		)
	):
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_receipt_invalid"
		)
	if str(receipt.get("intent_fingerprint", "")) != fingerprint:
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_receipt_fingerprint_divergence"
		)
	var expected_key := "%s|%s" % [
		str(receipt.get("combat_receipt_id", "")),
		str(receipt.get("target_facility_id", "")),
	]
	if receipt_key.is_empty() or receipt_key != expected_key:
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_receipt_key_divergence"
		)

	if not (witness_variant is Dictionary):
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_witness_missing_for_native_replay"
		)
	var witness := witness_variant as Dictionary
	if not _facility_dictionary_has_exact_fields(
		witness,
		FACILITY_EFFECT_WITNESS_FIELDS
	):
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_witness_shape_invalid"
		)
	if str(witness.get("schema", "")) != FACILITY_EFFECT_WITNESS_SCHEMA:
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_witness_schema_invalid"
		)
	if str(witness.get("input_fingerprint", "")) != fingerprint:
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_replay_witness_collision"
		)
	var outcome_class := str(witness.get("outcome_class", ""))
	if outcome_class not in FACILITY_EFFECT_OUTCOMES:
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_witness_outcome_invalid"
		)
	var receipt_fingerprint_variant: Variant = witness.get(
		"receipt_fingerprint"
	)
	if not _facility_fingerprint_valid(receipt_fingerprint_variant):
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_witness_receipt_fingerprint_invalid"
		)
	var receipt_fingerprint := str(receipt_fingerprint_variant)
	if str(receipt.get("receipt_fingerprint", "")) != receipt_fingerprint:
		return _facility_effect_entry_failure(
			"ledger",
			"facility_damage_processed_witness_receipt_divergence"
		)

	var bridge_has_commit := bridge_journal.has(fingerprint)
	if outcome_class == "committed":
		if not bool(receipt.get("accepted", false)) or not bridge_has_commit:
			return _facility_effect_entry_failure(
				"ledger",
				"facility_damage_bridge_ledger_divergence"
			)
		var bridge_receipt_variant: Variant = bridge_journal.get(fingerprint)
		if not (bridge_receipt_variant is Dictionary):
			return _facility_effect_entry_failure(
				"ledger",
				"facility_damage_bridge_receipt_invalid"
			)
		var bridge_receipt := bridge_receipt_variant as Dictionary
		if (
			not bool(FacilityDamageBridge.receipt_validation_report(
				bridge_receipt
			).get("valid", false))
			or bridge_receipt != receipt
		):
			return _facility_effect_entry_failure(
				"ledger",
				"facility_damage_bridge_receipt_collision"
			)
	elif bool(receipt.get("accepted", true)) or bridge_has_commit:
		return _facility_effect_entry_failure(
			"ledger",
			"facility_damage_bridge_ledger_divergence"
		)

	return {
		"green": true,
		"reason_code": "facility_damage_effect_entry_green",
		"category": "",
		"input_fingerprint": fingerprint,
		"outcome_class": outcome_class,
	}


static func _facility_effect_entry_failure(
	category: String,
	reason_code: String
) -> Dictionary:
	return {
		"green": false,
		"reason_code": reason_code,
		"category": category,
		"input_fingerprint": "",
		"outcome_class": "",
	}


static func _facility_dictionary_has_exact_fields(
	value: Dictionary,
	fields: Array
) -> bool:
	if value.size() != fields.size():
		return false
	for field_variant in fields:
		if not value.has(str(field_variant)):
			return false
	return true


static func _facility_fingerprint_valid(value: Variant) -> bool:
	if not (value is String):
		return false
	var fingerprint := str(value)
	return (
		fingerprint.length() == 64
		and fingerprint == fingerprint.to_lower()
		and fingerprint.is_valid_hex_number(false)
	)


static func _register_facility_effect_integrity_violation(
	reason_code: String,
	counter_deltas: Dictionary
) -> void:
	if reason_code in [
		"facility_damage_native_ledger_divergence",
		"facility_damage_duplicate_fingerprint_binding",
	]:
		counter_deltas["_facility_effect_duplicate_commit_count"] = int(counter_deltas.get("_facility_effect_duplicate_commit_count", 0)) + 1
	elif "collision" in reason_code or "fingerprint" in reason_code:
		counter_deltas["_facility_effect_identity_collision_count"] = int(counter_deltas.get("_facility_effect_identity_collision_count", 0)) + 1
	else:
		counter_deltas["_facility_effect_orphan_replay_count"] = int(counter_deltas.get("_facility_effect_orphan_replay_count", 0)) + 1


static func _build_facility_damage_bridge_state(
	facility_state: Dictionary,
	read_context: Variant = null
) -> Dictionary:
	var players := (
		facility_state.get("player_ids", []) as Array
	).duplicate()
	var hidden_order := (
		facility_state.get(
			"frozen_hidden_lead_order_at_batch_lock",
			[]
		) as Array
	).duplicate()
	if players.is_empty() or hidden_order.is_empty():
		return {}
	var empty_queues := {}
	for player_id_variant in players:
		empty_queues[str(player_id_variant)] = []
	var bridge_token := str(
		facility_state.get("batch_id", "")
	).sha256_text().left(24)
	var safe_state := FacilityCore.lock_batch(
		"batch.v075.combat.bridge.%s" % bridge_token,
		players,
		hidden_order,
		empty_queues,
		_facility_slots_from_state(facility_state),
		bool(facility_state.get(
			"production_runtime_connected",
			false
		)),
		read_context
	)
	if safe_state.is_empty() or str(
		safe_state.get("status", "")
	) != "resolved":
		return {}
	return FacilityDamageBridge.create_state(safe_state, read_context)


static func _facility_slots_from_state(facility_state: Dictionary) -> Array:
	var slots := facility_state.get("facility_slots", {}) as Dictionary
	var slot_ids: Array[String] = []
	for slot_id_variant in slots.keys():
		slot_ids.append(str(slot_id_variant))
	slot_ids.sort()
	var result: Array = []
	for slot_id in slot_ids:
		result.append(
			(slots.get(slot_id, {}) as Dictionary).duplicate(true)
		)
	return result

