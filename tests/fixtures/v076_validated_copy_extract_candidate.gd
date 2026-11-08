extends "res://scripts/v075/runtime/v075_public_action_batch_core.gd"
# Isolated experiment: full validator copied exactly; only its private deep copy is captured.
# No prior report, valid flag, caller token, read-only flag or cross-call state is trusted.

static func extract(state: Dictionary, read_context: Variant = null, enabled: bool = false) -> Dictionary:
	if not enabled:
		if not bool(validation_report(state, read_context).get("valid", false)):
			return {}
		return (state.get("facility_substate", {}) as Dictionary).duplicate(true)
	var captured: Array[Dictionary] = []
	if not bool(_full_validation_capture(state, read_context, captured).get("valid", false)):
		return {}
	return captured[0]

static func _full_validation_capture(value: Variant, read_context: Variant, captured: Array[Dictionary]) -> Dictionary:
	if read_context != null and not _read_context_valid(read_context):
		return {"valid": false, "error_count": 1, "errors": ["public_action_read_context_invalid"], "reason_code": "public_action_read_context_invalid"}
	var errors: Array[String] = []
	if not (value is Dictionary) or not _pure_data(value):
		return {"valid": false, "error_count": 1, "errors": ["state_not_pure_data"]}
	var state := value as Dictionary
	for key in [
		"schema_version", "ruleset_id", "contract_id", "batch_id", "revision",
		"status", "player_ids", "frozen_hidden_order", "player_local_queues",
		"authority_queue", "anonymous_global_queue", "resolution_cursor",
		"facility_substate", "facility_target_slots_at_batch_lock",
		"processed_action_ids", "resolution_receipts",
		"state_fingerprint",
	]:
		if not state.has(key):
			errors.append("state_missing_%s" % key)
	if errors.is_empty():
		if int(state.get("schema_version", 0)) != SCHEMA_VERSION:
			errors.append("schema_version_invalid")
		if str(state.get("ruleset_id", "")) != RULESET_ID:
			errors.append("ruleset_id_invalid")
		if str(state.get("contract_id", "")) != CONTRACT_ID:
			errors.append("contract_id_invalid")
		if str(state.get("status", "")) not in ["resolution_ready", "resolved"]:
			errors.append("status_invalid")
		var queue := state.get("authority_queue", []) as Array
		var public_queue := state.get("anonymous_global_queue", []) as Array
		var cursor := int(state.get("resolution_cursor", -1))
		if public_queue.size() != queue.size() or cursor < 0 or cursor > queue.size():
			errors.append("queue_cursor_invalid")
		if str(state.get("status", "")) == "resolution_ready" and cursor >= queue.size():
			errors.append("ready_cursor_invalid")
		if str(state.get("status", "")) == "resolved" and cursor != queue.size():
			errors.append("resolved_cursor_invalid")
		var receipts := state.get("resolution_receipts", []) as Array
		var processed := state.get("processed_action_ids", {}) as Dictionary
		if receipts.size() != cursor or processed.size() != cursor:
			errors.append("exact_once_ledger_size_invalid")
		else:
			var seen_receipt_ids: Dictionary = {}
			for index in range(cursor):
				var entry := queue[index] as Dictionary
				var receipt := receipts[index] as Dictionary
				var action_id := str(entry.get("action_id", ""))
				var receipt_id := str(receipt.get("receipt_id", ""))
				if (
					action_id.is_empty()
					or str(receipt.get("action_id", "")) != action_id
					or int(processed.get(action_id, -1)) != index
					or receipt_id.is_empty()
					or seen_receipt_ids.has(receipt_id)
					or not _receipt_binding_valid(
						receipt,
						entry,
						str(state.get("batch_id", ""))
					)
				):
					errors.append("exact_once_ledger_binding_invalid")
					break
				seen_receipt_ids[receipt_id] = true
		var facility_report := _facility_report_for_read(
			state.get("facility_substate", {}) as Dictionary, read_context
		)
		if not bool(facility_report.get("valid", false)):
			errors.append("facility_substate_invalid")
		var target_slots_variant: Variant = state.get(
			"facility_target_slots_at_batch_lock"
		)
		if not (target_slots_variant is Dictionary):
			errors.append("facility_target_slots_invalid")
		else:
			var target_slots := target_slots_variant as Dictionary
			var current_slots := (
				state.get("facility_substate", {}) as Dictionary
			).get("facility_slots", {}) as Dictionary
			for action_id_variant in target_slots.keys():
				var action_id := str(action_id_variant)
				var slot_variant: Variant = target_slots.get(action_id_variant)
				if (
					not (slot_variant is Dictionary)
					or not bool(_facility_slot_report_for_read(slot_variant, read_context).get(
						"valid",
						false
					))
					or not current_slots.has(str((slot_variant as Dictionary).get(
						"slot_id",
						""
					)))
				):
					errors.append("facility_target_slot_invalid")
					break
		var commodity_error: String = _commodity_batch_binding_error(state)
		if not commodity_error.is_empty():
			errors.append(commodity_error)
		var unsealed := state.duplicate(true)
		unsealed.erase("state_fingerprint")
		if str(state.get("state_fingerprint", "")) != _fingerprint(unsealed):
			errors.append("state_fingerprint_invalid")
		if errors.is_empty():
			captured.append(unsealed.get("facility_substate", {}) as Dictionary)
	return {
		"valid": errors.is_empty(),
		"error_count": errors.size(),
		"errors": errors,
		"reason_code": "public_action_state_valid" if errors.is_empty() else errors[0],
	}


