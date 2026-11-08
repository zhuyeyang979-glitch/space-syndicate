extends "res://scripts/v076/economy/v076_commodity_runtime_core.gd"

## Isolated candidate save section, NOT a whole-run save or player DTO.
## The caller must restore the other Owner domains at one supported stable
## boundary before allowing play. No UI Continue/Save capability is enabled here.
## Persist this pure Variant with the strict canonical authority Codec;
## Its decoder restores exact ints and verifies canonical bytes; raw JSON is insufficient.
const NATIVE_CORE = preload("res://scripts/v076/economy/v076_commodity_runtime_core.gd")
const SAVE_SECTION_SCHEMA := "v076.native_commodity_save_section_candidate.v1"
const SAVE_SECTION_SCOPE := "native_commodity_core_only"
const SAVE_SECTION_FIELDS := [
	"schema", "scope", "session_id", "match_id", "owner_ids",
	"config_fingerprint", "state", "inventory",
]
const SOURCE_CHECKPOINT_FIELDS := [
	"schema", "session_id", "config_fingerprint", "state", "inventory",
]


## Narrow compatibility capture of an already-running original Native Core.
## capture_checkpoint has its documented normal side effect: recording a
## same-instance issued checkpoint fingerprint. This adapter never fabricates,
## transfers or edits that issued set. Its fingerprint is content integrity,
## not provenance, permission, historical approval or whole-run authority.
static func capture_active_section(core: RefCounted, session_id: String) -> Dictionary:
	if core == null or not is_instance_valid(core) or not (core is NATIVE_CORE) \
			or not WIRE.identifier(session_id):
		return WIRE.outcome(false, "invalid_native_save_source")
	var captured: Variant = core.call("capture_checkpoint", session_id)
	if not WIRE.closed(captured, [
			"accepted", "reason_code", "replayed", "checkpoint", "fingerprint",
		]) or captured.accepted != true or captured.replayed != false \
			or captured.reason_code != "economy_checkpoint_captured" \
			or not _valid_save_fingerprint(captured.fingerprint):
		return WIRE.outcome(false, "native_save_source_capture_rejected")
	var checkpoint: Variant = captured.checkpoint
	if not WIRE.closed(checkpoint, SOURCE_CHECKPOINT_FIELDS) \
			or checkpoint.schema != "v076.commodity_isolated_checkpoint.v2" \
			or checkpoint.session_id != session_id \
			or captured.fingerprint != WIRE.fingerprint(checkpoint) \
			or not WIRE.closed(checkpoint.state, STATE_FIELDS) \
			or not WIRE.closed(checkpoint.inventory, INVENTORY.STATE_FIELDS):
		return WIRE.outcome(false, "invalid_native_save_source_checkpoint")
	var state: Dictionary = checkpoint.state
	var section := {
		"schema": SAVE_SECTION_SCHEMA,
		"scope": SAVE_SECTION_SCOPE,
		"session_id": checkpoint.session_id,
		"match_id": state.match_id,
		"owner_ids": state.owner_ids.duplicate(true) if typeof(state.owner_ids) == TYPE_ARRAY else [],
		"config_fingerprint": checkpoint.config_fingerprint,
		"state": state.duplicate(true),
		"inventory": checkpoint.inventory.duplicate(true),
	}
	if not _valid_save_section_shape(section):
		return WIRE.outcome(false, "invalid_native_save_source_section")
	# Full configuration-sensitive state, Inventory and joint-ledger validation
	# is performed by import_save_section on the separately initialized receiver.
	return WIRE.outcome(true, "native_commodity_active_section_captured", {
		"section": section,
		"fingerprint": WIRE.fingerprint(section),
	})


## Capture this candidate instance without changing the old issued checkpoint
## set. All data is detached; receipt arrays retain their authoritative order.
func export_save_section(session_id: String) -> Dictionary:
	if not _valid_session(session_id) or not _valid_save_fingerprint(_config.config_fingerprint):
		return WIRE.outcome(false, "invalid_native_save_session")
	var state := _state_dto()
	var inventory: Dictionary = _inventory.capture_state()
	if not _validate_state(state):
		return WIRE.outcome(false, "invalid_native_save_export_state")
	var staged_inventory = INVENTORY.new()
	var initialized: Dictionary = staged_inventory.begin_session(
		_state.session_id, _state.match_id, _state.owner_ids,
	)
	if not initialized.accepted:
		return WIRE.outcome(false, "invalid_native_save_export_identity")
	var restored: Dictionary = staged_inventory.restore_state(inventory)
	if not restored.accepted:
		return WIRE.outcome(false, "invalid_native_save_export_inventory")
	if not _validate_joint_state(state, inventory):
		return WIRE.outcome(false, "native_save_export_ledgers_disagree")
	var section := {
		"schema": SAVE_SECTION_SCHEMA,
		"scope": SAVE_SECTION_SCOPE,
		"session_id": _state.session_id,
		"match_id": _state.match_id,
		"owner_ids": _state.owner_ids.duplicate(true),
		"config_fingerprint": _config.config_fingerprint,
		"state": state,
		"inventory": inventory,
	}
	if not _valid_save_section_shape(section):
		return WIRE.outcome(false, "invalid_native_save_export_section")
	return WIRE.outcome(true, "native_commodity_save_section_exported", {
		"section": section,
		"fingerprint": WIRE.fingerprint(section),
	})


## Receiver must already have begun the same session/match/owner/config, but
## remain entirely fresh. This distinct import does not weaken the inherited
## same-instance rollback guard and never reads/writes its issued cache.
## expected_fingerprint must come from the caller's verified local save wrapper.
## Matching that digest proves only content integrity, never authorization.
func import_save_section(session_id: String, section: Dictionary, expected_fingerprint: String) -> Dictionary:
	if not _valid_save_fingerprint(expected_fingerprint):
		return WIRE.outcome(false, "invalid_native_save_fingerprint")
	if not _valid_save_section_shape(section):
		return WIRE.outcome(false, "invalid_native_save_section_shape")
	if not _valid_session(session_id) or section.session_id != session_id \
			or section.match_id != _state.match_id or section.owner_ids != _state.owner_ids \
			or section.config_fingerprint != _config.config_fingerprint:
		return WIRE.outcome(false, "native_save_identity_or_config_mismatch")
	if WIRE.fingerprint(section) != expected_fingerprint:
		return WIRE.outcome(false, "native_save_fingerprint_mismatch")
	if not _fresh_save_receiver():
		return WIRE.outcome(false, "native_save_receiver_must_be_fresh")
	if not _validate_state(section.state):
		return WIRE.outcome(false, "invalid_native_save_section_state")
	if section.state.world_tick < _state.world_tick:
		return WIRE.outcome(false, "native_save_clock_predates_receiver")
	# Stage both domains before any live mutation. Inventory.restore_state uses
	# its unchanged closed identity/escrow/journal/conservation validators.
	var staged_inventory = INVENTORY.new()
	var initialized: Dictionary = staged_inventory.begin_session(
		_state.session_id, _state.match_id, _state.owner_ids,
	)
	if not initialized.accepted:
		return WIRE.outcome(false, "invalid_native_save_receiver_identity")
	var restored: Dictionary = staged_inventory.restore_state(section.inventory)
	if not restored.accepted:
		return WIRE.outcome(false, "invalid_native_save_section_inventory")
	if not _validate_joint_state(section.state, section.inventory):
		return WIRE.outcome(false, "native_save_section_ledgers_disagree")
	var staged_state := EconomyState.new()
	for field in STATE_FIELDS:
		if field == "schema":
			continue
		var value: Variant = section.state[field]
		staged_state.set(field, value.duplicate(true) if typeof(value) in [TYPE_ARRAY, TYPE_DICTIONARY] else value)
	_state = staged_state
	_inventory = staged_inventory
	_rebuild_indexes()
	return WIRE.outcome(true, "native_commodity_save_section_imported", {
		"fingerprint": expected_fingerprint,
	})


func _fresh_save_receiver() -> bool:
	if _state.current_tick != -1 or _state.facts_revision != -1 \
			or _state.facts_fingerprint != "" or not WIRE.integer(_state.world_tick, 0):
		return false
	for field in [
			"facilities", "warehouse_buffers", "warehouse_rates", "routes",
			"installations", "bindings", "stocks", "sale_receipts",
			"transfer_receipts", "gdp_remainders", "locks", "last_clock_result",
		]:
		if not _state.get(field).is_empty():
			return false
	var zero_gdp: Dictionary = {}
	for owner_id in _state.owner_ids:
		zero_gdp[owner_id] = WIRE.zero_colors(_config.colors)
	if _state.gdp_totals_milli != zero_gdp:
		return false
	var fresh_inventory = INVENTORY.new()
	var initialized: Dictionary = fresh_inventory.begin_session(
		_state.session_id, _state.match_id, _state.owner_ids,
	)
	return initialized.accepted and _inventory.capture_state() == fresh_inventory.capture_state()


static func _valid_save_section_shape(section: Variant) -> bool:
	if not WIRE.closed(section, SAVE_SECTION_FIELDS) \
			or section.schema != SAVE_SECTION_SCHEMA or section.scope != SAVE_SECTION_SCOPE \
			or not WIRE.identifier(section.session_id) or not WIRE.identifier(section.match_id) \
			or not WIRE.string_list(section.owner_ids) \
			or not _valid_save_fingerprint(section.config_fingerprint) \
			or not WIRE.closed(section.state, STATE_FIELDS) \
			or not WIRE.closed(section.inventory, INVENTORY.STATE_FIELDS):
		return false
	return section.state.schema == SCHEMA and section.inventory.schema == INVENTORY.SCHEMA \
		and section.state.session_id == section.session_id \
		and section.state.match_id == section.match_id \
		and section.state.owner_ids == section.owner_ids \
		and section.inventory.session_id == section.session_id \
		and section.inventory.match_id == section.match_id \
		and section.inventory.owner_ids == section.owner_ids


static func _valid_save_fingerprint(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING or value.length() != 64:
		return false
	for index in range(value.length()):
		if not value.substr(index, 1) in "0123456789abcdef":
			return false
	return true
