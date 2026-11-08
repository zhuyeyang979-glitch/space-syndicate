extends RefCounted

## Dedicated commodity-card escrow. It does not use normal hand/committed_escrow.
## Native transitions returned below are proposals; the future DBG adapter must
## atomically apply them with its real checkpoint before formal integration.
const WIRE = preload("v076_commodity_wire.gd")
const SCHEMA := "v076.commodity_inventory_isolated.v1"
const CARD_FIELDS := [
	"instance_id", "owner_player_id", "commodity_id", "primary_color", "level", "locked",
	"available_from_batch_id", "source_track_instance_ids", "claim_receipt_ids",
]
const STATE_FIELDS := [
	"schema", "session_id", "match_id", "owner_ids", "cards", "native_revisions",
	"native_fingerprints", "batch_ids", "reservations", "request_journal", "retired",
	"seen_cards", "opening_counts", "acquired_counts", "installed_counts", "external_removed_counts",
]
const RESERVATION_FIELDS := [
	"reservation_id", "request_id", "owner_id", "card_instance_id", "card", "status",
]

class InventoryState:
	extends RefCounted
	var session_id: String = ""
	var match_id: String = ""
	var owner_ids: Array = []
	var cards: Dictionary = {}
	var native_revisions: Dictionary = {}
	var native_fingerprints: Dictionary = {}
	var batch_ids: Dictionary = {}
	var reservations: Dictionary = {}
	var request_journal: Dictionary = {}
	var retired: Dictionary = {}
	var seen_cards: Dictionary = {}
	var opening_counts: Dictionary = {}
	var acquired_counts: Dictionary = {}
	var installed_counts: Dictionary = {}
	var external_removed_counts: Dictionary = {}

var _state := InventoryState.new()


func begin_session(session_id: String, match_id: String, owner_ids: Array) -> Dictionary:
	if not WIRE.identifier(session_id) or not WIRE.identifier(match_id) or not WIRE.string_list(owner_ids):
		return WIRE.outcome(false, "invalid_session_identity")
	var fresh := InventoryState.new()
	fresh.session_id = session_id
	fresh.match_id = match_id
	fresh.owner_ids = owner_ids.duplicate()
	for owner in owner_ids:
		fresh.cards[owner] = {}
		fresh.native_revisions[owner] = -1
		fresh.native_fingerprints[owner] = ""
		fresh.batch_ids[owner] = 0
		fresh.opening_counts[owner] = 0
		fresh.acquired_counts[owner] = 0
		fresh.installed_counts[owner] = 0
		fresh.external_removed_counts[owner] = 0
	_state = fresh
	return WIRE.outcome(true, "new_commodity_inventory_session")


func sync_owner(session_id: String, owner_id: String, batch_id: int, native_revision: int, native_cards: Array) -> Dictionary:
	if not _valid_owner(session_id, owner_id):
		return WIRE.outcome(false, "invalid_inventory_viewer")
	if batch_id < _state.batch_ids[owner_id] or native_revision < _state.native_revisions[owner_id] \
			or not WIRE.integer(batch_id, 0) or not WIRE.integer(native_revision, 0) or native_cards.size() > 5:
		return WIRE.outcome(false, "invalid_inventory_revision_or_capacity")
	var incoming: Dictionary = {}
	for card in native_cards:
		if not valid_native_card(card, owner_id) or incoming.has(card.instance_id):
			return WIRE.outcome(false, "invalid_native_commodity_card")
		if _state.retired.has(card.instance_id):
			return WIRE.outcome(false, "retired_commodity_reappeared")
		for other_owner in _state.owner_ids:
			if other_owner != owner_id and _state.cards[other_owner].has(card.instance_id):
				return WIRE.outcome(false, "commodity_instance_owner_collision")
		incoming[card.instance_id] = card.duplicate(true)
	var incoming_fingerprint := WIRE.fingerprint({"batch_id": batch_id, "cards": incoming})
	if native_revision == _state.native_revisions[owner_id]:
		if incoming_fingerprint != _state.native_fingerprints[owner_id]:
			return WIRE.outcome(false, "same_native_revision_changed")
		return WIRE.replay(WIRE.outcome(true, "native_inventory_already_synchronized"))
	for reservation in _state.reservations.values():
		if reservation.owner_id == owner_id and reservation.status == "reserved":
			return WIRE.outcome(false, "inventory_sync_requires_no_pending_escrow")
	var prior: Dictionary = _state.cards[owner_id]
	var first_sync: bool = _state.native_revisions[owner_id] == -1
	for instance_id in incoming:
		if not _state.seen_cards.has(instance_id):
			_state.seen_cards[instance_id] = owner_id
			if first_sync:
				_state.opening_counts[owner_id] += 1
			else:
				_state.acquired_counts[owner_id] += 1
	for instance_id in prior:
		if not incoming.has(instance_id):
			_state.retired[instance_id] = {"owner_id": owner_id, "reason": "native_external_removal"}
			_state.external_removed_counts[owner_id] += 1
	_state.cards[owner_id] = incoming
	_state.native_revisions[owner_id] = native_revision
	_state.native_fingerprints[owner_id] = incoming_fingerprint
	_state.batch_ids[owner_id] = batch_id
	return WIRE.outcome(true, "native_inventory_synchronized", {"owned_count": incoming.size(), "free_slots": 5 - incoming.size()})


func card_for_owner(session_id: String, owner_id: String, instance_id: String) -> Dictionary:
	if not _valid_owner(session_id, owner_id):
		return {}
	return (_state.cards[owner_id].get(instance_id, {}) as Dictionary).duplicate(true)


func reserve(session_id: String, request_id: String, owner_id: String, instance_id: String) -> Dictionary:
	if not _valid_owner(session_id, owner_id) or not WIRE.identifier(request_id):
		return WIRE.outcome(false, "invalid_inventory_request")
	var request := {"session_id": session_id, "request_id": request_id, "owner_id": owner_id, "instance_id": instance_id}
	var fingerprint := WIRE.fingerprint(request)
	if _state.request_journal.has(request_id):
		var previous: Dictionary = _state.request_journal[request_id]
		if previous.fingerprint != fingerprint:
			return WIRE.outcome(false, "commodity_request_id_collision")
		var prior_reservation: Dictionary = _state.reservations.get(previous.result.reservation_id, {})
		if prior_reservation.is_empty():
			return WIRE.outcome(false, "commodity_request_journal_inconsistent")
		if prior_reservation.status == "released":
			return WIRE.replay(WIRE.outcome(false, "commodity_request_already_released", {"reservation_id": prior_reservation.reservation_id}))
		if prior_reservation.status == "committed":
			return WIRE.replay(WIRE.outcome(true, "commodity_request_already_committed", {"reservation_id": prior_reservation.reservation_id}))
		var repeat := WIRE.replay(previous.result)
		# A replay is evidence, never a second native lock proposal.
		repeat.erase("native_transition")
		return repeat
	var card := card_for_owner(session_id, owner_id, instance_id)
	if card.is_empty() or card.locked or card.available_from_batch_id > _state.batch_ids[owner_id]:
		return WIRE.outcome(false, "commodity_not_owned_or_unavailable")
	var reservation_id := reservation_id_for(request)
	_state.reservations[reservation_id] = {
		"reservation_id": reservation_id, "request_id": request_id, "owner_id": owner_id,
		"card_instance_id": instance_id, "card": card.duplicate(true), "status": "reserved",
	}
	_state.cards[owner_id][instance_id].locked = true
	var result := WIRE.outcome(true, "commodity_reserved", {
		"reservation_id": reservation_id,
		"native_transition": {"instance_id": instance_id, "expected_locked": false, "next_locked": true, "remove": false},
	})
	_state.request_journal[request_id] = {"fingerprint": fingerprint, "result": result.duplicate(true)}
	return result


static func reservation_id_for(request: Dictionary) -> String:
	# Shared pure identity for native compound predeclaration and actual reserve.
	if not WIRE.closed(request, ["session_id", "request_id", "owner_id", "instance_id"]):
		return ""
	for value in request.values():
		if not WIRE.identifier(value):
			return ""
	return "commodity.reserve." + WIRE.fingerprint(request)


func reservation(session_id: String, reservation_id: String) -> Dictionary:
	if session_id != _state.session_id:
		return {}
	return (_state.reservations.get(reservation_id, {}) as Dictionary).duplicate(true)


func release(session_id: String, reservation_id: String) -> Dictionary:
	var record := reservation(session_id, reservation_id)
	if record.is_empty():
		return WIRE.outcome(false, "unknown_commodity_reservation")
	if record.status == "released":
		return WIRE.replay(WIRE.outcome(true, "commodity_released", {"reservation_id": reservation_id}))
	if record.status != "reserved":
		return WIRE.outcome(false, "commodity_reservation_already_committed")
	if not _state.cards[record.owner_id].has(record.card_instance_id):
		return WIRE.outcome(false, "commodity_escrow_card_missing")
	_state.cards[record.owner_id][record.card_instance_id].locked = record.card.locked
	_state.reservations[reservation_id].status = "released"
	return WIRE.outcome(true, "commodity_released", {
		"reservation_id": reservation_id,
		"native_transition": {"instance_id": record.card_instance_id, "expected_locked": true, "next_locked": record.card.locked, "remove": false},
	})


func commit(session_id: String, reservation_id: String) -> Dictionary:
	var record := reservation(session_id, reservation_id)
	if record.is_empty():
		return WIRE.outcome(false, "unknown_commodity_reservation")
	if record.status == "committed":
		return WIRE.replay(WIRE.outcome(true, "commodity_consumed_for_install", {"reservation_id": reservation_id}))
	if record.status != "reserved":
		return WIRE.outcome(false, "commodity_reservation_already_released")
	if not _state.cards[record.owner_id].has(record.card_instance_id):
		return WIRE.outcome(false, "commodity_escrow_card_missing")
	_state.cards[record.owner_id].erase(record.card_instance_id)
	_state.retired[record.card_instance_id] = {"owner_id": record.owner_id, "reason": "installed"}
	_state.installed_counts[record.owner_id] += 1
	_state.reservations[reservation_id].status = "committed"
	return WIRE.outcome(true, "commodity_consumed_for_install", {
		"reservation_id": reservation_id,
		"native_transition": {"instance_id": record.card_instance_id, "expected_locked": true, "next_locked": true, "remove": true},
	})


func private_snapshot(session_id: String, owner_id: String) -> Dictionary:
	if not _valid_owner(session_id, owner_id):
		return WIRE.outcome(false, "invalid_inventory_viewer")
	var cards: Array = _state.cards[owner_id].values().duplicate(true)
	var escrow_count := 0
	var available_count := 0
	for card in cards:
		if not card.locked and card.available_from_batch_id <= _state.batch_ids[owner_id]:
			available_count += 1
	for record in _state.reservations.values():
		if record.owner_id == owner_id and record.status == "reserved":
			escrow_count += 1
	return WIRE.outcome(true, "commodity_private_inventory", {
		"owner_id": owner_id, "cards": cards, "owned_count": cards.size(), "free_slots": 5 - cards.size(),
		"available_count": available_count, "escrow_count": escrow_count,
		"opening_count": _state.opening_counts[owner_id], "acquired_count": _state.acquired_counts[owner_id],
		"installed_count": _state.installed_counts[owner_id], "external_removed_count": _state.external_removed_counts[owner_id],
	})


func capture_state() -> Dictionary:
	return {
		"schema": SCHEMA, "session_id": _state.session_id, "match_id": _state.match_id,
		"owner_ids": _state.owner_ids.duplicate(), "cards": _state.cards.duplicate(true),
		"native_revisions": _state.native_revisions.duplicate(true), "native_fingerprints": _state.native_fingerprints.duplicate(true),
		"batch_ids": _state.batch_ids.duplicate(true), "reservations": _state.reservations.duplicate(true),
		"request_journal": _state.request_journal.duplicate(true), "retired": _state.retired.duplicate(true),
		"seen_cards": _state.seen_cards.duplicate(true), "opening_counts": _state.opening_counts.duplicate(true),
		"acquired_counts": _state.acquired_counts.duplicate(true), "installed_counts": _state.installed_counts.duplicate(true),
		"external_removed_counts": _state.external_removed_counts.duplicate(true),
	}


func restore_state(dto: Dictionary) -> Dictionary:
	if not _valid_state(dto) or dto.session_id != _state.session_id or dto.match_id != _state.match_id \
			or dto.owner_ids != _state.owner_ids:
		return WIRE.outcome(false, "invalid_inventory_checkpoint")
	var fresh := InventoryState.new()
	for field in STATE_FIELDS:
		if field == "schema":
			continue
		fresh.set(field, dto[field].duplicate(true) if typeof(dto[field]) in [TYPE_ARRAY, TYPE_DICTIONARY] else dto[field])
	_state = fresh
	return WIRE.outcome(true, "commodity_inventory_checkpoint_restored")


func _valid_owner(session_id: String, owner_id: String) -> bool:
	return not session_id.is_empty() and session_id == _state.session_id and owner_id in _state.owner_ids


static func valid_native_card(card: Variant, owner_id: String) -> bool:
	return WIRE.closed(card, CARD_FIELDS) and WIRE.identifier(card.instance_id) \
		and card.owner_player_id == owner_id and WIRE.identifier(card.commodity_id) \
		and WIRE.identifier(card.primary_color) and WIRE.integer(card.level, 1, 3) \
		and typeof(card.locked) == TYPE_BOOL and WIRE.integer(card.available_from_batch_id, 1) \
		and WIRE.string_list(card.source_track_instance_ids) and WIRE.string_list(card.claim_receipt_ids) \
		and card.source_track_instance_ids.size() == card.level and card.claim_receipt_ids.size() == card.level


static func _valid_state(dto: Dictionary) -> bool:
	if not WIRE.closed(dto, STATE_FIELDS) or dto.schema != SCHEMA or not WIRE.identifier(dto.session_id) \
			or not WIRE.identifier(dto.match_id) or not WIRE.string_list(dto.owner_ids):
		return false
	for field in STATE_FIELDS:
		if field not in ["schema", "session_id", "match_id", "owner_ids"] and typeof(dto[field]) != TYPE_DICTIONARY:
			return false
	for owner in dto.owner_ids:
		for field in ["cards", "native_revisions", "native_fingerprints", "batch_ids", "opening_counts", "acquired_counts", "installed_counts", "external_removed_counts"]:
			if not dto[field].has(owner) or dto[field].size() != dto.owner_ids.size():
				return false
		if typeof(dto.cards[owner]) != TYPE_DICTIONARY or dto.cards[owner].size() > 5 \
				or not WIRE.integer(dto.native_revisions[owner], -1) or typeof(dto.native_fingerprints[owner]) != TYPE_STRING:
			return false
		for field in ["batch_ids", "opening_counts", "acquired_counts", "installed_counts", "external_removed_counts"]:
			if not WIRE.integer(dto[field][owner], 0):
				return false
		for instance_id in dto.cards[owner]:
			if not valid_native_card(dto.cards[owner][instance_id], owner) \
					or dto.cards[owner][instance_id].instance_id != instance_id or dto.retired.has(instance_id):
				return false
		if dto.opening_counts[owner] + dto.acquired_counts[owner] != dto.cards[owner].size() \
				+ dto.installed_counts[owner] + dto.external_removed_counts[owner]:
			return false
	for reservation_id in dto.reservations:
		var record: Variant = dto.reservations[reservation_id]
		if not WIRE.closed(record, RESERVATION_FIELDS) or record.reservation_id != reservation_id \
				or record.owner_id not in dto.owner_ids or not valid_native_card(record.card, record.owner_id) \
				or record.card_instance_id != record.card.instance_id or not WIRE.identifier(record.request_id) \
				or record.status not in ["reserved", "released", "committed"]:
			return false
		if record.status == "reserved" and (not dto.cards[record.owner_id].has(record.card_instance_id) \
				or not dto.cards[record.owner_id][record.card_instance_id].locked):
			return false
		if not dto.request_journal.has(record.request_id):
			return false
		var linked_journal: Variant = dto.request_journal[record.request_id]
		if not WIRE.closed(linked_journal, ["fingerprint", "result"]) or typeof(linked_journal.result) != TYPE_DICTIONARY \
				or linked_journal.result.get("reservation_id") != reservation_id:
			return false
		if record.status == "committed" and (not dto.retired.has(record.card_instance_id) \
				or dto.retired[record.card_instance_id] != {"owner_id": record.owner_id, "reason": "installed"}):
			return false
	for request_id in dto.request_journal:
		var journal: Variant = dto.request_journal[request_id]
		if not WIRE.identifier(request_id) or not WIRE.closed(journal, ["fingerprint", "result"]) \
				or not WIRE.closed(journal.result, ["accepted", "reason_code", "replayed", "reservation_id", "native_transition"]) \
				or journal.result.accepted != true or journal.result.replayed != false \
				or journal.result.reason_code != "commodity_reserved" \
				or not dto.reservations.has(journal.result.reservation_id):
			return false
		var reservation: Dictionary = dto.reservations[journal.result.reservation_id]
		var request := {"session_id": dto.session_id, "request_id": request_id, "owner_id": reservation.owner_id, "instance_id": reservation.card_instance_id}
		if reservation.request_id != request_id or journal.fingerprint != WIRE.fingerprint(request) \
				or journal.result.native_transition != {"instance_id": reservation.card_instance_id, "expected_locked": false, "next_locked": true, "remove": false}:
			return false
	for instance_id in dto.retired:
		if not WIRE.identifier(instance_id) or not WIRE.closed(dto.retired[instance_id], ["owner_id", "reason"]) \
				or dto.retired[instance_id].owner_id not in dto.owner_ids \
				or dto.retired[instance_id].reason not in ["installed", "native_external_removal"]:
			return false
	for instance_id in dto.seen_cards:
		if not WIRE.identifier(instance_id) or dto.seen_cards[instance_id] not in dto.owner_ids:
			return false
		var owner: String = dto.seen_cards[instance_id]
		if not dto.cards[owner].has(instance_id) and not dto.retired.has(instance_id):
			return false
	for owner in dto.owner_ids:
		var seen_count := 0
		var installed_count := 0
		var removed_count := 0
		for instance_id in dto.seen_cards:
			if dto.seen_cards[instance_id] == owner:
				seen_count += 1
		for instance_id in dto.cards[owner]:
			if dto.seen_cards.get(instance_id) != owner:
				return false
		for instance_id in dto.retired:
			var retired: Dictionary = dto.retired[instance_id]
			if dto.seen_cards.get(instance_id) != retired.owner_id:
				return false
			if retired.owner_id == owner:
				if retired.reason == "installed":
					installed_count += 1
				else:
					removed_count += 1
		if seen_count != dto.opening_counts[owner] + dto.acquired_counts[owner] \
				or installed_count != dto.installed_counts[owner] or removed_count != dto.external_removed_counts[owner]:
			return false
	return true
