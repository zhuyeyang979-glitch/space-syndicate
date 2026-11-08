extends RefCounted

## Narrow portable install-sidecar candidate. This is not a whole-run importer.
## Core/DBG save contracts and Owner queue/asset/public-batch domains are restored
## first into unpublished fresh objects, preserving the SAVED logical session ID.
## Call the original DBG bind_session / Facade.configure / Bridge.bind_session
## before stage. No issued checkpoint or old Object/WeakRef is copied.
const Core := preload("res://scripts/v076/economy/v076_commodity_runtime_core.gd")
const Bridge := preload("res://scripts/v076/economy/v076_commodity_install_authority_bridge.gd")
const Facade := preload("res://scripts/v076/economy/v076_commodity_native_owner_facade.gd")
const Inventory := preload("res://scripts/v076/economy/v076_commodity_inventory_transaction.gd")
const Source := preload("res://scripts/v076/economy/v076_commodity_native_source_adapter.gd")
const Wire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const DBG := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const Asset := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const PublicBatch := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const SCHEMA := "v076.native_commodity_install_save_candidate.v1"
const SECTION_FIELDS := [
	"schema", "privacy_scope", "session_id", "player_ids", "batch_number",
	"bridge", "facade", "dbg_install_by_player",
]
const BRIDGE_FIELDS := ["session_id", "owner_ids", "holds", "blocked"]
const FACADE_FIELDS := ["session_id", "owners"]
const DBG_INSTALL_FIELDS := ["session_id", "retired_compound_ids"]
const QUEUE_FIELDS := [
	"actor_id", "action_id", "card_instance_id", "card_definition_id", "target_slot_id",
	"target_region_id", "action_domain", "target_bound", "commodity_install_binding",
]
const LOCKED_QUEUE_FIELDS := QUEUE_FIELDS + ["asset_action", "facility_action"]


static func capture_native_install_section(
	core: RefCounted, bridge: RefCounted, facade: RefCounted, dbg_by_player: Dictionary,
	sid: String, player_ids: Array, batch: int,
	queued_by_player: Dictionary, locked_by_player: Dictionary, owner_reservations: Dictionary,
	asset_state: Dictionary, facility_state: Dictionary
) -> Dictionary:
	var actual_core: Core = core as Core
	var actual_bridge: Bridge = bridge as Bridge
	var actual_facade: Facade = facade as Facade
	if actual_core == null or actual_bridge == null or actual_facade == null:
		return _reject("native_install_capture_type_invalid")
	var section: Dictionary = {
		"schema": SCHEMA, "privacy_scope": "authority_secret",
		"session_id": sid, "player_ids": player_ids.duplicate(),
		"batch_number": batch,
		"bridge": {
			"session_id": actual_bridge._session_id,
			"owner_ids": actual_bridge._owner_ids.duplicate(),
			"holds": actual_bridge._holds.duplicate(true),
			"blocked": actual_bridge._blocked,
		},
		"facade": {
			"session_id": actual_facade._session_id,
			"owners": actual_facade._owners.duplicate(),
		},
		"dbg_install_by_player": {},
	}
	for actor_variant in player_ids:
		var actor: String = str(actor_variant)
		var dbg: DBG = dbg_by_player.get(actor) as DBG
		if dbg == null:
			return _reject("native_install_capture_dbg_missing")
		section.dbg_install_by_player[actor] = {
			"session_id": dbg._commodity_install_session_id,
			"retired_compound_ids": dbg._commodity_install_retired_compound_ids.duplicate(true),
		}
	var reason: String = _reason(
		section, actual_core, actual_bridge, actual_facade, dbg_by_player, sid, player_ids,
		batch, queued_by_player, locked_by_player, owner_reservations, asset_state, facility_state
	)
	if not reason.is_empty():
		return _reject(reason)
	# Histories/reserve/consume receipts live in the original full DBG/Core saves.
	# Sidecars contain neither a fabricated checkpoint nor a replacement history.
	return {"accepted": true, "reason_code": "native_install_sidecars_captured", "section": section}


static func stage_native_install_section(
	section: Dictionary, core: RefCounted, bridge: RefCounted, facade: RefCounted,
	dbg_by_player: Dictionary, sid: String, player_ids: Array, batch: int,
	queued_by_player: Dictionary, locked_by_player: Dictionary, owner_reservations: Dictionary,
	asset_state: Dictionary, facility_state: Dictionary
) -> Dictionary:
	var actual_core: Core = core as Core
	var actual_bridge: Bridge = bridge as Bridge
	var actual_facade: Facade = facade as Facade
	if actual_core == null or actual_bridge == null or actual_facade == null:
		return _reject("native_install_stage_type_invalid")
	if not actual_bridge._holds.is_empty() or not actual_bridge._issued.is_empty() \
			or not actual_facade._issued.is_empty() or actual_bridge._blocked:
		return _reject("native_install_stage_receiver_not_fresh")
	for actor_variant in player_ids:
		var dbg: DBG = dbg_by_player.get(str(actor_variant)) as DBG
		if dbg == null or not dbg._commodity_install_issued_checkpoints.is_empty() \
				or not dbg._commodity_install_retired_compound_ids.is_empty() \
				or not dbg._commodity_install_compound_scope.is_empty() \
				or dbg._commodity_install_restoring_scoped_checkpoint:
			return _reject("native_install_stage_dbg_not_fresh")
	var reason: String = _reason(
		section, actual_core, actual_bridge, actual_facade, dbg_by_player, sid, player_ids,
		batch, queued_by_player, locked_by_player, owner_reservations, asset_state, facility_state
	)
	if not reason.is_empty():
		return _reject(reason)
	# Every possible rejection precedes all writes. Source/caller input is detached.
	# Only unpublished fresh participants are updated; publication belongs to Owner.
	var holds: Dictionary = section.bridge.holds.duplicate(true)
	var retired_by_actor: Dictionary = {}
	for actor_variant in player_ids:
		var actor: String = actor_variant
		retired_by_actor[actor] = section.dbg_install_by_player[actor].retired_compound_ids.duplicate(true)
	actual_bridge._holds = holds
	for actor_variant in player_ids:
		var actor: String = actor_variant
		var dbg: DBG = dbg_by_player[actor] as DBG
		dbg._commodity_install_retired_compound_ids = retired_by_actor[actor]
	return {"accepted": true, "reason_code": "native_install_sidecars_staged"}


static func _reason(
	section: Dictionary, core: Core, bridge: Bridge, facade: Facade,
	dbg_by_player: Dictionary, sid: String, player_ids: Array, batch: int,
	queued_by_player: Dictionary, locked_by_player: Dictionary, owner_reservations: Dictionary,
	asset_state: Dictionary, facility_state: Dictionary
) -> String:
	if not Wire.closed(section, SECTION_FIELDS) \
			or section.schema != SCHEMA or section.privacy_scope != "authority_secret" \
			or not Wire.identifier(sid) or section.session_id != sid \
			or not Wire.string_list(section.player_ids) or section.player_ids != player_ids \
			or not Wire.integer(section.batch_number, 1) or section.batch_number != batch \
			or not Wire.closed(section.bridge, BRIDGE_FIELDS) \
			or not Wire.closed(section.facade, FACADE_FIELDS):
		return "native_install_section_contract_invalid"
	if section.bridge.session_id != sid or section.bridge.owner_ids != player_ids \
			or not (section.bridge.holds is Dictionary) or section.bridge.blocked != false \
			or section.facade.session_id != sid or section.facade.owners != player_ids \
			or bridge._session_id != sid or bridge._owner_ids != player_ids \
			or bridge._blocked or bridge._core != core or bridge._native != facade \
			or facade._session_id != sid or facade._owners != player_ids \
			or not _same_keys(facade._ports, player_ids) \
			or not _same_keys(dbg_by_player, player_ids) \
			or not _same_keys(section.dbg_install_by_player, player_ids) \
			or not _same_keys(queued_by_player, player_ids) \
			or not _same_keys(locked_by_player, player_ids) \
			or not Wire.pure(owner_reservations):
		return "native_install_bound_identity_invalid"
	var economy: Dictionary = core._state_dto()
	var inventory: Dictionary = core._inventory.capture_state()
	if economy.session_id != sid or economy.owner_ids != player_ids \
			or not core._validate_state(economy) or not Inventory._valid_state(inventory) \
			or not core._validate_joint_state(economy, inventory):
		return "native_install_core_original_invariant_invalid"
	if not Asset._state_error(asset_state).is_empty() \
			or not PublicBatch.validation_report(facility_state).get("valid", false) \
			or asset_state.get("batch_id") != facility_state.get("batch_id") \
			or asset_state.get("batch_id") != "batch.%s.%04d" % [economy.match_id, batch]:
		return "native_install_batch_original_invariant_invalid"
	for actor_variant in player_ids:
		var actor: String = actor_variant
		var dbg: DBG = dbg_by_player.get(actor) as DBG
		var sidecar_variant: Variant = section.dbg_install_by_player[actor]
		if dbg == null or facade._ports[actor] != dbg \
				or not DBG._state_valid(dbg._state) \
				or dbg._state.owner_player_id != actor or dbg._state.batch_index != batch \
				or dbg._commodity_install_session_id != sid \
				or not dbg._commodity_install_compound_scope.is_empty() \
				or dbg._commodity_install_restoring_scoped_checkpoint \
				or not Wire.closed(sidecar_variant, DBG_INSTALL_FIELDS):
			return "native_install_dbg_original_invariant_invalid"
		var sidecar: Dictionary = sidecar_variant
		if sidecar.session_id != sid or not (sidecar.retired_compound_ids is Dictionary):
			return "native_install_dbg_sidecar_invalid"
		for scope_id in sidecar.retired_compound_ids:
			if not (scope_id is String) or not scope_id.begins_with("commodity.lock.") \
					or not _fingerprint(scope_id.trim_prefix("commodity.lock.")) \
					or typeof(sidecar.retired_compound_ids[scope_id]) != TYPE_BOOL:
				return "native_install_retired_compound_ledger_invalid"
		var view: Dictionary = facade.commodity_install_authority_view(sid, actor)
		if not facade._valid_view(view, actor) or view.batch_id != batch \
				or view.cards != dbg._state.commodity_inventory:
			return "native_install_original_facade_view_invalid"
	return _queue_and_hold_reason(
		section, core, bridge, dbg_by_player, sid, player_ids, batch,
		queued_by_player, locked_by_player, owner_reservations, asset_state, economy, inventory
	)


static func _queue_and_hold_reason(
	section: Dictionary, core: Core, bridge: Bridge, dbg_by_player: Dictionary,
	sid: String, player_ids: Array, batch: int, queues: Dictionary, locked: Dictionary,
	owner_reservations: Dictionary, asset_state: Dictionary,
	economy: Dictionary, inventory: Dictionary
) -> String:
	var holds: Dictionary = section.bridge.holds
	var seen_holds: Dictionary = {}
	var seen_actions: Dictionary = {}
	var seen_cards: Dictionary = {}
	var zero: Dictionary = Wire.zero_colors(DBG.COLORS)
	var cost: Dictionary = zero.duplicate(true)
	cost["any"] = 0
	for actor_variant in player_ids:
		var actor: String = actor_variant
		var dbg: DBG = dbg_by_player[actor] as DBG
		if typeof(locked[actor]) != TYPE_BOOL or not (queues[actor] is Array) \
				or queues[actor].size() > PublicBatch.MAX_ACTIONS_PER_PLAYER \
				or dbg._state.local_queue_state.locked != locked[actor]:
			return "native_install_queue_lock_identity_invalid"
		var queue: Array = queues[actor]
		var asset_player: Dictionary = asset_state.players[actor]
		for local_index in range(queue.size()):
			var action_variant: Variant = queue[local_index]
			if not (action_variant is Dictionary) or not Wire.pure(action_variant):
				return "native_install_queue_not_pure"
			var action: Dictionary = action_variant
			if action.get("action_domain", "") != "commodity":
				continue
			if not Wire.closed(action, LOCKED_QUEUE_FIELDS if locked[actor] else QUEUE_FIELDS) \
					or action.actor_id != actor or not Wire.identifier(action.action_id) \
					or action.target_bound != true or not (action.commodity_install_binding is Dictionary):
				return "native_install_queue_fields_invalid"
			var binding: Dictionary = action.commodity_install_binding
			if not bridge._valid_binding(binding) or binding.owner_id != actor \
					or action.card_instance_id != binding.card.instance_id \
					or action.card_definition_id != binding.card.commodity_id \
					or action.target_slot_id != binding.facility.slot_id \
					or action.target_region_id != binding.facility.region_id \
					or binding.card.available_from_batch_id > batch \
					or seen_actions.has(action.action_id) or seen_cards.has(binding.card.instance_id):
				return "native_install_queue_binding_invalid"
			seen_actions[action.action_id] = true
			seen_cards[binding.card.instance_id] = true
			var native_card: Dictionary = _native_card(dbg, binding.card.instance_id)
			if native_card.is_empty():
				return "native_install_queued_native_card_missing"
			if not locked[actor]:
				# An unlocked queued card has not been prepared yet. Newly acquired
				# native cards need not be present in a stale Core snapshot.
				if native_card != binding.card or owner_reservations.has(action.action_id):
					return "native_install_unlocked_queue_has_escrow"
				continue
			var rid_variant: Variant = owner_reservations.get(action.action_id)
			if not (rid_variant is String) or not holds.has(rid_variant) \
					or seen_holds.has(rid_variant) or holds[rid_variant] != binding:
				return "native_install_locked_owner_hold_missing"
			var rid: String = rid_variant
			var expected_rid: String = Inventory.reservation_id_for({
				"session_id": sid, "request_id": action.action_id,
				"owner_id": actor, "instance_id": binding.card.instance_id,
			})
			var reservation: Dictionary = inventory.reservations.get(rid, {}) as Dictionary
			var expected_core_binding: Dictionary = {
				"owner_id": actor, "card_instance_id": binding.card.instance_id,
				"facility": binding.facility, "mode": binding.mode,
			}
			var current_card: Dictionary = binding.card.duplicate(true)
			current_card.locked = true
			if rid != expected_rid or reservation.is_empty() \
					or reservation.status != "reserved" or reservation.request_id != action.action_id \
					or reservation.owner_id != actor or reservation.card != binding.card \
					or reservation.card_instance_id != binding.card.instance_id \
					or economy.bindings.get(action.action_id) != expected_core_binding \
					or inventory.cards[actor].get(binding.card.instance_id) != current_card \
					or native_card != current_card:
				return "native_install_core_dbg_reserved_card_mismatch"
			var current_hold: Dictionary = dbg._commodity_install_current_hold(binding.card.instance_id)
			var operation_id: String = "commodity.native." + Wire.fingerprint([sid, "reserve", rid])
			var expected_transition: Dictionary = {
				"instance_id": binding.card.instance_id,
				"expected_locked": false, "next_locked": true, "remove": false,
			}
			if current_hold.is_empty() or current_hold.session_id != sid \
					or current_hold.operation_id != operation_id \
					or current_hold.expected_card != binding.card \
					or current_hold.transition != expected_transition:
				return "native_install_dbg_current_hold_mismatch"
			var target: Dictionary = Asset.build_target_binding(
				"binding.%s" % action.action_id, [binding.facility.facility_id], maxi(1, batch)
			)
			var expected_asset: Dictionary = Asset.build_prebound_action(
				action.action_id, "commodity_card", binding.card.instance_id, local_index,
				binding.card.commodity_id, target, "commodity." + binding.mode, cost, zero
			)
			var expected_public: Dictionary = PublicBatch.build_commodity_install_action(
				action.action_id, actor, local_index, binding, rid, cost
			)
			if expected_asset.is_empty() or expected_public.is_empty() \
					or action.asset_action != expected_asset or action.facility_action != expected_public \
					or local_index >= asset_player.local_queue.size() \
					or asset_player.local_queue[local_index] != expected_asset \
					or asset_player.reservations.get(action.action_id) != zero:
				return "native_install_original_action_or_fee_binding_mismatch"
			var batch_id: String = asset_state.batch_id
			var scope_id: String = "commodity.lock." + Wire.fingerprint([sid, batch_id, actor])
			var sidecar: Dictionary = section.dbg_install_by_player[actor]
			var lock_id: String = "intent.dbg.lock.%s.%s" % [batch_id, actor]
			var lock_receipt: Dictionary = dbg.authoritative_private_receipt_v1(actor, lock_id)
			if sidecar.retired_compound_ids.get(scope_id) != true \
					or not DBG.validate_receipt(lock_receipt).is_empty() \
					or lock_receipt.get("action_kind") != DBG.ACTION_LOCK_LOCAL_QUEUE \
					or lock_receipt.get("success") != true \
					or int(lock_receipt.get("revision_after", -1)) \
						<= int(current_hold.native_receipt.native_revision):
				return "native_install_compound_close_or_lock_receipt_missing"
			seen_holds[rid] = true
		# Full original DBG validator already verifies every transition/history seal.
		# Check the current pending set bidirectionally; do not require all unheld
		# Core cards/native revisions to equal DBG after lawful lock-time acquisition.
		for native_variant in dbg._state.commodity_inventory:
			var native: Dictionary = native_variant
			if not native.locked:
				continue
			var matching: int = 0
			for held_variant in holds.values():
				var held: Dictionary = held_variant
				if held.owner_id == actor and held.card.instance_id == native.instance_id:
					matching += 1
			if matching != 1:
				return "native_install_dbg_locked_card_without_bridge_hold"
	if not _same_keys(holds, seen_holds.keys()) or owner_reservations.size() != seen_holds.size():
		return "native_install_orphaned_bridge_or_owner_reservation"
	for rid in owner_reservations.values():
		if not (rid is String) or not seen_holds.has(rid):
			return "native_install_owner_reservation_identity_invalid"
	for rid in inventory.reservations:
		var reservation: Dictionary = inventory.reservations[rid]
		if reservation.status == "reserved" and not seen_holds.has(rid):
			return "native_install_reserved_inventory_without_bridge_hold"
	return ""


static func _native_card(dbg: DBG, instance_id: String) -> Dictionary:
	for card_variant in dbg._state.commodity_inventory:
		var card: Dictionary = card_variant
		if card.instance_id == instance_id:
			return card.duplicate(true)
	return {}


static func _same_keys(value: Variant, keys: Array) -> bool:
	if not (value is Dictionary) or value.size() != keys.size():
		return false
	for key in keys:
		if not value.has(key):
			return false
	return true


static func _fingerprint(value: Variant) -> bool:
	if not (value is String) or value.length() != 64:
		return false
	for index in range(value.length()):
		var code: int = value.unicode_at(index)
		if not ((code >= 48 and code <= 57) or (code >= 97 and code <= 102)):
			return false
	return true


static func _reject(reason: String) -> Dictionary:
	return {"accepted": false, "reason_code": reason}
