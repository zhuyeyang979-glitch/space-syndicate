extends RefCounted

const MAX_WORK_PER_ACTOR := 64

# Diagnostic derivations only. The original Owner still validates and scans every
# observation synchronously. No pending input or work list is returned by this API.
const V074AIMapAdapter := preload("res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd")
const V076StateCodec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const PresentationReceiptIdentity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")

static func create(owner: Node, existing_rows: Variant = null) -> Callable:
	var weak_owner: WeakRef = weakref(owner)
	var rows: Dictionary = existing_rows as Dictionary if existing_rows is Dictionary else {}
	var store := {"rows": rows, "pending": {}}
	return func(operation: String, actor_id: String = "", value: Dictionary = {}) -> Variant:
		var actual: Node = weak_owner.get_ref() as Node
		if not is_instance_valid(actual):
			store.clear()
			return {}
		match operation:
			"capture":
				_capture(actual, store, actor_id, value)
				return {}
			"record":
				var row := _capture(actual, store, actor_id, value)
				if row.is_empty():
					return {}
				_materialize(actual, store, actor_id)
				return ((store["rows"] as Dictionary).get(actor_id, {}) as Dictionary).duplicate(true)
			"bind":
				_bind(actual, store, actor_id, value)
				return {}
			"rows":
				for actor: Variant in (store["pending"] as Dictionary).keys():
					_materialize(actual, store, str(actor))
				return store["rows"]
			"replace_rows":
				# This preserves the old reflected diagnostic field assignment contract.
				# It cannot supply a pending input or a validation result.
				(store["pending"] as Dictionary).clear()
				store["rows"] = value
				return {}
		return {}

static func _capture_outer_hash(owner: Node, observation: Dictionary, captured: Dictionary) -> String:
	if Thread.is_main_thread():
		var frozen := _freeze(observation, 0, {"remaining": 4 * 1024 * 1024})
		if bool(frozen["valid"]):
			captured["deferred"] = true
			captured["input"] = frozen["value"]
			return "0".repeat(64)
	return str(owner.call("_v076_profiled_ai_witness_sha256", observation, "ai_witness_outer_sha256"))

static func _freeze(value: Variant, depth: int, budget: Dictionary) -> Dictionary:
	# Preserve container type metadata, key order and scalar values. Unsupported
	# object-bearing data follows the original immediate hash path.
	if depth > 64:
		return {"valid": false}
	budget["remaining"] = int(budget["remaining"]) - 256
	if int(budget["remaining"]) < 0:
		return {"valid": false}
	if value is Dictionary:
		if not _dictionary_metadata_supported(value as Dictionary):
			return {"valid": false}
		budget["remaining"] = int(budget["remaining"]) - (value as Dictionary).size() * 16
		if int(budget["remaining"]) < 0:
			return {"valid": false}
		var copy := (value as Dictionary).duplicate(false)
		for key: Variant in (value as Dictionary).keys():
			if typeof(key) != TYPE_STRING and typeof(key) != TYPE_STRING_NAME:
				return {"valid": false}
			budget["remaining"] = int(budget["remaining"]) - str(key).length() * 4
			var child := _freeze((value as Dictionary)[key], depth + 1, budget)
			if not bool(child["valid"]):
				return {"valid": false}
			copy[key] = child["value"]
		return {"valid": true, "value": copy}
	if value is Array:
		if not _array_metadata_supported(value as Array):
			return {"valid": false}
		budget["remaining"] = int(budget["remaining"]) - (value as Array).size() * 16
		if int(budget["remaining"]) < 0:
			return {"valid": false}
		var copy := (value as Array).duplicate(false)
		for index: int in range(copy.size()):
			var child := _freeze(copy[index], depth + 1, budget)
			if not bool(child["valid"]):
				return {"valid": false}
			copy[index] = child["value"]
		return {"valid": true, "value": copy}
	if typeof(value) in [TYPE_OBJECT, TYPE_RID, TYPE_CALLABLE, TYPE_SIGNAL]:
		return {"valid": false}
	if typeof(value) >= TYPE_PACKED_BYTE_ARRAY and typeof(value) <= TYPE_PACKED_VECTOR4_ARRAY:
		budget["remaining"] = int(budget["remaining"]) - value.size() * 64
		if int(budget["remaining"]) < 0:
			return {"valid": false}
		return {"valid": true, "value": value.duplicate()}
	if typeof(value) == TYPE_STRING or typeof(value) == TYPE_STRING_NAME:
		budget["remaining"] = int(budget["remaining"]) - str(value).length() * 4
		if int(budget["remaining"]) < 0:
			return {"valid": false}
	return {"valid": true, "value": value}

static func _array_metadata_supported(value: Array) -> bool:
	if not value.is_typed():
		return true
	return value.get_typed_script() == null and str(value.get_typed_class_name()).is_empty() and value.get_typed_builtin() in [TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME, TYPE_ARRAY, TYPE_DICTIONARY]

static func _dictionary_metadata_supported(value: Dictionary) -> bool:
	if not value.is_typed():
		return true
	return value.get_typed_key_script() == null and value.get_typed_value_script() == null and str(value.get_typed_key_class_name()).is_empty() and str(value.get_typed_value_class_name()).is_empty() and value.get_typed_key_builtin() in [TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME, TYPE_ARRAY, TYPE_DICTIONARY] and value.get_typed_value_builtin() in [TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME, TYPE_ARRAY, TYPE_DICTIONARY]

static func _materialize(owner: Node, store: Dictionary, actor_id: String) -> void:
	var pending := store["pending"] as Dictionary
	if not pending.has(actor_id):
		return
	var captured := pending[actor_id] as Dictionary
	var has_outer := bool(captured.get("has_outer", false))
	var outer := ""
	if has_outer:
		outer = str(owner.call("_v076_profiled_ai_witness_sha256", captured["outer_input"], "ai_witness_outer_sha256"))
	var result := ""
	for work: Dictionary in captured["work"] as Array:
		var row := work["row"] as Dictionary
		if has_outer:
			row["outer_observation_sha256"] = outer
		var started := Time.get_ticks_usec()
		if str(work["kind"]) == "initial":
			# Replay only the original pure serialization/hash after the synchronous
			# validation; do not re-read a changed codec policy during diagnostics.
			result = JSON.stringify(owner.call("_v076_without_field", row, "witness_fingerprint"), "", true).sha256_text() if bool(work["codec_valid"]) else ""
			owner.call("_record_combat_projection_performance", "ai_witness_fingerprint", Time.get_ticks_usec() - started)
		else:
			result = PresentationReceiptIdentity.canonical_sha256(owner.call("_v076_without_field", row, "witness_fingerprint"))
			owner.call("_record_combat_projection_performance", "ai_witness_bind_sha256", Time.get_ticks_usec() - started)
	var current := (store["rows"] as Dictionary).get(actor_id, {}) as Dictionary
	if not current.is_empty():
		if has_outer:
			current["outer_observation_sha256"] = outer
		current["witness_fingerprint"] = result
	pending.erase(actor_id)

static func _capture(
	owner: Node, store: Dictionary,
	actor_id: String,
	observation: Dictionary
) -> Dictionary:
	if actor_id == str(owner.get("_local_player_id")) or actor_id.is_empty():
		return {}
	var observation_stage_started_usec := Time.get_ticks_usec()
	var canonical := observation.get("canonical_observation", {}) as Dictionary
	observation_stage_started_usec = Time.get_ticks_usec()
	var validation := V074AIMapAdapter.validation_report(canonical)
	owner.call("_record_combat_projection_performance", "ai_witness_validation", Time.get_ticks_usec() - observation_stage_started_usec)
	if not bool(validation.get("valid", false)):
		return {}
	owner.set("_v075_ai_observation_witness_sequence", int(owner.get("_v075_ai_observation_witness_sequence")) + 1)
	var sequence := int(owner.get("_v075_ai_observation_witness_sequence"))
	var captured := {}
	var row := {
		"schema": "V076AIObservationAuthorityWitnessV1",
		"witness_id": "ai.observation.%s.%04d" % [str(owner.get("_match_id")), sequence],
		"sequence": sequence,
		"batch_id": owner.call("_batch_id"),
		"actor_id": actor_id,
		"viewer_id": str(canonical.get("viewer_id", "")),
		"observation_id": str(canonical.get("observation_id", "")),
		"adapter_id": str(canonical.get("adapter_id", "")),
		"visibility_scope_id": str(canonical.get("visibility_scope_id", "")),
		"authorization_revision": int(canonical.get(
			"authorization_revision", -1
		)),
		"source_revision": int(canonical.get("source_revision", -1)),
		"component_source_revisions": (
			canonical.get("source_revisions", {}) as Dictionary
		).duplicate(true),
		"source_fingerprint_by_domain": (
			canonical.get(
				"source_projection_fingerprints", {}
			) as Dictionary
		).duplicate(true),
		"allowed_field_manifest": (
			owner.call("_v076_ai_witness_allowed_field_manifest")
		),
		"canonical_allowed_field_manifest": (
			V074AIMapAdapter.OBSERVATION_FIELDS.duplicate()
		),
		"canonical_observation_fingerprint": str(canonical.get(
			"observation_fingerprint", ""
		)),
		"outer_observation_sha256": (
			_capture_outer_hash(owner, observation, captured)
		),
		"canonical_validation_reason": str(validation.get(
			"reason_code", "valid"
		)),
		"unexpected_top_level_field_count": (
			owner.call("_v076_profiled_ai_witness_unexpected_count", observation)
		),
		"forbidden_source_field_count": (
			owner.call("_v076_profiled_ai_witness_forbidden_count", 
				canonical,
				V074AIMapAdapter.FORBIDDEN_INFORMATION_KEYS,
				"ai_witness_canonical_forbidden_scan"
			)
		),
		"private_leak_field_count": (
			owner.call("_v076_profiled_ai_witness_forbidden_count", 
				observation,
				owner.call("_v076_ai_witness_extra_forbidden_fields"),
				"ai_witness_outer_forbidden_scan"
			)
		),
		"combat_hidden_info_violation_count": int(observation.get(
			"combat_hidden_info_violation_count", 0
		)),
		"public_action_receipt_ids": [],
		"latest_public_action_receipt_id": "",
		"witness_fingerprint": "",
	}
	var pending := store["pending"] as Dictionary
	# Original storage retains only the latest observation for each actor.
	pending.erase(actor_id)
	if bool(captured.get("deferred", false)):
		# Original codec validation stays at this exact boundary. It accepts all
		# String contents, so the empty SHA placeholder has the same verdict.
		observation_stage_started_usec = Time.get_ticks_usec()
		var codec_valid := bool((V076StateCodec.validate(owner.call("_v076_without_field", row, "witness_fingerprint")) as Dictionary).get("valid", false))
		owner.call("_record_combat_projection_performance", "ai_witness_initial_codec_validation", Time.get_ticks_usec() - observation_stage_started_usec)
		pending[actor_id] = {"outer_input": captured["input"], "has_outer": true, "work": [{"kind": "initial", "row": row.duplicate(true), "codec_valid": codec_valid}]}
	else:
		observation_stage_started_usec = Time.get_ticks_usec()
		row["witness_fingerprint"] = V076StateCodec.fingerprint(
			owner.call("_v076_without_field", row, "witness_fingerprint")
		)
		owner.call("_record_combat_projection_performance", "ai_witness_fingerprint", Time.get_ticks_usec() - observation_stage_started_usec)
	observation_stage_started_usec = Time.get_ticks_usec()
	(store["rows"] as Dictionary)[actor_id] = row.duplicate(true)
	owner.call("_invalidate_v075_debug_snapshot_cache")
	owner.call("_record_combat_projection_performance", "ai_witness_store", Time.get_ticks_usec() - observation_stage_started_usec)
	return row


static func _bind(
	owner: Node, store: Dictionary,
	actor_id: String,
	public_action_receipt: Dictionary
) -> void:
	var pending := store["pending"] as Dictionary
	if pending.has(actor_id):
		var work := (pending[actor_id] as Dictionary)["work"] as Array
		if work.size() >= MAX_WORK_PER_ACTOR or not Thread.is_main_thread():
			_materialize(owner, store, actor_id)
	var observation_stage_started_usec := Time.get_ticks_usec()
	var witness := (store["rows"] as Dictionary).get(
		actor_id, {}
	) as Dictionary
	if witness.is_empty() or public_action_receipt.is_empty():
		return
	var receipt_id := str(public_action_receipt.get("receipt_id", ""))
	if receipt_id.is_empty():
		return
	var receipt_ids := witness.get("public_action_receipt_ids", []) as Array
	if not receipt_ids.has(receipt_id):
		receipt_ids.append(receipt_id)
	witness["public_action_receipt_ids"] = receipt_ids
	witness["latest_public_action_receipt_id"] = receipt_id
	if Thread.is_main_thread():
		if not pending.has(actor_id):
			pending[actor_id] = {"has_outer": false, "work": []}
		((pending[actor_id] as Dictionary)["work"] as Array).append({"kind": "bind", "row": witness.duplicate(true)})
	else:
		observation_stage_started_usec = Time.get_ticks_usec()
		witness["witness_fingerprint"] = (
			PresentationReceiptIdentity.canonical_sha256(
				owner.call("_v076_without_field", witness, "witness_fingerprint")
			)
		)
		owner.call("_record_combat_projection_performance", "ai_witness_bind_sha256", Time.get_ticks_usec() - observation_stage_started_usec)
	observation_stage_started_usec = Time.get_ticks_usec()
	(store["rows"] as Dictionary)[actor_id] = witness.duplicate(true)
	owner.call("_invalidate_v075_debug_snapshot_cache")
	owner.call("_record_combat_projection_performance", "ai_witness_bind_store", Time.get_ticks_usec() - observation_stage_started_usec)


