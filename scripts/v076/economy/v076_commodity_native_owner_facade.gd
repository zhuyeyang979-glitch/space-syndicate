extends RefCounted

## E-only narrow facade: routes to real, already session-bound per-owner DBG ports.
## It does not edit native state, impersonate a viewer, import Save, or bind sessions
## inside DBG. Owner stages/binds the actual native participants before configure.
const WIRE = preload("v076_commodity_wire.gd")
const INVENTORY = preload("v076_commodity_inventory_transaction.gd")
const METHODS := ["commodity_install_authority_view", "commodity_install_capture_checkpoint", "commodity_install_restore_checkpoint", "commodity_install_apply_transition"]
const VIEW_FIELDS := ["accepted", "reason_code", "replayed", "owner_player_id", "batch_id", "native_revision", "cards"]

var _session_id: String = ""
var _owners: Array = []
var _ports: Dictionary = {}
var _issued: Dictionary = {}


func configure(session_id: String, owner_ids: Array, native_ports_by_owner: Dictionary) -> Dictionary:
	if not _session_id.is_empty() or not WIRE.identifier(session_id) \
			or not WIRE.string_list(owner_ids) or native_ports_by_owner.size() != owner_ids.size():
		return WIRE.outcome(false, "commodity_native_facade_invalid_registration")
	for owner_id in owner_ids:
		var port_value: Variant = native_ports_by_owner.get(owner_id)
		# Never cast an object Variant until its actual lifetime is verified.
		if typeof(port_value) != TYPE_OBJECT or not is_instance_valid(port_value):
			return WIRE.outcome(false, "commodity_native_facade_participant_missing")
		var port: Object = port_value
		for method in METHODS:
			if not port.has_method(method):
				return WIRE.outcome(false, "commodity_native_facade_participant_port_missing")
		var view := _call(port, "commodity_install_authority_view", [session_id, owner_id])
		if not _valid_view(view, owner_id):
			return WIRE.outcome(false, "commodity_native_facade_participant_session_mismatch")
	_session_id = session_id
	_owners = owner_ids.duplicate()
	_ports = native_ports_by_owner.duplicate()
	_issued = {}
	return WIRE.outcome(true, "commodity_native_facade_candidate_configured", {"production_ready": false})


func commodity_install_authority_view(session_id: String, owner_id: String) -> Dictionary:
	if not _registered(session_id, owner_id):
		return WIRE.outcome(false, "commodity_native_facade_viewer_rejected")
	var view := _call(_ports[owner_id], "commodity_install_authority_view", [session_id, owner_id])
	return view if _valid_view(view, owner_id) else WIRE.outcome(false, "commodity_native_facade_invalid_owner_view")


func commodity_install_capture_checkpoint(session_id: String) -> Dictionary:
	if session_id != _session_id or _session_id.is_empty():
		return WIRE.outcome(false, "commodity_native_facade_session_rejected")
	var rows: Dictionary = {}
	for owner_id in _owners:
		if not _registered(session_id, owner_id):
			return WIRE.outcome(false, "commodity_native_facade_participant_missing")
		var captured := _call(_ports[owner_id], "commodity_install_capture_checkpoint", [session_id])
		if not _accepted(captured) or typeof(captured.get("checkpoint")) != TYPE_DICTIONARY:
			return WIRE.outcome(false, "commodity_native_facade_checkpoint_unavailable")
		rows[owner_id] = captured.checkpoint.duplicate(true)
	var packet := {"schema": "v076.commodity_native_owner_facade_checkpoint.v1", "session_id": session_id, "by_owner": rows}
	_issued[WIRE.fingerprint(packet)] = true
	return WIRE.outcome(true, "commodity_native_facade_checkpoint_captured", {"checkpoint": packet})


func commodity_install_restore_checkpoint(session_id: String, checkpoint: Dictionary) -> Dictionary:
	if session_id != _session_id or _session_id.is_empty() \
			or not WIRE.closed(checkpoint, ["schema", "session_id", "by_owner"]) \
			or not _issued.has(WIRE.fingerprint(checkpoint)) \
			or checkpoint.session_id != session_id \
			or checkpoint.schema != "v076.commodity_native_owner_facade_checkpoint.v1":
		return WIRE.outcome(false, "commodity_native_facade_checkpoint_not_issued_here")
	var all_restored := true
	# All packets are same-instance issued. If a participant still rejects, try the
	# other restores and report a joint failure; the enclosing Bridge blocks use.
	for owner_id in _owners:
		if not _registered(session_id, owner_id):
			all_restored = false
			continue
		var result := _call(_ports[owner_id], "commodity_install_restore_checkpoint", [session_id, checkpoint.by_owner[owner_id]])
		if not _accepted(result):
			all_restored = false
	return WIRE.outcome(all_restored, "commodity_native_facade_checkpoint_restored" if all_restored else "commodity_native_facade_joint_restore_failed")


func commodity_install_apply_transition(session_id: String, operation_id: String, owner_id: String, expected_native_card: Dictionary, transition: Dictionary) -> Dictionary:
	if not _registered(session_id, owner_id) or not WIRE.identifier(operation_id) \
			or not INVENTORY.valid_native_card(expected_native_card, owner_id) or not WIRE.pure(transition):
		return WIRE.outcome(false, "commodity_native_facade_transition_owner_rejected")
	# Only the native authority can commit and issue a proof. The facade cannot
	# turn an isolated Core proposal or a prepared candidate receipt into success.
	return _call(_ports[owner_id], "commodity_install_apply_transition", [session_id, operation_id, owner_id, expected_native_card.duplicate(true), transition.duplicate(true)])


func _registered(session_id: String, owner_id: String) -> bool:
	return not _session_id.is_empty() and session_id == _session_id and owner_id in _owners \
		and _ports.has(owner_id) and is_instance_valid(_ports[owner_id])


func _valid_view(view: Dictionary, owner_id: String) -> bool:
	if not WIRE.closed(view, VIEW_FIELDS) or not _accepted(view) \
			or not WIRE.identifier(view.owner_player_id) or view.owner_player_id != owner_id \
			or not WIRE.integer(view.batch_id, 1) or not WIRE.integer(view.native_revision, 0) \
			or typeof(view.cards) != TYPE_ARRAY or view.cards.size() > 5:
		return false
	var seen: Dictionary = {}
	for card in view.cards:
		if not INVENTORY.valid_native_card(card, owner_id) or seen.has(card.instance_id):
			return false
		seen[card.instance_id] = true
	return true


func _call(port: Object, method: String, args: Array) -> Dictionary:
	if not is_instance_valid(port) or not port.has_method(method):
		return {}
	var result: Variant = port.callv(method, args)
	return result.duplicate(true) if typeof(result) == TYPE_DICTIONARY and WIRE.pure(result) else {}


func _accepted(out: Dictionary) -> bool:
	return typeof(out.get("accepted")) == TYPE_BOOL and bool(out.accepted) \
		and typeof(out.get("reason_code")) == TYPE_STRING and typeof(out.get("replayed")) == TYPE_BOOL
