extends RefCounted

# Test-only helper. Local human evidence and normal rendered pointer actions.
# No Owner gameplay call, new state/resources, full debug or per-frame journal scan.
# Stage/parse under Root's authority; this E file has not been run.
const Definitions := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const DBG := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const COLORS := ["life", "energy", "industry", "technology", "commerce", "shipping"]
const OWN_INTENTS := ["track.acquire", "card.queue", "commodity.queue", "submission.lock", "combat.military_mission.select"]
var driver: Object
var flow: Node
var screen: Control
var owner: Node
var actor := ""
var events: Array[Dictionary] = []
var intents: Dictionary = {}
var actions: Dictionary = {}
var results: Dictionary = {}
var _last_hand: Array[String] = []
var _expense_by_receipt: Dictionary = {}
var _cash_by_transaction: Dictionary = {}
var _economy_attempts: Dictionary = {}
const STARTER_CONFIRM_MAX_CALLS := 3
var _starter_confirm_records: Dictionary = {}
var _economy_product := ""
var _economy_preferred_monster_color := ""
var _economy_queued_modes: Dictionary = {}
var _complete_chain_count := 0
var _read_total_usec := 0
var _read_max_usec := 0


func bind(actual_driver: Object) -> bool:
	driver = actual_driver
	flow = driver.get("_flow") as Node
	screen = driver.get("_screen") as Control
	owner = driver.get("_runtime") as Node
	if not is_instance_valid(flow) or not is_instance_valid(screen) or not is_instance_valid(owner):
		return false
	actor = str(owner.call("local_player_id"))
	if actor.is_empty():
		return false
	for pair in [[flow, "receipt_ready", "_on_application"], [flow, "owner_private_receipt_ready", "_on_private_ack"], [flow, "deck_lifecycle_presentation_receipt_ready", "_on_lifecycle"], [flow, "track_presentation_receipt_ready", "_on_track"], [flow, "public_resolution_ready", "_on_resolution"], [screen, "application_intent_requested", "_on_intent"]]:
		var node: Object = pair[0]
		var callback := Callable(self, str(pair[2]))
		if node.has_signal(str(pair[1])) and not node.is_connected(str(pair[1]), callback):
			node.connect(str(pair[1]), callback)
	_last_hand = _own_hand()
	return true


func _boundary() -> Dictionary:
	var kernel: Node = flow.get("_v076_kernel") as Node
	var clock: Dictionary = kernel.call("world_phase_snapshot") as Dictionary if is_instance_valid(kernel) else {}
	var publication: Dictionary = flow.call("projection_publication_snapshot") as Dictionary
	return {"wall_msec": Time.get_ticks_msec(), "process_frame": Engine.get_process_frames(), "current_tick": int(clock.get("current_tick", -1)), "world_phase_valid": bool(clock.get("valid", false)), "consumer_active": bool(kernel.get("_tick_consumer_active")) if is_instance_valid(kernel) else true, "consumer_pending": bool(kernel.get("_tick_consumer_pending")) if is_instance_valid(kernel) else true, "consumer_acknowledged": bool(kernel.get("_tick_consumer_acknowledged")) if is_instance_valid(kernel) else false, "consumer_failure": str(kernel.get("_world_consumer_failure")) if is_instance_valid(kernel) else "missing_kernel", "flow_pending_tick": int(flow.get("_v076_ai_pending_tick")), "publication": publication}


func _edge(channel: String, value: Dictionary) -> Dictionary:
	var row := {"sequence": events.size(), "channel": channel, "observer_player_id": actor, "match_id": str(owner.get("_match_id")), "payload": value.duplicate(true), "boundary": _boundary()}
	events.append(row)
	return row


func record_post_ack_boundary(purpose: String) -> void:
	# Call after Root's card/button feedback await, outside the receipt callback.
	# The callback boundary is retained even when its Tick/FIFO is still active.
	var boundary := _boundary()
	if not _intake_ack_ready(boundary) or not (screen.get("_v076_buffered_action_context_by_intent") as Dictionary).is_empty():
		return
	var intent_ids: Array[String] = []
	for row in events:
		var payload: Dictionary = row.get("payload", {}) as Dictionary
		if str(row.get("channel", "")) == "application_receipts" and payload.has("accepted") and not row.has("post_ack_boundary"):
			row["post_ack_boundary"] = boundary.duplicate(true)
			row["post_ack_purpose"] = purpose
			intent_ids.append(str(payload.get("intent_id", "")))
	_edge("post_official_ack_and_publication", {"purpose": purpose, "intent_ids": intent_ids, "observed_acked_tick": int(boundary.get("current_tick", -1)), "native_last_acked_tick_claimed": false})
	finish_gate()


func _on_intent(intent: Dictionary) -> void:
	if str(intent.get("intent_kind", "")) not in OWN_INTENTS:
		return
	# Bootstrap may already have synchronously emitted its receipt before this
	# observer sees the intent. Join by original ID, never callback order alone.
	intents[str(intent.get("intent_id", ""))] = _edge("own_ui_intent", intent)


func _on_application(receipt: Dictionary) -> void:
	if str(receipt.get("intent_kind", "")) not in OWN_INTENTS:
		return
	var row := _edge("application_receipts", receipt)
	if receipt.has("accepted") and bool(receipt.get("accepted", false)) and str(receipt.get("intent_kind", "")) == "card.queue":
		var binding: Dictionary = receipt.get("binding", {}) as Dictionary
		var action_id := str(binding.get("action_id", ""))
		if not action_id.is_empty():
			var player: Dictionary = (_asset_state().get("players", {}) as Dictionary).get(actor, {}) as Dictionary
			actions[action_id] = {"queue_ack": row, "binding": binding.duplicate(true), "reserved_cost": ((player.get("reservations", {}) as Dictionary).get(action_id, {}) as Dictionary).duplicate(true)}
	if receipt.has("accepted") and receipt.get("accepted") == true and str(receipt.get("intent_kind", "")) == "commodity.queue":
		var binding: Dictionary = receipt.get("binding", {}) as Dictionary
		_economy_queued_modes["%s:%s:%s" % [str(binding.get("target_region_id", "")), str(binding.get("commodity_id", "")), str(binding.get("commodity_mode", ""))]] = true
	_capture_results()


func _on_private_ack(receipt: Dictionary) -> void:
	if str(receipt.get("owner_player_id", "")) == actor:
		# Military receipt_id is the original intent_id. This is an ACK only;
		# it cannot satisfy deployment/attack completion or payment gates.
		_edge("owner_private_application_receipts", receipt)


func _on_track(receipt: Dictionary) -> void:
	# The generic track DTO is public/anonymous. Retain no speculative owner link.
	if str(receipt.get("owner_player_id", "")) == actor:
		_edge("own_track_receipt", receipt)


func _own_dbg() -> Object:
	return (owner.get("_dbg_by_player") as Dictionary).get(actor) as Object


func _own_hand() -> Array[String]:
	var ids: Array[String] = []
	var core := _own_dbg()
	if core == null:
		return ids
	for value in (core.get("_state") as Dictionary).get("hand", []) as Array:
		if value is Dictionary:
			ids.append(str((value as Dictionary).get("instance_id", "")))
	return ids


func _on_lifecycle(receipt: Dictionary) -> void:
	if str(receipt.get("owner_player_id", "")) != actor or receipt.get("accepted") != true or receipt.get("current_player_authorized") != true or str(receipt.get("receipt_scope", "")) != "owner_private":
		return
	var started := Time.get_ticks_usec()
	var row := _edge("own_card_lifecycle", receipt)
	var request_id := str(receipt.get("source_authority_receipt_id", ""))
	# These are presentation callback observations only. Coalesced FIFO may
	# publish CARD_DISCARD after native refill, so this is never a draw delta.
	row["previous_published_edge_hand_ids"] = _last_hand.duplicate()
	row["callback_latest_hand_ids"] = _own_hand()
	_last_hand = row["callback_latest_hand_ids"] as Array[String]
	if str(receipt.get("event_kind", "")) == "CARD_ACQUIRE":
		# Already-authorized own acquisition facts only; no rival/private query.
		var projection: Dictionary = receipt.get("card_projection", {}) as Dictionary
		if _economy_preferred_monster_color.is_empty() and Definitions.card_domain(str(projection.get("card_type", ""))) == "monster" and str(projection.get("primary_color", "")) in COLORS:
			_economy_preferred_monster_color = str(projection.get("primary_color", ""))
		var track: Object = owner.get("_track_core") as Object
		var port: Object = owner.get("_track_port") as Object
		row["native_track_receipt"] = track.call("authoritative_receipt_v1", request_id) as Dictionary
		row["native_port_receipts"] = []
		var cash: Object = (owner.get("_cash_by_player") as Dictionary).get(actor) as Object
		for value in (port.get("_transaction_receipts") as Dictionary).values():
			if not value is Dictionary or str((value as Dictionary).get("request_id", "")) != request_id:
				continue
			var transaction_id := str((value as Dictionary).get("transaction_id", ""))
			var native_port: Dictionary = port.call("receipt_v1", transaction_id) as Dictionary
			(row["native_port_receipts"] as Array).append(native_port)
			for commit_value in (cash.get("_commits") as Dictionary).values():
				if commit_value is Dictionary and str((commit_value as Dictionary).get("transaction_id", "")) == transaction_id:
					_cash_by_transaction[transaction_id] = {"commit": (commit_value as Dictionary).duplicate(true), "cash_quote": cash.call("normal_card_cash_quote_v1"), "amount_basis": "Native fixed cash quote plus successful one-time cash participant commit; commit has no amount field"}
	else:
		var dbg := _own_dbg()
		var native: Dictionary = ((dbg.get("_state") as Dictionary).get("receipt_journal", {}) as Dictionary).get(request_id, {}) as Dictionary
		row["native_dbg_receipt"] = native.duplicate(true)
		row["native_dbg_validation_error"] = DBG.validate_receipt(native) if not native.is_empty() else "missing_native_receipt"
	_capture_results()
	var elapsed := Time.get_ticks_usec() - started
	_read_total_usec += elapsed
	_read_max_usec = maxi(_read_max_usec, elapsed)
	if str(receipt.get("event_kind", "")) == "CARD_DISCARD":
		finish_gate()


func _asset_state() -> Dictionary:
	return owner.get("_asset_state") as Dictionary


func _on_resolution(_receipt: Dictionary) -> void:
	# Keep the public ID only. The own private CARD_DISCARD authors the join;
	# public anonymous_action_id is never reversed into a player/card identity.
	_edge("public_resolution", {"combat_receipt_id": str(_receipt.get("combat_receipt_id", "")), "receipt_id": str(_receipt.get("receipt_id", ""))})
	_capture_results()
	if not results.is_empty():
		finish_gate()


func _capture_results() -> void:
	if actions.is_empty():
		return
	var asset := _asset_state()
	var own: Dictionary = (asset.get("players", {}) as Dictionary).get(actor, {}) as Dictionary
	# card.queue creates DBG escrow only. The six-colour asset reservation is
	# authored later by the original submission.lock / lock_player_queue path.
	for action_id in actions:
		var known: Dictionary = actions[action_id] as Dictionary
		if not (known.get("reserved_cost", {}) as Dictionary).is_empty():
			continue
		var reservation: Dictionary = (own.get("reservations", {}) as Dictionary).get(action_id, {}) as Dictionary
		if reservation.size() != COLORS.size():
			continue
		var valid := true
		for color in COLORS:
			valid = valid and typeof(reservation.get(color)) == TYPE_INT and int(reservation.get(color, -1)) >= 0
		if valid:
			known["reserved_cost"] = reservation.duplicate(true)
			known["reservation_observed_boundary"] = _boundary()
	for value in asset.get("receipts", []) as Array:
		if not value is Dictionary:
			continue
		var receipt := value as Dictionary
		var action_id := str(receipt.get("action_id", ""))
		if actions.has(action_id) and str(receipt.get("actor_id", "")) == actor and str(receipt.get("operation_id", "")) == "settle_next_action" and receipt.get("accepted") == true and str(receipt.get("outcome_id", "")) == "success" and receipt.get("asset_refund_applied") == false:
			var receipt_id := str(receipt.get("receipt_id", ""))
			if not _expense_by_receipt.has(receipt_id):
				_expense_by_receipt[receipt_id] = {"receipt": receipt.duplicate(true), "reservation": (actions[action_id] as Dictionary).get("reserved_cost", {}), "action_result": ((own.get("action_results", {}) as Dictionary).get(action_id, {}) as Dictionary).duplicate(true), "amount_basis": "Authority reservation map consumed by settle_next_action; reservation is not a second expense"}
	var combat: Node = owner.get("_combat_owner") as Node
	var state: Dictionary = combat.get("_monster_state") as Dictionary if is_instance_valid(combat) else {}
	for value in (state.get("processed_cards", {}) as Dictionary).values():
		if not value is Dictionary:
			continue
		var receipt := value as Dictionary
		if str(receipt.get("owner_player_id", "")) != actor or receipt.get("accepted") != true or str(receipt.get("monster_card_mode", "")) != "DEPLOY_NEW" or str(receipt.get("outcome_id", "")) != "monster_card_resolved" or receipt.get("exact_once") != true:
			continue
		var card_id := str(receipt.get("card_instance_id", ""))
		var source_id := str(receipt.get("source_instance_id", ""))
		var source: Dictionary = (state.get("sources", {}) as Dictionary).get(source_id, {}) as Dictionary
		if str(source.get("created_from_card_instance_id", "")) == card_id and str(source.get("owner_player_id", "")) == actor and str(source.get("status", "")) == "active" and int(source.get("hp", 0)) > 0:
			results[card_id] = {"receipt": receipt.duplicate(true), "source": source.duplicate(true), "observed_boundary": _boundary()}


func _official_acquire(source_id: String) -> Dictionary:
	for intent_id in intents:
		var original: Dictionary = (intents[intent_id] as Dictionary).get("payload", {}) as Dictionary
		if str(original.get("intent_kind", "")) != "track.acquire" or str((original.get("parameters", {}) as Dictionary).get("source_instance_id", "")) != source_id:
			continue
		for row in events:
			var payload: Dictionary = row.get("payload", {}) as Dictionary
			if str(row.get("channel", "")) == "application_receipts" and str(payload.get("intent_id", "")) == str(intent_id) and payload.has("accepted") and payload.get("accepted") == true:
				return row
	return {}


func finish_gate() -> Dictionary:
	_capture_results()
	var chains: Array[Dictionary] = []
	var failures: Array[String] = []
	for acquire in events:
		var card: Dictionary = acquire.get("payload", {}) as Dictionary
		if str(acquire.get("channel", "")) != "own_card_lifecycle" or str(card.get("event_kind", "")) != "CARD_ACQUIRE" or str(card.get("target_zone", "")) != "discard":
			continue
		var card_id := str(card.get("card_instance_id", ""))
		var acquire_ack := _official_acquire(str(card.get("source_track_instance_id", "")))
		var native_track: Dictionary = acquire.get("native_track_receipt", {}) as Dictionary
		if card_id.is_empty() or acquire_ack.is_empty() or str((card.get("card_projection", {}) as Dictionary).get("instance_id", "")) != card_id or native_track.get("accepted") != true or str(native_track.get("receipt_id", "")) != str(card.get("source_receipt_id", "")) or str(native_track.get("receipt_fingerprint", "")) != str(card.get("source_receipt_fingerprint", "")):
			continue
		var draw: Dictionary = {}
		var discard: Dictionary = {}
		for row in events:
			var payload: Dictionary = row.get("payload", {}) as Dictionary
			if str(row.get("channel", "")) != "own_card_lifecycle" or int(row.get("sequence", -1)) <= int(acquire.get("sequence", -1)):
				continue
			if str(payload.get("event_kind", "")) == "CARD_DRAW" and draw.is_empty():
				var matches := 0
				for projection in payload.get("drawn_card_projections", []) as Array:
					if projection is Dictionary and str((projection as Dictionary).get("instance_id", "")) == card_id:
						matches += 1
				var native: Dictionary = row.get("native_dbg_receipt", {}) as Dictionary
				# Owner authored projections from its real synchronous before/after
				# difference. A late observer must not recalculate that difference.
				if matches == 1 and native.get("success") == true and str(native.get("action_kind", "")) == "complete_batch" and int(native.get("refill_count", 0)) > 0 and str(row.get("native_dbg_validation_error", "")) == "" and str(native.get("request_id", "")) == str(payload.get("source_authority_receipt_id", "")) and str(native.get("receipt_fingerprint", "")) == str(payload.get("source_receipt_fingerprint", "")):
					draw = row
			if str(payload.get("event_kind", "")) == "CARD_DISCARD" and str(payload.get("card_instance_id", "")) == card_id and discard.is_empty() and not draw.is_empty():
				discard = row
		if draw.is_empty() or discard.is_empty() or not results.has(card_id):
			continue
		var discard_payload: Dictionary = discard.get("payload", {}) as Dictionary
		var played: Dictionary = discard.get("native_dbg_receipt", {}) as Dictionary
		var changed := played.get("changed_instance_ids", []) as Array
		if played.get("success") != true or str(played.get("action_kind", "")) != "play_card" or str(played.get("destination_zone", "")) != "discard" or changed != [card_id] or str(discard.get("native_dbg_validation_error", "")) != "" or str(played.get("request_id", "")) != str(discard_payload.get("source_authority_receipt_id", "")) or str(played.get("receipt_fingerprint", "")) != str(discard_payload.get("source_receipt_fingerprint", "")):
			continue
		var action_id := str(discard_payload.get("source_authority_receipt_id", "")).trim_prefix("intent.play.")
		if not actions.has(action_id):
			continue
		var action: Dictionary = actions[action_id] as Dictionary
		var ack: Dictionary = action.get("queue_ack", {}) as Dictionary
		var ack_payload: Dictionary = ack.get("payload", {}) as Dictionary
		var intent: Dictionary = (intents.get(str(ack_payload.get("intent_id", "")), {}) as Dictionary).get("payload", {}) as Dictionary
		if str((intent.get("parameters", {}) as Dictionary).get("card_instance_id", "")) != card_id or int(ack.get("sequence", -1)) <= int(draw.get("sequence", -1)) or int(discard.get("sequence", -1)) <= int(ack.get("sequence", -1)):
			continue
		var expenses: Array[Dictionary] = []
		for expense in _expense_by_receipt.values():
			if str(((expense as Dictionary).get("receipt", {}) as Dictionary).get("action_id", "")) == action_id:
				expenses.append(expense as Dictionary)
		var ports: Array = acquire.get("native_port_receipts", []) as Array
		var cash: Dictionary = {}
		for port in ports:
			var transaction_id := str((port as Dictionary).get("transaction_id", ""))
			var port_track: Dictionary = (port as Dictionary).get("track_receipt", {}) as Dictionary
			var cash_finalizes := 0
			for participant in (port as Dictionary).get("participant_commits", []) as Array:
				if participant is Dictionary and str((participant as Dictionary).get("participant_role", "")) == "cash" and int((participant as Dictionary).get("finalize_count", 0)) == 1:
					cash_finalizes += 1
			if (port as Dictionary).get("accepted") == true and (port as Dictionary).get("external_participants_finalized") == true and str(port_track.get("receipt_id", "")) == str(native_track.get("receipt_id", "")) and str(port_track.get("receipt_fingerprint", "")) == str(native_track.get("receipt_fingerprint", "")) and cash_finalizes == 1 and _cash_by_transaction.has(transaction_id):
				cash = _cash_by_transaction[transaction_id] as Dictionary
		var cash_commit: Dictionary = cash.get("commit", {}) as Dictionary
		var cash_quote: Dictionary = cash.get("cash_quote", {}) as Dictionary
		var reservation: Dictionary = action.get("reserved_cost", {}) as Dictionary
		var reservation_valid := reservation.size() == COLORS.size()
		var paid_asset_total := 0
		for color in COLORS:
			reservation_valid = reservation_valid and typeof(reservation.get(color)) == TYPE_INT and int(reservation.get(color, -1)) >= 0
			paid_asset_total += maxi(0, int(reservation.get(color, 0)))
		if expenses.size() != 1 or not reservation_valid or paid_asset_total <= 0 or cash_commit.get("accepted") != true or str(cash_commit.get("authority_id", "")) != "v073.fixed_purchase.%s" % actor or int(cash_quote.get("cash_price", -1)) != 1:
			continue
		var public_id := str(discard_payload.get("public_resolution_receipt_id", ""))
		var public_seen := false
		for row in events:
			var public_payload: Dictionary = row.get("payload", {}) as Dictionary
			if str(row.get("channel", "")) == "public_resolution" and public_id != "" and str(public_payload.get("combat_receipt_id", public_payload.get("receipt_id", ""))) == public_id:
				public_seen = true
		if not public_seen or str(((expenses[0] as Dictionary).get("action_result", {}) as Dictionary).get("outcome_id", "")) != "success":
			continue
		var queue_boundary: Dictionary = ack.get("post_ack_boundary", ack.get("boundary", {})) as Dictionary
		var purchase_boundary: Dictionary = acquire_ack.get("post_ack_boundary", acquire_ack.get("boundary", {})) as Dictionary
		if not _intake_ack_ready(queue_boundary) or not _intake_ack_ready(purchase_boundary):
			continue
		chains.append({"actor_id": actor, "card_instance_id": card_id, "action_id": action_id, "acquire": acquire, "acquire_application_ack": acquire_ack, "formal_dbg_draw": draw, "queue_application_ack": ack, "card_discard": discard, "cash_payment": cash, "asset_payment": expenses[0], "monster_deployment": results[card_id]})
	var final_boundary := _boundary()
	if chains.is_empty():
		failures.append("no complete same-human/same-card acquire-discard/DBG-draw/pay/DEPLOY_NEW chain")
	if not _intake_ack_ready(final_boundary):
		failures.append("finish before official consumer ACK and complete FIFO publication")
	_complete_chain_count = chains.size() if failures.is_empty() else 0
	return {"schema": "V076HumanChainObservationV1", "status": "PASS" if failures.is_empty() else "FAIL", "actor_id": actor, "complete_human_monster_chain_count": chains.size(), "effective_human_military_attack_chain_count": 0, "military_completion_claimed": false, "chains": chains, "application_receipts_and_original_intents": events, "unique_cash_expense_count": _cash_by_transaction.size(), "unique_settled_asset_expense_count": _expense_by_receipt.size(), "reserved_assets_counted_as_spend": false, "diagnostic_leaf_read_total_usec": _read_total_usec, "diagnostic_leaf_read_max_usec": _read_max_usec, "finish_boundary": final_boundary, "failures": failures, "world_state_written": false, "human_green": false, "visual_acceptance": false}


func _intake_ack_ready(boundary: Dictionary) -> bool:
	return bool(boundary.get("world_phase_valid", false)) and not bool(boundary.get("consumer_active", true)) and not bool(boundary.get("consumer_pending", true)) and bool(boundary.get("consumer_acknowledged", false)) and str(boundary.get("consumer_failure", "missing")) == "" and int(boundary.get("flow_pending_tick", -1)) == 0 and not bool((boundary.get("publication", {}) as Dictionary).get("pending", true)) and str((boundary.get("publication", {}) as Dictionary).get("fault_reason", "missing")) == ""


func has_completed_human_chain() -> bool:
	# Cached scalar: the existing loop may read this without a journal scan.
	return _complete_chain_count > 0


func next_economy_plan() -> Dictionary:
	# Existing monster route remains first. Caller uses this only when no legal
	# monster can be played; decisions read the current sanitized human view.
	var snapshot: Dictionary = screen.get("_v075_snapshot") as Dictionary
	var batch := int(owner.get("_batch_number"))
	var own_slots: Array[Dictionary] = []
	for value in (snapshot.get("map_player_projection", {}) as Dictionary).get("public_facility_slots", []) as Array:
		if value is Dictionary:
			var slot := value as Dictionary
			var public_owner := str(slot.get("owner_public_id", slot.get("owner_player_id", slot.get("owner_id", ""))))
			var occupied: bool = slot.get("occupied") == true if slot.has("occupied") else str(slot.get("occupancy", "")) == "occupied"
			if public_owner == actor and occupied:
				own_slots.append(slot)
	var factory: Dictionary = {}
	for slot in own_slots:
		if str(slot.get("facility_type", "")) == "factory":
			factory = slot
			break
	if not factory.is_empty():
		for slot in own_slots:
			if str(slot.get("facility_type", "")) == "market" and str(slot.get("region_id", "")) == str(factory.get("region_id", "")) and str(slot.get("industry_id", slot.get("primary_color", ""))) == str(factory.get("industry_id", factory.get("primary_color", ""))):
				# A full ordinary hand blocks the acquired Monster's formal refill.
				# Optional commodity/tab work cannot preempt a useful legal free play.
				if _needs_spare_starter_dbg_capacity(snapshot):
					var capacity_plan: Dictionary = _spare_free_starter_plan(snapshot, batch)
					if not capacity_plan.is_empty():
						return capacity_plan
				var commodity: Dictionary = _commodity_plan(snapshot, factory)
				if not commodity.is_empty():
					return commodity
				# Refill draws only to the hand limit. Normal useful Starter play
				# must create capacity for the purchased card's formal DBG draw.
				return _spare_free_starter_plan(snapshot, batch)
	var general: Button = driver.call("_visible_button", "GeneralHandTabButton") as Button
	if general != null and not general.button_pressed:
		return {"kind": "tab", "button": general}
	var rail := screen.find_child("HandRail", true, false) as Control
	for control in (rail.get_children() if rail != null else []):
		if not control is Control or not control.has_method("payload") or not bool(driver.call("_control_on_screen", control)):
			continue
		var payload: Dictionary = control.call("payload") as Dictionary
		var role := str(payload.get("card_type", ""))
		var card_id := str(payload.get("instance_id", ""))
		if role not in ["factory", "market"] or int(payload.get("primary_asset_cost", -1)) != 0 or not Definitions.is_starter_definition(str(payload.get("definition_id", ""))):
			continue
		if role != ("factory" if factory.is_empty() else "market"):
			continue
		for value in snapshot.get("legal_actions", []) as Array:
			if not value is Dictionary:
				continue
			var option := value as Dictionary
			if str(option.get("card_instance_id", "")) != card_id or str(option.get("action_domain", "facility")) != "facility" or str(option.get("facility_action_mode", "")) != "BUILD_NEW" or str(option.get("facility_type", "")) != role or str(option.get("industry_id", "")) != str(payload.get("primary_color", "")):
				continue
			if not factory.is_empty() and (str(option.get("target_region_id", "")) != str(factory.get("region_id", "")) or str(option.get("industry_id", "")) != str(factory.get("industry_id", factory.get("primary_color", "")))):
				continue
			var key := "%s:%s:%s" % [str(batch), card_id, str(option.get("target_slot_id", ""))]
			if not _economy_attempts.has(key):
				return {"kind": "free_starter", "key": key, "control": control, "payload": payload, "target": option.duplicate(true)}
	return {}


func _needs_spare_starter_dbg_capacity(snapshot: Dictionary) -> bool:
	if _complete_chain_count > 0:
		return false
	var personal: Dictionary = snapshot.get("personal_dbg", {}) as Dictionary
	var facts: Dictionary = personal.get("facts", {}) as Dictionary
	var hand: Array = facts.get("hand", []) as Array
	if str(personal.get("visibility_scope", "")) != "viewer_private" or hand.size() < DBG.HAND_LIMIT or typeof(facts.get("hand_count")) != TYPE_INT or int(facts.get("hand_count", -1)) != hand.size():
		return false
	# Own authorized lifecycle callbacks already passed the actor/privacy filter.
	# Observe only existing acquire/draw facts; no new query or legal conclusion.
	var undrawn: Dictionary = {}
	var match_id := str(owner.get("_match_id"))
	for row in events:
		if str(row.get("channel", "")) != "own_card_lifecycle" or str(row.get("match_id", "")) != match_id:
			continue
		var payload: Dictionary = row.get("payload", {}) as Dictionary
		var kind := str(payload.get("event_kind", ""))
		if kind == "CARD_ACQUIRE" and str(payload.get("source_zone", "")) == "track" and str(payload.get("target_zone", "")) == "discard":
			var card: Dictionary = payload.get("card_projection", {}) as Dictionary
			var card_id := str(payload.get("card_instance_id", ""))
			if not card_id.is_empty() and str(card.get("instance_id", "")) == card_id and Definitions.card_domain(str(card.get("card_type", ""))) == "monster":
				undrawn[card_id] = true
		elif kind == "CARD_DRAW":
			for card in payload.get("drawn_card_projections", []) as Array:
				if card is Dictionary:
					undrawn.erase(str((card as Dictionary).get("instance_id", "")))
	for card in hand:
		if card is Dictionary:
			undrawn.erase(str((card as Dictionary).get("instance_id", "")))
	for card in facts.get("discard", []) as Array:
		if card is Dictionary and undrawn.has(str((card as Dictionary).get("instance_id", ""))):
			return true
	return false


func _spare_free_starter_plan(snapshot: Dictionary, batch: int) -> Dictionary:
	# Called only after the original Monster route found no playable hand card,
	# an actual Factory/Market pair exists; full undrawn capacity has priority.
	# Preserve normal card play: current visible own card, free Starter catalog,
	# current published legal BUILD_NEW target, then existing pointer/Confirm.
	var general: Button = driver.call("_visible_button", "GeneralHandTabButton") as Button
	if general != null and not general.button_pressed:
		return {"kind": "tab", "button": general}
	var rail := screen.find_child("HandRail", true, false) as Control
	if rail == null:
		return {}
	# Prefer the actually acquired Monster's payment color. Markets must pair
	# with an existing visible own same-color Factory in their exact region.
	for preferred in [true, false]:
		if preferred and _economy_preferred_monster_color.is_empty():
			continue
		for role in ["factory", "market"]:
			for control in rail.get_children():
				if not control is Control or not control.has_method("payload") or not bool(driver.call("_control_on_screen", control)):
					continue
				var payload: Dictionary = control.call("payload") as Dictionary
				var color := str(payload.get("primary_color", ""))
				var card_id := str(payload.get("instance_id", ""))
				if (color == _economy_preferred_monster_color) != preferred or str(payload.get("card_type", "")) != role or int(payload.get("primary_asset_cost", -1)) != 0 or not Definitions.is_starter_definition(str(payload.get("definition_id", ""))):
					continue
				for value in snapshot.get("legal_actions", []) as Array:
					if not value is Dictionary:
						continue
					var option := value as Dictionary
					if str(option.get("card_instance_id", "")) != card_id or str(option.get("action_domain", "facility")) != "facility" or str(option.get("facility_action_mode", "")) != "BUILD_NEW" or str(option.get("facility_type", "")) != role or str(option.get("industry_id", "")) != color or int(option.get("asset_cost", -1)) != 0:
						continue
					var paired: bool = role != "market"
					for slot_value in (snapshot.get("map_player_projection", {}) as Dictionary).get("public_facility_slots", []) as Array:
						if not slot_value is Dictionary:
							continue
						var slot := slot_value as Dictionary
						var occupied: bool = slot.get("occupied") == true if slot.has("occupied") else str(slot.get("occupancy", "")) == "occupied"
						if occupied and str(slot.get("owner_id", "")) == actor and str(slot.get("facility_type", "")) == "factory" and str(slot.get("industry_id", "")) == color and str(slot.get("region_id", "")) == str(option.get("target_region_id", "")):
							paired = true
					if not paired:
						continue
					var key := "%s:%s:%s" % [str(batch), card_id, str(option.get("target_slot_id", ""))]
					if not _economy_attempts.has(key):
						return {"kind": "free_starter", "key": key, "control": control, "payload": payload, "target": option.duplicate(true), "policy": "normal_useful_spare_starter_for_formal_dbg_capacity", "preferred_monster_color": _economy_preferred_monster_color}
	return {}


func _commodity_plan(snapshot: Dictionary, factory: Dictionary) -> Dictionary:
	var region := str(factory.get("region_id", ""))
	var industry := str(factory.get("industry_id", factory.get("primary_color", "")))
	var batch := int(owner.get("_batch_number"))
	for value in snapshot.get("commodity_install_actions", []) as Array:
		if not value is Dictionary:
			continue
		var target := value as Dictionary
		var product := str(target.get("commodity_id", ""))
		var mode := str(target.get("commodity_mode", ""))
		if str(target.get("target_region_id", "")) != region or mode not in ["production", "demand"] or (not _economy_product.is_empty() and product != _economy_product):
			continue
		var costs: Dictionary = target.get("asset_cost", {}) as Dictionary
		var free := costs.size() == 7
		for amount in costs.values():
			free = free and typeof(amount) == TYPE_INT and int(amount) == 0
		var mode_key := "%s:%s:%s" % [region, product, mode]
		var attempt_key := "%s:%s:%s" % [str(batch), str(target.get("card_instance_id", "")), mode_key]
		if not free or _economy_attempts.has(attempt_key) or _economy_queued_modes.has(mode_key):
			continue
		var tab: Button = driver.call("_visible_button", "CommodityHandTabButton") as Button
		if tab != null and not tab.button_pressed:
			return {"kind": "tab", "button": tab}
		var rail := screen.find_child("HandRail", true, false) as Control
		for child in (rail.get_children() if rail != null else []):
			if child is Control and child.has_method("payload") and str((child.call("payload") as Dictionary).get("instance_id", "")) == str(target.get("card_instance_id", "")) and bool(driver.call("_control_on_screen", child)):
				_economy_product = product
				return {"kind": "commodity_install", "key": attempt_key, "control": child, "target": target.duplicate(true)}
	# Use only actual visible own claimable offers and their public machine SKU.
	# Acquisition into commodity_inventory is not recorded as asset income.
	var track := screen.find_child("TrackRail", true, false) as Control
	for child in (track.get_children() if track != null else []):
		if not child is Control or not child.has_method("payload") or not bool(driver.call("_control_on_screen", child)):
			continue
		var payload: Dictionary = child.call("payload") as Dictionary
		var product := str(payload.get("card_definition_id", payload.get("definition_id", "")))
		if str(payload.get("card_kind", "")) != "commodity_card" or payload.get("claimable") != true or (not _economy_product.is_empty() and product != _economy_product):
			continue
		var public_catalog: Dictionary = DBG.CARD_RUNTIME_CATALOG_V06.card_snapshot(product)
		var public_industry := str((public_catalog.get("machine", {}) as Dictionary).get("industry_id", ""))
		if public_industry != industry:
			continue
		var key := "%s:claim:%s" % [str(batch), str(payload.get("instance_id", ""))]
		if not _economy_attempts.has(key):
			_economy_product = product
			return {"kind": "commodity_claim", "key": key, "control": child, "public_source": payload.duplicate(true)}
	return {}


func execute_free_starter(plan: Dictionary) -> bool:
	if str(plan.get("kind", "")) == "tab":
		var clicked: bool = bool(await driver.call("_click_button", plan.get("button"), "human_economy_general_hand"))
		return _starter_branch(plan, "tab_pointer_return", {"pointer_dispatched": clicked}, clicked)
	if str(plan.get("kind", "")) == "commodity_claim":
		_economy_attempts[str(plan.get("key", ""))] = true
		await driver.call("_click_card_control", plan.get("control"), "human_economy_normal_visible_commodity_claim")
		return _starter_branch(plan, "commodity_claim_pointer_return", {}, true)
	if str(plan.get("kind", "")) == "commodity_install":
		var clicked: bool = await _execute_commodity(plan)
		return _starter_branch(plan, "commodity_install_pointer_return", {"pointer_dispatched": clicked}, clicked)
	if str(plan.get("kind", "")) != "free_starter":
		return _starter_branch(plan, "plan_kind_not_free_starter")
	var card_id := str((plan.get("payload", {}) as Dictionary).get("instance_id", ""))
	var expected: Dictionary = plan.get("target", {}) as Dictionary
	var card: Control = plan.get("control") as Control
	var target_snapshot: Dictionary = screen.get("_v075_snapshot") as Dictionary
	var target_lease := {"batch_number": int(target_snapshot.get("batch_number", -1)), "match_id": str(target_snapshot.get("match_id", "")), "viewer_id": str(target_snapshot.get("viewer_id", ""))}
	if card == null or not is_instance_valid(card) or not bool(driver.call("_control_on_screen", card)):
		return _starter_branch(plan, "source_control_not_live")
	await driver.call("_drag_hand_card", card)
	await driver.call("_frames", 2)
	if str(screen.get("_selected_card_id")) != card_id:
		return _starter_branch(plan, "drag_did_not_select_same_card")
	# A missing popup is not proof that a unique target was bound. Wait only
	# for the original GUI target button or the actual canonical binding.
	if not await _await_starter_target_reauthorization(card_id, expected, target_lease, true):
		return _starter_branch(plan, "original_target_gui_not_ready_after_drag", {"target_lease": target_lease})
	var fresh: Array[Dictionary] = []
	for value in (screen.get("_v075_snapshot") as Dictionary).get("legal_actions", []) as Array:
		if value is Dictionary and str((value as Dictionary).get("card_instance_id", "")) == card_id and str((value as Dictionary).get("action_domain", "facility")) == "facility":
			fresh.append(value as Dictionary)
	var index := -1
	for option_index in range(fresh.size()):
		if _same_starter_target(expected, fresh[option_index]):
			index = option_index
			break
	if index < 0:
		return _starter_branch(plan, "planned_target_not_currently_legal", {"fresh_options": fresh})
	var choices := screen.find_child("RegionPopupTargetChoices", true, false) as Control
	var popup_live: bool = choices != null and choices.is_visible_in_tree()
	var target_pressed_edge: Dictionary = {}
	var target_button_source: Array[Dictionary] = []
	# Actual facility options are flat Buttons. A unique legal option binds
	# directly in Screen._queue_selected_card_for_slot and shows no popup.
	if popup_live:
		var buttons := choices.get_children()
		var types: Array[String] = []
		for value in buttons:
			types.append(str(value.get_class()))
		if buttons.size() != fresh.size():
			return _starter_branch(plan, "facility_popup_option_count_mismatch", {"button_count": buttons.size(), "legal_count": fresh.size(), "child_types": types})
		var choose := buttons[index] as Button
		if choose == null or choose is OptionButton:
			return _starter_branch(plan, "facility_target_control_not_flat_button", {"child_types": types, "option_index": index})
		# Screen's native handler is already connected. Observe immediately after
		# it; later frame publication can overwrite adapter reason and UI text.
		target_button_source = _starter_bound_button_source(choose)
		var native_target_matches := false
		for source in target_button_source:
			var args: Array = source.get("bound_arguments", []) as Array
			if not args.is_empty() and args[0] is Dictionary and _same_starter_target(expected, args[0] as Dictionary):
				native_target_matches = true
		if not native_target_matches:
			return _starter_branch(plan, "visible_target_button_not_bound_to_original_target", {"target_button_source": target_button_source})
		var capture_pressed := func() -> void:
			target_pressed_edge.merge(_starter_target_diagnostic(expected, false), true)
		choose.pressed.connect(capture_pressed, Object.CONNECT_ONE_SHOT)
		var target_clicked: bool = bool(await driver.call("_click_button", choose, "human_economy_live_starter_target"))
		if is_instance_valid(choose) and choose.pressed.is_connected(capture_pressed):
			choose.pressed.disconnect(capture_pressed)
		if not target_clicked:
			return _starter_branch(plan, "facility_target_pointer_not_dispatched", {"option_index": index, "target_button_source": target_button_source, "target_pressed_edge": target_pressed_edge})
	else:
		_starter_branch(plan, "facility_popup_absent_check_direct_binding", {"legal_count": fresh.size(), "selected_option_index": index})
	# The driver's official ACK/FIFO await can return on process_frame before
	# Screen._process schedules its authorized target retry for that idle edge.
	if not await _await_starter_target_reauthorization(card_id, expected, target_lease, false):
		return _starter_branch(plan, "facility_target_reauthorization_not_ready", {"target_button_source": target_button_source, "target_pressed_edge": target_pressed_edge})
	if str(owner.get("_phase")) != "submission" or str(screen.get("_selected_card_id")) != card_id:
		return _starter_branch(plan, "selected_card_or_submission_lease_changed")
	var own_hand: Array = (((screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary).get("hand", []) as Array
	var still_owned := false
	for value in own_hand:
		if value is Dictionary and str((value as Dictionary).get("instance_id", "")) == card_id:
			still_owned = true
	if not still_owned:
		return _starter_branch(plan, "same_card_not_in_current_own_hand")
	var pending: Dictionary = screen.get("_pending_confirm_binding") as Dictionary
	# pending is a closed V074MapTargetBindingV1, not the legal option DTO.
	# Reuse the successful L1 entity/mode lease; the normal Confirm performs
	# complete canonical binding, affordability and target revalidation.
	if not _same_starter_target(expected, pending):
		return _starter_branch(plan, "canonical_binding_targets_different_entity_or_mode", {"target_button_source": target_button_source, "target_pressed_edge": target_pressed_edge})
	var latest_match := false
	for value in (screen.get("_v075_snapshot") as Dictionary).get("legal_actions", []) as Array:
		if value is Dictionary and str((value as Dictionary).get("card_instance_id", "")) == card_id and str((value as Dictionary).get("action_domain", "facility")) == "facility" and _same_starter_target(expected, value as Dictionary):
			latest_match = true
	if not latest_match:
		return _starter_branch(plan, "planned_target_changed_before_normal_confirm")
	var confirm: Button = driver.call("_visible_button", "CurrentActionConfirmButton") as Button
	if confirm == null:
		return _starter_branch(plan, "normal_confirm_control_not_live")
	return await _confirm_starter_same_target_with_ack(plan, card_id, expected, target_lease)


func _confirm_starter_same_target_with_ack(plan: Dictionary, card_id: String, expected: Dictionary, lease: Dictionary) -> bool:
	# Test-only: pointer delivery is not an accepted queue. One immutable card /
	# entity / mode commitment and one absolute 90s-and-original-match deadline.
	var key := str(plan.get("key", ""))
	if not _starter_confirm_records.has(key):
		_starter_confirm_records[key] = {
			"event_start": events.size(), "confirm_calls": 0, "pressed_signals": 0,
			"deadline_msec": mini(Time.get_ticks_msec() + 90000, int(driver.get("_deadline_msec"))),
			"binding": (screen.get("_pending_confirm_binding") as Dictionary).duplicate(true),
		}
	var record: Dictionary = _starter_confirm_records[key] as Dictionary
	var original_binding: Dictionary = record.get("binding", {}) as Dictionary
	var outcome: Dictionary = {}
	while Time.get_ticks_msec() < int(record.get("deadline_msec", 0)):
		# A final accepted ACK clears selection; inspect it before selection/hand.
		outcome = _starter_queue_outcome_since(int(record.get("event_start", 0)), card_id, original_binding)
		if bool(outcome.get("conflicting_intent", false)):
			return _starter_branch(plan, "starter_queue_intent_changed_original_commitment", _starter_confirm_summary(record, outcome))
		if bool(outcome.get("final", false)):
			if not bool(outcome.get("accepted", false)):
				return _starter_branch(plan, "starter_queue_original_intent_rejected", _starter_confirm_summary(record, outcome))
			if _starter_confirm_boundary_idle():
				_economy_attempts[key] = true
				return _starter_branch(plan, "starter_confirm_official_queue_accepted_ack", _starter_confirm_summary(record, outcome), true)
			await driver.call("_frames", 1)
			continue
		if bool(outcome.get("intent_seen", false)):
			# The original intent exists. Never resubmit it while waiting for ACK.
			await driver.call("_frames", 1)
			continue
		if int(record.get("confirm_calls", 0)) >= STARTER_CONFIRM_MAX_CALLS:
			return _starter_branch(plan, "starter_confirm_no_intent_bounded_calls_exhausted", _starter_confirm_summary(record, outcome))
		if not _starter_confirm_lease_same(card_id, lease):
			return _starter_branch(plan, "starter_confirm_card_or_batch_lease_changed", _starter_confirm_summary(record, outcome))
		if not _starter_confirm_boundary_idle():
			await driver.call("_frames", 1)
			continue
		if not await _await_starter_target_reauthorization(card_id, expected, lease, false):
			return _starter_branch(plan, "starter_confirm_original_binding_not_reauthorized", _starter_confirm_summary(record, outcome))
		if not _starter_confirm_original_target_still_legal(card_id, expected, original_binding):
			return _starter_branch(plan, "starter_confirm_original_entity_mode_or_revision_changed", _starter_confirm_summary(record, outcome))
		var confirm: Button = driver.call("_visible_button", "CurrentActionConfirmButton") as Button
		if confirm == null or confirm.disabled:
			await driver.call("_frames", 1)
			continue
		if Time.get_ticks_msec() >= int(record.get("deadline_msec", 0)):
			break
		var pressed_edge: Dictionary = {}
		var observe_pressed := func() -> void:
			pressed_edge.merge(_starter_confirm_scalar_state(), true)
			pressed_edge["after_native_confirm_handler"] = true
		confirm.pressed.connect(observe_pressed, Object.CONNECT_ONE_SHOT)
		record["confirm_calls"] = int(record.get("confirm_calls", 0)) + 1
		var previous_deadline := int(driver.get("_test_starter_ack_deadline_msec"))
		driver.set("_test_starter_ack_deadline_msec", int(record.get("deadline_msec", 0)))
		var clicked: bool = bool(await driver.call("_click_button", confirm, "human_economy_normal_zero_cost_starter_confirm"))
		driver.set("_test_starter_ack_deadline_msec", previous_deadline)
		if is_instance_valid(confirm) and confirm.pressed.is_connected(observe_pressed):
			confirm.pressed.disconnect(observe_pressed)
		if clicked:
			record["pressed_signals"] = int(record.get("pressed_signals", 0)) + 1
		outcome = _starter_queue_outcome_since(int(record.get("event_start", 0)), card_id, original_binding)
		var diagnostic := _starter_confirm_summary(record, outcome)
		diagnostic["pressed_signal_observed"] = clicked
		diagnostic["pressed_edge_scalars"] = pressed_edge
		diagnostic["after_input_scalars"] = _starter_confirm_scalar_state()
		_starter_branch(plan, "starter_confirm_pointer_requires_original_queue_ack", diagnostic)
	return _starter_branch(plan, "starter_confirm_shared_original_deadline_exhausted", _starter_confirm_summary(record, outcome))


func _starter_queue_outcome_since(event_start: int, card_id: String, original_binding: Dictionary) -> Dictionary:
	# Join only new own callbacks by the actual original intent ID. No authority
	# query, action reconstruction or new intent; the receipt may precede intent.
	var matching: Array[String] = []
	var conflict := false
	for index in range(event_start, events.size()):
		var row: Dictionary = events[index]
		var payload: Dictionary = row.get("payload", {}) as Dictionary
		if str(row.get("channel", "")) != "own_ui_intent" or str(payload.get("intent_kind", "")) != "card.queue":
			continue
		var parameters: Dictionary = payload.get("parameters", {}) as Dictionary
		if str(parameters.get("card_instance_id", "")) != card_id:
			continue
		var binding: Dictionary = parameters.get("target_binding", {}) as Dictionary
		if not bool(screen.call("_same_v076_facility_target_commitment", original_binding, binding)):
			conflict = true
			continue
		matching.append(str(payload.get("intent_id", "")))
	if matching.size() > 1:
		conflict = true
	var result := {"intent_seen": not matching.is_empty(), "conflicting_intent": conflict, "final": false, "accepted": false, "intent_id": matching[0] if matching.size() == 1 else "", "matching_intent_count": matching.size()}
	if matching.size() != 1:
		return result
	for index in range(event_start, events.size()):
		var row: Dictionary = events[index]
		var payload: Dictionary = row.get("payload", {}) as Dictionary
		if str(row.get("channel", "")) != "application_receipts" or str(payload.get("intent_kind", "")) != "card.queue" or str(payload.get("intent_id", "")) != matching[0] or not payload.has("accepted"):
			continue
		result["final"] = true
		result["accepted"] = payload.get("accepted") == true and str(payload.get("actor_id", "")) == actor
		result["receipt_sequence"] = int(row.get("sequence", -1))
		result["reason_code"] = str(payload.get("reason_code", ""))
		return result
	return result


func _starter_confirm_boundary_idle() -> bool:
	var kernel: Node = flow.get("_v076_kernel") as Node
	if not is_instance_valid(kernel) or bool(kernel.get("_tick_consumer_active")) or bool(kernel.get("_tick_consumer_pending")) or not bool(kernel.get("_tick_consumer_acknowledged")) or str(kernel.get("_world_consumer_failure")) != "":
		return false
	return int(flow.get("_v076_ai_pending_tick")) == 0 and not bool(flow.call("_v076_projection_barrier_active")) and (screen.get("_v076_buffered_action_context_by_intent") as Dictionary).is_empty() and not bool(screen.get("_action_submission_pending")) and (screen.get("_v076_facility_target_context") as Dictionary).is_empty() and not bool(screen.get("_v076_facility_target_resume_scheduled"))


func _starter_confirm_lease_same(card_id: String, lease: Dictionary) -> bool:
	var snapshot: Dictionary = screen.get("_v075_snapshot") as Dictionary
	return str(owner.get("_phase")) == "submission" and int(owner.get("_batch_number")) == int(lease.get("batch_number", -1)) and str(screen.get("_selected_card_id")) == card_id and str(screen.get("_current_action_mode")) == "card_play" and str(snapshot.get("phase", "")) == "submission" and int(snapshot.get("batch_number", -1)) == int(lease.get("batch_number", -1)) and str(snapshot.get("match_id", "")) == str(lease.get("match_id", "")) and str(snapshot.get("viewer_id", "")) == str(lease.get("viewer_id", ""))


func _starter_confirm_original_target_still_legal(card_id: String, expected: Dictionary, original_binding: Dictionary) -> bool:
	var pending: Dictionary = screen.get("_pending_confirm_binding") as Dictionary
	if not bool(screen.call("_same_v076_facility_target_commitment", original_binding, pending)):
		return false
	var snapshot: Dictionary = screen.get("_v075_snapshot") as Dictionary
	var still_owned := false
	for value in ((snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary).get("hand", []) as Array:
		if value is Dictionary and str((value as Dictionary).get("instance_id", "")) == card_id:
			still_owned = true
	if not still_owned:
		return false
	for value in snapshot.get("legal_actions", []) as Array:
		if value is Dictionary and _same_starter_target(expected, value as Dictionary) and bool(screen.call("_same_v076_facility_target_commitment", expected, value as Dictionary)):
			return true
	return false


func _starter_confirm_scalar_state() -> Dictionary:
	# Fixed fields only, at most two observations per bounded Confirm call.
	# These conditions report the actual edge; none is claimed as the cause.
	var kernel: Node = flow.get("_v076_kernel") as Node
	var reason: Label = screen.get("_current_action_reason") as Label
	var confirm: Button = driver.call("_visible_button", "CurrentActionConfirmButton") as Button
	var publication: Dictionary = flow.call("projection_publication_snapshot") as Dictionary
	return {"wall_msec": Time.get_ticks_msec(), "process_frame": Engine.get_process_frames(), "phase": str(owner.get("_phase")), "batch": int(owner.get("_batch_number")), "selected_card_id": str(screen.get("_selected_card_id")), "current_action_mode": str(screen.get("_current_action_mode")), "action_submission_pending": bool(screen.get("_action_submission_pending")), "facility_context_present": not (screen.get("_v076_facility_target_context") as Dictionary).is_empty(), "facility_resume_scheduled": bool(screen.get("_v076_facility_target_resume_scheduled")), "buffered_intent_count": (screen.get("_v076_buffered_action_context_by_intent") as Dictionary).size(), "flow_pending_tick": int(flow.get("_v076_ai_pending_tick")), "publication_pending": bool(publication.get("pending", false)), "publication_pending_event_count": int(publication.get("pending_event_count", -1)), "publication_fault": str(publication.get("fault_reason", "")), "consumer_active": bool(kernel.get("_tick_consumer_active")) if is_instance_valid(kernel) else true, "consumer_pending": bool(kernel.get("_tick_consumer_pending")) if is_instance_valid(kernel) else true, "consumer_acknowledged": bool(kernel.get("_tick_consumer_acknowledged")) if is_instance_valid(kernel) else false, "consumer_failure": str(kernel.get("_world_consumer_failure")) if is_instance_valid(kernel) else "missing", "confirm_live": is_instance_valid(confirm), "confirm_disabled": confirm.disabled if is_instance_valid(confirm) else true, "action_reason_text": reason.text.left(180) if is_instance_valid(reason) else "", "action_reason_visible": reason.visible if is_instance_valid(reason) else false, "own_event_count": events.size(), "own_intent_count": intents.size(), "test_capture_running": bool(driver.get("_capture_running")), "diagnostic_only_no_authority_query_or_cause_claim": true}


func _starter_confirm_summary(record: Dictionary, outcome: Dictionary) -> Dictionary:
	return {"confirm_calls": int(record.get("confirm_calls", 0)), "pressed_signals": int(record.get("pressed_signals", 0)), "max_confirm_calls": STARTER_CONFIRM_MAX_CALLS, "shared_deadline_msec": int(record.get("deadline_msec", 0)), "deadline_not_renewed": true, "original_intent_seen": bool(outcome.get("intent_seen", false)), "original_intent_id": str(outcome.get("intent_id", "")), "final_ack": bool(outcome.get("final", false)), "accepted_ack": bool(outcome.get("accepted", false)), "receipt_sequence": int(outcome.get("receipt_sequence", -1)), "ack_reason_code": str(outcome.get("reason_code", "")), "pointer_is_not_queue_success": true, "no_new_world_or_resource_state": true}


func _await_starter_target_reauthorization(card_id: String, expected: Dictionary, lease: Dictionary, allow_popup: bool) -> bool:
	# At most three extra render edges per existing GUI boundary. Idle alone
	# is not a canonical binding. Never resolve, bind, submit, retry input,
	# switch targets, or count this read as an accepted gameplay action.
	var ready := false
	var ready_surface := "NOT_READY"
	var waited_frames := 0
	for step in range(4):
		var snapshot: Dictionary = screen.get("_v075_snapshot") as Dictionary
		if str(screen.get("_selected_card_id")) != card_id or str(screen.get("_current_action_mode")) != "card_play":
			break
		if str(owner.get("_phase")) != "submission" or int(owner.get("_batch_number")) != int(lease.get("batch_number", -1)):
			break
		if str(snapshot.get("phase", "")) != "submission" or int(snapshot.get("batch_number", -1)) != int(lease.get("batch_number", -1)) or str(snapshot.get("match_id", "")) != str(lease.get("match_id", "")) or str(snapshot.get("viewer_id", "")) != str(lease.get("viewer_id", "")):
			break
		var context: Dictionary = screen.get("_v076_facility_target_context") as Dictionary
		var scheduled: bool = bool(screen.get("_v076_facility_target_resume_scheduled"))
		var idle: bool = context.is_empty() and not scheduled
		var pending: Dictionary = screen.get("_pending_confirm_binding") as Dictionary
		if idle and _same_starter_target(expected, pending):
			ready = true
			ready_surface = "original_canonical_binding"
			break
		if idle and allow_popup and _starter_popup_has_original_target(expected):
			ready = true
			ready_surface = "original_gui_target_button"
			break
		if step < 3:
			await driver.call("_frames", 1)
			waited_frames += 1
	var row := {"card_instance_id": card_id, "target_lease": lease.duplicate(true), "waited_frames": waited_frames, "max_extra_frames": 3, "allow_popup": allow_popup, "ready_surface": ready_surface, "target_gui_ready": ready, "screen_reauthorization_idle": (screen.get("_v076_facility_target_context") as Dictionary).is_empty() and not bool(screen.get("_v076_facility_target_resume_scheduled")), "wall_msec": Time.get_ticks_msec(), "process_frame": Engine.get_process_frames(), "context_present": not (screen.get("_v076_facility_target_context") as Dictionary).is_empty(), "resume_scheduled": bool(screen.get("_v076_facility_target_resume_scheduled")), "context_generation": int(screen.get("_v076_facility_target_generation")), "selected_card_id": str(screen.get("_selected_card_id")), "current_action_mode": str(screen.get("_current_action_mode")), "counts_as_gui_binding_or_success": false, "writes_authority": false}
	(driver.get("_input_trace") as Array).append({"kind": "human_starter_target_reauthorization_wait", "observation": row})
	print("V076_HUMAN_STARTER_TARGET_WAIT|" + JSON.stringify(row))
	return ready


func _starter_popup_has_original_target(expected: Dictionary) -> bool:
	var choices := screen.find_child("RegionPopupTargetChoices", true, false) as Control
	if choices == null or not choices.is_visible_in_tree():
		return false
	for value in choices.get_children():
		var button := value as Button
		if button == null or button is OptionButton or not button.is_visible_in_tree() or button.disabled:
			continue
		for connection in button.get_signal_connection_list("pressed"):
			if not connection is Dictionary:
				continue
			var callback: Callable = (connection as Dictionary).get("callable", Callable())
			if callback.get_object() != screen or str(callback.get_method()) != "_queue_option_binding":
				continue
			var args: Array = callback.get_bound_arguments()
			if not args.is_empty() and args[0] is Dictionary and _same_starter_target(expected, args[0] as Dictionary):
				return true
	return false

func _same_starter_target(expected: Dictionary, actual: Dictionary) -> bool:
	# Same keys as the existing successful L1 _loop_same_target contract.
	for key in ["card_instance_id", "target_region_id", "target_slot_id", "facility_type", "industry_id", "facility_action_mode", "monster_card_mode", "task_kind", "target_source_instance_id", "target_monster_source_instance_id"]:
		if expected.has(key) and expected.get(key) != actual.get(key):
			return false
	return not expected.is_empty()


func _starter_branch(plan: Dictionary, reason: String, context: Dictionary = {}, pointer_return: bool = false) -> bool:
	var row := {"reason": reason, "pointer_return": pointer_return, "kind": str(plan.get("kind", "")), "attempt_key": str(plan.get("key", "")), "wall_msec": Time.get_ticks_msec(), "batch": int(owner.get("_batch_number")), "phase": str(owner.get("_phase")), "card_instance_id": str((plan.get("payload", {}) as Dictionary).get("instance_id", "")), "expected_target": (plan.get("target", {}) as Dictionary).duplicate(true), "selected_card_id": str(screen.get("_selected_card_id")), "current_action_mode": str(screen.get("_current_action_mode")), "pending_confirm_binding": (screen.get("_pending_confirm_binding") as Dictionary).duplicate(true), "context": context.duplicate(true)}
	if str(plan.get("kind", "")) == "free_starter" and not pointer_return and reason != "facility_popup_absent_check_direct_binding":
		# This extra authorization read is failure-only evidence, never the GUI
		# binding, a submission, a receipt, or a success/payment proof.
		row["target_diagnostic"] = _starter_target_diagnostic(plan.get("target", {}) as Dictionary, reason == "canonical_binding_targets_different_entity_or_mode")
	(driver.get("_input_trace") as Array).append({"kind": "human_starter_economy_branch", "observation": row})
	print("V076_HUMAN_STARTER_BRANCH|" + JSON.stringify(row))
	return pointer_return

func _starter_bound_button_source(button: Button) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for value in button.get_signal_connection_list("pressed"):
		if not value is Dictionary:
			continue
		var callback: Callable = (value as Dictionary).get("callable", Callable())
		if str(callback.get_method()) != "_queue_option_binding":
			continue
		var args: Array = callback.get_bound_arguments()
		rows.append({"method": str(callback.get_method()), "bound_arguments": args.duplicate(true), "button_text": button.text})
	return rows


func _starter_target_diagnostic(expected: Dictionary, query_resolve: bool) -> Dictionary:
	var status: Control = screen.get("_action_status") as Control
	var reason: Control = screen.get("_current_action_reason") as Control
	var adapters: Dictionary = owner.get("_player_map_adapters") as Dictionary
	var adapter: RefCounted = adapters.get(actor) as RefCounted
	var row := {"wall_msec": Time.get_ticks_msec(), "process_frame": Engine.get_process_frames(), "selected_card_id": str(screen.get("_selected_card_id")), "current_action_mode": str(screen.get("_current_action_mode")), "pending_confirm_binding": (screen.get("_pending_confirm_binding") as Dictionary).duplicate(true), "action_status_text": str(status.get("text")) if is_instance_valid(status) else "", "current_action_reason_text": str(reason.get("text")) if is_instance_valid(reason) else "", "current_action_reason_visible": reason.is_visible_in_tree() if is_instance_valid(reason) else false, "boundary": _boundary(), "adapter_before_query": {"present": is_instance_valid(adapter), "last_reason_code": str(adapter.get("_last_reason_code")) if is_instance_valid(adapter) else "adapter_missing", "resolve_count": int(adapter.get("_resolve_count")) if is_instance_valid(adapter) else -1, "rejection_count": int(adapter.get("_rejection_count")) if is_instance_valid(adapter) else -1}, "query_performed": false, "writes_authority": false, "counts_as_gui_binding_or_success": false}
	var snapshot: Dictionary = screen.get("_v075_snapshot") as Dictionary
	row["screen_snapshot_lease"] = {"phase": str(snapshot.get("phase", "")), "batch_number": int(snapshot.get("batch_number", -1)), "match_id": str(snapshot.get("match_id", "")), "viewer_id": str(snapshot.get("viewer_id", ""))}
	row["drag_route_counts"] = {"manual_start": int(screen.get("_manual_drag_start_count")), "manual_drop": int(screen.get("_manual_drag_drop_count")), "manual_rejection": int(screen.get("_manual_drag_rejection_count")), "central_drop": int(screen.get("_central_card_drop_count")), "central_submission": int(screen.get("_central_card_drop_submission_count")), "central_rejection": int(screen.get("_central_card_drop_rejection_count"))}
	var choices := screen.find_child("RegionPopupTargetChoices", true, false) as Control
	row["facility_popup_visible"] = choices != null and choices.is_visible_in_tree()
	if query_resolve and is_instance_valid(flow) and flow.has_method("resolve_map_target") and not expected.is_empty():
		var args: Array[String] = [str(expected.get("card_instance_id", "")), str(expected.get("target_region_id", "")), str(expected.get("facility_type", "")), str(expected.get("industry_id", "")), str(expected.get("facility_action_mode", ""))]
		row["query_parameters"] = args
		row["query_performed"] = true
		row["read_only_resolve_result"] = (flow.call("resolve_map_target", args[0], args[1], args[2], args[3], args[4]) as Dictionary).duplicate(true)
		row["boundary_after_query"] = _boundary()
		row["adapter_after_query"] = {"present": is_instance_valid(adapter), "last_reason_code": str(adapter.get("_last_reason_code")) if is_instance_valid(adapter) else "adapter_missing", "resolve_count": int(adapter.get("_resolve_count")) if is_instance_valid(adapter) else -1, "rejection_count": int(adapter.get("_rejection_count")) if is_instance_valid(adapter) else -1}
	return row


func _execute_commodity(plan: Dictionary) -> bool:
	var expected: Dictionary = plan.get("target", {}) as Dictionary
	var control: Control = plan.get("control") as Control
	_economy_attempts[str(plan.get("key", ""))] = true
	var face := control.get_node_or_null("CardFace") as Control
	await driver.call("_click_card_control", face if face != null else control, "human_economy_select_owned_commodity_info")
	await driver.call("_frames", 2)
	if str((screen.get("_selected_commodity_item") as Dictionary).get("instance_id", "")) != str(expected.get("card_instance_id", "")) or str(screen.get("_current_action_mode")) != "commodity_info":
		return false
	var choices := screen.find_child("RegionPopupTargetChoices", true, false) as Control
	for row in (choices.get_children() if choices != null and choices.is_visible_in_tree() else []):
		var menu: OptionButton
		var choose: Button
		for child in row.get_children():
			if child is OptionButton:
				menu = child as OptionButton
			elif child is Button:
				choose = child as Button
		if menu == null or choose == null:
			continue
		for index in range(menu.item_count):
			if menu.get_item_metadata(index) != expected:
				continue
			if not await driver.call("_click_button", menu, "human_economy_owned_commodity_target_menu"):
				return false
			await driver.call("_normal_popup_select_index", menu.get_popup(), index)
			await driver.call("_frames", 2)
			if not await driver.call("_click_button", choose, "human_economy_owned_commodity_target_choice") or (screen.get("_pending_confirm_binding") as Dictionary) != expected:
				return false
			var fresh := (screen.get("_v075_snapshot") as Dictionary).get("commodity_install_actions", []) as Array
			var confirm: Button = driver.call("_visible_button", "CurrentActionConfirmButton") as Button
			if fresh.find(expected) < 0 or confirm == null:
				return false
			return bool(await driver.call("_click_button", confirm, "human_economy_normal_zero_cost_commodity_confirm"))
	return false
