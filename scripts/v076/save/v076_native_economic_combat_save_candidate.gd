extends "res://scripts/v075/runtime/v075_combat_runtime_owner.gd"

# Candidate only. Economic matches still own initialized combat lifecycle,
# completed public-receipt ledgers and empty autonomy commits. Preserve them.
# No original rollback, gameplay path or production source guard is changed.
const CandidateWire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const CandidateCodec := preload("res://scripts/v076/save/v076_candidate_legacy_authority_codec.gd")
const CANDIDATE_SCHEMA := "V076EconomicCombatSaveCandidateV1"
const CANDIDATE_SCOPE := "economic_run_combat_lifecycle_only"
const CANDIDATE_FIELDS := ["schema", "scope", "checkpoint_state", "effect_counters", "section_fingerprint"]
const CANDIDATE_CHECKPOINT_TYPES := {
    "lineage_id": TYPE_STRING, "revision": TYPE_INT,
    "receipt_journal": TYPE_ARRAY, "effect_commit_witness": TYPE_DICTIONARY,
    "initialized": TYPE_BOOL, "player_ids": TYPE_ARRAY,
    "phase": TYPE_STRING, "batch_id": TYPE_STRING, "batch_index": TYPE_INT,
    "topology_snapshot": TYPE_DICTIONARY, "monster_state": TYPE_DICTIONARY,
    "skill_state": TYPE_DICTIONARY, "military_locks": TYPE_DICTIONARY,
    "processed_missions": TYPE_DICTIONARY, "processed_receipt_keys": TYPE_DICTIONARY,
    "processed_movement_ids": TYPE_DICTIONARY, "processed_autonomy_plans": TYPE_DICTIONARY,
    "last_autonomy_plan": TYPE_DICTIONARY, "tracked_targets_by_source": TYPE_DICTIONARY,
    "public_results": TYPE_ARRAY, "monster_card_mode_counts": TYPE_DICTIONARY,
    "autonomy_target_count": TYPE_INT, "hungry_fallback_count": TYPE_INT,
    "movement_count": TYPE_INT, "trample_region_receipt_count": TYPE_INT,
    "factory_trample_damage_count": TYPE_INT, "market_trample_damage_count": TYPE_INT,
    "warehouse_trample_damage_count": TYPE_INT, "private_skill_request_count": TYPE_INT,
    "private_skill_commit_count": TYPE_INT, "private_skill_fizzle_count": TYPE_INT,
    "private_skill_last_fizzle_reason": TYPE_STRING, "skill_cooldown_recovery_count": TYPE_INT,
    "military_region_assault_count": TYPE_INT, "military_monster_assault_count": TYPE_INT,
    "military_withdraw_count": TYPE_INT, "facility_damage_intent_count": TYPE_INT,
    "monster_damage_commit_count": TYPE_INT, "runtime_error_count": TYPE_INT,
}
const CANDIDATE_EFFECT_COUNTER_FIELDS := [
    "attempt_count", "replay_count", "duplicate_commit_count", "identity_collision_count",
    "orphan_replay_count", "invalid_identity_count",
]
const CANDIDATE_EMPTY_DICTIONARIES := [
    "military_locks", "processed_missions", "processed_movement_ids",
    "tracked_targets_by_source",
]
const CANDIDATE_ZERO_CHECKPOINT_COUNTERS := [
    "autonomy_target_count", "hungry_fallback_count", "movement_count",
    "trample_region_receipt_count", "factory_trample_damage_count",
    "market_trample_damage_count", "warehouse_trample_damage_count",
    "private_skill_request_count", "private_skill_commit_count", "private_skill_fizzle_count",
    "skill_cooldown_recovery_count", "military_region_assault_count",
    "military_monster_assault_count", "military_withdraw_count", "facility_damage_intent_count",
    "monster_damage_commit_count", "runtime_error_count",
]
var _candidate_import_used := false

func candidate_capture_economic_state() -> Dictionary:
    if not Thread.is_main_thread():
        return _candidate_failure("candidate_capture_main_thread_required")
    var section := {
        "schema": CANDIDATE_SCHEMA, "scope": CANDIDATE_SCOPE,
        "checkpoint_state": _checkpoint_state(),
        "effect_counters": _candidate_effect_counters(),
    }
    section["section_fingerprint"] = CandidateWire.fingerprint(section)
    var reason := _candidate_section_reason(section)
    if not reason.is_empty():
        return _candidate_failure(reason)
    return {"accepted": true, "reason_code": "economic_combat_section_captured",
        "scope": CANDIDATE_SCOPE, "whole_run_resume": false,
        "state": section, "section_fingerprint": section["section_fingerprint"]}

func candidate_import_economic_state(section: Dictionary, expected_section_fingerprint: String) -> Dictionary:
    if not Thread.is_main_thread():
        return _candidate_failure("candidate_import_main_thread_required")
    if _candidate_import_used or not _candidate_receiver_pristine():
        return _candidate_failure("candidate_import_requires_fresh_initialized_combat")
    if expected_section_fingerprint.length() != 64 or section.get("section_fingerprint") != expected_section_fingerprint:
        return _candidate_failure("candidate_combat_external_fingerprint_mismatch")
    var reason := _candidate_section_reason(section)
    if not reason.is_empty():
        return _candidate_failure(reason)
    var checkpoint: Dictionary = section["checkpoint_state"]
    if checkpoint["lineage_id"] != _lineage_id or checkpoint["player_ids"] != _player_ids \
            or CandidateWire.fingerprint(checkpoint["topology_snapshot"]) != CandidateWire.fingerprint(_topology_snapshot):
        return _candidate_failure("candidate_combat_genesis_identity_mismatch")
    # With no monster ever deployed, this entire source authority remains the
    # same genesis state, including character capacity semantics and sequences.
    if CandidateWire.fingerprint(checkpoint["monster_state"]) != CandidateWire.fingerprint(_monster_state):
        return _candidate_failure("candidate_combat_source_genesis_mismatch")
    var incoming_skill: Dictionary = checkpoint["skill_state"]
    if incoming_skill.get("lineage_id") != _skill_state.get("lineage_id") \
            or CandidateWire.fingerprint(incoming_skill.get("skill_definitions")) != CandidateWire.fingerprint(_skill_state.get("skill_definitions")):
        return _candidate_failure("candidate_combat_skill_genesis_mismatch")
    # Every type, nested native contract and economic-only limitation has been
    # checked above. No native begin_batch or receipt callback is rerun here.
    _restore_checkpoint_state(checkpoint)
    var counters: Dictionary = section["effect_counters"]
    _effect_attempt_count = counters["attempt_count"]
    _effect_replay_count = counters["replay_count"]
    _effect_duplicate_commit_count = counters["duplicate_commit_count"]
    _effect_identity_collision_count = counters["identity_collision_count"]
    _effect_orphan_replay_count = counters["orphan_replay_count"]
    _effect_invalid_identity_count = counters["invalid_identity_count"]
    _candidate_import_used = true
    return {"accepted": true, "reason_code": "economic_combat_section_imported",
        "scope": CANDIDATE_SCOPE, "whole_run_resume": false,
        "section_fingerprint": expected_section_fingerprint,
        "batch_index": _batch_index, "revision": _revision}

func _candidate_receiver_pristine() -> bool:
    if not _initialized or _phase != "batch_active" or _batch_index != 0 or _revision != 2:
        return false
    if not _combat_receipt_journal.is_empty() or not _effect_commit_witness.is_empty() \
            or not _processed_receipt_keys.is_empty() or not _processed_autonomy_plans.is_empty() \
            or not _last_autonomy_plan.is_empty() or not _public_results.is_empty():
        return false
    var own_section := {"schema": CANDIDATE_SCHEMA, "scope": CANDIDATE_SCOPE,
        "checkpoint_state": _checkpoint_state(), "effect_counters": _candidate_effect_counters()}
    own_section["section_fingerprint"] = CandidateWire.fingerprint(own_section)
    if not _candidate_section_reason(own_section).is_empty():
        return false
    return _effect_attempt_count == 0 and _effect_replay_count == 0 \
        and (_skill_state.get("atomic_receipt_ledger", {}) as Dictionary).is_empty()

func _candidate_effect_counters() -> Dictionary:
    return {"attempt_count": _effect_attempt_count, "replay_count": _effect_replay_count,
        "duplicate_commit_count": _effect_duplicate_commit_count,
        "identity_collision_count": _effect_identity_collision_count,
        "orphan_replay_count": _effect_orphan_replay_count,
        "invalid_identity_count": _effect_invalid_identity_count}

func _candidate_section_reason(section: Dictionary) -> String:
    if not CandidateWire.closed(section, CANDIDATE_FIELDS) \
            or not bool(CandidateCodec.validate(section).get("valid", false)):
        return "candidate_combat_section_not_closed_pure_data"
    if section.get("schema") != CANDIDATE_SCHEMA or section.get("scope") != CANDIDATE_SCOPE:
        return "candidate_combat_section_contract_mismatch"
    var unsigned := section.duplicate(true)
    unsigned.erase("section_fingerprint")
    if section.get("section_fingerprint") != CandidateWire.fingerprint(unsigned):
        return "candidate_combat_section_fingerprint_mismatch"
    if not (section.get("checkpoint_state") is Dictionary) or not (section.get("effect_counters") is Dictionary):
        return "candidate_combat_section_payload_type_invalid"
    var checkpoint: Dictionary = section["checkpoint_state"]
    if checkpoint.size() != CANDIDATE_CHECKPOINT_TYPES.size():
        return "candidate_combat_checkpoint_field_set_invalid"
    for field in CANDIDATE_CHECKPOINT_TYPES:
        if typeof(checkpoint.get(field)) != CANDIDATE_CHECKPOINT_TYPES[field]:
            return "candidate_combat_checkpoint_type_invalid:%s" % field
        if CANDIDATE_CHECKPOINT_TYPES[field] == TYPE_INT and int(checkpoint[field]) < 0:
            return "candidate_combat_checkpoint_negative:%s" % field
    if checkpoint["initialized"] != true or checkpoint["phase"] != "batch_active" \
            or str(checkpoint["batch_id"]).is_empty() or str(checkpoint["lineage_id"]).is_empty():
        return "candidate_combat_requires_submission_lifecycle"
    if (checkpoint["player_ids"] as Array).is_empty():
        return "candidate_combat_player_set_invalid"
    var players: Dictionary = {}
    for player in checkpoint["player_ids"]:
        if not (player is String) or player.is_empty() or players.has(player):
            return "candidate_combat_player_set_invalid"
        players[player] = true
    var native_checkpoint := CombatCheckpoint.capture_combat("candidate.save.economic.combat", checkpoint)
    if native_checkpoint.is_empty() or not bool(CombatCheckpoint.validation_report(native_checkpoint).get("valid", false)):
        return "candidate_combat_native_checkpoint_invalid"
    if not bool(MonsterSourceCore.validation_report(checkpoint["monster_state"]).get("valid", false)) \
            or not bool(MonsterSkillCore.validation_report(checkpoint["skill_state"]).get("valid", false)):
        return "candidate_combat_nested_native_state_invalid"
    var monster: Dictionary = checkpoint["monster_state"]
    var skill: Dictionary = checkpoint["skill_state"]
    if not (monster.get("sources", {}) as Dictionary).is_empty() \
            or not (skill.get("sources", {}) as Dictionary).is_empty():
        return "candidate_combat_monster_sources_not_supported"
    if skill.get("batch_id") != checkpoint["batch_id"] or skill.get("batch_index") != checkpoint["batch_index"] \
            or skill.get("phase") != "batch_active":
        return "candidate_combat_skill_batch_mismatch"
    if not bool(MonsterSkillCore.terminal_quiescence_report(skill).get("green", false)) \
            or not (skill.get("private_queue", []) as Array).is_empty() \
            or not str(skill.get("resolving_request_id", "")).is_empty():
        return "candidate_combat_private_work_not_quiescent"
    for private_ledger in ["request_ledger", "reservation_receipt_ledger", "resolution_receipt_ledger"]:
        if not (skill.get(private_ledger, {}) as Dictionary).is_empty():
            return "candidate_combat_private_skill_history_not_supported"
    for receipt_status in (skill.get("atomic_receipt_ledger", {}) as Dictionary).values():
        if receipt_status != "completed":
            return "candidate_combat_public_receipt_inflight"
    for field in CANDIDATE_EMPTY_DICTIONARIES:
        if not (checkpoint[field] as Dictionary).is_empty():
            return "candidate_combat_non_economic_history_not_supported:%s" % field
    for field in CANDIDATE_ZERO_CHECKPOINT_COUNTERS:
        if checkpoint[field] != 0:
            return "candidate_combat_non_economic_counter:%s" % field
    if checkpoint["private_skill_last_fizzle_reason"] != "" or not (checkpoint["public_results"] as Array).is_empty() \
            or checkpoint["monster_card_mode_counts"] != CapabilityCatalog.zero_monster_mode_counts():
        return "candidate_combat_non_economic_result_not_supported"
    if not bool(combat_receipt_integrity_report(checkpoint["receipt_journal"]).get("green", false)):
        return "candidate_combat_receipt_integrity_failed"
    var receipt_rows: Array = checkpoint["receipt_journal"]
    var receipt_keys: Dictionary = checkpoint["processed_receipt_keys"]
    if receipt_keys.size() != receipt_rows.size():
        return "candidate_combat_receipt_key_count_mismatch"
    for receipt in receipt_rows:
        if not (receipt is Dictionary) or not CandidateWire.closed(receipt, ["receipt_id", "event_kind", "batch_id", "payload", "receipt_fingerprint"]):
            return "candidate_combat_receipt_row_invalid"
        var found := false
        for stored in receipt_keys.values():
            if stored == receipt:
                found = true
                break
        if not found:
            return "candidate_combat_receipt_key_binding_missing"
        var unsigned_receipt: Dictionary = receipt.duplicate(true)
        unsigned_receipt.erase("receipt_fingerprint")
        if receipt["receipt_fingerprint"] != _fingerprint(unsigned_receipt):
            return "candidate_combat_receipt_fingerprint_invalid"
    var counters: Dictionary = section["effect_counters"]
    if not CandidateWire.closed(counters, CANDIDATE_EFFECT_COUNTER_FIELDS):
        return "candidate_combat_effect_counter_fields_invalid"
    for field in CANDIDATE_EFFECT_COUNTER_FIELDS:
        if typeof(counters[field]) != TYPE_INT or counters[field] < 0:
            return "candidate_combat_effect_counter_invalid"
    for field in ["duplicate_commit_count", "identity_collision_count", "orphan_replay_count", "invalid_identity_count"]:
        if counters[field] != 0:
            return "candidate_combat_effect_integrity_violation"
    var witnessed: Dictionary = checkpoint["effect_commit_witness"]
    var processed: Dictionary = checkpoint["processed_autonomy_plans"]
    if witnessed.size() != processed.size() or counters["attempt_count"] != witnessed.size() + counters["replay_count"]:
        return "candidate_combat_autonomy_witness_count_mismatch"
    for plan_id in processed:
        if not (plan_id is String) or plan_id.length() != 64 or processed[plan_id] != true:
            return "candidate_combat_autonomy_identity_invalid"
        var witness_key: String = "monster_autonomy_plan|%s" % plan_id
        if not witnessed.has(witness_key) or not (witnessed[witness_key] is Dictionary):
            return "candidate_combat_autonomy_witness_missing"
        var witness: Dictionary = witnessed[witness_key]
        if not CandidateWire.closed(witness, ["schema", "effect_domain", "authority_effect_id", "input_fingerprint", "outcome_class", "receipt_id", "receipt_fingerprint", "batch_id"]):
            return "candidate_combat_autonomy_witness_fields_invalid"
        if witness["schema"] != EFFECT_WITNESS_SCHEMA or witness["effect_domain"] != "monster_autonomy_plan" \
                or witness["authority_effect_id"] != plan_id or witness["input_fingerprint"] != plan_id \
                or witness["outcome_class"] != "monster_autonomy_resolved" \
                or witness["receipt_id"] != "receipt.autonomy.%s" % plan_id.substr(0, 24) or witness["receipt_fingerprint"] != plan_id:
            return "candidate_combat_autonomy_witness_binding_invalid"
    var last_plan: Dictionary = checkpoint["last_autonomy_plan"]
    if not last_plan.is_empty():
        if not (last_plan.get("plans") is Array) or not (last_plan["plans"] as Array).is_empty() \
                or not (last_plan.get("presentation_order_source_instance_ids") is Array) \
                or not (last_plan["presentation_order_source_instance_ids"] as Array).is_empty() \
                or last_plan.get("batch_id") != checkpoint["batch_id"]:
            return "candidate_combat_last_plan_not_empty_economic"
        var unsigned_plan := last_plan.duplicate(true)
        unsigned_plan.erase("plan_fingerprint")
        if last_plan.get("plan_fingerprint") != _fingerprint(unsigned_plan):
            return "candidate_combat_last_plan_fingerprint_invalid"
    return ""

func _candidate_failure(reason: String) -> Dictionary:
    # Deliberately does not call native _failure: rejected imports/captures must
    # not increment the active authoritative runtime's error counter.
    return {"accepted": false, "reason_code": reason, "scope": CANDIDATE_SCOPE,
        "whole_run_resume": false, "state": {}, "section_fingerprint": ""}
