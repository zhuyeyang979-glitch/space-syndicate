extends RefCounted

## Save candidate for acquisition-only authority ledgers. Not a whole-run save.
## Caller must supply independently validated, unpublished restored Track/DBG objects.
## No same-instance checkpoint, old port, or issued-checkpoint cache is imported.
const OwnerBase := preload("res://scripts/v073_runtime/v073_sample_runtime_owner.gd")
const Track := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const DBG := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const Port := preload("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd")
const Wire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const SCHEMA := "v076.native_acquisition_participant_save_candidate.v1"
const ROLES := ["cash", "personal_discard", "commodity_slot"]
const SECTION_FIELDS := [
	"schema", "privacy_scope", "match_id", "player_ids", "batch_number",
	"fixed_cash_purchase_price", "cash_by_player", "personal_discard_by_player",
	"commodity_slot_by_player", "routers", "port_receipt_journal",
]
const CASH_FIELDS := ["authority_id", "credits", "reservations", "commits", "cursor"]
const DISCARD_FIELDS := ["actor_id", "authority_id", "reservations", "commits", "cursor"]
const SLOT_FIELDS := ["reservations", "commit_receipts"]
const ROUTER_FIELDS := [
	"role", "authority_id", "delegated_authority_id",
	"reservation_bindings", "reservation_sequence",
]
const BINDING_FIELDS := ["actor_id", "delegate_reservation_id", "request"]
const COMMIT_FIELDS := [
	"accepted", "reason_code", "transaction_id", "reservation_id",
	"authority_id", "participant_role", "track_receipt_fingerprint", "receipt_fingerprint",
]
const SLOT_COMMIT_FIELDS := COMMIT_FIELDS + [
	"commodity_instance_id", "dbg_receipt_fingerprint", "state_fingerprint",
]


static func capture_acquisition_participants(owner: V073SampleRuntimeOwner) -> Dictionary:
	if owner == null:
		return _reject("acquisition_save_owner_missing")
	var source_track: Track = owner._track_core as Track
	var source_port: Port = owner._track_port as Port
	if source_track == null or source_port == null:
		return _reject("acquisition_save_owner_missing")
	var players: Array = []
	for actor in owner._player_ids:
		players.append(actor)
	if not Wire.string_list(players) \
			or not _same_keys(owner._cash_by_player, players) \
			or not _same_keys(owner._dbg_by_player, players) \
			or not _same_keys(owner._acquisition_routers, ROLES):
		return _reject("acquisition_save_owner_roster_invalid")
	if source_port._track_authority != source_track \
			or source_port._v076_actor_atomic_depth != 0 \
			or not source_port._transactions.is_empty():
		return _reject("acquisition_save_active_purchase_forbidden")
	var journal: Dictionary = source_port.capture_receipt_journal_v1()
	if journal.is_empty():
		return _reject("acquisition_save_purchase_journal_not_quiescent")
	var authority: Dictionary = source_track.core_authority_v1()
	var track_state: Dictionary = authority.get("authority_state", {}) as Dictionary
	var section: Dictionary = {
		"schema": SCHEMA,
		"privacy_scope": "authority_secret",
		"match_id": track_state.get("match_instance_id", ""),
		"player_ids": players,
		"batch_number": owner._batch_number,
		"fixed_cash_purchase_price": OwnerBase.CashParticipant.NORMAL_CARD_PURCHASE_CASH_PRICE,
		"cash_by_player": {},
		"personal_discard_by_player": {},
		"commodity_slot_by_player": {},
		"routers": {},
		"port_receipt_journal": journal.duplicate(true),
	}
	for role in ROLES:
		var router: OwnerBase.AcquisitionParticipantRouter = \
			owner._acquisition_routers.get(role) as OwnerBase.AcquisitionParticipantRouter
		if router == null or router._role != role \
				or source_port._participants.get(role) != router \
				or not _same_keys(router._participants_by_actor, players):
			return _reject("acquisition_save_router_identity_invalid")
		section.routers[role] = {
			"role": router._role,
			"authority_id": router._authority_id,
			"delegated_authority_id": router._delegated_authority_id,
			"reservation_bindings": router._reservation_bindings.duplicate(true),
			"reservation_sequence": router._reservation_sequence,
		}
	for actor_variant in players:
		var actor: String = actor_variant
		var cash: OwnerBase.CashParticipant = \
			owner._cash_by_player.get(actor) as OwnerBase.CashParticipant
		var discard_router: OwnerBase.AcquisitionParticipantRouter = \
			owner._acquisition_routers.personal_discard as OwnerBase.AcquisitionParticipantRouter
		var cash_router: OwnerBase.AcquisitionParticipantRouter = \
			owner._acquisition_routers.cash as OwnerBase.AcquisitionParticipantRouter
		var slot_router: OwnerBase.AcquisitionParticipantRouter = \
			owner._acquisition_routers.commodity_slot as OwnerBase.AcquisitionParticipantRouter
		var discard: OwnerBase.PersonalDiscardParticipant = \
			discard_router._participants_by_actor.get(actor) as OwnerBase.PersonalDiscardParticipant
		var dbg: DBG = owner._dbg_by_player.get(actor) as DBG
		if cash == null or discard == null or dbg == null \
				or cash_router._participants_by_actor.get(actor) != cash \
				or slot_router._participants_by_actor.get(actor) != dbg \
				or discard._actor_id != actor or discard._dbg != dbg \
				or dbg._track_receipt_authority != source_track:
			return _reject("acquisition_save_delegate_identity_invalid")
		if not dbg._commodity_install_compound_scope.is_empty():
			return _reject("acquisition_save_pending_compound_forbidden")
		section.cash_by_player[actor] = {
			"authority_id": cash._authority_id,
			"credits": cash._credits,
			"reservations": cash._reservations.duplicate(true),
			"commits": cash._commits.duplicate(true),
			"cursor": cash._cursor,
		}
		# Do not call discard.capture_checkpoint_v1(): that captures issued DBG rollback data.
		section.personal_discard_by_player[actor] = {
			"actor_id": discard._actor_id,
			"authority_id": discard._authority_id,
			"reservations": discard._reservations.duplicate(true),
			"commits": discard._commits.duplicate(true),
			"cursor": discard._cursor,
		}
		section.commodity_slot_by_player[actor] = {
			"reservations": dbg._commodity_slot_reservations.duplicate(true),
			"commit_receipts": dbg._commodity_slot_commit_receipts.duplicate(true),
		}
	var reason: String = _section_reason(
		section, source_track, owner._dbg_by_player, players, owner._batch_number
	)
	if not reason.is_empty():
		return _reject(reason)
	return {"accepted": true, "reason_code": "acquisition_participants_captured", "section": section}


static func stage_acquisition_participants(
	section: Dictionary,
	track: RefCounted,
	dbg_by_player: Dictionary,
	player_ids: Array,
	batch_number: int
) -> Dictionary:
	var reason: String = _section_reason(section, track, dbg_by_player, player_ids, batch_number)
	if not reason.is_empty():
		return _reject(reason)
	# No existing participant or port is patched. The restored DBG sidecars must be empty.
	for actor_variant in player_ids:
		var actor: String = actor_variant
		var dbg: DBG = dbg_by_player[actor] as DBG
		if not dbg._commodity_slot_reservations.is_empty() \
				or not dbg._commodity_slot_commit_receipts.is_empty() \
				or not dbg._commodity_install_compound_scope.is_empty():
			return _reject("acquisition_stage_target_not_empty")
	var routers: Dictionary = {}
	var cash_by_player: Dictionary = {}
	for role in ROLES:
		routers[role] = OwnerBase.AcquisitionParticipantRouter.new(role)
	for actor_variant in player_ids:
		var actor: String = actor_variant
		var dbg: DBG = dbg_by_player[actor] as DBG
		var cash_row: Dictionary = section.cash_by_player[actor]
		var discard_row: Dictionary = section.personal_discard_by_player[actor]
		var cash: OwnerBase.CashParticipant = OwnerBase.CashParticipant.new(actor)
		cash._credits = cash_row.credits
		cash._reservations = cash_row.reservations.duplicate(true)
		cash._commits = cash_row.commits.duplicate(true)
		cash._cursor = cash_row.cursor
		cash_by_player[actor] = cash
		var discard: OwnerBase.PersonalDiscardParticipant = \
			OwnerBase.PersonalDiscardParticipant.new(actor, dbg)
		discard._reservations = discard_row.reservations.duplicate(true)
		discard._commits = discard_row.commits.duplicate(true)
		discard._cursor = discard_row.cursor
		if not routers.cash.register_actor(actor, cash) \
				or not routers.personal_discard.register_actor(actor, discard) \
				or not routers.commodity_slot.register_actor(actor, dbg):
			return _reject("acquisition_stage_actor_registration_failed")
	for role in ROLES:
		var router: OwnerBase.AcquisitionParticipantRouter = routers[role]
		var router_row: Dictionary = section.routers[role]
		if router._authority_id != router_row.authority_id \
				or router._delegated_authority_id != router_row.delegated_authority_id:
			return _reject("acquisition_stage_router_authority_mismatch")
		router._reservation_bindings = router_row.reservation_bindings.duplicate(true)
		router._reservation_sequence = router_row.reservation_sequence
	var port: Port = Port.new()
	var configured: Dictionary = port.configure_v1(track, routers)
	if not configured.get("accepted", false):
		return _reject("acquisition_stage_port_configure_failed")
	var imported: Dictionary = port.apply_receipt_journal_v1(
		section.port_receipt_journal.duplicate(true)
	)
	if not imported.get("accepted", false):
		return _reject("acquisition_stage_port_journal_invalid.%s" % \
			str(imported.get("reason_code", "unknown")))
	# Publication is the caller's final step. All failure points precede DBG sidecar writes.
	# configure_v1 binds a weak port on the unpublished staged Track. Discard that entire
	# staged graph if any other Owner domain fails; do not use this API with a live Track.
	for actor_variant in player_ids:
		var actor: String = actor_variant
		var dbg: DBG = dbg_by_player[actor] as DBG
		var slot: Dictionary = section.commodity_slot_by_player[actor]
		dbg._commodity_slot_reservations = slot.reservations.duplicate(true)
		dbg._commodity_slot_commit_receipts = slot.commit_receipts.duplicate(true)
	return {
		"accepted": true,
		"reason_code": "acquisition_participants_staged",
		"staged": {
			"cash_by_player": cash_by_player,
			"acquisition_routers": routers,
			"track_port": port,
		},
	}


static func _section_reason(
	section: Dictionary,
	track: RefCounted,
	dbg_by_player: Dictionary,
	player_ids: Array,
	batch_number: int
) -> String:
	if not Wire.closed(section, SECTION_FIELDS):
		return "acquisition_section_fields_invalid"
	if section.schema != SCHEMA or section.privacy_scope != "authority_secret" \
			or not Wire.string_list(section.player_ids) \
			or section.player_ids != player_ids \
			or not Wire.integer(section.batch_number, 1) \
			or section.batch_number != batch_number \
			or typeof(section.fixed_cash_purchase_price) != TYPE_INT \
			or section.fixed_cash_purchase_price \
				!= OwnerBase.CashParticipant.NORMAL_CARD_PURCHASE_CASH_PRICE:
		return "acquisition_section_contract_invalid"
	if track == null or not track.has_method("core_authority_v1") \
			or not track.has_method("authoritative_receipt_v1") \
			or not track.has_method("acquisition_transaction_status_v1"):
		return "acquisition_track_interface_invalid"
	var authority_variant: Variant = track.call("core_authority_v1")
	if not (authority_variant is Dictionary):
		return "acquisition_track_authority_invalid"
	var track_state_variant: Variant = authority_variant.get("authority_state")
	if not (track_state_variant is Dictionary):
		return "acquisition_track_state_invalid"
	var track_state: Dictionary = track_state_variant
	if not Port._is_stable_id(section.match_id) \
			or section.match_id != track_state.get("match_instance_id") \
			or track_state.get("roster_ids") != player_ids:
		return "acquisition_match_roster_mismatch"
	var status: Dictionary = track.call("acquisition_transaction_status_v1") as Dictionary
	if status.get("quiescent") != true:
		return "acquisition_active_purchase_forbidden"
	if not _same_keys(dbg_by_player, player_ids) \
			or not _same_keys(section.cash_by_player, player_ids) \
			or not _same_keys(section.personal_discard_by_player, player_ids) \
			or not _same_keys(section.commodity_slot_by_player, player_ids) \
			or not _same_keys(section.routers, ROLES):
		return "acquisition_ledger_roster_invalid"
	for role in ROLES:
		var row_variant: Variant = section.routers.get(role)
		if not Wire.closed(row_variant, ROUTER_FIELDS):
			return "acquisition_router_fields_invalid"
		var row: Dictionary = row_variant
		if row.role != role or row.authority_id != "v073.acquisition_router.%s" % role \
				or row.delegated_authority_id \
					!= (DBG.RNG_AUTHORITY_OWNER_ID if role == "commodity_slot" else "") \
				or not (row.reservation_bindings is Dictionary) \
				or not Wire.integer(row.reservation_sequence, 0):
			return "acquisition_router_contract_invalid"
		for rid in row.reservation_bindings:
			if not _numbered_id(rid, "reservation.router.%s." % role,
					row.reservation_sequence, 6, 1, true) \
					or not Wire.closed(row.reservation_bindings[rid], BINDING_FIELDS):
				return "acquisition_router_binding_invalid"
	for actor_variant in player_ids:
		var actor: String = actor_variant
		var dbg: DBG = dbg_by_player.get(actor) as DBG
		if dbg == null or not DBG._state_valid(dbg._state) \
				or dbg._state.get("owner_player_id") != actor \
				or dbg._state.get("batch_index") != batch_number:
			return "acquisition_dbg_identity_or_state_invalid"
		var cash_variant: Variant = section.cash_by_player.get(actor)
		var discard_variant: Variant = section.personal_discard_by_player.get(actor)
		var slot_variant: Variant = section.commodity_slot_by_player.get(actor)
		if not Wire.closed(cash_variant, CASH_FIELDS) \
				or not Wire.closed(discard_variant, DISCARD_FIELDS) \
				or not Wire.closed(slot_variant, SLOT_FIELDS):
			return "acquisition_delegate_fields_invalid"
		var cash: Dictionary = cash_variant
		var discard: Dictionary = discard_variant
		var slot: Dictionary = slot_variant
		var genesis: OwnerBase.CashParticipant = OwnerBase.CashParticipant.new(actor)
		if cash.authority_id != genesis.acquisition_authority_id_v1() \
				or not Wire.integer(cash.credits, 0, genesis._credits) \
				or not Wire.integer(cash.cursor, 0) \
				or not (cash.reservations is Dictionary) or not (cash.commits is Dictionary) \
				or not _same_keys(cash.reservations, cash.commits.keys()) \
				or cash.credits != genesis._credits \
					- cash.commits.size() * section.fixed_cash_purchase_price:
			return "acquisition_cash_conservation_or_pending_invalid"
		if discard.actor_id != actor \
				or discard.authority_id != "v073.personal_discard.%s" % actor \
				or not Wire.integer(discard.cursor, 0) \
				or not (discard.reservations is Dictionary) \
				or not (discard.commits is Dictionary) or not discard.reservations.is_empty() \
				or not (slot.reservations is Dictionary) \
				or not (slot.commit_receipts is Dictionary) or not slot.reservations.is_empty():
			return "acquisition_discard_or_slot_pending_invalid"
		for rid in cash.commits:
			if not _numbered_id(rid, "reservation.cash.", cash.cursor, 4, 0):
				return "acquisition_cash_cursor_invalid"
		for rid in discard.commits:
			if not _numbered_id(rid, "reservation.personal_discard.%s." % actor,
					discard.cursor, 6, 0):
				return "acquisition_discard_cursor_invalid"
	var journal_variant: Variant = section.port_receipt_journal
	if not Wire.closed(journal_variant, Port.RECEIPT_JOURNAL_FIELDS):
		return "acquisition_journal_fields_invalid"
	var journal: Dictionary = journal_variant
	if journal.schema_version != Port.SCHEMA_VERSION \
			or journal.interface_id != Port.RECEIPT_JOURNAL_INTERFACE_ID \
			or journal.ruleset_id != Port.RULESET_ID or journal.domain_id != Port.DOMAIN_ID \
			or journal.match_instance_id != section.match_id \
			or not Port._is_fingerprint(journal.authority_binding_fingerprint) \
			or not (journal.composite_receipts is Array) \
			or not Port._is_fingerprint(journal.journal_fingerprint) \
			or journal.journal_fingerprint != Track.fingerprint(journal, "journal_fingerprint"):
		return "acquisition_journal_contract_invalid"
	return _cross_refs_reason(section, track, dbg_by_player, track_state)


static func _cross_refs_reason(
	section: Dictionary, track: RefCounted, dbg_by_player: Dictionary, track_state: Dictionary
) -> String:
	var seen_router: Dictionary = {"cash": {}, "personal_discard": {}, "commodity_slot": {}}
	var seen_delegate: Dictionary = {}
	var seen_dbg: Dictionary = {}
	for actor in section.player_ids:
		seen_delegate[actor] = {"cash": {}, "personal_discard": {}, "commodity_slot": {}}
		seen_dbg[actor] = {}
	var seen_requests: Dictionary = {}
	var seen_transactions: Dictionary = {}
	var last_transaction_id: String = ""
	for receipt_variant in section.port_receipt_journal.composite_receipts:
		if not (receipt_variant is Dictionary) \
				or not Port._composite_receipt_valid(receipt_variant):
			return "acquisition_composite_invalid"
		var receipt: Dictionary = receipt_variant
		var request_id: String = str(receipt.request_id)
		var transaction_id: String = str(receipt.transaction_id)
		if not Port._is_stable_id(request_id) \
				or not Port._is_fingerprint(receipt.intent_fingerprint) \
				or transaction_id != Port._transaction_id(receipt.intent_fingerprint) \
				or seen_requests.has(request_id) or seen_transactions.has(transaction_id) \
				or (not last_transaction_id.is_empty() and transaction_id <= last_transaction_id):
			return "acquisition_composite_identity_or_order_invalid"
		last_transaction_id = transaction_id
		seen_requests[request_id] = true
		seen_transactions[transaction_id] = true
		var track_receipt: Dictionary = receipt.track_receipt
		var authoritative: Dictionary = track.call("authoritative_receipt_v1", request_id) as Dictionary
		if track_receipt != authoritative or track_receipt.is_empty() \
				or track_receipt.get("accepted") != true \
				or track_receipt.get("intent_fingerprint") != receipt.intent_fingerprint \
				or track_receipt.get("action_id") != receipt.action_id \
				or track_receipt.get("source_revision") != receipt.source_revision \
				or track_receipt.get("result_revision") != receipt.result_revision \
				or track_receipt.get("destination_zone") != receipt.destination_zone:
			return "acquisition_authoritative_track_receipt_mismatch"
		var purchase: bool = receipt.action_id == Track.ACTION_PURCHASE_VISIBLE_NORMAL_CARD
		if not purchase and receipt.action_id != Track.ACTION_CLAIM_VISIBLE_COMMODITY:
			return "acquisition_composite_action_invalid"
		var expected_roles: Array = ["cash", "personal_discard"] if purchase else ["commodity_slot"]
		if receipt.participant_commits.size() != expected_roles.size():
			return "acquisition_composite_roles_invalid"
		var seen_roles: Dictionary = {}
		var shared_request: Dictionary = {}
		for row_variant in receipt.participant_commits:
			var row: Dictionary = row_variant
			var role: String = str(row.participant_role)
			var rid: String = str(row.reservation_id)
			if role not in expected_roles or seen_roles.has(role) \
					or row.transaction_id != transaction_id or row.request_id != request_id \
					or typeof(row.finalize_count) != TYPE_INT or row.finalize_count != 1 \
					or not Port._is_fingerprint(row.participant_receipt_fingerprint):
				return "acquisition_participant_commit_binding_invalid"
			seen_roles[role] = true
			var router: Dictionary = section.routers[role]
			var authority_id: String = DBG.RNG_AUTHORITY_OWNER_ID \
				if role == "commodity_slot" else router.authority_id
			if row.authority_id != authority_id or seen_router[role].has(rid) \
					or not router.reservation_bindings.has(rid):
				return "acquisition_participant_router_commit_missing"
			var binding: Dictionary = router.reservation_bindings[rid]
			var actor: String = str(binding.actor_id)
			if not seen_delegate.has(actor) or not (binding.request is Dictionary):
				return "acquisition_participant_actor_invalid"
			var request: Dictionary = binding.request
			var request_reason: String = _request_reason(
				request, role, authority_id, actor, receipt, track_state
			)
			if not request_reason.is_empty():
				return request_reason
			if shared_request.is_empty():
				shared_request = request.duplicate(true)
			elif shared_request.actor_id != request.actor_id \
					or shared_request.source_identity != request.source_identity \
					or shared_request.proposal_fingerprint != request.proposal_fingerprint:
				return "acquisition_participant_shared_source_mismatch"
			var delegate_rid: String = str(binding.delegate_reservation_id)
			if seen_delegate[actor][role].has(delegate_rid):
				return "acquisition_delegate_commit_duplicate"
			var delegate_authority: String = DBG.RNG_AUTHORITY_OWNER_ID if role == "commodity_slot" \
				else section.cash_by_player[actor].authority_id if role == "cash" \
				else section.personal_discard_by_player[actor].authority_id
			var delegated_request: Dictionary = request.duplicate(true)
			delegated_request.authority_id = delegate_authority
			delegated_request.request_fingerprint = Track.fingerprint(delegated_request, "request_fingerprint")
			var commit: Dictionary = {}
			var expected_reason: String = "participant_committed"
			var dbg: DBG = dbg_by_player[actor] as DBG
			if role == "cash":
				if section.cash_by_player[actor].reservations.get(delegate_rid) != delegated_request:
					return "acquisition_cash_request_mismatch"
				commit = section.cash_by_player[actor].commits.get(delegate_rid, {}) as Dictionary
			elif role == "personal_discard":
				commit = section.personal_discard_by_player[actor].commits.get(delegate_rid, {}) as Dictionary
			else:
				if delegate_rid != "reservation.personal_dbg.%s" % DBG._fingerprint(delegated_request).left(32):
					return "acquisition_slot_reservation_identity_invalid"
				commit = section.commodity_slot_by_player[actor].commit_receipts.get(delegate_rid, {}) as Dictionary
				expected_reason = "commodity_slot_committed"
			if not Wire.closed(commit, SLOT_COMMIT_FIELDS if role == "commodity_slot" else COMMIT_FIELDS) \
					or commit.accepted != true or commit.reason_code != expected_reason \
					or commit.transaction_id != transaction_id or commit.reservation_id != delegate_rid \
					or commit.authority_id != delegate_authority or commit.participant_role != role \
					or commit.track_receipt_fingerprint != track_receipt.get("receipt_fingerprint") \
					or not Port._is_fingerprint(commit.receipt_fingerprint) \
					or commit.receipt_fingerprint != Track.fingerprint(commit, "receipt_fingerprint"):
				return "acquisition_delegate_commit_invalid"
			var reconstructed: Dictionary = Track.sealed_copy({
				"accepted": true, "reason_code": expected_reason, "transaction_id": transaction_id,
				"reservation_id": rid, "authority_id": authority_id, "participant_role": role,
				"track_receipt_fingerprint": track_receipt.receipt_fingerprint,
			}, "receipt_fingerprint")
			# Original Port.commit_v1 fingerprints the complete already-sealed Router
			# receipt (including its receipt_fingerprint), not only that inner seal.
			if Track.fingerprint(reconstructed) != row.participant_receipt_fingerprint:
				return "acquisition_router_receipt_fingerprint_mismatch"
			if role != "cash":
				var internal_id: String = "request.dbg.purchase.%s" % delegate_rid.sha256_text().left(24)
				var action: String = DBG.ACTION_ACCEPT_PURCHASE
				var destination: String = "discard"
				if role == "commodity_slot":
					internal_id = "request.dbg.track_acquisition.%s" % DBG._fingerprint({
						"reservation_id": delegate_rid,
						"track_receipt_fingerprint": track_receipt.receipt_fingerprint,
					}).left(32)
					action = DBG.ACTION_ACCEPT_COMMODITY_CLAIM
					destination = "commodity_inventory"
				var dbg_receipt: Dictionary = dbg.authoritative_private_receipt_v1(actor, internal_id)
				if not DBG.validate_receipt(dbg_receipt).is_empty() \
						or dbg_receipt.get("success") != true or dbg_receipt.get("action_kind") != action \
						or dbg_receipt.get("request_id") != internal_id \
						or dbg_receipt.get("destination_zone") != destination \
						or not Port._is_stable_id(dbg_receipt.get("created_instance_id")) \
						or not (dbg_receipt.get("changed_instance_ids") is Array) \
						or not dbg_receipt.changed_instance_ids.has(dbg_receipt.created_instance_id) \
						or seen_dbg[actor].has(internal_id):
					return "acquisition_dbg_commit_receipt_mismatch"
				if role == "commodity_slot":
					if not Port._is_fingerprint(commit.state_fingerprint) \
							or commit.dbg_receipt_fingerprint != dbg_receipt.receipt_fingerprint \
							or commit.commodity_instance_id != dbg_receipt.created_instance_id \
							or not _claim_history_matches(dbg, request, track_receipt, commit):
						return "acquisition_slot_claim_history_mismatch"
				seen_dbg[actor][internal_id] = true
			seen_router[role][rid] = true
			seen_delegate[actor][role][delegate_rid] = true
	for role in ROLES:
		if not _same_keys(section.routers[role].reservation_bindings, seen_router[role].keys()):
			return "acquisition_router_orphaned_or_pending_binding"
	for actor_variant in section.player_ids:
		var actor: String = actor_variant
		if not _same_keys(section.cash_by_player[actor].commits, seen_delegate[actor].cash.keys()) \
				or not _same_keys(section.personal_discard_by_player[actor].commits,
					seen_delegate[actor].personal_discard.keys()) \
				or not _same_keys(section.commodity_slot_by_player[actor].commit_receipts,
					seen_delegate[actor].commodity_slot.keys()):
			return "acquisition_delegate_orphaned_commit"
		var dbg: DBG = dbg_by_player[actor] as DBG
		for request_variant in dbg._state.receipt_journal:
			var request_id: String = request_variant
			var dbg_receipt: Dictionary = dbg._state.receipt_journal[request_id]
			if dbg_receipt.get("success") == true \
					and dbg_receipt.get("action_kind") in [
						DBG.ACTION_ACCEPT_PURCHASE, DBG.ACTION_ACCEPT_COMMODITY_CLAIM,
					] and not seen_dbg[actor].has(request_id):
				return "acquisition_dbg_unrepresented_commit"
	for request_variant in track_state.get("processed_requests", {}) as Dictionary:
		var request_id: String = request_variant
		var record: Dictionary = track_state.processed_requests[request_id]
		if record.get("accepted") == true \
				and record.get("action_id") in [
					Track.ACTION_PURCHASE_VISIBLE_NORMAL_CARD, Track.ACTION_CLAIM_VISIBLE_COMMODITY,
				] and not seen_requests.has(request_id):
			return "acquisition_track_unrepresented_commit"
	return ""


static func _request_reason(
	request: Dictionary, role: String, authority_id: String, actor: String,
	receipt: Dictionary, track_state: Dictionary
) -> String:
	if not Wire.closed(request, DBG.ACQUISITION_PARTICIPANT_REQUEST_FIELDS) \
			or request.schema_version != Port.SCHEMA_VERSION \
			or request.interface_id != Port.PARTICIPANT_REQUEST_INTERFACE_ID \
			or request.ruleset_id != Port.RULESET_ID or request.domain_id != Port.DOMAIN_ID \
			or request.transaction_id != receipt.transaction_id \
			or request.request_id != receipt.request_id or request.actor_id != actor \
			or request.action_id != receipt.action_id or request.participant_role != role \
			or request.authority_id != authority_id \
			or request.destination_zone != receipt.destination_zone \
			or request.reservation_kind != ("cash" if role == "cash" else "destination_capacity") \
			or not Port._is_fingerprint(request.proposal_fingerprint) \
			or not Port._is_fingerprint(request.request_fingerprint) \
			or request.request_fingerprint != Track.fingerprint(request, "request_fingerprint") \
			or not (request.source_identity is Dictionary):
		return "acquisition_request_contract_invalid"
	var source: Dictionary = request.source_identity
	if not Track._source_identity_error(source).is_empty() \
			or source.segment_owner_id != actor \
			or source.source_kind != ("commodity_card" if role == "commodity_slot" else "normal_card") \
			or source.source_track_revision >= int(
				(track_state.get("track_state", {}) as Dictionary).get("revision", 0)
			) \
			or source.source_track_revision + 1 \
				!= receipt.track_receipt.get("public_facts", {}).get("track_revision"):
		return "acquisition_request_source_binding_invalid"
	if role != "commodity_slot" and DBG.card_definition(source.source_definition_id).is_empty():
		return "acquisition_request_card_definition_invalid"
	return ""


static func _claim_history_matches(
	dbg: DBG, request: Dictionary, track_receipt: Dictionary, commit: Dictionary
) -> bool:
	var matching_count: int = 0
	for row_variant in dbg._state.commodity_claim_history:
		var row: Dictionary = row_variant
		if row.track_intent_id != request.request_id:
			continue
		if row.claim_receipt_id != track_receipt.receipt_id \
				or row.claim_receipt_fingerprint != track_receipt.receipt_fingerprint \
				or row.track_intent_fingerprint != track_receipt.intent_fingerprint \
				or row.track_instance_id != request.source_identity.source_instance_id \
				or row.commodity_id != request.source_identity.source_definition_id \
				or row.commodity_instance_id != commit.commodity_instance_id:
			return false
		matching_count += 1
	return matching_count == 1


static func _numbered_id(
	value: Variant, prefix: String, cursor: int, padding: int, minimum: int,
	inclusive_maximum: bool = false
) -> bool:
	if not (value is String) or not value.begins_with(prefix):
		return false
	var suffix: String = value.substr(prefix.length())
	if suffix.is_empty() or not suffix.is_valid_int():
		return false
	var number: int = suffix.to_int()
	if number < minimum or number > cursor or (not inclusive_maximum and number == cursor):
		return false
	# Exact original formatting rejects signs, alternative padding and numeric lookalikes.
	var expected: String = ("%0" + str(padding) + "d") % number
	return suffix == expected


static func _same_keys(value: Variant, keys: Array) -> bool:
	if not (value is Dictionary) or value.size() != keys.size():
		return false
	for key in keys:
		if not value.has(key):
			return false
	return true


static func _reject(reason: String) -> Dictionary:
	return {"accepted": false, "reason_code": reason}
