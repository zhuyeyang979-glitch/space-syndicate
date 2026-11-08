extends "res://scripts/v075_runtime/v075_runtime_owner.gd"

# Exact 1E160 original function; all authority helpers and rollback remain inherited.
func _apply_facility_damage_intents(
	public_batch_state: Dictionary,
	intents: Array
) -> Dictionary:
	# This boundary owns facility-effect ledgers, replay counters, and damage
	# receipts.  They can change without a player-state publication, so a prior
	# debug observer snapshot must not survive the attempt.
	_invalidate_v075_debug_snapshot_cache()
	var existing_integrity := _facility_effect_integrity_report(
		_processed_facility_damage_intents,
		_facility_effect_commit_witness,
		_facility_damage_bridge_state
	)
	if not bool(existing_integrity.get("green", false)):
		var existing_reason := str(existing_integrity.get(
			"reason_code",
			"facility_damage_effect_integrity_invalid"
		))
		_register_facility_effect_integrity_violation(existing_reason)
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
		public_batch_state
	)
	if facility_state.is_empty():
		return {
			"accepted": false,
			"reason_code": "facility_damage_substate_missing",
		}
	var processed_next := _processed_facility_damage_intents.duplicate(true)
	var witness_next := _facility_effect_commit_witness.duplicate(true)
	var bridge_state_next := _facility_damage_bridge_state.duplicate(true)
	var safe_bridge_state := _build_facility_damage_bridge_state(
		facility_state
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
			safe_bridge_state.get("facility_state", {}) as Dictionary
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
		_facility_effect_attempt_count += 1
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
				_register_facility_effect_integrity_violation(replay_reason)
				return {
					"accepted": false,
					"reason_code": replay_reason,
					"effect_integrity": replay_integrity,
				}
			if str(replay_integrity.get("input_fingerprint", "")) != fingerprint:
				_facility_effect_identity_collision_count += 1
				return {
					"accepted": false,
					"reason_code": "facility_damage_receipt_collision",
				}
			_facility_effect_replay_count += 1
			receipts.append(
				(prior.get("receipt", {}) as Dictionary).duplicate(true)
			)
			continue
		if not prior_witness.is_empty():
			_facility_effect_duplicate_commit_count += 1
			return {
				"accepted": false,
				"reason_code": "facility_damage_native_ledger_divergence",
			}
		if bridge_has_commit:
			_facility_effect_orphan_replay_count += 1
			return {
				"accepted": false,
				"reason_code": "facility_damage_outer_witness_missing_for_bridge_replay",
			}
		var applied := FacilityDamageBridge.apply_intent(
			bridge_state_next,
			intent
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
			_facility_effect_orphan_replay_count += 1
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
			bridged_slots
		)
		if bridged_batch.is_empty():
			return {
				"accepted": false,
				"reason_code": "facility_damage_public_batch_slot_replace_failed",
			}
		public_batch_state = bridged_batch
		facility_state = PublicActionBatchCore.facility_substate(
			public_batch_state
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
		bridge_state_next
	)
	if not bool(next_integrity.get("green", false)):
		var next_reason := str(next_integrity.get(
			"reason_code",
			"facility_damage_effect_postcondition_invalid"
		))
		_register_facility_effect_integrity_violation(next_reason)
		return {
			"accepted": false,
			"reason_code": next_reason,
			"effect_integrity": next_integrity,
		}
	_processed_facility_damage_intents = processed_next
	_facility_effect_commit_witness = witness_next
	_facility_damage_bridge_state = bridge_state_next
	_combat_facility_damage_receipt_count += committed_receipt_count
	_combat_facility_damage_fizzle_count += fizzle_receipt_count
	return {
		"accepted": true,
		"reason_code": "facility_damage_intents_committed",
		"public_batch_state": replaced,
		"receipts": receipts,
		"newly_committed_receipts": newly_committed_receipts,
	}


# Default-OFF pending planning lane. Existing synchronous consume remains intact.
