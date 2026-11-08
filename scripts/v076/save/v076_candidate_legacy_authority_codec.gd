extends RefCounted

# Candidate-only compatibility for two immutable v0.7.5 authority metadata
# fields and one exact Owner receipt-ID index. Validation uses a detached view;
# saved values and hashes keep
# the complete original authority state. The default Kernel codec is unchanged.
const NativeCodec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const Wire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const CombatCheckpoint := preload("res://scripts/v075/combat/v075_combat_checkpoint_v1.gd")
const MonsterSource := preload("res://scripts/v075/monster/v075_monster_source_core.gd")
const MonsterSkill := preload("res://scripts/v075/monster/v075_monster_private_skill_core.gd")
const MonsterAutonomy := preload("res://scripts/v075/monster/v075_monster_autonomy_core.gd")
const CombatCatalog := preload("res://scripts/v075/combat/v075_combat_catalog.gd")
const COMBAT_SCHEMA := "V076EconomicCombatSaveCandidateV1"
const COMBAT_SCOPE := "economic_run_combat_lifecycle_only"
const OWNER_SCHEMA := "v076.economic_owner_save_candidate.v1"
const OWNER_SCOPE := "economic_whole_run_owner_candidate"
const BUNDLE_SCHEMA := "V076NativeEconomicRunCandidateV1"
const BUNDLE_SCOPE := "native_economic_run_candidate"
const COMBAT_FIELDS := ["schema", "scope", "checkpoint_state", "effect_counters", "section_fingerprint"]
const OWNER_WITNESS_FIELDS := [
    "processed_facility_damage_intents", "facility_effect_commit_witness", "facility_damage_bridge_state",
    "combat_public_history", "combat_request_sequence", "combat_autonomy_completed_batch_id",
    "last_asset_consequence_witness", "military_consequence_fingerprint_by_id",
    "monster_production_receipt_fingerprint_by_id", "deck_lifecycle_receipt_ids",
]
const DECK_LIFECYCLE_RECEIPT_PREFIX := "presentation.card_lifecycle."
const CHECKPOINT_FIELDS := [
    "lineage_id", "revision", "receipt_journal", "effect_commit_witness", "initialized", "player_ids",
    "phase", "batch_id", "batch_index", "topology_snapshot", "monster_state", "skill_state",
    "military_locks", "processed_missions", "processed_receipt_keys", "processed_movement_ids",
    "processed_autonomy_plans", "last_autonomy_plan", "tracked_targets_by_source", "public_results",
    "monster_card_mode_counts", "autonomy_target_count", "hungry_fallback_count", "movement_count",
    "trample_region_receipt_count", "factory_trample_damage_count", "market_trample_damage_count",
    "warehouse_trample_damage_count", "private_skill_request_count", "private_skill_commit_count",
    "private_skill_fizzle_count", "private_skill_last_fizzle_reason", "skill_cooldown_recovery_count",
    "military_region_assault_count", "military_monster_assault_count", "military_withdraw_count",
    "facility_damage_intent_count", "monster_damage_commit_count", "runtime_error_count",
]
const TOPOLOGY_FIELDS := [
    "schema_version", "contract_id", "ruleset_id", "accepted", "reason_code", "map_id", "map_fingerprint",
    "region_ids", "adjacency_graph", "edge_distance_milli_arc", "distance_source_id", "distance_unit_id",
    "boundary_vertex_reader_count", "microcell_reader_count", "camera_reader_count", "pixel_distance_reader_count",
    "topology_fingerprint",
]

static func validate(value: Variant, path: String = "$") -> Dictionary:
    # Reject every float, Object, Callable and non-String dictionary key before
    # applying the narrowly identified native-contract compatibility below.
    if not Wire.pure(value):
        return {"valid": false, "reason": "candidate_legacy_not_integer_pure_data", "path": path, "type": ""}
    if not (value is Dictionary):
        return NativeCodec.validate(value, path)
    var view: Dictionary = value.duplicate(true)
    var reason := _prepare_validation_view(view)
    if not reason.is_empty():
        return {"valid": false, "reason": reason, "path": path, "type": ""}
    # All remaining authority keys retain the original strict codec policy,
    # including max-safe integers and rejection of arbitrary UI/visual fields.
    return NativeCodec.validate(view, path)

static func fingerprint(value: Variant) -> String:
    return Wire.fingerprint(value) if bool(validate(value).get("valid", false)) else ""

static func _prepare_validation_view(view: Dictionary) -> String:
    var schema: Variant = view.get("schema")
    if schema == COMBAT_SCHEMA:
        return _prepare_combat_view(view)
    if schema == OWNER_SCHEMA:
        return _prepare_owner_view(view)
    if schema == BUNDLE_SCHEMA:
        if view.get("scope") != BUNDLE_SCOPE or not (view.get("owner_state") is Dictionary):
            return "candidate_legacy_bundle_context_invalid"
        return _prepare_owner_view(view["owner_state"])
    return "" # No legacy exceptions for another schema or another path.

static func _prepare_owner_view(owner: Dictionary) -> String:
    if owner.get("schema") != OWNER_SCHEMA or owner.get("scope") != OWNER_SCOPE \
            or owner.get("privacy_scope") != "authority_secret" or not (owner.get("combat") is Dictionary):
        return "candidate_legacy_owner_context_invalid"
    var ledger_reason := _prepare_deck_lifecycle_ledger_view(owner)
    if not ledger_reason.is_empty():
        return ledger_reason
    return _prepare_combat_view(owner["combat"])

static func _prepare_deck_lifecycle_ledger_view(owner: Dictionary) -> String:
    # Exact path only: candidate Owner.witnesses.deck_lifecycle_receipt_ids.
    # Original Owner builds "presentation.card_lifecycle.<sha256>" IDs and uses
    # this map for receipt replay suppression. These are dynamic index keys,
    # not presentation payload fields. Keep all original bytes/order/hashes.
    if not (owner.get("witnesses") is Dictionary) \
            or not Wire.closed(owner["witnesses"], OWNER_WITNESS_FIELDS):
        return "candidate_legacy_witness_contract_invalid"
    var witnesses: Dictionary = owner["witnesses"]
    var original_index: Variant = witnesses.get("deck_lifecycle_receipt_ids")
    if not (original_index is Dictionary):
        return "candidate_legacy_deck_receipt_index_invalid"
    var entries: Array = []
    for receipt_variant in original_index:
        if typeof(receipt_variant) != TYPE_STRING:
            return "candidate_legacy_deck_receipt_identity_invalid"
        var receipt_id: String = receipt_variant
        if not receipt_id.begins_with(DECK_LIFECYCLE_RECEIPT_PREFIX) \
                or not _deck_receipt_digest(receipt_id.trim_prefix(DECK_LIFECYCLE_RECEIPT_PREFIX)) \
                or not _deck_receipt_digest(original_index[receipt_variant]):
            return "candidate_legacy_deck_receipt_identity_invalid"
        entries.append({"receipt_id": receipt_id, "receipt_fingerprint": original_index[receipt_variant]})
    # The caller already made this Owner view with duplicate(true). Validation
    # sees the equivalent typed entry list; serialization/restore sees the exact
    # original Dictionary. Never rename, erase, sort or mutate a saved index.
    witnesses["deck_lifecycle_receipt_ids"] = entries
    return ""

static func _deck_receipt_digest(value: Variant) -> bool:
    if typeof(value) != TYPE_STRING or value.length() != 64:
        return false
    for index in range(value.length()):
        var code: int = value.unicode_at(index)
        if not ((code >= 48 and code <= 57) or (code >= 97 and code <= 102)):
            return false
    return true

static func _prepare_combat_view(section: Dictionary) -> String:
    if not Wire.closed(section, COMBAT_FIELDS) or section.get("schema") != COMBAT_SCHEMA \
            or section.get("scope") != COMBAT_SCOPE or not (section.get("checkpoint_state") is Dictionary):
        return "candidate_legacy_combat_contract_invalid"
    var checkpoint: Dictionary = section["checkpoint_state"]
    if not Wire.closed(checkpoint, CHECKPOINT_FIELDS):
        return "candidate_legacy_checkpoint_fields_invalid"
    var native_checkpoint := CombatCheckpoint.capture_combat("candidate.legacy.codec.validation", checkpoint)
    if native_checkpoint.is_empty() or not bool(CombatCheckpoint.validation_report(native_checkpoint).get("valid", false)):
        return "candidate_legacy_checkpoint_native_invalid"
    if not (checkpoint.get("monster_state") is Dictionary) or not (checkpoint.get("skill_state") is Dictionary) \
            or not (checkpoint.get("topology_snapshot") is Dictionary):
        return "candidate_legacy_nested_types_invalid"
    if not bool(MonsterSource.validation_report(checkpoint["monster_state"]).get("valid", false)) \
            or not bool(MonsterSkill.validation_report(checkpoint["skill_state"]).get("valid", false)):
        return "candidate_legacy_nested_native_invalid"
    var topology: Dictionary = checkpoint["topology_snapshot"]
    if not Wire.closed(topology, TOPOLOGY_FIELDS) or not MonsterAutonomy._topology_error(topology).is_empty():
        return "candidate_legacy_topology_native_invalid"
    # Exact path: <combat section>.checkpoint_state.topology_snapshot.camera_reader_count.
    # This sealed contract's fixed zero proves authority never reads the camera.
    if typeof(topology["camera_reader_count"]) != TYPE_INT or topology["camera_reader_count"] != 0:
        return "candidate_legacy_camera_reader_guard_nonzero"
    var skill: Dictionary = checkpoint["skill_state"]
    if not (skill.get("skill_definitions") is Dictionary):
        return "candidate_legacy_skill_catalog_type_invalid"
    var definitions: Dictionary = skill["skill_definitions"]
    var catalog_definitions: Dictionary = {}
    for definition_variant in CombatCatalog.monster_skill_definitions():
        if not (definition_variant is Dictionary):
            return "candidate_legacy_trusted_catalog_invalid"
        var definition: Dictionary = definition_variant
        var definition_id: String = str(definition.get("skill_definition_id", ""))
        if definition_id.is_empty() or catalog_definitions.has(definition_id):
            return "candidate_legacy_trusted_catalog_invalid"
        catalog_definitions[definition_id] = definition.duplicate(true)
    if catalog_definitions.is_empty() or Wire.fingerprint(definitions) != Wire.fingerprint(catalog_definitions):
        return "candidate_legacy_skill_catalog_identity_mismatch"
    # Exact path: <combat section>.checkpoint_state.skill_state.skill_definitions
    # .<native catalog skill_definition_id>.public_presentation_key.
    # It is a sealed static catalog ID, not saved animation, UI or player data.
    for definition_variant in definitions.values():
        var definition: Dictionary = definition_variant
        if typeof(definition.get("public_presentation_key")) != TYPE_STRING \
                or str(definition["public_presentation_key"]).is_empty():
            return "candidate_legacy_catalog_key_invalid"
        definition.erase("public_presentation_key") # Detached view only.
    topology.erase("camera_reader_count") # Detached view only.
    return ""