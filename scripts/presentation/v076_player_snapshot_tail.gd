extends RefCounted

# Pure display completion over the exact internally captured event. No live
# authority, caller trust flag, Object/RID, file read, or mutable catalog input.
const ASSET_BATCH_CORE := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const PublicActionBatchCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const FacilityCore := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const TRACK_CORE := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const CommoditySourceAdapter := preload("res://scripts/v076/economy/v076_commodity_native_source_adapter.gd")
const CommodityWire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const FrozenContext := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")
const V075_RULESET_ID := "v0.7.5"
const V075_AUTO_ACTION_LIMIT := 5
const COLORS := ["life", "energy", "industry", "technology", "commerce", "shipping"]
const SCHEMA := "v076.private_snapshot_tail_input.v1"
const PublicDbgMonster := preload("res://scripts/presentation/v076_public_dbg_monster_arrangement.gd")

static func complete(snapshot_input: Dictionary, captured: Dictionary) -> Dictionary:
	var began := Time.get_ticks_usec()
	if captured.get("schema") != SCHEMA or typeof(captured.get("viewer_id")) != TYPE_STRING \
			or snapshot_input.get("viewer_id") != captured.get("viewer_id") \
			or snapshot_input.get("phase") != captured.get("phase") \
			or snapshot_input.get("batch_number") != captured.get("batch_number") \
			or snapshot_input.get("match_id") != captured.get("match_id"):
		return {}
	var inputs: Dictionary = captured if FrozenContext.is_frozen_data(captured) else FrozenContext.detached_read_only(captured)
	if inputs.is_empty():
		return {}
	var viewer_id: String = inputs["viewer_id"]
	var snapshot := snapshot_input.duplicate(true)
	var canonical := (snapshot.get("canonical_player_projection", {}) as Dictionary).duplicate(true)
	if canonical.get("viewer_id") != viewer_id or canonical.get("ruleset_id") != V075_RULESET_ID:
		return {}
	var assets := ASSET_BATCH_CORE.asset_batch_player_projection_with_context(inputs["asset_state"], viewer_id, inputs["asset_context"])
	var facility := PublicActionBatchCore.player_queue_read_model_with_context(inputs["facility_state"], viewer_id, inputs["facility_context"])
	for source in [canonical.get("unified_track", {}), canonical.get("personal_dbg", {}), assets.get("six_color_assets", {}), assets.get("card_batch", {}), facility]:
		if not (source is Dictionary) or (source as Dictionary).is_empty():
			return {}
	canonical["six_color_assets"] = assets["six_color_assets"]
	canonical["card_batch"] = assets["card_batch"]
	canonical["facility_contention"] = facility
	snapshot["six_color_assets"] = (assets["six_color_assets"] as Dictionary).duplicate(true)
	snapshot["card_batch"] = (assets["card_batch"] as Dictionary).duplicate(true)
	snapshot["facility_contention"] = facility.duplicate(true)
	snapshot["canonical_player_projection"] = canonical
	snapshot["submission_asset_affordability_by_card"] = _same_event_affordability(snapshot, viewer_id, inputs)
	snapshot["v076_public_action_arrangement"] = _same_event_arrangement(snapshot, viewer_id, inputs)
	if snapshot["v076_public_action_arrangement"].is_empty():
		return {}
	return {"snapshot": snapshot, "worker_tail_usec": Time.get_ticks_usec() - began}


static func _same_event_affordability(snapshot: Dictionary, viewer_id: String, inputs: Dictionary) -> Dictionary:
	var _asset_state: Dictionary = inputs["asset_state"]
	var _facility_state: Dictionary = inputs["facility_state"]
	var _queued_by_player: Dictionary = inputs["queued_by_player"]
	var _player_ids: Array = inputs["player_ids"]
	var _phase: String = inputs["phase"]
	var _batch_number: int = inputs["batch_number"]
	var _match_id: String = inputs["match_id"]
	var _v075_ai_public_action_by_actor: Dictionary = inputs["ai_public_actions"]
	var _v075_ai_observation_count_by_actor: Dictionary = inputs["ai_observation_counts"]
	var dbg_facts := (snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var fallback := func() -> Dictionary:
		return _v075_submission_asset_affordability_by_card(viewer_id, dbg_facts, inputs)
	var canonical_value: Variant = snapshot.get("canonical_player_projection")
	if not (canonical_value is Dictionary):
		return fallback.call()
	var canonical: Dictionary = canonical_value as Dictionary
	if canonical.get("viewer_id") != viewer_id or canonical.get("ruleset_id") != V075_RULESET_ID:
		return fallback.call()
	var source_value: Variant = canonical.get("six_color_assets")
	if not (source_value is Dictionary):
		return fallback.call()
	var source: Dictionary = source_value as Dictionary
	var fields := [
		"schema_version", "state_version", "ruleset_id", "balance_profile_id",
		"balance_profile_fingerprint", "default_invalid_target_policy_id",
		"max_asset_refresh_per_color_per_batch", "contract_id", "viewer_id",
		"state_revision", "own_exact_assets", "own_remainders", "own_reservations",
		"own_available_assets", "own_projected_refresh", "public_costs", "projection_fingerprint",
	]
	if source.size() != fields.size():
		return fallback.call()
	for key in source.keys():
		if typeof(key) != TYPE_STRING or key not in fields:
			return fallback.call()
	for key in ["schema_version", "state_version", "state_revision", "max_asset_refresh_per_color_per_batch"]:
		if typeof(source.get(key)) != TYPE_INT:
			return fallback.call()
	for key in ["ruleset_id", "balance_profile_id", "balance_profile_fingerprint", "default_invalid_target_policy_id", "contract_id", "viewer_id", "projection_fingerprint"]:
		if typeof(source.get(key)) != TYPE_STRING:
			return fallback.call()
	if source.get("schema_version") != ASSET_BATCH_CORE.SCHEMA_VERSION \
			or source.get("state_version") != ASSET_BATCH_CORE.STATE_VERSION \
			or source.get("ruleset_id") != ASSET_BATCH_CORE.RULESET_ID \
			or source.get("balance_profile_id") != ASSET_BATCH_CORE.BALANCE_PROFILE_ID \
			or source.get("balance_profile_fingerprint") != ASSET_BATCH_CORE.BALANCE_PROFILE_FINGERPRINT \
			or source.get("default_invalid_target_policy_id") != ASSET_BATCH_CORE.DEFAULT_INVALID_TARGET_POLICY_ID \
			or source.get("max_asset_refresh_per_color_per_batch") != ASSET_BATCH_CORE.MAX_ASSET_REFRESH_PER_COLOR_PER_BATCH \
			or source.get("contract_id") != ASSET_BATCH_CORE.ASSET_PLAYER_PROJECTION_ID \
			or source.get("viewer_id") != viewer_id \
			or typeof(_asset_state.get("revision")) != TYPE_INT \
			or source.get("state_revision") != _asset_state.get("revision"):
		return fallback.call()
	for map_key in ["own_exact_assets", "own_remainders", "own_available_assets", "own_projected_refresh"]:
		var map_value: Variant = source.get(map_key)
		if not (map_value is Dictionary) or (map_value as Dictionary).size() != COLORS.size():
			return fallback.call()
		for map_color in (map_value as Dictionary).keys():
			if typeof(map_color) != TYPE_STRING or map_color not in COLORS:
				return fallback.call()
		for color in COLORS:
			var amount: Variant = (map_value as Dictionary).get(color)
			if typeof(amount) != TYPE_INT or int(amount) < 0:
				return fallback.call()
	if not (source.get("own_reservations") is Dictionary) or not (source.get("public_costs") is Array):
		return fallback.call()
	var unsealed := source.duplicate(false)
	unsealed.erase("projection_fingerprint")
	if not ASSET_BATCH_CORE._fingerprint_valid(source.get("projection_fingerprint")) \
			or source.get("projection_fingerprint") != ASSET_BATCH_CORE._fingerprint(unsealed):
		return fallback.call()
	var players_value: Variant = _asset_state.get("players")
	if not (players_value is Dictionary):
		return fallback.call()
	var actor_value: Variant = (players_value as Dictionary).get(viewer_id)
	if not (actor_value is Dictionary):
		return fallback.call()
	var actor: Dictionary = actor_value as Dictionary
	var assets_value: Variant = actor.get("assets")
	var reserved_value: Variant = actor.get("reserved_totals")
	if not (assets_value is Dictionary) or not (reserved_value is Dictionary):
		return fallback.call()
	var available: Dictionary = source.get("own_available_assets") as Dictionary
	var exact: Dictionary = source.get("own_exact_assets") as Dictionary
	for color in COLORS:
		var asset_amount: Variant = (assets_value as Dictionary).get(color)
		var reserved_amount: Variant = (reserved_value as Dictionary).get(color)
		if typeof(asset_amount) != TYPE_INT or typeof(reserved_amount) != TYPE_INT \
				or exact.get(color) != asset_amount \
				or available.get(color) != int(asset_amount) - int(reserved_amount):
			return fallback.call()
	var result := {}
	var preview_cards := _v075_submission_preview_cards_by_instance(dbg_facts)
	var queue := (_queued_by_player.get(viewer_id, []) as Array).duplicate(true)
	for card_variant in dbg_facts.get("hand", []) as Array:
		var card := card_variant as Dictionary
		if str((inputs["card_context"]["domain_by_type"] as Dictionary).get(str(card.get("card_type", "")), "")) not in ["facility", "monster"]:
			continue
		var card_id := str(card.get("instance_id", ""))
		var pending := queue.duplicate(true)
		pending.append({
			"action_id": "asset.preview.%s" % card_id,
			"card_instance_id": card_id,
			"card_definition_id": str(card.get("definition_id", "")),
		})
		var preview := _v075_submission_asset_plan_with_available(viewer_id, pending, available, preview_cards, inputs)
		result[card_id] = {
			"accepted": bool(preview.get("accepted", false)),
			"reason_code": str(preview.get("reason_code", "submission_asset_preview_failed")),
		}
	return result


static func _same_event_arrangement(snapshot: Dictionary, viewer_id: String, inputs: Dictionary) -> Dictionary:
	var _asset_state: Dictionary = inputs["asset_state"]
	var _facility_state: Dictionary = inputs["facility_state"]
	var _queued_by_player: Dictionary = inputs["queued_by_player"]
	var _player_ids: Array = inputs["player_ids"]
	var _phase: String = inputs["phase"]
	var _batch_number: int = inputs["batch_number"]
	var _match_id: String = inputs["match_id"]
	var _v075_ai_public_action_by_actor: Dictionary = inputs["ai_public_actions"]
	var _v075_ai_observation_count_by_actor: Dictionary = inputs["ai_observation_counts"]
	if _phase == "submission":
		return _v075_public_action_arrangement_projection(viewer_id, inputs)
	var canonical_value: Variant = snapshot.get("canonical_player_projection")
	var facility_value: Variant = (
		canonical_value.get("facility_contention")
		if canonical_value is Dictionary else null
	)
	if not (facility_value is Dictionary):
		return _v075_public_action_arrangement_projection(viewer_id, inputs)
	var canonical := canonical_value as Dictionary
	var facility := facility_value as Dictionary
	var child := _facility_state.get("facility_substate", {}) as Dictionary
	var narrow_queue_model: bool = facility.get("contract_id") == PublicActionBatchCore.PLAYER_QUEUE_READ_MODEL_ID
	if narrow_queue_model and not bool(PublicActionBatchCore.player_queue_read_model_validation_report(
		facility, _player_ids.size() * PublicActionBatchCore.MAX_ACTIONS_PER_PLAYER
	).get("valid", false)):
		return _v075_public_action_arrangement_projection(viewer_id, inputs)
	if (
		typeof(snapshot.get("viewer_id")) != TYPE_STRING
		or snapshot.get("viewer_id") != viewer_id
		or typeof(snapshot.get("phase")) != TYPE_STRING
		or snapshot.get("phase") != _phase
		or typeof(canonical.get("viewer_id")) != TYPE_STRING
		or canonical.get("viewer_id") != viewer_id
		or typeof(canonical.get("ruleset_id")) != TYPE_STRING
		or canonical.get("ruleset_id") != V075_RULESET_ID
		or typeof(facility.get("viewer_id")) != TYPE_STRING
		or facility.get("viewer_id") != viewer_id
		or typeof(facility.get("ruleset_id")) != TYPE_STRING
		or facility.get("ruleset_id") != V075_RULESET_ID
		or typeof(facility.get("contract_id")) != TYPE_STRING
		or facility.get("contract_id") != (PublicActionBatchCore.PLAYER_QUEUE_READ_MODEL_ID if narrow_queue_model else FacilityCore.PLAYER_PROJECTION_ID)
		or (narrow_queue_model and facility.get("status") != _facility_state.get("status"))
		or (not narrow_queue_model and (
			typeof(facility.get("mixed_action_batch_contract_id")) != TYPE_STRING
			or facility.get("mixed_action_batch_contract_id") != PublicActionBatchCore.CONTRACT_ID
			or facility.get("schema_version") != FacilityCore.SCHEMA_VERSION
			or facility.get("state_version") != FacilityCore.STATE_VERSION
		))
		or typeof(facility.get("batch_id")) != TYPE_STRING
		or facility.get("batch_id") != _facility_state.get("batch_id")
		or facility.get("batch_id") != str(inputs["batch_id"])
		or typeof(facility.get("state_revision")) != TYPE_INT
		or facility.get("state_revision") != _facility_state.get("revision")
		or typeof(facility.get("facility_substate_revision")) != TYPE_INT
		or facility.get("facility_substate_revision") != child.get("revision")
		or typeof(facility.get("resolution_cursor")) != TYPE_INT
		or facility.get("resolution_cursor") != (_facility_state.get("resolution_cursor") if narrow_queue_model else child.get("resolution_cursor"))
	):
		return _v075_public_action_arrangement_projection(viewer_id, inputs)
	var queue_value: Variant = facility.get("anonymous_global_queue")
	var authority_public_queue: Variant = _facility_state.get("anonymous_global_queue")
	if not (queue_value is Array) or not (authority_public_queue is Array):
		return _v075_public_action_arrangement_projection(viewer_id, inputs)
	var outer_cursor_value: Variant = _facility_state.get("resolution_cursor")
	var outer_authority_queue: Variant = _facility_state.get("authority_queue")
	if (
		typeof(outer_cursor_value) != TYPE_INT
		or not (outer_authority_queue is Array)
		or (outer_authority_queue as Array).size() != (queue_value as Array).size()
		or int(outer_cursor_value) < 0
		or int(outer_cursor_value) > (queue_value as Array).size()
	):
		return _v075_public_action_arrangement_projection(viewer_id, inputs)
	for entry_variant in queue_value as Array:
		if not (entry_variant is Dictionary):
			return _v075_public_action_arrangement_projection(viewer_id, inputs)
	for index in range((queue_value as Array).size()):
		var entry := (queue_value as Array)[index] as Dictionary
		if entry.get("resolution_status") != (
			"resolved" if index < int(outer_cursor_value) else "pending"
		):
			return _v075_public_action_arrangement_projection(viewer_id, inputs)
	if var_to_bytes(queue_value) != var_to_bytes(authority_public_queue):
		return _v075_public_action_arrangement_projection(viewer_id, inputs)
	if not narrow_queue_model:
		# PublicAction extends the native DTO after its seal is made. Restore only
		# the original native fields before checking that original native seal.
		var native_projection := {}
		for field in [
			"schema_version", "state_version", "ruleset_id", "contract_id",
			"viewer_id", "batch_id", "state_revision", "own_local_queue",
			"anonymous_public_queue", "public_facility_slots", "resolution_cursor",
			"complete_hidden_order_disclosed",
		]:
			if not facility.has(field):
				return _v075_public_action_arrangement_projection(viewer_id, inputs)
			native_projection[field] = facility[field]
		native_projection["ruleset_id"] = FacilityCore.RULESET_ID
		native_projection["state_revision"] = facility["facility_substate_revision"]
		var seal_value: Variant = facility.get("projection_fingerprint")
		if (
			not (seal_value is String)
			or not FacilityCore._fingerprint_valid(seal_value)
			or FacilityCore._fingerprint(native_projection) != seal_value
		):
			return _v075_public_action_arrangement_projection(viewer_id, inputs)
	# Only this closure's fresh actual producer result can supply the scalar.
	# A malformed/unknown source retains the ordinary independent getter.
	var same_call_track_value: Variant = canonical.get("unified_track")
	var same_call_track_facts: Variant = (same_call_track_value as Dictionary).get("public_facts") if same_call_track_value is Dictionary else null
	var same_call_scroll_sequence: Variant = (same_call_track_facts as Dictionary).get("scroll_sequence") if same_call_track_facts is Dictionary else null
	var same_call_track_valid: bool = (
		same_call_track_value is Dictionary
		and typeof((same_call_track_value as Dictionary).get("viewer_actor_id")) == TYPE_STRING
		and (same_call_track_value as Dictionary).get("viewer_actor_id") == viewer_id
		and (same_call_track_value as Dictionary).get("interface_id") == TRACK_CORE.PLAYER_INTERFACE_ID
		and typeof((same_call_track_value as Dictionary).get("source_revision")) == TYPE_INT
		and int((same_call_track_value as Dictionary).get("source_revision")) > 0
		and typeof((same_call_track_value as Dictionary).get("projection_fingerprint")) == TYPE_STRING
		and FacilityCore._fingerprint_valid((same_call_track_value as Dictionary).get("projection_fingerprint"))
		and typeof(same_call_scroll_sequence) == TYPE_INT
		and int(same_call_scroll_sequence) >= 0
	)
	var entries: Array = []
	var public_state := _facility_state
	var public_queue := (queue_value as Array).duplicate(true)
	var authority_queue := public_state.get("authority_queue", []) as Array
	var cursor := int(public_state.get("resolution_cursor", 0))
	for index in range(public_queue.size()):
		var public_entry := public_queue[index] as Dictionary
		var authority_entry := (
			authority_queue[index] as Dictionary
			if index < authority_queue.size()
			else {}
		)
		var action := authority_entry.get("action", {}) as Dictionary
		var actor_id := str(authority_entry.get("actor_id", ""))
		var local_owner: bool = actor_id == viewer_id
		var domain := str(public_entry.get(
			"action_domain",
			authority_entry.get("action_domain", "facility")
		))
		if domain != "facility" and not PublicDbgMonster.allows(action, true):
			continue
		var status := str(public_entry.get("resolution_status", "pending"))
		var lane := "history" if status == "resolved" else "queue"
		if status != "resolved" and index == cursor:
			lane = "active"
		elif status != "resolved" and index > cursor:
			lane = "next"
		var row := _v075_arrangement_entry_base(
			str(public_entry.get("anonymous_action_id", "")),
			lane,
			domain,
			index
		)
		row["owner_hint"] = "你" if local_owner else "匿名"
		row["seat_label"] = "你" if local_owner else "AI玩家 %d" % maxi(1, _player_ids.find(actor_id))
		row["card_face_mode"] = "face" if local_owner else "back"
		row["projection_role"] = "public_batch_card"
		row["authority_zone"] = "public_batch"
		row["public_batch_entry"] = true
		row["public_card_face_projection"] = true
		row["source_receipt"] = str(public_entry.get(
			"anonymous_action_id",
			"public.%06d" % index
		))
		row["presentation_correlation_id"] = (
			"public.card.%s" % str(
				authority_entry.get("action_id", "")
			).sha256_text().left(20)
		)
		row["source_anchor"] = "local_hand" if local_owner else "ai_seat_%02d" % maxi(1, _player_ids.find(actor_id))
		row["label"] = (
			_v075_arrangement_card_label(
				str(action.get("source_card_definition_id", "")),
				domain, inputs
			)
			if local_owner
			else _v075_arrangement_domain_label(domain)
		)
		row["viewer_owned"] = local_owner
		row["resolution_status"] = status
		if local_owner:
			row["card_instance_id"] = str(action.get("source_card_instance_id", ""))
			row["card_definition_id"] = str(
				action.get("source_card_definition_id", "")
			)
			row["detail"] = _v075_arrangement_target_detail(action)
		entries.append(row)
	# Public-safe AI receipts make a silent private/empty branch observable.  A
	# queued facility card is already represented above; PASS remains a feed row
	# and never pretends to be a card instance.
	for ai_row_variant in _v075_ai_public_action_by_actor.values():
		if not (ai_row_variant is Dictionary):
			continue
		var ai_row := ai_row_variant as Dictionary
		var ai_entry_id := "ai:%s" % str(ai_row.get("receipt_id", ""))
		var already_present := false
		for existing_variant in entries:
			if existing_variant is Dictionary and str((existing_variant as Dictionary).get("source_anchor", "")) == str(ai_row.get("source_anchor", "")):
				already_present = true
				break
		if already_present:
			continue
		# The authority marks a facility action as public_card before the frozen
		# batch projection is visible.  Preserve that public fact as a legal card
		# back if the queue snapshot is between edges; this is a presentation
		# consumer of the existing receipt, never a second queue or card owner.
		if bool(ai_row.get("public_card", false)):
			entries.append({
				"id": ai_entry_id,
				"resolution_id": -1,
				"lane": "queue",
				"kind": "public_card",
				"state": "QUEUED",
				"active": true,
				"action_domain": ai_row.get("action_domain", "facility"),
				"label": "一张匿名公开牌",
				"owner_hint": str(ai_row.get("actor_label", "匿名玩家")),
				"seat_label": str(ai_row.get("actor_label", "匿名玩家")),
				"card_face_mode": "back",
				"projection_role": "public_card_receipt",
				"authority_zone": "public_batch",
				"public_batch_entry": true,
				"public_card_face_projection": true,
				"source_receipt": str(ai_row.get("receipt_id", "")),
				"presentation_correlation_id": "public.card.%s" % str(
					ai_row.get("receipt_id", "")
				).sha256_text().left(20),
				"source_anchor": str(ai_row.get("source_anchor", "")),
				"detail": "匿名牌已进入公开排列 · 等待公开结算",
				"summary": "公开牌背",
				"tooltip": "%s：公开牌已进入排列。" % str(
					ai_row.get("actor_label", "匿名玩家")
				),
				"badges": ["PUBLIC", "QUEUED"],
				"accent": "#55d6bc",
			})
			continue
		# Private Direct Action and PASS remain visible only through Action Feed;
		# do not fabricate a card-table row for either branch.
		if str(ai_row.get("status", "")) != "PASS":
			continue
		continue
	var private_direct_action_entry_count := (
		_v075_private_direct_action_entry_count(entries)
	)
	return {
		"schema": "V076PublicActionArrangementProjectionV1",
		"ruleset_id": V075_RULESET_ID,
		"viewer_id": viewer_id,
		"batch_id": str(inputs["batch_id"]) if not _match_id.is_empty() else "",
		"phase": _phase,
		"revision": int(inputs["facility_revision"]),
		"entries": entries,
		"privacy_scope": "viewer_scoped_public_plus_own_submission",
		"hidden_order_disclosed": false,
		"actor_id_disclosed": false,
		"private_queue_disclosed": false,
		"private_direct_action_entry_count": private_direct_action_entry_count,
		"public_card_face_mode": "viewer_face_ai_card_back",
		"pending_public_card_instance_ids": (inputs["pending_public_card_instance_ids"] as Array).duplicate(true),
		"ai_public_action_receipts": _v075_ai_public_action_by_actor.values().duplicate(true),
		"ai_observation_count": _v075_ai_observation_count_by_actor.values().duplicate(true),
		"track_phase": _phase,
		"handoff_sequence": int(same_call_scroll_sequence) if same_call_track_valid else int(inputs["track_handoff_sequence"]),
	}


static func _v075_submission_asset_plan_with_available(
	actor_id: String,
	pending: Array,
	available: Dictionary,
	preview_cards_by_instance: Dictionary,
	inputs: Dictionary
) -> Dictionary:
	# A Dictionary is supplied only by the synchronous advisory preview below.
	# Commits, AI queues and deadline checks keep the live three-argument path.
	if not _v075_complete_asset_projection(available):
		return {"accepted": false, "reason_code": "submission_asset_authority_invalid"}
	var actions: Array = []
	var known_card_ids := {}
	for index in range(pending.size()):
		if not pending[index] is Dictionary:
			return {"accepted": false, "reason_code": "submission_card_identity_invalid"}
		var binding := pending[index] as Dictionary
		var card_id := str(binding.get("card_instance_id", ""))
		if str(binding.get("action_domain", "")) == "commodity":
			var goods: Dictionary = binding.get("commodity_install_binding", {})
			if not bool(inputs["commodity_enabled"]) or not CommodityWire.closed(goods, ["owner_id", "card", "facility", "mode"]) \
					or goods.owner_id != actor_id or not (goods.card is Dictionary) or not (goods.facility is Dictionary) \
					or goods.mode not in ["production", "demand"] or known_card_ids.has(card_id) \
					or not bool(CommoditySourceAdapter.native_commodity_rows(actor_id, [goods.card]).get("accepted", false)) \
					or goods.card.instance_id != card_id or goods.card.commodity_id != binding.get("card_definition_id") \
					or not CommodityWire.closed(goods.facility, CommoditySourceAdapter.FACILITY_NATIVE_FIELDS):
				return {"accepted": false, "reason_code": "submission_commodity_identity_invalid"}
			known_card_ids[card_id] = true
			var goods_action_id := str(binding.get("action_id", ""))
			var goods_target := ASSET_BATCH_CORE.build_target_binding("binding.asset_preview.%s" % goods_action_id, [goods.facility.facility_id], maxi(1, int(inputs["batch_number"])))
			var goods_action := ASSET_BATCH_CORE.build_prebound_action(goods_action_id, "commodity_card", card_id, index, goods.card.commodity_id, goods_target, "commodity." + str(goods.mode), (inputs["commodity_zero_cost"] as Dictionary).duplicate(true), _zero_colors())
			if goods_action.is_empty():
				return {"accepted": false, "reason_code": "submission_commodity_cost_invalid"}
			actions.append(goods_action)
			continue
		var card := (
			((preview_cards_by_instance as Dictionary).get(
				card_id,
				{}
			) as Dictionary).duplicate(true)
			if preview_cards_by_instance is Dictionary
			else {}
		)
		if (
			card.is_empty()
			or card_id.is_empty()
			or known_card_ids.has(card_id)
			or str(card.get("instance_id", "")) != card_id
			or str(card.get("definition_id", ""))
				!= str(binding.get("card_definition_id", ""))
		):
			return {"accepted": false, "reason_code": "submission_card_identity_invalid"}
		known_card_ids[card_id] = true
		var primary_color := str(card.get("primary_color", ""))
		var primary_cost: Variant = card.get("primary_asset_cost")
		if primary_color not in COLORS or not primary_cost is int or int(primary_cost) < 0:
			return {"accepted": false, "reason_code": "submission_card_cost_invalid"}
		# Match both production _build_bound_actions implementations exactly:
		# V075 uses the instance's primary cost; legacy any/secondary metadata
		# does not participate in this accepted card-action contract.
		var cost := _zero_colors()
		cost["any"] = 0
		cost[primary_color] = int(primary_cost)
		var action_id := str(binding.get("action_id", ""))
		var target := ASSET_BATCH_CORE.build_target_binding(
			"binding.asset_preview.%s" % action_id,
			[card_id],
			maxi(1, int(inputs["batch_number"]))
		)
		var action := ASSET_BATCH_CORE.build_prebound_action(
			action_id,
			"normal_card",
			card_id,
			index,
			str(card.get("definition_id", "")),
			target,
			"submission.asset_preview",
			cost,
			_zero_colors()
		)
		if action.is_empty():
			return {"accepted": false, "reason_code": "submission_card_cost_invalid"}
		actions.append(action)
	# Reuse the existing authoritative full-queue reservation planner. The result
	# is never installed into _asset_state or the DBG by this preview.
	var plan := ASSET_BATCH_CORE._reservation_plan(actions, available)
	return {
		"accepted": bool(plan.get("affordable", false)),
		"reason_code": str(plan.get("reason_code", "full_queue_unaffordable")),
		"asset_actions": actions,
		"available_assets": available.duplicate(true),
	}

static func _v075_submission_asset_affordability_by_card(
	actor_id: String,
	snapshot_dbg_facts: Dictionary,
	inputs: Dictionary
) -> Dictionary:
	var result := {}
	var available: Dictionary = {}
	var available_loaded := false
	var facts := (
		snapshot_dbg_facts as Dictionary
		if snapshot_dbg_facts is Dictionary
		else snapshot_dbg_facts
	)
	var preview_cards := _v075_submission_preview_cards_by_instance(facts)
	var queue := ((inputs["queued_by_player"] as Dictionary).get(actor_id, []) as Array).duplicate(true)
	for card_variant in facts.get("hand", []) as Array:
		var card := card_variant as Dictionary
		# Production facility/monster card_play commits to this public queue.
		# Military cards use the separate private direct-action confirmation.
		if str((inputs["card_context"]["domain_by_type"] as Dictionary).get(str(card.get("card_type", "")), "")) not in ["facility", "monster"]:
			continue
		if not available_loaded:
			var asset_view := ASSET_BATCH_CORE.monster_skill_available_asset_view_with_context(inputs["asset_state"], actor_id, inputs["asset_context"])
			available = asset_view.get("own_available_assets", {}) as Dictionary
			available_loaded = true
		var card_id := str(card.get("instance_id", ""))
		var pending := queue.duplicate(true)
		pending.append({
			"action_id": "asset.preview.%s" % card_id,
			"card_instance_id": card_id,
			"card_definition_id": str(card.get("definition_id", "")),
		})
		var preview := _v075_submission_asset_plan_with_available(
			actor_id,
			pending,
			available,
			preview_cards,
			inputs
		)
		result[card_id] = {
			"accepted": bool(preview.get("accepted", false)),
			"reason_code": str(preview.get("reason_code", "submission_asset_preview_failed")),
		}
	return result

static func _v075_public_action_arrangement_projection(viewer_id: String, inputs: Dictionary) -> Dictionary:
	var _asset_state: Dictionary = inputs["asset_state"]
	var _facility_state: Dictionary = inputs["facility_state"]
	var _queued_by_player: Dictionary = inputs["queued_by_player"]
	var _player_ids: Array = inputs["player_ids"]
	var _phase: String = inputs["phase"]
	var _batch_number: int = inputs["batch_number"]
	var _match_id: String = inputs["match_id"]
	var _v075_ai_public_action_by_actor: Dictionary = inputs["ai_public_actions"]
	var _v075_ai_observation_count_by_actor: Dictionary = inputs["ai_observation_counts"]
	var entries: Array = []
	if _phase == "submission":
		# Match PublicActionBatchCore's authority queue: round-robin local
		# action index, then the existing fixed player order. This keeps the
		# pending presentation identical to the order that will be locked.
		for local_action_index in range(V075_AUTO_ACTION_LIMIT):
			for actor_id in _player_ids:
				var queue_variant: Variant = _queued_by_player.get(actor_id, [])
				if not (queue_variant is Array):
					continue
				var queue := queue_variant as Array
				if local_action_index >= queue.size():
					continue
				var binding_variant: Variant = queue[local_action_index]
				if not (binding_variant is Dictionary):
					continue
				var binding := binding_variant as Dictionary
				var action_id := str(binding.get("action_id", ""))
				if action_id.is_empty():
					continue
				var local_owner: bool = actor_id == viewer_id
				var domain := str(binding.get("action_domain", "facility"))
				# Only ordinary personal DBG Monster cards share this table.
				# Bound skills and private military commands remain excluded.
				if domain != "facility" and not PublicDbgMonster.allows(binding):
					continue
				var seat_index := _player_ids.find(actor_id)
				var row := _v075_arrangement_entry_base(
					"pending.%s" % action_id.sha256_text().left(16),
					"pending",
					domain,
					-1
				)
				row["owner_hint"] = "你" if local_owner else "匿名"
				row["seat_label"] = "你" if local_owner else "AI玩家 %d" % maxi(1, seat_index)
				row["card_face_mode"] = "face" if local_owner else "back"
				row["projection_role"] = "public_pending_card"
				row["authority_zone"] = "pending_public_submission"
				row["public_batch_entry"] = true
				row["public_card_face_projection"] = true
				row["source_receipt"] = "queue.%s" % action_id.sha256_text().left(16)
				row["presentation_correlation_id"] = (
					"public.card.%s" % action_id.sha256_text().left(20)
				)
				row["source_anchor"] = "local_hand" if local_owner else "ai_seat_%02d" % maxi(1, seat_index)
				row["label"] = (
					_v075_arrangement_card_label(
						str(binding.get("card_definition_id", "")),
						domain, inputs
					)
					if local_owner
					else "匿名行动"
				)
				row["viewer_owned"] = local_owner
				if local_owner:
					row["card_instance_id"] = str(binding.get("card_instance_id", ""))
					row["card_definition_id"] = str(
						binding.get("card_definition_id", "")
					)
					row["detail"] = _v075_arrangement_target_detail(binding)
				entries.append(row)
		# Keep the authority's player/queue order. Presentation hashes are
		# correlation identities only and must never reorder the public batch.
	else:
		var public_state := _facility_state
		var public_projection := PublicActionBatchCore.public_projection_with_context(
			public_state, inputs["facility_context"]
		)
		var public_queue := public_projection.get(
			"anonymous_global_queue",
			[]
		) as Array
		var authority_queue := public_state.get("authority_queue", []) as Array
		var cursor := int(public_state.get("resolution_cursor", 0))
		for index in range(public_queue.size()):
			var public_entry := public_queue[index] as Dictionary
			var authority_entry := (
				authority_queue[index] as Dictionary
				if index < authority_queue.size()
				else {}
			)
			var action := authority_entry.get("action", {}) as Dictionary
			var actor_id := str(authority_entry.get("actor_id", ""))
			var local_owner: bool = actor_id == viewer_id
			var domain := str(public_entry.get(
				"action_domain",
				authority_entry.get("action_domain", "facility")
			))
			if domain != "facility" and not PublicDbgMonster.allows(action, true):
				continue
			var status := str(public_entry.get("resolution_status", "pending"))
			var lane := "history" if status == "resolved" else "queue"
			if status != "resolved" and index == cursor:
				lane = "active"
			elif status != "resolved" and index > cursor:
				lane = "next"
			var row := _v075_arrangement_entry_base(
				str(public_entry.get("anonymous_action_id", "")),
				lane,
				domain,
				index
			)
			row["owner_hint"] = "你" if local_owner else "匿名"
			row["seat_label"] = "你" if local_owner else "AI玩家 %d" % maxi(1, _player_ids.find(actor_id))
			row["card_face_mode"] = "face" if local_owner else "back"
			row["projection_role"] = "public_batch_card"
			row["authority_zone"] = "public_batch"
			row["public_batch_entry"] = true
			row["public_card_face_projection"] = true
			row["source_receipt"] = str(public_entry.get(
				"anonymous_action_id",
				"public.%06d" % index
			))
			row["presentation_correlation_id"] = (
				"public.card.%s" % str(
					authority_entry.get("action_id", "")
				).sha256_text().left(20)
			)
			row["source_anchor"] = "local_hand" if local_owner else "ai_seat_%02d" % maxi(1, _player_ids.find(actor_id))
			row["label"] = (
				_v075_arrangement_card_label(
					str(action.get("source_card_definition_id", "")),
					domain, inputs
				)
				if local_owner
				else _v075_arrangement_domain_label(domain)
			)
			row["viewer_owned"] = local_owner
			row["resolution_status"] = status
			if local_owner:
				row["card_instance_id"] = str(action.get("source_card_instance_id", ""))
				row["card_definition_id"] = str(
					action.get("source_card_definition_id", "")
				)
				row["detail"] = _v075_arrangement_target_detail(action)
			entries.append(row)
	# Public-safe AI receipts make a silent private/empty branch observable.  A
	# queued facility card is already represented above; PASS remains a feed row
	# and never pretends to be a card instance.
	for ai_row_variant in _v075_ai_public_action_by_actor.values():
		if not (ai_row_variant is Dictionary):
			continue
		var ai_row := ai_row_variant as Dictionary
		var ai_entry_id := "ai:%s" % str(ai_row.get("receipt_id", ""))
		var already_present := false
		for existing_variant in entries:
			if existing_variant is Dictionary and str((existing_variant as Dictionary).get("source_anchor", "")) == str(ai_row.get("source_anchor", "")):
				already_present = true
				break
		if already_present:
			continue
		# The authority marks a facility action as public_card before the frozen
		# batch projection is visible.  Preserve that public fact as a legal card
		# back if the queue snapshot is between edges; this is a presentation
		# consumer of the existing receipt, never a second queue or card owner.
		if bool(ai_row.get("public_card", false)):
			entries.append({
				"id": ai_entry_id,
				"resolution_id": -1,
				"lane": "queue",
				"kind": "public_card",
				"state": "QUEUED",
				"active": true,
				"action_domain": ai_row.get("action_domain", "facility"),
				"label": "一张匿名公开牌",
				"owner_hint": str(ai_row.get("actor_label", "匿名玩家")),
				"seat_label": str(ai_row.get("actor_label", "匿名玩家")),
				"card_face_mode": "back",
				"projection_role": "public_card_receipt",
				"authority_zone": "public_batch",
				"public_batch_entry": true,
				"public_card_face_projection": true,
				"source_receipt": str(ai_row.get("receipt_id", "")),
				"presentation_correlation_id": "public.card.%s" % str(
					ai_row.get("receipt_id", "")
				).sha256_text().left(20),
				"source_anchor": str(ai_row.get("source_anchor", "")),
				"detail": "匿名牌已进入公开排列 · 等待公开结算",
				"summary": "公开牌背",
				"tooltip": "%s：公开牌已进入排列。" % str(
					ai_row.get("actor_label", "匿名玩家")
				),
				"badges": ["PUBLIC", "QUEUED"],
				"accent": "#55d6bc",
			})
			continue
		# Private Direct Action and PASS remain visible only through Action Feed;
		# do not fabricate a card-table row for either branch.
		if str(ai_row.get("status", "")) != "PASS":
			continue
		continue
	var private_direct_action_entry_count := (
		_v075_private_direct_action_entry_count(entries)
	)
	return {
		"schema": "V076PublicActionArrangementProjectionV1",
		"ruleset_id": V075_RULESET_ID,
		"viewer_id": viewer_id,
		"batch_id": str(inputs["batch_id"]) if not _match_id.is_empty() else "",
		"phase": _phase,
		"revision": int(inputs["facility_revision"]),
		"entries": entries,
		"privacy_scope": "viewer_scoped_public_plus_own_submission",
		"hidden_order_disclosed": false,
		"actor_id_disclosed": false,
		"private_queue_disclosed": false,
		"private_direct_action_entry_count": private_direct_action_entry_count,
		"public_card_face_mode": "viewer_face_ai_card_back",
		"pending_public_card_instance_ids": (inputs["pending_public_card_instance_ids"] as Array).duplicate(true),
		"ai_public_action_receipts": _v075_ai_public_action_by_actor.values().duplicate(true),
		"ai_observation_count": _v075_ai_observation_count_by_actor.values().duplicate(true),
		"track_phase": _phase,
		"handoff_sequence": int(inputs["track_handoff_sequence"]),
	}

static func _v075_submission_preview_cards_by_instance(facts: Dictionary) -> Dictionary:
	# Match _card_for_queued_action's first-match order without another DBG
	# projection. This map never survives this synchronous read-only preview.
	var result: Dictionary = {}
	for zone_name in ["committed_escrow", "hand"]:
		for card_variant in facts.get(zone_name, []) as Array:
			var card := card_variant as Dictionary
			var card_id := str(card.get("instance_id", ""))
			if not result.has(card_id):
				result[card_id] = card.duplicate(true)
	return result

static func _v075_complete_asset_projection(available: Dictionary) -> bool:
	for color_id in COLORS:
		if not available.has(color_id):
			return false
		var value: Variant = available.get(color_id)
		if typeof(value) != TYPE_INT or int(value) < 0:
			return false
	return true

static func _v075_private_direct_action_entry_count(entries: Array) -> int:
	var count := 0
	for entry_variant in entries:
		if not (entry_variant is Dictionary):
			continue
		var entry := entry_variant as Dictionary
		# A public PASS receipt may retain the failed action domain for a
		# diagnostic reason, but it is not a private card entry.  Count only an
		# actual projected private-action row so this field cannot be a hardcoded
		# zero if a future projection path leaks one.
		if (
			str(entry.get("projection_role", "")) == "public_pass_receipt"
			or str(entry.get("state", "")).to_upper() == "PASS"
			or str(entry.get("kind", "")).to_lower() == "pass"
		):
			continue
		var domain := str(entry.get("action_domain", ""))
		var private_projection := (
			str(entry.get("projection_role", "")).begins_with("private_")
			or str(entry.get("authority_zone", "")).begins_with("pending_private")
			or bool(entry.get("private_direct_action", false))
		)
		if (domain == "monster" and not PublicDbgMonster.row(entry)) or domain in ["military", "direct_attack", "private_direct_action"] or private_projection:
			count += 1
	return count

static func _v075_arrangement_entry_base(
	entry_id: String,
	lane: String,
	domain: String,
	resolution_id: int
) -> Dictionary:
	var status := "等待提交"
	if lane == "active":
		status = "正在结算"
	elif lane == "history":
		status = "已结算"
	elif lane == "next":
		status = "即将结算"
	return {
		"id": entry_id,
		"anonymous_action_id": entry_id,
		"resolution_id": resolution_id,
		"lane": lane,
		"kind": lane,
		"state": status,
		"active": lane == "active",
		"action_domain": domain,
		"label": _v075_arrangement_domain_label(domain),
		"owner_hint": "匿名",
		"detail": status,
		"accent": _v075_arrangement_domain_accent(domain),
		"badges": [domain.to_upper(), status],
		"tooltip": "公开排列 · %s" % status,
	}

static func _v075_arrangement_domain_label(domain: String) -> String:
	return {
		"facility": "设施行动",
		"monster": "怪兽行动",
		"military": "军队行动",
	}.get(domain, "公开行动") as String

static func _v075_arrangement_card_label(
	definition_id: String,
	domain: String,
	inputs: Dictionary
) -> String:
	var definition := (inputs["card_context"]["definition_by_id"] as Dictionary).get(definition_id, {}) as Dictionary
	if definition.is_empty():
		return _v075_arrangement_domain_label(domain)
	var card_type := str(definition.get("card_type", ""))
	var color := str(definition.get("primary_color", ""))
	var rank := int(definition.get("level", 1))
	return "%s · %s · L%d" % [card_type, color, rank]

static func _v075_arrangement_target_detail(binding: Dictionary) -> String:
	var region := str(binding.get("target_region_id", ""))
	if not region.is_empty():
		return "目标：%s" % region
	var monster := str(binding.get(
		"target_monster_source_instance_id",
		binding.get("target_source_instance_id", "")
	))
	return "目标：已预绑定怪兽" if not monster.is_empty() else "已预绑定目标"

static func _v075_arrangement_domain_accent(domain: String) -> String:
	return {
		"facility": "#55d6bc",
		"monster": "#e48c78",
		"military": "#7bb8ff",
	}.get(domain, "#74d9c6") as String

static func _zero_colors() -> Dictionary:
	return {
		"life": 0,
		"energy": 0,
		"industry": 0,
		"technology": 0,
		"commerce": 0,
		"shipping": 0,
	}
