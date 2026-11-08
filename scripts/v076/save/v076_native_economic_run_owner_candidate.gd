extends "res://scripts/v075_runtime/v075_runtime_owner.gd"
## Isolated economic whole-run Owner proposal. Default Owner/Scene remain unchanged.
## Caller MUST stage a new unpublished Scene; this is not an active-Owner replacement API.
const SaveNative := preload("res://scripts/v076/economy/v076_native_commodity_save_section_candidate.gd")
const AcquisitionSave := preload("res://scripts/v076/economy/v076_native_acquisition_participant_save_candidate.gd")
const NativeInstallSave := preload("res://scripts/v076/save/v076_native_commodity_install_save_candidate.gd")
const SolarSave := preload("res://scripts/v076/save/v076_legacy_solar_save_section_candidate.gd")
const EconomicCombatSave := preload("res://scripts/v076/save/v076_native_economic_combat_save_candidate.gd")
const SkillNative := preload("res://scripts/v075/monster/v075_monster_private_skill_core.gd")
const CandidateLegacyCodec := preload("res://scripts/v076/save/v076_candidate_legacy_authority_codec.gd")
const CandidateSourceGuard := preload("res://scripts/v076/save/v076_native_run_source_binding_guard_candidate.gd")
const OWNER_SAVE_SCHEMA := "v076.economic_owner_save_candidate.v1"
const OWNER_SAVE_FIELDS := ["schema", "scope", "privacy_scope", "identity", "lifecycle", "ai", "native_owner", "witnesses", "track", "dbg", "asset", "public_batch", "facility", "solar", "acquisition", "native", "native_install", "time_authority", "victory_authority", "combat"]
const IDENTITY_FIELDS := ["match_id", "match_sequence", "seed", "player_ids", "local_player_id", "map_id", "map_fingerprint", "commodity_session", "commodity_policy", "requested_setup"]
var _candidate_expected_restore_identity: Dictionary = {}
var _candidate_imported := false

func candidate_prepare_identity_for_restore(identity: Dictionary) -> Dictionary:
	if _phase != "idle" or not _match_id.is_empty() or not _candidate_expected_restore_identity.is_empty():
		return _candidate_result(false, "restore_requires_idle_unpublished_owner")
	if not _candidate_identity_shape(identity) or identity.match_id != _runtime_match_id(identity.seed, identity.match_sequence):
		return _candidate_result(false, "restore_identity_invalid")
	_candidate_expected_restore_identity = identity.duplicate(true)
	_match_sequence = identity.match_sequence - 1
	return _candidate_result(true, "restore_identity_prepared")

func candidate_trusted_native_config() -> Dictionary:
	var definitions: Array = []
	for definition_id in _alpha01_commodity_track_definition_ids():
		var row: Dictionary = DBG_CORE.CARD_RUNTIME_CATALOG_V06.card_snapshot(str(definition_id))
		var machine: Dictionary = row.get("machine", {}) as Dictionary
		var rank: int = _v076_commodity_catalog_rank_one(machine.get("rank"))
		if rank != 1:
			return {}
		definitions.append({"commodity_id": machine.get("card_id"), "primary_color": machine.get("industry_id"), "level": rank})
	var profile: Dictionary = CommodityCandidateProfile.build_runtime_config(definitions)
	return (profile.get("config", {}) as Dictionary).duplicate(true) if bool(profile.get("accepted", false)) else {}

func candidate_save_boundary_reason() -> String:
	if _phase != "submission" or _match_id.is_empty() or _batch_number < 1:
		return "save_requires_unresolved_submission_phase"
	if not _v076_commodity_enabled() or not _v076_chapter_start_contract.is_empty():
		return "save_requires_standard_native_economy_candidate"
	if not _v076_ai_pending_state.is_empty() or _v076_ai_pending_lane_active or _v076_batch_completion_armed:
		return "save_waits_for_owner_tick_continuation"
	if _v076_damage_plan_job != null or _v076_projection_pending() or _v076_tail_capture_active:
		return "save_waits_for_owned_worker_or_projection"
	if _v076_batch_maintenance.is_valid() and bool((_v076_batch_maintenance.call("status") as Dictionary).get("active", false)):
		return "save_waits_for_batch_maintenance"
	if not _v076_production_asset_reservations.is_empty() or not _v076_production_military_submission_by_uid.is_empty() or _v076_batch_has_pending_private_direct_action_assets():
		return "save_private_direct_action_not_supported"
	# Completed submission-time install reserves are supported, never released here.
	# Their closed Native/Bridge/DBG/Owner/zero-fee bindings are checked at capture.
	if _v076_commodity_bridge._blocked:
		return "save_native_install_bridge_blocked"
	if bool(_locked_by_player.get(_local_player_id, false)):
		return "save_requires_local_submission_still_open"
	if not _final_settlement.is_empty():
		return "save_terminal_qualification_not_supported"
	for actor_id in _player_ids:
		for row in _queued_by_player.get(actor_id, []) as Array:
			if not (row is Dictionary) or row.get("action_domain", "facility") not in ["facility", "commodity"]:
				return "save_queued_action_domain_not_supported"
	var cb: Dictionary = _combat_owner.call("_checkpoint_state") as Dictionary
	return _candidate_empty_combat_reason(cb)

func save_candidate_capture_state() -> Dictionary:
	var boundary_reason: String = candidate_save_boundary_reason()
	if not boundary_reason.is_empty():
		return _candidate_result(false, boundary_reason)
	var dbg_sections: Dictionary = {}
	for actor_id in _player_ids:
		var saved: Dictionary = _dbg_by_player[actor_id].call("to_save_state") as Dictionary
		if saved.is_empty():
			return _candidate_result(false, "dbg_save_unavailable")
		dbg_sections[actor_id] = saved
	var acquisition: Dictionary = AcquisitionSave.capture_acquisition_participants(self)
	if not bool(acquisition.get("accepted", false)):
		return _candidate_result(false, str(acquisition.get("reason_code", "acquisition_save_rejected")))
	var native: Dictionary = SaveNative.capture_active_section(_v076_commodity_core, _v076_commodity_session)
	if not bool(native.get("accepted", false)):
		return _candidate_result(false, str(native.get("reason_code", "native_save_rejected")))
	var native_install: Dictionary = NativeInstallSave.capture_native_install_section(
		_v076_commodity_core, _v076_commodity_bridge, _v076_commodity_facade, _dbg_by_player,
		_v076_commodity_session, _player_ids, _batch_number,
		_queued_by_player, _locked_by_player, _v076_commodity_reservations,
		_asset_state, _facility_state
	)
	if not bool(native_install.get("accepted", false)):
		return _candidate_result(false, str(native_install.get("reason_code", "native_install_save_rejected")))
	if not _combat_owner.has_method("candidate_capture_economic_state"):
		return _candidate_result(false, "economic_combat_save_surface_missing")
	var combat_capture: Dictionary = _combat_owner.call("candidate_capture_economic_state") as Dictionary
	if not bool(combat_capture.get("accepted", false)):
		return _candidate_result(false, str(combat_capture.get("reason_code", "economic_combat_save_rejected")))
	var solar_packed: Dictionary = SolarSave.pack(SOLAR_VICTORY_CORE.to_save_state(_solar_state))
	if not bool(solar_packed.get("accepted", false)):
		return _candidate_result(false, str(solar_packed.get("reason_code", "solar_save_rejected")))
	var state: Dictionary = {
		"schema": OWNER_SAVE_SCHEMA, "scope": "economic_whole_run_owner_candidate", "privacy_scope": "authority_secret",
		"identity": _candidate_identity(), "lifecycle": _candidate_lifecycle(), "ai": _candidate_ai(),
		"native_owner": _candidate_native_owner(), "witnesses": _candidate_witnesses(),
		"track": _track_core.call("save_state_v1"), "dbg": dbg_sections,
		"asset": ASSET_BATCH_CORE.to_save_state(_asset_state),
		"public_batch": _facility_state.duplicate(true),
		"facility": FacilityCore.to_save_state(PublicActionBatchCore.facility_substate(_facility_state)),
		"solar": solar_packed.section,
		"acquisition": acquisition.section, "native": native.section,
		"native_install": native_install.section,
		"time_authority": {"ledger": _time_authority._ledger.duplicate(true), "sequence": _time_authority._sequence},
		"victory_authority": {"issuer_instance_id": _victory_authority._issuer_instance_id, "current_source_revision": _victory_authority._current_source_revision, "issued_proofs": _victory_authority._issued_proofs.duplicate(true)},
		"combat": combat_capture.state,
	}
	var reason: String = _candidate_shape_reason(state)
	if not reason.is_empty():
		return _candidate_result(false, reason)
	var result: Dictionary = _candidate_result(true, "economic_owner_captured")
	result["state"] = state
	return result

func restore_candidate_apply_state(state: Dictionary, trusted_native_config: Dictionary = {}) -> Dictionary:
	# Only this new Scene's trusted genesis has run. No old active Scene is touched.
	if _candidate_imported or _candidate_expected_restore_identity.is_empty() or _phase != "submission" or _batch_number != 1:
		return _candidate_result(false, "restore_requires_fresh_validated_candidate_genesis")
	var reason: String = _candidate_shape_reason(state)
	if not reason.is_empty():
		return _candidate_result(false, reason)
	var identity: Dictionary = state.identity
	if identity != _candidate_expected_restore_identity or not _candidate_same_genesis(identity):
		return _candidate_result(false, "restore_trusted_genesis_identity_mismatch")
	var current_config: Dictionary = candidate_trusted_native_config()
	if current_config.is_empty() or (not trusted_native_config.is_empty() and var_to_bytes(trusted_native_config) != var_to_bytes(current_config)):
		return _candidate_result(false, "restore_trusted_native_configuration_mismatch")
	state = state.duplicate(true)
	var lifecycle: Dictionary = state.lifecycle
	var fresh_track: RefCounted = _create_track_core()
	var restored_track: Dictionary = fresh_track.call("restore_save_state_v1", state.track) as Dictionary
	if not bool(restored_track.get("accepted", false)):
		return _candidate_result(false, "restore_track_rejected")
	var fresh_dbg: Dictionary = {}
	for actor_id in _player_ids:
		var deck: RefCounted = DBG_CORE.new()
		var initialized: Dictionary = deck.call("initialize", actor_id, _seed + (_player_ids.find(actor_id) + 1) * 104729) as Dictionary
		if not bool(initialized.get("initialized", false)):
			return _candidate_result(false, "restore_dbg_genesis_rejected")
		# Existing clock binding contract is genesis-only; bind before saved batch import.
		if _v076_world_time_enabled and not bool((deck.call("bind_maintenance_clock_v1", _v076_time_kernel, _match_id) as Dictionary).get("bound", false)):
			return _candidate_result(false, "restore_dbg_kernel_genesis_binding_rejected")
		var applied: Dictionary = deck.call("apply_save_state", state.dbg[actor_id]) as Dictionary
		if not bool(applied.get("applied", false)):
			return _candidate_result(false, "restore_dbg_rejected")
		var bound: Dictionary = deck.call("bind_unified_track_receipt_authority", fresh_track) as Dictionary
		if not bool(bound.get("bound", false)):
			return _candidate_result(false, "restore_dbg_track_binding_rejected")
		fresh_dbg[actor_id] = deck
	var asset_restored: Dictionary = ASSET_BATCH_CORE.restore_save_state(state.asset)
	var facility_restored: Dictionary = FacilityCore.restore_save_state(state.facility)
	var solar_unpacked: Dictionary = SolarSave.unpack(state.solar)
	if not bool(solar_unpacked.get("accepted", false)):
		return _candidate_result(false, str(solar_unpacked.get("reason_code", "restore_solar_rejected")))
	var solar_restored: Dictionary = solar_unpacked.restored_state
	if not bool(asset_restored.get("restored", false)) or not bool(facility_restored.get("restored", false)) or solar_restored.is_empty():
		return _candidate_result(false, "restore_domain_save_validation_rejected")
	var asset: Dictionary = asset_restored.state
	var public_batch: Dictionary = state.public_batch.duplicate(true)
	if not bool(PublicActionBatchCore.validation_report(public_batch).get("valid", false)) or var_to_bytes(PublicActionBatchCore.facility_substate(public_batch)) != var_to_bytes(facility_restored.state):
		return _candidate_result(false, "restore_public_batch_facility_mismatch")
	reason = _candidate_joint_submission_reason(state, asset, public_batch, fresh_dbg)
	if not reason.is_empty():
		return _candidate_result(false, reason)
	var acquired: Dictionary = AcquisitionSave.stage_acquisition_participants(state.acquisition, fresh_track, fresh_dbg, _player_ids, lifecycle.batch_number)
	if not bool(acquired.get("accepted", false)):
		return _candidate_result(false, str(acquired.get("reason_code", "restore_acquisition_rejected")))
	var fresh_native: RefCounted = SaveNative.new()
	var started: Dictionary = fresh_native.call("begin_session", identity.commodity_session, _match_id, _player_ids, current_config, 0) as Dictionary
	if not bool(started.get("accepted", false)):
		return _candidate_result(false, "restore_native_begin_rejected")
	var native_import: Dictionary = fresh_native.call("import_save_section", identity.commodity_session, state.native, CommodityWire.fingerprint(state.native)) as Dictionary
	if not bool(native_import.get("accepted", false)):
		return _candidate_result(false, "restore_native_section_rejected")
	if state.native.state.current_tick != lifecycle.last_committed_tick or state.native.state.world_tick != state.native_owner.world_tick or state.native.state.facts_revision != state.native_owner.facts_revision:
		return _candidate_result(false, "restore_native_owner_clock_mismatch")
	for actor_id in _player_ids:
		var deck: RefCounted = fresh_dbg[actor_id]
		if not bool((deck.call("commodity_install_bind_session", identity.commodity_session) as Dictionary).get("accepted", false)):
			return _candidate_result(false, "restore_dbg_native_session_rejected")
	var facade: RefCounted = CommodityNativeFacade.new()
	if not bool((facade.call("configure", identity.commodity_session, _player_ids, fresh_dbg) as Dictionary).get("accepted", false)):
		return _candidate_result(false, "restore_native_facade_rejected")
	var bridge: RefCounted = CommodityInstallBridge.new()
	if not bool((bridge.call("bind_session", fresh_native, facade, identity.commodity_session, _player_ids) as Dictionary).get("accepted", false)):
		return _candidate_result(false, "restore_native_bridge_rejected")
	# Import only closed install sidecars after the original fresh session bindings.
	# Every active inventory reserve must match exactly one locked commodity queue,
	# original unlocked hold/card/target/mode, DBG native receipt and zero Asset fee.
	var install_staged: Dictionary = NativeInstallSave.stage_native_install_section(
		state.native_install, fresh_native, bridge, facade, fresh_dbg,
		identity.commodity_session, _player_ids, lifecycle.batch_number,
		lifecycle.queued_by_player, lifecycle.locked_by_player, state.native_owner.reservations,
		asset, public_batch
	)
	if not bool(install_staged.get("accepted", false)):
		return _candidate_result(false, str(install_staged.get("reason_code", "restore_native_install_rejected")))
	var fresh_time := TrustedTimeAuthority.new()
	reason = _candidate_time_authority_reason(state.time_authority)
	if not reason.is_empty():
		return _candidate_result(false, reason)
	fresh_time._ledger = state.time_authority.ledger.duplicate(true)
	fresh_time._sequence = state.time_authority.sequence
	var fresh_asset: RefCounted = ASSET_BATCH_CORE.new()
	if not bool((fresh_asset.call("bind_time_attestation_authority", fresh_time) as Dictionary).get("bound", false)):
		return _candidate_result(false, "restore_time_authority_binding_rejected")
	var witness_integrity: Dictionary = _facility_effect_integrity_report(state.witnesses.processed_facility_damage_intents, state.witnesses.facility_effect_commit_witness, state.witnesses.facility_damage_bridge_state)
	if not bool(witness_integrity.get("green", false)):
		return _candidate_result(false, "restore_facility_exact_once_witnesses_invalid")
	var fresh_victory := VictoryAuthority.new(_match_id)
	reason = _candidate_victory_authority_reason(state.victory_authority)
	if not reason.is_empty():
		return _candidate_result(false, reason)
	fresh_victory._current_source_revision = state.victory_authority.current_source_revision
	fresh_victory._issued_proofs = state.victory_authority.issued_proofs.duplicate(true)
	reason = _candidate_combat_restore_reason(state.combat, lifecycle.batch_number)
	if not reason.is_empty():
		return _candidate_result(false, reason)
	var sun: Vector3 = _candidate_sun_for_submission(lifecycle.batch_number)
	var sun_rows: Dictionary = MapGenesis.geometric_solar_by_region(_map_genesis_receipt, sun)
	var sunlit: Dictionary = {}
	for region_id in _runtime_region_ids():
		sunlit[region_id] = (sun_rows.get(region_id, {}) as Dictionary).get("solar_state", "dark") == "sunlit"
	if sunlit != lifecycle.region_sunlit:
		return _candidate_result(false, "restore_solar_genesis_projection_mismatch")
	# Last rejecting operation: the already-initialized child belongs exclusively
	# to this unpublished fresh candidate Scene. Its importer validates fully before
	# assigning; failures never touch the active old Scene or child authority.
	if not _combat_owner.has_method("candidate_import_economic_state"):
		return _candidate_result(false, "economic_combat_restore_surface_missing")
	var combat_import: Dictionary = _combat_owner.call("candidate_import_economic_state", state.combat, state.combat.section_fingerprint) as Dictionary
	if not bool(combat_import.get("accepted", false)):
		return _candidate_result(false, str(combat_import.get("reason_code", "economic_combat_restore_rejected")))
	# COMMIT: every operation that can reject finished on fresh private objects.
	# Existing Combat child is this unpublished candidate Scene's own child.
	_track_core = fresh_track
	_dbg_by_player = fresh_dbg
	_cash_by_player = acquired.staged.cash_by_player
	_acquisition_routers = acquired.staged.acquisition_routers
	_track_port = acquired.staged.track_port
	_time_authority = fresh_time
	_asset_core = fresh_asset
	_asset_state = asset
	_facility_state = public_batch
	_solar_state = solar_restored
	_victory_authority = fresh_victory
	_v076_commodity_core = fresh_native
	_v076_commodity_facade = facade
	_v076_commodity_bridge = bridge
	_v076_commodity_session = identity.commodity_session
	_candidate_apply_lifecycle(lifecycle)
	_candidate_apply_ai(state.ai)
	_candidate_apply_native_owner(state.native_owner)
	_candidate_apply_witnesses(state.witnesses)
	_current_sun_direction = sun
	# Rebuild derived caches; do not apply solar intents, refresh assets, or begin a batch.
	_sync_asset_balances()
	_sync_facility_slots()
	_v076_commodity_facts_dirty = state.native_owner.facts_dirty
	_clear_v075_submission_caches()
	_clear_v075_track_projection_cache()
	_invalidate_v075_snapshot_caches()
	_candidate_imported = true
	return _candidate_result(true, "economic_owner_restored_staged")

func _candidate_identity() -> Dictionary:
	return {"match_id": _match_id, "match_sequence": _match_sequence, "seed": _seed,
		"player_ids": _player_ids.duplicate(), "local_player_id": _local_player_id,
		"map_id": _map_genesis_receipt.get("map_id"), "map_fingerprint": _map_genesis_receipt.get("map_fingerprint"),
		"commodity_session": _v076_commodity_session, "commodity_policy": _v076_commodity_policy,
		"requested_setup": _v076_commodity_requested_setup.duplicate(true)}

func _candidate_lifecycle() -> Dictionary:
	return {
		"phase": _phase,
		"batch_number": _batch_number,
		"submission_identity_sequence": _submission_identity_sequence,
		"clock_msec": _clock_msec,
		"opened_at_msec": _opened_at_msec,
		"submission_deadline_msec": _submission_deadline_msec,
		"hidden_order": _hidden_order,
		"queued_by_player": _queued_by_player,
		"locked_by_player": _locked_by_player,
		"maintenance_done": _maintenance_done,
		"public_history": _public_history,
		"public_progress_points": _public_progress_points,
		"final_settlement": _final_settlement,
		"automate_local_human": _automate_local_human,
		"accelerated": _accelerated,
		"ai_submission_started": _ai_submission_started,
		"victory_qualification_latched": _victory_qualification_latched,
		"victory_settlement_pending": _victory_settlement_pending,
		"victory_qualification_source_revision": _victory_qualification_source_revision,
		"victory_qualification_batch_number": _victory_qualification_batch_number,
		"terminal_drain_started_tick": _terminal_drain_started_tick,
		"terminal_drain_deadline_tick": _terminal_drain_deadline_tick,
		"region_sunlit": _region_sunlit,
		"world_time_enabled": _v076_world_time_enabled,
		"last_committed_tick": _v076_last_committed_tick,
		"last_track_advance_msec": _v076_last_track_advance_msec,
		"last_track_advance_sequence": _v076_last_track_advance_sequence,
	}.duplicate(true)

func _candidate_ai() -> Dictionary:
	return {
		"acquisition_opportunities": _v075_acquisition_opportunities,
		"acquisition_facility_count": _v075_acquisition_facility_count,
		"acquisition_monster_count": _v075_acquisition_monster_count,
		"acquisition_military_count": _v075_acquisition_military_count,
		"acquisition_deferred_count": _v075_acquisition_deferred_count,
		"acquisition_last_domain": _v075_acquisition_last_domain,
		"acquisition_facility_since_combat": _v075_acquisition_facility_since_combat,
		"acquisition_last_combat_opportunity": _v075_acquisition_last_combat_opportunity,
		"ai_public_action_by_actor": _v075_ai_public_action_by_actor,
		"ai_observation_count_by_actor": _v075_ai_observation_count_by_actor,
		"ai_observation_witness_by_actor": _v075_ai_observation_witness_by_actor,
		"ai_observation_witness_sequence": _v075_ai_observation_witness_sequence,
		"ai_public_action_sequence": _v075_ai_public_action_sequence,
	}.duplicate(true)

func _candidate_native_owner() -> Dictionary:
	return {
		"facts_revision": _v076_commodity_facts_revision,
		"world_tick": _v076_commodity_world_tick,
		"facts_dirty": _v076_commodity_facts_dirty,
		"reservations": _v076_commodity_reservations,
		"gdp_cache": _v076_commodity_gdp_cache,
	}.duplicate(true)

func _candidate_witnesses() -> Dictionary:
	return {
		"processed_facility_damage_intents": _processed_facility_damage_intents,
		"facility_effect_commit_witness": _facility_effect_commit_witness,
		"facility_damage_bridge_state": _facility_damage_bridge_state,
		"combat_public_history": _combat_public_history,
		"combat_request_sequence": _combat_request_sequence,
		"combat_autonomy_completed_batch_id": _combat_autonomy_completed_batch_id,
		"last_asset_consequence_witness": _v076_last_asset_consequence_witness,
		"military_consequence_fingerprint_by_id": _v076_military_consequence_fingerprint_by_id,
		"monster_production_receipt_fingerprint_by_id": _v076_monster_production_receipt_fingerprint_by_id,
		"deck_lifecycle_receipt_ids": _v076_deck_lifecycle_receipt_ids,
	}.duplicate(true)


func _candidate_apply_lifecycle(s: Dictionary) -> void:
	_phase = s.phase
	_batch_number = s.batch_number
	_submission_identity_sequence = s.submission_identity_sequence
	_clock_msec = s.clock_msec
	_opened_at_msec = s.opened_at_msec
	_submission_deadline_msec = s.submission_deadline_msec
	_hidden_order.assign(s.hidden_order)
	_queued_by_player = s.queued_by_player
	_locked_by_player = s.locked_by_player
	_maintenance_done = s.maintenance_done
	_public_history = s.public_history
	_public_progress_points = s.public_progress_points
	_final_settlement = s.final_settlement
	_automate_local_human = s.automate_local_human
	_accelerated = s.accelerated
	_ai_submission_started = s.ai_submission_started
	_victory_qualification_latched = s.victory_qualification_latched
	_victory_settlement_pending = s.victory_settlement_pending
	_victory_qualification_source_revision = s.victory_qualification_source_revision
	_victory_qualification_batch_number = s.victory_qualification_batch_number
	_terminal_drain_started_tick = s.terminal_drain_started_tick
	_terminal_drain_deadline_tick = s.terminal_drain_deadline_tick
	_region_sunlit = s.region_sunlit
	_v076_world_time_enabled = s.world_time_enabled
	_v076_last_committed_tick = s.last_committed_tick
	_v076_last_track_advance_msec = s.last_track_advance_msec
	_v076_last_track_advance_sequence = s.last_track_advance_sequence

func _candidate_apply_ai(s: Dictionary) -> void:
	_v075_acquisition_opportunities = s.acquisition_opportunities
	_v075_acquisition_facility_count = s.acquisition_facility_count
	_v075_acquisition_monster_count = s.acquisition_monster_count
	_v075_acquisition_military_count = s.acquisition_military_count
	_v075_acquisition_deferred_count = s.acquisition_deferred_count
	_v075_acquisition_last_domain = s.acquisition_last_domain
	_v075_acquisition_facility_since_combat = s.acquisition_facility_since_combat
	_v075_acquisition_last_combat_opportunity = s.acquisition_last_combat_opportunity
	_v075_ai_public_action_by_actor = s.ai_public_action_by_actor
	_v075_ai_observation_count_by_actor = s.ai_observation_count_by_actor
	_v075_ai_observation_witness_by_actor = s.ai_observation_witness_by_actor
	_v075_ai_observation_witness_sequence = s.ai_observation_witness_sequence
	_v075_ai_public_action_sequence = s.ai_public_action_sequence

func _candidate_apply_native_owner(s: Dictionary) -> void:
	_v076_commodity_facts_revision = s.facts_revision
	_v076_commodity_world_tick = s.world_tick
	_v076_commodity_facts_dirty = s.facts_dirty
	_v076_commodity_reservations = s.reservations
	_v076_commodity_gdp_cache = s.gdp_cache

func _candidate_apply_witnesses(s: Dictionary) -> void:
	_processed_facility_damage_intents = s.processed_facility_damage_intents
	_facility_effect_commit_witness = s.facility_effect_commit_witness
	_facility_damage_bridge_state = s.facility_damage_bridge_state
	_combat_public_history = s.combat_public_history
	_combat_request_sequence = s.combat_request_sequence
	_combat_autonomy_completed_batch_id = s.combat_autonomy_completed_batch_id
	_v076_last_asset_consequence_witness = s.last_asset_consequence_witness
	_v076_military_consequence_fingerprint_by_id = s.military_consequence_fingerprint_by_id
	_v076_monster_production_receipt_fingerprint_by_id = s.monster_production_receipt_fingerprint_by_id
	_v076_deck_lifecycle_receipt_ids = s.deck_lifecycle_receipt_ids

func _candidate_identity_shape(s: Dictionary) -> bool:
	if not CommodityWire.closed(s, IDENTITY_FIELDS) or not CommodityWire.integer(s.get("match_sequence"), 1) or typeof(s.get("seed")) != TYPE_INT or not CommodityWire.string_list(s.get("player_ids")):
		return false
	if s.player_ids.size() < 3 or s.player_ids.size() > 8 or s.player_ids[0] != s.local_player_id or s.local_player_id != LOCAL_PLAYER_ID:
		return false
	for i in range(1, s.player_ids.size()):
		if s.player_ids[i] != "player.ai.%d" % i:
			return false
	for key in ["match_id", "local_player_id", "map_id", "map_fingerprint", "commodity_session", "commodity_policy"]:
		if typeof(s.get(key)) != TYPE_STRING or str(s[key]).is_empty():
			return false
	return s.commodity_policy == CommodityCandidateProfile.PROFILE_ID and typeof(s.requested_setup) == TYPE_DICTIONARY and _v076_commodity_setup_reason(s.requested_setup, {}).is_empty()

func _candidate_same_genesis(identity: Dictionary) -> bool:
	var trusted: Dictionary = _candidate_identity()
	for key in IDENTITY_FIELDS:
		if key != "commodity_session" and identity[key] != trusted[key]:
			return false
	return true

func _candidate_shape_reason(state: Dictionary) -> String:
	if state.size() != OWNER_SAVE_FIELDS.size():
		return "owner_save_closed_schema_invalid"
	for field in OWNER_SAVE_FIELDS:
		if not state.has(field):
			return "owner_save_closed_schema_invalid"
	if state.schema != OWNER_SAVE_SCHEMA or state.scope != "economic_whole_run_owner_candidate" or state.privacy_scope != "authority_secret":
		return "owner_save_closed_schema_invalid"
	# Same closed/pure rejection policy, but report only a named top-level
	# domain when a native contract cannot be serialized. Never emit its data.
	if not CommodityWire.pure(state):
		for field in OWNER_SAVE_FIELDS:
			if not CommodityWire.pure(state[field]):
				return "owner_save_nonportable_domain_" + str(field)
		return "owner_save_strict_authority_data_invalid"
	var codec_report: Dictionary = CandidateLegacyCodec.validate(state)
	if not bool(codec_report.get("valid", false)):
		# Report only a closed top-domain and a fixed forbidden vocabulary token.
		# The diagnostic path itself can contain rival/private request IDs; never
		# return it, values, dynamic keys or raw authority data to presentation.
		var failure_path: String = str(codec_report.get("path", ""))
		var failure_domain: String = "unknown"
		for field in OWNER_SAVE_FIELDS:
			if failure_path.begins_with("$[" + JSON.stringify(field) + "]"):
				failure_domain = str(field)
				break
		var failure_token: String = "none"
		for token in ["animation", "camera", "engine_frame", "frame_delta", "presentation", "render", "screen", "ui", "visual"]:
			if failure_path.contains(token):
				failure_token = token
				break
		return "owner_save_authority_codec_" + str(codec_report.get("reason", "invalid")) + "_domain_" + failure_domain + "_token_" + failure_token
	for key in OWNER_SAVE_FIELDS:
		if key not in ["schema", "scope", "privacy_scope"] and typeof(state.get(key)) != TYPE_DICTIONARY:
			return "owner_save_section_type_invalid"
	if not _candidate_identity_shape(state.identity):
		return "owner_save_identity_invalid"
	for pair in [["lifecycle", _candidate_lifecycle()], ["ai", _candidate_ai()], ["native_owner", _candidate_native_owner()], ["witnesses", _candidate_witnesses()]]:
		var section: Dictionary = state[pair[0]]
		var sample: Dictionary = pair[1]
		if not CommodityWire.closed(section, sample.keys()):
			return "owner_save_section_fields_invalid"
		for key in sample:
			if typeof(section[key]) != typeof(sample[key]):
				return "owner_save_section_scalar_type_invalid"
	if state.lifecycle.phase != "submission" or state.lifecycle.batch_number < 1 or not state.lifecycle.world_time_enabled or state.lifecycle.last_committed_tick < 0:
		return "owner_save_phase_or_tick_invalid"
	if not state.lifecycle.final_settlement.is_empty() or bool(state.lifecycle.locked_by_player.get(state.identity.local_player_id, true)):
		return "owner_save_terminal_or_local_lock_not_supported"
	if state.track.is_empty() or state.asset.is_empty() or state.facility.is_empty() or state.solar.is_empty():
		return "owner_save_required_domain_empty"
	if state.dbg.keys().size() != state.identity.player_ids.size():
		return "owner_save_dbg_owner_set_invalid"
	for actor_id in state.identity.player_ids:
		if not state.dbg.has(actor_id) or not (state.dbg[actor_id] is Dictionary):
			return "owner_save_dbg_owner_missing"
	return ""

func _candidate_joint_submission_reason(state: Dictionary, asset: Dictionary, public_batch: Dictionary, _decks: Dictionary) -> String:
	var l: Dictionary = state.lifecycle
	# Match-specific _batch_id() contract below is checked using its existing producer.
	var expected_bid: String = _candidate_batch_id_for(l.batch_number)
	if asset.get("batch_id") != expected_bid or public_batch.get("batch_id") != expected_bid or asset.get("player_ids") != _player_ids or public_batch.get("player_ids") != _player_ids:
		return "restore_batch_or_seat_identity_mismatch"
	if (asset.get("window", {}) as Dictionary).get("status") != "submission_open" or not (asset.get("authority_queue", []) as Array).is_empty() or int(asset.get("resolution_cursor", 0)) != 0:
		return "restore_asset_resolution_already_started"
	if not (public_batch.get("resolution_receipts", []) as Array).is_empty() or not (public_batch.get("processed_action_ids", {}) as Dictionary).is_empty() or not (public_batch.get("authority_queue", []) as Array).is_empty():
		return "restore_public_resolution_already_started"
	if l.hidden_order != _rotated_player_order(l.batch_number - 1) or asset.get("submission_hidden_lead_order") != l.hidden_order or l.clock_msec < l.opened_at_msec or l.submission_deadline_msec != l.opened_at_msec + SUBMISSION_WINDOW_MSEC:
		return "restore_submission_clock_or_order_mismatch"
	for field in ["queued_by_player", "locked_by_player", "maintenance_done"]:
		if not CommodityWire.closed(l[field], _player_ids):
			return "restore_player_lifecycle_keys_invalid"
	for actor_id in _player_ids:
		if typeof(l.locked_by_player[actor_id]) != TYPE_BOOL or typeof(l.maintenance_done[actor_id]) != TYPE_BOOL or typeof(l.queued_by_player[actor_id]) != TYPE_ARRAY or l.maintenance_done[actor_id]:
			return "restore_player_submission_state_invalid"
		var p: Dictionary = asset.players[actor_id]
		if (p.queue_status == "locked") != l.locked_by_player[actor_id]:
			return "restore_asset_owner_locked_state_mismatch"
		var dbg_save: Dictionary = state.dbg[actor_id]
		var d: Dictionary = dbg_save.state
		if d.owner_player_id != actor_id or bool(d.local_queue_state.locked) != l.locked_by_player[actor_id]:
			return "restore_dbg_owner_locked_state_mismatch"
		var ids: Array = []
		var ordinary_source_ids: Array = []
		for q in l.queued_by_player[actor_id]:
			if typeof(q) != TYPE_DICTIONARY or q.get("actor_id") != actor_id or q.get("action_domain", "facility") not in ["facility", "commodity"] or q.get("target_bound") != true:
				return "restore_unsupported_or_unbound_queue"
			if not CommodityWire.identifier(q.get("action_id")) or ids.has(q.action_id):
				return "restore_queue_duplicate_or_invalid_identity"
			ids.append(q.action_id)
			if q.get("action_domain", "facility") == "commodity":
				# This source is the independent commodity slot, not ordinary DBG escrow.
				# NativeInstallSave validates its full queue/card/hold/target/fee crossrefs
				# on the fresh staged graph below. Keep its action ID in the Asset order.
				continue
			if ordinary_source_ids.has(q.get("card_instance_id")):
				return "restore_dbg_queue_duplicate_source"
			var source_found := false
			for card in d.committed_escrow:
				if card.get("instance_id") == q.get("card_instance_id"):
					source_found = true
			if not source_found:
				return "restore_dbg_queue_source_escrow_missing"
			ordinary_source_ids.append(q.card_instance_id)
		if d.committed_escrow.size() != ordinary_source_ids.size():
			return "restore_unmapped_dbg_submission_escrow"
		var asset_ids: Array = []
		for q in p.local_queue:
			asset_ids.append(q.action_id)
		if (l.locked_by_player[actor_id] and ids != asset_ids) or (not l.locked_by_player[actor_id] and not asset_ids.is_empty()):
			return "restore_owner_asset_queue_identity_mismatch"
	var physical_slots: Dictionary = (public_batch.facility_substate as Dictionary).get("facility_slots", {}) as Dictionary
	var genesis_slots: Dictionary = {}
	for slot in _build_genesis_facility_slots():
		genesis_slots[slot.slot_id] = slot
	if not CommodityWire.closed(physical_slots, genesis_slots.keys()):
		return "restore_facility_map_slot_set_mismatch"
	for slot_id in physical_slots:
		var slot: Dictionary = physical_slots[slot_id]
		var genesis_slot: Dictionary = genesis_slots[slot_id]
		for field in ["slot_id", "region_id", "facility_type", "industry_id"]:
			if slot.get(field) != genesis_slot.get(field):
				return "restore_facility_map_topology_mismatch"
		if slot.get("occupancy") == "occupied" and not _player_ids.has(slot.get("owner_id")):
			return "restore_facility_owner_not_in_seats"
	for lock in state.native.state.locks.values():
		if lock.status == "locked":
			if not _player_ids.has(lock.owner_id) or lock.batch_id != expected_bid or not l.locked_by_player[lock.owner_id] or lock.frozen_gdp_milli != asset.players[lock.owner_id].frozen_gdp_milli:
				return "restore_native_asset_frozen_gdp_mismatch"
	for actor_id in _player_ids:
		if l.locked_by_player[actor_id]:
			var active_lock_found := false
			for lock in state.native.state.locks.values():
				if lock.status == "locked" and lock.owner_id == actor_id:
					active_lock_found = true
			if not active_lock_found:
				return "restore_locked_actor_native_gdp_lock_missing"
	return ""

func _candidate_batch_id_for(batch_number: int) -> String:
	# Explicit pure re-expression of inherited _batch_id; Root must bind exact source.
	return "batch.%s.%04d" % [_match_id, batch_number]

func _candidate_empty_combat_reason(s: Dictionary) -> String:
	if not bool(MonsterSourceCore.validation_report(s.get("monster_state", {})).get("valid", false)) or not bool(SkillNative.validation_report(s.get("skill_state", {})).get("valid", false)):
		return "save_combat_domain_invalid"
	if not (s.monster_state.get("sources", {}) as Dictionary).is_empty() or not (s.skill_state.get("sources", {}) as Dictionary).is_empty():
		return "save_live_or_retired_monster_not_supported"
	if bool((s.skill_state.get("atomic_transaction", {}) as Dictionary).get("inflight", false)) or not str(s.skill_state.get("resolving_request_id", "")).is_empty():
		return "save_private_skill_atomic_transaction_not_supported"
	if not (s.skill_state.get("private_queue", []) as Array).is_empty() or not (s.get("military_locks", {}) as Dictionary).is_empty() or not (s.get("processed_missions", {}) as Dictionary).is_empty():
		return "save_private_combat_or_mission_not_supported"
	return ""

func _candidate_combat_restore_reason(section: Dictionary, saved_batch_number: int) -> String:
	if not (_combat_owner is EconomicCombatSave) or not _combat_owner.has_method("candidate_import_economic_state"):
		return "economic_combat_restore_surface_missing"
	var section_reason: String = str(_combat_owner.call("_candidate_section_reason", section))
	if not section_reason.is_empty():
		return section_reason
	var s: Dictionary = section.checkpoint_state
	var fresh: Dictionary = _combat_owner.call("_checkpoint_state") as Dictionary
	if s.get("lineage_id") != fresh.get("lineage_id") or s.get("topology_snapshot") != fresh.get("topology_snapshot") or s.get("player_ids") != fresh.get("player_ids"):
		return "restore_combat_trusted_genesis_mismatch"
	if s.phase != "batch_active" or s.batch_id != _candidate_batch_id_for(saved_batch_number) or s.batch_index != saved_batch_number - 1:
		return "restore_combat_batch_identity_mismatch"
	return _candidate_empty_combat_reason(s)

func _candidate_time_authority_reason(s: Dictionary) -> String:
	if not CommodityWire.closed(s, ["ledger", "sequence"]) or typeof(s.get("ledger")) != TYPE_DICTIONARY or not CommodityWire.integer(s.get("sequence"), 0) or s.sequence != s.ledger.size():
		return "restore_time_authority_closed_ledger_invalid"
	for sequence in range(1, s.sequence + 1):
		if not s.ledger.has("time.v073.sample.%06d" % sequence):
			return "restore_time_attestation_sequence_gap"
	for attestation_id in s.ledger:
		var row: Variant = s.ledger[attestation_id]
		if not (row is Dictionary) or row.get("attestation_id") != attestation_id or not ASSET_BATCH_CORE.validate_time_attestation(row).is_empty():
			return "restore_time_attestation_invalid"
	return ""

func _candidate_victory_authority_reason(s: Dictionary) -> String:
	if not CommodityWire.closed(s, ["issuer_instance_id", "current_source_revision", "issued_proofs"]) or s.issuer_instance_id != "issuer.%s" % _match_id or not CommodityWire.integer(s.current_source_revision, 0) or typeof(s.issued_proofs) != TYPE_DICTIONARY:
		return "restore_victory_authority_invalid"
	for proof_id in s.issued_proofs:
		if not (s.issued_proofs[proof_id] is Dictionary):
			return "restore_victory_issued_proof_type_invalid"
		var proof: Dictionary = s.issued_proofs[proof_id]
		if not SOLAR_VICTORY_CORE._valid_qualification_proof_shape(proof) and not SOLAR_VICTORY_CORE._valid_boundary_proof_shape(proof):
			return "restore_victory_issued_proof_shape_invalid"
		var unsealed: Dictionary = proof.duplicate(true)
		unsealed.erase("proof_fingerprint")
		if proof.get("proof_id") != proof_id or proof.get("issuer_instance_id") != s.issuer_instance_id or proof.get("match_instance_id") != _match_id or VictoryAuthority._fingerprint(unsealed) != proof.get("proof_fingerprint"):
			return "restore_victory_issued_proof_invalid"
	return ""

func _candidate_sun_for_submission(batch_number: int) -> Vector3:
	var initial: Vector3 = (_map_genesis_receipt.get("initial_sun_direction", Vector3.FORWARD) as Vector3).normalized()
	return initial if batch_number == 1 else (Quaternion(Vector3.UP, SUN_ROTATION_RADIANS_PER_BATCH * float(batch_number - 1)) * initial).normalized()

func _candidate_result(accepted: bool, reason: String) -> Dictionary:
	return {"accepted": accepted, "reason_code": reason, "scope": "economic_whole_run_owner_candidate", "privacy_scope": "authority_secret", "default_save_continue": false}


# Exact identity extension for this isolated inherited Main only. The original
# production port contract remains unchanged for the standard Flow.
func bind_v076_projection_publication_port(port: Node) -> Dictionary:
	if is_instance_valid(port) and port.get_script() != null and port.get_script().resource_path == "res://scripts/v075_runtime/v075_application_flow.gd":
		return super.bind_v076_projection_publication_port(port)
	if not is_instance_valid(port) or get_parent() != port or port.get_script() == null \
			or port.get_script().resource_path != "res://scripts/v076/save/v076_native_economic_run_save_flow_candidate.gd" \
			or port.get_parent() == null \
			or not CandidateSourceGuard.native_save_main_identity_valid(port.get_parent()) \
			or (is_instance_valid(_v076_projection_port) and _v076_projection_port != port):
		return {"accepted": false, "reason_code": "projection_port_identity_invalid"}
	_v076_projection_port = port
	return {"accepted": true}